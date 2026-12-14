# Proxyman Setup for Divoom API Reverse Engineering

## Overview

Proxyman is a macOS HTTPS proxy that intercepts traffic from your phone to analyze the Divoom app's API calls.

## Setup

### 1. Install Proxyman
```bash
brew install --cask proxyman
```
Or download from https://proxyman.io

### 2. Configure iPhone to use Proxyman

1. **Get your Mac's IP**: In Proxyman, go to `Certificate` → `Install Certificate on iOS` → `Physical Devices`
2. **On iPhone**: 
   - Go to `Settings` → `Wi-Fi` → tap your network → `Configure Proxy` → `Manual`
   - Server: your Mac's IP (e.g., `192.168.1.X`)
   - Port: `9090` (Proxyman default)

### 3. Install CA Certificate on iPhone

1. In Proxyman: `Certificate` → `Install Certificate on iOS` → `Physical Devices`
2. On iPhone: visit `http://proxy.man/ssl`
3. Download the certificate profile
4. Go to `Settings` → `General` → `VPN & Device Management` → Install the profile
5. **Important**: Go to `Settings` → `General` → `About` → `Certificate Trust Settings` → Enable trust for Proxyman CA

### 4. Enable SSL Proxying for Divoom

In Proxyman:
1. Open the Divoom app on your phone
2. You'll see `appin.divoom-gz.com` appear in the left sidebar
3. Right-click → `Enable SSL Proxying`

Now you can see all decrypted HTTPS traffic!

---

## Reverting (Important!)

### On iPhone

1. **Remove Proxy**:
   - `Settings` → `Wi-Fi` → tap your network → `Configure Proxy` → `Off`

2. **Remove CA Certificate** (recommended for security):
   - `Settings` → `General` → `VPN & Device Management`
   - Find "Proxyman CA" → `Remove Profile`
   
3. **Disable Certificate Trust** (if not removing):
   - `Settings` → `General` → `About` → `Certificate Trust Settings`
   - Toggle OFF for Proxyman CA

### On Mac

1. Quit Proxyman (or it will keep listening on port 9090)

---

## Quick Checklist

### To Start Intercepting
- [ ] Proxyman running on Mac
- [ ] iPhone proxy set to Mac IP:9090
- [ ] CA certificate installed & trusted on iPhone
- [ ] SSL Proxying enabled for `appin.divoom-gz.com`

### To Stop & Revert
- [ ] iPhone proxy set to OFF
- [ ] (Optional) Remove CA profile from iPhone
- [ ] Quit Proxyman

---

## Troubleshooting

**"Unable to connect" on iPhone after setup?**
- Check Mac and iPhone are on same Wi-Fi network
- Check Proxyman is running
- Check Mac firewall allows Proxyman

**Still seeing encrypted traffic?**
- Enable SSL Proxying for the specific domain
- Check CA certificate is trusted (step 3.5)

**Apps not working after removing proxy?**
- Make sure proxy is set to OFF, not just empty fields
- Restart the app
