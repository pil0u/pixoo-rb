require "net/http"
require "json"

$stdout.sync = true

USER_ID = Integer(ENV.fetch("DIVOOM_USER_ID"))
TOKEN = Integer(ENV.fetch("DIVOOM_TOKEN"))

http = Net::HTTP.new("appin.divoom-gz.com", 443)
http.use_ssl = true

INTERVAL = 1 # seconds

start_time = Time.now
token_time = Time.at(TOKEN)
check_count = 0

puts "Testing token expiry for UserId #{USER_ID}"
puts "Token: #{TOKEN} (created at #{token_time})"
puts "Started monitoring at #{start_time}"
puts "Checking every #{INTERVAL} seconds"
puts "Press Ctrl+C to stop"
puts "-" * 50

loop do
  req = Net::HTTP::Post.new("/Device/GetListV2")
  req.body = JSON.dump({
    "UserId" => USER_ID,
    "Token" => TOKEN
  })
  
  response = JSON.parse(http.request(req).body)
  age_seconds = Time.now.to_i - TOKEN
  age_minutes = (age_seconds / 60.0).round(1)
  check_count += 1
  
  if response["ReturnCode"] == 0
    puts "#{Time.now.strftime('%H:%M:%S')} - ✅ Valid (token #{age_minutes} min old) [check ##{check_count}]"
    sleep INTERVAL
  else
    puts "#{Time.now.strftime('%H:%M:%S')} - ❌ EXPIRED!"
    puts "-" * 50
    puts "RESULTS:"
    puts "  Token: #{TOKEN}"
    puts "  Token created at: #{token_time}"
    puts "  Token expired at: #{Time.now}"
    puts "  Total valid time: #{age_minutes} minutes (#{age_seconds} seconds)"
    puts "  Checks performed: #{check_count}"
    break
  end
end
