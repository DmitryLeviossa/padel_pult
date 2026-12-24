class Admin::BotRequestsController < Admin::BaseController
  BOT_REQUESTS_PER_PAGE = 100

  def index
    @bot_requests_current_page = [params[:bot_page].to_i, 1].max
    @bot_requests_total_pages = [(@admin_bot_requests_count.to_f / BOT_REQUESTS_PER_PAGE).ceil, 1].max
    @bot_requests_current_page = [@bot_requests_current_page, @bot_requests_total_pages].min
    @bot_requests = TelegramBotRequest.order(requested_at: :desc, id: :desc)
                                      .limit(BOT_REQUESTS_PER_PAGE)
                                      .offset((@bot_requests_current_page - 1) * BOT_REQUESTS_PER_PAGE)
  end

  def clear
    TelegramBotRequest.delete_all
    redirect_to admin_bot_requests_path, notice: "Логи бота удалены."
  end

  def destroy
    bot_request = TelegramBotRequest.find_by(id: params[:id])

    if bot_request
      bot_request.destroy
      redirect_to admin_bot_requests_path(bot_page: params[:bot_page]), notice: "Запись лога удалена."
    else
      redirect_to admin_bot_requests_path(bot_page: params[:bot_page]), alert: "Запись лога не найдена."
    end
  end
end
