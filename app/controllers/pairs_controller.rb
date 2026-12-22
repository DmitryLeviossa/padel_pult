class PairsController < ApplicationController
  before_action :set_tournament
  before_action :authorize_league_member!, only: :create, unless: :owner_adding_pair?
  before_action :authorize_registration_open!, only: [ :create, :bulk_create ]
  before_action :authorize_not_already_registered!, only: :create, unless: :owner_adding_pair?
  before_action :authorize_owner_for_pair_add!, only: :create, if: :owner_adding_pair?
  before_action :authorize_owner_for_pair_add!, only: :bulk_create
  before_action :set_pair, only: [ :destroy, :update, :photo_preview ]
  before_action :authorize_league_owner!, only: :destroy
  before_action :authorize_owner_for_set!, only: [ :update, :photo_preview ]

  def create
    if owner_adding_pair?
      player1 = @tournament.league.league_users.find(params.dig(:pair, :player1_id))
      player2 = @tournament.league.league_users.find(params.dig(:pair, :player2_id))
      @pair = @tournament.pairs.build(player1: player1, player2: player2)
    else
      @pair = @tournament.pairs.build(player1: current_league_user, player2: partner)
    end

    if @pair.save
      notify_partner unless owner_adding_pair?
      redirect_to tournament_path(@tournament)
    else
      redirect_to tournament_path(@tournament)
    end
  end

  def update
    if params.dig(:pair, :photo).present?
      @pair.photo.attach(params.dig(:pair, :photo))
    elsif (player1_id = params.dig(:pair, :player1_id)).present?
      return redirect_to tournament_path(@tournament), alert: "Изменение игроков недоступно." unless @tournament.registration? || @tournament.active?
      @pair.player1 = @tournament.league.league_users.find(player1_id)
      return redirect_to tournament_path(@tournament), alert: @pair.errors.full_messages.to_sentence unless @pair.save
    elsif (player2_id = params.dig(:pair, :player2_id)).present?
      return redirect_to tournament_path(@tournament), alert: "Изменение игроков недоступно." unless @tournament.registration? || @tournament.active?
      @pair.player2 = @tournament.league.league_users.find(player2_id)
      return redirect_to tournament_path(@tournament), alert: @pair.errors.full_messages.to_sentence unless @pair.save
    elsif params[:pair]&.key?("player1_count_score")
      @pair.update!(player1_count_score: params.dig(:pair, :player1_count_score) == "1")
    elsif params[:pair]&.key?("player2_count_score")
      @pair.update!(player2_count_score: params.dig(:pair, :player2_count_score) == "1")
    else
      @pair.update!(seeded: params.dig(:pair, :seeded) == "1")
    end
    redirect_to tournament_path(@tournament)
  end

  def bulk_create
    created_count = 0
    errors = []

    bulk_pairs_params.each_with_index do |pair_params, index|
      row_number = index + 1
      player1_id = pair_params[:player1_id].presence
      player2_id = pair_params[:player2_id].presence

      next if player1_id.blank? && player2_id.blank?
      if player1_id.blank? || player2_id.blank?
        errors << "Строка #{row_number}: выберите обоих игроков."
        next
      end

      player1 = @tournament.league.league_users.find_by(id: player1_id)
      player2 = @tournament.league.league_users.find_by(id: player2_id)
      unless player1 && player2
        errors << "Строка #{row_number}: выбранные игроки не найдены в лиге."
        next
      end

      pair = @tournament.pairs.build(player1: player1, player2: player2)
      if pair.save
        created_count += 1
      else
        errors << "Строка #{row_number}: #{pair.errors.full_messages.to_sentence}"
      end
    end

    flash[:notice] = "Добавлено пар: #{created_count}." if created_count.positive?
    flash[:alert] = errors.join(" ") if errors.any?
    flash[:alert] = "Не выбрано ни одной пары." if created_count.zero? && errors.empty?

    redirect_to tournament_path(@tournament)
  end

  def photo_preview
    unless @pair.photo.attached?
      redirect_to tournament_path(@tournament), alert: "У пары нет загруженного фото."
      return
    end

    @preview = true
    @pair1 = @pair
    @pair2 = nil
    @match = PhotoPreviewMatch.new(@pair)
    @match_sets = [
      PhotoPreviewSet.new(6, 4),
      PhotoPreviewSet.new(6, 3)
    ]
    render "matches/result_card", layout: false
  end

  def destroy
    @pair.destroy
    redirect_to tournament_path(@tournament), notice: "Пара успешно удалена."
  end

  private

  def set_tournament
    @tournament = Tournament.find(params[:tournament_id])
  end

  def set_pair
    @pair = @tournament.pairs.find(params[:id])
  end

  def current_league_user
    @current_league_user ||= @tournament.league.league_users.find_by!(user: current_user)
  end

  def partner
    @partner ||= @tournament.league.league_users.find(params.dig(:pair, :player2_id))
  end

  def authorize_league_member!
    @tournament.league.league_users.find_by!(user: current_user)
  rescue ActiveRecord::RecordNotFound
    redirect_to tournament_path(@tournament), alert: "Вы не являетесь участником этой лиги."
  end

  def authorize_registration_open!
    unless @tournament.registration?
      redirect_to tournament_path(@tournament), alert: "Регистрация на этот турнир закрыта."
    end
  end

  def authorize_not_already_registered!
    league_user = current_league_user
    already_in = @tournament.pairs.exists?(player1_id: league_user.id) ||
                 @tournament.pairs.exists?(player2_id: league_user.id)
    if already_in
      redirect_to tournament_path(@tournament), alert: "Вы уже зарегистрированы на этот турнир."
    end
  end

  def notify_partner
    partner_user = partner.user
    return if partner_user == current_user

    Notification.create!(
      user: partner_user,
      notification_type: :tournament_added,
      message: "#{current_user.full_name} добавил(а) вас в турнир «#{@tournament.name}» в лиге «#{@tournament.league.name}»",
      url: tournament_path(@tournament)
    )
  end

  def authorize_league_owner!
    unless @tournament.league.owner == current_user && @tournament.registration?
      redirect_to tournament_path(@tournament), alert: "Удаление пар недоступно."
    end
  end

  def owner_adding_pair?
    params.dig(:pair, :player1_id).present?
  end

  def authorize_owner_for_pair_add!
    unless @tournament.league.owner == current_user
      redirect_to tournament_path(@tournament), alert: "У вас нет прав для выполнения этого действия."
      return
    end
    unless @tournament.registration?
      redirect_to tournament_path(@tournament), alert: "Добавление пар доступно только в период регистрации."
    end
  end

  def authorize_owner_for_set!
    unless @tournament.league.owner == current_user
      redirect_to tournament_path(@tournament), alert: "У вас нет прав для выполнения этого действия."
    end
  end

  def bulk_pairs_params
    pairs = params.dig(:pair_bulk, :pairs)
    return [] unless pairs

    pairs.map do |pair_params|
      next {} unless pair_params.respond_to?(:to_unsafe_h)
      pair_params.to_unsafe_h.symbolize_keys.slice(:player1_id, :player2_id)
    end.compact
  end

  PhotoPreviewSet = Struct.new(:pair1_score, :pair2_score)

  class PhotoPreviewMatch
    def initialize(pair)
      @pair = pair
    end

    def tournament = @pair.tournament
    def winner_id = @pair.id
    def pair1_id = @pair.id
    def pair2_id = nil
    def pair1_score = 2
    def pair2_score = 0
  end
end
