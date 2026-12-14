module Admin
  class FinanceStatistics
    PRESETS = {
      "current_month" => "Этот месяц",
      "previous_month" => "Прошлый месяц",
      "current_year" => "Этот год",
      "all" => "Всё время"
    }.freeze

    Slice = Data.define(:league, :tournaments_count, :amount)
    Result = Data.define(:slices, :total_amount, :total_count, :from, :to, :period)

    def self.call(period: nil, from: nil, to: nil)
      new(period:, from:, to:).call
    end

    def initialize(period:, from:, to:)
      @requested_period = period.to_s
      @from_param = from
      @to_param = to
    end

    def call
      period, from, to = resolved_period
      slices = build_slices(tournament_counts(from, to))

      Result.new(
        slices: slices,
        total_amount: slices.sum(&:amount),
        total_count: slices.sum(&:tournaments_count),
        from: from,
        to: to,
        period: period
      )
    end

    private

    def resolved_period
      case @requested_period
      when "previous_month"
        date = Time.zone.today.prev_month
        [ "previous_month", date.beginning_of_month, date.end_of_month ]
      when "current_year"
        date = Time.zone.today
        [ "current_year", date.beginning_of_year, date.end_of_year ]
      when "all"
        [ "all", nil, nil ]
      when "custom"
        custom_period || current_month
      else
        current_month
      end
    end

    def current_month
      date = Time.zone.today
      [ "current_month", date.beginning_of_month, date.end_of_month ]
    end

    def custom_period
      from = parse_date(@from_param)
      to = parse_date(@to_param)
      return unless from && to

      from, to = to, from if from > to
      [ "custom", from, to ]
    end

    def parse_date(value)
      return if value.blank?

      Date.iso8601(value.to_s)
    rescue Date::Error
      nil
    end

    def tournament_counts(from, to)
      scope = Tournament.all
      if from && to
        scope = scope.where(created_at: from.in_time_zone.beginning_of_day..to.in_time_zone.end_of_day)
      end
      scope.group(:league_id).count
    end

    def build_slices(counts)
      leagues = League.where(id: counts.keys).index_by(&:id)

      counts.filter_map { |league_id, count|
        league = leagues[league_id]
        next unless league && count.positive?

        amount = count * league.price
        next unless amount.positive?

        Slice.new(league: league, tournaments_count: count, amount: amount)
      }.sort_by { |slice| [ -slice.amount, slice.league.name ] }
    end
  end
end
