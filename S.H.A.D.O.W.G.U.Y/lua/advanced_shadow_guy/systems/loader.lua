local SHADOW_GUY_SYSTEM_FILES = {
    "advanced_shadow_guy/systems/01_entity_bootstrap_convars.lua",
    "advanced_shadow_guy/systems/02_spawn_environment.lua",
    "advanced_shadow_guy/systems/03_world_props.lua",
    "advanced_shadow_guy/systems/04_world_doors_lights.lua",
    "advanced_shadow_guy/systems/05_nav_and_lifecycle.lua",
    "advanced_shadow_guy/systems/06_spawning.lua",
    "advanced_shadow_guy/systems/07_sight_and_watch.lua",
    "advanced_shadow_guy/systems/08_clue_helpers.lua",
    "advanced_shadow_guy/systems/09_creep_behavior.lua",
    "advanced_shadow_guy/systems/10_chase_behavior.lua",
    "advanced_shadow_guy/systems/11_charge_behavior.lua",
    "advanced_shadow_guy/systems/12_movement_obstacles.lua",
    "advanced_shadow_guy/systems/13_visibility_state.lua",
    "advanced_shadow_guy/systems/14_client_render.lua",
    "advanced_shadow_guy/systems/15_cleanup_and_manipulation.lua",
    "advanced_shadow_guy/systems/16_admin_commands.lua",
    "advanced_shadow_guy/systems/17_collision_damage_hooks.lua",
    "advanced_shadow_guy/systems/18_ground_helpers.lua",
    "advanced_shadow_guy/systems/19_client_menu.lua",
    "advanced_shadow_guy/systems/20_global_hooks_think.lua"
}

local function SendSystemFilesToClient()
    for _, fileName in ipairs(SHADOW_GUY_SYSTEM_FILES) do
        AddCSLuaFile(fileName)
    end
end

local function IncludeSystemFiles()
    for _, fileName in ipairs(SHADOW_GUY_SYSTEM_FILES) do
        include(fileName)
    end
end

if SERVER then
    SendSystemFilesToClient()
end

IncludeSystemFiles()
