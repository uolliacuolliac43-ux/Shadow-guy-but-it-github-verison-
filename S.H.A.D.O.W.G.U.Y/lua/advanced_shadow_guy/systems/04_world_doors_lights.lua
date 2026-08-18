-- Door Toggling Functions
DOOR_CLASSES = {"prop_door_rotating", "func_door_rotating", "func_door"}
LIGHT_SWITCH_CLASSES = {"gmod_light_switch", "func_button"}

function ENT:IsDoorEntity(ent)
    return IsValid(ent) and table.HasValue(DOOR_CLASSES, ent:GetClass())
end

function ENT:GetDoorState(door)
    local saveTable = door:GetSaveTable()
    return saveTable and saveTable.m_eDoorState
end

function ENT:ClearRecentDoorIfClosed(door, doorState)
    local doorIndex = door:EntIndex()
    if doorState == 0 and self.recentDoors[doorIndex] and CurTime() < self.recentDoors[doorIndex] then
        self.recentDoors[doorIndex] = nil
    end
end

function ENT:IsDoorRecentlyUsed(door)
    local doorIndex = door:EntIndex()
    return self.recentDoors[doorIndex] and CurTime() < self.recentDoors[doorIndex]
end

function ENT:IsDoorStateOpenable(doorState)
    return doorState == nil or doorState == 0 or doorState == 3
end

function ENT:CanOpenDoorEntity(door)
    if not self:IsDoorEntity(door) then
        return false
    end

    local doorState = self:GetDoorState(door)
    self:ClearRecentDoorIfClosed(door, doorState)

    if self:IsDoorRecentlyUsed(door) then
        return false
    end

    if not self:IsDoorStateOpenable(doorState) then
        return false
    end

    return true
end

function ENT:StartDoorNoCollide(door, duration)
    self.ignoreCollisionDoors[door] = true

    timer.Simple(duration, function()
        if IsValid(self) then
            self.ignoreCollisionDoors[door] = nil
        end
    end)
end

function ENT:UseDoorEntity(door, referenceName)
    local class = door:GetClass()
    if class == "func_door" or class == "func_door_rotating" or class == "prop_door_rotating" then
        door:Use(self, self, USE_TOGGLE, 1)
    else
        door:Fire("OpenAwayFrom", referenceName)
    end
end

function ENT:MarkDoorRecentlyOpened(door)
    self.recentDoors[door:EntIndex()] = CurTime() + math.random(2, 3)
    door:SetVar("LastToggleTime", CurTime() + 2)
end

function ENT:OpenDoorEntity(door)
    if not self:CanOpenDoorEntity(door) then
        return false
    end

    local referenceName = "shadowguy_door_ref_" .. self:EntIndex()
    self:SetName(referenceName)
    self:StartDoorNoCollide(door, 4)
    self:UseDoorEntity(door, referenceName)
    self:MarkDoorRecentlyOpened(door)
    return true
end

function ENT:FindDoorAhead(distance)
    local trace = util.TraceLine({
        start = self:GetPos() + Vector(0, 0, 30),
        endpos = self:GetPos() + self:GetForward() * (distance or 60),
        filter = self
    })

    if trace.Hit and self:IsDoorEntity(trace.Entity) then
        return trace.Entity
    end

    return nil
end

function ENT:HandleDoorAhead(nextDoorCheck, options)
    nextDoorCheck = nextDoorCheck or 0
    options = options or {}

    if CurTime() <= nextDoorCheck then
        return nextDoorCheck, false, nil
    end

    nextDoorCheck = CurTime() + (options.interval or 0.3)

    local door = self:FindDoorAhead(options.distance or 60)
    if not IsValid(door) then
        return nextDoorCheck, false, nil
    end

    local opened = self:OpenDoorEntity(door)
    if not opened then
        return nextDoorCheck, false, door
    end

    if options.pauseDuration then
        self.doorPauseEndTime = CurTime() + options.pauseDuration
    end

    if options.noCollideDuration then
        self:StartDoorNoCollide(door, options.noCollideDuration)
    end

    if options.debugConVar and GetConVarNumber(options.debugConVar) == 1 then
        print(string.format("[ShadowGuy %d %s] Opening door at %s", self:EntIndex(), options.debugLabel or "Debug", tostring(door:GetPos())))
    end

    return nextDoorCheck, true, door
end

function ENT:TraceDoorCandidatesAround(pos, radius, numberOfTraces)
    local doorCandidates = {}

    for i = 0, numberOfTraces - 1 do
        local angle = (i * (360 / numberOfTraces))
        local rad = math.rad(angle)
        local dir = Vector(math.cos(rad), math.sin(rad), 0)
        local endPos = pos + dir * radius
        local trace = util.TraceLine({
            start = pos,
            endpos = endPos,
            filter = self,
            mask = MASK_SOLID
        })
        if trace.Hit and self:IsDoorEntity(trace.Entity) then
            table.insert(doorCandidates, trace.Entity)
        end
    end

    return doorCandidates
