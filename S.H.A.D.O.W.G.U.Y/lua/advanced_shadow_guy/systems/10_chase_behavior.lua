-- Chase Target with Variable Speed
function ENT:UpdateChaseTarget(target, lastTargetCheckTime, targetCheckInterval)
    if CurTime() - lastTargetCheckTime < targetCheckInterval then
        return target, lastTargetCheckTime
    end

    local newTarget = self:FindClosestPlayer()
    if newTarget ~= target then
        target = newTarget
    end

    return target, CurTime()
end

function ENT:UpdateChaseMultiplier(elapsed, minChaseTime, targetMultiplier, currentMultiplier, lastRandomTime, nextRandomInterval)
    if elapsed < minChaseTime then
        targetMultiplier = Lerp(elapsed / minChaseTime, 1.0, 1.25)
        if GetConVarNumber("shadowguy_chase_debug") == 1 then
            print(string.format("[ShadowGuy %d Debug] Chase: Target Multiplier (initial ramp) set to %.2f (elapsed: %.1fs / %.1fs)", self:EntIndex(), targetMultiplier, elapsed, minChaseTime))
        end
    elseif elapsed >= lastRandomTime + nextRandomInterval then
        local maxChance = GetConVarNumber("shadowguy_chase_max_multiplier_chance")
        if math.random() < maxChance then
            targetMultiplier = 1.80
        else
            targetMultiplier = math.Rand(1.25, 1.70)
        end
        if GetConVarNumber("shadowguy_chase_debug") == 1 then
            print(string.format("[ShadowGuy %d Debug] Chase: Target Multiplier (random) set to %.2f (interval: %.1fs)", self:EntIndex(), targetMultiplier, nextRandomInterval))
        end
        lastRandomTime = elapsed
        nextRandomInterval = math.Rand(4,7)
    end

    currentMultiplier = Lerp(FrameTime() * 5, currentMultiplier, targetMultiplier)
    if GetConVarNumber("shadowguy_chase_debug") == 1 then
        print(string.format("[ShadowGuy %d Debug] Chase: Current Multiplier lerped to %.2f", self:EntIndex(), currentMultiplier))
    end

    return targetMultiplier, currentMultiplier, lastRandomTime, nextRandomInterval
end

function ENT:UpdateChaseNPCTarget(lastNPCCheckTime, npcCheckInterval, npcRange)
    if not (GetConVarNumber("shadowguy_ignore_npcs") == 0 and CurTime() - lastNPCCheckTime >= npcCheckInterval) then
        return lastNPCCheckTime
    end

    local visibleNPCs = self:FindVisibleNPCs()
    self.targetNPC = nil
    for _, npcEntry in ipairs(visibleNPCs) do
        if npcEntry.dist <= npcRange then
            self.targetNPC = npcEntry.ent
            break
        end
    end

    return CurTime()
end

function ENT:ComputeChaseSpeed(currentTarget, currentMultiplier, minSpeed, maxSpeed, minDist, maxDist)
    local dist = self:GetPos():Distance(currentTarget:GetPos())
    local speed

    if IsValid(self.targetNPC) then
        speed = 250
    else
        speed = math.Clamp(minSpeed + (math.max(0, dist - minDist) / (maxDist - minDist)) * (maxSpeed - minSpeed), minSpeed, maxSpeed)
        if dist < 80 then
            speed = speed * 0.85
        end
    end

    speed = speed * currentMultiplier * GetConVarNumber("shadowguy_speed_multiplier") -- Global multiplier applied in chase
    if GetConVarNumber("shadowguy_chase_debug") == 1 then
        print(string.format("[ShadowGuy %d Debug] Chase: Applied speed multiplier %.2f (x%.2f), resulting speed %.1f (dist: %.1f)", self:EntIndex(), currentMultiplier, GetConVarNumber("shadowguy_speed_multiplier"), speed, dist))
    end

    return speed, dist
end

