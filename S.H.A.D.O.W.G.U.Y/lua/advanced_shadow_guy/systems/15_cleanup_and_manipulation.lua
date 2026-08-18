function ENT:GetCleanupTimerName(key, value)
    if value == true then
        return key
    end

    return value
end

function ENT:RemoveTrackedTimers()
    for key, value in pairs(self.cleanup.timers) do
        local timerName = self:GetCleanupTimerName(key, value)
        if type(timerName) == "string" then
            timer.Remove(timerName)
        end
    end
    self.cleanup.timers = {}
end

function ENT:RemoveTrackedHook(hookEntry)
    if type(hookEntry) == "table" then
        hook.Remove(hookEntry.event, hookEntry.name)
        return
    end

    hook.Remove("EntityTakeDamage", hookEntry)
end

function ENT:RemoveTrackedHooks()
    for _, hookEntry in ipairs(self.cleanup.hooks) do
        self:RemoveTrackedHook(hookEntry)
    end
    self.cleanup.hooks = {}
end

function ENT:RemoveTrackedConCommands()
    for cmdName, _ in pairs(self.cleanup.concommands) do
        concommand.Remove(cmdName)
    end
    self.cleanup.concommands = {}
end

function ENT:ResetCleanupStateFlags()
    self.lightsToggled = false
    self.physicsObjectsFlinged = false
end

function ENT:RemoveRagdollProcessingTimer()
    local ragdollTimerName = "ShadowGuyRagdollTimer_" .. self:EntIndex()
    timer.Remove(ragdollTimerName)
end

-- OnRemove Function
function ENT:OnRemove()
    self:RemoveTrackedTimers()
    self:RemoveTrackedHooks()
    self:RemoveTrackedConCommands()
    self:ResetCleanupStateFlags()
    self:RemoveRagdollProcessingTimer()
end

-- Prevent Physgun and Gravgun Manipulation
function ENT:PhysgunPickup(ply, phys, ent)
    return false
end

function ENT:GravGunPunt(ply)
    return false
end

function ENT:GravGunPickupAllowed(ply)
    return false
end

function ENT:OnPhysgunFreeze(ply, phys)
    return false
end
