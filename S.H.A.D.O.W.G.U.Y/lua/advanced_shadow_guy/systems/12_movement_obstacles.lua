local CLIMB_MIN_HEIGHT = 15
local CLIMB_MAX_HEIGHT = 200
local CLIMB_TRIGGER_HORIZONTAL_DIST = 300
local CLIMB_LANDING_Z_OFFSET = 2
local CLIMB_RETRY_DELAY = 0.8
local CLIMB_DIRECT_FOLLOW_TIME = 0.9
local CLIMB_ALIGN_TIME = 0.15
local CLIMB_MIN_SURFACE_NORMAL_Z = -0.25
local CLIMB_MAX_SURFACE_NORMAL_Z = 0.65
local CLIMB_TARGET_FLOOR_TRACE_UP = 24
local CLIMB_TARGET_FLOOR_TRACE_DOWN = 120

function ENT:FaceTowardsSmoothly(targetPos)
    local currentAngles = self:GetAngles()
    local desiredAngles = (targetPos - self:GetPos()):Angle()
    local smoothedAngles = LerpAngle(FrameTime() * 5, currentAngles, desiredAngles)
    self:SetAngles(smoothedAngles)
end

function ENT:GetMovementObstacleFilter()
    local filter = {self}
    for _, ply in ipairs(player.GetAll()) do
        table.insert(filter, ply)
    end

    return filter
end

function ENT:TraceForwardMovementObstacle(distance)
    return util.TraceHull({
        start = self:GetPos(),
        endpos = self:GetPos() + self.loco:GetVelocity():GetNormalized() * (distance or 120),
        mins = Vector(-8, -8, 0),
        maxs = Vector(8, 8, 64),
        filter = self:GetMovementObstacleFilter(),
        mask = MASK_SOLID
    })
end

function ENT:FlingTracePhysicsProp(trace)
    local hitEnt = trace.Entity
    if IsValid(hitEnt) and self:IsPhysicsPropEntity(hitEnt) then
        self:FlingPhysicsObject(hitEnt)
    end
end

function ENT:ApplyForwardObstacleAvoidance(trace)
    local avoidanceVector = (trace.HitPos - self:GetPos()):GetNormalized()
    self.loco:SetVelocity(avoidanceVector * self.loco:GetDesiredSpeed())
end

-- Avoid Obstacles Function
function ENT:AvoidObstacles()
    local trace = self:TraceForwardMovementObstacle(120)
    if trace.Hit then
        self:FlingTracePhysicsProp(trace)
        self:ApplyForwardObstacleAvoidance(trace)
    end
end

-- Nudge Obstacles Function
function ENT:NudgeObstacles()
    local trace = self:TraceForwardMovementObstacle(120)
    if trace.Hit then
        self:FlingTracePhysicsProp(trace)
    end
end

function ENT:GetCloseObstacleHeights()
    return {18, 36, 72}
end

function ENT:GetCloseObstacleDirections()
    return {
        Vector(1, 0, 0), Vector(-1, 0, 0), Vector(0, 1, 0), Vector(0, -1, 0),
        Vector(1, 1, 0):GetNormalized(), Vector(1, -1, 0):GetNormalized(),
        Vector(-1, 1, 0):GetNormalized(), Vector(-1, -1, 0):GetNormalized()
    }
end

function ENT:TraceCloseObstacle(pos, dir, minDist, filter)
    return util.TraceHull({
        start = pos,
        endpos = pos + dir * minDist,
        mins = Vector(-8, -8, -8),
        maxs = Vector(8, 8, 8),
        filter = filter,
        mask = MASK_SOLID
    })
end

function ENT:GetCloseObstacleAvoidance(minDist, heights, directions, filter)
    local avoidanceVec = Vector(0, 0, 0)
    local hitCount = 0

    for _, h in ipairs(heights) do
        local pos = self:GetPos() + Vector(0, 0, h)
        for _, dir in ipairs(directions) do
            local trace = self:TraceCloseObstacle(pos, dir, minDist, filter)
            if trace.Hit then
                local dist = trace.Fraction * minDist
                if dist < minDist then
                    local away = -dir:GetNormalized()
                    avoidanceVec = avoidanceVec + away * (1 - trace.Fraction)
                    hitCount = hitCount + 1
                end
            end
        end
    end

    return avoidanceVec, hitCount
