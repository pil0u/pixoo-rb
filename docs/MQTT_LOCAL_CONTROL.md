# MQTT Local Control - Experiment Summary

## Goal
Control Pixoo 64 without internet by intercepting its connection to Divoom's cloud.

## How It Works
1. Pixoo boots → calls `app.divoom-gz.com/Device/InitV2` → gets MQTT server details
2. Pixoo connects to MQTT broker for commands

## What's Needed
- **Local DNS** (Pi-hole) → redirect `app.divoom-gz.com` to local IP
- **Mock web server** (port 80) → respond to `/Device/InitV2` with local MQTT info
- **MQTT broker** (mosquitto, port 1883) → receive device connection

## Why It Failed (2026-01-12)
- Port 80 blocked by Docker
- macOS `pf` port forwarding didn't work correctly

## To Retry Later
1. Free up port 80 (or use a machine without Docker)
2. Ensure pf rules work: `sudo pfctl -ef /etc/pf.conf`

## References
- [Reddit: Divoom server security & local control](https://www.reddit.com/r/Divoom_Products/comments/183m5z0/)
- [Grayda's Pixoo API notes](https://github.com/Grayda/pixoo_api/blob/main/NOTES.md)

## Tools Required
- `mosquitto` (brew install mosquitto)
- `mqtt` gem (gem install mqtt)
