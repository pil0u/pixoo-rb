#!/usr/bin/env ruby

# Test sending Alarm commands via the BINARY protocol over TCP port 7777
# Based on the hass-divoom project's implementation

require "socket"

DEVICE_IP = "192.168.1.4"
DEVICE_PORT = 7777

# Command codes from hass-divoom
COMMANDS = {
  "set alarm" => 0x43,
  "get view" => 0x46,
  "set view" => 0x45,
  "set brightness" => 0x74,
}

def checksum(payload)
  # Compute the payload checksum as little-endian 16-bit sum
  length = payload.sum
  [length & 0xFF, (length >> 8) & 0xFF]
end

def make_message(payload)
  # Create a complete message from payload
  # Format: 0x01 + escaped_payload + checksum + 0x02
  cs = checksum(payload)
  full_payload = payload + cs
  
  # Escaping (0x01, 0x02, 0x03 must be escaped)
  escaped = []
  full_payload.each do |byte|
    if byte >= 0x01 && byte <= 0x03
      escaped << 0x03
      escaped << (byte + 0x03)
    else
      escaped << byte
    end
  end
  
  [0x01] + escaped + [0x02]
end

def send_command(socket, command_name, args = [])
  command = COMMANDS[command_name]
  raise "Unknown command: #{command_name}" unless command
  
  # Build payload: length (2 bytes LE) + command + args
  length = args.length + 3
  payload = [length & 0xFF, (length >> 8) & 0xFF, command] + args
  
  message = make_message(payload)
  
  puts "   Sending: #{message.map { |b| format('%02X', b) }.join(' ')}"
  socket.write(message.pack('C*'))
  socket.flush
  
  # Try to read response
  begin
    socket.read_nonblock(1024)
  rescue IO::WaitReadable
    IO.select([socket], nil, nil, 2)
    retry
  rescue EOFError
    nil
  end
end

puts "=" * 60
puts "BINARY PROTOCOL TEST - TCP Port #{DEVICE_PORT}"
puts "=" * 60

begin
  puts "\nConnecting to #{DEVICE_IP}:#{DEVICE_PORT}..."
  socket = TCPSocket.new(DEVICE_IP, DEVICE_PORT)
  socket.setsockopt(Socket::IPPROTO_TCP, Socket::TCP_NODELAY, 1)
  puts "   ✅ Connected!"
  
  # Test 1: Get current view (ping test)
  puts "\n" + "-" * 60
  puts "TEST 1: Get View (ping test)"
  puts "-" * 60
  
  response = send_command(socket, "get view")
  if response
    puts "   Response: #{response.bytes.map { |b| format('%02X', b) }.join(' ')}"
    puts "   ✅ Device responded!"
  else
    puts "   ⚠️  No response"
  end
  
  # Test 2: Set alarm using binary protocol
  # Based on hass-divoom's show_alarm method:
  # Args: number (1 byte), enabled (1 byte), hour (1 byte), minute (1 byte),
  #       weekbits (1 byte), alarmMode (1 byte), triggerMode (1 byte),
  #       freq1 (1 byte), freq2 (1 byte), volume (1 byte)
  
  puts "\n" + "-" * 60
  puts "TEST 2: Set Alarm via Binary Protocol"
  puts "-" * 60
  
  # Alarm parameters
  number = 0        # Alarm slot 0
  enabled = 1       # Enabled
  hour = 7          # 7:00 AM
  minute = 30       # 7:30 AM
  weekbits = 0b0111110  # Mon-Fri (bits: Sun, Mon, Tue, Wed, Thu, Fri, Sat)
  alarm_mode = 0
  trigger_mode = 0
  freq1 = 0
  freq2 = 0
  volume = 50
  
  args = [
    number,
    enabled,
    hour,
    minute,
    weekbits,
    alarm_mode,
    trigger_mode,
    freq1,
    freq2,
    volume
  ]
  
  puts "   Alarm: Slot #{number}, #{format('%02d:%02d', hour, minute)}, weekbits=#{weekbits.to_s(2)}, volume=#{volume}"
  
  response = send_command(socket, "set alarm", args)
  if response
    puts "   Response: #{response.bytes.map { |b| format('%02X', b) }.join(' ')}"
    puts "   ✅ Got response!"
  else
    puts "   ⚠️  No response (might still have worked)"
  end
  
  socket.close
  puts "\n✅ Connection closed"
  
rescue Errno::ECONNREFUSED
  puts "   ❌ Connection refused - port #{DEVICE_PORT} is not open"
  puts "   The device may not support the binary protocol on this port"
rescue Errno::ETIMEDOUT
  puts "   ❌ Connection timed out"
rescue => e
  puts "   ❌ Error: #{e.class} - #{e.message}"
end

puts "\n" + "=" * 60
puts "NOTES:"
puts "=" * 60
puts "The binary protocol (TCP 7777) is different from the HTTP API."
puts "It's used by hass-divoom and esp32-divoom projects."
puts "If the connection fails, the device may not expose this port."
