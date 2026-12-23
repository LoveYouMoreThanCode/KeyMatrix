local _, KM = ...
local L = KM.L

local function IsInCombat()
    return InCombatLockdown and InCombatLockdown()
end

local function GetPresetLayoutCount()
    if EditModePresetLayoutManager and EditModePresetLayoutManager.GetCopyOfPresetLayouts then
        local ok, presets = pcall(EditModePresetLayoutManager.GetCopyOfPresetLayouts, EditModePresetLayoutManager)
        if ok and type(presets) == "table" and #presets > 0 then
            return #presets
        end
    end
    return 2
end

local function UpsertSystemSetting(settingsList, settingEnum, value)
    if not settingEnum or value == nil then
        return
    end
    for _, entry in ipairs(settingsList) do
        if entry.setting == settingEnum then
            entry.value = value
            return
        end
    end
    table.insert(settingsList, {
        setting = settingEnum,
        value = value,
    })
end

local function GetSystemSettingValue(settingsList, settingEnum)
    if not settingsList or not settingEnum then
        return nil
    end
    for _, entry in ipairs(settingsList) do
        if entry.setting == settingEnum then
            return entry.value
        end
    end
    return nil
end

local function FindOrCreateActionBarSystem(systems, systemEnum, systemIndex)
    for _, sys in ipairs(systems) do
        if sys.system == systemEnum and sys.systemIndex == systemIndex then
            sys.settings = sys.settings or {}
            return sys
        end
    end
    local created = {
        system = systemEnum,
        systemIndex = systemIndex,
        isInDefaultPosition = false,
        settings = {},
        anchorInfo = {
            point = "BOTTOM",
            relativeTo = "UIParent",
            relativePoint = "BOTTOM",
            offsetX = 0,
            offsetY = 44,
        },
    }
    table.insert(systems, created)
    return created
end

local function MeasureActionBarRowHeight()
    local btn = _G and _G["ActionButton1"]
    if btn and btn.GetHeight then
        local h = btn:GetHeight()
        if type(h) == "number" and h >= 20 and h <= 120 then
            local scale = 1
            local parent = btn.GetParent and btn:GetParent()
            if parent and parent.GetScale then
                local s = parent:GetScale()
                if type(s) == "number" and s > 0.3 and s < 3 then
                    scale = s
                end
            end
            return math.floor(h * scale + 0.5)
        end
    end
    return 45
end

function KM:EnableActionBars()
    local enabled = 0
    if Settings and Settings.GetSetting then
        for row = 2, 4 do
            local key = self.BARS[row].proxySetting
            local setting = key and Settings.GetSetting(key)
            if setting and setting.SetValue then
                pcall(setting.SetValue, setting, true)
                enabled = enabled + 1
            end
        end
    end
    if enabled == 0 and SetActionBarToggles then
        pcall(SetActionBarToggles, 1, 1, 1, 0)
        enabled = 3
    end
    return enabled
end

