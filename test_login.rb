require "net/http"
require "json"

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

response = http.request(req)

puts "HTTP Status: #{response.code}"
puts "Response:"
puts JSON.pretty_generate(JSON.parse(response.body))
