#!/usr/bin/env ruby

require "net/http"
require "json"

DEVICE_IP = "192.168.1.4"
DEVICE_ID = Integer(ENV.fetch("DIVOOM_DEVICE_ID"))
USER_ID = Integer(ENV.fetch("DIVOOM_USER_ID"))

# Helper to send local command
def local_request(command, payload = {})
  http = Net::HTTP.new(DEVICE_IP, 80)
  http.read_timeout = 5
  http.open_timeout = 5
  
  req = Net::HTTP::Post.new("/post")
  req.body = JSON.dump(payload.merge("Command" => command))
  
  response = http.request(req)
  JSON.parse(response.body)
rescue => e
  { "error" => e.message }
end

# Helper to send cloud command
def cloud_request(command, token, payload = {})
  http = Net::HTTP.new("appin.divoom-gz.com", 443)
  http.use_ssl = true
  http.read_timeout = 10
  http.open_timeout = 10
  
  req = Net::HTTP::Post.new("/#{command}")
  req.body = JSON.dump(payload.merge(
    "Command" => command,
    "Token" => token,
    "UserId" => USER_ID,
    "DeviceId" => DEVICE_ID
  ))
  
  response = http.request(req)
  JSON.parse(response.body)
rescue => e
  { "error" => e.message }
end

# Get a fresh token by logging in
def get_token
  http = Net::HTTP.new("appin.divoom-gz.com", 443)
  http.use_ssl = true
  
  req = Net::HTTP::Post.new("/UserLogin")
  req.body = JSON.dump({
    "Command" => "UserLogin",
    "CountryISOCode" => "FR",
    "Email" => ENV.fetch("DIVOOM_EMAIL"),
    "Password" => ENV.fetch("DIVOOM_PASSWORD_MD5"),
    "TimeZone" => "+1",
    "Language" => "en"
  })
  
  response = JSON.parse(http.request(req).body)
  if response["ReturnCode"] == 0
    response["Token"]
  else
    nil
  end
end

puts "=" * 60
puts "Testing Alarm commands (Local vs Cloud)"
puts "=" * 60

# Get a fresh token
puts "\n🔑 Getting cloud token..."
token = get_token
if token
  puts "   ✅ Got token: #{token}"
else
  puts "   ❌ Failed to get token"
  exit 1
end

# =============================================
# TEST 1: Alarm/Get - LOCAL
# =============================================
puts "\n" + "-" * 60
puts "TEST 1: Alarm/Get (LOCAL → #{DEVICE_IP})"
puts "-" * 60

result = local_request("Alarm/Get")
puts "   Raw response: #{result.inspect}"
if result["error"]
  puts "   ❌ Error: #{result["error"]}"
  puts "   Status: DOES NOT WORK LOCALLY"
elsif result["error_code"] == 0 || result["ReturnCode"] == 0
  puts "   ✅ Success!"
  puts "   Response: #{JSON.pretty_generate(result)}"
  puts "   Status: WORKS LOCALLY"
elsif result["error_code"].is_a?(String) && result["error_code"].include?("illegal")
  puts "   ❌ Device doesn't recognize this command"
  puts "   Status: DOES NOT WORK LOCALLY (Cloud-only command)"
else
  puts "   ⚠️  Returned but with error code"
  puts "   Response: #{JSON.pretty_generate(result)}"
  puts "   Status: CHECK RESPONSE"
end

# =============================================
# TEST 2: Alarm/Get - CLOUD
# =============================================
puts "\n" + "-" * 60
puts "TEST 2: Alarm/Get (CLOUD API)"
puts "-" * 60

result = cloud_request("Alarm/Get", token)
puts "   Raw response: #{JSON.pretty_generate(result)}"
if result["error"]
  puts "   ❌ Error: #{result["error"]}"
  puts "   Status: FAILED"
