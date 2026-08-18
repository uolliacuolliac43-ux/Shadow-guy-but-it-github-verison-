-- Draw Function
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

local SHADOW_GUY_MATERIAL = Material("entities/npc_shadow_guy.png", "smooth")
local SPRITE_WIDTH = 96
local SPRITE_HEIGHT = 96
local SPRITE_COLOR = Color(255, 255, 255, 255)
local DEFAULT_MAX_PITCH = math.rad(30)
local CLOSE_MAX_PITCH = math.rad(10)
local CLOSE_PITCH_DISTANCE = 70
local WATER_SCAN_HEIGHT = 100
local WATER_SCAN_STEP = 5

function ENT:ShouldDrawShadowGuySprite()
    return not self:GetNWBool("IsInvisible")
end

function ENT:EnsureSpriteOffset()
    if not self.spriteOffset then
        self.spriteOffset = Vector(0, 0, 40)
    end
end

function ENT:GetSpriteDrawPosition()
    self:EnsureSpriteOffset()
    local basePos = self:GetPos()
    return basePos, basePos + self.spriteOffset
end

function ENT:GetMaxSpritePitch(dist)
    if dist < CLOSE_PITCH_DISTANCE then
        return CLOSE_MAX_PITCH
    end

    return DEFAULT_MAX_PITCH
end

function ENT:GetAdjustedSpriteNormal(pos)
    local eyeDelta = EyePos() - pos
    local normal = eyeDelta:GetNormalized()
    local dist = eyeDelta:Length()
    local xyNormal = Vector(normal.x, normal.y, 0):GetNormalized()
    local originalPitch = math.asin(normal.z)
    local maxPitch = self:GetMaxSpritePitch(dist)
    local clampedPitch = math.Clamp(originalPitch, -maxPitch, maxPitch)
    local cosClamped = math.cos(clampedPitch)
    local sinClamped = math.sin(clampedPitch)

    return Vector(
        xyNormal.x * cosClamped,
        xyNormal.y * cosClamped,
        sinClamped
    )
end

function ENT:IsBasePositionInWater(basePos)
    return util.PointContents(basePos) == CONTENTS_WATER
end

function ENT:FindWaterSurfaceZ(basePos)
    local surfaceZ = basePos.z
    for z = basePos.z, basePos.z + WATER_SCAN_HEIGHT, WATER_SCAN_STEP do
        if util.PointContents(Vector(basePos.x, basePos.y, z)) ~= CONTENTS_WATER then
            surfaceZ = z - WATER_SCAN_STEP
            break
        end
    end

    return surfaceZ
end

function ENT:BeginWaterClipIfNeeded(basePos)
    if not self:IsBasePositionInWater(basePos) then
        return false
    end

    local surfaceZ = self:FindWaterSurfaceZ(basePos)
    render.EnableClipping(true)
    render.PushCustomClipPlane(Vector(0, 0, 1), surfaceZ)
    return true
end

function ENT:EndWaterClipIfNeeded(isClipping)
    if isClipping then
        render.PopCustomClipPlane()
        render.EnableClipping(false)
    end
end

function ENT:DrawShadowGuySprite(pos, adjustedNormal)
    render.SetMaterial(SHADOW_GUY_MATERIAL)
    render.DrawQuadEasy(pos, adjustedNormal, SPRITE_WIDTH, SPRITE_HEIGHT, SPRITE_COLOR, 180)
    render.DrawQuadEasy(pos, -adjustedNormal, SPRITE_WIDTH, SPRITE_HEIGHT, SPRITE_COLOR, 0)
end

function ENT:Draw()
    if not self:ShouldDrawShadowGuySprite() then return end

    local basePos, pos = self:GetSpriteDrawPosition()
    local adjustedNormal = self:GetAdjustedSpriteNormal(pos)
    local isClipping = self:BeginWaterClipIfNeeded(basePos)
    self:DrawShadowGuySprite(pos, adjustedNormal)
    self:EndWaterClipIfNeeded(isClipping)
end

local NAV_TRACKER_CONVAR = "shadowguy_nav_tracker_debug"
local NAV_TRACKER_NET_MESSAGE = "ShadowGuyNavTrackerDebug"
local NAV_TRACKER_UPDATE_INTERVAL = 0.05
local NAV_TRACKER_MAX_POINTS = 255
local NAV_TRACKER_GOAL_TOLERANCE = 10
local NAV_TRACKER_MIN_POINT_DIST_SQR = 4
local NAV_TRACKER_HEIGHT_OFFSET = Vector(0, 0, 8)

