PHYSICS_PROP_CLASSES = {"prop_physics", "prop_physics_multiplayer"}

function ENT:IsPhysicsPropEntity(ent)
    return IsValid(ent) and table.HasValue(PHYSICS_PROP_CLASSES, ent:GetClass())
end

function ENT:GetValidPhysicsObject(ent)
    if not IsValid(ent) then
        return nil
    end

    local phys = ent:GetPhysicsObject()
    if phys and phys:IsValid() then
        return phys
    end

    return nil
end

function ENT:WakePhysicsObject(phys)
    if not phys:IsMotionEnabled() then
        phys:EnableMotion(true)
        phys:Wake()
    end
end

function ENT:GetForceAwayFromSelf(obj, horizontalForce, upwardForce)
    local direction = (obj:GetPos() - self:GetPos()):GetNormalized()
    return direction * horizontalForce + Vector(0, 0, upwardForce)
end

function ENT:ApplyForceToPhysicsObject(obj, force)
    local phys = self:GetValidPhysicsObject(obj)
    if not phys then
        return false
    end

    self:WakePhysicsObject(phys)
    phys:ApplyForceCenter(force)
    return true
end

function ENT:FlingPhysicsObject(obj)
    if not self:GetValidPhysicsObject(obj) then
        return false
    end

    local force = self:GetForceAwayFromSelf(
        obj,
        GetConVarNumber("shadowguy_fling_force_multiplier"),
        GetConVarNumber("shadowguy_fling_upward_force")
    )
    return self:ApplyForceToPhysicsObject(obj, force)
end

-- Nudge Physics Object Function (gentler for creeping mode)
function ENT:NudgePhysicsObject(obj)
    if not self:GetValidPhysicsObject(obj) then
        return false
    end

    local force = self:GetForceAwayFromSelf(obj, 600, 300) -- Smaller force for nudging
    return self:ApplyForceToPhysicsObject(obj, force)
end

function ENT:ChoosePhysicsFlingPlan()
    local plan = self:SelectWeightedOption({
        {value = "ten", weight = GetConVarNumber("shadowguy_physobj_fling_ten_chance")},
        {value = "three", weight = GetConVarNumber("shadowguy_physobj_fling_three_chance")}
    }, "three")

    if plan == "ten" then
        return 10, GetConVarNumber("shadowguy_fling_radius_ten")
    end

    return 3, GetConVarNumber("shadowguy_fling_radius_three")
end

function ENT:FindPhysicsObjectsNear(pos, radius)
    local physicsObjects = {}

    for _, ent in ipairs(ents.FindInSphere(pos, radius)) do
        if self:IsPhysicsPropEntity(ent) then
            table.insert(physicsObjects, ent)
        end
    end

    return physicsObjects
end

function ENT:GetClosestPhysicsObjects(physicsObjects, pos, count)
    table.sort(physicsObjects, function(a, b)
        return a:GetPos():Distance(pos) < b:GetPos():Distance(pos)
    end)

    local numberToSelect = math.min(count, #physicsObjects)
    if numberToSelect == 0 then
        return {}
    end

    local selectedObjects = {}
    for i = 1, numberToSelect do
        table.insert(selectedObjects, physicsObjects[i])
    end

    return selectedObjects
end

function ENT:FlingPhysicsObjects(objects)
    for _, obj in ipairs(objects) do
        self:FlingPhysicsObject(obj)
    end
end

function ENT:TogglePhysicsObjectsAroundNPC()
    if self.physicsObjectsFlinged then
        return
    end

    local flingCount, flingRadius = self:ChoosePhysicsFlingPlan()
    local npcPos = self:GetPos()
    local physicsObjects = self:FindPhysicsObjectsNear(npcPos, flingRadius)
    if #physicsObjects == 0 then
        return
    end

    local selectedObjects = self:GetClosestPhysicsObjects(physicsObjects, npcPos, flingCount)
    if #selectedObjects == 0 then
        return
    end

    self:FlingPhysicsObjects(selectedObjects)
    self.physicsObjectsFlinged = true
end

function ENT:ShouldScanAndFlingPhysicsObjects()
    return self.isCharging or self.isChasing
end

function ENT:BuildPhysicsScanFilter()
    local filter = {self}
    if self.isChasing or self.isCharging then
        for _, ply in ipairs(player.GetAll()) do
            table.insert(filter, ply)
        end
    end

    return filter
end

function ENT:TracePhysicsObjectAhead(radius)
    local npcPos = self:GetPos()
    local npcForward = self:GetForward()
    return util.TraceHull({
        start = npcPos,
        endpos = npcPos + npcForward * radius,
        mins = Vector(-radius, -radius, -radius),
        maxs = Vector(radius, radius, radius),
        filter = self:BuildPhysicsScanFilter(),
        mask = MASK_SOLID
    })
end

function ENT:TryFlingScannedPhysicsObject(trace)
    if not trace.Hit then
        return
    end

    local hitEnt = trace.Entity
    if self:IsPhysicsPropEntity(hitEnt) and self:GetValidPhysicsObject(hitEnt) then
        self:FlingPhysicsObject(hitEnt)
        local maxFling = GetConVarNumber("shadowguy_max_fling_per_scan")
        maxFling = maxFling - 1
        if maxFling <= 0 then
            return
        end
    end
end

function ENT:ScanAndFlingPhysicsObjects()
    if not self:ShouldScanAndFlingPhysicsObjects() then return end
    local radius = GetConVarNumber("shadowguy_chase_detection_radius")
    local trace = self:TracePhysicsObjectAhead(radius)
    self:TryFlingScannedPhysicsObject(trace)
end
