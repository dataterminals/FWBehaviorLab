# No ESP Wallhack (behavior PoC)

**Vector:** static pak override · **Difficulty:** trivial · **Needs UE4SS:** no

Scav turrets and Hunter-Killers in The Forever Winter cheat: they carry an "ESP" sense
whose detection volume is scaled **10000×**, i.e. effectively map-wide, permanent,
through-wall target acquisition. This mod collapses that multiplier to **1×** so those
units have to actually see you.

This is the smallest possible proof that FW NPC *behavior* is moddable through the same
static-pak pipeline as the stat mods — it edits pure data assets, no Kismet bytecode.

## What it changes

Two standalone `FWAISensorDefinition_ESP` data assets, `RadiusMultiplier` and
`HalfHeightMultiplier` `10000.0 → 1.0` each:

| Asset | Package |
|---|---|
| `AIDEF_Sensor_ESP_Turret_Scav` | `/Game/FW/AI/Rooks/Turrets/Shared/Awareness/Sensors/` |
| `AIDEF_Sensor_ESP_HunterKiller` | `/Game/FW/AI/Characters/Europa/Soldier/Awareness/Sensors/ESP/` |

(The base `AIDEF_Sensor_ESP_Default` has no multiplier, so normal units are unaffected —
this only removes the *turret/HK* wallhack.)

## Build

```bash
bash tools/build.sh        # extract base -> patch 10000->1 -> repack -> verify
```

Requires `retoc.exe` (reused from `../../../UnkillablesRebalanceFix/tools/retoc/`), the
game installed, and `python3`. `tools/patch_esp.py` is self-verifying: it aborts unless it
finds exactly two `10000.0` float sites per asset, so it never corrupts a drifted cook.
Re-run after any game patch (it always extracts the *current* base).

Output: `dist/NoESPWallhack/800_NoESPWallhack_P.{pak,ucas,utoc}`

## Install (MO2)

Drop the three `800_NoESPWallhack_P.*` files into a Root-Builder-managed mod's paks path,
e.g. `…/mods/NoESPWallhack/Root/Windows/ForeverWinter/Content/Paks/Mods/`, enable it, and
launch through MO2 (Signature Bypass makes the unsigned pak load). No UE4SS needed.

## Verified

- `retoc verify` passes on the built utoc.
- Re-decoding the built pak staged over the base (mod renamed `zzz_` to win the FPackageId
  collision) reads back `RadiusMultiplier: 1.0`, `HalfHeightMultiplier: 1.0` on both assets
  — confirming the override binds and the value takes.
- **Pending:** in-game visual confirmation (turrets/HKs should stop snapping onto you
  through walls at range). Requires an MO2 launch.

## How it was found

`RadiusMultiplier`/`HalfHeightMultiplier == 10000.0` on the turret/HK ESP sensors vs.
absent on `_Default` — see the field guide in `../../docs/` for the full perception model.
