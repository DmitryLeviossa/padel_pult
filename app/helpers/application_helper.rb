module ApplicationHelper
  RU_MONTHS = %w[января февраля марта апреля мая июня июля августа сентября октября ноября декабря].freeze

  # ru_plural(5, "очков", "очко", "очка") → "очков"
  def ru_plural(n, form5, form1, form2_4)
    n      = n.to_i.abs
    mod10  = n % 10
    mod100 = n % 100
    if mod100 >= 11 && mod100 <= 19 then form5
    elsif mod10 == 1                 then form1
    elsif mod10 >= 2 && mod10 <= 4  then form2_4
    else                                  form5
    end
  end

  FINANCE_PIE_COLORS = %w[
    #4dabf7 #69db7c #ffd43b #ff8787 #da77f2 #ffa94d
    #63e6be #748ffc #f783ac #a9e34b #66d9e8 #e599f7
  ].freeze

  def rubles(amount)
    number_to_currency(amount.to_i, unit: "₽", format: "%n %u", delimiter: " ", precision: 0)
  end

  def tournaments_label(count)
    "#{count} #{ru_plural(count, "турниров", "турнир", "турнира")}"
  end

  def finance_pie_color(index)
    FINANCE_PIE_COLORS[index % FINANCE_PIE_COLORS.length]
  end

  def finance_pie_svg(slices)
    total = slices.sum(&:amount)
    return "".html_safe if total.zero?

    size = 220
    center = size / 2.0
    radius = 96
    shapes = if slices.one?
      [ pie_circle(center, radius, 0, slices.first) ]
    else
      angle = -Math::PI / 2
      slices.each_with_index.map do |slice, index|
        sweep = 2 * Math::PI * slice.amount / total.to_f
        shape = pie_wedge(center, radius, angle, angle + sweep, index, slice)
        angle += sweep
        shape
      end
    end

    tag.svg(
      xmlns: "http://www.w3.org/2000/svg",
      viewBox: "0 0 #{size} #{size}",
      class: "finance-pie w-100",
      role: "img",
      aria: { label: "Доход по лигам" }
    ) { safe_join(shapes) }
  end

  def ru_date(date)
    "#{date.day} #{RU_MONTHS[date.month - 1]} #{date.year} г."
  end

  def ru_datetime(datetime)
    "#{datetime.day} #{RU_MONTHS[datetime.month - 1]} #{datetime.year} г., #{datetime.strftime('%H:%M')}"
  end

  def current_share_meta
    @share_metadata || (@current_share_meta ||= ShareMetadata.for_app(self))
  end

  def tournament_date_range(tournament)
    s = tournament.start_date
    e = tournament.end_date

    if s.to_date == e.to_date
      "#{ru_datetime(s)} - #{e.strftime('%H:%M')}"
    elsif s.year == e.year && s.month == e.month
      "#{s.strftime('%-d')}-#{ru_date(e.to_date)}"
    else
      "#{ru_datetime(s)} — #{ru_datetime(e)}"
    end
  end

  private

  def pie_circle(center, radius, index, slice)
    tag.circle(cx: center, cy: center, r: radius, fill: finance_pie_color(index), style: pie_stroke) do
      tag.title("#{slice.league.name}: #{rubles(slice.amount)}")
    end
  end

  def pie_wedge(center, radius, start_angle, end_angle, index, slice)
    tag.path(d: pie_wedge_path(center, radius, start_angle, end_angle), fill: finance_pie_color(index), style: pie_stroke) do
      tag.title("#{slice.league.name}: #{rubles(slice.amount)}")
    end
  end

  def pie_wedge_path(center, radius, start_angle, end_angle)
    large = (end_angle - start_angle) > Math::PI ? 1 : 0
    start_x = center + radius * Math.cos(start_angle)
    start_y = center + radius * Math.sin(start_angle)
    end_x = center + radius * Math.cos(end_angle)
    end_y = center + radius * Math.sin(end_angle)

    format(
      "M %.2f %.2f L %.2f %.2f A %.2f %.2f 0 %d 1 %.2f %.2f Z",
      center, center, start_x, start_y, radius, radius, large, end_x, end_y
    )
  end

  def pie_stroke
    "stroke: var(--bs-card-bg); stroke-width: 2px;"
  end
end
