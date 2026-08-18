-- Clientside Utility Menu with Persistent Settings
if CLIENT then
    local SETTINGS_FILE = "shadowguy_settings.txt"

    local SPAWN_OPTIONS = {[0] = "Default", [1] = "Outdoor", [2] = "Indoor"}
    local SPAWN_CHOICES = {
        {"Default", 0},
        {"Outdoor", 1},
        {"Indoor", 2}
    }

    local DISTANCE_OPTIONS = {
        [0] = "Default",
        [1] = "Very Close",
        [2] = "Close",
        [3] = "Medium",
        [4] = "Large"
    }
    local DISTANCE_CHOICES = {
        {"Default", 0},
        {"Very Close", 1},
        {"Close", 2},
        {"Medium", 3},
        {"Large", 4}
    }
    local SNAP_SETTINGS_KEY = "snapPercentSliders"
    local SNAP_FINE_STEP = 0.01
    local SNAP_COARSE_STEP = 0.05
    local WEIGHT_TOTAL = 1
    local WEIGHT_EPSILON = 0.001
    local CONFIG_CODE_PREFIX = "ASGCFG"
    local CONFIG_CODE_VERSION = 1
    local WEIGHT_GROUPS = {
        stare_outcome = {
            "shadowguy_probability_chase",
            "shadowguy_probability_charge",
            "shadowguy_probability_teleport"
        },
        spawn_distance = {
            "shadowguy_spawn_prob_very_close",
            "shadowguy_spawn_prob_close",
            "shadowguy_spawn_prob_medium",
            "shadowguy_spawn_prob_large"
        },
        light_plan = {
            "shadowguy_light_toggle_all_chance",
            "shadowguy_light_toggle_three_chance",
            "shadowguy_light_toggle_one_chance"
        },
        prop_plan = {
            "shadowguy_physobj_fling_ten_chance",
            "shadowguy_physobj_fling_three_chance"
        }
    }
    local WEIGHT_GROUP_BY_CONVAR = {}

    for groupName, convars in pairs(WEIGHT_GROUPS) do
        for _, convar in ipairs(convars) do
            WEIGHT_GROUP_BY_CONVAR[convar] = groupName
        end
    end

    local SHAREABLE_CONFIG_CONVARS = {
        ["shadowguy_probability_charge"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_probability_teleport"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_probability_chase"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_respawn_min_time"] = {kind = "slider", min = 1, max = 60, decimals = 0},
        ["shadowguy_respawn_max_time"] = {kind = "slider", min = 1, max = 60, decimals = 0},
        ["shadowguy_light_toggle_all_chance"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_light_toggle_three_chance"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_light_toggle_one_chance"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_light_toggle_all_radius"] = {kind = "slider", min = 100, max = 2000, decimals = 0},
        ["shadowguy_light_toggle_three_radius"] = {kind = "slider", min = 100, max = 1000, decimals = 0},
        ["shadowguy_light_toggle_one_radius"] = {kind = "slider", min = 100, max = 500, decimals = 0},
        ["shadowguy_physobj_fling_ten_chance"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_physobj_fling_three_chance"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_fling_radius_three"] = {kind = "slider", min = 100, max = 1000, decimals = 0},
        ["shadowguy_fling_radius_ten"] = {kind = "slider", min = 100, max = 1000, decimals = 0},
        ["shadowguy_fling_force_multiplier"] = {kind = "slider", min = 1000, max = 10000, decimals = 0},
        ["shadowguy_fling_upward_force"] = {kind = "slider", min = 1000, max = 10000, decimals = 0},
        ["shadowguy_door_toggle_chance"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_cooldown_time"] = {kind = "slider", min = 10, max = 120, decimals = 0},
        ["shadowguy_max_respawn_attempts"] = {kind = "slider", min = 5, max = 50, decimals = 0},
        ["shadowguy_light_toggle_interval"] = {kind = "slider", min = 0, max = 10, decimals = 0},
        ["shadowguy_prop_fling_interval"] = {kind = "slider", min = 0, max = 10, decimals = 0},
        ["shadowguy_spawn_preference"] = {kind = "enum", min = 0, max = 2},
        ["shadowguy_spawn_prob_very_close"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_spawn_prob_close"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_spawn_prob_medium"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_spawn_prob_large"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_distance_preference"] = {kind = "enum", min = 0, max = 4},
        ["shadowguy_flicker_chance"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_creep_chance"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_ignore_npcs"] = {kind = "bool"},
        ["shadowguy_chase_max_multiplier_chance"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_chase_to_charge_chance"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_chase_to_charge_near"] = {kind = "slider", min = 0, max = 1, decimals = 2},
        ["shadowguy_speed_multiplier"] = {kind = "slider", min = 0, max = 2, decimals = 2}
    }

    local SHAREABLE_CONFIG_ORDER = {
        "shadowguy_probability_chase",
        "shadowguy_probability_charge",
        "shadowguy_probability_teleport",
        "shadowguy_creep_chance",
        "shadowguy_chase_max_multiplier_chance",
        "shadowguy_chase_to_charge_chance",
        "shadowguy_chase_to_charge_near",
        "shadowguy_speed_multiplier",
        "shadowguy_ignore_npcs",
        "shadowguy_spawn_preference",
        "shadowguy_distance_preference",
        "shadowguy_spawn_prob_very_close",
        "shadowguy_spawn_prob_close",
        "shadowguy_spawn_prob_medium",
        "shadowguy_spawn_prob_large",
        "shadowguy_respawn_min_time",
        "shadowguy_respawn_max_time",
        "shadowguy_max_respawn_attempts",
        "shadowguy_cooldown_time",
        "shadowguy_light_toggle_interval",
        "shadowguy_light_toggle_all_chance",
        "shadowguy_light_toggle_three_chance",
        "shadowguy_light_toggle_one_chance",
        "shadowguy_light_toggle_all_radius",
        "shadowguy_light_toggle_three_radius",
        "shadowguy_light_toggle_one_radius",
        "shadowguy_flicker_chance",
        "shadowguy_prop_fling_interval",
        "shadowguy_physobj_fling_ten_chance",
        "shadowguy_physobj_fling_three_chance",
        "shadowguy_fling_radius_three",
        "shadowguy_fling_radius_ten",
        "shadowguy_fling_force_multiplier",
        "shadowguy_fling_upward_force",
        "shadowguy_door_toggle_chance"
    }

    local SHAREABLE_CONFIG_ALIASES = {
        ["shadowguy_probability_chase"] = "pc",
        ["shadowguy_probability_charge"] = "pg",
        ["shadowguy_probability_teleport"] = "pt",
        ["shadowguy_creep_chance"] = "cc",
        ["shadowguy_chase_max_multiplier_chance"] = "cm",
        ["shadowguy_chase_to_charge_chance"] = "ct",
        ["shadowguy_chase_to_charge_near"] = "cn",
        ["shadowguy_speed_multiplier"] = "smul",
        ["shadowguy_ignore_npcs"] = "in",
        ["shadowguy_spawn_preference"] = "sp",
        ["shadowguy_distance_preference"] = "dp",
        ["shadowguy_spawn_prob_very_close"] = "svc",
        ["shadowguy_spawn_prob_close"] = "sc",
        ["shadowguy_spawn_prob_medium"] = "sm",
        ["shadowguy_spawn_prob_large"] = "sl",
        ["shadowguy_respawn_min_time"] = "rmin",
        ["shadowguy_respawn_max_time"] = "rmax",
        ["shadowguy_max_respawn_attempts"] = "ra",
        ["shadowguy_cooldown_time"] = "rc",
        ["shadowguy_light_toggle_interval"] = "li",
        ["shadowguy_light_toggle_all_chance"] = "la",
        ["shadowguy_light_toggle_three_chance"] = "lt",
        ["shadowguy_light_toggle_one_chance"] = "lo",
        ["shadowguy_light_toggle_all_radius"] = "lar",
        ["shadowguy_light_toggle_three_radius"] = "ltr",
        ["shadowguy_light_toggle_one_radius"] = "lor",
        ["shadowguy_flicker_chance"] = "lf",
        ["shadowguy_prop_fling_interval"] = "pi",
        ["shadowguy_physobj_fling_ten_chance"] = "p10",
        ["shadowguy_physobj_fling_three_chance"] = "p3",
        ["shadowguy_fling_radius_three"] = "pr3",
        ["shadowguy_fling_radius_ten"] = "pr10",
        ["shadowguy_fling_force_multiplier"] = "pf",
        ["shadowguy_fling_upward_force"] = "pu",
        ["shadowguy_door_toggle_chance"] = "dc"
    }
    local SHAREABLE_CONFIG_ALIAS_TO_CONVAR = {}

    for convar, alias in pairs(SHAREABLE_CONFIG_ALIASES) do
        SHAREABLE_CONFIG_ALIAS_TO_CONVAR[alias] = convar
    end

    local HOTKEY_SETTINGS_KEY = "keybinds"
    local HOTKEY_NONE = KEY_NONE or 0
    local HOTKEY_ACTIONS = {
        {id = "force_respawn", group = "Actions", label = "Force Respawn", command = "shadowguy_respawn", adminOnly = true},
        {id = "admin_cleanup", group = "Actions", label = "Admin Cleanup", command = "gmod_admin_cleanup", adminOnly = true},
        {id = "passive_mode", group = "Modes", label = "Switch To Passive Mode", command = "shadowguy_passive", adminOnly = true},
        {id = "default_mode", group = "Modes", label = "Switch To Default Mode", command = "shadowguy_default", adminOnly = true},
        {id = "aggressive_mode", group = "Modes", label = "Switch To Aggressive Mode", command = "shadowguy_aggressive", adminOnly = true},
        {id = "toggle_ignore_npcs", group = "Toggles", label = "Ignore NPC Targets", convar = "shadowguy_ignore_npcs", adminOnly = true},
        {id = "toggle_disable_triggers", group = "Toggles", label = "Disable Player Stare Triggers", convar = "shadowguy_disable_triggers", adminOnly = true},
        {id = "toggle_disable_sight", group = "Toggles", label = "Disable Shadow Guy Vision", convar = "shadowguy_disable_sight", adminOnly = true},
        {id = "toggle_disable_clues", group = "Toggles", label = "Disable Clue Spawning", convar = "shadowguy_disable_clues", adminOnly = true},
        {id = "toggle_disable_creep_slowdown", group = "Toggles", label = "Disable Close Creep Slowdown", convar = "shadowguy_disable_creep_slowdown", adminOnly = true},
        {id = "toggle_chase_debug", group = "Toggles", label = "Show Chase Metrics", convar = "shadowguy_chase_debug", adminOnly = true},
        {id = "toggle_creep_debug", group = "Toggles", label = "Show Creep Metrics", convar = "shadowguy_creep_debug", adminOnly = true},
        {id = "toggle_charge_debug", group = "Toggles", label = "Show Charge Metrics", convar = "shadowguy_charge_debug", adminOnly = true},
        {id = "toggle_nav_tracker", group = "Toggles", label = "Show Nav Route Tracker", convar = "shadowguy_nav_tracker_debug", adminOnly = true}
    }
    local MENU_COLORS = {
        categoryHeader = Color(73, 126, 181),
        categoryHeaderHover = Color(86, 143, 199),
        categoryBody = Color(246, 248, 251),
        categoryBorder = Color(205, 216, 229),
        categoryText = Color(255, 255, 255),
        groupText = Color(58, 101, 154),
        groupLine = Color(116, 173, 231),
        row = Color(248, 250, 253),
        rowHover = Color(243, 248, 254),
        rowBorder = Color(214, 224, 236),
        rowAccent = Color(108, 173, 238),
        text = Color(37, 45, 56),
        mutedText = Color(78, 88, 101),
        notice = Color(255, 249, 230),
        noticeBorder = Color(222, 188, 104),
        button = Color(238, 243, 249),
        buttonHover = Color(226, 236, 248),
        buttonDown = Color(214, 228, 244),
        buttonDisabled = Color(232, 235, 239),
        buttonBorder = Color(184, 199, 216),
        buttonText = Color(45, 54, 66),
        buttonTextDisabled = Color(138, 146, 156)
    }
    local MENU_LAYOUT = {
        sectionTopMargin = 4,
        sectionBottomMargin = 2,
        sectionHeight = 16,
        rowBottomMargin = 2,
        rowLabelMarginX = 5,
        rowLabelMarginTop = 2,
        rowLabelHeight = 14,
        sliderRowHeight = 42,
        sliderMarginX = 4,
        sliderBottomMargin = 2,
        compactRowHeight = 22,
        categoryBottomMargin = 4,
        categoryHeaderHeight = 22,
        categoryPadding = 3,
        buttonHeight = 22,
        keybindRowHeight = 36,
        keybindLabelHeight = 15,
        keybindControlBottomMargin = 4,
        clearButtonWidth = 52,
        noticeHeight = 22
    }

    -- Persistent settings table (saved to client-side data)
    local persistentSettings = {}
    local hotkeyActionsByButton = {}
    local hotkeyDownState = {}
    local RebuildHotkeyLookup

    local function LoadSettings()
        local json = file.Read(SETTINGS_FILE, "DATA")
        if json then
            local tbl = util.JSONToTable(json)
            if tbl then
                persistentSettings = tbl
                for k, v in pairs(persistentSettings) do
                    if GetConVar(k) then
                        RunConsoleCommand(k, tostring(v))
                    end
                end
            end
        end

        if RebuildHotkeyLookup then
            RebuildHotkeyLookup()
        end
    end

    local function SaveSettings()
        file.Write(SETTINGS_FILE, util.TableToJSON(persistentSettings))
    end

    local function GetPersistentBool(key, defaultValue)
        local value = persistentSettings[key]
        if value == nil then
            return defaultValue
        end

        local valueType = type(value)
        if valueType == "boolean" then
            return value
        end
        if valueType == "number" then
            return value ~= 0
        end
        if valueType == "string" then
            local normalized = string.lower(value)
            return normalized == "1" or normalized == "true" or normalized == "yes"
        end

        return defaultValue
    end

    local function SetPersistentBool(key, value)
        persistentSettings[key] = value and 1 or 0
        SaveSettings()
    end

    local function IsPercentSnapEnabled()
        return GetPersistentBool(SNAP_SETTINGS_KEY, true)
    end

    local function GetPercentSliderStep()
        return IsPercentSnapEnabled() and SNAP_COARSE_STEP or SNAP_FINE_STEP
    end

    local function GetKeybindSettings()
        if type(persistentSettings[HOTKEY_SETTINGS_KEY]) ~= "table" then
            persistentSettings[HOTKEY_SETTINGS_KEY] = {}
        end

        return persistentSettings[HOTKEY_SETTINGS_KEY]
    end

    local function GetStoredHotkey(actionId)
        local keybinds = GetKeybindSettings()
        return tonumber(keybinds[actionId]) or HOTKEY_NONE
    end

    RebuildHotkeyLookup = function()
        hotkeyActionsByButton = {}
        hotkeyDownState = {}

        local keybinds = GetKeybindSettings()
        for _, action in ipairs(HOTKEY_ACTIONS) do
            local button = tonumber(keybinds[action.id]) or HOTKEY_NONE
            if button > HOTKEY_NONE then
                hotkeyActionsByButton[button] = action
            end
        end
    end

    local function SetStoredHotkey(actionId, button)
        local keybinds = GetKeybindSettings()
        button = tonumber(button) or HOTKEY_NONE

        if button <= HOTKEY_NONE then
            keybinds[actionId] = nil
        else
            for boundActionId, boundButton in pairs(keybinds) do
                if boundActionId ~= actionId and tonumber(boundButton) == button then
                    keybinds[boundActionId] = nil
                end
            end

            keybinds[actionId] = button
        end

        SaveSettings()
        RebuildHotkeyLookup()
    end

    local function ClearStoredHotkeys()
        persistentSettings[HOTKEY_SETTINGS_KEY] = {}
        SaveSettings()
        RebuildHotkeyLookup()
    end

    local function CanRunHotkeyAction(action)
        if not action.adminOnly then
            return true
        end

        local ply = LocalPlayer()
        return IsValid(ply) and ply:IsAdmin()
    end

    local function ShowHotkeyNotification(message)
        if notification and notification.AddLegacy then
            notification.AddLegacy(message, NOTIFY_GENERIC, 2)
        end

        if surface and surface.PlaySound then
            surface.PlaySound("buttons/button15.wav")
        end
    end

    local function ToggleHotkeyConVar(convarName)
        local convar = GetConVar(convarName)
        if not convar then
            return nil
        end

        local nextValue = convar:GetBool() and 0 or 1
        RunConsoleCommand(convarName, tostring(nextValue))
        persistentSettings[convarName] = nextValue
        SaveSettings()
        return nextValue
    end

    local function RunHotkeyAction(action)
        if not (action and CanRunHotkeyAction(action)) then
            return
        end

        if action.command then
            RunConsoleCommand(action.command)
            ShowHotkeyNotification(action.label)
            return
        end

        if action.convar then
            local nextValue = ToggleHotkeyConVar(action.convar)
            if nextValue ~= nil then
                local stateLabel = nextValue == 1 and "On" or "Off"
                ShowHotkeyNotification(action.label .. ": " .. stateLabel)
            end
        end
    end

    local function ShouldIgnoreHotkeyInput()
        if gui.IsGameUIVisible and gui.IsGameUIVisible() then
            return true
        end

        if vgui.CursorVisible and vgui.CursorVisible() then
            return true
        end

        return IsValid(vgui.GetKeyboardFocus())
    end

    local function RememberCurrentHotkeyState()
        for button, _ in pairs(hotkeyActionsByButton) do
            hotkeyDownState[button] = input.IsButtonDown(button)
        end
    end

    local function PollHotkeys()
        if ShouldIgnoreHotkeyInput() then
            RememberCurrentHotkeyState()
            return
        end

        for button, action in pairs(hotkeyActionsByButton) do
            local isDown = input.IsButtonDown(button)
            if isDown and not hotkeyDownState[button] then
                RunHotkeyAction(action)
            end

            hotkeyDownState[button] = isDown
        end
    end

    local function PaintModernButton(button, w, h)
        local bgColor = MENU_COLORS.button
        local textColor = MENU_COLORS.buttonText

        if not button:IsEnabled() then
            bgColor = MENU_COLORS.buttonDisabled
            textColor = MENU_COLORS.buttonTextDisabled
        elseif (button.IsDown and button:IsDown()) or button.Depressed then
            bgColor = MENU_COLORS.buttonDown
        elseif button:IsHovered() then
            bgColor = MENU_COLORS.buttonHover
        end

        button:SetTextColor(textColor)
        draw.RoundedBox(4, 0, 0, w, h, bgColor)
        surface.SetDrawColor(MENU_COLORS.buttonBorder)
        surface.DrawOutlinedRect(0, 0, w, h)
    end

    local function StyleNumSlider(slider)
        if not IsValid(slider) then
            return
        end

        if slider.Slider and slider.Slider.SetNotches then
            slider.Slider:SetNotches(0)
        end

        if slider.Slider then
            slider.Slider.Paint = function(self, w, h)
                local centerY = math.floor(h / 2)
                local slideX = self.GetSlideX and self:GetSlideX() or 0
                local filledWidth = math.Clamp(math.floor(w * slideX), 0, w)

                surface.SetDrawColor(MENU_COLORS.buttonBorder)
                surface.DrawRect(0, centerY, w, 2)

                surface.SetDrawColor(MENU_COLORS.rowAccent)
                surface.DrawRect(0, centerY, filledWidth, 2)
            end

            if slider.Slider.Knob then
                slider.Slider.Knob.Paint = function(self, w, h)
                    local isHovered = self:IsHovered()
                    local knobColor = isHovered and MENU_COLORS.buttonHover or MENU_COLORS.button

                    draw.RoundedBox(3, 1, 1, w - 2, h - 2, knobColor)
                    surface.SetDrawColor(MENU_COLORS.buttonBorder)
                    surface.DrawOutlinedRect(1, 1, w - 2, h - 2)
                end
            end
        end
    end

    local function ShouldSnapPercentSlider(min, max, decimals)
        return min == 0 and (max == 1 or max == 2) and decimals == 2
    end

    local function SnapPercentValue(value, step, min, max)
        step = tonumber(step) or GetPercentSliderStep()
        if step <= 0 then
            step = SNAP_FINE_STEP
        end

        min = tonumber(min) or 0
        max = tonumber(max) or 1

        return math.Clamp(math.Round((tonumber(value) or min) / step) * step, min, max)
    end

    local function FormatPercentValue(value, step, min, max)
        return string.format("%.2f", SnapPercentValue(value, step, min, max))
    end

    local function GetCurrentWeightGroupValues(convars)
        local values = {}
        local hadInvalidValue = false

        for _, convar in ipairs(convars) do
            local rawValue = tonumber(GetConVarNumber(convar)) or 0
            local clampedValue = math.Clamp(rawValue, 0, 1)
            if math.abs(rawValue - clampedValue) > WEIGHT_EPSILON then
                hadInvalidValue = true
            end

            values[convar] = clampedValue
        end

        return values, hadInvalidValue
    end

    local function GetWeightGroupValues(convars, step)
        local values = {}

        for _, convar in ipairs(convars) do
            values[convar] = SnapPercentValue(GetConVarNumber(convar), step)
        end

        return values
    end

    local function GetWeightGroupTotal(convars, values)
        local total = 0

        for _, convar in ipairs(convars) do
            total = total + math.max(values[convar] or 0, 0)
        end

        return total
    end

    local function AllocateRemainingWeight(convars, remaining, currentValues, step)
        if #convars == 0 then
            return {}
        end

        step = tonumber(step) or GetPercentSliderStep()
        if step <= 0 then
            step = SNAP_FINE_STEP
        end

        remaining = math.Clamp(tonumber(remaining) or 0, 0, WEIGHT_TOTAL)
        local remainingSteps = math.max(math.Round(remaining / step), 0)
        local pieces = {}
        local usedSteps = 0
        local totalCurrent = 0

        for _, convar in ipairs(convars) do
            totalCurrent = totalCurrent + math.max(currentValues[convar] or 0, 0)
        end

        for index, convar in ipairs(convars) do
            local targetSteps
            if totalCurrent > 0 then
                targetSteps = ((currentValues[convar] or 0) / totalCurrent) * remainingSteps
            else
                targetSteps = remainingSteps / #convars
            end

            local steps = math.floor(targetSteps)
            usedSteps = usedSteps + steps
            table.insert(pieces, {
                convar = convar,
                index = index,
                remainder = targetSteps - steps,
                steps = steps
            })
        end

        table.sort(pieces, function(a, b)
            if a.remainder == b.remainder then
                return a.index < b.index
            end

            return a.remainder > b.remainder
        end)

        for i = 1, remainingSteps - usedSteps do
            pieces[i].steps = pieces[i].steps + 1
        end

        local values = {}
        for _, piece in ipairs(pieces) do
            values[piece.convar] = SnapPercentValue(piece.steps * step, step)
        end

        return values
    end

    local function ApplySliderConVar(context, convar, value, step)
        local formattedValue = FormatPercentValue(value, step)
        value = tonumber(formattedValue) or 0
        persistentSettings[convar] = value
        RunConsoleCommand(convar, formattedValue)

        local slider = context.slidersByConVar and context.slidersByConVar[convar]
        if IsValid(slider) and math.abs(slider:GetValue() - value) > 0.001 then
            slider:SetValue(value)
        end
    end

    local function NormalizeWeightGroup(context, groupName, changedConvar, changedValue)
        if not context.isAdmin then
            return
        end

        local convars = WEIGHT_GROUPS[groupName]
        if not convars then
            return
        end

        local step = GetPercentSliderStep()
        local otherConvars = {}
        for _, convar in ipairs(convars) do
            if convar ~= changedConvar then
                table.insert(otherConvars, convar)
            end
        end

        local values = GetWeightGroupValues(convars, step)
        values[changedConvar] = SnapPercentValue(changedValue, step)

        local remainingValues = AllocateRemainingWeight(otherConvars, WEIGHT_TOTAL - values[changedConvar], values, step)
        for convar, value in pairs(remainingValues) do
            values[convar] = value
        end

        context.normalizingWeights = true
        for _, convar in ipairs(convars) do
            ApplySliderConVar(context, convar, values[convar], step)
        end
        context.normalizingWeights = false
        SaveSettings()
    end

    local function NormalizeWeightGroupFromCurrent(context, groupName, forceSnap)
        if not context.isAdmin then
            return
        end

        local convars = WEIGHT_GROUPS[groupName]
        if not convars then
            return
        end

        local currentValues, hadInvalidValue = GetCurrentWeightGroupValues(convars)
        local currentTotal = GetWeightGroupTotal(convars, currentValues)
        if not forceSnap and not hadInvalidValue and math.abs(currentTotal - WEIGHT_TOTAL) <= WEIGHT_EPSILON then
            return
        end

        local step = forceSnap and GetPercentSliderStep() or SNAP_FINE_STEP
        local values = AllocateRemainingWeight(convars, WEIGHT_TOTAL, currentValues, step)

        context.normalizingWeights = true
        for _, convar in ipairs(convars) do
            ApplySliderConVar(context, convar, values[convar], step)
        end
        context.normalizingWeights = false
        SaveSettings()
    end

    local function NormalizeAllWeightGroups(context, forceSnap)
        if not context.isAdmin then
            return
        end

        for groupName, _ in pairs(WEIGHT_GROUPS) do
            NormalizeWeightGroupFromCurrent(context, groupName, forceSnap)
        end
    end

    local function PaintControlRow(panel, w, h)
        local isHovered = panel:IsHovered() or (panel.IsChildHovered and panel:IsChildHovered())
        local bgColor = isHovered and MENU_COLORS.rowHover or MENU_COLORS.row

        draw.RoundedBox(4, 0, 0, w, h, bgColor)
        surface.SetDrawColor(MENU_COLORS.rowBorder)
        surface.DrawOutlinedRect(0, 0, w, h)
    end

    local function AddSectionHeader(parent, text)
        local header = vgui.Create("DPanel", parent)
        header:Dock(TOP)
        header:DockMargin(0, MENU_LAYOUT.sectionTopMargin, 0, MENU_LAYOUT.sectionBottomMargin)
        header:SetTall(MENU_LAYOUT.sectionHeight)
        header:SetPaintBackground(false)
        header.Paint = function(self, w, h)
            surface.SetDrawColor(MENU_COLORS.groupLine)
            surface.DrawRect(0, h - 1, w, 1)
            draw.SimpleText(text, "DermaDefaultBold", 1, 0, MENU_COLORS.groupText, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        return header
    end

    local function CreateControlRow(parent, labelText, height)
        local row = vgui.Create("DPanel", parent)
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, MENU_LAYOUT.rowBottomMargin)
        row:SetTall(height)
        row:SetPaintBackground(false)
        row.Paint = PaintControlRow

        local label = vgui.Create("DLabel", row)
        label:Dock(TOP)
        label:DockMargin(MENU_LAYOUT.rowLabelMarginX, MENU_LAYOUT.rowLabelMarginTop, MENU_LAYOUT.rowLabelMarginX, 0)
        label:SetTall(MENU_LAYOUT.rowLabelHeight)
        label:SetText(labelText)
        label:SetTextColor(MENU_COLORS.text)
        label:SetFont("DermaDefaultBold")
        label:SetContentAlignment(4)

        return row, label
    end

    local function CreateCompactRow(parent)
        local row = vgui.Create("DPanel", parent)
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, MENU_LAYOUT.rowBottomMargin)
        row:SetTall(MENU_LAYOUT.compactRowHeight)
        row:SetPaintBackground(false)
        row.Paint = PaintControlRow
        return row
    end

    local function CreateCategory(parent, label, expanded)
        local category = vgui.Create("DCollapsibleCategory", parent)
        category:SetLabel("")
        category:SetExpanded(expanded)
        category:DockMargin(0, 0, 0, MENU_LAYOUT.categoryBottomMargin)
        parent:AddItem(category)

        if category.Header then
            category.Header:SetText("")
            category.Header:SetTall(MENU_LAYOUT.categoryHeaderHeight)
            category.Header.Paint = function(header, w, h)
                local bgColor = header:IsHovered() and MENU_COLORS.categoryHeaderHover or MENU_COLORS.categoryHeader
                local expandedSymbol = category.GetExpanded and category:GetExpanded() and "-" or "+"

                draw.RoundedBox(4, 0, 0, w, h, bgColor)
                draw.SimpleText(expandedSymbol, "DermaDefaultBold", 8, h / 2, MENU_COLORS.categoryText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText(label, "DermaDefaultBold", 18, h / 2, MENU_COLORS.categoryText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end

        local panel = vgui.Create("DPanel", category)
        panel:Dock(FILL)
        panel:DockPadding(MENU_LAYOUT.categoryPadding, MENU_LAYOUT.categoryPadding, MENU_LAYOUT.categoryPadding, MENU_LAYOUT.categoryPadding)
        panel:SetPaintBackground(false)
        panel.Paint = function(self, w, h)
            draw.RoundedBox(4, 0, 0, w, h, MENU_COLORS.categoryBody)
            surface.SetDrawColor(MENU_COLORS.categoryBorder)
            surface.DrawOutlinedRect(0, 0, w, h)
        end

        return category, panel
    end

    local function FinishCategory(category, panel)
        category:SetContents(panel)
    end

    local function FormatSliderText(value, decimals)
        value = tonumber(value) or 0

        if decimals <= 0 then
            return tostring(math.Round(value))
        end

        return string.format("%." .. decimals .. "f", value)
    end

    local function NormalizeSliderValue(value, min, max, decimals, snapPercent)
        value = tonumber(value)
        if value == nil then
            return nil
        end

        value = math.Clamp(value, min, max)
        if snapPercent then
            return SnapPercentValue(value, nil, min, max)
        end
        if decimals <= 0 then
            return math.Clamp(math.Round(value), min, max)
        end

        return math.Clamp(math.Round(value, decimals), min, max)
    end

    local function TrimText(text)
        return string.match(tostring(text or ""), "^%s*(.-)%s*$")
    end

    local function SanitizeShareableConfigValue(convar, rawValue)
        local spec = SHAREABLE_CONFIG_CONVARS[convar]
        if not spec then
            return nil
        end

        if spec.kind == "bool" then
            if type(rawValue) == "boolean" then
                return rawValue and 1 or 0
            end

            local numberValue = tonumber(rawValue)
            if numberValue ~= nil then
                return numberValue ~= 0 and 1 or 0
            end

            if type(rawValue) == "string" then
                local normalized = string.lower(rawValue)
                if normalized == "true" or normalized == "yes" or normalized == "on" then
                    return 1
                end
                if normalized == "false" or normalized == "no" or normalized == "off" then
                    return 0
                end
            end

            return nil
        end

        if spec.kind == "enum" then
            local numberValue = tonumber(rawValue)
            if numberValue == nil then
                return nil
            end

            return math.Clamp(math.Round(numberValue), spec.min, spec.max)
        end

        return NormalizeSliderValue(rawValue, spec.min, spec.max, spec.decimals or 0, false)
    end

    local function FormatShareableConfigValue(convar, value)
        local spec = SHAREABLE_CONFIG_CONVARS[convar]
        if not spec then
            return tostring(value)
        end

        if spec.kind == "bool" or spec.kind == "enum" then
            return tostring(math.Round(tonumber(value) or 0))
        end

        return FormatSliderText(value, spec.decimals or 0)
    end

    local function BuildShareableConfigCode()
        if not (util and util.Base64Encode and util.TableToJSON) then
            return nil, "Config export is unavailable in this Garry's Mod build."
        end

        local payload = {
            v = CONFIG_CODE_VERSION,
            c = {}
        }

        for _, convar in ipairs(SHAREABLE_CONFIG_ORDER) do
            if GetConVar(convar) then
                local spec = SHAREABLE_CONFIG_CONVARS[convar]
                local rawValue = spec.kind == "bool" and (GetConVar(convar):GetBool() and 1 or 0) or GetConVarNumber(convar)
                local sanitizedValue = SanitizeShareableConfigValue(convar, rawValue)
                if sanitizedValue ~= nil then
                    payload.c[SHAREABLE_CONFIG_ALIASES[convar] or convar] = sanitizedValue
                end
            end
        end

        local minRespawnTime = payload.c[SHAREABLE_CONFIG_ALIASES.shadowguy_respawn_min_time]
        local maxRespawnTime = payload.c[SHAREABLE_CONFIG_ALIASES.shadowguy_respawn_max_time]
        if minRespawnTime and maxRespawnTime and minRespawnTime > maxRespawnTime then
            payload.c[SHAREABLE_CONFIG_ALIASES.shadowguy_respawn_max_time] = minRespawnTime
        end

        local json = util.TableToJSON(payload)
        if not json then
            return nil, "Could not build the config text."
        end

        return CONFIG_CODE_PREFIX .. ":" .. CONFIG_CODE_VERSION .. ":" .. util.Base64Encode(json)
    end

    local function DecodeShareableConfigCode(rawText)
        if not (util and util.Base64Decode and util.JSONToTable) then
            return nil, "Config import is unavailable in this Garry's Mod build."
        end

        local compactText = string.gsub(TrimText(rawText), "%s", "")
        local versionText, encodedPayload = string.match(compactText, CONFIG_CODE_PREFIX .. ":(%d+):([%w%+%/%=]+)")
        if not versionText or not encodedPayload then
            return nil, "Paste a valid ASG config code."
        end

        local version = tonumber(versionText)
        if not version then
            return nil, "This config code has an invalid version."
        end
        if version > CONFIG_CODE_VERSION then
            return nil, "This config was made by a newer version of the addon."
        end

        local json = util.Base64Decode(encodedPayload)
        if not json or json == "" then
            return nil, "This config code could not be decoded."
        end

        local payload = util.JSONToTable(json)
        if type(payload) ~= "table" or (type(payload.c) ~= "table" and type(payload.values) ~= "table") then
            return nil, "This config code does not contain valid settings."
        end

        return payload
    end

    local function GetShareableConfigValues(payload)
        local rawValues = payload and (payload.c or payload.values)
        if type(rawValues) ~= "table" then
            return nil
        end

        local values = {}
        for key, value in pairs(rawValues) do
            values[SHAREABLE_CONFIG_ALIAS_TO_CONVAR[key] or key] = value
        end

        return values
    end

    local function IsPartialSliderText(text)
        return text == "" or text == "-" or text == "." or text == "-."
    end

    local function SetSliderConVarValue(context, convar, value, decimals)
        value = NormalizeSliderValue(value, SHAREABLE_CONFIG_CONVARS[convar].min, SHAREABLE_CONFIG_CONVARS[convar].max, decimals, false)
        if value == nil then
            return
        end

        persistentSettings[convar] = value
        RunConsoleCommand(convar, FormatSliderText(value, decimals))

        local slider = context.slidersByConVar and context.slidersByConVar[convar]
        if IsValid(slider) and math.abs(slider:GetValue() - value) > 0.0001 then
            context.refreshingSliders = true
            slider:SetValue(value)
            context.refreshingSliders = false
        end
    end

    local function NormalizeRespawnTimeBounds(context, changedConvar, changedValue)
        if not context.isAdmin then
            return
        end

        local minConvar = "shadowguy_respawn_min_time"
        local maxConvar = "shadowguy_respawn_max_time"
        if changedConvar ~= minConvar and changedConvar ~= maxConvar and changedConvar ~= nil then
            return
        end

        local minTime = NormalizeSliderValue(GetConVarNumber(minConvar), 1, 60, 0, false) or 1
        local maxTime = NormalizeSliderValue(GetConVarNumber(maxConvar), 1, 60, 0, false) or minTime

        if changedConvar == minConvar then
            minTime = NormalizeSliderValue(changedValue, 1, 60, 0, false) or minTime
        elseif changedConvar == maxConvar then
            maxTime = NormalizeSliderValue(changedValue, 1, 60, 0, false) or maxTime
        end

        if minTime <= maxTime then
            return
        end

        if changedConvar == maxConvar then
            SetSliderConVarValue(context, minConvar, maxTime, 0)
        else
            SetSliderConVarValue(context, maxConvar, minTime, 0)
        end
    end

    local function AddLabeledSlider(context, parent, labelText, convar, min, max, decimals)
        local row = CreateControlRow(parent, labelText, MENU_LAYOUT.sliderRowHeight)
        local snapPercent = ShouldSnapPercentSlider(min, max, decimals)

        local slider = vgui.Create("DNumSlider", row)
        slider:Dock(FILL)
        slider:DockMargin(MENU_LAYOUT.sliderMarginX, 0, MENU_LAYOUT.sliderMarginX, MENU_LAYOUT.sliderBottomMargin)
        slider:SetText("")
        slider:SetMin(min)
        slider:SetMax(max)
        slider:SetDecimals(decimals)
        slider:SetConVar(convar)
        slider:SetDark(true)
        slider:SetEnabled(context.isAdmin)
        if slider.Label then slider.Label:SetVisible(false) end
        if slider.TextArea then slider.TextArea:SetWide(44) end
        if slider.Scratch then slider.Scratch:SetWide(44) end
        StyleNumSlider(slider)

        local updatingTextArea = false
        local function SetSliderTextAreaValue(value)
            if not IsValid(slider.TextArea) then
                return
            end

            local text = FormatSliderText(value, decimals)
            updatingTextArea = true
            slider.TextArea:SetText(text)
            if slider.TextArea.SetCaretPos then
                slider.TextArea:SetCaretPos(string.len(text))
            end
            updatingTextArea = false
        end

        local function CommitTextAreaValue(textArea, forceFormat)
            if updatingTextArea then
                return
            end

            local text = textArea:GetText()
            if IsPartialSliderText(text) then
                if forceFormat then
                    SetSliderTextAreaValue(slider:GetValue())
                end
                return
            end

            local typedValue = tonumber(text)
            local normalizedValue = NormalizeSliderValue(typedValue, min, max, decimals, snapPercent)
            if normalizedValue == nil then
                if forceFormat then
                    SetSliderTextAreaValue(slider:GetValue())
                end
                return
            end

            if math.abs(slider:GetValue() - normalizedValue) > 0.0001 then
                slider:SetValue(normalizedValue)
            end

            local shouldRewriteText = forceFormat or math.abs((typedValue or 0) - normalizedValue) > 0.0001
            if shouldRewriteText then
                SetSliderTextAreaValue(normalizedValue)
            end
        end

        if slider.TextArea then
            slider.TextArea.OnChange = function(textArea)
                CommitTextAreaValue(textArea, false)
            end
            slider.TextArea.OnEnter = function(textArea)
                CommitTextAreaValue(textArea, true)
            end
            slider.TextArea.OnLoseFocus = function(textArea)
                CommitTextAreaValue(textArea, true)
            end
            slider.TextArea.UpdateConvarValue = function(textArea)
                CommitTextAreaValue(textArea, true)
            end
        end

        local initialValue = NormalizeSliderValue(GetConVarNumber(convar), min, max, decimals, false) or min
        if math.abs((tonumber(GetConVarNumber(convar)) or initialValue) - initialValue) > 0.0001 then
            RunConsoleCommand(convar, FormatSliderText(initialValue, decimals))
        end

        slider:SetValue(initialValue)
        slider.OnValueChanged = function(self, val)
            if context.refreshingSliders or context.normalizingWeights then
                return
            end

            if snapPercent then
                local snapped = SnapPercentValue(val, nil, min, max)
                if math.abs(snapped - val) > 0.001 then
                    context.refreshingSliders = true
                    self:SetValue(snapped)
                    context.refreshingSliders = false
                end

                val = snapped
            end

            if context.isAdmin then
                local weightGroup = WEIGHT_GROUP_BY_CONVAR[convar]
                if weightGroup then
                    NormalizeWeightGroup(context, weightGroup, convar, val)
                    return
                end

                persistentSettings[convar] = val
                NormalizeRespawnTimeBounds(context, convar, val)
                SaveSettings()
            end
        end
        cvars.AddChangeCallback(convar, function(name, old, new)
            local cleanedValue = NormalizeSliderValue(new, min, max, decimals, false) or min
            local rawValue = tonumber(new)
            if rawValue == nil or math.abs(rawValue - cleanedValue) > 0.0001 then
                RunConsoleCommand(convar, FormatSliderText(cleanedValue, decimals))
                return
            end

            context.refreshingSliders = true
            slider:SetValue(cleanedValue)
            context.refreshingSliders = false
            if context.isAdmin then
                persistentSettings[convar] = cleanedValue
                NormalizeRespawnTimeBounds(context, convar, cleanedValue)
                SaveSettings()
            end
        end, "ShadowGuy_" .. convar .. "_callback")
        table.insert(context.sliders, {slider = slider, convar = convar})
        context.slidersByConVar[convar] = slider
    end

    local function AddButton(parent, text, isAdmin, onClick)
        local button = vgui.Create("DButton", parent)
        button:Dock(TOP)
        button:DockMargin(0, 0, 0, MENU_LAYOUT.rowBottomMargin)
        button:SetTall(MENU_LAYOUT.buttonHeight)
        button:SetText(text)
        button:SetFont("DermaDefaultBold")
        button:SetEnabled(isAdmin)
        button.Paint = PaintModernButton
        button.DoClick = onClick
        return button
    end

    local function AddPersistentCheckBox(context, parent, text, convar)
        local row = CreateCompactRow(parent)
        local checkBox = vgui.Create("DCheckBoxLabel", row)
        checkBox:Dock(FILL)
        checkBox:DockMargin(MENU_LAYOUT.rowLabelMarginX, 0, MENU_LAYOUT.rowLabelMarginX, 0)
        checkBox:SetText(text)
        checkBox:SetConVar(convar)
        checkBox:SetDark(true)
        checkBox:SetEnabled(context.isAdmin)
        if checkBox.Label then
            checkBox.Label:SetTextColor(MENU_COLORS.text)
            checkBox.Label:SetFont("DermaDefaultBold")
        end
        checkBox.OnChange = function(self, val)
            persistentSettings[convar] = val and 1 or 0
            SaveSettings()
        end
        return checkBox
    end

    local function AddSettingsCheckBox(context, parent, text, settingsKey, defaultValue, tooltip, onChange)
        local row = CreateCompactRow(parent)
        local checkBox = vgui.Create("DCheckBoxLabel", row)
        checkBox:Dock(FILL)
        checkBox:DockMargin(MENU_LAYOUT.rowLabelMarginX, 0, MENU_LAYOUT.rowLabelMarginX, 0)
        checkBox:SetText(text)
        checkBox:SetDark(true)
        checkBox:SetEnabled(context.isAdmin)
        checkBox:SetValue(GetPersistentBool(settingsKey, defaultValue) and 1 or 0)
        if tooltip then
            checkBox:SetTooltip(tooltip)
        end
        if checkBox.Label then
            checkBox.Label:SetTextColor(MENU_COLORS.text)
            checkBox.Label:SetFont("DermaDefaultBold")
        end
        checkBox.OnChange = function(self, val)
            SetPersistentBool(settingsKey, val)
            if onChange then
                onChange(val)
            end
        end
        return checkBox
    end

    local function RefreshKeybindBinders(context)
        context.refreshingKeybinds = true
        for _, entry in ipairs(context.keybinders) do
            if IsValid(entry.binder) then
                entry.binder:SetSelectedNumber(GetStoredHotkey(entry.actionId))
            end
        end
        context.refreshingKeybinds = false
    end

    local function AddHotkeyBinder(context, parent, action)
        local row = vgui.Create("DPanel", parent)
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, MENU_LAYOUT.rowBottomMargin)
        row:SetTall(MENU_LAYOUT.keybindRowHeight)
        row:SetPaintBackground(false)
        row.Paint = function(self, w, h)
            local isHovered = self:IsHovered() or (self.IsChildHovered and self:IsChildHovered())
            local rowColor = isHovered and MENU_COLORS.rowHover or MENU_COLORS.row
            draw.RoundedBox(4, 0, 0, w, h, rowColor)
            surface.SetDrawColor(MENU_COLORS.rowAccent)
            surface.DrawRect(0, 0, 3, h)
            surface.SetDrawColor(MENU_COLORS.rowBorder)
            surface.DrawOutlinedRect(0, 0, w, h)
        end

        local label = vgui.Create("DLabel", row)
        label:Dock(TOP)
        label:SetTall(MENU_LAYOUT.keybindLabelHeight)
        label:DockMargin(MENU_LAYOUT.rowLabelMarginX, 1, MENU_LAYOUT.rowLabelMarginX, 0)
        label:SetText(action.label)
        label:SetTextColor(MENU_COLORS.text)
        label:SetFont("DermaDefaultBold")
        label:SetContentAlignment(4)

        local controls = vgui.Create("DPanel", row)
        controls:Dock(FILL)
        controls:DockMargin(MENU_LAYOUT.rowLabelMarginX, 0, MENU_LAYOUT.rowLabelMarginX, MENU_LAYOUT.keybindControlBottomMargin)
        controls:SetPaintBackground(false)

        local clearButton = vgui.Create("DButton", controls)
        clearButton:Dock(RIGHT)
        clearButton:DockMargin(4, 0, 0, 0)
        clearButton:SetWide(MENU_LAYOUT.clearButtonWidth)
        clearButton:SetText("Clear")
        clearButton:SetEnabled(context.isAdmin)
        clearButton.Paint = PaintModernButton

        local binder = vgui.Create("DBinder", controls)
        binder:Dock(FILL)
        binder:SetEnabled(context.isAdmin)
        binder:SetFont("DermaDefaultBold")
        binder:SetSelectedNumber(GetStoredHotkey(action.id))
        binder.Paint = PaintModernButton
        binder.OnChange = function(self, button)
            if context.refreshingKeybinds then
                return
            end

            SetStoredHotkey(action.id, button)
            RefreshKeybindBinders(context)
        end

        clearButton.DoClick = function()
            SetStoredHotkey(action.id, HOTKEY_NONE)
            RefreshKeybindBinders(context)
        end

        table.insert(context.keybinders, {binder = binder, actionId = action.id})
    end

    local function ChooseComboOption(combo, convar, options)
        local value = GetConVar(convar):GetInt()
        if options[value] then
            combo:ChooseOption(options[value])
        end
    end

    local function AddPersistentCombo(context, parent, label, convar, choices, options, callbackName)
        local row = CreateControlRow(parent, label, MENU_LAYOUT.sliderRowHeight)
        local combo = vgui.Create("DComboBox", row)
        combo:Dock(FILL)
        combo:DockMargin(MENU_LAYOUT.rowLabelMarginX, 0, MENU_LAYOUT.rowLabelMarginX, MENU_LAYOUT.sliderBottomMargin)
        combo:SetEnabled(context.isAdmin)
        combo:SetFont("DermaDefaultBold")
        combo.Paint = PaintModernButton
        if combo.SetSortItems then
            combo:SetSortItems(false)
        end
        for _, choice in ipairs(choices) do
            combo:AddChoice(choice[1], choice[2])
        end
        ChooseComboOption(combo, convar, options)
        combo.OnSelect = function(self, index, text, data)
            RunConsoleCommand(convar, tostring(data))
            persistentSettings[convar] = data
            SaveSettings()
        end
        cvars.AddChangeCallback(convar, function(name, old, new)
            local value = tonumber(new)
            if options[value] then
                combo:ChooseOption(options[value])
            end
        end, callbackName)

        return combo
    end

    local function RefreshSliders(context)
        context.refreshingSliders = true
        for _, entry in ipairs(context.sliders) do
            if IsValid(entry.slider) then
                entry.slider:SetValue(GetConVarNumber(entry.convar))
            end
        end
        context.refreshingSliders = false
    end

    local function RefreshPreferenceCombos(context)
        if IsValid(context.comboSpawnPref) then
            ChooseComboOption(context.comboSpawnPref, "shadowguy_spawn_preference", SPAWN_OPTIONS)
        end
        if IsValid(context.comboDistancePref) then
            ChooseComboOption(context.comboDistancePref, "shadowguy_distance_preference", DISTANCE_OPTIONS)
        end
    end

    local function RefreshControlsAfterDelay(context, refreshCombos)
        timer.Simple(0.1, function()
            RefreshSliders(context)
            if refreshCombos then
                RefreshPreferenceCombos(context)
            end
        end)
    end

    local function ApplyShareableConfig(context, payload)
        if not context.isAdmin then
            return 0, 0, "Admin access required."
        end

        local accepted = 0
        local ignored = 0
        local values = GetShareableConfigValues(payload)
        if type(values) ~= "table" then
            return 0, 0, "This config does not contain settings."
        end

        local seenConvars = {}
        for _, convar in ipairs(SHAREABLE_CONFIG_ORDER) do
            local rawValue = values[convar]
            seenConvars[convar] = true

            if rawValue ~= nil then
                local sanitizedValue = SanitizeShareableConfigValue(convar, rawValue)
                if sanitizedValue ~= nil and GetConVar(convar) then
                    RunConsoleCommand(convar, FormatShareableConfigValue(convar, sanitizedValue))
                    persistentSettings[convar] = sanitizedValue
                    accepted = accepted + 1
                else
                    ignored = ignored + 1
                end
            end
        end

        for convar, _ in pairs(values) do
            if not seenConvars[convar] then
                ignored = ignored + 1
            end
        end

        if accepted == 0 then
            return accepted, ignored, "No valid shareable settings were found."
        end

        SaveSettings()
        NormalizeRespawnTimeBounds(context, nil, nil)
        NormalizeAllWeightGroups(context, false)
        RefreshControlsAfterDelay(context, true)
        return accepted, ignored
    end

    local function OpenExportConfigDialog(context)
        local code, errorMessage = BuildShareableConfigCode()
        if not code then
            Derma_Message(errorMessage or "Could not export the current config.", "Export Failed", "OK")
            return
        end

        if SetClipboardText then
            SetClipboardText(code)
        end

        Derma_StringRequest(
            "Export Shadow Guy Config",
            "Copy this code to share the current gameplay tuning.",
            code,
            function(text)
                if SetClipboardText then
                    SetClipboardText(text)
                    ShowHotkeyNotification("Config code copied")
                end
            end,
            nil,
            "Copy",
            "Close"
        )
    end

    local function OpenImportConfigDialog(context)
        Derma_StringRequest(
            "Import Shadow Guy Config",
            "Paste an ASG config code. Keybinds and personal menu options are not imported.",
            "",
            function(text)
                local payload, decodeError = DecodeShareableConfigCode(text)
                if not payload then
                    Derma_Message(decodeError or "Could not read that config code.", "Import Failed", "OK")
                    return
                end

                local accepted, ignored, applyError = ApplyShareableConfig(context, payload)
                if accepted <= 0 then
                    Derma_Message(applyError or "No settings were imported.", "Import Failed", "OK")
                    return
                end

                local message = "Imported " .. accepted .. " settings."
                if ignored > 0 then
                    message = message .. " Ignored " .. ignored .. " unknown or invalid settings."
                end

                ShowHotkeyNotification("Imported Shadow Guy config")
                Derma_Message(message, "Import Complete", "OK")
            end,
            nil,
            "Import",
            "Cancel"
        )
    end

    local function RandomizeRangeValue(range)
        if range.decimals == 0 then
            return math.random(range.min, range.max)
        end

        local value = math.Rand(range.min, range.max)
        if ShouldSnapPercentSlider(range.min, range.max, range.decimals) then
            return SnapPercentValue(value, nil, range.min, range.max)
        end

        return math.Round(value, range.decimals)
    end

    local function RandomizeShareableConfigValue(spec)
        if not spec then
            return nil
        end

        if spec.kind == "enum" then
            return math.random(spec.min, spec.max)
        end

        if spec.kind == "slider" then
            return RandomizeRangeValue(spec)
        end

        return nil
    end

    local function ApplyRandomizedConfigValue(convar, value)
        if value == nil or not GetConVar(convar) then
            return
        end

        local formattedValue = FormatShareableConfigValue(convar, value)
        RunConsoleCommand(convar, formattedValue)
        persistentSettings[convar] = value
    end

    local function BuildRandomizedConfigValues()
        local randomizedValues = {}
        local minRespawnTime = math.random(1, 60)
        local maxRespawnTime = math.random(minRespawnTime, 60)

        for _, convar in ipairs(SHAREABLE_CONFIG_ORDER) do
            local spec = SHAREABLE_CONFIG_CONVARS[convar]
            local value

            if spec and spec.kind ~= "bool" then
                if convar == "shadowguy_respawn_min_time" then
                    value = minRespawnTime
                elseif convar == "shadowguy_respawn_max_time" then
                    value = maxRespawnTime
                else
                    value = RandomizeShareableConfigValue(spec)
                end

                if value ~= nil then
                    randomizedValues[convar] = value
                end
            end
        end

        local step = GetPercentSliderStep()
        for _, convars in pairs(WEIGHT_GROUPS) do
            local seedValues = {}
            for _, convar in ipairs(convars) do
                seedValues[convar] = randomizedValues[convar] or RandomizeShareableConfigValue(SHAREABLE_CONFIG_CONVARS[convar]) or 0
            end

            local normalizedValues = AllocateRemainingWeight(convars, WEIGHT_TOTAL, seedValues, step)
            for convar, value in pairs(normalizedValues) do
                randomizedValues[convar] = value
            end
        end

        return randomizedValues
    end

    local function RandomizeSettings(context)
        local randomizedValues = BuildRandomizedConfigValues()

        for _, convar in ipairs(SHAREABLE_CONFIG_ORDER) do
            ApplyRandomizedConfigValue(convar, randomizedValues[convar])
        end

        SaveSettings()
        RefreshControlsAfterDelay(context, true)
        ShowHotkeyNotification("Randomized Shadow Guy tuning")
    end

    local function ResetSettings(context)
        RunConsoleCommand("shadowguy_reset_defaults")
        persistentSettings = {}
        SaveSettings()
        RebuildHotkeyLookup()
        RefreshKeybindBinders(context)
        RefreshControlsAfterDelay(context, true)
    end

    local function AddResetConfirmation(context)
        Derma_Query("Are you sure you want to reset all Shadow Guy settings to default?", "Confirm Reset",
            "Yes", function()
                ResetSettings(context)
            end,
            "No", function() end
        )
    end

    local function AddAdminNotice(panel, isAdmin)
        if not isAdmin then
            local notice = vgui.Create("DPanel", panel)
            notice:Dock(TOP)
            notice:DockMargin(0, 0, 0, MENU_LAYOUT.categoryBottomMargin)
            notice:SetTall(MENU_LAYOUT.noticeHeight)
            notice:SetPaintBackground(false)
            notice.Paint = function(self, w, h)
                draw.RoundedBox(4, 0, 0, w, h, MENU_COLORS.notice)
                surface.SetDrawColor(MENU_COLORS.noticeBorder)
                surface.DrawOutlinedRect(0, 0, w, h)
                draw.SimpleText("Admin access required", "DermaDefaultBold", 8, h / 2, MENU_COLORS.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
    end

    local function BuildQuickControlsSection(context, panel)
        local category, quickPanel = CreateCategory(panel, "Quick Controls", true)
        AddSectionHeader(quickPanel, "Mode Presets")
        AddButton(quickPanel, "Set Passive Mode", context.isAdmin, function()
            RunConsoleCommand("shadowguy_passive")
            RefreshControlsAfterDelay(context, true)
        end)
        AddButton(quickPanel, "Set Default Mode", context.isAdmin, function()
            RunConsoleCommand("shadowguy_default")
            RefreshControlsAfterDelay(context, true)
        end)
        AddButton(quickPanel, "Set Aggressive Mode", context.isAdmin, function()
            RunConsoleCommand("shadowguy_aggressive")
            RefreshControlsAfterDelay(context, true)
        end)

        AddSectionHeader(quickPanel, "Testing Actions")
        AddButton(quickPanel, "Force Respawn", context.isAdmin, function()
            RunConsoleCommand("shadowguy_respawn")
        end)
        AddButton(quickPanel, "Run Admin Cleanup", context.isAdmin, function()
            RunConsoleCommand("gmod_admin_cleanup")
        end)

        AddSectionHeader(quickPanel, "Tuning Feel")
        AddSettingsCheckBox(
            context,
            quickPanel,
            "Use 5% Snap For Percent Sliders",
            SNAP_SETTINGS_KEY,
            true,
            nil,
            function()
                NormalizeAllWeightGroups(context, false)
                RefreshControlsAfterDelay(context, false)
            end
        )

        AddSectionHeader(quickPanel, "Share Configs")
        AddButton(quickPanel, "Export Current Config", context.isAdmin, function()
            OpenExportConfigDialog(context)
        end)
        AddButton(quickPanel, "Import Config Code", context.isAdmin, function()
            OpenImportConfigDialog(context)
        end)

        AddSectionHeader(quickPanel, "Bulk Tuning")
        AddButton(quickPanel, "Randomize Tuning", context.isAdmin, function()
            RandomizeSettings(context)
        end)
        AddButton(quickPanel, "Reset All Settings", context.isAdmin, function()
            AddResetConfirmation(context)
        end)
        FinishCategory(category, quickPanel)
    end

    local function BuildBehaviorSection(context, panel)
        local category, behaviorPanel = CreateCategory(panel, "Behavior", false)
        AddSectionHeader(behaviorPanel, "Spawn Behavior")
        AddLabeledSlider(context, behaviorPanel, "Creep Behavior Chance", "shadowguy_creep_chance", 0, 1, 2)

        AddSectionHeader(behaviorPanel, "Stare Outcome Weights")
        AddLabeledSlider(context, behaviorPanel, "Chase Outcome Weight", "shadowguy_probability_chase", 0, 1, 2)
        AddLabeledSlider(context, behaviorPanel, "Charge Outcome Weight", "shadowguy_probability_charge", 0, 1, 2)
        AddLabeledSlider(context, behaviorPanel, "Teleport Outcome Weight", "shadowguy_probability_teleport", 0, 1, 2)

        AddSectionHeader(behaviorPanel, "Chase & Charge Chances")
        AddLabeledSlider(context, behaviorPanel, "Chase Speed Boost Chance", "shadowguy_chase_max_multiplier_chance", 0, 1, 2)
        AddLabeledSlider(context, behaviorPanel, "Chase Into Charge Chance", "shadowguy_chase_to_charge_chance", 0, 1, 2)
        AddLabeledSlider(context, behaviorPanel, "Close Chase Into Charge Chance", "shadowguy_chase_to_charge_near", 0, 1, 2)
        AddLabeledSlider(context, behaviorPanel, "Chase/Charge Speed Multiplier", "shadowguy_speed_multiplier", 0, 2, 2)

        AddSectionHeader(behaviorPanel, "Targeting")
        AddPersistentCheckBox(context, behaviorPanel, "Ignore NPC Targets", "shadowguy_ignore_npcs")
        FinishCategory(category, behaviorPanel)
    end

    local function BuildSpawnSection(context, panel)
        local category, spawnPanel = CreateCategory(panel, "Spawn & Respawn", false)
        AddSectionHeader(spawnPanel, "Spawn Preferences")
        context.comboSpawnPref = AddPersistentCombo(context, spawnPanel, "Preferred Spawn Area", "shadowguy_spawn_preference", SPAWN_CHOICES, SPAWN_OPTIONS, "ShadowGuy_spawn_preference_callback")
        context.comboDistancePref = AddPersistentCombo(context, spawnPanel, "Preferred Spawn Distance", "shadowguy_distance_preference", DISTANCE_CHOICES, DISTANCE_OPTIONS, "ShadowGuy_distance_preference_callback")

        AddSectionHeader(spawnPanel, "Spawn Distance Weights")
        AddLabeledSlider(context, spawnPanel, "Very Close Spawn Weight", "shadowguy_spawn_prob_very_close", 0, 1, 2)
        AddLabeledSlider(context, spawnPanel, "Close Spawn Weight", "shadowguy_spawn_prob_close", 0, 1, 2)
        AddLabeledSlider(context, spawnPanel, "Medium Spawn Weight", "shadowguy_spawn_prob_medium", 0, 1, 2)
        AddLabeledSlider(context, spawnPanel, "Large Spawn Weight", "shadowguy_spawn_prob_large", 0, 1, 2)

        AddSectionHeader(spawnPanel, "Respawn Rules")
        AddLabeledSlider(context, spawnPanel, "Minimum Respawn Time", "shadowguy_respawn_min_time", 1, 60, 0)
        AddLabeledSlider(context, spawnPanel, "Maximum Respawn Time", "shadowguy_respawn_max_time", 1, 60, 0)
        AddLabeledSlider(context, spawnPanel, "Maximum Failed Respawns", "shadowguy_max_respawn_attempts", 5, 50, 0)
        AddLabeledSlider(context, spawnPanel, "Failed Respawn Cooldown", "shadowguy_cooldown_time", 10, 120, 0)
        FinishCategory(category, spawnPanel)
    end

    local function BuildWorldEventsSection(context, panel)
        local category, eventsPanel = CreateCategory(panel, "World Events", false)
        AddSectionHeader(eventsPanel, "Lights")
        AddLabeledSlider(context, eventsPanel, "Light Event Interval", "shadowguy_light_toggle_interval", 0, 10, 0)
        AddLabeledSlider(context, eventsPanel, "All Lights Toggle Weight", "shadowguy_light_toggle_all_chance", 0, 1, 2)
        AddLabeledSlider(context, eventsPanel, "All Lights Toggle Radius", "shadowguy_light_toggle_all_radius", 100, 2000, 0)
        AddLabeledSlider(context, eventsPanel, "Three Lights Toggle Weight", "shadowguy_light_toggle_three_chance", 0, 1, 2)
        AddLabeledSlider(context, eventsPanel, "Three Lights Toggle Radius", "shadowguy_light_toggle_three_radius", 100, 1000, 0)
        AddLabeledSlider(context, eventsPanel, "Single Light Toggle Weight", "shadowguy_light_toggle_one_chance", 0, 1, 2)
        AddLabeledSlider(context, eventsPanel, "Single Light Toggle Radius", "shadowguy_light_toggle_one_radius", 100, 500, 0)
        AddLabeledSlider(context, eventsPanel, "Stare Light Flicker Chance", "shadowguy_flicker_chance", 0, 1, 2)

        AddSectionHeader(eventsPanel, "Props")
        AddLabeledSlider(context, eventsPanel, "Prop Fling Interval", "shadowguy_prop_fling_interval", 0, 10, 0)
        AddLabeledSlider(context, eventsPanel, "Fling Ten Props Weight", "shadowguy_physobj_fling_ten_chance", 0, 1, 2)
        AddLabeledSlider(context, eventsPanel, "Fling Three Props Weight", "shadowguy_physobj_fling_three_chance", 0, 1, 2)
        AddLabeledSlider(context, eventsPanel, "Three Prop Fling Radius", "shadowguy_fling_radius_three", 100, 1000, 0)
        AddLabeledSlider(context, eventsPanel, "Ten Prop Fling Radius", "shadowguy_fling_radius_ten", 100, 1000, 0)
        AddLabeledSlider(context, eventsPanel, "Prop Fling Force", "shadowguy_fling_force_multiplier", 1000, 10000, 0)
        AddLabeledSlider(context, eventsPanel, "Prop Fling Upward Force", "shadowguy_fling_upward_force", 1000, 10000, 0)

        AddSectionHeader(eventsPanel, "Doors")
        AddLabeledSlider(context, eventsPanel, "Door Toggle Chance", "shadowguy_door_toggle_chance", 0, 1, 2)
        FinishCategory(category, eventsPanel)
    end

    local function BuildDebugSection(context, panel)
        local category, debugPanel = CreateCategory(panel, "Debug & Testing", false)
        AddSectionHeader(debugPanel, "Testing Overrides")
        AddPersistentCheckBox(context, debugPanel, "Disable Player Stare Triggers", "shadowguy_disable_triggers")
        AddPersistentCheckBox(context, debugPanel, "Disable Shadow Guy Vision", "shadowguy_disable_sight")
        AddPersistentCheckBox(context, debugPanel, "Disable Clue Spawning", "shadowguy_disable_clues")
        AddPersistentCheckBox(context, debugPanel, "Disable Close Creep Slowdown", "shadowguy_disable_creep_slowdown")

        AddSectionHeader(debugPanel, "Metrics & Overlays")
        AddPersistentCheckBox(context, debugPanel, "Show Chase Metrics", "shadowguy_chase_debug")
        AddPersistentCheckBox(context, debugPanel, "Show Creep Metrics", "shadowguy_creep_debug")
        AddPersistentCheckBox(context, debugPanel, "Show Charge Metrics", "shadowguy_charge_debug")
        AddPersistentCheckBox(context, debugPanel, "Show Nav Route Tracker", "shadowguy_nav_tracker_debug")
        FinishCategory(category, debugPanel)
    end

    local function BuildKeybindSection(context, panel)
        local category, keybindPanel = CreateCategory(panel, "Keybinds", false)

        local currentGroup
        for _, action in ipairs(HOTKEY_ACTIONS) do
            if action.group ~= currentGroup then
                currentGroup = action.group
                AddSectionHeader(keybindPanel, currentGroup)
            end

            AddHotkeyBinder(context, keybindPanel, action)
        end

        local clearAllButton = AddButton(keybindPanel, "Clear All Keybinds", context.isAdmin, function()
            ClearStoredHotkeys()
            RefreshKeybindBinders(context)
        end)
        clearAllButton:DockMargin(0, 2, 0, 0)
        clearAllButton:SetTall(MENU_LAYOUT.buttonHeight)
        clearAllButton:SetFont("DermaDefaultBold")
        clearAllButton.Paint = PaintModernButton
        FinishCategory(category, keybindPanel)
    end

    local function BuildSettingsPanel(panel)
        panel:ClearControls()
        local context = {
            isAdmin = LocalPlayer():IsAdmin(),
            sliders = {},
            slidersByConVar = {},
            keybinders = {},
            comboSpawnPref = nil,
            comboDistancePref = nil
        }

        AddAdminNotice(panel, context.isAdmin)
        BuildQuickControlsSection(context, panel)
        BuildKeybindSection(context, panel)
        BuildBehaviorSection(context, panel)
        BuildSpawnSection(context, panel)
        BuildWorldEventsSection(context, panel)
        BuildDebugSection(context, panel)
        NormalizeAllWeightGroups(context)
    end

    -- Load settings on start
    hook.Add("InitPostEntity", "ShadowGuy_LoadSettings", LoadSettings)
    hook.Add("Think", "ShadowGuy_Keybinds", PollHotkeys)
    hook.Add("PopulateToolMenu", "ShadowGuyUtilityMenu", function()
        spawnmenu.AddToolMenuOption("Utilities", "Shadow Guy Settings", "ShadowGuySettings", "Customize Shadow Guy", "", "", BuildSettingsPanel)
    end)
end
