-- Global Hooks for Player Manipulations and Door Use
local function IsPlayerDoorUseInput(ent, input, activator)
    if not table.HasValue(DOOR_CLASSES, ent:GetClass()) then
        return false
    end
    if string.lower(input) ~= "use" then
        return false
    end
    if not (IsValid(activator) and activator:IsPlayer()) then
        return false
    end

    return CurTime() > (ent:GetVar("LastToggleTime") or 0)
end

local function TryAddDoorUseClueToNPC(npc, door)
    if not npc.isCreeping then
        return
    end

    local dist = npc:GetPos():Distance(door:GetPos())
    if dist < 1600 then
        local chance = math.max(0.3, 1 - dist / 1600)
        if math.random() < chance and GetConVarNumber("shadowguy_disable_clues") == 0 then
            table.insert(npc.clues, {pos = door:GetPos(), time = CurTime()})
            if GetConVarNumber("shadowguy_creep_debug") == 1 then
                print(string.format("[ShadowGuy %d Creep Debug] Clue added from player door use at %s (dist %.1f)", npc:EntIndex(), tostring(door:GetPos()), dist))
            end
        elseif GetConVarNumber("shadowguy_creep_debug") == 1 then
            print(string.format("[ShadowGuy %d Creep Debug] Door clue ignored (chance %.2f > %.2f or clues disabled)", npc:EntIndex(), chance, math.random()))
        end
    end
end

local function AddDoorUseClues(door)
    for _, npc in ipairs(ents.FindByClass("npc_shadow_guy")) do
        TryAddDoorUseClueToNPC(npc, door)
    end
end

if SERVER then
    hook.Add("AcceptInput", "ShadowGuy_DoorUse", function(ent, input, activator, caller, value)
        if IsPlayerDoorUseInput(ent, input, activator) then
            ent:SetVar("LastToggleTime", CurTime() + 2)
            AddDoorUseClues(ent)
        end
    end)
end

function ENT:IsCurrentClue(clue)
    return self.followingClue and clue.pos == self.currentCluePos and clue.time == self.currentClueTime
end

function ENT:CleanupExpiredClues()
    if #self.clues > 0 then
        for i = #self.clues, 1, -1 do
            local c = self.clues[i]
            if CurTime() - c.time > 30 and not self:IsCurrentClue(c) then
                table.remove(self.clues, i)
            end
        end
    end
end

function ENT:GetUnstuckFilter()
    return function(ent)
        if ent == self then return true end
        if ent:GetClass() == "prop_ragdoll" then return true end
        return false
    end
end

function ENT:TraceCurrentCollision(mins, maxs)
    return util.TraceHull({
        start = self:GetPos(),
        endpos = self:GetPos(),
        mins = mins,
        maxs = maxs,
        filter = self:GetUnstuckFilter(),
        mask = MASK_SOLID
    })
end

function ENT:GetUnstuckOffsets()
    return {
        Vector(32, 0, 0), Vector(-32, 0, 0), Vector(0, 32, 0), Vector(0, -32, 0),
        Vector(32, 32, 0), Vector(32, -32, 0), Vector(-32, 32, 0), Vector(-32, -32, 0),
        Vector(64, 0, 0), Vector(-64, 0, 0), Vector(0, 64, 0), Vector(0, -64, 0),
        Vector(90, 0, 0), Vector(-90, 0, 0), Vector(0, 90, 0), Vector(0, -90, 0)
    }
end

function ENT:TraceUnstuckPosition(pos, mins, maxs)
    return util.TraceHull({
        start = pos,
        endpos = pos,
        mins = mins,
        maxs = maxs,
        filter = self:GetUnstuckFilter(),
        mask = MASK_SOLID
    })
end

function ENT:FindSafeUnstuckPos(startPos, mins, maxs)
    for _, offset in ipairs(self:GetUnstuckOffsets()) do
        local newPos = startPos + offset
        local trace = self:TraceUnstuckPosition(newPos, mins, maxs)
        if not trace.StartSolid then
            return newPos
        end
    end

    local navArea = navmesh.GetNearestNavArea(startPos, false, 500, false)
    if navArea then
        return navArea:GetRandomPoint()
    end

    return nil
end

function ENT:UpdateSolidUnstuck()
    if not (SERVER and CurTime() > self.nextUnstuckCheck) then
        return
    end

    self.nextUnstuckCheck = CurTime() + 1
    local mins, maxs = self:GetCollisionBounds()
    local trace = self:TraceCurrentCollision(mins, maxs)
    if trace.StartSolid then
        local safePos = self:FindSafeUnstuckPos(self:GetPos(), mins, maxs)
        if safePos then
            self:SetPos(safePos)
        end
    end
end

function ENT:HasNearbyTargetableNPC(radius)
    local pos = self:GetPos()
    for _, ent in ipairs(ents.FindInSphere(pos, radius)) do
        if IsTargetableNPC(ent) and ent ~= self and ent:Health() > 0 then
            return true
        end
    end

    return false
end

function ENT:UpdateNPCObstacleAvoidance()
    if not (SERVER and CurTime() > self.nextAvoidCheck) then
        return
    end

    self.nextAvoidCheck = CurTime() + 0.1
    local nearNPC = self:HasNearbyTargetableNPC(100)
    self.loco:SetAvoidAllowed(not nearNPC)
end

function ENT:KillNearbyTargetableNPCs()
    if not (SERVER and not self:GetNWBool("IsInvisible") and GetConVarNumber("shadowguy_ignore_npcs") == 0) then
        return
    end

    local killDist = GetConVarNumber("shadowguy_kill_distance")
    local npcs = ents.FindInSphere(self:GetPos(), killDist)
    for _, npc in ipairs(npcs) do
        if IsTargetableNPC(npc) and npc:Health() > 0 and npc ~= self then
            npc:TakeDamage(9999999, self, self)
        end
    end
end

function ENT:UpdateRagdollProcessing()
    if SERVER and CurTime() > self.nextRagdollCheck then
        self.nextRagdollCheck = CurTime() + 0.5
        self:ProcessNearbyRagdolls()
    end
end

-- Think Function
function ENT:Think()
    self:CleanupExpiredClues()
    self:UpdateSolidUnstuck()
    self:UpdateNPCObstacleAvoidance()
    self:KillNearbyTargetableNPCs()
    self:UpdateRagdollProcessing()
end

-- Check if near door
function ENT:IsNearDoor()
    local pos = self:GetPos()
    local doors = ents.FindInSphere(pos, 50)
    for _, ent in ipairs(doors) do
        if self:IsDoorEntity(ent) then
            return true
        end
    end
    return false
end

function ENT:ApplyDoorSpeedCap(targetSpeed)
    if self:IsNearDoor() then
        return math.min(targetSpeed, 120)
    end

    return targetSpeed
end

-- Set lerped speed with cap near doors
function ENT:SetLerpedSpeed(target_speed)
    target_speed = self:ApplyDoorSpeedCap(target_speed)
    self.current_speed = Lerp(FrameTime() * 10, self.current_speed or 0, target_speed)
    self.loco:SetDesiredSpeed(self.current_speed)
end
