AddCSLuaFile()
ENT.Type = "nextbot"
ENT.Base = "base_nextbot"
ENT.Spawnable = true

if SERVER then
    local CONVAR_NAME = 1
    local CONVAR_DEFAULT = 2
    local CONVAR_DESCRIPTION = 3

    local SHADOW_GUY_CONVARS = {
        {"shadowguy_mode", "default", "Sets the behavior mode for Advanced Shadow Guy NPCs. Options: passive, default, aggressive"},
        {"shadowguy_probability_charge", "0.10", "Weight for charging when stared at"},
        {"shadowguy_probability_teleport", "0.45", "Weight for teleporting when stared at"},
        {"shadowguy_probability_chase", "0.45", "Weight for chasing when stared at"},
        {"shadowguy_respawn_min_time", "2", "Minimum time in seconds before respawning"},
        {"shadowguy_respawn_max_time", "25", "Maximum time in seconds before respawning"},
        {"shadowguy_light_toggle_all_chance", "0.02", "Weight for toggling all lights within radius"},
        {"shadowguy_light_toggle_three_chance", "0.25", "Weight for toggling three lights within radius"},
        {"shadowguy_light_toggle_one_chance", "0.73", "Weight for toggling one light within radius"},
        {"shadowguy_light_toggle_all_radius", "1000", "Radius for toggling all lights"},
        {"shadowguy_light_toggle_three_radius", "500", "Radius for toggling three lights"},
        {"shadowguy_light_toggle_one_radius", "300", "Radius for toggling one light"},
        {"shadowguy_physobj_fling_ten_chance", "0.25", "Weight for flinging ten physics objects"},
        {"shadowguy_physobj_fling_three_chance", "0.75", "Weight for flinging three physics objects"},
        {"shadowguy_fling_radius_three", "350", "Radius for flinging three physics objects"},
        {"shadowguy_fling_radius_ten", "800", "Radius for flinging ten physics objects"},
        {"shadowguy_fling_force_multiplier", "5000", "Force multiplier for flinging physics objects"},
        {"shadowguy_fling_upward_force", "2500", "Upward force for flinging physics objects"},
        {"shadowguy_stare_threshold_charge", "0.16", "Stare time threshold for charging"},
        {"shadowguy_stare_threshold_teleport", "0.16", "Stare time threshold for teleporting"},
        {"shadowguy_teleport_delay", "0.4", "Delay in seconds before another safe teleport can occur"},
        {"shadowguy_door_toggle_chance", "0.3", "Chance to toggle a door"},
        {"shadowguy_chase_detection_radius", "250", "Radius for detecting physics objects during chase"},
        {"shadowguy_chase_detection_fov", "60", "Field of view for detecting physics objects during chase"},
        {"shadowguy_max_fling_per_scan", "2", "Maximum physics objects to fling per scan"},
        {"shadowguy_scan_interval", "0.5", "Interval between scans for physics objects during chase"},
        {"shadowguy_min_player_distance", "100", "Minimum distance from player for spawning"},
        {"shadowguy_min_dist_from_last_spawn", "100", "Minimum distance from last spawn position"},
        {"shadowguy_kill_distance", "34", "Distance at which NPC kills player"},
        {"shadowguy_spawn_min_distance", "200", "Minimum spawn distance from player"},
        {"shadowguy_spawn_max_distance", "500", "Maximum spawn distance from player"},
        {"shadowguy_visibility_distance", "1500", "Visibility distance"},
        {"shadowguy_minimum_visibility_distance", "700", "Minimum visibility distance"},
        {"shadowguy_fov_coverage", "100", "Field of view coverage in degrees"},
        {"shadowguy_cooldown_time", "60", "Cooldown time after failed respawn attempts"},
        {"shadowguy_max_respawn_attempts", "20", "Maximum respawn attempts before cooldown"},
        {"shadowguy_light_toggle_interval", "5", "Interval in respawns for toggling lights (0 to disable)"},
        {"shadowguy_prop_fling_interval", "3", "Interval in respawns for flinging props (0 to disable)"},
        {"shadowguy_spawn_preference", "0", "Spawn preference: 0 = Default, 1 = Outdoor, 2 = Indoor"},
        {"shadowguy_spawn_prob_very_close", "0.05", "Weight for spawning very close"},
        {"shadowguy_spawn_prob_close", "0.30", "Weight for spawning close"},
        {"shadowguy_spawn_prob_medium", "0.40", "Weight for spawning at medium distance"},
        {"shadowguy_spawn_prob_large", "0.25", "Weight for spawning at large distance"},
        {"shadowguy_distance_preference", "0", "Distance preference: 0 = Default, 1 = Very Close, 2 = Close, 3 = Medium, 4 = Large"},
        {"shadowguy_flicker_chance", "0.12", "Chance to flicker lights when stared at"},
        {"shadowguy_creep_chance", "0.80", "Chance to enter creep mode on spawn"},
        {"shadowguy_disable_triggers", "0", "Disable player triggers for Shadow Guy (for testing)"},
        {"shadowguy_disable_sight", "0", "Disable Shadow Guy seeing players (debug)"},
        {"shadowguy_disable_clues", "0", "Disable player clues for Shadow Guy (debug)"},
        {"shadowguy_ignore_npcs", "0", "Ignore NPCs for targeting"},
        {"shadowguy_disable_creep_slowdown", "0", "Disable near player creep slowdown (debug)"},
        {"shadowguy_chase_max_multiplier_chance", "0.10", "Chance for max speed multiplier in chase"},
        {"shadowguy_chase_debug", "0", "Enable chase debug prints"},
        {"shadowguy_creep_debug", "0", "Enable creep debug prints"},
        {"shadowguy_charge_debug", "0", "Enable charge debug prints"},
        {"shadowguy_nav_tracker_debug", "0", "Draw a through-wall nav route from each player to the nearest Shadow Guy"},
        {"shadowguy_chase_to_charge_chance", "0.30", "Chance at end of chase to ramp up and charge instead of disappearing"},
        {"shadowguy_chase_to_charge_near", "0.75", "Chance at end of chase to ramp up and charge when player is close (≤275 units)"},
        {"shadowguy_speed_multiplier", "1", "Global speed multiplier for the Shadow Guy (0 to 2, default 1). Does NOT affect creep mode."},
    }

    local function CreateShadowGuyConVar(definition)
        CreateConVar(
            definition[CONVAR_NAME],
            definition[CONVAR_DEFAULT],
            FCVAR_REPLICATED,
            definition[CONVAR_DESCRIPTION]
        )
    end

    local function CreateShadowGuyConVars()
        for _, definition in ipairs(SHADOW_GUY_CONVARS) do
            CreateShadowGuyConVar(definition)
        end
    end

    CreateShadowGuyConVars()
end

function ENT:SelectWeightedOption(options, fallbackValue)
    local totalWeight = 0

    for _, option in ipairs(options) do
        option.weight = math.max(tonumber(option.weight) or 0, 0)
        totalWeight = totalWeight + option.weight
    end

    if totalWeight <= 0 then
        return fallbackValue
    end

    local roll = math.Rand(0, totalWeight)
    local cumulativeWeight = 0

    for _, option in ipairs(options) do
        cumulativeWeight = cumulativeWeight + option.weight
        if option.weight > 0 and roll <= cumulativeWeight then
            return option.value
        end
    end

    return fallbackValue
end

local function IsTurretClass(class)
    return string.find(class:lower(), "turret") ~= nil
end

local function IsLambdaPlayerEntity(ent, class)
    return class == "npc_lambdaplayer" or (ent.IsLambdaPlayer and ent.IsLambdaPlayer == true)
end

function IsTargetableNPC(ent)
    local class = ent:GetClass()

    if IsTurretClass(class) then return false end

    return ent:IsNPC() or IsLambdaPlayerEntity(ent, class)
end
