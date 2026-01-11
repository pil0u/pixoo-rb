#!/usr/bin/env ruby

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "pixoo"

print "Scanning local network"
$stdout.flush

devices = Pixoo::Device.scan
puts " ✓"

if devices.empty?
  puts "No device found."
  exit 1
end

my_pixoo = devices.first

puts "Found #{devices.length} device(s):"
devices.each do |device|
  suffix = device == my_pixoo ? " (selected)" : ""
  puts "  → #{device.ip}#{suffix}"
end
