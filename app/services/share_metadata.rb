class ShareMetadata
  APP_NAME = "ПАДЕЛ Пульт"
  APP_DESCRIPTION = "Пульт для лиг и турниров по паделу: регистрация, сетка, счёт и экран в клубе."
  DESCRIPTION_LIMIT = 200

  TYPE_LABELS = {
    "olympic" => "Олимпийский",
    "round_robin" => "Круговой",
    "mixed" => "Смешанный",
    "americano" => "Американо"
  }.freeze

  STATUS_LABELS = {
    "draft" => "Черновик",
    "registration" => "Регистрация",
    "active" => "Активный",
    "completed" => "Завершён",
    "cancelled" => "Отменён"
  }.freeze

  attr_reader :title, :document_title, :description, :image_url, :page_url

  def self.for_app(context)
    new(
      title: APP_NAME,
      document_title: APP_NAME,
      description: APP_DESCRIPTION,
      image_url: icon_url(context),
      page_url: current_page_url(context)
    )
  end

  def self.for_league(league, context)
    new(
      title: league.name,
      document_title: "#{league.name} — #{APP_NAME}",
      description: league_description(league),
      image_url: image_url_for(league.logo, context),
      page_url: context.league_url(league)
    )
  end

  def self.for_tournament(tournament, context, page_url:)
    new(
      title: tournament.name,
      document_title: "#{tournament.name} — #{APP_NAME}",
      description: tournament_description(tournament),
      image_url: tournament_image_url(tournament, context),
      page_url: page_url
    )
  end

  def initialize(title:, document_title:, description:, image_url:, page_url:)
    @title = title
    @document_title = document_title
    @description = description
    @image_url = image_url
    @page_url = page_url
  end

  def self.league_description(league)
    facts = []
    if (name = public_name(league.owner))
      facts << "Организатор: #{name}"
    end

    published = league.tournaments.where.not(status: :draft).count
    facts << tournaments_count_label(published) if published.positive?

    lead = strip(league.description).presence || "Лига по паделу «#{league.name}»"
    sentence([ lead, *facts ])
  end

  def self.tournament_description(tournament)
    facts = [
      "Лига «#{tournament.league.name}»",
      tournament.club&.name,
      ApplicationController.helpers.tournament_date_range(tournament),
      TYPE_LABELS.fetch(tournament.type, tournament.type),
      STATUS_LABELS.fetch(tournament.status, tournament.status)
    ].compact_blank

    sentence([ strip(tournament.description), facts.join(" · ") ])
  end

  def self.sentence(parts)
    text = parts.compact_blank.map { |part| part.sub(/[.!\s]+\z/, "") }.join(". ")
    truncate("#{text}.")
  end

  def self.tournaments_count_label(count)
    word = ApplicationController.helpers.ru_plural(count, "турниров", "турнир", "турнира")
    "#{count} #{word}"
  end

  def self.public_name(user)
    return if user.blank?

    [ user.first_name, user.last_name ].compact.map(&:strip).reject(&:blank?).join(" ").presence
  end

  def self.strip(text)
    ActionController::Base.helpers.strip_tags(text.to_s).squish.presence
  end

  def self.truncate(text)
    return text if text.length <= DESCRIPTION_LIMIT

    shortened = text[0, DESCRIPTION_LIMIT - 1].sub(/\s+\S*\z/, "").sub(/[.,·\s]+\z/, "")
    "#{shortened}…"
  end

  def self.tournament_image_url(tournament, context)
    if tournament.league.logo.attached?
      image_url_for(tournament.league.logo, context)
    elsif tournament.club&.logo&.attached?
      image_url_for(tournament.club.logo, context)
    else
      icon_url(context)
    end
  end

  def self.image_url_for(attachment, context)
    return icon_url(context) unless attachment&.attached?

    context.rails_blob_url(attachment, disposition: "inline")
  end

  def self.icon_url(context)
    "#{context.request.base_url}/icon.png"
  end

  def self.current_page_url(context)
    context.request.original_url.to_s.split("?").first.split("#").first
  end

  private_class_method :league_description, :tournament_description, :sentence,
                       :tournaments_count_label, :public_name, :strip, :truncate,
                       :tournament_image_url, :image_url_for, :icon_url, :current_page_url
end
