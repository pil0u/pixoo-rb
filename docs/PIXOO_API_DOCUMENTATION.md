# Pixoo64 API Reference

> **Quick reference for the Divoom Pixoo64 LED display**
>
> For detailed endpoint documentation with request/response formats, see [`api_status.html`](api_status.html).

---

## Table of Contents

- [Pixoo64 API Reference](#pixoo64-api-reference)
  - [Table of Contents](#table-of-contents)
  - [Overview](#overview)
    - [Summary](#summary)
  - [Reference Tables](#reference-tables)
    - [Channel Values](#channel-values)
    - [Cloud Channel Sub-Index](#cloud-channel-sub-index)
    - [Display Item Types](#display-item-types)
    - [Font IDs](#font-ids)
    - [Error Codes](#error-codes)
    - [Image File IDs](#image-file-ids)
  - [Third-Party Libraries](#third-party-libraries)
    - [Python](#python)
    - [Other Languages](#other-languages)
    - [Home Assistant Integrations](#home-assistant-integrations)
  - [Tips \& Tricks](#tips--tricks)
    - [Batch Commands](#batch-commands)
    - [HTTP Command Source](#http-command-source)
    - [Local vs Cloud Settings](#local-vs-cloud-settings)
    - [Settings Sync Flow](#settings-sync-flow)
    - [Getting Device Name](#getting-device-name)
    - [Security Concerns](#security-concerns)
  - [References](#references)

---

## Overview

The Pixoo64 offers two APIs:

| API | Base URL | Use Case |
|-----|----------|----------|
| **Local Device API** | `http://<DEVICE_IP>:80/post` | Direct device control, drawing, animations |
| **Cloud API** | `https://appin.divoom-gz.com` | Device management, settings sync, clock store |

All endpoints use `POST` with `Content-Type: application/json`.

**Official Documentation**: https://doc.divoom-gz.com/web/#/12?page_id=336 and https://docin.divoom-gz.com/web/#/5/145

---

### Summary

- **Implemented**: 20+ commands covering discovery, channels, drawing, text, and tools
- **Not yet implemented**: Clock info/selection, screen on/off, cloud channel, visualizer, device settings (rotation, mirror, etc.), timezone

---

## Reference Tables

### Channel Values

| Value | Channel |
|-------|---------|
| 0 | Faces (Clock) |
| 1 | Cloud Channel |
| 2 | Visualizer |
| 3 | Custom |
| 4 | Black Screen |

### Cloud Channel Sub-Index

| Value | Channel |
|-------|---------|
| 0 | Recommend Gallery |
| 1 | Favourite |
| 2 | Subscribe Artist |
| 3 | Album |

### Display Item Types

| Type | Description | Font Requirements |
|------|-------------|-------------------|
| 1 | Second | digits |
| 2 | Minute | digits |
| 3 | Hour | digits |
| 4 | AM/PM | a, m, p |
| 5 | Hour:Min | digits |
| 6 | Hour:Min:Sec | digits |
| 7 | Year | digits |
| 8 | Day | digits |
| 9 | Month | digits |
| 10 | Mon-Year | digits |
| 11 | English Month.Day | letters |
| 12 | Day:Month:Year | digits |
| 13 | Weekday (SU, MO...) | letters |
| 14 | Weekday (SUN, MON...) | letters |
| 15 | Weekday (SUNDAY...) | letters |
| 16 | English Month | letters |
| 17 | Temperature | digits, c, f |
| 18 | Max Temperature | digits, c, f |
| 19 | Min Temperature | digits, c, f |
| 20 | Weather Word | letters |
| 21 | Noise Value | digits |
| 22 | Text Message | as needed |
| 23 | Network Text (URL) | as needed |

### Font IDs

| ID | Description |
|----|-------------|
| 0-7 | Standard fonts (official) |
| 18+ | Custom/extended fonts (seen in examples) |

### Error Codes

| Code | Meaning |
|------|---------|
| 0 | Success |
| Non-zero | Error (check specific response) |

### Image File IDs

Many cloud responses include `ImagePixelId` or `FileId` values like:

```
group1/M00/1B/36/L1ghbmQg_vWECUK3AAAAAJ4mA-M8830238
```

These can be converted to image URLs:

```
https://f.divoom-gz.com/group1/M00/1B/36/L1ghbmQg_vWECUK3AAAAAJ4mA-M8830238
```

---

## Third-Party Libraries

### Python

| Library | Description | URL |
|---------|-------------|-----|
| **pixoo** | Popular library by SomethingWithComputers | [GitHub](https://github.com/SomethingWithComputers/pixoo) |
| **aiopixooapi** | Async Python library | [GitHub](https://github.com/KoenDierckx/aiopixooapi) |
| **APIxoo** | Server-side API interactions | [PyPI](https://pypi.org/project/APIxoo/) |
| **pizzoo** | Animation & game toolkit | [Docs](https://pizzoo.pablohuet.com/) |
| **Pixoo64-Advanced-Tools** | Advanced control utility | [GitHub](https://github.com/tidyhf/Pixoo64-Advanced-Tools) |

### Other Languages

| Library | Language | URL |
|---------|----------|-----|
| **Divoom.Api** | .NET | [GitHub](https://github.com/panoramicdata/Divoom.Api) |
| **divoom** | Rust | [crates.io](https://crates.io/crates/divoom) |
| **PixooPS** | PowerShell | [Docs](https://quonic.github.io/PixooPS/) |
| **pixoo-rb** | Ruby (this gem) | Local |

### Home Assistant Integrations

| Integration | URL |
|-------------|-----|
| **pixoo-homeassistant** | [GitHub](https://github.com/gickowtf/pixoo-homeassistant) |
| **hass-divoom** | [GitHub](https://github.com/eigger/hass-divoom) |

---

## Tips & Tricks

### Batch Commands

Use `Draw/CommandList` to execute multiple commands atomically:

```json
{
  "Command": "Draw/CommandList",
  "CommandList": [
    { "Command": "Channel/SetBrightness", "Brightness": 50 },
    { "Command": "Channel/SetIndex", "SelectIndex": 0 }
  ]
}
```

### HTTP Command Source

Keep the display in "remote control" mode:

```json
{ "Command": "Draw/UseHTTPCommandSource" }
```

### Local vs Cloud Settings

| Type | Examples | Where to Set |
|------|----------|--------------|
| **Cloud-only** | Device name, share codes, user preferences | Cloud API only |
| **Synced via cloud** | System config, channel config, schedules | Cloud API (syncs to device) |
| **Local-only** | Drawing, animations, text | Local device `/post` endpoint |

### Settings Sync Flow

When changing settings in the app:
1. App calls `Sys/SetConf` to cloud
2. Cloud syncs to device (device must be online)
3. Changes are stored in cloud for persistence

### Getting Device Name

The device name is **only** stored in the cloud:
- **Get**: `Device/GetListV2` → `DeviceList[].DeviceName`
- **Set**: `Device/SetName`

### Security Concerns

1. `User/CollectionWIFI` stores WiFi passwords in plaintext on Divoom servers
2. No apparent encryption for sensitive data
3. Auth tokens appear to be simple integers

---

## References

- [Official Divoom API Docs](https://doc.divoom-gz.com/web/#/12?page_id=336)
- [pixoo-rb by tenderlove](https://github.com/tenderlove/pixoo-rb)
- [Pixoo by SomethingWithComputers](https://github.com/SomethingWithComputers/pixoo)
- [aiopixooapi](https://github.com/KoenDierckx/aiopixooapi)
- [Pixoo Home Assistant](https://github.com/gickowtf/pixoo-homeassistant)
