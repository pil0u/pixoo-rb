#!/usr/bin/env ruby

# Test if Device/SetAlarm actually works by verifying with cloud API

require "net/http"
require "json"
require "digest"

DEVICE_IP = "192.168.1.4"
DEVICE_ID = Integer(ENV.fetch("DIVOOM_DEVICE_ID"))
USER_ID = Integer(ENV.fetch("DIVOOM_USER_ID"))

# Get cloud token
def get_token
  http = Net::HTTP.new("appin.divoom-gz.com", 443)
  http.use_ssl = true
  http.read_timeout = 10
  
  req = Net::HTTP::Post.new("/UserLogin")
  req.body = JSON.dump({
    "Email" => ENV.fetch("DIVOOM_EMAIL"),
    "Password" => Digest::MD5.hexdigest(ENV.fetch("DIVOOM_PASSWORD")),
    "CountryISOCode" => "FR",
    "Language" => "en",
    "TimeZone" => "1"
  })
  
  response = http.request(req)
  result = JSON.parse(response.body)
  result["Token"]
end

def local_request(command, payload = {})
  http = Net::HTTP.new(DEVICE_IP, 80)
  http.read_timeout = 5
  req = Net::HTTP::Post.new("/post")
  req.body = JSON.dump(payload.merge("Command" => command))
  response = http.request(req)
  JSON.parse(response.body)
end

def cloud_request(command, token, payload = {})
  http = Net::HTTP.new("appin.divoom-gz.com", 443)
  http.use_ssl = true
  http.read_timeout = 10
  
  req = Net::HTTP::Post.new("/#{command}")
  req.body = JSON.dump(payload.merge(
    "Token" => token,
    "UserId" => USER_ID,
    "DeviceId" => DEVICE_ID
  ))
  
  response = http.request(req)
  JSON.parse(response.body)
end

puts "=" * 70
puts "LOCAL ALARM COMMAND VERIFICATION"
puts "=" * 70

# Get token
puts "\n1. Getting cloud token..."
token = get_token
puts "   Token: #{token ? '✅ obtained' : '❌ failed'}"

# Get current alarms from cloud
puts "\n2. Getting current alarms from CLOUD..."
cloud_alarms = cloud_request("Alarm/Get", token)
puts "   Response: #{JSON.pretty_generate(cloud_alarms)}"

# Note the current alarm 0 state
if cloud_alarms["AlarmList"] && cloud_alarms["AlarmList"].length > 0
  alarm0 = cloud_alarms["AlarmList"].find { |a| a["Id"] == 0 }
  current_time = alarm0 ? alarm0["AlarmTime"] : "unknown"
  puts "\n   Current Alarm 0 time: #{current_time} minutes from midnight"
end

# Now try to set alarm via LOCAL API
# Use a distinctive time so we can verify
test_time = 777  # 12:57 (777 minutes from midnight)

puts "\n3. Setting alarm via LOCAL Device/SetAlarm..."
puts "   Setting AlarmTime to #{test_time} (#{test_time / 60}:#{format('%02d', test_time % 60)})"

local_result = local_request("Device/SetAlarm", {
  "AlarmId" => 0,
  "AlarmTime" => test_time,
  "AlarmWeek" => 62,  # Mon-Fri
  "AlarmStatus" => 0  # Disabled for safety
})
puts "   Local response: #{JSON.generate(local_result)}"

# Wait a moment for potential sync
puts "\n4. Waiting 3 seconds for potential cloud sync..."
sleep 3

# Check cloud again
puts "\n5. Getting alarms from CLOUD again..."
cloud_alarms2 = cloud_request("Alarm/Get", token)
puts "   Response: #{JSON.pretty_generate(cloud_alarms2)}"

if cloud_alarms2["AlarmList"] && cloud_alarms2["AlarmList"].length > 0
  alarm0_new = cloud_alarms2["AlarmList"].find { |a| a["Id"] == 0 }
  new_time = alarm0_new ? alarm0_new["AlarmTime"] : "unknown"
  puts "\n   New Alarm 0 time: #{new_time} minutes from midnight"
  
  if new_time == test_time
    puts "\n   🎉 SUCCESS! Local Device/SetAlarm WORKS!"
  elsif new_time == current_time
    puts "\n   ❌ No change detected - local command may have been ignored"
  else
    puts "\n   ⚠️  Time changed but not to expected value"
  end
else
  puts "\n   Could not verify - no alarms in cloud response"
end

# Try Device/GetAlarm locally again
puts "\n6. Local Device/GetAlarm (checking full response)..."
local_get = local_request("Device/GetAlarm", { "AlarmId" => 0 })
puts "   Response: #{JSON.pretty_generate(local_get)}"

puts "\n" + "=" * 70
