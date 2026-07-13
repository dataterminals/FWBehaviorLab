# FWStealth (behavior PoC)

**Vector:** UE4SS Lua runtime · **Difficulty:** easy · **Needs UE4SS:** yes (RE-UE4SS via MO2)

Shrinks the three vision range bands (`FarVisionRange` 4000, `NearVisionRange` 1400,
`VeryNearVisionRange` 850) on every loaded `FWAISensorDefinition_Vision` by a factor, so
enemies detect you later and lose you sooner. Runtime counterpart to a static pak edit — it
mutates the live objects, so there is no whole-asset clobber, and it doubles as the
**live-tuning bench**: change `FACTOR`, relaunch, feel it, then optionally freeze the number
into a pak.

## Files
```
Scripts/main.lua   -- the mod
enabled.txt        -- empty; UE4SS auto-enables the folder
```

## Install (MO2)
Already staged as an MO2 mod at
`…/mods/FWStealth/Root/Windows/ForeverWinter/Binaries/Win64/ue4ss/Mods/FWStealth/`.
Enable **FWStealth** in the MO2 profile (below RE-UE4SS in the list) and launch through MO2.
Alternatively add `FWStealth : 1` to `ue4ss/Mods/mods.txt` instead of using `enabled.txt`.

## Tuning
Edit `FACTOR` at the top of `main.lua` (0.25 = quarter range; 1.0 = vanilla). It is
idempotent — it remembers each sensor's vanilla value and always scales from that, so the
`ClientRestart` re-apply on every respawn/level load never compounds.

## Zero-code alternative
With the in-game console (ConsoleEnablerMod is enabled), type:
```
set FWAISensorDefinition_Vision FarVisionRange 1000
```
`set` runs `ImportText` over every loaded instance of the class — instant, no mod. Use it to
find the number you like, then put it in `FACTOR` here or in a static pak.

## Notes / fallback
Uses direct reflected property access (`s.FarVisionRange = …`) like CheatManagerEnablerMod's
direct `CheatManager` set. If a UE4SS build rejects direct access, switch to the
`set.lua` pattern: `s:Reflection():GetProperty(f):ImportText(tostring(v), s:Reflection():GetProperty(f):ContainerPtrToValuePtr(s), 0, s)`.

**Pending:** in-game confirmation (check `UE4SS.log` for `[FWStealth] applied factor …`).
