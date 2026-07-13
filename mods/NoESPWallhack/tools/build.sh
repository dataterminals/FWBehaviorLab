#!/usr/bin/env bash
# Build the No-ESP-Wallhack behavior PoC pak.
# Extracts the two "cheat ESP" sensor data assets from the CURRENT base cook, collapses
# their 10000x detection multipliers to 1x, and repacks as a zen (utoc/ucas/pak) override.
# Pure data-asset edit (no Kismet bytecode) => lowest-risk possible behavior mod.
#
# Requires: retoc.exe, the game installed, python3. Re-run after a game patch (re-extracts
# the current base, so it never ships a stale cook).
set -euo pipefail

REPO="H:/Github Repositories/FWBehaviorLab/mods/NoESPWallhack"
GAME_PAKS="H:/SteamLibrary/steamapps/common/The Forever Winter/Windows/ForeverWinter/Content/Paks"
AES="0x84B2244BE0AF90C22976D739FA0665569219F4CEA119CEA37C81F2D9ABEE4795"
RETOC="H:/Github Repositories/UnkillablesRebalanceFix/tools/retoc/retoc.exe"
PY="${PY:-python3}"

BUILD="$REPO/work/build-legacy"
OUT="$REPO/dist/NoESPWallhack"
PAK="800_NoESPWallhack_P"
KEYS="AIDEF_Sensor_ESP_Turret_Scav AIDEF_Sensor_ESP_HunterKiller"

echo "[1/4] to-legacy the two ESP wallhack sensors from CURRENT base"
rm -rf "$BUILD"; mkdir -p "$BUILD"
for k in $KEYS; do
  "$RETOC" -a "$AES" to-legacy --version UE5_4 -f "$k" "$GAME_PAKS" "$BUILD"
done

echo "[2/4] extracted tree:"
find "$BUILD" -name "AIDEF_Sensor_ESP_*" | sort
ls "$BUILD/scriptobjects.bin" >/dev/null && echo "  scriptobjects.bin present"

echo "[3/4] patch 10000 -> 1 (self-verifying)"
"$PY" "$REPO/tools/patch_esp.py" "$BUILD"

echo "[4/4] to-zen -> $PAK + verify"
rm -rf "$OUT"; mkdir -p "$OUT"
"$RETOC" to-zen --version UE5_4 "$BUILD" "$OUT/$PAK.utoc"
"$RETOC" verify "$OUT/$PAK.utoc"
ls -la "$OUT"
echo "DONE -> $OUT"
