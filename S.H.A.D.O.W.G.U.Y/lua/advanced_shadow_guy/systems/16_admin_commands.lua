if SERVER then
    local MODE_PRESETS = {
        passive = {
            {"shadowguy_probability_charge", "0"},
            {"shadowguy_probability_teleport", "1"},
            {"shadowguy_probability_chase", "0"},
            {"shadowguy_chase_max_multiplier_chance", "0.00"},
            {"shadowguy_respawn_min_time", "20"},
            {"shadowguy_respawn_max_time", "50"},
            {"shadowguy_disable_triggers", "0"},
            {"shadowguy_disable_sight", "0"},
            {"shadowguy_disable_clues", "0"},
            {"shadowguy_chase_debug", "0"},
            {"shadowguy_nav_tracker_debug", "0"},
            {"shadowguy_chase_to_charge_chance", "0"},
            {"shadowguy_chase_to_charge_near", "0"},
            {"shadowguy_ignore_npcs", "0"},
            {"shadowguy_disable_creep_slowdown", "0"},
            {"shadowguy_speed_multiplier", "1"}
        },
        default = {
            {"shadowguy_mode", "default"},
            {"shadowguy_probability_charge", "0.10"},
            {"shadowguy_probability_teleport", "0.45"},
            {"shadowguy_probability_chase", "0.45"},
            {"shadowguy_chase_max_multiplier_chance", "0.10"},
            {"shadowguy_respawn_min_time", "2"},
            {"shadowguy_respawn_max_time", "25"},
            {"shadowguy_light_toggle_all_chance", "0.02"},
            {"shadowguy_light_toggle_three_chance", "0.25"},
            {"shadowguy_light_toggle_one_chance", "0.73"},
            {"shadowguy_light_toggle_all_radius", "1000"},
            {"shadowguy_light_toggle_three_radius", "500"},
            {"shadowguy_light_toggle_one_radius", "300"},
            {"shadowguy_physobj_fling_ten_chance", "0.25"},
            {"shadowguy_physobj_fling_three_chance", "0.75"},
            {"shadowguy_fling_radius_three", "350"},
            {"shadowguy_fling_radius_ten", "800"},
            {"shadowguy_fling_force_multiplier", "5000"},
            {"shadowguy_fling_upward_force", "2500"},
            {"shadowguy_stare_threshold_charge", "0.16"},
            {"shadowguy_stare_threshold_teleport", "0.16"},
            {"shadowguy_teleport_delay", "0.4"},
            {"shadowguy_door_toggle_chance", "0.3"},
            {"shadowguy_chase_detection_radius", "250"},
            {"shadowguy_chase_detection_fov", "60"},
            {"shadowguy_max_fling_per_scan", "2"},
            {"shadowguy_scan_interval", "0.5"},
            {"shadowguy_min_player_distance", "100"},
            {"shadowguy_min_dist_from_last_spawn", "100"},
            {"shadowguy_kill_distance", "34"},
            {"shadowguy_spawn_min_distance", "200"},
            {"shadowguy_spawn_max_distance", "500"},
            {"shadowguy_visibility_distance", "1500"},
            {"shadowguy_minimum_visibility_distance", "700"},
            {"shadowguy_fov_coverage", "100"},
            {"shadowguy_cooldown_time", "60"},
            {"shadowguy_max_respawn_attempts", "20"},
            {"shadowguy_light_toggle_interval", "5"},
            {"shadowguy_prop_fling_interval", "3"},
            {"shadowguy_spawn_preference", "0"},
            {"shadowguy_spawn_prob_very_close", "0.05"},
            {"shadowguy_spawn_prob_close", "0.30"},
            {"shadowguy_spawn_prob_medium", "0.40"},
            {"shadowguy_spawn_prob_large", "0.25"},
            {"shadowguy_distance_preference", "0"},
            {"shadowguy_flicker_chance", "0.12"},
            {"shadowguy_creep_chance", "0.80"},
            {"shadowguy_disable_triggers", "0"},
            {"shadowguy_disable_sight", "0"},
            {"shadowguy_disable_clues", "0"},
            {"shadowguy_ignore_npcs", "0"},
            {"shadowguy_disable_creep_slowdown", "0"},
            {"shadowguy_chase_max_multiplier_chance", "0.10"},
            {"shadowguy_chase_debug", "0"},
            {"shadowguy_creep_debug", "0"},
            {"shadowguy_charge_debug", "0"},
            {"shadowguy_nav_tracker_debug", "0"},
            {"shadowguy_chase_to_charge_chance", "0.30"},
            {"shadowguy_chase_to_charge_near", "0.75"},
            {"shadowguy_speed_multiplier", "1"}
        },
        aggressive = {
            {"shadowguy_probability_charge", "0.45"},
            {"shadowguy_probability_teleport", "0.10"},
            {"shadowguy_probability_chase", "0.45"},
            {"shadowguy_chase_max_multiplier_chance", "0.40"},
            {"shadowguy_respawn_min_time", "1"},
            {"shadowguy_respawn_max_time", "25"},
            {"shadowguy_disable_triggers", "0"},
            {"shadowguy_disable_sight", "0"},
            {"shadowguy_disable_clues", "0"},
            {"shadowguy_chase_debug", "0"},
            {"shadowguy_nav_tracker_debug", "0"},
            {"shadowguy_chase_to_charge_chance", "0.40"},
            {"shadowguy_chase_to_charge_near", "0.80"},
            {"shadowguy_ignore_npcs", "0"},
            {"shadowguy_disable_creep_slowdown", "0"},
            {"shadowguy_speed_multiplier", "1"}
        }
    }

    local RESET_DEFAULT_CONVARS = {
        "shadowguy_mode",
        "shadowguy_probability_charge",
        "shadowguy_probability_teleport",
        "shadowguy_probability_chase",
        "shadowguy_respawn_min_time",
        "shadowguy_respawn_max_time",
        "shadowguy_light_toggle_all_chance",
        "shadowguy_light_toggle_three_chance",
        "shadowguy_light_toggle_one_chance",
        "shadowguy_light_toggle_all_radius",
        "shadowguy_light_toggle_three_radius",
        "shadowguy_light_toggle_one_radius",
        "shadowguy_physobj_fling_ten_chance",
        "shadowguy_physobj_fling_three_chance",
        "shadowguy_fling_radius_three",
        "shadowguy_fling_radius_ten",
        "shadowguy_fling_force_multiplier",
        "shadowguy_fling_upward_force",
        "shadowguy_stare_threshold_charge",
        "shadowguy_stare_threshold_teleport",
        "shadowguy_teleport_delay",
        "shadowguy_door_toggle_chance",
        "shadowguy_chase_detection_radius",
        "shadowguy_chase_detection_fov",
        "shadowguy_max_fling_per_scan",
        "shadowguy_scan_interval",
        "shadowguy_min_player_distance",
        "shadowguy_min_dist_from_last_spawn",
        "shadowguy_kill_distance",
        "shadowguy_spawn_min_distance",
        "shadowguy_spawn_max_distance",
        "shadowguy_visibility_distance",
        "shadowguy_minimum_visibility_distance",
        "shadowguy_fov_coverage",
        "shadowguy_cooldown_time",
        "shadowguy_max_respawn_attempts",
        "shadowguy_light_toggle_interval",
        "shadowguy_prop_fling_interval",
        "shadowguy_spawn_preference",
        "shadowguy_spawn_prob_very_close",
        "shadowguy_spawn_prob_close",
        "shadowguy_spawn_prob_medium",
        "shadowguy_spawn_prob_large",
        "shadowguy_distance_preference",
        "shadowguy_flicker_chance",
        "shadowguy_creep_chance",
        "shadowguy_disable_triggers",
        "shadowguy_disable_sight",
        "shadowguy_disable_clues",
        "shadowguy_ignore_npcs",
        "shadowguy_disable_creep_slowdown",
        "shadowguy_chase_max_multiplier_chance",
        "shadowguy_chase_debug",
        "shadowguy_creep_debug",
        "shadowguy_charge_debug",
        "shadowguy_nav_tracker_debug",
        "shadowguy_chase_to_charge_chance",
        "shadowguy_chase_to_charge_near",
        "shadowguy_speed_multiplier"
    }

    local function CanRunAdminCommand(ply)
        if not ply:IsAdmin() then
            ply:ChatPrint("Only admins can use this command.")
            return false
        end

        return true
    end

    local function AddAdminCommand(commandName, callback)
        concommand.Add(commandName, function(ply, cmd, args)
            if not CanRunAdminCommand(ply) then
                return
            end

            callback(ply, cmd, args)
        end)
    end

    local function NotifyCommandSource(ply, message)
        if IsValid(ply) then
            ply:ChatPrint(message)
        else
            print(message)
        end
    end

    local function ApplyPreset(settings)
        for _, setting in ipairs(settings) do
            RunConsoleCommand(setting[1], setting[2])
        end
    end

    local function RespawnAllShadowGuys()
        local npcs = ents.FindByClass("npc_shadow_guy")
        if #npcs == 0 then
            return
        end
        for _, npc in ipairs(npcs) do
            npc:RespawnNPC()
        end
    end

    local function ResetDefaultConVars()
        for _, cvar in ipairs(RESET_DEFAULT_CONVARS) do
            local convar = GetConVar(cvar)
            if convar then
                convar:Revert()
            end
        end
    end

    AddAdminCommand("shadowguy_respawn", function(ply, cmd, args)
        RespawnAllShadowGuys()
    end)

    AddAdminCommand("shadowguy_passive", function(ply, cmd, args)
        ApplyPreset(MODE_PRESETS.passive)
        NotifyCommandSource(ply, "Passive Mode Selected")
    end)

    AddAdminCommand("shadowguy_default", function(ply, cmd, args)
        ApplyPreset(MODE_PRESETS.default)
        NotifyCommandSource(ply, "Default Mode Selected - All settings reset to default.")
    end)

    AddAdminCommand("shadowguy_aggressive", function(ply, cmd, args)
        ApplyPreset(MODE_PRESETS.aggressive)
        NotifyCommandSource(ply, "Aggressive Mode Selected")
    end)

    AddAdminCommand("shadowguy_reset_defaults", function(ply, cmd, args)
        ResetDefaultConVars()
        NotifyCommandSource(ply, "All Shadow Guy settings have been reset to default.")
    end)
end
