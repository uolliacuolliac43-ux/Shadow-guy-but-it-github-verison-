-- Teleport Away Function
function ENT:TeleportAway()
    self:SetVisibility(true)
    self:SetCharging(false)
    self.isCreeping = false
    self:TeleportToSafePosition(true)
    self.nextTeleportTime = CurTime() + GetConVarNumber("shadowguy_teleport_delay")
    self:ScheduleRespawn()
end

function ENT:UpdateChargeTarget(target, lastTargetCheckTime, targetCheckInterval)
    if CurTime() - lastTargetCheckTime < targetCheckInterval then
        return target, lastTargetCheckTime
    end

    local newTarget = self:FindClosestPlayer()
    if newTarget ~= target then
        target = newTarget
    end

    return target, CurTime()
end

function ENT:UpdateChargeNPCTarget(lastNPCCheckTime, npcCheckInterval, npcRange)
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

function ENT:ComputeChargeSpeed(currentTarget, minSpeed, maxSpeed, minDist, maxDist)
    local dist = self:GetPos():Distance(currentTarget:GetPos())
    local speed

    if IsValid(self.targetNPC) then
        speed = maxSpeed
    else
        speed = math.Clamp(minSpeed + (math.max(0, dist - minDist) / (maxDist - minDist)) * (maxSpeed - minSpeed), minSpeed, maxSpeed)
    end

    speed = speed * GetConVarNumber("shadowguy_speed_multiplier") -- Global multiplier applied in charge
    return speed, dist
end

function ENT:UpdateChargeMovement(path, currentTarget, speed)
    self:SetLerpedSpeed(speed)
    self.loco:SetAcceleration(4000)
    self.loco:SetDeceleration(4000)
    self:UpdatePursuitPathMovement(path, currentTarget)
    self:FaceTowardsSmoothly(currentTarget:GetPos())
    self:AvoidObstacles()
    self:AvoidCloseObstacles()
end

function ENT:UpdateChargeObjectScan(lastScanTime)
    if CurTime() - lastScanTime >= GetConVarNumber("shadowguy_scan_interval") then
        self:ScanAndFlingPhysicsObjects()
        return CurTime()
    end

    return lastScanTime
end

function ENT:PrintChargeStatus(dist, speed)
    if GetConVarNumber("shadowguy_charge_debug") ~= 1 then
        return
    end

    local targetType = IsValid(self.targetNPC) and "NPC" or "Player"
    print(string.format("[ShadowGuy %d Charge Debug] Dist to %s: %.1f | Speed: %.1f (x%.2f)", self:EntIndex(), targetType, dist, speed, GetConVarNumber("shadowguy_speed_multiplier")))
end

function ENT:TryKillChargeTarget(currentTarget, dist, killDist)
    if not (dist < killDist and not self:GetNWBool("IsInvisible")) then
        return false
    end

    if currentTarget:IsPlayer() then
        if currentTarget:Alive() then
            currentTarget:Kill()
        end
        self:SetCharging(false)
        self:GoInvisible(true)
        return true
    elseif IsTargetableNPC(currentTarget) then
        currentTarget:TakeDamage(9999999, self, self)
        self.targetNPC = nil
    end

    return false
end

-- Charge at Target Function
function ENT:ChargeAtTarget(target)
    timer.Remove("StalkerRespawnTimer_" .. self:EntIndex())
    table.RemoveByValue(self.cleanup.timers, "StalkerRespawnTimer_" .. self:EntIndex())
    self:SetVisibility(false)
    if self:GetNWBool("IsInvisible") or not self.hasSpawned then return end
    if not IsValid(target) or not target:Alive() then
        self:SetCharging(false)
        self:GoInvisible(true)
        return
    end
    timer.Remove("ShadowGuyVisibilityTimer_" .. self:EntIndex())
    table.RemoveByValue(self.cleanup.timers, "ShadowGuyVisibilityTimer_" .. self:EntIndex())
    self.visibilityTimer = nil
    local chargeDuration = math.random(20, 40)
    local startTime = CurTime()
    local lastScanTime = 0
    local lastTargetCheckTime = CurTime()
    local targetCheckInterval = 1.0
    local lastNPCCheckTime = CurTime()
    local npcCheckInterval = 0.5
    local minSpeed = 250
    local maxSpeed = 750
    local minDist = 165
    local maxDist = 525
    local killDist = GetConVarNumber("shadowguy_kill_distance")
    local path = Path("Chase")
    path:SetMinLookAheadDistance(100)
    path:SetGoalTolerance(10)
    path:Compute(self, target:GetPos())
    local nextDoorCheck = 0

    while (CurTime() - startTime) < chargeDuration and self.isCharging do
        if self:GetNWBool("IsInvisible") then break end

        target, lastTargetCheckTime = self:UpdateChargeTarget(target, lastTargetCheckTime, targetCheckInterval)
        if not IsValid(target) or not target:Alive() then break end

        lastNPCCheckTime = self:UpdateChargeNPCTarget(lastNPCCheckTime, npcCheckInterval, 90)
        local currentTarget = IsValid(self.targetNPC) and self.targetNPC or target
        path:Compute(self, currentTarget:GetPos())
        local speed, dist = self:ComputeChargeSpeed(currentTarget, minSpeed, maxSpeed, minDist, maxDist)

        if self:TryUpdateClimb(currentTarget, "shadowguy_charge_debug") then
            dist = self:GetPos():Distance(currentTarget:GetPos())
        else
            self:UpdateChargeMovement(path, currentTarget, speed)
        end
        lastScanTime = self:UpdateChargeObjectScan(lastScanTime)
        self:PrintChargeStatus(dist, speed)
        nextDoorCheck = self:HandleDoorAhead(nextDoorCheck)

        if self:TryKillChargeTarget(currentTarget, dist, killDist) then
            return
        end

        if self.loco:IsStuck() then
            self:HandleStuck()
        end

        coroutine.yield()
    end

    self:SetCharging(false)
    self:GoInvisible(true)
end
