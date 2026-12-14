#!/usr/bin/env ruby

# Investigate Device/GetAlarm and Device/SetAlarm commands

require "net/http"
require "json"

DEVICE_IP = "192.168.1.4"

def local_request(command, payload = {})
  http = Net::HTTP.new(DEVICE_IP, 80)
  http.read_timeout = 5
  http.open_timeout = 5
  
  req = Net::HTTP::Post.new("/post")
  body = payload.merge("Command" => command)
  req.body = JSON.dump(body)
  
  puts "   Request: #{JSON.generate(body)}"
  
  response = http.request(req)
  result = JSON.parse(response.body)
  puts "   Response: #{JSON.pretty_generate(result)}"
  result
rescue => e
  puts "   Error: #{e.message}"
  { "error" => e.message }
end

puts "=" * 70
puts "DEVICE ALARM COMMAND INVESTIGATION"
puts "=" * 70

# Test Device/GetAlarm with no parameters
puts "\n" + "-" * 70
puts "TEST 1: Device/GetAlarm (no params)"
puts "-" * 70
local_request("Device/GetAlarm")

# Test Device/GetAlarm with AlarmId
puts "\n" + "-" * 70
puts "TEST 2: Device/GetAlarm with AlarmId"
puts "-" * 70
local_request("Device/GetAlarm", { "AlarmId" => 0 })
local_request("Device/GetAlarm", { "AlarmId" => 1 })

# Test Device/SetAlarm
puts "\n" + "-" * 70
puts "TEST 3: Device/SetAlarm"
puts "-" * 70
local_request("Device/SetAlarm", {
  "AlarmId" => 0,
  "AlarmTime" => 450,  # 7:30 AM = 450 minutes
  "AlarmWeek" => 62,   # Mon-Fri (binary: 0111110)
  "AlarmStatus" => 0   # Disabled
})

# Try alternate param names based on cloud API
puts "\n" + "-" * 70
puts "TEST 4: Device/SetAlarm (cloud-style params)"
puts "-" * 70
local_request("Device/SetAlarm", {
  "Id" => 0,
  "Time" => "07:30",
  "Week" => 62,
  "Status" => 0
})

# Try Tools/SetAlarm
puts "\n" + "-" * 70
puts "TEST 5: Tools/SetAlarm"
puts "-" * 70
local_request("Tools/SetAlarm", {
  "AlarmId" => 0,
  "AlarmTime" => 450,
  "AlarmWeek" => 62,
  "AlarmStatus" => 0
})

# Try Sys/SetAlarm
puts "\n" + "-" * 70
puts "TEST 6: Sys/SetAlarm"
puts "-" * 70
local_request("Sys/SetAlarm", {
  "AlarmId" => 0,
  "AlarmTime" => 450,
  "AlarmWeek" => 62,
  "AlarmStatus" => 0
})

# Try Device/Alarm variants
puts "\n" + "-" * 70
puts "TEST 7: Other Device/Alarm variants"
puts "-" * 70
local_request("Device/Alarm", { "Action" => "Get" })
local_request("Device/AlarmGet")
local_request("Device/AlarmSet", { "AlarmId" => 0, "AlarmTime" => 450 })

puts "\n" + "=" * 70
puts "DONE"
puts "=" * 70
