require "net/http"
require "json"
require "set"

$stdout.sync = true

USER_ID = Integer(ENV.fetch("DIVOOM_USER_ID"))
BATCH_SIZE = 25

http = Net::HTTP.new("appin.divoom-gz.com", 443)
http.use_ssl = true

def test_token(http, user_id, token)
  req = Net::HTTP::Post.new("/Device/GetListV2")
  req.body = JSON.dump({ "UserId" => user_id, "Token" => token })
  response = JSON.parse(http.request(req).body)
  response["ReturnCode"] == 0
end

tested = Set.new
start_time = Time.now.to_i
lowest_tested = start_time + 1  # Track how far back we've explored
total_checks = 0
found_token = nil

puts "Searching for valid token for UserId #{USER_ID}"
puts "Starting from timestamp #{start_time} (#{Time.at(start_time)})"
puts "Batch size: #{BATCH_SIZE} timestamps per iteration"
puts "Press Ctrl+C to stop"
puts "-" * 70

loop do
  now = Time.now.to_i
  
  # Collect BATCH_SIZE untested timestamps, starting from now going backwards
  candidates = []
  ts = now
  while candidates.size < BATCH_SIZE && ts >= 0
    unless tested.include?(ts)
      candidates << ts
    end
    ts -= 1
  end
  
  # Update lowest explored point
  lowest_tested = [lowest_tested, candidates.min].min if candidates.any?
  
  # Test all candidates
  candidates.each do |token|
    total_checks += 1
    tested.add(token)
    
    if test_token(http, USER_ID, token)
      found_token = token
      break
    end
  end
  
  break if found_token
  
  # Progress report
  range_explored = now - lowest_tested
  range_minutes = (range_explored / 60.0).round(1)
  print "\r#{Time.now.strftime('%H:%M:%S')} | Checks: #{total_checks} | Tested: #{tested.size} | Range: #{range_minutes} min back (#{lowest_tested})"
end

if found_token
  puts "\n#{'=' * 70}"
  puts "✅ FOUND VALID TOKEN: #{found_token}"
  puts "   Timestamp: #{Time.at(found_token)}"
  puts "   Age: #{((start_time - found_token) / 60.0).round(1)} minutes from search start"
  puts "   Total checks: #{total_checks}"
  puts "   Unique timestamps tested: #{tested.size}"
  puts "#{'=' * 70}"
end
