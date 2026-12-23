local _, KM = ...

local function IsInCombat()
    return InCombatLockdown and InCombatLockdown()
end

-- 获取预设布局数量（默认 2：现代 / 经典）
local function GetPresetLayoutCount()
    if EditModePresetLayoutManager and EditModePresetLayoutManager.GetCopyOfPresetLayouts then
        local ok, presets = pcall(EditModePresetLayoutManager.GetCopyOfPresetLayouts, EditModePresetLayoutManager)
        if ok and type(presets) == "table" and #presets > 0 then
            return #presets
        end
    end
    return 2
end

-- 在系统的 settings 数组里查找或写入某项设置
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

-- 查找或创建指定动作条的 EditModeSystemInfo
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
            offsetY = 24,
        },
    }
    table.insert(systems, created)
    return created
end

-- 动态测量当前主动作条按钮高度，确保不同缩放下 4 行垂直紧贴无重叠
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

-- 开启暴雪动作条 2 / 3 / 4 显示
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
        -- 兜底兼容：开启 BottomLeft、BottomRight、RightBar1
        pcall(SetActionBarToggles, 1, 1, 1, 0)
        enabled = 3
    end
    return enabled
end

-- 一键创建/更新独立的编辑模式 4 行布局（不破坏玩家原有的任何布局）
function KM:ApplyLayout()
    if IsInCombat() then
        return false, "战斗中无法修改动作条布局，请脱战后重试。"
    end
    if not self.db then
        self:InitDB()
    end

    -- 1. 确保动作条 2 / 3 / 4 已开启显示
    self:EnableActionBars()

    -- 2. 检测客户端是否具备现代编辑模式 API
    if not (C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts and C_EditMode.SetActiveLayout) then
        return true, "已开启 4 条动作条（当前客户端无原生编辑模式 API，请手动摆放位置）。"
    end

    local okGet, layoutsInfo = pcall(C_EditMode.GetLayouts)
    if not okGet or type(layoutsInfo) ~= "table" then
        return false, "读取编辑模式布局失败，请稍后重试。"
    end

    layoutsInfo = self:DeepCopy(layoutsInfo)
    layoutsInfo.layouts = layoutsInfo.layouts or {}

    local presetCount = GetPresetLayoutCount()
    local currentActive = layoutsInfo.activeLayout or 1

    -- 查找是否已经存在 KeyMatrix 专属布局
    local existingCustomIdx = nil
    for i, layout in ipairs(layoutsInfo.layouts) do
        if layout.layoutName == self.LayoutName then
            existingCustomIdx = i
            break
        end
    end

    -- 首次应用前记录玩家原本的编辑模式方案索引，用于一键还原
    if not self.db.backupLayoutIndex then
        if not existingCustomIdx or currentActive ~= (presetCount + existingCustomIdx) then
            self.db.backupLayoutIndex = currentActive
        end
    end

    -- 获取或克隆源布局（克隆玩家当前正在用的布局，保留头像/小队/施法条/冷却管理器等全部位置）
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

    -- 计算每条显示格数：默认保留 12 格（右侧留给鼠标点），关闭则只留 6 或 7 格
    local keepRight = self:GetSetting("keepRightSlots")
    local numIcons = keepRight and 12 or (self:GetSetting("columns") or 6)
    local iconPadding = 2
    local baseOffsetY = self:GetSetting("baseOffsetY") or 44
    local verticalGap = self:GetSetting("verticalGap") or 2

    -- 读取动作条 1 原有 IconSize 原始编码，同步给 2/3/4 条以保证 4 行缩放完全一致
    local bar1Sys = FindOrCreateActionBarSystem(targetLayout.systems, sysActionBar, 1)
    local sharedIconSize = GetSystemSettingValue(bar1Sys.settings, settingIconSize)

    local rowHeight = MeasureActionBarRowHeight()
    local rowStep = rowHeight + iconPadding + verticalGap

    -- 从上到下排列：条 1 在最上方，条 4 在最下方，水平居中完全对齐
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
            -- 隐藏主动作条 1 的狮鹫装饰和翻页箭头，确保 4 行宽度像素级一致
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
        return false, "保存编辑模式布局失败：" .. tostring(errSave)
    end

    local okAct, errAct = pcall(C_EditMode.SetActiveLayout, targetActiveIndex)
    if not okAct then
        return false, "激活编辑模式布局失败：" .. tostring(errAct)
    end

    local modeText = keepRight and "12格（右侧保留点击区）" or string.format("%d格精简矩阵", numIcons)
    return true, string.format("已应用独立编辑模式方案「%s」（4行 × %s，底距 %dpx；首次应用可在编辑模式将宠物条/施法条移至第1行上方）。", self.LayoutName, modeText, baseOffsetY)
end

-- 切回应用前的编辑模式布局
function KM:RestoreLayout()
    if IsInCombat() then
        return false, "战斗中无法切换编辑模式布局，请脱战后重试。"
    end
    if not (self.db and self.db.backupLayoutIndex) then
        return false, "未找到备份的编辑模式布局索引。"
    end
    if not (C_EditMode and C_EditMode.SetActiveLayout) then
        return false, "当前客户端不支持编辑模式切换。"
    end

    local ok, err = pcall(C_EditMode.SetActiveLayout, self.db.backupLayoutIndex)
    if not ok then
        return false, "切回原布局失败：" .. tostring(err)
    end
    return true, "已切回应用前的编辑模式布局。"
end