elsif result["error_code"] == 0 || result["ReturnCode"] == 0
  puts "   ✅ Success!"
  alarms = result["AlarmList"] || []
  puts "   Found #{alarms.length} alarms"
  alarms.each do |alarm|
    time_mins = alarm["AlarmTime"] || 0
    hours = time_mins / 60
    mins = time_mins % 60
    puts "   - #{alarm["AlarmName"]}: #{format("%02d:%02d", hours, mins)} (status: #{alarm["AlarmStatus"]})"
  end
  puts "   Status: WORKS VIA CLOUD"
else
  puts "   ⚠️  Returned but with error code"
  puts "   Response: #{JSON.pretty_generate(result)}"
  puts "   Status: CHECK RESPONSE"
end

# =============================================
# TEST 3: Alarm/Set - LOCAL
# =============================================
puts "\n" + "-" * 60
puts "TEST 3: Alarm/Set (LOCAL → #{DEVICE_IP})"
puts "-" * 60

# Try to set alarm 1 with minimal change (just toggle status off if on, or on if off)
alarm_payload = {
  "AlarmId" => 1,
  "AlarmName" => "Test Alarm",
  "AlarmTime" => 420,       # 7:00 AM (420 minutes from midnight)
  "AlarmWeek" => 0,         # No repeat
  "AlarmStatus" => 0,       # Disabled
  "AlarmType" => 0,
  "AlarmVolume" => 50,
  "AlarmRepeat" => 10,
  "AlarmImageFileId" => "",
  "AlarmImagePixelId" => "",
  "AlarmRingId" => 0
}

result = local_request("Alarm/Set", alarm_payload)
puts "   Raw response: #{result.inspect}"
if result["error"]
  puts "   ❌ Error: #{result["error"]}"
  puts "   Status: DOES NOT WORK LOCALLY"
elsif result["error_code"] == 0 || result["ReturnCode"] == 0
  puts "   ✅ Success!"
  puts "   Response: #{JSON.pretty_generate(result)}"
  puts "   Status: WORKS LOCALLY"
elsif result["error_code"].is_a?(String) && result["error_code"].include?("illegal")
  puts "   ❌ Device doesn't recognize this command"
  puts "   Status: DOES NOT WORK LOCALLY (Cloud-only command)"
else
  puts "   ⚠️  Returned but with error code"
  puts "   Response: #{JSON.pretty_generate(result)}"
  puts "   Status: CHECK RESPONSE"
end

# =============================================
# TEST 4: Alarm/Set - CLOUD
# =============================================
puts "\n" + "-" * 60
puts "TEST 4: Alarm/Set (CLOUD API)"
puts "-" * 60

# First get existing alarm to use its data
get_result = cloud_request("Alarm/Get", token)
existing_alarm = nil
if get_result["AlarmList"] && get_result["AlarmList"].any?
  existing_alarm = get_result["AlarmList"].first
  puts "   Using existing alarm: #{existing_alarm.inspect}"
end

if existing_alarm
  # Use existing alarm data but toggle status
  cloud_alarm_payload = existing_alarm.merge({
    "AlarmStatus" => (existing_alarm["AlarmStatus"] == 1 ? 0 : 0)  # Keep disabled for safety
  })
  result = cloud_request("Alarm/Set", token, cloud_alarm_payload)
else
  result = cloud_request("Alarm/Set", token, alarm_payload)
end

puts "   Raw response: #{result.inspect}"
if result["error"]
  puts "   ❌ Error: #{result["error"]}"
  puts "   Status: FAILED"
elsif result["error_code"] == 0 || result["ReturnCode"] == 0
  puts "   ✅ Success!"
  puts "   Response: #{JSON.pretty_generate(result)}"
  puts "   Status: WORKS VIA CLOUD"
else
  puts "   ⚠️  Returned but with error code"
  puts "   Response: #{JSON.pretty_generate(result)}"
  puts "   Status: CHECK RESPONSE (may need specific conditions)"
end

# =============================================
# SUMMARY
# =============================================
puts "\n" + "=" * 60
puts "SUMMARY"
puts "=" * 60
puts "Run complete. Update api_status.html based on results above."
