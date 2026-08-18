local LOOK_CREEP_SPEED = 20
local LOOK_CREEP_MIN_DIST = 65
local LOOK_CREEP_HYSTERESIS = 10
local LOOK_CREEP_DEBUG_INTERVAL = 0.2

-- Run Behaviour (Dynamic Targeting)
function ENT:RunBehaviour()
    while true do
        local target = self:FindClosestPlayer()
        if IsValid(target) then
            if self:GetNWBool("IsInvisible") then
                -- Do nothing if invisible
                coroutine.yield()
            elseif self.isCharging then
                self:ChargeAtTarget(target)
            elseif self.isCreeping then
                self:CreepBehaviour(target)
            else
                self:LookAtTarget(target)
            end
        end
        coroutine.yield()
    end
end
-- Find Closest Player (Dynamic Targeting)
function ENT:FindClosestPlayer()
    local closest = nil
    local minDist = math.huge
    for _, ply in ipairs(player.GetAll()) do
        if ply:Alive() then
            local dist = self:GetPos():DistToSqr(ply:GetPos())
            if dist < minDist then
                closest = ply
                minDist = dist
            end
        end
    end
    return closest
end
-- Trace Through Windows
function ENT:TraceThroughWindows(start, endpos, filter)
    local trace = util.TraceLine({
        start = start,
        endpos = endpos,
        filter = filter,
        mask = MASK_SHOT
    })
    local throughWindow = false
    local iterations = 0
    local maxIterations = 5
    while trace.Hit and IsValid(trace.Entity) and trace.Entity:GetClass() == "func_breakable" and iterations < maxIterations do
        throughWindow = true
        local newFilter = function(ent)
            if ent == trace.Entity then return false end
            if filter and isfunction(filter) then return filter(ent) end
            return true
        end
        trace = util.TraceLine({
            start = trace.HitPos + trace.Normal * 0.1,
            endpos = endpos,
            filter = newFilter,
            mask = MASK_SHOT
        })
        iterations = iterations + 1
    end
    return trace, throughWindow
end
-- IsPlayerLookingAtMe Function
function ENT:IsPlayerLookingAtMe(player)
    local playerEyePos = player:EyePos()
    local playerAimVector = player:GetAimVector()
    local npcPos = self:GetPos() + self.spriteOffset
    local mins, maxs = self:GetCollisionBounds()
    local selectedPoints = {
        npcPos,
        npcPos + Vector((mins.x + maxs.x) / 2, mins.y, (mins.z + maxs.z) / 2),
        npcPos + Vector(mins.x, (mins.y + maxs.y) / 2, (mins.z + maxs.z) / 2),
        npcPos + Vector(maxs.x, (mins.y + maxs.y) / 2, (mins.z + maxs.z) / 2),
        npcPos + Vector((mins.x + maxs.x) / 2, maxs.y, (mins.z + maxs.z) / 2),
        npcPos + Vector(mins.x, mins.y, mins.z),
        npcPos + Vector(maxs.x, mins.y, mins.z),
        npcPos + Vector(mins.x, maxs.y, mins.z),
        npcPos + Vector(maxs.x, maxs.y, mins.z),
    }
    local requiredVisiblePoints = 5
    local visiblePoints = 0
    local isThroughWindow = false
    local playerFOV = player:GetFOV() or 90
    if not playerFOV or playerFOV <= 0 then playerFOV = 90 end
    local buffer = 10
    local maxAngle = (playerFOV / 2) + buffer
    for _, point in ipairs(selectedPoints) do
        local directionToPoint = (point - playerEyePos):GetNormalized()
        local angle = math.deg(math.acos(math.Clamp(playerAimVector:Dot(directionToPoint), -1, 1)))
        if angle <= maxAngle then
            local trace, throughWindow = self:TraceThroughWindows(playerEyePos, point, function(ent) return ent ~= player and ent ~= self end)
            if not trace.Hit or trace.Fraction >= 1 then
                visiblePoints = visiblePoints + 1
                if throughWindow then
                    isThroughWindow = true
                end
            end
        end
    end
    local isLooking = visiblePoints >= requiredVisiblePoints
    if isLooking then
        self.lastSeenTime = CurTime()
    end
    return isLooking, isThroughWindow
end
-- Get Staring Players (for multiplayer support)
function ENT:GetStaringPlayers()
    local staring = {}
    for _, ply in ipairs(player.GetAll()) do
        if ply:Alive() then
            local isLooking, throughWindow = self:IsPlayerLookingAtMe(ply)
            if isLooking then
                table.insert(staring, {ply = ply, throughWindow = throughWindow, dist = self:GetPos():DistToSqr(ply:GetPos())})
            end
        end
    end
    return staring
