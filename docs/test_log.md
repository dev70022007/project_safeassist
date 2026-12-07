# SafeAssist Test Log

## Automated Tests

- **Environment:** Linux (`Flutter 3.47.2`, `Dart 3.13.2`)
- **Date:** 2026-12-07
- **`flutter analyze`:** Passed (`No issues found`)
- **`flutter test`:** Passed (`28` unit and widget tests across `widget_test.dart`, `parser_test.dart`, `dispatch_rule_test.dart`, `watchdog_test.dart`, `control_and_socket_test.dart`, and `m3_features_test.dart`).
- **`flutter test integration_test`:** See M4 verification output.

## Manual Acceptance Tests (Section 10.2)

> Note: Physical hardware timing and device measurements cannot be measured with the local software simulator alone and are recorded as **Not tested** until hardware-in-the-loop testing is performed.

| ID | Description | Procedure | Expected Result | Actual Result | Status | Environment & Date |
| --- | --- | --- | --- | --- | --- | --- |
| AT1 | Heartbeat | Capture WebSocket traffic for 60 s while connected | `200 ± 5` `HEARTBEAT` frames | Not measured over 60 s hardware capture | **Not tested** | Pending hardware / 2026-12-07 |
| AT2 | Command latency | Press Forward; measure time to first `ST:` showing `MOVING` | Under `300 ms` | Not measured on physical chair | **Not tested** | Pending hardware / 2026-12-07 |
| AT3 | Dispatch start | Dispatch to marker 3; measure time to first `ST:` showing `DISPATCH` | Under `2 s` | Not measured on physical chair | **Not tested** | Pending hardware / 2026-12-07 |
| AT4 | Status delay | Chair sends `ST:`; measure time until UI updates | Under `1 s` | Not measured on physical chair | **Not tested** | Pending hardware / 2026-12-07 |
| AT5 | Emergency stop alert | Press physical emergency stop on chair | `ALERT:ESTOP` shown within `1 s` | Not measured on physical chair | **Not tested** | Pending hardware / 2026-12-07 |
