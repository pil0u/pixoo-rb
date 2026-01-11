require "net/http"
require "json"
require "socket"

module Pixoo
  class Device
    class << self
      # Scan local network for devices (no internet required)
      def scan
        subnet = Socket.ip_address_list.find(&:ipv4_private?).ip_address.split(".")[0..2].join(".")

        threads = (1..254).map do |i|
          Thread.new { probe("#{subnet}.#{i}") }
        end

        threads.map(&:value).filter_map { new(_1) if _1 }
      end

      # Fetch devices via Divoom cloud (requires internet)
      def from_cloud
        http = Net::HTTP.new("app.divoom-gz.com", 443)
        http.use_ssl = true
        response = http.request(Net::HTTP::Post.new("/Device/ReturnSameLANDevice"))
        JSON.parse(response.body)["DeviceList"].map { new(_1["DevicePrivateIP"]) }
      end

      private

      def probe(ip)
        Net::HTTP.start(ip, 80, open_timeout: 0.5, read_timeout: 0.5) do |http|
          response = http.post("/post", '{"Command":"Device/GetDeviceTime"}')
          return ip if response.is_a?(Net::HTTPOK)
        end
      rescue
        nil
      end
    end

    attr_reader :ip

    def initialize(ip)
      @ip = ip
    end

    def settings
      post({ "Command" => "Channel/GetAllConf" })
    end

    def time
      post({ "Command" => "Device/GetDeviceTime" })
    end

    def clear_all_text
      post({ "Command" => "Draw/ClearHttpText" })
    end

    def channel
      post({ "Command" => "Channel/GetIndex" })
    end

    def set_weather_area lat, lon
      post({ "Command" => "Sys/LogAndLat", "Longitude" => lon, "Latitude" => lat })
    end

    def set_brightness number
      raise ArgumentError if number < 0 || number > 100
      post({ "Command" => "Channel/SetBrightness", "Brightness" => number })
    end

    def countdown min, sec, start
      post({ "Command" => "Tools/SetTimer", "Minute" => min, "Second" => sec, "Status" => (start ? 1 : 0) })
    end

    def stopwatch cmd
      number = case cmd
      when :start then 1
      when :stop then 0
      when :reset then 2
      else
        raise ArgumentError
      end
      post({ "Command" => "Tools/SetStopWatch", "Status" => number })
    end

    def scoreboard blue:, red:
      post({ "Command" => "Tools/SetScoreBoard", "BlueScore" => blue, "RedScore" => red })
    end

    def noise status
      number = case status
      when :start then 1
      when :stop then 0
      else
        raise ArgumentError
      end
      post({ "Command" => "Tools/SetNoiseStatus", "NoiseStatus" => number })
    end

    ##
    # Set the channel:
    #
    # 0: Faces
    # 1: Cloud Channel
    # 2: Visualizer
    # 3: Custom
    # 4: Black Screen
    def set_channel number
      raise ArgumentError if number < 0 || number > 4
      post({ "Command" => "Channel/SetIndex", "SelectIndex" => number })
    end

    def select_custom_page number
      raise ArgumentError if number < 0 || number > 2
      post({ "Command" => "Channel/SetCustomPageIndex", "CustomPageIndex" => number })
    end

    def send_animation images, id: current_image_id
      images.each_with_index do |img, i|
        res = post({ "Command" => "Draw/SendHttpGif",
          "PicNum" => images.length,
          "PicWidth" => img.size,
          "PicOffset" => i,
          "PicSpeed" => img.speed,
          "PicID" => id,
          "PicData" => img.encoded_data
        })
        raise unless res["error_code"].zero?
      end
    end

    def reset_images
      post({ "Command" => "Draw/ResetHttpGifId" })
    end

    def current_image_id
      post({ "Command" => "Draw/GetHttpGifId" })["PicId"]
    end

    ##
    # Send text to the sign.
    #
    # "text_width" is "number of pixels the text can use, wide"
    # "font" can only be 0 - 7
    # "align": 1 left, 2 middle, 3 right
    def send_text text, x:, y:, dir: 0, font: 0, text_width: 64, color: "#FFFFFF", align: 1, id: 1, scroll_speed: 20
      post({
        "Command" => "Draw/SendHttpText",
        "LcdId" => 0,
        "TextId" => id,
        "x" => x,
        "y" => y,
        "dir" => dir,
        "font" => font,
        "TextWidth" => text_width,
        "speed" => scroll_speed,
        "TextString" => text,
        "color" => color,
        "align" => align
      })
    end

    def new_display_item id:, type:, x:, y:, dir:, font:, width:, height:, string: nil, speed:, color:, update_time: nil, align: 1
      DisplayItem.new id, type, x, y, dir, font, width, height, string, speed, color, update_time, align
    end

    def send_display_list items
      post({ "Command" => "Draw/SendHttpItemList", "ItemList" => items.map(&:to_json_hash) })
    end

    private

    def post data
      http = Net::HTTP.new(ip, 80)
      req = Net::HTTP::Post.new("/post")
      req.body = JSON.dump data
      response = http.request(req)
      JSON.parse(response.body)
    end
  end
end
