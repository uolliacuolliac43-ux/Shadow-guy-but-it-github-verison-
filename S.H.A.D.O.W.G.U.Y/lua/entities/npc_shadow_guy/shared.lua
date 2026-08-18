local SHADOW_GUY_LOADER_FILE = "advanced_shadow_guy/systems/loader.lua"

if SERVER then
    AddCSLuaFile(SHADOW_GUY_LOADER_FILE)
end

include(SHADOW_GUY_LOADER_FILE)
