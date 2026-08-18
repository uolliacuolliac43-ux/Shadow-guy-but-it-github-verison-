local MIN_XY = -16384
local MAX_XY = 16384
local MIN_Z = -16384
local MAX_Z = 16384
local SETPOS_MIN_Z = -16000
local SETPOS_MAX_Z = 16000

local function GetNonNegativeConVarNumber(convarName)
    return math.max(tonumber(GetConVarNumber(convarName)) or 0, 0)
end

-- Spawn Distance Categories
function ENT:GetSpawnDistanceCategories()
    return {
        { name = "very_close", min = 135, max = 200, weight = GetNonNegativeConVarNumber("shadowguy_spawn_prob_very_close") },
        { name = "close", min = 200, max = 450, weight = GetNonNegativeConVarNumber("shadowguy_spawn_prob_close") },
        { name = "medium", min = 450, max = 800, weight = GetNonNegativeConVarNumber("shadowguy_spawn_prob_medium") },
        { name = "large", min = 800, max = 1250, weight = GetNonNegativeConVarNumber("shadowguy_spawn_prob_large") }
    }
end

function ENT:GetDefaultSpawnDistance()
    return GetConVarNumber("shadowguy_spawn_min_distance"), GetConVarNumber("shadowguy_spawn_max_distance"), "default"
end

function ENT:GetForcedSpawnDistanceCategory(categories)
    local distancePref = GetConVar("shadowguy_distance_preference"):GetInt()
    if distancePref >= 1 and distancePref <= 4 then
        return categories[distancePref]
    end

    return nil
end

function ENT:GetAvailableSpawnDistanceCategories(categories, excludedCategories)
    local availableCategories = {}
    local cumulative = 0

    for _, category in ipairs(categories) do
        if not excludedCategories or not excludedCategories[category.name] then
            table.insert(availableCategories, category)
            cumulative = cumulative + category.weight
        end
    end

    return availableCategories, cumulative
end

function ENT:GetNormalizedSpawnDistanceCategories(categories, cumulative)
    local normalizedCategories = {}

    for _, category in ipairs(categories) do
        local normalizedProb = category.weight / cumulative
        table.insert(normalizedCategories, { category = category, normalizedProb = normalizedProb })
    end

    return normalizedCategories
end

function ENT:SelectSpawnDistanceCategory(normalizedCategories)
    local rand = math.random()
    local cumulativeProb = 0

    for _, entry in ipairs(normalizedCategories) do
        cumulativeProb = cumulativeProb + entry.normalizedProb
        if rand <= cumulativeProb then
            return entry.category
        end
    end

    return nil
end

function ENT:ChooseSpawnDistance(excludedCategories)
    local spawnDistanceCategories = self:GetSpawnDistanceCategories()
    local forcedCategory = self:GetForcedSpawnDistanceCategory(spawnDistanceCategories)
    if forcedCategory then
        return forcedCategory.min, forcedCategory.max, forcedCategory.name
    end

    local availableCategories, cumulative = self:GetAvailableSpawnDistanceCategories(spawnDistanceCategories, excludedCategories)
    if cumulative <= 0 then
        return self:GetDefaultSpawnDistance()
    end

    local normalizedCategories = self:GetNormalizedSpawnDistanceCategories(availableCategories, cumulative)
    local selectedCategory = self:SelectSpawnDistanceCategory(normalizedCategories)
    if selectedCategory then
        return selectedCategory.min, selectedCategory.max, selectedCategory.name
    end

    return self:GetDefaultSpawnDistance()
end

-- Outdoor Detection
local function TraceOutdoorSky(pos)
    return util.TraceLine({
        start = pos + Vector(0, 0, 50),
        endpos = pos + Vector(0, 0, 16384),
        mask = MASK_SOLID
    })
end

function IsPositionOutdoors(pos)
    local tr = TraceOutdoorSky(pos)
    return not tr.Hit or tr.HitSky
end

function ENT:IsEntityOutdoors(ent)
    local pos = ent:GetPos() + Vector(0, 0, 50)
    return IsPositionOutdoors(pos)
end

-- Clamp Position Function
function ENT:ClampPosition(pos)
    return Vector(
        math.Clamp(pos.x, MIN_XY, MAX_XY),
        math.Clamp(pos.y, MIN_XY, MAX_XY),
        math.Clamp(pos.z, MIN_Z, MAX_Z)
    )
end

-- Utility function to validate position
function ENT:IsValidPosition(pos)
    return pos.z >= MIN_Z and pos.z <= MAX_Z
end

function ENT:IsSafeSetPosHeight(pos)
    return pos.z >= SETPOS_MIN_Z and pos.z <= SETPOS_MAX_Z
end

-- Override SetPos to include clamping
function ENT:SetPos(pos)
    pos = self:ClampPosition(pos)
    if not self:IsSafeSetPosHeight(pos) then
        return
    end
    self.BaseClass.SetPos(self, pos)
end