end
-- Is Being Stared At (checks if any player is staring)
function ENT:IsBeingStaredAt()
    return #self:GetStaringPlayers() > 0
end
-- Get Primary Staring Player (closest player who is staring)
function ENT:GetPrimaryStaringPlayer()
    local staring = self:GetStaringPlayers()
    if #staring == 0 then return nil end
    table.sort(staring, function(a, b) return a.dist < b.dist end)
    return staring[1].ply
end
-- Check if all staring players are looking through a window
function ENT:AllStaringThroughWindow()
    local staring = self:GetStaringPlayers()
    if #staring == 0 then return false end
    for _, s in ipairs(staring) do
        if not s.throughWindow then return false end
    end
    return true
end
-- Can See Player Function
function ENT:CanSeeTarget(target)
    if GetConVarNumber("shadowguy_disable_sight") == 1 or not IsValid(target) then
        return false
    end

    local trace = util.TraceLine({
        start = self:GetPos() + Vector(0, 0, 40),
        endpos = target:IsPlayer() and target:EyePos() or target:GetPos() + Vector(0, 0, 40),
        filter = function(ent) return ent ~= self and ent ~= target end,
        mask = MASK_SHOT
    })

    return not trace.Hit
end
-- Can See Entity Function (for NPCs)
function ENT:CanSeeEntity(ent)
    if not IsValid(ent) then return false end
    local trace = util.TraceLine({
        start = self:GetPos() + Vector(0, 0, 40),
        endpos = ent:GetPos() + Vector(0, 0, 40),
        filter = function(e) return e ~= self and e ~= ent end,
        mask = MASK_SHOT
    })
    return not trace.Hit
end
-- Find Visible NPCs Function
function ENT:FindVisibleNPCs()
    local visible = {}
    local maxDist = self.detectionRadius or 1500
    for _, ent in ipairs(ents.GetAll()) do
        if IsTargetableNPC(ent) and ent:Health() > 0 and ent ~= self then
            local distSqr = self:GetPos():DistToSqr(ent:GetPos())
            if distSqr < (maxDist ^ 2) then
                if self:CanSeeEntity(ent) then
                    table.insert(visible, {ent = ent, dist = math.sqrt(distSqr)})
                end
            end
        end
    end
    table.sort(visible, function(a, b) return a.dist < b.dist end)
    return visible
end

function ENT:UpdateLookTarget(target, lastTargetCheckTime, targetCheckInterval)
    if CurTime() - lastTargetCheckTime < targetCheckInterval then
        return target, lastTargetCheckTime
    end

    local newTarget = self:FindClosestPlayer()
    if newTarget ~= target then
        target = newTarget
    end

    return target, CurTime()
end

function ENT:GetLookStareState()
    local staring = self:GetStaringPlayers()
    local isLooking = #staring > 0
    if GetConVarNumber("shadowguy_disable_triggers") == 1 then
        isLooking = false
    end

    local isThroughWindow = self:AllStaringThroughWindow()
    return isLooking, isThroughWindow
end

function ENT:BeginLookStareIfNeeded(isThroughWindow)
    if self.stareStartTime then
        return
    end

    local delay = 0
    if isThroughWindow then
        delay = math.Rand(0, 1)
    end
    self.stareStartTime = CurTime() + delay

    local primaryStaring = self:GetPrimaryStaringPlayer()
    if not self.firstSpawn and math.random() <= GetConVarNumber("shadowguy_flicker_chance") and CurTime() >= self.nextFlickerTime and primaryStaring then
        self:FlickerLightsAroundPlayer(primaryStaring)
        self.nextFlickerTime = CurTime() + 10
    end
end

function ENT:ChooseLookStareOutcome()
    return self:SelectWeightedOption({
        {value = "chase", weight = GetConVarNumber("shadowguy_probability_chase")},
        {value = "charge", weight = GetConVarNumber("shadowguy_probability_charge")},
        {value = "teleport", weight = GetConVarNumber("shadowguy_probability_teleport")}
    }, "teleport")
end

