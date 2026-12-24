require "mini_magick"

module TournamentCards
  class Canvas
    FONT_REGULAR = Rails.root.join("vendor/fonts/NotoSans-Regular.ttf").to_s
    FONT_BOLD = Rails.root.join("vendor/fonts/NotoSans-Bold.ttf").to_s

    def initialize(width, height, background: "#0c1326")
      @width = width
      @height = height
      @background = background
      @ops = []
    end

    def rect(x, y, w, h, fill:, stroke: nil, stroke_width: 1)
      @ops << "fill #{fill}"
      if stroke
        @ops << "stroke #{stroke}"
        @ops << "stroke-width #{stroke_width}"
      else
        @ops << "stroke none"
      end
      @ops << "rectangle #{x},#{y} #{x + w},#{y + h}"
    end

    def round_rect(x, y, w, h, fill:, radius: 10, stroke: nil, stroke_width: 1)
      @ops << "fill #{fill}"
      if stroke
        @ops << "stroke #{stroke}"
        @ops << "stroke-width #{stroke_width}"
      else
        @ops << "stroke none"
      end
      @ops << "roundrectangle #{x},#{y} #{x + w},#{y + h} #{radius},#{radius}"
    end

    def line(x1, y1, x2, y2, stroke:, stroke_width: 2)
      @ops << "fill none"
      @ops << "stroke #{stroke}"
      @ops << "stroke-width #{stroke_width}"
      @ops << "line #{x1},#{y1} #{x2},#{y2}"
    end

    def text(x, y, content, fill:, size:, bold: false, anchor: :start)
      @ops << "stroke none"
      @ops << "fill #{fill}"
      @ops << "font '#{bold ? FONT_BOLD : FONT_REGULAR}'"
      @ops << "font-size #{size}"
      @ops << "text-anchor #{anchor}"
      @ops << "text #{x},#{y} '#{escape(content)}'"
    end

    def save(path)
      mvg_path = "#{path}.mvg"
      File.write(mvg_path, to_mvg)
      MiniMagick.convert do |convert|
        convert << "mvg:#{mvg_path}"
        convert.depth(8)
        convert << path
      end
      path
    ensure
      FileUtils.rm_f(mvg_path) if mvg_path
    end

    def self.truncate(text, max_width, size)
      value = text.to_s
      max_chars = [ (max_width / (size * 0.56)).floor, 1 ].max
      return value if value.length <= max_chars

      "#{value[0, max_chars - 1]}…"
    end

    private

    def to_mvg
      [
        "push graphic-context",
        "viewbox 0 0 #{@width} #{@height}",
        "fill #{@background}",
        "stroke none",
        "rectangle 0,0 #{@width},#{@height}",
        *@ops,
        "pop graphic-context"
      ].join("\n")
    end

    def escape(text)
      text.to_s.gsub("\\", "\\\\\\").gsub("'", "\\\\'")
    end
  end
end
