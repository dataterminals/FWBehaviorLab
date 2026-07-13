# FWBehaviorLab

Research + proof-of-concept mods for changing **NPC behavior** in *The Forever Winter* (UE5),
as opposed to the pure stat overrides in the `*Fix` repos. Everything here is grounded in
decoding the shipped paks.

## Contents

- **[docs/field-guide.md](docs/field-guide.md)** — the full map: FW's data-forward UE5 AI
  stack, the two modding vectors (static pak vs UE4SS Lua runtime), a lever catalog with real
  values, ranked mod avenues, caveats, and open frontiers.
- **[mods/NoESPWallhack/](mods/NoESPWallhack/)** — *static-pak PoC (verified).* Collapses the
  10000× "cheat ESP" on Scav turrets & Hunter-Killers to 1×. Proves NPC behavior is moddable
  through the same `retoc` pipeline as the stat mods, editing pure data assets.
- **[mods/FWStealth/](mods/FWStealth/)** — *UE4SS Lua runtime PoC.* Scales enemy vision ranges
  at runtime; doubles as the live-tuning bench.

## The one-paragraph answer

FW's AI is a standard UE5 stack (Behavior Tree/Blackboard + EQS, GAS abilities, custom
perception data assets, faction "Tug of War"), and most of it is **data** — perception, the
per-unit `FWAIPawnDefinition` hub (goal→BT wiring, ability set, tags), target/threat
evaluators, faction economy, encounter rosters, and even most BT tuning. That's all reachable
with the existing static-pak pipeline. Only *decision/execution logic* (ability effects, spawn
logic, awareness math, morale) is bytecode and needs UE4SS Lua. Start on the console bench
(`set`/`dump_object`, zero code), then freeze winners into a pak.

## Requires

`retoc.exe` (reused from `../UnkillablesRebalanceFix/tools/retoc/`), the game installed,
`python3`, and — for the runtime mod — RE-UE4SS launched through MO2. See each mod's README.