function ENT:UpdateChaseMovement(path, currentTarget, speed)
    self:SetLerpedSpeed(speed)
    self.loco:SetAcceleration(4000)
    self.loco:SetDeceleration(4000)
    path:Compute(self, currentTarget:GetPos())
    self:UpdatePursuitPathMovement(path, currentTarget)
    self:FaceTowardsSmoothly(currentTarget:GetPos())
    self:AvoidObstacles()
    self:AvoidCloseObstacles()
end

function ENT:UpdateChaseObjectScan(lastScanTime)
    if CurTime() - lastScanTime >= GetConVarNumber("shadowguy_scan_interval") then
        self:ScanAndFlingPhysicsObjects()
        return CurTime()
    end

    return lastScanTime
end

function ENT:TryKillChaseTarget(currentTarget, dist, killDist)
    if not (dist < killDist and not self:GetNWBool("IsInvisible")) then
        return false
    end

    if currentTarget:IsPlayer() then
        if currentTarget:Alive() then
            currentTarget:Kill()
        end
        self:GoInvisible(true)
        self.isChasing = false
        return true
    elseif IsTargetableNPC(currentTarget) then
        currentTarget:TakeDamage(9999999, self, self)
        self.targetNPC = nil
    end

    return false
end

function ENT:ShouldEnterChargeAfterChase()
    local closestPlayer = self:FindClosestPlayer()
    local playerClose = IsValid(closestPlayer) and self:GetPos():Distance(closestPlayer:GetPos()) <= 275
    local baseChance = GetConVarNumber("shadowguy_chase_to_charge_chance")
    local nearChance = GetConVarNumber("shadowguy_chase_to_charge_near")
    local rampChance = playerClose and nearChance or baseChance

    if GetConVarNumber("shadowguy_chase_debug") == 1 then
        print(string.format("[ShadowGuy %d Debug] Chase: End of chase - Player close: %s, ramp chance: %.2f", self:EntIndex(), tostring(playerClose), rampChance))
    end

    return math.random() < rampChance
end

function ENT:RunChaseChargeRamp(target, path, lastScanTime, nextDoorCheck)
    if GetConVarNumber("shadowguy_chase_debug") == 1 then
        print(string.format("[ShadowGuy %d Debug] Chase: Entering ramp-up phase (2s duration)", self:EntIndex()))
    end

    local rampStart = CurTime()
    local rampDuration = 2
    local startSpeed = self.loco:GetDesiredSpeed()
    local targetSpeed = 600

    while CurTime() - rampStart < rampDuration and self.isChasing do
        if self:GetNWBool("IsInvisible") then break end
        if not IsValid(target) or not target:Alive() then break end

        local progress = (CurTime() - rampStart) / rampDuration
        local speed = Lerp(progress, startSpeed, targetSpeed) * GetConVarNumber("shadowguy_speed_multiplier")
        if GetConVarNumber("shadowguy_chase_debug") == 1 then
            print(string.format("[ShadowGuy %d Debug] Chase: Ramp-up speed lerped to %.1f (x%.2f, progress: %.2f / %.1fs)", self:EntIndex(), speed, GetConVarNumber("shadowguy_speed_multiplier"), progress, rampDuration))
        end

        self:SetLerpedSpeed(speed)
        if not self:TryUpdateClimb(target, "shadowguy_chase_debug") then
            path:Compute(self, target:GetPos())
            self:UpdatePursuitPathMovement(path, target)
            self:FaceTowardsSmoothly(target:GetPos())
            self:AvoidObstacles()
            self:AvoidCloseObstacles()
        end
        lastScanTime = self:UpdateChaseObjectScan(lastScanTime)
        nextDoorCheck = self:HandleDoorAhead(nextDoorCheck)

        local dist = self:GetPos():Distance(target:GetPos())
        if self:TryKillChaseTarget(target, dist, GetConVarNumber("shadowguy_kill_distance")) then
            return true
        end

        if self.loco:IsStuck() then
            self:HandleStuck()
        end

        coroutine.yield()
    end

    if GetConVarNumber("shadowguy_chase_debug") == 1 then
        print(string.format("[ShadowGuy %d Debug] Chase: Transitioning to charge mode after ramp-up", self:EntIndex()))
    end

    self.isCharging = true
    self:ChargeAtTarget(target)
    return false
