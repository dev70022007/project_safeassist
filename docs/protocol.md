# SafeAssist Communication Protocol

Version: 1.1

This protocol is the contract between the SafeAssist Caregiver App and any compatible smart wheelchair controller.

## Message Protocol

| Direction | Message | Meaning and timing |
| --- | --- | --- |
| App to chair | `CMD:F`, `CMD:B`, `CMD:L`, `CMD:R`, `CMD:S` | Drive command, sent on press. Stop is sent on release. |
| App to chair | `DISPATCH:x,y` | Target marker coordinates in centimetres from the chair's reference point. |
| App to chair | `HEARTBEAT` | Every 300 ms while connected. |
| Chair to app | `ST:D=45,V=0.2,S=MOVING,B=87` | Every 500 ms. `D` is distance in cm, `V` is speed in m/s, `S` is state, `B` is battery percent. |
| Chair to app | `ALERT:MOVING_OBJ` | A moving obstacle was detected. |
| Chair to app | `ALERT:ESTOP` | Emergency stop was pressed. |
| Chair to app | `ALERT:FAULT` | A fault was detected on the chair. |
| Chair to app | `ARRIVED:id` | Dispatch target reached; `id` is the marker number (`1` to `9`). |

## Message Rules (Version 1.1)

- Messages are plain text, one message per WebSocket frame, with no trailing newline.
- Unparseable messages or messages with wrong structure are ignored and logged. They must never crash the application.
- `ST:` always has four fields in fixed order: `D`, `V`, `S`, `B`. Fields are never omitted and never sent as `"-"` on the wire. `"--"` is display-only for values not yet received or invalid.
- Valid `ST:` field ranges:
  - `D`: integer `0` to `400` (`-1` means no valid reading, shown as `"--"`)
  - `V`: decimal `0.00` to `2.00`
  - `S`: one of `IDLE`, `MOVING`, `SLOWING`, `STOPPED_STATIC`, `ESTOP`, `DISPATCH`, `FAULT`, `UNKNOWN` (unrecognised values map to `UNKNOWN` with a warning while `D`, `V`, `B` are still updated)
  - `B`: integer `0` to `100`
- An out-of-range `ST:` field is ignored and shown as `"--"`, and a warning is logged; the rest of the message is still applied.
- `ARRIVED:id` requires `id` to be an integer `1` to `9`; other values are ignored and logged.
- A stop command (`CMD:S`) takes priority: if a stop and a drive command are both queued, the stop is sent first.

## Timing Values

| Parameter | Value | Configurable |
| --- | --- | --- |
| Heartbeat interval (application) | 300 ms | No |
| Status interval (chair) | 500 ms | Chair setting |
| Chair watchdog (chair side) | Stop after 1 s without heartbeat | Chair setting |
| Application fault timeout | 3 s without any status | Yes |
| Reconnect backoff | 1 s, 2 s, 4 s, then 5 s repeating | Yes |
| Stopped-too-long notification | 30 s | Yes |
| Dispatch to motion start | Under 2 s | Target |
| Command latency | Under 300 ms | Target |
| Status display delay | Under 1 s | Target |
