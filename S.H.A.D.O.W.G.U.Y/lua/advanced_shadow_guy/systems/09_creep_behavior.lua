function ENT:UpdateCreepMovement(path)
    if not ((path:IsValid() or self.directMode) and CurTime() > self.doorPauseEndTime) then
        return
    end

    if self.directMode then
        self.loco:Approach(self.directGoal, 1)
        self.loco:FaceTowards(self.directGoal)
        local vel = self.loco:GetVelocity()
        if vel:Length() > 0 then
            self:SetEyeTarget(self:GetPos() + vel:GetNormalized() * 100)
        end
    else
        path:Update(self)
        local vel = self.loco:GetVelocity()
        if vel:Length() > 0 then
            self:SetEyeTarget(self:GetPos() + vel:GetNormalized() * 100)
        end
    end

    self:NudgeObstacles()
    self:AvoidCloseObstacles()
end

function ENT:UpdateBetterCreepClue(path)
    if not (CurTime() > self.nextClueCheck and self.followingClue) then
        return
    end

    self.nextClueCheck = CurTime() + math.random(2,5)
    local betterClue = self:GetBestClue()
    if betterClue and betterClue.time > self.currentClueTime then
        self.directMode = false
        path:Compute(self, betterClue.pos)
        local goal = betterClue.pos
        if not path:IsValid() then
            self.directMode = true
            self.directGoal = goal
        end
        if path:IsValid() or self.directMode then
            self.currentCluePos = betterClue.pos
            self.currentClueTime = betterClue.time
            if GetConVarNumber("shadowguy_creep_debug") == 1 then
                print(string.format("[ShadowGuy %d Creep Debug] Updated to better clue at %s (age %.1fs)", self:EntIndex(), tostring(betterClue.pos), CurTime() - betterClue.time))
            end
        end
    end
end

function ENT:ComputeCreepSpeed(target, followPlayer, minCreepDist, hysteresis)
    local dist = self:GetPos():Distance(target:GetPos())
    local speed = 80
    if IsValid(self.targetNPC) then
        speed = 210
    else
        if dist > 1000 then
            speed = 150 -- Always apply far speedup
        end
        if GetConVarNumber("shadowguy_disable_creep_slowdown") == 0 and dist < 300 then
            speed = 40 -- Only apply slowdown if debug option is disabled
        end
        if followPlayer then
            local in_maintain_zone = dist >= minCreepDist - hysteresis and dist <= minCreepDist + hysteresis
            if in_maintain_zone then
                speed = 0
            end
        end
    end
    if CurTime() <= self.doorPauseEndTime then
        speed = 0
    end

    return speed, dist
end

function ENT:PrintCreepStatus(speed, dist, followPlayer, canSeeTarget, followAfterSeenEndTime, minCreepDist, hysteresis, lastCreepDebugTime)
    if GetConVarNumber("shadowguy_creep_debug") ~= 1 then
        return lastCreepDebugTime
    end

    local followingOutOfSight = followPlayer and not canSeeTarget and CurTime() < followAfterSeenEndTime
    local reason = "Wandering"
    if IsValid(self.targetNPC) then
        reason = "Targeting NPC"
    elseif followingOutOfSight then
        reason = "Following player out of sight"
    elseif followPlayer then
        reason = "Following visible player"
    elseif CurTime() < followAfterSeenEndTime then
        reason = "Following last-seen position"
    elseif self.followingClue then
        reason = "Following clue"
    end

    local extra = ""
    if dist > 1000 then extra = extra .. " (far boost)" end
    if dist < 300 and GetConVarNumber("shadowguy_disable_creep_slowdown") == 0 then extra = extra .. " (close slowdown)" end
    if GetConVarNumber("shadowguy_disable_creep_slowdown") == 1 then extra = extra .. " (slowdown disabled)" end
    if CurTime() <= self.doorPauseEndTime then extra = extra .. " (door pause)" end
    if followingOutOfSight then extra = extra .. string.format(" (%.1fs left)", followAfterSeenEndTime - CurTime()) end
    local in_maintain_zone = dist >= minCreepDist - hysteresis and dist <= minCreepDist + hysteresis
    if in_maintain_zone then extra = extra .. " (maintaining distance)" end

    if CurTime() - lastCreepDebugTime >= 0.2 then
        print(string.format("[ShadowGuy %d Creep Debug] Player Dist: %.1f | Speed: %.1f | Mode: %s%s", self:EntIndex(), dist, speed, reason, extra))
        return CurTime()
    end

    return lastCreepDebugTime
