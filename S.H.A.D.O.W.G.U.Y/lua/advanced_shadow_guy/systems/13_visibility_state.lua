function ENT:GetVisibilityTimerName()
    return "ShadowGuyVisibilityTimer_" .. self:EntIndex()
end

function ENT:GetCooldownTimerName()
    return "ShadowGuyCooldownTimer_" .. self:EntIndex()
end

function ENT:ApplyInvisibleAITargetFlags(invisible)
    if self.SetNoTarget then
        self:SetNoTarget(invisible)
    end

    if invisible then
        if FL_NOTARGET and self.AddFlags then
            self:AddFlags(FL_NOTARGET)
        end
    elseif FL_NOTARGET and self.RemoveFlags then
        self:RemoveFlags(FL_NOTARGET)
    end
end

function ENT:ApplyInvisibleHitState(invisible)
    if self.SetNotSolid then
        self:SetNotSolid(invisible)
    end

    if self.SetBloodColor then
        if invisible and DONT_BLEED then
            self:SetBloodColor(DONT_BLEED)
        elseif not invisible and BLOOD_COLOR_RED then
            self:SetBloodColor(BLOOD_COLOR_RED)
        end
    end
end

function ENT:IsEntityTargetingShadowGuy(ent)
    if not IsValid(ent) then return false end

    if ent.GetEnemy then
        local enemy = ent:GetEnemy()
        if enemy == self then return true end
    end

    if ent.GetTarget then
        local target = ent:GetTarget()
        if target == self then return true end
    end

    return false
end

function ENT:ClearEntityShadowGuyTarget(ent)
    if ent.SetEnemy then
        ent:SetEnemy(NULL)
    end

    if ent.SetTarget then
        ent:SetTarget(NULL)
    end

    if ent.ClearEnemyMemory then
        ent:ClearEnemyMemory()
    end
end

function ENT:ClearInvisibleAITargeting()
    for _, ent in ipairs(ents.GetAll()) do
        if ent ~= self and IsValid(ent) and IsTargetableNPC(ent) and self:IsEntityTargetingShadowGuy(ent) then
            self:ClearEntityShadowGuyTarget(ent)
        end
    end
end

function ENT:ApplyInvisibleInteractionState(invisible)
    if not SERVER then return end

    self:ApplyInvisibleAITargetFlags(invisible)
    self:ApplyInvisibleHitState(invisible)

    if invisible then
        self:ClearInvisibleAITargeting()
    else
        self:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
    end
end

function ENT:PrepareInvisibleState()
    self:SetVisibility(true)
    self:SetCharging(false)
    self.isCreeping = false
    self.isClimbing = false
    self.climbState = nil
    self.nextTeleportTime = CurTime() + GetConVarNumber("shadowguy_teleport_delay")
    self:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
end

function ENT:SpawnInvisibleNearPlayerOrFallback()
    local ply = self:FindClosestPlayer()
    local isTeleportAway = true
    if IsValid(ply) then
        self:SpawnAtPlayer(ply, isTeleportAway)
    else
        self:FallbackSpawn()
    end
end

function ENT:StartInvisibleCooldown()
    self.isCooldown = true
    table.insert(self.cleanup.timers, self:GetCooldownTimerName())
    timer.Simple(GetConVarNumber("shadowguy_cooldown_time"), function()
        if IsValid(self) then
            self.isCooldown = false
        end
    end)
end

function ENT:HandleForcedInvisibleRespawn(forceRespawn)
    if forceRespawn then
        self:ScheduleRespawn()
        self.lastSeenTime = CurTime()
    end
end

-- Go Invisible Function
function ENT:GoInvisible(forceRespawn)
    self:PrepareInvisibleState()
    self:SpawnInvisibleNearPlayerOrFallback()
    self:StartInvisibleCooldown()
    self:HandleForcedInvisibleRespawn(forceRespawn)
end

function ENT:IsTeleportCoolingDown()
    return CurTime() < self.nextTeleportTime
end

function ENT:GetTeleportAwayMode(isTeleportAway)
    if self.isCharging then
        return true
    end

    return isTeleportAway
end

function ENT:SpawnAtTeleportTarget(isTeleportAway)
    local player = self:FindClosestPlayer()
    if not IsValid(player) then
        self:FallbackSpawn()
        return false
    end

    self:SpawnAtPlayer(player, isTeleportAway)
    return true
end

function ENT:ShowAfterNonAwayTeleport(isTeleportAway)
    if not isTeleportAway then
        self:SetVisibility(false)
        self:SetCharging(false)
    end
end

-- Teleport to Safe Position Function
function ENT:TeleportToSafePosition(isTeleportAway)
    if self:IsTeleportCoolingDown() then
        return
    end

    isTeleportAway = self:GetTeleportAwayMode(isTeleportAway)
    if not self:SpawnAtTeleportTarget(isTeleportAway) then
        return
    end

    self:ShowAfterNonAwayTeleport(isTeleportAway)
end

-- Set Charging State Function
function ENT:SetCharging(state)
    self.isCharging = state
end

function ENT:StopVisibilityTimer()
    if self.visibilityTimer then
        timer.Remove(self:GetVisibilityTimerName())
        table.RemoveByValue(self.cleanup.timers, self:GetVisibilityTimerName())
        self.visibilityTimer = nil
    end
end

function ENT:GetVisibilityDuration()
    return self.isCreeping and math.random(40, 120) or 40
end

function ENT:CanVisibilityTimerExpire()
    if self:GetNWBool("IsInvisible") then
        return false
    end

    if self.isCharging or self.isChasing then
        return false
    end

    return true
end

function ENT:StartVisibilityTimer()
    if not self.visibilityTimer then
        local visibilityTime = self:GetVisibilityDuration()
        timer.Create(self:GetVisibilityTimerName(), visibilityTime, 1, function()
            if IsValid(self) and self:CanVisibilityTimerExpire() then
                self:GoInvisible(true)
            end
        end)
        table.insert(self.cleanup.timers, self:GetVisibilityTimerName())
        self.visibilityTimer = true
    end
end

-- Set Visibility Function
function ENT:SetVisibility(invisible)
    self:SetNWBool("IsInvisible", invisible)
    self:ApplyInvisibleInteractionState(invisible)
    if invisible then
        self:StopVisibilityTimer()
    else
        self:StartVisibilityTimer()
    end
end
