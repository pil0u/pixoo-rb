#!/usr/bin/env ruby

# Test various local HTTP commands to see what works
# Try to find undocumented alarm commands or tools

require "net/http"
require "json"

DEVICE_IP = "192.168.1.4"

def local_request(command, payload = {})
  http = Net::HTTP.new(DEVICE_IP, 80)
  http.read_timeout = 5
  http.open_timeout = 5
  
  req = Net::HTTP::Post.new("/post")
  req.body = JSON.dump(payload.merge("Command" => command))
  
  response = http.request(req)
  result = JSON.parse(response.body)
  [result, result["error_code"] == 0]
rescue => e
  [{ "error" => e.message }, false]
end

def test_command(command, payload = {}, description = nil)
  result, success = local_request(command, payload)
  status = success ? "✅" : "❌"
  puts "#{status} #{command}"
  puts "   #{description}" if description
  if success
    puts "   Response: #{JSON.generate(result)[0..100]}..."
  else
    error = result["error_code"] || result["error"]
    puts "   Error: #{error}"
  end
  puts
  success
end

puts "=" * 70
puts "LOCAL HTTP API COMMAND DISCOVERY"
puts "Device: #{DEVICE_IP}"
puts "=" * 70
puts

# Known working commands
puts "--- KNOWN WORKING COMMANDS ---"
test_command("Device/GetDeviceTime")
test_command("Channel/GetIndex")
test_command("Channel/GetAllConf")

# Try alarm-related commands with different names/formats
puts "--- ALARM-RELATED COMMANDS ---"

# The cloud uses "Alarm/Get" but maybe local uses something different
test_command("Alarm/Get", {}, "Standard cloud command")
test_command("Tools/GetAlarm", {}, "Maybe under Tools?")
test_command("Device/GetAlarm", {}, "Maybe under Device?")
test_command("Sys/GetAlarm", {}, "Maybe under Sys?")

# Try with different parameter formats
test_command("Alarm/Get", { "DeviceId" => Integer(ENV.fetch("DIVOOM_DEVICE_ID")) }, "With DeviceId")

# Try tool commands that might include alarm
puts "--- TOOL COMMANDS ---"
test_command("Tools/SetTimer", { "Minute" => 1, "Second" => 0, "Status" => 0 }, "Timer tool")
test_command("Tools/SetStopWatch", { "Status" => 0 }, "Stopwatch")
test_command("Tools/SetScoreBoard", { "RedScore" => 0, "BlueScore" => 0 }, "Scoreboard")
test_command("Tools/SetNoiseStatus", { "NoiseStatus" => 0 }, "Noise meter")

# Try getting all device info
puts "--- DEVICE INFO ---"
test_command("Sys/GetConf", {}, "System config")
test_command("Device/GetAllConf", {}, "All device config")
test_command("Device/GetSettings", {}, "Device settings")

# Try setting a countdown (this is close to an alarm)
puts "--- COUNTDOWN (CLOSEST TO ALARM) ---"
test_command("Tools/SetTimer", { 
  "Minute" => 0, 
  "Second" => 30, 
  "Status" => 1  # 1 = start
}, "Set 30 second countdown")

puts "=" * 70
puts "SUMMARY"
puts "=" * 70
puts "The local HTTP API at http://#{DEVICE_IP}/post only supports a subset"
puts "of commands. Alarm commands appear to be cloud-only."
puts
puts "For alarm functionality, options are:"
puts "1. Use the cloud API (requires authentication)"
puts "2. Use Bluetooth with the binary protocol"
puts "3. Set up an ESP32 proxy running esp32-divoom"
