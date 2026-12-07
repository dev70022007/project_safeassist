# SafeAssist Caregiver App

SafeAssist is a Flutter caregiver interface for viewing, driving, and dispatching one or more smart wheelchairs over a local Wi-Fi network using a plain-text WebSocket protocol.

> **Important Notice:** SafeAssist is intended for **supervised testing and demonstration only**. It is **not a medical device** and must not be used to control a wheelchair carrying a person unless the chair and its hardware safety systems have been independently validated for that purpose. Hardware obstacle detection and emergency stopping run on the chair's own controller and remain independent of this application.

## Features Implemented

- **M1 (Foundation):** Project skeleton, accessible Material 3 theme (`>= 48 dp` touch targets, `>= 4.5:1` contrast, icon + text state indicators), 4-tab navigation shell with persistent link banner, Version 1.1 protocol parser, dispatch selection rule, and mock chair simulator.
- **M2 (Core Control):** Connection management (add chair by IP/port, default `81`, editable `(x, y)` position), `300 ms` WebSocket heartbeat, automatic reconnection (`1 s, 2 s, 4 s, 5 s` repeating), hold-to-drive controls (`CMD:F/B/L/R` with `CMD:S` on release and Stop priority), live Status screen, and `3 s` communication fault watchdog.
- **M3 (Full Features):** 3x3 destination marker grid (`1`–`9`) and automatic nearest-`IDLE` (> 20% battery) dispatch (`DISPATCH:x,y` + `ARRIVED:id` position updates), in-memory per-chair alert history (latest 100 alerts), and `30 s` stopped-too-long caregiver notification banner.

## Prerequisites

- **Flutter:** `3.47.2` (channel `stable`, Dart `3.13.2`)
- **Linux desktop build dependencies:** `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev`

Install Dart/Flutter packages:

```bash
flutter pub get
```

## Running on Linux Desktop

Launch the application on Linux:

```bash
flutter run -d linux
```

## Running with the Mock Chair Simulator

For local unprivileged testing on Linux, run the simulator on port `8081` (the protocol default for real chairs is port `81`):

```bash
dart run tools/mock_chair/mock_chair.dart --port 8081
```

Then in SafeAssist (**Connect** tab):
1. Enter `127.0.0.1` as the IP/Host and `8081` as the Port.
2. Tap **Add Chair**, then **Connect**.

> **Simulator vs. Real Hardware:** Simulator testing verifies application protocol parsing, UI state, and dispatch logic only. It **does not** validate physical wheelchair safety, motor response, or hardware emergency-stop systems.

## Connecting to a Real Chair

1. Ensure the caregiver device and wheelchair controller are on the same local Wi-Fi network.
2. Open the **Connect** tab, enter the chair's IP address and port (default `81`), tap **Add Chair**, and tap **Connect**.

## Running Tests

Run unit and widget tests:

```bash
flutter test
```

Run end-to-end integration tests:

```bash
flutter test integration_test
```

## Documentation

- [Communication Protocol (Version 1.1)](docs/protocol.md)
- [Acceptance & Automated Test Log](docs/test_log.md)
- [Project Evaluation Demo Script](docs/demo_script.md)

## License & Contributors

- **Repository:** `https://github.com/dev70022007/project_safeassist`
- **Owner / Contributors:** `dev70022007` (and project team)
- **License:** See repository license terms (academic MDP project).
