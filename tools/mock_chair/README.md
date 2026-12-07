# Mock Chair Simulator

Simulated smart wheelchair WebSocket server for development and demonstrations (labelled `[SIMULATED CHAIR]`).

## Run

```bash
dart run tools/mock_chair/mock_chair.dart --port 81
```

## Interactive Commands

- `alert moving` — sends `ALERT:MOVING_OBJ`
- `alert estop` — sends `ALERT:ESTOP`
- `alert fault` — sends `ALERT:FAULT`
- `arrived <1-9>` — sends `ARRIVED:<id>`
- `quit` — stops the server