function ENT:RunLookStareOutcome(primaryStaring, options)
    options = options or {}

    if options.clearVisibilityTimer then
        self:ClearSpawnVisibilityTimer()
        self:SetVisibility(false)
    end

    local outcome = self:ChooseLookStareOutcome()

    if outcome == "chase" then
        self:ChaseTargetWithVariableSpeed(primaryStaring)
        return outcome
    end

    if outcome == "charge" then
        if GetConVarNumber("shadowguy_charge_debug") == 1 then
            print(string.format("[ShadowGuy %d Debug] Entering charge mode from stare trigger", self:EntIndex()))
        end
        self:SetCharging(true)
        self:ChargeAtTarget(primaryStaring)
        return outcome
    end

    self:TeleportAway()
    return outcome
end

function ENT:TryResolveLookStareTrigger()
    if not (self.stareStartTime and CurTime() >= self.stareStartTime) then
        return false
    end

    local stareDuration = CurTime() - self.stareStartTime
    local stareThresholdCharge = GetConVarNumber("shadowguy_stare_threshold_charge")
    if stareDuration < stareThresholdCharge then
        return false
    end

    if self.firstSpawn then
        self:TeleportAway()
        self.firstSpawn = false
        return true
    end

    local primaryStaring = self:GetPrimaryStaringPlayer()
    if primaryStaring then
        return self:RunLookStareOutcome(primaryStaring) ~= nil
    end

    return false
end

function ENT:SetLookCreepSpeed(speed)
    speed = math.max(tonumber(speed) or 0, 0)
    self.current_speed = speed
    self.loco:SetDesiredSpeed(speed)
    if speed <= 0 then
        self.loco:SetVelocity(Vector(0, 0, 0))
    end
end

function ENT:GetLookCreepGoal(target, canSeeTarget, state)
    if canSeeTarget then
        state.wasSeeingTarget = true
        state.lastSeenGoal = target:GetPos()
        state.followAfterSeenEndTime = 0
        return state.lastSeenGoal, "Following visible player"
    end

    if state.wasSeeingTarget then
        local followTime = math.random(1, 5)
        state.followAfterSeenEndTime = CurTime() + followTime
        state.wasSeeingTarget = false
        if GetConVarNumber("shadowguy_creep_debug") == 1 then
            print(string.format("[ShadowGuy %d Creep Debug] Look mode lost sight; following last seen position for %.1fs", self:EntIndex(), followTime))
        end
    end

    if state.lastSeenGoal and CurTime() < state.followAfterSeenEndTime then
        return state.lastSeenGoal, "Following last-seen position"
    end

    return nil, "Waiting for sight"
end

function ENT:ComputeLookCreepMoveGoal(target, goal, canSeeTarget)
    if not goal then
        return nil, "Waiting for sight"
    end

    local dist = self:GetPos():Distance(target:GetPos())
    if canSeeTarget and dist < LOOK_CREEP_MIN_DIST - LOOK_CREEP_HYSTERESIS then
        local dirAway = (self:GetPos() - target:GetPos()):GetNormalized()
        local desiredPos = target:GetPos() + dirAway * LOOK_CREEP_MIN_DIST
        local navArea = navmesh.GetNearestNavArea(desiredPos, false, 1000, false)
        if navArea then
            desiredPos = navArea:GetClosestPointOnArea(desiredPos)
        end

        return desiredPos, "Maintaining distance"
    end

    if canSeeTarget and dist <= LOOK_CREEP_MIN_DIST + LOOK_CREEP_HYSTERESIS then
        return nil, "Maintaining distance"
    end

    if not canSeeTarget and self:GetPos():Distance(goal) <= LOOK_CREEP_MIN_DIST then
        return nil, "Reached last-seen position"
    end

    return goal, nil
end

function ENT:ComputeLookCreepPath(path, state, moveGoal)
    state.directGoal = nil
    path:Compute(self, moveGoal)
    if not path:IsValid() then
        state.directGoal = moveGoal
    end
end

function ENT:UpdateLookCreepMovement(path, state)
    if CurTime() <= self.doorPauseEndTime then
        self:SetLookCreepSpeed(0)
        return
    end

    if state.directGoal then
        self.loco:Approach(state.directGoal, 1)
        self.loco:FaceTowards(state.directGoal)
    elseif path:IsValid() then
        path:Update(self)
    else
        return
    end

    local vel = self.loco:GetVelocity()
    if vel:Length() > 0 then
        self:SetEyeTarget(self:GetPos() + vel:GetNormalized() * 100)
    end

    self:NudgeObstacles()
end