end

function ENT:ApplyCloseObstacleAvoidance(avoidanceVec, pushForce)
    avoidanceVec = avoidanceVec:GetNormalized() * pushForce
    self.loco:SetVelocity(self.loco:GetVelocity() + avoidanceVec)
end

-- Avoid Close Obstacles Function
function ENT:AvoidCloseObstacles()
    local minDist = 20
    local pushForce = 27
    local heights = self:GetCloseObstacleHeights()
    local directions = self:GetCloseObstacleDirections()
    local filter = self:GetMovementObstacleFilter()
    local avoidanceVec, hitCount = self:GetCloseObstacleAvoidance(minDist, heights, directions, filter)
    if hitCount > 0 then
        self:ApplyCloseObstacleAvoidance(avoidanceVec, pushForce)
    end
end

-- Handle Stuck Function
function ENT:HandleStuck()
    self.loco:ClearStuck()
end

function ENT:GetFlatDirectionToTarget(target)
    local delta = target:GetPos() - self:GetPos()
    delta.z = 0
    if delta:LengthSqr() <= 1 then
        return self:GetForward()
    end

    return delta:GetNormalized()
end

function ENT:GetHorizontalDistanceToTarget(target)
    local delta = target:GetPos() - self:GetPos()
    delta.z = 0
    return delta:Length()
end

function ENT:GetClimbTraceFilter(target)
    local filter = {self}
    for _, ply in ipairs(player.GetAll()) do
        table.insert(filter, ply)
    end
    if IsValid(target) and not target:IsPlayer() then
        table.insert(filter, target)
    end

    return filter
end

function ENT:TraceClimbObstacle(dir, target)
    local startPos = self:GetPos() + Vector(0, 0, 8)
    return util.TraceHull({
        start = startPos,
        endpos = startPos + dir * 34,
        mins = Vector(-10, -10, 0),
        maxs = Vector(10, 10, 28),
        filter = self:GetClimbTraceFilter(target),
        mask = MASK_SOLID
    })
end

function ENT:IsClimbObstacleTrace(trace)
    return trace.Hit and trace.HitNormal and
        trace.HitNormal.z >= CLIMB_MIN_SURFACE_NORMAL_Z and
        trace.HitNormal.z <= CLIMB_MAX_SURFACE_NORMAL_Z
end

function ENT:TraceClimbLandingGround(pos, target)
    return util.TraceLine({
        start = pos + Vector(0, 0, 16),
        endpos = pos - Vector(0, 0, 36),
        filter = self:GetClimbTraceFilter(target),
        mask = MASK_SOLID
    })
end

function ENT:TraceClimbTargetFloor(target)
    return util.TraceLine({
        start = target:GetPos() + Vector(0, 0, CLIMB_TARGET_FLOOR_TRACE_UP),
        endpos = target:GetPos() - Vector(0, 0, CLIMB_TARGET_FLOOR_TRACE_DOWN),
        filter = self:GetClimbTraceFilter(target),
        mask = MASK_SOLID
    })
end

function ENT:GetClimbTargetFloorZ(target)
    local trace = self:TraceClimbTargetFloor(target)
    if trace.Hit and trace.HitNormal and trace.HitNormal.z > 0.55 then
        return trace.HitPos.z
    end

    return nil
end

function ENT:IsClimbLandingGround(trace, pos)
    if not (trace.Hit and trace.HitNormal and trace.HitNormal.z > 0.55) then
        return false
    end

    return math.abs(trace.HitPos.z - (pos.z - CLIMB_LANDING_Z_OFFSET)) <= 6
end

function ENT:IsClimbSpaceClear(pos, target)
    local trace = util.TraceHull({
        start = pos,
        endpos = pos,
        mins = Vector(-16, -16, 0),
        maxs = Vector(16, 16, 72),
        filter = self:GetClimbTraceFilter(target),
        mask = MASK_SOLID
    })

    return not trace.StartSolid and not trace.Hit
end