end

function ENT:UpdateCreepSprintClues()
    if CurTime() <= self.nextSprintCheck then
        return
    end

    self.nextSprintCheck = CurTime() + 1
    for _, ply in ipairs(player.GetAll()) do
        if ply:Alive() and ply:KeyDown(IN_SPEED) and ply:GetVelocity():LengthSqr() > 100^2 then
            local dist = self:GetPos():Distance(ply:GetPos())
            if dist < 1500 and dist > 50 then
                local chance = math.max(0.3, 1 - dist / 1500)
                if math.random() < chance and GetConVarNumber("shadowguy_disable_clues") == 0 then
                    local cluePos = ply:GetPos() + Vector(math.random(-50, 50), math.random(-50, 50), 0)
                    table.insert(self.clues, {pos = cluePos, time = CurTime()})
                    if GetConVarNumber("shadowguy_creep_debug") == 1 then
                        print(string.format("[ShadowGuy %d Creep Debug] Added sprint clue at %s (player dist %.1f)", self:EntIndex(), tostring(cluePos), dist))
                    end
                elseif GetConVarNumber("shadowguy_creep_debug") == 1 then
                    print(string.format("[ShadowGuy %d Creep Debug] Sprint clue ignored (chance %.2f > %.2f or clues disabled)", self:EntIndex(), chance, math.random()))
                end
            end
        end
    end
end

function ENT:ClearReachedCreepGoals()
    local reachedGoal = false

    if self.followingClue and self.currentCluePos and self:GetPos():Distance(self.currentCluePos) < 50 then
        for i = #self.clues, 1, -1 do
            local c = self.clues[i]
            if c.pos == self.currentCluePos and c.time == self.currentClueTime then
                table.remove(self.clues, i)
                break
            end
        end
        self.followingClue = false
        self.currentCluePos = nil
        self.currentClueTime = nil
        reachedGoal = true
    end

    if self.directMode and self.directGoal and self:GetPos():Distance(self.directGoal) < 50 then
        self.directMode = false
        self.directGoal = nil
        reachedGoal = true
    end

    return reachedGoal
end

