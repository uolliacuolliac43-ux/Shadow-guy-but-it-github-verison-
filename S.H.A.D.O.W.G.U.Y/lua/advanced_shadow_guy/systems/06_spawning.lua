-- Fallback Spawn Function
function ENT:FallbackSpawn()
    local ply = self:FindClosestPlayer()
    if IsValid(ply) then
        local success = self:SpawnAtPlayer(ply, false)
        if success then
            return true
        end
    end
    local navAreas = navmesh.GetAllNavAreas()
    if #navAreas > 0 then
        for i = 1, 10 do
            local randomArea = navAreas[math.random(#navAreas)]
            local randomPos = randomArea:GetRandomPoint()
            local playerIsOutdoors = ply and self:IsEntityOutdoors(ply) or false
            if self:IsSuitableSpawnPos(randomPos, nil, playerIsOutdoors) then
                randomPos = self:ClampPosition(randomPos)
                self:SetPos(randomPos)
                self.hasSpawned = true
                self.lastSpawnPos = randomPos
                self:SetCharging(false)
                return true
            end
        end
    end
    return false
end
-- Respawn Function
function ENT:TryEnterRespawnCooldown()
    if not self.respawnAttempts then
        self.respawnAttempts = 0
    end

    if self.respawnAttempts < GetConVarNumber("shadowguy_max_respawn_attempts") then
        self.respawnAttempts = self.respawnAttempts + 1
        return false
    end

    self:GoInvisible(true)
    self.respawnAttempts = 0
    timer.Simple(GetConVarNumber("shadowguy_cooldown_time"), function()
        if IsValid(self) then
        end
    end)
    return true
end

function ENT:ClearSpawnVisibilityTimer()
    timer.Remove("ShadowGuyVisibilityTimer_" .. self:EntIndex())
    table.RemoveByValue(self.cleanup.timers, "ShadowGuyVisibilityTimer_" .. self:EntIndex())
    self.visibilityTimer = nil
end

function ENT:ResetRespawnState()
    self:ClearSpawnVisibilityTimer()
    self.isCharging = false
    self.isChasing = false
    self.isCreeping = false
    self.isClimbing = false
    self.climbState = nil
    self:SetVisibility(true) -- Make invisible before repositioning
    self.hasSpawned = false
    self.lightsToggled = false
    self.physicsObjectsFlinged = false
    self.recentWanderPos = {}
    self.clues = {}
    self.followingClue = false
    self.currentCluePos = nil
    self.directMode = false
    self.directGoal = nil
    self.nextClimbAttemptTime = 0
    self.climbDirectChaseUntil = 0
    self.targetNPC = nil
end

function ENT:TryRespawnPlacement()
    local ply = self:FindClosestPlayer()
    local success = false

    if IsValid(ply) then
        success = self:SpawnAtPlayer(ply, false)
        if not success then
            success = self:FallbackSpawn()
        end
    else
        success = self:FallbackSpawn()
    end

    return success
end

function ENT:ChooseRespawnBehaviourMode()
    local creepChance = GetConVarNumber("shadowguy_creep_chance")
    local roll = math.random()
    self.isCreeping = roll <= creepChance
    if GetConVarNumber("shadowguy_creep_debug") == 1 then
        if self.isCreeping then
            print(string.format("[ShadowGuy %d Debug] Entering creep mode (roll %.2f <= %.2f)", self:EntIndex(), roll, creepChance))
        else
            print(string.format("[ShadowGuy %d Debug] Entering normal (look) mode (roll %.2f > %.2f)", self:EntIndex(), roll, creepChance))
        end
    end
end

function ENT:FinishRespawn()
    self:SetVisibility(false) -- Now the timer will correctly read isCreeping and give 40-120s
    self.hasSpawned = true
    self.lastSpawnPos = self:GetPos()
    self.lastSeenTime = CurTime()
    self.respawnCount = self.respawnCount + 1
    self.lastWanderPos = nil -- Reset last wander position on respawn

    local lightInterval = GetConVarNumber("shadowguy_light_toggle_interval")
    if lightInterval > 0 and self.respawnCount % lightInterval == 0 then
        self:ToggleLightsAroundNPC()
    end

    local propInterval = GetConVarNumber("shadowguy_prop_fling_interval")
    if propInterval > 0 and self.respawnCount % propInterval == 0 then
        self:TogglePhysicsObjectsAroundNPC()
        self:ToggleDoorAroundNPC()
    end
end

function ENT:RespawnNPC()
    if self:TryEnterRespawnCooldown() then return end
    self:ResetRespawnState()
    local success = self:TryRespawnPlacement()
    if not success then
        self:ScheduleRespawn()
        return
    end

    self:ChooseRespawnBehaviourMode()
    self:FinishRespawn()
end
-- Schedule Respawn Function
function ENT:ScheduleRespawn()
    if not IsValid(self) then return end
    local minTime = math.max(math.Round(GetConVarNumber("shadowguy_respawn_min_time")), 1)
    local maxTime = math.max(math.Round(GetConVarNumber("shadowguy_respawn_max_time")), minTime)
    local randomTime = math.random(minTime, maxTime)
    timer.Remove("StalkerRespawnTimer_" .. self:EntIndex())
    table.RemoveByValue(self.cleanup.timers, "StalkerRespawnTimer_" .. self:EntIndex())
    timer.Create("StalkerRespawnTimer_" .. self:EntIndex(), randomTime, 1, function()
        if IsValid(self) then
            self:RespawnNPC()
        end
    end)
    table.insert(self.cleanup.timers, "StalkerRespawnTimer_" .. self:EntIndex())
end
-- Spawn at Player Function
function ENT:CanAttemptPlayerSpawn()
    if not self.spawnAttempts then
        self.spawnAttempts = 0
    end

    if self.spawnAttempts >= 10 then
        return false
    end

    self.spawnAttempts = self.spawnAttempts + 1
    return true
end

function ENT:GetSpawnOutdoorPreference(playerIsOutdoors)
    local spawnPreference = GetConVar("shadowguy_spawn_preference"):GetInt()

    if spawnPreference == 1 then
        return true
    elseif spawnPreference == 2 then
        return false
    end

    local mustBeOutdoors = playerIsOutdoors
    if math.random() < 0.15 then
        mustBeOutdoors = not playerIsOutdoors
    end

    return mustBeOutdoors
end

function ENT:FindPlayerSpawnPosition(player, isTeleportAway, playerIsOutdoors, mustBeOutdoors, floorZ)
    if isTeleportAway then
        local minDist = 1000
        local maxDist = 1500
        return self:FindSpawnPositionNearPlayer(player, minDist, maxDist, mustBeOutdoors, floorZ)
    end

    local minDist, maxDist, categoryName = self:ChooseSpawnDistance({})
    local pos = self:FindSpawnPositionNearPlayer(player, minDist, maxDist, mustBeOutdoors, floorZ)
    if not pos then
        if mustBeOutdoors ~= playerIsOutdoors then
            mustBeOutdoors = playerIsOutdoors
            pos = self:FindSpawnPositionNearPlayer(player, minDist, maxDist, mustBeOutdoors, floorZ)
        end
        if not pos then
            pos = self:TryOtherCategories(player, mustBeOutdoors, floorZ, {exclude = {[categoryName] = true}})
        end
    end

    return pos
end

function ENT:ApplyPlayerSpawnPosition(pos)
    pos = self:ClampPosition(pos)
    if not self:IsValidPosition(pos) then
        return false
    end

    self:SetPos(pos)
    self.hasSpawned = true
    self.lastSpawnPos = pos
    self:SetCharging(false)
    self.doorToggled = false
    self.spawnAttempts = 0
    return true
end

function ENT:SpawnAtPlayer(player, isTeleportAway)
    if not self:CanAttemptPlayerSpawn() then
        return false
    end

    local playerIsOutdoors = self:IsEntityOutdoors(player)
    local mustBeOutdoors = self:GetSpawnOutdoorPreference(playerIsOutdoors)
    local floorZ = playerIsOutdoors and nil or self:GetPlayerFloorZ(player)

    local pos = self:FindPlayerSpawnPosition(player, isTeleportAway, playerIsOutdoors, mustBeOutdoors, floorZ)
    if pos then
        return self:ApplyPlayerSpawnPosition(pos)
    end

    return false
end
-- Try Other Categories for Spawning
function ENT:TryOtherCategories(player, mustBeOutdoors, floorZ, opts)
    opts = opts or {}
    local exclude = opts.exclude or {}
    local spawnDistanceCategories = {
        { name = "very_close", min = 135, max = 200 },
        { name = "close", min = 200, max = 450 },
        { name = "medium", min = 450, max = 800 },
        { name = "large", min = 800, max = 1250 }
    }
    for _, category in ipairs(spawnDistanceCategories) do
        if not exclude[category.name] then
            local pos = self:FindSpawnPositionNearPlayer(player, category.min, category.max, mustBeOutdoors, floorZ)
            if pos then
                return pos
            end
        end
    end
    return nil
end
-- Find Spawn Position Near Player
function ENT:IsFarEnoughFromLastSpawn(pos)
    return not self.lastSpawnPos or self.lastSpawnPos:DistToSqr(pos) >= (GetConVarNumber("shadowguy_min_dist_from_last_spawn") ^ 2)
end

function ENT:GetOutdoorNavAreasWithinDistance(playerPos, maxDist)
    local areas = self:GetNavAreasWithinDistance(playerPos, maxDist)
    local suitableAreas = {}

    for _, area in ipairs(areas) do
        local areaPos = area:GetCenter()
        if IsPositionOutdoors(areaPos) then
            table.insert(suitableAreas, area)
        end
    end

    return suitableAreas
end

function ENT:FindConnectedIndoorSpawnPosition(player, playerPos, minDist, maxDist, mustBeOutdoors, attempts)
    local playerNavArea = self:GetNavAreaForPosition(playerPos)
    if not playerNavArea then
        return nil, nil
    end

    local connectedAreas = self:GetConnectedNavAreas(playerNavArea, 30)
    if #connectedAreas > 0 then
        for i = 1, attempts do
            local randomArea = connectedAreas[math.random(#connectedAreas)]
            local randomPos = randomArea:GetRandomPoint()
            local groundPos = self:GetGroundPos(randomPos)
            if groundPos then
                local dist = groundPos:Distance(playerPos)
                if dist >= minDist and dist <= maxDist then
                    if self:IsSuitableSpawnPos(groundPos, player, mustBeOutdoors) then
                        if self:IsFarEnoughFromLastSpawn(groundPos) then
                            return groundPos, playerNavArea
                        end
                    end
                end
            end
        end
    end

    return nil, playerNavArea
end

function ENT:FindIndoorAreaSpawnPosition(player, playerPos, maxDist, mustBeOutdoors, attempts)
    local navAreas = navmesh.GetAllNavAreas()
    local indoorAreas = {}

    for _, area in ipairs(navAreas) do
        local areaPos = area:GetCenter()
        if not IsPositionOutdoors(areaPos) and areaPos:Distance(playerPos) <= maxDist then
            table.insert(indoorAreas, area)
        end
    end

    for i = 1, attempts do
        if #indoorAreas == 0 then break end
        local randomArea = indoorAreas[math.random(#indoorAreas)]
        local randomPos = randomArea:GetRandomPoint()
        local groundPos = self:GetGroundPos(randomPos)
        if groundPos and self:IsSuitableSpawnPos(groundPos, player, mustBeOutdoors) then
            return groundPos
        end
    end

    return nil
end

function ENT:FindIndoorSpawnPositionNearPlayer(player, playerPos, minDist, maxDist, mustBeOutdoors, attempts)
    local pos, playerNavArea = self:FindConnectedIndoorSpawnPosition(player, playerPos, minDist, maxDist, mustBeOutdoors, attempts)
    if pos then
        return pos
    end
    if playerNavArea then
        return self:FindIndoorAreaSpawnPosition(player, playerPos, maxDist, mustBeOutdoors, attempts)
    end

    return nil
end

function ENT:FindOutdoorRangedSpawnPosition(player, playerPos, minDist, maxDist, mustBeOutdoors, attempts)
    local suitableAreas = self:GetOutdoorNavAreasWithinDistance(playerPos, maxDist)

    for i = 1, attempts do
        if #suitableAreas == 0 then break end
        local randomArea = suitableAreas[math.random(#suitableAreas)]
        local randomPos = randomArea:GetRandomPoint()
        local groundPos = self:GetGroundPos(randomPos)
        if groundPos then
            local dist = groundPos:Distance(playerPos)
            if dist >= minDist and dist <= maxDist then
                if self:IsSuitableSpawnPos(groundPos, player, mustBeOutdoors) then
                    if self:IsFarEnoughFromLastSpawn(groundPos) then
                        self.lastSpawnPos = groundPos
                        return groundPos
                    end
                end
            end
        end
    end

    return nil
end

function ENT:FindOutdoorFallbackSpawnPosition(player, playerPos, mustBeOutdoors, attempts)
    local fallbackMaxDist = 1000
    local fallbackSuitableAreas = self:GetOutdoorNavAreasWithinDistance(playerPos, fallbackMaxDist)

    for i = 1, attempts do
        if #fallbackSuitableAreas == 0 then break end
        local randomArea = fallbackSuitableAreas[math.random(#fallbackSuitableAreas)]
        local randomPos = randomArea:GetRandomPoint()
        local groundPos = self:GetGroundPos(randomPos)
        if groundPos and self:IsSuitableSpawnPos(groundPos, player, mustBeOutdoors) then
            self.lastSpawnPos = groundPos
            return groundPos
        end
    end

    return nil
end

function ENT:FindOutdoorSpawnPositionNearPlayer(player, playerPos, minDist, maxDist, mustBeOutdoors, attempts)
    local pos = self:FindOutdoorRangedSpawnPosition(player, playerPos, minDist, maxDist, mustBeOutdoors, attempts)
    if pos then
        return pos
    end

    return self:FindOutdoorFallbackSpawnPosition(player, playerPos, mustBeOutdoors, attempts)
end

function ENT:FindSpawnPositionNearPlayer(player, minDist, maxDist, mustBeOutdoors, floorZ)
    local attempts = 500
    local playerPos = player:GetPos()

    if not mustBeOutdoors then
        return self:FindIndoorSpawnPositionNearPlayer(player, playerPos, minDist, maxDist, mustBeOutdoors, attempts)
    end

    return self:FindOutdoorSpawnPositionNearPlayer(player, playerPos, minDist, maxDist, mustBeOutdoors, attempts)
end

-- IsSuitableSpawnPos Function
function ENT:IsSuitableSpawnPos(pos, player, mustBeOutdoors)
    local trace = util.TraceHull({
        start = pos,
        endpos = pos,
        mins = Vector(-16, -16, 0),
        maxs = Vector(16, 16, 72),
        filter = self,
        mask = MASK_SOLID
    })
    if trace.Hit then
        return false
    end
    if IsValid(player) and pos:DistToSqr(player:GetPos()) < (GetConVarNumber("shadowguy_min_player_distance") ^ 2) then
        return false
    end
    local posIsOutdoors = IsPositionOutdoors(pos)
    if mustBeOutdoors ~= nil then
        if mustBeOutdoors and not posIsOutdoors then
            return false
        end
        if not mustBeOutdoors and posIsOutdoors then
            return false
        end
    end
    return true
end
-- Find Random Wander Position
function ENT:IsTooCloseToRecentWanderPos(pos)
    for _, oldPos in ipairs(self.recentWanderPos) do
        local distToOld = pos:Distance(oldPos)
        if distToOld < 350 then
            return true
        end
    end

    return false
end

function ENT:IsValidWanderSpawnPos(pos, biasDir)
    if not (pos and self:IsSuitableSpawnPos(pos, nil, nil)) then
        return false
    end

    if self:IsTooCloseToRecentWanderPos(pos) then
        return false
    end

    local dirToPos = (pos - self:GetPos()):GetNormalized()
    local forwardDot = dirToPos:Dot(self:GetForward())
    local biasDot = biasDir and dirToPos:Dot(biasDir) or 0
    return forwardDot > 0.17 and (not biasDir or biasDot > 0.5)
end

function ENT:FindRandomWanderPosition(biasDir)
    local startArea = navmesh.GetNearestNavArea(self:GetPos(), false, 1000, false)
    if not startArea then
        return nil
    end
    local maxDepth = 20
    local connectedAreas = self:GetConnectedNavAreas(startArea, maxDepth)
    if #connectedAreas == 0 then
        connectedAreas = navmesh.GetAllNavAreas()
        if #connectedAreas == 0 then
            return nil
        end
    end
    local attempts = 100
    for i = 1, attempts do
        local area = connectedAreas[math.random(#connectedAreas)]
        local pos = area:GetRandomPoint()
        local groundPos = self:GetGroundPos(pos)
        if self:IsValidWanderSpawnPos(groundPos, biasDir) then
            return groundPos
        end
    end
    -- Fall back to any area with relaxed forward bias
    local allAreas = navmesh.GetAllNavAreas()
    for i = 1, attempts do
        local area = allAreas[math.random(#allAreas)]
        local pos = area:GetRandomPoint()
        local groundPos = self:GetGroundPos(pos)
        if self:IsValidWanderSpawnPos(groundPos, biasDir) then
            return groundPos
        end
    end
    return nil
end
