# Smart Elevator Controller (Verilog)

A 4-floor elevator controller built in Verilog HDL, developed incrementally from a
basic single-request FSM into a direction-aware, multi-request RTL scheduler.

## Features

- **4-floor elevator control** with a core FSM: `IDLE`, `MOVE_UP`, `MOVE_DOWN`,
  `DOOR_OPEN`, `DOOR_CLOSE`, `EMERGENCY`, `EMERGENCY_STOP`
- **Multiple floor-request memory** — each floor's button press is latched into a
  persistent register and only cleared once that floor is actually served, rather
  than being read for a single clock cycle
- **Direction-aware request scheduling** — while moving, the elevator continues
  serving any pending requests ahead of it in its current direction before
  reversing, instead of jumping straight to whichever floor was requested most
  recently. This mirrors the SCAN algorithm used in OS disk-head scheduling.
- **Clock-based floor and door timers** — configurable via `FLOOR_TIME` and
  `DOOR_TIME` parameters
- **Emergency stop handling** — the elevator finishes reaching the nearest floor
  safely before fully stopping, remembering its direction of travel throughout
  the emergency sequence
- **Door obstruction sensing** — the door holds open while an obstruction is
  detected and only closes once it clears
- **Real-time status outputs** — floor position, movement direction, door state,
  and a dedicated display status signal

## Design evolution

The project was built version by version, each adding one concept at a time:

| Version | Addition |
|---|---|
| 1 | Basic FSM (single floor request, no memory) |
| 2 | Movement timer + current floor tracking |
| 3 | Door timer + door closing sequence |
| 4 | Multiple floor requests with persistent request memory |
| 5 | Emergency stop handling + door obstruction sensor |
| 6 | Direction-aware request scheduling (SCAN-style algorithm) |

## Files

- `smart_elevator.v` — the elevator controller module
- `smart_elevator_tb.v` — testbench covering single requests, simultaneous
  multi-floor requests, requests injected mid-trip, requests both ahead of and
  behind the elevator's current direction, an emergency stop mid-movement, and
  door sensor obstruction

## Simulation

Requires [Icarus Verilog](https://github.com/steveicarus/iverilog).

```bash
iverilog -o sim smart_elevator.v smart_elevator_tb.v
vvp sim
```

This runs the full testbench and prints a `$monitor` trace of every signal on
every clock edge. It also dumps a `output.vcd` waveform file, viewable with
[GTKWave](http://gtkwave.sourceforge.net/):

```bash
gtkwave output.vcd
```

## Waveform highlights

**Direction-aware scheduling in action** — the elevator is asked to serve floor
3, and while climbing, floor 4 is also requested. Rather than treating this as
two independent trips, the elevator stops at floor 3 first (the nearer request
in its current direction of travel), then continues upward to serve floor 4,
instead of reversing or handling them out of order.

**Door obstruction handling** — after arriving at a requested floor, the door
sensor signal goes active while the door is open. The door remains open for the
full duration the sensor is active and only begins its normal closing sequence
once the obstruction clears.

## What this project demonstrates

- Finite state machine design for a real-world control system
- Separating persistent memory (request flags, direction) from combinational
  decision logic (checking requests relative to current position)
- Safe handling of asynchronous/exceptional conditions (emergency stop, door
  obstruction) without corrupting the main control flow
- Testbench-driven verification, including deliberately exercising edge cases
  (simultaneous requests, requests arriving mid-trip, requests on both sides of
  the current position)

## Note

This was an individual project, completed solo rather than as part of a team.
AI tools were used throughout for guidance, Verilog syntax, debugging, and
implementation suggestions, with the architecture and control logic worked
through incrementally by me and refined with that assistance.