function ENT:PrintLookCreepStatus(speed, dist, reason, lastSeenEndTime, lastDebugTime)
    if GetConVarNumber("shadowguy_creep_debug") ~= 1 then
        return lastDebugTime
    end

    if CurTime() - lastDebugTime < LOOK_CREEP_DEBUG_INTERVAL then
        return lastDebugTime
    end

    local extra = ""
    if CurTime() <= self.doorPauseEndTime then
        extra = extra .. " (door pause)"
    end
    if CurTime() < lastSeenEndTime and reason == "Following last-seen position" then
        extra = extra .. string.format(" (%.1fs left)", lastSeenEndTime - CurTime())
    end

    print(string.format("[ShadowGuy %d Creep Debug] Look Mode Player Dist: %.1f | Speed: %.1f | Mode: %s%s", self:EntIndex(), dist, speed, reason, extra))
    return CurTime()
end

function ENT:StopLookCreepMovement(path, state)
    if path and path:IsValid() then
        path:Invalidate()
    end
    if state then
        state.directGoal = nil
    end
    self:SetLookCreepSpeed(0)
end

function ENT:PauseLookCreepForStare(target, path, state, canSeeTarget)
    if canSeeTarget then
        state.wasSeeingTarget = true
        state.lastSeenGoal = target:GetPos()
        state.followAfterSeenEndTime = 0
    end

    self:StopLookCreepMovement(path, state)

    local dist = self:GetPos():Distance(target:GetPos())
    state.lastDebugTime = self:PrintLookCreepStatus(0, dist, "Paused while stared at", state.followAfterSeenEndTime, state.lastDebugTime)
end

function ENT:UpdateLookCreepFollow(target, path, state, canSeeTarget)
    local goal, reason = self:GetLookCreepGoal(target, canSeeTarget, state)
    local moveGoal, stopReason = self:ComputeLookCreepMoveGoal(target, goal, canSeeTarget)
    local dist = self:GetPos():Distance(target:GetPos())
    local speed = 0

    if moveGoal then
        self:ComputeLookCreepPath(path, state, moveGoal)
        self:SetLookCreepSpeed(LOOK_CREEP_SPEED)
        self:UpdateLookCreepMovement(path, state)
        speed = self.loco:GetDesiredSpeed()
    else
        self:StopLookCreepMovement(path, state)
        reason = stopReason or reason
    end

    if speed > 0 or CurTime() <= self.doorPauseEndTime then
        state.nextDoorCheck = self:HandleDoorAhead(state.nextDoorCheck, {
            pauseDuration = 1,
            noCollideDuration = 5,
            debugConVar = "shadowguy_creep_debug",
            debugLabel = "Creep Debug"
        })
    end

    state.lastDebugTime = self:PrintLookCreepStatus(speed, dist, reason, state.followAfterSeenEndTime, state.lastDebugTime)
end

-- LookAtTarget Function (Updated for Dynamic Targeting)
function ENT:LookAtTarget(target)
    local lastTargetCheckTime = CurTime()
    local targetCheckInterval = 1.0 -- Check for closest player every second
    local lookCreepPath = Path("Follow")
    lookCreepPath:SetMinLookAheadDistance(100)
    lookCreepPath:SetGoalTolerance(50)
    local lookCreepState = {
        wasSeeingTarget = false,
        followAfterSeenEndTime = 0,
        lastSeenGoal = nil,
        directGoal = nil,
        nextDoorCheck = 0,
        lastDebugTime = 0
    }

    while IsValid(target) and target:Alive() and not self.isCharging and not self.isCreeping do
        target, lastTargetCheckTime = self:UpdateLookTarget(target, lastTargetCheckTime, targetCheckInterval)
        if not (IsValid(target) and target:Alive()) then
            break
        end

        self:SetEyeTarget(target:GetPos())
        local isLooking, isThroughWindow = self:GetLookStareState()
        local canSeeTarget = self:CanSeeTarget(target)
        if isLooking and self.hasSpawned and not self:GetNWBool("IsInvisible") then
            self:BeginLookStareIfNeeded(isThroughWindow)
            if self:TryResolveLookStareTrigger() then
                break
            end
        else
            self.stareStartTime = nil
        end

        if isLooking then
            self:PauseLookCreepForStare(target, lookCreepPath, lookCreepState, canSeeTarget)
        else
            self:UpdateLookCreepFollow(target, lookCreepPath, lookCreepState, canSeeTarget)
        end

        self:AvoidCloseObstacles()
        if self.loco:IsStuck() then
            self:HandleStuck()
        end
        coroutine.yield()
    end

    self:StopLookCreepMovement(lookCreepPath, lookCreepState)
end
