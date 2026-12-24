class Admin::StatisticsController < Admin::BaseController
  def index
    @finance = Admin::FinanceStatistics.call(period: params[:period], from: params[:from], to: params[:to])
  end
end
