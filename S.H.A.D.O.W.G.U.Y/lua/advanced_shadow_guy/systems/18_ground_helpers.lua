local TRACE_DEPTH = 16384
local PLAYER_FLOOR_TRACE_HEIGHT = 100
local GROUND_TRACE_HEIGHT = 50
local PLAYER_FLOOR_MIN_NORMAL_Z = 0.5
local GROUND_MIN_NORMAL_Z = 0.3
local MIN_GROUND_Z = -16384
local MAX_GROUND_Z = 16384
local GROUND_POSITION_OFFSET = 1

function ENT:TracePlayerFloor(player)
    return util.TraceLine({
        start = player:GetPos() + Vector(0, 0, PLAYER_FLOOR_TRACE_HEIGHT),
        endpos = player:GetPos() - Vector(0, 0, TRACE_DEPTH),
        filter = player,
        mask = MASK_SOLID_BRUSHONLY
    })
end

function ENT:IsValidPlayerFloorTrace(trace)
    return trace.Hit and trace.HitNormal.z > PLAYER_FLOOR_MIN_NORMAL_Z
end

-- Get Player Floor Z Function
function ENT:GetPlayerFloorZ(player)
    local trace = self:TracePlayerFloor(player)
    if self:IsValidPlayerFloorTrace(trace) then
        return trace.HitPos.z
    end

    return nil
end

function ENT:TraceGroundPosition(pos)
    return util.TraceLine({
        start = pos + Vector(0, 0, GROUND_TRACE_HEIGHT),
        endpos = pos - Vector(0, 0, TRACE_DEPTH),
        mask = MASK_SOLID_BRUSHONLY
    })
end

function ENT:IsGroundZInWorldBounds(groundZ)
    return groundZ > MIN_GROUND_Z and groundZ < MAX_GROUND_Z
end

function ENT:IsWalkableGroundTrace(trace)
    return trace.Hit and not trace.StartSolid and self:IsGroundZInWorldBounds(trace.HitPos.z) and trace.HitNormal and trace.HitNormal.z > GROUND_MIN_NORMAL_Z
end

function ENT:BuildGroundPosition(trace)
    return Vector(trace.HitPos.x, trace.HitPos.y, trace.HitPos.z + GROUND_POSITION_OFFSET)
end

-- Get Ground Position Function
function ENT:GetGroundPos(pos)
    local trace = self:TraceGroundPosition(pos)
    if self:IsWalkableGroundTrace(trace) then
        return self:BuildGroundPosition(trace)
    end

    return nil
end
