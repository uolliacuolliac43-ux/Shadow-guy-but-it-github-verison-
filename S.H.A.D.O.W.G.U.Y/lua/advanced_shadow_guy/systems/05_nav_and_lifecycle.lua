-- Navmesh Functions
function ENT:GetNavAreaForPosition(pos)
    return navmesh.GetNavArea(pos, 100)
end

function ENT:AddUnvisitedAdjacentNavAreas(queue, visited, currentArea, nextDepth)
    local neighbors = currentArea:GetAdjacentAreas()
    for _, neighbor in ipairs(neighbors) do
        if not visited[neighbor] then
            visited[neighbor] = true
            table.insert(queue, {area = neighbor, depth = nextDepth})
        end
    end
end

function ENT:GetConnectedNavAreas(startArea, maxDepth)
    local areas = {}
    local queue = {{area = startArea, depth = 0}}
    local visited = {[startArea] = true}
    while #queue > 0 do
        local current = table.remove(queue, 1)
        local currentArea = current.area
        local currentDepth = current.depth
        if currentDepth > maxDepth then break end
        table.insert(areas, currentArea)
        self:AddUnvisitedAdjacentNavAreas(queue, visited, currentArea, currentDepth + 1)
    end
    return areas
end

function ENT:GetNavAreasWithinDistance(pos, maxDist)
    local areas = {}
    for _, area in pairs(navmesh.GetAllNavAreas()) do
        local areaPos = area:GetCenter()
        if areaPos:Distance(pos) <= maxDist then
            table.insert(areas, area)
        end
    end
    return areas
end

-- Process Nearby Ragdolls (Range-based no-collide for ragdolls)
function ENT:IsRagdollForCollisionCleanup(ent)
    return IsValid(ent) and ent:GetClass() == "prop_ragdoll" and ent:GetCollisionGroup() ~= COLLISION_GROUP_DEBRIS
end

function ENT:ProcessNearbyRagdolls()
    local ragdolls = ents.FindInSphere(self:GetPos(), 100)
    if #ragdolls == 0 then return end
    for _, ent in ipairs(ragdolls) do
        if self:IsRagdollForCollisionCleanup(ent) then
            ent:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
        end
    end
end

function ENT:InitializeRandomSeed()
    math.randomseed(os.time() + self:EntIndex())
end

function ENT:InitializeEntityBody()
    self:SetModel("models/player/charple.mdl")
    self:AddEffects(EF_NOSHADOW)
    self:SetCollisionBounds(Vector(-16, -16, 0), Vector(16, 16, 72))
    self:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
    self:SetHealth(999999)
end

function ENT:InitializeNetworkState()
    self:SetNWBool("ShadowGuyInvulnerable", true)
    self:SetNWBool("IsInvisible", false)
end

function ENT:InitializeBehaviorState()
    self.hasSpawned = true
    self.lastSeenTime = CurTime()
    self.lightsToggled = false
    self.physicsObjectsFlinged = false
    self.firstSpawn = true
    self.respawnCount = 0
    self.nextFlickerTime = 0
    self.spriteOffset = Vector(0, 0, 40)
    self.isCharging = false
    self.isChasing = false
    self.isCreeping = false
    self.isClimbing = false
    self.climbState = nil
    self.stareStartTime = nil
    self.isCooldown = false
    self.nextTeleportTime = 0
    self.recentDoors = {}
    self.ignoreCollisionDoors = {}
    self.doorPauseEndTime = 0
    self.nextCreepTriggerCheck = 0
    self.lastWanderPos = nil
    self.recentWanderPos = {}
    self.clues = {}
    self.nextSprintCheck = 0
end

function ENT:InitializeCleanupTracking()
    self.cleanup = {
        timers = {},
        hooks = {},
        concommands = {}
    }
end

function ENT:InitializeTargetingAndMovementState()
    self.nextPlayerBiasTime = 0
    self.detectionRadius = 1500
    self.followingClue = false
    self.currentCluePos = nil
    self.current_speed = 0
    self.directMode = false
    self.directGoal = nil
    self.nextUnstuckCheck = CurTime() + 1
    self.nextClimbAttemptTime = 0
    self.climbDirectChaseUntil = 0
    self.targetNPC = nil
    self.nextAvoidCheck = 0
    self.nextRagdollCheck = 0
end

function ENT:InitializeLocomotion()
    self.loco:SetStepHeight(16)
    self.loco:SetAcceleration(4000)
    self.loco:SetDeceleration(4000)
    self.loco:SetAvoidAllowed(true)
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

function ENT:RegisterRespawnConCommand()
    local cmdName = "shadowguy_respawn_" .. tostring(self:EntIndex())
    self.cleanup.concommands[cmdName] = true
    concommand.Add(cmdName, function(ply, cmd, args)
        if not ply:IsAdmin() then
            ply:ChatPrint("Only admins can use this command.")
            return
        end
        RespawnAllShadowGuys()
    end)
end

function ENT:RegisterInvulnerabilityHook()
    local hookName = "ShadowGuy_Invulnerable_" .. tostring(self:EntIndex())
    table.insert(self.cleanup.hooks, {event = "EntityTakeDamage", name = hookName})
    hook.Add("EntityTakeDamage", hookName, function(target, dmginfo)
        if IsValid(target) and target:GetClass() == "npc_shadow_guy" then
            dmginfo:SetDamage(0)
            if target:GetNWBool("IsInvisible") then
                return true
            end
        end
    end)
end

function ENT:RegisterDoorNoCollideHook()
    local collideHookName = "ShadowGuy_DoorNoCollide_" .. tostring(self:EntIndex())
    table.insert(self.cleanup.hooks, {event = "ShouldCollide", name = collideHookName})
    hook.Add("ShouldCollide", collideHookName, function(ent1, ent2)
        if ent1 == self and self.ignoreCollisionDoors[ent2] then
            return false
        elseif ent2 == self and self.ignoreCollisionDoors[ent1] then
            return false
        end
    end)
end

function ENT:RegisterRagdollProcessingTimer()
    local ragdollTimerName = "ShadowGuyRagdollTimer_" .. self:EntIndex()
    self.cleanup.timers[ragdollTimerName] = true
    timer.Create(ragdollTimerName, 0.1, 0, function()
        if IsValid(self) then
            self:ProcessNearbyRagdolls()
        end
    end)
end

function ENT:InitializeServerRuntime()
    self:InitializeLocomotion()
    self:RegisterRespawnConCommand()
    self:RegisterInvulnerabilityHook()
    self:RegisterDoorNoCollideHook()
    self:RegisterRagdollProcessingTimer()
    print("An unknown entity has entered your world")
end

-- Initialize Function
function ENT:Initialize()
    self:InitializeRandomSeed()
    self:InitializeEntityBody()
    self:InitializeNetworkState()
    self:InitializeBehaviorState()
    self:InitializeCleanupTracking()
    self:InitializeTargetingAndMovementState()
    if SERVER then
        self:InitializeServerRuntime()
    end
end

-- Register the NPC
list.Set("NPC", "npc_shadow_guy", {
    Name = "Advanced Shadow Guy",
    Class = "npc_shadow_guy",
    Category = "Reverie Flow's Nextbots"
})
