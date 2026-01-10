#!/usr/bin/env ruby

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "pixoo"

print "Scanning local network"
$stdout.flush

devices = Pixoo::Device.discover_local
puts " ✓"

if devices.any?
  puts "Found #{devices.length} device(s):"
  devices.each { |d| puts "  → #{d.ip}" }
else
  puts "No device found."
  exit 1
end
