-- FWStealth — cut enemy vision at runtime (UE4SS Lua behavior-mod PoC)
--
-- Scales the three vision range bands on every FWAISensorDefinition_Vision data asset the
-- game has loaded, so enemies acquire you later and lose you sooner. This is the runtime
-- counterpart to a static pak edit: nothing is repacked, and there is no whole-asset clobber
-- (we mutate the live objects). Requires launching through MO2 with RE-UE4SS active.
--
-- Why runtime for this: it is the same class of edit you could ship as a pak, but it
-- doubles as the live-tuning workflow — change FACTOR, relaunch, feel the difference, then
-- (optionally) freeze the winning number into a static pak. For behavior that is *bytecode*
-- (ability effects, spawn logic) runtime is the ONLY vector; this PoC just proves the
-- reflection-write mechanism on the easy case first.

local FACTOR = 0.25   -- 0.25 = quarter vision range. 1.0 = vanilla. Tune to taste.
local FIELDS = { "FarVisionRange", "NearVisionRange", "VeryNearVisionRange" }

-- addr -> { field -> vanilla value }.  Remembering the original makes re-applies idempotent
-- (ClientRestart fires on every respawn/level load; without this, 0.25 would compound).
local vanilla = {}

local function applyStealth()
    local sensors = FindAllOf("FWAISensorDefinition_Vision")
    if not sensors then
        print("[FWStealth] no FWAISensorDefinition_Vision loaded yet\n")
        return
    end
    local n = 0
    for _, s in pairs(sensors) do
        if s:IsValid() then
            local addr = s:GetAddress()
            local rec = vanilla[addr]
            if not rec then rec = {}; vanilla[addr] = rec end
            for _, f in ipairs(FIELDS) do
                local ok, cur = pcall(function() return s[f] end)
                if ok and type(cur) == "number" then
                    if rec[f] == nil then rec[f] = cur end   -- first sight: capture vanilla
                    s[f] = rec[f] * FACTOR                    -- always from vanilla => idempotent
                end
            end
            n = n + 1
        end
    end
    print(string.format("[FWStealth] applied factor %.2f to %d vision sensor defs\n", FACTOR, n))
end

-- These data assets load lazily, so re-apply on each spawn / level transition. Defer a beat
-- so late-loaded defs are present. Mirrors CheatManagerEnablerMod's ClientRestart hook.
RegisterHook("/Script/Engine.PlayerController:ClientRestart", function(self, NewPawn)
    ExecuteWithDelay(1500, function()
        ExecuteInGameThread(applyStealth)
    end)
end)

-- and once at mod load, in case sensors are already resident
ExecuteInGameThread(applyStealth)

print("[FWStealth] loaded — vision FACTOR = " .. tostring(FACTOR) .. "\n")

--------------------------------------------------------------------------------------------
-- Zero-code equivalent (no mod needed), type in the in-game console (ConsoleEnablerMod is on):
--     set FWAISensorDefinition_Vision FarVisionRange 1000
--     set FWAISensorDefinition_Vision NearVisionRange 400
-- `set` runs ImportText over every loaded instance of the class — same effect, instantly,
-- great for finding the number you like before you bake it into FACTOR (or into a pak).
--------------------------------------------------------------------------------------------
