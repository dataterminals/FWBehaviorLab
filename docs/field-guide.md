# Modding NPC behavior in The Forever Winter — field guide

*Everything here was verified by decoding the shipped paks (CUE4Parse) and, for the two
PoCs, by building/round-tripping real overrides. Values are real. Package paths are real.*

---

## TL;DR

The Forever Winter runs a **standard, complete UE5 AI stack** (AIController → Behavior
Tree/Blackboard + EQS, GAS abilities, custom perception data assets, a faction "Tug of
War"), and it is unusually **data-forward**: perception, per-unit wiring, ability grants,
target selection, faction economy, and even most Behavior-Tree tuning live in **editable
data**, not code. That means the majority of "behavior" changes are reachable with the
same static-pak pipeline the stat mods already use. The hard boundary is
**decision/execution logic** (ability effects, spawn/replenish, awareness math, morale),
which is Kismet/native bytecode and only reachable with **UE4SS Lua at runtime**.

**Two vectors:**

| | Static pak | UE4SS Lua runtime |
|---|---|---|
| Tool | `retoc` + UAssetAPI / binary float patch | `RegisterHook`, `FindAllOf`, console `set` |
| Ships as | a normal Nexus pak (no UE4SS needed) | requires the end user to run RE-UE4SS via MO2 |
| Good for | any **data** property | **bytecode** logic + live tuning + prototyping |
| Risk | whole-asset clobber (rebase each patch) | UFunction/class renames on game updates |

---

## The AI stack, layer by layer

### 1. The pawn hub — `FWAIPawnDefinition` (`AIDEF_<Unit>`) · **data asset, easy**
One data asset wires each unit. `AIDEF_Europa_Soldier` for example:
- `BehaviorData.GoalBehaviors[]` — maps each `FWAIGoal_*` (**Idle / Investigate / Fight /
  SquadPatrol / GoHome / Defend**) → a Behavior Tree + a `bUseBehavior` bool. Repoint or
  disable a unit's behavior per goal *here*.
- `AbilitySetDefinition` → a `DD_AI_AbilitySet_*` (which abilities it's granted)
- `PawnClass` (the `BP_AI_*`), `NameTag` (`Pawn.AI.Europa.Soldier`), `TargetTypeTag`
  (`Pawn.Target.Biped.LowThreat.Rifleman`), `DamageToStagger` (180), traversal envelopes.

### 2. Perception — `FWAISensorDefinition_*` · **data assets, easy** (binding: medium)
Six sense types, each a data asset under `/Game/FW/AI/Shared/Awareness/Sensors/`:
`Vision, Hearing, Damage, Transference, ESP, Intuition`. Real Vision defaults:
`FarVisionRange 4000`, `NearVisionRange 1400`, `VeryNearVisionRange 850`, cone half-angles
67.25°/39.5°, plus per-GameplayTag `VisionModifiers` (e.g. crouch, `StealthRig`,
`isViolent`). Hearing collapses to radius `1.0` when crouching.

**Binding (verified):** `BP_AI_CharacterBase` carries an `FWAISenseComponent` whose
`InputSensorDefinitions` array points at the six **`_Default`** sensors. Rank-and-file
inherit that set. So:
- Editing `AIDEF_Sensor_Vision_Default` (etc.) changes perception for **every** unit on the
  default set — global, easy, but fans out.
- **Faction-specific** blinding needs either a unit that already has its own sensor asset
  (Stalker, Sniper, turret, HK, BlindMother, Opal…) or a rebind of that unit's pawn-BP
  `InputSensorDefinitions` (a BP-component edit — medium).

### 3. Noise — `AIDEF_Noise_*` · **data assets, easy**
Loudness taxonomy (weapon fire, sprint/walk, grenades) feeding hearing/detection.

### 4. Target & threat selection — `AIDEF_TargetEvaluator_*` / `AIDEF_ThreatEvaluator_*` · **data assets, easy**
The "who does the NPC shoot / consider dangerous" layer, and it's pure scalars/bools:
- `AIDEF_TargetEvaluator_Default`: `TargetScoringWeights {TheirThreat 95, Validity 25,
  Proximity 65, CurrentTarget 65, Player 0.0}`, `OuterTargetingDistance 5000`. **`Player` is
  an explicit bias knob.**
- `AIDEF_TargetEvaluator_Updated_Sniper_Deadly`: **`bIgnorePlayerPostScore: true`** — a
  one-bool "deprioritize the player" lever — plus No/HasTargetWeights (DangerClose, Damage,
  LineOfSight, …).
- `AIDEF_ThreatEvaluator_Default`: `ThreatScoringWeights {TheirAwareness 10, OurAwareness 80,
  Proximity 40, LastDamageInstigator 100}`.

### 5. Abilities — GAS · **mixed**
Pawns carry an `FWAbilitySystemComponent`. `DD_AI_AbilitySet_*` (data asset) is the grant
list — add/remove abilities = easy data. But `GA_AI_*` ability **effects/logic are Kismet
bytecode** → runtime only. Handy: `DD_AI_AbilitySet_Tank_Default` grants only `GA_Dead` (a
ready "de-fang" set). **Grant ≠ activate** — an ability fires only if its trigger tag is
emitted.

### 6. Behavior Trees / EQS · **node scalars: medium; logic: no**
`BT_<Unit>_Fight/_Idle/_Patrol`, `EQS_*`, `BTDecorator_*`. Node-instance UPROPERTY scalars
are overridable (e.g. `BTDecorator_CheckLowHealth.LowHealthPercentage 0.6`, `EQS_BackOff`
donut radius, a back-off `FacingThreatDotProduct`). The decision *logic* stays Kismet.
⚠ UAssetAPI byte-identical round-trip is **unverified** for cooked BTs — test a no-op
save/load first.

### 7. Factions — "Tug of War" · **DataTables easy; hostility: unknown**
`DT_FactionDamageToFactionScore` (damaging ScavengerNPC = **−100** rep, WaterThief **+2.88**,
the three armies +1.44), `DT_EnemyNameTagtoFactionScore`, `DT_FactionMapControl`, the
`DT_TugOfWar_*` set + `BP_TugOfWar_and_RadarManager`. The **map economy** is clean DataTables.
The raw who-attacks-whom / player-hostility matrix wasn't found as a clean table — likely
bytecode/runtime.

### 8. Spawning — Hunter-Killers, squads, scenarios · **CDO data + roster tables**
- **HK**: `BP_SpawnController_HunterKillers` CDO holds trigger thresholds
  (`OverallDamageCount 55000`, `OpenContainerCount 30`) + `UnitDefinitions` (pawn class,
  `SpawnCount`). Data — but on a BP-CDO (medium); the spawn logic is bytecode.
- **Roster**: `DT_ScenarioEncounters_NPCs` (RowStruct `NpcSpawnTableRow`) maps rows like
  `Europa_Soldier` → pawn class + tags — the clean "who normally shows up" DataTable.
- `DD_AI_EncounterFactionDef` maps each `BP_Enc_*` encounter → `{Faction, Difficulty}`.

### 9. Runtime — UE4SS Lua · **the bytecode vector + the tuning bench**
Installed: RE-UE4SS 1011 with `ConsoleCommandsMod` (`set` / `dump_object`),
`ConsoleEnablerMod`, `CheatManagerEnablerMod`, `BPModLoaderMod`. `set <class> <field> <val>`
runs `ImportText` over every loaded instance — live tuning with **zero code**. `RegisterHook`
+ `FindAllOf` cover everything data can't (logic, live mutation).

---

## Ranked mod avenues (value × feasibility)

| # | Mod | Vector | Difficulty | The edit |
|---|---|---|---|---|
| 1 | **Live console bench** (do first) | runtime | trivial | `dump_object …`, `set FWAISensorDefinition_Vision FarVisionRange 1000` |
| 2 | **Kill ESP wallhack** ✅ built | static | trivial | turret/HK ESP `RadiusMultiplier` 10000→1 |
| 3 | **Neuter Hunter-Killers** | both | easy | HK CDO `OverallDamageCount` 55000→2e9 |
| 4 | **Blind / deafen / stealth** ✅ built (runtime) | both | easy | Vision/Hearing ranges ↓ (per-unit = scoped) |
| 5 | **Glass-jaw + disable Fight** | static | easy | `AIDEF` `DamageToStagger` 180→10; `bUseBehavior=false` |
| 6 | **True-pacifist units** | static | medium | #5 + swap `AbilitySetDefinition` → Tank set (GA_Dead only) |
| 7 | **Target-selection tweaks** | static | easy | evaluator `Player` weight / `bIgnorePlayerPostScore` |
| 8 | **Encounter roster / difficulty** | static | easy | `DT_ScenarioEncounters_NPCs`, `DD_AI_EncounterFactionDef` |
| 9 | **Isolate enemies (no alert share)** | static | trivial | `Transference_Default` `MaxDegreesOfTransference` 2→0 |
| 10 | **BT tactical dials** | static | medium | `LowHealthPercentage`, back-off radii |
| 11 | **Ability/spawn/awareness logic** | runtime | hard | `RegisterHook` the GA/controller UFunction |

---

## The two proof-of-concepts (both in this repo)

### `mods/NoESPWallhack/` — static, **verified**
Extracts `AIDEF_Sensor_ESP_Turret_Scav` + `_HunterKiller` from the current base, flips
`RadiusMultiplier`/`HalfHeightMultiplier` `10000→1` with a self-verifying float patch,
repacks with `retoc`. Confirmed: `retoc verify` passes, and re-decoding the built pak over
the base reads back `1.0`/`1.0` — the override binds. Smallest possible proof that NPC
behavior is moddable via the static pipeline.

### `mods/FWStealth/` — runtime
UE4SS Lua: on `ClientRestart`, `FindAllOf("FWAISensorDefinition_Vision")` and scale the three
range bands by `FACTOR` (idempotent — remembers vanilla per object). Doubles as the tuning
bench; the console one-liner `set FWAISensorDefinition_Vision FarVisionRange 1000` does the
same with no mod.

---

## Caveats (learned the hard way / from the review pass)

1. **Whole-asset override** — a pak replaces the *entire* asset with your snapshot, dropping
   anything a future patch adds. Rebase every edit on the current cook (all build scripts here
   re-extract the current base, so they're patch-safe).
2. **UAssetAPI byte-identical round-trip is proven only for DataTables/DataAssets** — unverified
   for cooked Behavior Trees and BP-CDOs. No-op test before trusting structural BT/BP edits.
3. **Only unique float values are binary-patch-safe.** Duplicated scalars (WaitTime 3.0,
   ConeHalfAngle 1.0) need UAssetAPI export-indexed edits instead of find/replace.
4. **Grant ≠ activate**, and nulling `Fight` still leaves `GA_AI_Melee` — true pacifism needs
   the ability-set strip too.
5. **`DamageToStagger` is a stagger threshold, not HP.** Don't conflate with boss health
   (bosses ~1e9 HP, killed by stun→3 DetPacks).

---

## Open frontiers (need more digging)

- **Faction hostility matrix** — no clean who-attacks-whom table found; likely runtime.
- **Enemy accuracy / fire-rate** — `BTTask_FireWeapon` reads a blackboard key; the source that
  seeds it isn't traced yet.
- **Morale** — BTs *read* `State.IsBroken / IsRetreating`; nothing found *writing* them
  (likely bytecode) → a "make enemies rout/panic" mod is runtime-only.
- **SyncKill / stealth-execution** (`FWAIGA_SyncKillVictim`, `SyncKillMaxPlayerHealth 450`) —
  noted, not yet explored as a mod target.

---

## The recommended workflow

**Console-tune → freeze to pak.** Launch via MO2, `dump_object` the asset to read its live
fields, `set` values until it feels right (resolves questions like the VisionModifier sign
with no rebuild), then bake the winning numbers into a static pak (per-unit assets, not
`_Default`, to keep scope tight) so it ships on Nexus without UE4SS.
