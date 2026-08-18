local SHARED_FILE = "shared.lua"
local CLIENT_FILE = "cl_init.lua"

AddCSLuaFile(SHARED_FILE)
AddCSLuaFile(CLIENT_FILE)

include(SHARED_FILE)
