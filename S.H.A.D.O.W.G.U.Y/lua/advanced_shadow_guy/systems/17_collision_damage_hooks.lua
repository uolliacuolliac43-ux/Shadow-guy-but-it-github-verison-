local SHADOW_GUY_CLASS = "npc_shadow_guy"
local RAGDOLL_CLASS = "prop_ragdoll"
local NPC_KILL_FORCE = 200000

local function IsShadowGuyEntity(ent)
    return ent:GetClass() == SHADOW_GUY_CLASS
end

local function IsRagdollEntity(ent)
    return ent:GetClass() == RAGDOLL_CLASS
end

local function ShouldIgnoreCollisionWithShadowGuy(otherEnt, isTargetable)
    return otherEnt:IsPlayer() or isTargetable or IsRagdollEntity(otherEnt)
end

local function ShouldDisableShadowGuyCollision(ent1, ent2)
    local isShadowGuy1 = IsShadowGuyEntity(ent1)
    local isShadowGuy2 = IsShadowGuyEntity(ent2)
    local isTargetable1 = IsTargetableNPC(ent1)
    local isTargetable2 = IsTargetableNPC(ent2)

    return (isShadowGuy1 and ShouldIgnoreCollisionWithShadowGuy(ent2, isTargetable2)) or
           (isShadowGuy2 and ShouldIgnoreCollisionWithShadowGuy(ent1, isTargetable1))
end

-- Prevent Collision Between Players and NPC
if SERVER then
    hook.Add("ShouldCollide", "ShadowGuy_ShouldCollide", function(ent1, ent2)
        if ShouldDisableShadowGuyCollision(ent1, ent2) then
            return false
        end

        return nil
    end)
end

local function IsShadowGuyDamageToTargetableNPC(target, attacker)
    return IsValid(attacker) and IsShadowGuyEntity(attacker) and IsValid(target) and IsTargetableNPC(target)
end

local function IsLethalDamage(target, dmginfo)
    return target:Health() <= dmginfo:GetDamage()
end

local function GetFlatDamageForceDirection(target, attacker)
    local dir = target:GetPos() - attacker:GetPos()
    dir.z = 0
    if dir:LengthSqr() > 0 then
        return dir:GetNormalized()
    end

    return nil
end

local function ApplyNPCDeathDamageForce(target, attacker, dmginfo)
    if not IsLethalDamage(target, dmginfo) then
        return
    end

    local dir = GetFlatDamageForceDirection(target, attacker)
    if dir then
        dmginfo:SetDamageForce(dir * NPC_KILL_FORCE)
    end
end

local function AttributeNPCKillToTarget(target, dmginfo)
    dmginfo:SetAttacker(target)
end

-- Global Hook for NPC Suicide Attribution in Kill Feed
if SERVER then
    hook.Add("EntityTakeDamage", "ShadowGuy_NPCSuicide", function(target, dmginfo)
        local attacker = dmginfo:GetAttacker()
        if IsShadowGuyDamageToTargetableNPC(target, attacker) then
            ApplyNPCDeathDamageForce(target, attacker, dmginfo)
            AttributeNPCKillToTarget(target, dmginfo)
        end
    end)
end
