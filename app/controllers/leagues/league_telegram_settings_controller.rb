class Leagues::LeagueTelegramSettingsController < ApplicationController
  before_action :set_league
  before_action :authorize_owner!

  def create
    @setting = @league.build_league_telegram_setting(setting_params)

    if @setting.save
      redirect_to league_path(@league, tab: "settings", anchor: "settings"), notice: "Настройки Telegram сохранены."
    else
      redirect_to league_path(@league, tab: "settings", anchor: "settings"), alert: setting_error_alert
    end
  end

  def update
    @setting = @league.league_telegram_setting

    if @setting.update(setting_params)
      redirect_to league_path(@league, tab: "settings", anchor: "settings"), notice: "Настройки Telegram сохранены."
    else
      redirect_to league_path(@league, tab: "settings", anchor: "settings"), alert: setting_error_alert
    end
  end

  def send_test
    @setting = @league.league_telegram_setting

    unless @setting&.chat_id.present?
      return redirect_to league_path(@league, tab: "settings", anchor: "settings"), alert: "Сначала укажите ID чата."
    end

    thread_id = case params[:thread]
    when "match_results" then @setting.match_results_thread_id
    end

    response = TelegramBotService.send_message(chat_id: @setting.chat_id, text: "👋 Тестовое сообщение от ПАДЕЛ Пульт", thread_id: thread_id)

    if response&.is_a?(Net::HTTPSuccess)
      redirect_to league_path(@league, tab: "settings", anchor: "settings"), notice: "Тестовое сообщение отправлено."
    else
      redirect_to league_path(@league, tab: "settings", anchor: "settings"), alert: "Не удалось отправить сообщение. Проверьте ID чата и токен бота."
    end
  end

  def generate_link_code
    TelegramLinkCode.issue!(league: @league, purpose: TelegramLinkCode::PURPOSE_CHAT)

    redirect_to(
      league_path(@league, tab: "settings", anchor: "settings"),
      notice: "Код создан на 10 минут."
    )
  end

  private

  def set_league
    @league = League.find(params[:league_id])
  end

  def authorize_owner!
    redirect_to leagues_path, alert: "Нет доступа." unless @league.owner == current_user
  end

  def setting_params
    params.require(:league_telegram_setting).permit(
      :chat_id,
      :match_results_thread_id
    )
  end

  def setting_error_alert
    @setting.errors.full_messages.to_sentence.presence || "Не удалось сохранить настройки."
  end
end