end

function ENT:GetClosestEntityFromList(entities, pos)
    if #entities == 0 then
        return nil
    end

    table.sort(entities, function(a, b)
        return a:GetPos():Distance(pos) < b:GetPos():Distance(pos)
    end)

    return entities[1]
end

function ENT:FindClosestDoor()
    local npcPos = self:GetPos()
    local searchRadius = 300
    local numberOfTraces = 36
    local doorCandidates = self:TraceDoorCandidatesAround(npcPos, searchRadius, numberOfTraces)
    return self:GetClosestEntityFromList(doorCandidates, npcPos)
end
function ENT:ToggleDoorAroundNPC()
    if self.doorToggled then
        return
    end
    if math.random() > GetConVarNumber("shadowguy_door_toggle_chance") then
        return
    end
    local closestDoor = self:FindClosestDoor()
    if not IsValid(closestDoor) then
        return
    end
    if self:OpenDoorEntity(closestDoor) then
        self.doorToggled = true
    end
end
-- Light Switching Functions
function ENT:IsLightSwitchEntity(ent)
    return IsValid(ent) and table.HasValue(LIGHT_SWITCH_CLASSES, ent:GetClass())
end

function ENT:FindLightSwitchesNear(pos, radius)
    local lightSwitches = {}

    for _, ent in ipairs(ents.FindInSphere(pos, radius)) do
        if self:IsLightSwitchEntity(ent) then
            table.insert(lightSwitches, ent)
        end
    end

    return lightSwitches
end

function ENT:ChooseLightTogglePlan()
    local plan = self:SelectWeightedOption({
        {value = "all", weight = GetConVarNumber("shadowguy_light_toggle_all_chance")},
        {value = "three", weight = GetConVarNumber("shadowguy_light_toggle_three_chance")},
        {value = "one", weight = GetConVarNumber("shadowguy_light_toggle_one_chance")}
    }, "one")

    if plan == "all" then
        return "all", GetConVarNumber("shadowguy_light_toggle_all_radius")
    elseif plan == "three" then
        return "three", GetConVarNumber("shadowguy_light_toggle_three_radius")
    end

    return "one", GetConVarNumber("shadowguy_light_toggle_one_radius")
end

function ENT:ToggleLightSwitch(switch)
    if IsValid(switch) then
        if switch.Toggle then
            switch:Toggle()
        elseif switch.Use then
            switch:Use(self, self, USE_TOGGLE, 1)
        end
    end
end

function ENT:ToggleAllLightSwitches(lightSwitches)
    for _, switch in ipairs(lightSwitches) do
        self:ToggleLightSwitch(switch)
    end
end

function ENT:ToggleClosestLightSwitches(lightSwitches, pos, numberToToggle)
    table.sort(lightSwitches, function(a, b)
        return a:GetPos():Distance(pos) < b:GetPos():Distance(pos)
    end)

    numberToToggle = math.min(numberToToggle, #lightSwitches)
    if numberToToggle == 0 then
        return
    end

    local selectedSwitches = {}
    for i = 1, numberToToggle do
        table.insert(selectedSwitches, lightSwitches[i])
    end
    for _, switch in ipairs(selectedSwitches) do
        self:ToggleLightSwitch(switch)
    end
end

function ENT:ToggleLightsAroundNPC()
    if self.lightsToggled then
        return
    end

    local toggleType, radius = self:ChooseLightTogglePlan()
    local npcPos = self:GetPos()
    local lightSwitches = self:FindLightSwitchesNear(npcPos, radius)
    if #lightSwitches == 0 then
        return
    end

    if toggleType == "all" then
        self:ToggleAllLightSwitches(lightSwitches)
    else
        local numberToToggle = (toggleType == "three") and 3 or 1
        self:ToggleClosestLightSwitches(lightSwitches, npcPos, numberToToggle)
    end

    self.lightsToggled = true
end

function ENT:FlickerLightSwitch(switch)
    local flickerTimes = math.random(10, 20)
    local flickerDelay = math.Rand(0.05, 0.15)
    for i = 1, flickerTimes do
        timer.Simple((i - 1) * flickerDelay, function()
            if IsValid(switch) and IsValid(self) then
                self:ToggleLightSwitch(switch)
            end
        end)
    end
end

function ENT:FlickerLightsAroundPlayer(player)
    local radius = 500
    local playerPos = player:GetPos()
    local lightSwitches = self:FindLightSwitchesNear(playerPos, radius)
    if #lightSwitches == 0 then
        return
    end

    for _, switch in ipairs(lightSwitches) do
        self:FlickerLightSwitch(switch)
    end
end
