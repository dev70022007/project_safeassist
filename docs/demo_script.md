# SafeAssist – MDP Project Evaluation Demo Script

> **Important:** All simulator steps below use `[SIMULATED CHAIR]` data for demonstration only. Simulator testing does **not** prove physical wheelchair safety.

1. **Project Introduction and Purpose**
   - **What to do:** Introduce SafeAssist as a caregiver interface for supervising, driving, and dispatching smart wheelchairs over local Wi-Fi.
   - **What the evaluator sees:** The SafeAssist app open on Linux desktop.
   - **Explanation:** Safety-critical obstacle detection and hardware E-stop run on the chair controller itself, independent of the app.

2. **Starting the Linux Application**
   - **What to do:** Run `flutter run -d linux`.
   - **What the evaluator sees:** Four-tab navigation (`Connect`, `Control`, `Dispatch`, `Status`), active chair header, and `Link: Disconnected` banner.
   - **Explanation:** High-contrast Material 3 UI (`>= 48 dp` targets, icon + text labels).

3. **Starting the Mock Chair Simulator**
   - **What to do:** In a terminal, run `dart run tools/mock_chair/mock_chair.dart --port 8081`.
   - **What the evaluator sees:** `[SIMULATED CHAIR] WebSocket server listening on ws://0.0.0.0:8081`.
   - **Explanation:** Simulates a chair controller sending `ST:` every `500 ms` and accepting `CMD:*`, `DISPATCH:x,y`, and `HEARTBEAT`.

4. **Connecting a Chair**
   - **What to do:** On **Connect**, enter `127.0.0.1` and port `8081`, tap **Add Chair**, then **Connect**.
   - **What the evaluator sees:** Banner changes to `Link: Connected`; chair starts at `(0, 0) cm`.
   - **Explanation:** WebSocket connection established; app sends `HEARTBEAT` every `300 ms`.

5. **Demonstrating Live Status**
   - **What to do:** Switch to **Status**.
   - **What the evaluator sees:** Live `ChairCard` showing `IDLE`, distance (`cm`), speed (`m/s`), and battery (`%`).
   - **Explanation:** `ProtocolParser` validates `ST:D=...,V=...,S=...,B=...` frames and updates `ChairRegistry`.

6. **Demonstrating Manual Controls and Stop**
   - **What to do:** Switch to **Control**, hold **Forward**, then release; tap **STOP (CMD:S)**.
   - **What the evaluator sees:** Simulator logs `CMD:F` on press and `CMD:S` on release; state updates to `MOVING` then `IDLE`.
   - **Explanation:** Hold-to-drive safety: releasing sends `CMD:S`, and Stop stays enabled even during reconnection.

7. **Demonstrating Dispatch to a Marker**
   - **What to do:** Switch to **Dispatch**, select `M5` (`100, 100`), and tap **Dispatch to Marker 5**.
   - **What the evaluator sees:** Confirmation card and simulator log `DISPATCH:100,100`.
   - **Explanation:** Selects the nearest `IDLE` chair with battery `> 20%`.

8. **Demonstrating Arrival Confirmation**
   - **What to do:** In the simulator terminal, type `arrived 5`.
   - **What the evaluator sees:** Arrival banner on **Dispatch** and chair position updated to `(100, 100) cm` on **Connect**.
   - **Explanation:** `ARRIVED:5` updates the chair's stored `(x, y)` coordinates.

9. **Demonstrating Alerts**
   - **What to do:** In the simulator terminal, type `alert moving` and `alert estop`, then view **Status**.
   - **What the evaluator sees:** Recent Alerts list on `ChairCard` with alert type and timestamp (newest first, up to 100 in memory).
   - **Explanation:** `AlertLog` records `ALERT:MOVING_OBJ`, `ALERT:ESTOP`, and `ALERT:FAULT` in memory.

10. **Demonstrating Stopped-Too-Long Notification**
    - **What to do:** In the simulator terminal, type `state STOPPED_STATIC` and wait `30 s`.
    - **What the evaluator sees:** An in-app `MaterialBanner` notification appears with a **Dismiss** button.
    - **Explanation:** `StoppedMonitor` alerts the caregiver after `30 s` in `STOPPED_STATIC` or `SLOWING` without a drive command.

11. **Architecture and WebSocket Protocol**
    - **What to do:** Briefly show `lib/protocol/`, `lib/state/`, `lib/screens/`, and `docs/protocol.md`.
    - **What the evaluator sees:** Clean 3-layer separation (Protocol, State via `Provider`, UI).
    - **Explanation:** Plain-text WebSocket frames (`CMD:*`, `DISPATCH:x,y`, `HEARTBEAT`, `ST:*`, `ALERT:*`, `ARRIVED:id`).

12. **Hardware Integration and Safety Boundaries**
    - **What to do:** Conclude by noting `docs/test_log.md` and real-chair port `81`.
    - **What the evaluator sees:** Clear distinction between simulated tests and hardware acceptance tests (`AT1`–`AT5`).
    - **Explanation:** App is a caregiver interface only; physical safety systems remain on the chair controller.