end

function ENT:ChaseTargetWithVariableSpeed(target)
    timer.Remove("StalkerRespawnTimer_" .. self:EntIndex())
    table.RemoveByValue(self.cleanup.timers, "StalkerRespawnTimer_" .. self:EntIndex())
    self:SetVisibility(false)
    if self:GetNWBool("IsInvisible") or not self.hasSpawned then return end
    if not IsValid(target) or not target:Alive() then return end
    timer.Remove("ShadowGuyVisibilityTimer_" .. self:EntIndex())
    table.RemoveByValue(self.cleanup.timers, "ShadowGuyVisibilityTimer_" .. self:EntIndex())
    self.visibilityTimer = nil
    self.isChasing = true
    self.targetNPC = nil
    local chaseDuration = math.random(15, 40)
    local startTime = CurTime()
    local minChaseTime = 15
    local targetMultiplier = 1.0
    local currentMultiplier = 1.0
    local lastRandomTime = 0
    local nextRandomInterval = math.random(4,7)
    local lastScanTime = 0
    local lastTargetCheckTime = CurTime()
    local targetCheckInterval = 1.0
    local lastNPCCheckTime = CurTime()
    local npcCheckInterval = 0.5
    local minSpeed = 150
    local maxSpeed = 575
    local minDist = 300
    local maxDist = 1100
    local killDist = GetConVarNumber("shadowguy_kill_distance")
    local path = Path("Chase")
    path:SetMinLookAheadDistance(100)
    path:SetGoalTolerance(10)
    path:Compute(self, target:GetPos())
    local nextDoorCheck = 0

    while (CurTime() - startTime) < chaseDuration and self.isChasing do
        if self:GetNWBool("IsInvisible") then break end

        target, lastTargetCheckTime = self:UpdateChaseTarget(target, lastTargetCheckTime, targetCheckInterval)
        if not IsValid(target) or not target:Alive() then break end

        local elapsed = CurTime() - startTime
        targetMultiplier, currentMultiplier, lastRandomTime, nextRandomInterval = self:UpdateChaseMultiplier(elapsed, minChaseTime, targetMultiplier, currentMultiplier, lastRandomTime, nextRandomInterval)

        lastNPCCheckTime = self:UpdateChaseNPCTarget(lastNPCCheckTime, npcCheckInterval, 125)
        local currentTarget = IsValid(self.targetNPC) and self.targetNPC or target
        local speed, dist = self:ComputeChaseSpeed(currentTarget, currentMultiplier, minSpeed, maxSpeed, minDist, maxDist)

        if self:TryUpdateClimb(currentTarget, "shadowguy_chase_debug") then
            dist = self:GetPos():Distance(currentTarget:GetPos())
        else
            self:UpdateChaseMovement(path, currentTarget, speed)
        end
        lastScanTime = self:UpdateChaseObjectScan(lastScanTime)
        nextDoorCheck = self:HandleDoorAhead(nextDoorCheck)

        if self:TryKillChaseTarget(currentTarget, dist, killDist) then
            return
        end

        if self.loco:IsStuck() then
            self:HandleStuck()
        end

        coroutine.yield()
    end

    if self:ShouldEnterChargeAfterChase() then
        if self:RunChaseChargeRamp(target, path, lastScanTime, nextDoorCheck) then
            return
        end
    else
        if GetConVarNumber("shadowguy_chase_debug") == 1 then
            print(string.format("[ShadowGuy %d Debug] Chase: Going invisible (no ramp)", self:EntIndex()))
        end
        self:GoInvisible(true)
    end

    self.isChasing = false
end
