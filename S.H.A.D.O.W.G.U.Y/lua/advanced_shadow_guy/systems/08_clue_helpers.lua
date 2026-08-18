local CLUE_FRESHNESS_SECONDS = 15

local function SortCluesNewestFirst(clues)
    table.sort(clues, function(a, b) return a.time > b.time end)
end

local function IsFreshClue(clue)
    return CurTime() - clue.time < CLUE_FRESHNESS_SECONDS
end

function ENT:GetBestClue()
    if #self.clues == 0 then return nil end

    SortCluesNewestFirst(self.clues)

    local newestClue = self.clues[1]
    if IsFreshClue(newestClue) then
        return newestClue
    end

    return nil
end

function ENT:RemoveClue(clue)
    for i, c in ipairs(self.clues) do
        if c == clue then
            table.remove(self.clues, i)
            break
        end
    end
end