function ENT:IsClimbLandingPos(pos, target)
    if not self:IsClimbSpaceClear(pos, target) then
        return false
    end

    local groundTrace = self:TraceClimbLandingGround(pos, target)
    return self:IsClimbLandingGround(groundTrace, pos)
end

function ENT:GetClimbLandingCandidates(target, floorZ, dir)
    local candidates = {}
    local basePos = self:GetPos()
    local landingZ = floorZ + CLIMB_LANDING_Z_OFFSET

    for _, distance in ipairs({24, 36, 48, 64, 80, 96}) do
        table.insert(candidates, Vector(basePos.x, basePos.y, landingZ) + dir * distance)
    end

    local targetPos = target:GetPos()
    for _, offset in ipairs({56, 44, 32, 20}) do
        table.insert(candidates, Vector(targetPos.x, targetPos.y, landingZ) - dir * offset)
    end

    return candidates
end

function ENT:TraceClimbPullPath(startPos, endPos, target)
    return util.TraceHull({
        start = startPos,
        endpos = endPos,
        mins = Vector(-14, -14, 0),
        maxs = Vector(14, 14, 70),
        filter = self:GetClimbTraceFilter(target),
        mask = MASK_SOLID
    })
end

function ENT:TraceClimbCeilingPath(liftPos, target)
    local startPos = self:GetPos()
    return util.TraceLine({
        start = startPos + Vector(0, 0, 64),
        endpos = Vector(startPos.x, startPos.y, liftPos.z + 64),
        filter = self:GetClimbTraceFilter(target),
        mask = MASK_SOLID
    })
end

function ENT:IsClimbCeilingPathClear(liftPos, target)
    local trace = self:TraceClimbCeilingPath(liftPos, target)
    return not trace.Hit
end

function ENT:FindClimbLiftStart(landingPos, dir, target)
    local basePos = self:GetPos()
    for _, backoff in ipairs({0, 8, 16}) do
        local liftPos = Vector(basePos.x, basePos.y, landingPos.z) - dir * backoff
        if self:IsClimbSpaceClear(liftPos, target) then
            local pullTrace = self:TraceClimbPullPath(liftPos, landingPos, target)
            if not pullTrace.Hit then
                return liftPos
            end
        end
    end

    return nil
end

function ENT:FindClimbLanding(target, floorZ, dir)
    for _, candidate in ipairs(self:GetClimbLandingCandidates(target, floorZ, dir)) do
        if self:IsClimbLandingPos(candidate, target) then
            local liftPos = self:FindClimbLiftStart(candidate, dir, target)
            if liftPos then
                return candidate, liftPos
            end
        end
    end

    return nil, nil
end

function ENT:CanStartClimbingToward(target, floorZ, dir)
    if not (SERVER and IsValid(target) and target:IsPlayer() and target:Alive()) then
        return false
    end
    if self:GetNWBool("IsInvisible") then
        return false
    end
    if CurTime() < (self.nextClimbAttemptTime or 0) then
        return false
    end

    local heightDelta = floorZ - self:GetPos().z
    if heightDelta < CLIMB_MIN_HEIGHT or heightDelta > CLIMB_MAX_HEIGHT then
        return false
    end
    if self:GetHorizontalDistanceToTarget(target) > CLIMB_TRIGGER_HORIZONTAL_DIST then
        return false
    end

    return self:IsClimbObstacleTrace(self:TraceClimbObstacle(dir, target))
end