-- Creep Behaviour Function
function ENT:CreepBehaviour(target)
    timer.Remove("StalkerRespawnTimer_" .. self:EntIndex())
    table.RemoveByValue(self.cleanup.timers, "StalkerRespawnTimer_" .. self:EntIndex())
    self.pauseTriggered = false
    local path = Path("Follow")
    path:SetMinLookAheadDistance(100)
    path:SetGoalTolerance(50) -- Minimum distance to player
    self.loco:SetDesiredSpeed(80) -- Default creep speed
    self.loco:SetAcceleration(4000)
    self.loco:SetDeceleration(4000)
    local nextWanderTime = CurTime() - 1 -- Force immediate wander
    local lastTargetCheckTime = CurTime()
    local targetCheckInterval = 1.0
    self.nextDoorCheck = 0
    self.nextCreepTriggerCheck = 0
    local wasSeeingPlayer = false
    local followAfterSeenEndTime = 0
    self.nextClueCheck = CurTime()
    path:Compute(self, target:GetPos()) -- Ensure initial path to player
    local min_creep_dist = 65
    local hysteresis = 10
    local lastNPCCheckTime = CurTime()
    local npcCheckInterval = 0.5
    local killDist = GetConVarNumber("shadowguy_kill_distance")
    local lastCreepDebugTime = 0 -- For throttled status prints
    while IsValid(target) and target:Alive() and self.isCreeping and not self.isCharging do
        if self:GetNWBool("IsInvisible") then break end
        if CurTime() - lastTargetCheckTime >= targetCheckInterval then
            local newTarget = self:FindClosestPlayer()
            if newTarget ~= target then
                target = newTarget
            end
            lastTargetCheckTime = CurTime()
        end
        local isLooking, isThroughWindow = target:IsPlayer() and self:IsPlayerLookingAtMe(target) or false, false
        local canSee = self:CanSeeTarget(target)
        local followPlayer = false
        if canSee and not isLooking then
            followPlayer = true
            nextWanderTime = CurTime() + math.random(3, 5)
            wasSeeingPlayer = true
        end
        if not canSee and wasSeeingPlayer then
            local followTime = math.random(12, 20)
            followAfterSeenEndTime = CurTime() + followTime
            wasSeeingPlayer = false
        end
        if canSee and not isLooking then
            if CurTime() < followAfterSeenEndTime then
                local additionalTime = math.random(12, 20)
                followAfterSeenEndTime = CurTime() + additionalTime
            end
        end
        if CurTime() < followAfterSeenEndTime then
            followPlayer = true
        end
        -- NPC Targeting Logic
        local targetNPC = self.targetNPC
        if GetConVarNumber("shadowguy_ignore_npcs") == 0 and CurTime() - lastNPCCheckTime >= npcCheckInterval then
            local visibleNPCs = self:FindVisibleNPCs()
            targetNPC = nil
            local pursuingLastSeen = followPlayer and not canSee
            local isFollowingClue = self.followingClue
            if not (followPlayer and canSee) then
                local distLimit = 1500
                if pursuingLastSeen then
                    distLimit = 150
                elseif isFollowingClue then
                    distLimit = 1500
                end
                if #visibleNPCs > 0 and visibleNPCs[1].dist < distLimit then
                    targetNPC = visibleNPCs[1].ent
                end
            end
            self.targetNPC = targetNPC
            lastNPCCheckTime = CurTime()
        end
        local goal = nil
        local wanderSuccess = false
        if IsValid(targetNPC) then
            local npcDist = self:GetPos():Distance(targetNPC:GetPos())
            if npcDist < killDist then
                targetNPC:TakeDamage(9999999, self, self)
                self.targetNPC = nil
                nextWanderTime = CurTime()
            else
                self.directMode = false
                path:Compute(self, targetNPC:GetPos())
                goal = targetNPC:GetPos()
                if not path:IsValid() then
                    self.directMode = true
                    self.directGoal = goal
                end
                wanderSuccess = true
            end
        end
        if not wanderSuccess then
            if followPlayer then
                local dist = self:GetPos():Distance(target:GetPos())
                local target_pos = target:GetPos()
                if dist > min_creep_dist + hysteresis then
                    self.directMode = false
                    path:Compute(self, target_pos)
                    goal = target_pos
                    if not path:IsValid() then
                        self.directMode = true
                        self.directGoal = goal
                    end
                elseif dist < min_creep_dist - hysteresis then
                    local dir_away = (self:GetPos() - target_pos):GetNormalized()
                    local desired_pos = target_pos + dir_away * min_creep_dist
                    local nav_area = navmesh.GetNearestNavArea(desired_pos, false, 1000, false)
                    if nav_area then
                        desired_pos = nav_area:GetClosestPointOnArea(desired_pos)
                    end
                    self.directMode = false
                    path:Compute(self, desired_pos)
                    goal = desired_pos
                    if not path:IsValid() then
                        self.directMode = true
                        self.directGoal = goal
                    end
                else
                    path:Invalidate()
                    self.loco:SetVelocity(Vector(0, 0, 0))
                end
            elseif not followPlayer and (CurTime() >= nextWanderTime or not path:IsValid()) then
                if self.followingClue and self.currentCluePos then
                    self.directMode = false
                    path:Compute(self, self.currentCluePos)
                    goal = self.currentCluePos
                    if not path:IsValid() then
                        self.directMode = true
                        self.directGoal = goal
                    end
                    if path:IsValid() or self.directMode then
                        wanderSuccess = true
                    else
                        self.followingClue = false
                        self.currentCluePos = nil
                    end
                end
                if not wanderSuccess then
                    local clue = self:GetBestClue()
                    if clue then
                        self.directMode = false
                        path:Compute(self, clue.pos)
                        goal = clue.pos
                        if not path:IsValid() then
                            self.directMode = true
                            self.directGoal = goal
                        end
                        if path:IsValid() or self.directMode then
                            wanderSuccess = true
                            self.followingClue = true
                            self.currentCluePos = clue.pos
                            self.currentClueTime = clue.time
                            nextWanderTime = CurTime() + math.random(25, 40)
                            if GetConVarNumber("shadowguy_creep_debug") == 1 then
                                print(string.format("[ShadowGuy %d Creep Debug] Following clue at %s (age %.1fs)", self:EntIndex(), tostring(clue.pos), CurTime() - clue.time))
                            end
                        end
                    end
                end
                local biasDir = nil
                if CurTime() > self.nextPlayerBiasTime then
                    local ply = self:FindClosestPlayer()
                    if IsValid(ply) and self:GetPos():Distance(ply:GetPos()) > self.detectionRadius then
                        biasDir = (ply:GetPos() - self:GetPos()):GetNormalized()
                        self.nextPlayerBiasTime = CurTime() + math.random(8, 16)
                    end
                end
                if not wanderSuccess then
                    local randomPos = self:FindRandomWanderPosition(biasDir)
                    if randomPos then
                        if self.lastWanderPos and randomPos:Distance(self.lastWanderPos) < 200 then
                            randomPos = self:FindRandomWanderPosition(biasDir)
                        end
                        self.directMode = false
                        path:Compute(self, randomPos)
                        goal = randomPos
                        if not path:IsValid() then
                            self.directMode = true
                            self.directGoal = goal
                        end
                        self.lastWanderPos = randomPos
                        self.followingClue = false
                        table.insert(self.recentWanderPos, randomPos)
                        if #self.recentWanderPos > 5 then
                            table.remove(self.recentWanderPos, 1)
                        end
                        if path:IsValid() or self.directMode then
                            wanderSuccess = true
                            if GetConVarNumber("shadowguy_creep_debug") == 1 then
                                print(string.format("[ShadowGuy %d Creep Debug] New wander goal: %s", self:EntIndex(), tostring(randomPos)))
                            end
                        end
                    end
                    if not wanderSuccess then
                        randomPos = self:FindRandomWanderPosition(biasDir)
                        if randomPos then
                            self.directMode = false
                            path:Compute(self, randomPos)
                            goal = randomPos
                            if not path:IsValid() then
                                self.directMode = true
                                self.directGoal = goal
                            end
                            self.lastWanderPos = randomPos
                            self.followingClue = false
                            table.insert(self.recentWanderPos, randomPos)
                            if #self.recentWanderPos > 5 then
                                table.remove(self.recentWanderPos, 1)
                            end
                            if path:IsValid() or self.directMode then
                                wanderSuccess = true
                            end
                        end
                    end
                    if not wanderSuccess then
                        self.directMode = false
                        path:Compute(self, target:GetPos())
                        goal = target:GetPos()
                        if not path:IsValid() then
                            self.directMode = true
                            self.directGoal = goal
                        end
                        self.followingClue = false
                    end
                end
                nextWanderTime = CurTime() + math.random(3, 5)
            end
        end
        self:UpdateCreepMovement(path)
        self:UpdateBetterCreepClue(path)
        -- Adjust speed based on distance (creep mode ignores global multiplier)
        local speed, dist = self:ComputeCreepSpeed(target, followPlayer, min_creep_dist, hysteresis)
        self:SetLerpedSpeed(speed) -- No global multiplier in creep
        -- Throttled status debug print
        lastCreepDebugTime = self:PrintCreepStatus(speed, dist, followPlayer, canSee, followAfterSeenEndTime, min_creep_dist, hysteresis, lastCreepDebugTime)
        -- Door handling
        self.nextDoorCheck = self:HandleDoorAhead(self.nextDoorCheck, {
            pauseDuration = 1,
            noCollideDuration = 5,
            debugConVar = "shadowguy_creep_debug",
            debugLabel = "Creep Debug"
        })
        if self.loco:IsStuck() then
            self:HandleStuck()
            nextWanderTime = CurTime()
        end
        -- Sprint detection for clues
        self:UpdateCreepSprintClues()
        local staring = self:GetStaringPlayers()
        local isLooking = #staring > 0
        if GetConVarNumber("shadowguy_disable_triggers") == 1 then
            isLooking = false
        end
        local isThroughWindow = self:AllStaringThroughWindow()
        if isLooking and self.hasSpawned and not self:GetNWBool("IsInvisible") then
            if not self.stareStartTime then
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
            if self.stareStartTime and CurTime() >= self.stareStartTime then
                local stareDuration = CurTime() - self.stareStartTime
                local stareThresholdCharge = GetConVarNumber("shadowguy_stare_threshold_charge")
                if stareDuration >= stareThresholdCharge then
                    local primaryStaring = self:GetPrimaryStaringPlayer()
                    if primaryStaring then
                        local dist = self:GetPos():Distance(primaryStaring:GetPos())
                        if dist < 100 then
                            self.isCreeping = false
                            if self.firstSpawn then
                                self:TeleportAway()
                                self.firstSpawn = false
                            else
                                self:RunLookStareOutcome(primaryStaring, {clearVisibilityTimer = true})
                            end
                            break
                        else
                            local shouldTrigger = false
                            local hesitationChance = 0.5
                            local maxPauseDuration = 1.5
                            if dist < 200 then
                                hesitationChance = 0
                                maxPauseDuration = 0
                            end
                            if not self.pauseTriggered then
                                if math.random() < hesitationChance then
                                    self.pauseEndTime = CurTime() + math.Rand(0, maxPauseDuration)
                                    self.pauseTriggered = true
                                    if GetConVarNumber("shadowguy_creep_debug") == 1 then
                                        print(string.format("[ShadowGuy %d Creep Debug] Hesitating stare trigger for %.1fs", self:EntIndex(), maxPauseDuration))
                                    end
                                end
                            end
                            if self.pauseTriggered and CurTime() < self.pauseEndTime then
                                -- Pause
                            else
                                self.pauseTriggered = false
                                if CurTime() > self.nextCreepTriggerCheck then
                                    self.nextCreepTriggerCheck = CurTime() + 0.5
                                    local trigger_prob = math.Rand(0.05, 0.15)
                                    if dist < 300 then
                                        trigger_prob = math.max(trigger_prob, 0.95 + (300 - dist) / 150 * 0.05)
                                    elseif dist < 500 then
                                        trigger_prob = math.max(trigger_prob, 0.8 + (500 - dist) / 200 * 0.15)
                                    elseif dist < 700 then
                                        trigger_prob = math.max(trigger_prob, 0.65 + (700 - dist) / 200 * 0.15)
                                    elseif dist < 900 then
                                        trigger_prob = math.max(trigger_prob, 0.5 + (900 - dist) / 200 * 0.15)
                                    elseif dist < 1100 then
                                        trigger_prob = math.max(trigger_prob, 0.35 + (1100 - dist) / 200 * 0.15)
                                    elseif dist < 1300 then
                                        trigger_prob = math.max(trigger_prob, 0.2 + (1300 - dist) / 200 * 0.15)
                                    else
                                        trigger_prob = math.max(trigger_prob, 0.05)
                                    end
                                    if dist < 600 then
                                        trigger_prob = math.min(1, trigger_prob + 0.3)
                                    end
                                    if GetConVarNumber("shadowguy_creep_debug") == 1 then
                                        print(string.format("[ShadowGuy %d Creep Debug] Stare trigger prob: %.2f (dist %.1f)", self:EntIndex(), trigger_prob, dist))
                                    end
                                    if math.random() < trigger_prob then
                                        local ignore_rand = (dist < 300) and 0 or ((dist < 600) and math.Rand(0.05, 0.15) or math.Rand(0.1, 0.5))
                                        if math.random() < ignore_rand then
                                            if GetConVarNumber("shadowguy_creep_debug") == 1 then
                                                print(string.format("[ShadowGuy %d Creep Debug] Ignored stare trigger (ignore roll %.2f)", self:EntIndex(), ignore_rand))
                                            end
                                        else
                                            shouldTrigger = true
                                            if GetConVarNumber("shadowguy_creep_debug") == 1 then
                                                print(string.format("[ShadowGuy %d Creep Debug] Stare trigger activated (dist %.1f)", self:EntIndex(), dist))
                                            end
                                        end
                                    else
                                        if GetConVarNumber("shadowguy_creep_debug") == 1 then
                                            print(string.format("[ShadowGuy %d Creep Debug] Stare trigger failed (prob %.2f > %.2f)", self:EntIndex(), trigger_prob, math.random()))
                                        end
                                    end
                                end
                                if shouldTrigger then
                                    self.isCreeping = false
                                    if self.firstSpawn then
                                        self:TeleportAway()
                                        self.firstSpawn = false
                                        break
                                    end
                                    local outcome = self:RunLookStareOutcome(primaryStaring, {clearVisibilityTimer = true})
                                    if GetConVarNumber("shadowguy_creep_debug") == 1 then
                                        print(string.format("[ShadowGuy %d Creep Debug] Triggered %s from stare", self:EntIndex(), outcome or "nothing"))
                                    end
                                    break
                                end
                            end
                        end
                    end
                end
            end
        else
            self.stareStartTime = nil
            self.pauseTriggered = false
            self.nextCreepTriggerCheck = 0
        end
        if self:ClearReachedCreepGoals() then
            nextWanderTime = CurTime()
        end
        coroutine.yield()
    end
end
