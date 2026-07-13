#!/usr/bin/env python3
"""Self-verifying scalar patch for the No-ESP-Wallhack behavior PoC.

The Forever Winter gives Scav turrets and Hunter-Killers a "cheat" ESP sense whose
detection volume is scaled 10000x, i.e. effectively map-wide, permanent, through-wall
target acquisition. Two data assets carry it:

  AIDEF_Sensor_ESP_Turret_Scav   (/Game/FW/AI/Rooks/Turrets/Shared/Awareness/Sensors/)
  AIDEF_Sensor_ESP_HunterKiller  (/Game/FW/AI/Characters/Europa/Soldier/Awareness/Sensors/ESP/)

Each has RadiusMultiplier == HalfHeightMultiplier == 10000.0. Setting both to 1.0
collapses the ESP volume to a normal, honest range so those units must actually see
you. These are standalone FWAISensorDefinition_ESP data assets (no Kismet bytecode),
so a byte-level scalar replace is safe and self-verifying.

Mirrors UnkillablesRebalanceFix/tools/patch_drifted.py: aborts if the expected base
value isn't present in the expected count, so it never silently corrupts a drifted cook.
"""
import struct, sys, os, glob

OLD = 10000.0
NEW = 1.0
EXPECT_PER_ASSET = 2   # RadiusMultiplier + HalfHeightMultiplier

def f32(v): return struct.pack('<f', v)
def f64(v): return struct.pack('<d', v)

def patch_one(uexp):
    data = bytearray(open(uexp, 'rb').read())
    n32 = data.count(f32(OLD))
    n64 = data.count(f64(OLD))
    base = os.path.basename(uexp)
    if n32 == EXPECT_PER_ASSET and n64 == 0:
        width, old, new = 'f32', f32(OLD), f32(NEW)
    elif n64 == EXPECT_PER_ASSET and n32 == 0:
        width, old, new = 'f64', f64(OLD), f64(NEW)
    else:
        sys.exit(f"ABORT {base}: expected {EXPECT_PER_ASSET}x {OLD} as a single width, "
                 f"found f32={n32} f64={n64} (base may have drifted; re-extract).")
    data = data.replace(old, new)
    open(uexp, 'wb').write(data)
    print(f"  [esp] {base}: {OLD:.0f} -> {NEW:.0f}  ({EXPECT_PER_ASSET} sites, {width})")

def main():
    root = sys.argv[1]  # build-legacy dir (contains ForeverWinter/Content/...)
    targets = []
    for name in ("AIDEF_Sensor_ESP_Turret_Scav", "AIDEF_Sensor_ESP_HunterKiller"):
        hits = glob.glob(os.path.join(root, "**", name + ".uexp"), recursive=True)
        if len(hits) != 1:
            sys.exit(f"ABORT: expected exactly 1 {name}.uexp under {root}, found {len(hits)}: {hits}")
        targets.append(hits[0])
    for t in targets:
        patch_one(t)
    print(f"OK: patched {len(targets)} ESP sensor assets")

if __name__ == "__main__":
    main()