function ENT:StartClimbingToward(target, debugConVar)
    local floorZ = self:GetClimbTargetFloorZ(target)
    if not floorZ then
        return false
    end

    local dir = self:GetFlatDirectionToTarget(target)
    if not self:CanStartClimbingToward(target, floorZ, dir) then
        return false
    end

    local landingPos, liftPos = self:FindClimbLanding(target, floorZ, dir)
    if not landingPos then
        self.nextClimbAttemptTime = CurTime() + CLIMB_RETRY_DELAY
        return false
    end
    if not self:IsClimbCeilingPathClear(liftPos, target) then
        self.nextClimbAttemptTime = CurTime() + CLIMB_RETRY_DELAY
        return false
    end

    local startPos = self:GetPos()
    local riseDistance = math.max(0, liftPos.z - startPos.z)
    local pullDistance = liftPos:Distance(landingPos)

    self.isClimbing = true
    self.climbState = {
        target = target,
        startPos = startPos,
        liftPos = liftPos,
        landingPos = landingPos,
        alignEndTime = CurTime() + CLIMB_ALIGN_TIME,
        riseDuration = math.Clamp(riseDistance / 110, 0.24, 0.55),
        pullDuration = math.Clamp(pullDistance / 115, 0.20, 0.55),
        debugConVar = debugConVar
    }

    self.current_speed = 0
    self.loco:SetDesiredSpeed(0)
    self.loco:SetVelocity(Vector(0, 0, 0))

    if debugConVar and GetConVarNumber(debugConVar) == 1 then
        print(string.format("[ShadowGuy %d Debug] Climbing short ledge toward player", self:EntIndex()))
    end

    return true
end

function ENT:ClearClimbState(delay)
    self.isClimbing = false
    self.climbState = nil
    self.nextClimbAttemptTime = CurTime() + (delay or CLIMB_RETRY_DELAY)
end

function ENT:FinishClimbing()
    if self.climbState then
        self:SetPos(self.climbState.landingPos)
    end

    self.climbDirectChaseUntil = CurTime() + CLIMB_DIRECT_FOLLOW_TIME
    self:ClearClimbState(1.2)
    self.loco:ClearStuck()
end

function ENT:GetSmoothClimbProgress(progress)
    progress = math.Clamp(progress, 0, 1)
    return progress * progress * (3 - 2 * progress)
end

function ENT:GetClimbInterpolatedPos(startPos, endPos, progress)
    progress = self:GetSmoothClimbProgress(progress)
    return Vector(
        Lerp(progress, startPos.x, endPos.x),
        Lerp(progress, startPos.y, endPos.y),
        Lerp(progress, startPos.z, endPos.z)
    )
end

function ENT:UpdateClimbMovement()
    local state = self.climbState
    if not state then
        self:ClearClimbState()
        return
    end

    local target = state.target
    if self:GetNWBool("IsInvisible") or not (IsValid(target) and target:Alive()) then
        self:ClearClimbState()
        return
    end

    self.current_speed = 0
    self.loco:SetDesiredSpeed(0)
    self.loco:SetVelocity(Vector(0, 0, 0))
    self:SetEyeTarget(target:GetPos())
    self:FaceTowardsSmoothly(target:GetPos())

    local now = CurTime()
    if now < state.alignEndTime then
        return
    end

    local elapsed = now - state.alignEndTime
    if elapsed < state.riseDuration then
        self:SetPos(self:GetClimbInterpolatedPos(state.startPos, state.liftPos, elapsed / state.riseDuration))
        return
    end

    local pullElapsed = elapsed - state.riseDuration
    if pullElapsed < state.pullDuration then
        self:SetPos(self:GetClimbInterpolatedPos(state.liftPos, state.landingPos, pullElapsed / state.pullDuration))
        return
    end

    self:FinishClimbing()
end

function ENT:TryUpdateClimb(target, debugConVar)
    if self.isClimbing then
        self:UpdateClimbMovement()
        return true
    end

    if self:StartClimbingToward(target, debugConVar) then
        self:UpdateClimbMovement()
        return true
    end

    return false
end

function ENT:ShouldUseDirectClimbFollow(target)
    if CurTime() > (self.climbDirectChaseUntil or 0) then
        return false
    end
    if not (IsValid(target) and target:IsPlayer() and target:Alive()) then
        return false
    end

    local floorZ = self:GetClimbTargetFloorZ(target)
    if not floorZ or math.abs(floorZ - self:GetPos().z) > 24 then
        return false
    end

    return self:GetHorizontalDistanceToTarget(target) <= 120
end

function ENT:UpdatePursuitPathMovement(path, currentTarget)
    if not path:IsValid() and self:ShouldUseDirectClimbFollow(currentTarget) then
        self.loco:Approach(currentTarget:GetPos(), 1)
        return
    end

    path:Chase(self, currentTarget)
end