function KM:ApplyLayout()
    if IsInCombat() then
        return false, L.ERR_IN_COMBAT_LAYOUT
    end
    if not self.db then
        self:InitDB()
    end

    self:EnableActionBars()

    if not (C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts and C_EditMode.SetActiveLayout) then
        return true, L.MSG_NO_EDITMODE_FALLBACK
    end

    local okGet, layoutsInfo = pcall(C_EditMode.GetLayouts)
    if not okGet or type(layoutsInfo) ~= "table" then
        return false, L.ERR_EDITMODE_READ
    end

    layoutsInfo = self:DeepCopy(layoutsInfo)
    layoutsInfo.layouts = layoutsInfo.layouts or {}

    local presetCount = GetPresetLayoutCount()
    local currentActive = layoutsInfo.activeLayout or 1

    local existingCustomIdx = nil
    for i, layout in ipairs(layoutsInfo.layouts) do
        if layout.layoutName == self.LayoutName then
            existingCustomIdx = i
            break
        end
    end

    if not self.db.backupLayoutIndex then
        if not existingCustomIdx or currentActive ~= (presetCount + existingCustomIdx) then
            self.db.backupLayoutIndex = currentActive
        end
    end

    local targetLayout
    local targetCustomIdx
    if existingCustomIdx then
        targetCustomIdx = existingCustomIdx
        targetLayout = layoutsInfo.layouts[existingCustomIdx]
    else
        local sourceLayout = nil
        if currentActive <= presetCount then
            if EditModePresetLayoutManager and EditModePresetLayoutManager.GetCopyOfPresetLayoutInfo then
                local okPreset, presetCopy = pcall(EditModePresetLayoutManager.GetCopyOfPresetLayoutInfo, EditModePresetLayoutManager, currentActive)
                if okPreset and type(presetCopy) == "table" then
                    sourceLayout = presetCopy
                end
            end
        else
            local customIdx = currentActive - presetCount
            if layoutsInfo.layouts[customIdx] then
                sourceLayout = self:DeepCopy(layoutsInfo.layouts[customIdx])
            end
        end

        if not sourceLayout then
            sourceLayout = { systems = {} }
        end

        sourceLayout.layoutName = self.LayoutName
        sourceLayout.layoutType = (Enum and Enum.EditModeLayoutType and Enum.EditModeLayoutType.Account) or 1
        sourceLayout.systems = sourceLayout.systems or {}

        table.insert(layoutsInfo.layouts, sourceLayout)
        targetCustomIdx = #layoutsInfo.layouts
        targetLayout = sourceLayout
    end

    targetLayout.systems = targetLayout.systems or {}

    local sysActionBar = (Enum and Enum.EditModeSystem and Enum.EditModeSystem.ActionBar) or 0
    local barSetting = (Enum and Enum.EditModeActionBarSetting) or {}
    local orientHorizontal = (Enum and Enum.EditModeActionBarOrientation and Enum.EditModeActionBarOrientation.Horizontal) or 0

    local settingOrientation = barSetting.Orientation or 0
    local settingNumRows = barSetting.NumRows or 1
    local settingNumIcons = barSetting.NumIcons or 2
    local settingIconSize = barSetting.IconSize or 3
    local settingIconPadding = barSetting.IconPadding or 4
    local settingHideBarArt = barSetting.HideBarArt or 6
    local settingHideBarScrolling = barSetting.HideBarScrolling or 7
    local settingAlwaysShow = barSetting.AlwaysShowButtons or 9

    local keepRight = self:GetSetting("keepRightSlots")
    local numIcons = keepRight and 12 or (self:GetSetting("columns") or 6)
    local iconPadding = 2
    local baseOffsetY = self:GetSetting("baseOffsetY") or 44
    local verticalGap = self:GetSetting("verticalGap") or 2

    local bar1Sys = FindOrCreateActionBarSystem(targetLayout.systems, sysActionBar, 1)
    local sharedIconSize = GetSystemSettingValue(bar1Sys.settings, settingIconSize)

    local rowHeight = MeasureActionBarRowHeight()
    local rowStep = rowHeight + iconPadding + verticalGap

    for row = 1, 4 do
        local barInfo = self.BARS[row]
        local sys = FindOrCreateActionBarSystem(targetLayout.systems, sysActionBar, barInfo.systemIndex)
        UpsertSystemSetting(sys.settings, settingOrientation, orientHorizontal)
        UpsertSystemSetting(sys.settings, settingNumRows, 1)
        UpsertSystemSetting(sys.settings, settingNumIcons, numIcons)
        UpsertSystemSetting(sys.settings, settingIconPadding, iconPadding)
        UpsertSystemSetting(sys.settings, settingAlwaysShow, 1)
        if sharedIconSize ~= nil then
            UpsertSystemSetting(sys.settings, settingIconSize, sharedIconSize)
        end
        if row == 1 then
            UpsertSystemSetting(sys.settings, settingHideBarArt, 1)
            UpsertSystemSetting(sys.settings, settingHideBarScrolling, 1)
        end

        sys.isInDefaultPosition = false
        sys.anchorInfo = {
            point = "BOTTOM",
            relativeTo = "UIParent",
            relativePoint = "BOTTOM",
            offsetX = 0,
            offsetY = baseOffsetY + (4 - row) * rowStep,
        }
        sys.anchorInfo2 = nil
    end

    local targetActiveIndex = presetCount + targetCustomIdx
    layoutsInfo.activeLayout = targetActiveIndex

    local okSave, errSave = pcall(C_EditMode.SaveLayouts, layoutsInfo)
    if not okSave then
        return false, string.format(L.ERR_EDITMODE_SAVE, tostring(errSave))
    end

    local okAct, errAct = pcall(C_EditMode.SetActiveLayout, targetActiveIndex)
    if not okAct then
        return false, string.format(L.ERR_EDITMODE_ACTIVATE, tostring(errAct))
    end

    local modeText = keepRight and L.MSG_LAYOUT_MODE_12 or string.format(L.MSG_LAYOUT_MODE_COMPACT, numIcons)
    return true, string.format(L.MSG_LAYOUT_APPLIED, self.LayoutName, modeText, baseOffsetY)
end

function KM:RestoreLayout()
    if IsInCombat() then
        return false, L.ERR_IN_COMBAT_LAYOUT
    end
    if not (self.db and self.db.backupLayoutIndex) then
        return false, L.ERR_NO_LAYOUT_BACKUP
    end
    if not (C_EditMode and C_EditMode.SetActiveLayout) then
        return false, L.ERR_NO_EDITMODE_SWITCH
    end

    local ok, err = pcall(C_EditMode.SetActiveLayout, self.db.backupLayoutIndex)
    if not ok then
        return false, string.format(L.ERR_EDITMODE_RESTORE, tostring(err))
    end
    return true, L.MSG_LAYOUT_RESTORED
end