if SERVER then
    util.AddNetworkString(NAV_TRACKER_NET_MESSAGE)

    local nextNavTrackerUpdate = 0

    local function IsNavTrackerEnabled()
        return GetConVarNumber(NAV_TRACKER_CONVAR) == 1
    end

    local function GetClosestShadowGuy(pos)
        local closestNpc = nil
        local closestDist = math.huge

        for _, npc in ipairs(ents.FindByClass("npc_shadow_guy")) do
            if IsValid(npc) then
                local dist = npc:GetPos():DistToSqr(pos)
                if dist < closestDist then
                    closestNpc = npc
                    closestDist = dist
                end
            end
        end

        return closestNpc
    end

    local function AddTrackerPoint(points, pos)
        if #points == 0 or points[#points]:DistToSqr(pos) > NAV_TRACKER_MIN_POINT_DIST_SQR then
            table.insert(points, pos)
        end
    end

    local function LimitTrackerPoints(points)
        if #points <= NAV_TRACKER_MAX_POINTS then
            return points
        end

        local limited = {points[1]}
        local step = (#points - 2) / (NAV_TRACKER_MAX_POINTS - 2)

        for index = 2, NAV_TRACKER_MAX_POINTS - 1 do
            local sourceIndex = math.floor(2 + ((index - 2) * step))
            table.insert(limited, points[sourceIndex])
        end

        table.insert(limited, points[#points])
        return limited
    end

    local function ReverseTrackerPoints(points)
        local reversed = {}

        for index = #points, 1, -1 do
            table.insert(reversed, points[index])
        end

        return reversed
    end

    local function BuildDirectTrackerPoints(ply, npc)
        return {
            ply:GetPos() + NAV_TRACKER_HEIGHT_OFFSET,
            npc:GetPos() + NAV_TRACKER_HEIGHT_OFFSET
        }
    end

    local function BuildPathFollowerTrackerPoints(ply, npc)
        local path = Path("Follow")
        path:SetGoalTolerance(NAV_TRACKER_GOAL_TOLERANCE)

        local reachedGoal = path:Compute(npc, ply:GetPos())
        if not path:IsValid() then
            return nil
        end

        local points = {}
        AddTrackerPoint(points, npc:GetPos() + NAV_TRACKER_HEIGHT_OFFSET)

        for _, segment in ipairs(path:GetAllSegments() or {}) do
            if segment.pos then
                AddTrackerPoint(points, segment.pos + NAV_TRACKER_HEIGHT_OFFSET)
            end
        end

        if reachedGoal then
            AddTrackerPoint(points, ply:GetPos() + NAV_TRACKER_HEIGHT_OFFSET)
        elseif path.GetEnd then
            local endPos = path:GetEnd()
            if endPos then
                AddTrackerPoint(points, endPos + NAV_TRACKER_HEIGHT_OFFSET)
            end
        end

        local reversed = ReverseTrackerPoints(points)
        if #reversed < 2 then
            return nil
        end

        return reversed
    end

    local function BuildTrackerPoints(ply, npc)
        local points = BuildPathFollowerTrackerPoints(ply, npc) or BuildDirectTrackerPoints(ply, npc)
        return LimitTrackerPoints(points)
    end

    local function SendTrackerPoints(ply, points)
        net.Start(NAV_TRACKER_NET_MESSAGE)
        net.WriteUInt(#points, 8)

        for _, point in ipairs(points) do
            net.WriteVector(point)
        end

        net.Send(ply)
    end

    hook.Add("Think", "ShadowGuyNavTrackerDebug", function()
        if CurTime() < nextNavTrackerUpdate then return end

        nextNavTrackerUpdate = CurTime() + NAV_TRACKER_UPDATE_INTERVAL
        if not IsNavTrackerEnabled() then return end

        for _, ply in ipairs(player.GetAll()) do
            if not ply:Alive() then
                SendTrackerPoints(ply, {})
            else
                local npc = GetClosestShadowGuy(ply:GetPos())
                if not IsValid(npc) then
                    SendTrackerPoints(ply, {})
                else
                    SendTrackerPoints(ply, BuildTrackerPoints(ply, npc))
                end
            end
        end
    end)
end

if CLIENT then
    local NAV_TRACKER_COLOR = Color(0, 95, 255, 255)
    local NAV_TRACKER_OCCLUDED_COLOR = Color(0, 95, 255, 220)
    local NAV_TRACKER_NODE_COLOR = Color(0, 120, 255, 255)
    local NAV_TRACKER_OCCLUDED_NODE_COLOR = Color(0, 120, 255, 170)
    local NAV_TRACKER_BEAM_WIDTH = 5
    local NAV_TRACKER_NODE_SIZE = 7
    local NAV_TRACKER_OCCLUDED_NODE_SIZE = 3
    local NAV_TRACKER_STALE_TIME = 1.0
    local navTrackerPoints = {}
    local lastNavTrackerUpdate = 0

    net.Receive(NAV_TRACKER_NET_MESSAGE, function()
        navTrackerPoints = {}
        local pointCount = net.ReadUInt(8)

        for index = 1, pointCount do
            navTrackerPoints[index] = net.ReadVector()
        end

        lastNavTrackerUpdate = CurTime()
    end)

    local function IsNavTrackerEnabled()
        local convar = GetConVar(NAV_TRACKER_CONVAR)
        return convar and convar:GetBool()
    end

    local function DrawNavTrackerSegment(startPos, endPos)
        render.DrawLine(startPos, endPos, NAV_TRACKER_OCCLUDED_COLOR, false)
        render.SetColorMaterial()
        render.DrawBeam(startPos, endPos, NAV_TRACKER_BEAM_WIDTH, 0, 1, NAV_TRACKER_COLOR)
    end

    local function DrawNavTrackerNode(pos)
        render.SetColorMaterial()
        cam.IgnoreZ(true)
        render.DrawSphere(pos, NAV_TRACKER_OCCLUDED_NODE_SIZE, 8, 8, NAV_TRACKER_OCCLUDED_NODE_COLOR)
        cam.IgnoreZ(false)
        render.DrawSphere(pos, NAV_TRACKER_NODE_SIZE, 12, 12, NAV_TRACKER_NODE_COLOR)
    end

    local function DrawNavTrackerPath()
        if #navTrackerPoints < 2 then return end

        for index = 1, #navTrackerPoints - 1 do
            DrawNavTrackerSegment(navTrackerPoints[index], navTrackerPoints[index + 1])
        end

        for _, point in ipairs(navTrackerPoints) do
            DrawNavTrackerNode(point)
        end
    end

    hook.Add("PostDrawTranslucentRenderables", "ShadowGuyNavTrackerDebug", function(_, drawingSkybox)
        if drawingSkybox then return end

        if not IsNavTrackerEnabled() then
            navTrackerPoints = {}
            return
        end

        if CurTime() - lastNavTrackerUpdate > NAV_TRACKER_STALE_TIME then
            return
        end

        DrawNavTrackerPath()
    end)
end
