module Pixoo
  module Utils
    def hsv_to_rgb h, s, v
      # h: 0.0 to 1.0 (hue)
      # s: 0.0 to 1.0 (saturation)
      # v: 0.0 to 1.0 (value/brightness)

      c = v * s
      x = c * (1 - ((h * 6) % 2 - 1).abs)
      m = v - c

      r, g, b = case (h * 6).floor
      when 0 then [c, x, 0]
      when 1 then [x, c, 0]
      when 2 then [0, c, x]
      when 3 then [0, x, c]
      when 4 then [x, 0, c]
      when 5 then [c, 0, x]
      else [0, 0, 0]
      end

      [(r + m) * 255, (g + m) * 255, (b + m) * 255].map(&:round)
    end
    module_function :hsv_to_rgb

    def rainbow_color row, total_rows = 64
      # Map row to hue: 0 (red) to 0.75 (violet)
      # 0.75 = 270 degrees, stops before wrapping back to red
      hue = row.to_f / (total_rows - 1) * 0.75
      hsv_to_rgb(hue, 1.0, 1.0)
    end
    module_function :rainbow_color
  end
end
