local _, KM = ...

local QUESTION_ICON_TEXTURE = 134400
local mainFrame = nil
local minimapBtn = nil
local scenarioMenu = nil
local nativeMacroBtn = nil
local currentTab = 1
local selectedSlotId = "Q"
local editorMode = "easy" -- "easy" | "source"
local isRecordingSideKey = false

local MOD_SLOTS = {
    { key = "none", label = "直接按" },
    { key = "shift", label = "Shift +" },
    { key = "ctrl", label = "Ctrl +" },
    { key = "alt", label = "Alt +" },
}

-- 安全创建带背景边框的面板（兼容不同版本 BackdropTemplate）
local function CreatePanel(parent, width, height, bgAlpha, globalName)
    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local f = CreateFrame("Frame", globalName, parent, template)
    if width and height then
        f:SetSize(width, height)
    end
    if f.SetBackdrop then
        f:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            tile = false,
            edgeSize = 1,
        })
        f:SetBackdropColor(0.08, 0.10, 0.14, bgAlpha or 0.94)
        f:SetBackdropBorderColor(0.24, 0.30, 0.40, 1)
    end
    return f
end

local function CreateActionButton(parent, text, width, height, onClick)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, height or 24)
    btn:SetText(text)
    if onClick then
        btn:SetScript("OnClick", onClick)
    end
    return btn
end

local function CreateCheckbox(parent, label, tooltip, getFn, setFn)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    fs:SetText(label)
    cb.labelText = fs

    cb:SetScript("OnClick", function(self)
        setFn(self:GetChecked() and true or false)
        KM:RefreshUI()
    end)

    if tooltip then
        cb:SetScript("OnEnter", function(self)
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(label, 1, 1, 1)
                GameTooltip:AddLine(tooltip, 0.8, 0.85, 0.9, true)
                GameTooltip:Show()
            end
        end)
        cb:SetScript("OnLeave", function()
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)
    end

    cb.Refresh = function(self)
        self:SetChecked(getFn() and true or false)
    end
    return cb
end

-- 轻量无污染场景模板弹窗菜单（不依赖 UIDropDownMenu，零 Taint，/km 与原生 /m 共用）
local function HideScenarioMenu()
    if scenarioMenu then
        scenarioMenu:Hide()
    end
end

local function ShowScenarioMenu(anchorBtn, slot, onSelect, openToRight)
    if not CreateFrame or not UIParent then
        return
    end
    if not scenarioMenu then
        local count = #KM.MACRO_SCENARIOS
        local itemH = 24
        local menu = CreatePanel(UIParent, 244, count * itemH + 12, 0.98)
        menu:SetFrameStrata("TOOLTIP")
        menu:SetClampedToScreen(true)
        menu:EnableMouse(true)
        menu:Hide()
        menu.rows = {}

        for i, sc in ipairs(KM.MACRO_SCENARIOS) do
            local row = CreateFrame("Button", nil, menu, BackdropTemplateMixin and "BackdropTemplate" or nil)
            row:SetSize(232, itemH - 2)
            row:SetPoint("TOPLEFT", menu, "TOPLEFT", 6, -6 - (i - 1) * itemH)
            if row.SetBackdrop then
                row:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
                row:SetBackdropColor(0, 0, 0, 0)
            end

            local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetPoint("LEFT", row, "LEFT", 8, 0)
            fs:SetPoint("RIGHT", row, "RIGHT", -8, 0)
            fs:SetJustifyH("LEFT")
            fs:SetText(sc.title)
            row.label = fs
            row.scenario = sc

            row:SetScript("OnEnter", function(self)
                if self.SetBackdropColor then
                    self:SetBackdropColor(0.16, 0.30, 0.48, 0.90)
                end
                if GameTooltip then
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetText(sc.title, 0.22, 0.74, 0.97)
                    GameTooltip:AddLine(sc.tip, 0.9, 0.92, 0.95, true)
                    GameTooltip:Show()
                end
            end)
            row:SetScript("OnLeave", function(self)
                if self.SetBackdropColor then
                    self:SetBackdropColor(0, 0, 0, 0)
                end
                if GameTooltip then
                    GameTooltip:Hide()
                end
            end)
            row:SetScript("OnClick", function()
                local cb = menu._onSelect
                local targetSlot = menu._slot
                menu:Hide()
                if cb then
                    local body, info = KM:GetScenarioTemplate(sc.id, targetSlot)
                    cb(body, info)
                end
            end)
            table.insert(menu.rows, row)
        end
        scenarioMenu = menu
    end

    if scenarioMenu:IsShown() and scenarioMenu._anchor == anchorBtn then
        scenarioMenu:Hide()
        return
    end

    scenarioMenu._anchor = anchorBtn
    scenarioMenu._slot = slot
    scenarioMenu._onSelect = onSelect
    scenarioMenu:ClearAllPoints()
    if openToRight then
        scenarioMenu:SetPoint("TOPLEFT", anchorBtn, "TOPRIGHT", 6, 0)
    else
        scenarioMenu:SetPoint("BOTTOMLEFT", anchorBtn, "TOPLEFT", 0, 4)
    end
    scenarioMenu:Show()
end

-- 读取原生 /m 宏窗口当前选中的宏索引（兼容现代与经典客户端）
local function GetSelectedNativeMacroIndex()
    if not MacroFrame then
        return nil
    end
    if type(MacroFrame.selectedMacro) == "number" then
        return MacroFrame.selectedMacro
    end
    if MacroFrame.GetSelectedIndex then
        local ok, idx = pcall(MacroFrame.GetSelectedIndex, MacroFrame)
        if ok and type(idx) == "number" then
            return idx
        end
    end
    return nil
end

-- 联动暴雪原生 /m 宏编辑窗口：挂入清爽的「KM 模板 ▾」按钮，一键填入模板并切问号图标
function KM:InitNativeMacroHelper()
    if nativeMacroBtn or not MacroFrame or not CreateFrame then
        return
    end

    local btn = CreateActionButton(MacroFrame, "KM 模板 v", 86, 22)
    if MacroFrameTextBackground then
        btn:SetPoint("BOTTOMRIGHT", MacroFrameTextBackground, "TOPRIGHT", 0, 4)
    else
        btn:SetPoint("TOPRIGHT", MacroFrame, "TOPRIGHT", -32, -32)
    end
    btn:SetFrameLevel(MacroFrame:GetFrameLevel() + 10)

    btn:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("KeyMatrix 宏场景模板", 0.22, 0.74, 0.97)
            GameTooltip:AddLine("选择常见场景一键填充模板并设为问号图标，直接替换技能名即可。", 0.9, 0.92, 0.95, true)
            GameTooltip:Show()
        end
    end)
    btn:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)

    btn:SetScript("OnClick", function(self)
        ShowScenarioMenu(self, nil, function(body, info)
            if MacroFrameText and MacroFrameText.SetText then
                MacroFrameText:SetText(body)
                if MacroFrameText.SetFocus then
                    MacroFrameText:SetFocus()
                end
            end
            local idx = GetSelectedNativeMacroIndex()
            if idx and EditMacro and not (InCombatLockdown and InCombatLockdown()) then
                local mName = GetMacroInfo and GetMacroInfo(idx)
                pcall(EditMacro, idx, mName, "INV_MISC_QUESTIONMARK", body)
                if type(MacroFrame_Update) == "function" then
                    pcall(MacroFrame_Update)
                end
                KM:Print("已在原生宏窗口套用「" .. info.title .. "」模板（问号图标）。")
            else
                KM:Print("已填入「" .. info.title .. "」模板，请选中或新建宏后保存。")
            end
        end, true)
    end)

    if MacroFrame.HookScript then
        MacroFrame:HookScript("OnHide", HideScenarioMenu)
    end

    nativeMacroBtn = btn
end

-- =========================================================
-- 小地图按钮（无外部库依赖，支持绕边缘拖拽）
-- =========================================================
local function UpdateMinimapButtonPosition()
    if not minimapBtn or not Minimap then
        return
    end
    local angle = math.rad(KM:GetSetting("minimapAngle") or 215)
    local radius = (Minimap:GetWidth() / 2) + 8
    local x = math.cos(angle) * radius
    local y = math.sin(angle) * radius
    minimapBtn:ClearAllPoints()
    minimapBtn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

function KM:InitMinimapButton()
    if minimapBtn or not Minimap or not CreateFrame then
        return
    end

    local btn = CreateFrame("Button", "KeyMatrixMinimapButton", Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local overlay = btn:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(53, 53)
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    overlay:SetPoint("TOPLEFT", 0, 0)

    local icon = btn:CreateTexture(nil, "BACKGROUND")
    icon:SetSize(20, 20)
    icon:SetTexture("Interface\\Icons\\INV_Misc_Key_14")
    icon:SetPoint("CENTER", 0, 1)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    btn:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            cx, cy = cx / scale, cy / scale
            local deg = math.deg(math.atan2(cy - my, cx - mx))
            KM:SetSetting("minimapAngle", deg)
            UpdateMinimapButtonPosition()
        end)
    end)

    btn:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)

    btn:SetScript("OnClick", function(_, mouseBtn)
        if mouseBtn == "RightButton" then
            KM:ShowUI(2)
        else
            KM:ToggleUI()
        end
    end)

    btn:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine("KeyMatrix - 键盘镜像动作条", 0.22, 0.74, 0.97)
            GameTooltip:AddLine("左键：打开布局与键位面板", 0.9, 0.9, 0.9)
            GameTooltip:AddLine("右键：直接打开键盘宏助手", 0.9, 0.9, 0.9)
            GameTooltip:AddLine("拖动：调整小地图按钮位置", 0.65, 0.7, 0.75)
            GameTooltip:Show()
        end
    end)
    btn:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)

    minimapBtn = btn
    UpdateMinimapButtonPosition()
end

-- =========================================================
-- 主面板构建
-- =========================================================
local function BuildMainUI()
    if mainFrame or not CreateFrame or not UIParent then
        return mainFrame
    end

    local f = CreatePanel(UIParent, 740, 604, 0.96, "KeyMatrixMainFrame")
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetScript("OnHide", HideScenarioMenu)
    f:Hide()

    if UISpecialFrames then
        table.insert(UISpecialFrames, "KeyMatrixMainFrame")
    end

    -- 标题栏
    local titleBar = CreatePanel(f, 738, 36, 0.98)
    titleBar:SetPoint("TOP", f, "TOP", 0, -1)
    if titleBar.SetBackdropColor then
        titleBar:SetBackdropColor(0.11, 0.14, 0.20, 1)
    end

    local title = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", titleBar, "LEFT", 14, 0)
    title:SetText("|cff38bdf8KeyMatrix|r  4行键盘镜像动作条与宏助手  |cff94a3b8v" .. KM.Version .. "|r")

    local closeBtn = CreateFrame("Button", nil, titleBar, "UIPanelCloseButton")
    closeBtn:SetPoint("RIGHT", titleBar, "RIGHT", -2, 0)
    closeBtn:SetScript("OnClick", function()
        f:Hide()
    end)

    -- 顶部双标签切换
    local tabBar = CreateFrame("Frame", nil, f)
    tabBar:SetSize(716, 28)
    tabBar:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -44)

    local tab1Btn = CreateActionButton(tabBar, "1. 布局与键位", 140, 26, function()
        KM:SelectTab(1)
    end)
    tab1Btn:SetPoint("LEFT", tabBar, "LEFT", 0, 0)

    local tab2Btn = CreateActionButton(tabBar, "2. 键盘宏助手", 140, 26, function()
        KM:SelectTab(2)
    end)
    tab2Btn:SetPoint("LEFT", tab1Btn, "RIGHT", 8, 0)

    local quotaText = tabBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    quotaText:SetPoint("RIGHT", tabBar, "RIGHT", -4, 0)

    -- 底部状态反馈栏
    local statusText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusText:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 10)
    statusText:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 10)
    statusText:SetJustifyH("LEFT")
    statusText:SetText("|cff94a3b8提示：所有修改均在脱战执行；首次应用会自动全量备份原始键位和原编辑模式布局。|r")

    local function SetStatus(ok, msg)
        local color = ok and "|cff4ade80" or "|cfff87171"
        statusText:SetText(color .. tostring(msg) .. "|r")
        KM:Print(msg)
    end

    -- =========================================================
    -- Tab 1：一键布局 + 键位 + 防冲突 + 无损还原
    -- =========================================================
    local tab1 = CreateFrame("Frame", nil, f)
    tab1:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -78)
    tab1:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, 30)

    -- 核心操作区
    local actionCard = CreatePanel(tab1, 716, 84, 0.85)
    actionCard:SetPoint("TOPLEFT", tab1, "TOPLEFT", 0, 0)

    local cardTitle1 = actionCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    cardTitle1:SetPoint("TOPLEFT", actionCard, "TOPLEFT", 12, -10)
    cardTitle1:SetText("一键执行与安全还原")

    local applyAllBtn = CreateActionButton(actionCard, "一键应用（布局 + 键位）", 185, 28, function()
        local okL, msgL = KM:ApplyLayout()
        local okB, msgB = KM:ApplyBindings()
        SetStatus(okL and okB, msgL .. "  " .. msgB)
        KM:RefreshUI()
    end)
    applyAllBtn:SetPoint("TOPLEFT", actionCard, "TOPLEFT", 12, -36)

    local applyLayoutBtn = CreateActionButton(actionCard, "仅应用 4 行布局", 130, 28, function()
        local ok, msg = KM:ApplyLayout()
        SetStatus(ok, msg)
        KM:RefreshUI()
    end)
    applyLayoutBtn:SetPoint("LEFT", applyAllBtn, "RIGHT", 8, 0)

    local applyBindBtn = CreateActionButton(actionCard, "仅应用键位", 110, 28, function()
        local ok, msg = KM:ApplyBindings()
        SetStatus(ok, msg)
        KM:RefreshUI()
    end)
    applyBindBtn:SetPoint("LEFT", applyLayoutBtn, "RIGHT", 8, 0)

    local restoreBtn = CreateActionButton(actionCard, "一键无损还原", 120, 28, function()
        local okB, msgB = KM:RestoreBindings()
        local okL, msgL = KM:RestoreLayout()
        if okB or okL then
            SetStatus(true, msgB .. "  " .. msgL)
        else
            SetStatus(false, msgB)
        end
        KM:RefreshUI()
    end)
    restoreBtn:SetPoint("RIGHT", actionCard, "RIGHT", -12, -12)

    local backupBadge = actionCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    backupBadge:SetPoint("TOPRIGHT", actionCard, "TOPRIGHT", -12, -12)

    -- 设置项卡片
    local optCard = CreatePanel(tab1, 716, 292, 0.85)
    optCard:SetPoint("TOPLEFT", actionCard, "BOTTOMLEFT", 0, -8)

    local optTitle = optCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    optTitle:SetPoint("TOPLEFT", optCard, "TOPLEFT", 12, -10)
    optTitle:SetText("方案定制（修改后请点击上方「应用」生效）")

    -- 列数选择 + 底部起始高度微调（避开经验条/声望条）
    local colLabel = optCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    colLabel:SetPoint("TOPLEFT", optCard, "TOPLEFT", 14, -36)
    colLabel:SetText("左手列数：")

    local col6Btn = CreateActionButton(optCard, "标准 6 列 (21格)", 135, 24, function()
        KM:SetSetting("columns", 6)
        KM:RefreshUI()
    end)
    col6Btn:SetPoint("LEFT", colLabel, "RIGHT", 6, 0)

    local col7Btn = CreateActionButton(optCard, "大手 7 列 (25格)", 135, 24, function()
        KM:SetSetting("columns", 7)
        KM:RefreshUI()
    end)
    col7Btn:SetPoint("LEFT", col6Btn, "RIGHT", 8, 0)

    local offsetLabel = optCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    offsetLabel:SetPoint("LEFT", col7Btn, "RIGHT", 22, 0)
    offsetLabel:SetText("底边距(避经验条)：")

    local offsetDownBtn = CreateActionButton(optCard, "-", 26, 22, function()
        local cur = KM:GetSetting("baseOffsetY") or 44
        KM:SetSetting("baseOffsetY", math.max(0, cur - 4))
        KM:RefreshUI()
    end)
    offsetDownBtn:SetPoint("LEFT", offsetLabel, "RIGHT", 6, 0)

    local offsetValFs = optCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    offsetValFs:SetPoint("LEFT", offsetDownBtn, "RIGHT", 6, 0)
    offsetValFs:SetWidth(42)
    offsetValFs:SetJustifyH("CENTER")

    local offsetUpBtn = CreateActionButton(optCard, "+", 26, 22, function()
        local cur = KM:GetSetting("baseOffsetY") or 44
        KM:SetSetting("baseOffsetY", math.min(200, cur + 4))
        KM:RefreshUI()
    end)
    offsetUpBtn:SetPoint("LEFT", offsetValFs, "RIGHT", 6, 0)

    -- 侧键录制行
    local sideLabel = optCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sideLabel:SetPoint("TOPLEFT", optCard, "TOPLEFT", 14, -68)

    local recordSideBtn = CreateActionButton(optCard, "点击录制鼠标后退键", 150, 24)
    recordSideBtn:SetPoint("TOPLEFT", optCard, "TOPLEFT", 318, -62)

    local autoSideBtn = CreateActionButton(optCard, "恢复自动避让", 110, 24, function()
        isRecordingSideKey = false
        KM:SetSetting("mouseBackKey", "AUTO")
        KM:RefreshUI()
    end)
    autoSideBtn:SetPoint("LEFT", recordSideBtn, "RIGHT", 8, 0)

    -- 录制捕获全覆盖遮罩（点击主窗口任意处按下鼠标侧键或键盘键均可捕获）
    local captureOverlay = CreatePanel(f, nil, nil, 0.72)
    captureOverlay:SetAllPoints(f)
    captureOverlay:SetFrameLevel(f:GetFrameLevel() + 20)
    captureOverlay:EnableKeyboard(true)
    captureOverlay:EnableMouse(true)
    if captureOverlay.SetPropagateKeyboardInput then
        captureOverlay:SetPropagateKeyboardInput(false)
    end
    captureOverlay:Hide()

    local captureBox = CreatePanel(captureOverlay, 360, 110, 0.98)
    captureBox:SetPoint("CENTER", captureOverlay, "CENTER", 0, 0)

    local captureTitle = captureBox:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    captureTitle:SetPoint("TOP", captureBox, "TOP", 0, -20)
    captureTitle:SetText("请按一下你的「鼠标后退键」")

    local captureHint = captureBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    captureHint:SetPoint("TOP", captureTitle, "BOTTOM", 0, -10)
    captureHint:SetText("|cff94a3b8支持鼠标侧键（BUTTON4/BUTTON5/中键）或任意单键；按 ESC 取消|r")

    local function FinishCapture(keyName)
        isRecordingSideKey = false
        captureOverlay:Hide()
        if keyName and keyName ~= "ESCAPE" then
            KM:SetSetting("mouseBackKey", keyName)
            SetStatus(true, "已将条 4 第 1 格侧键设为：" .. keyName .. "（点击「仅应用键位」立即生效）")
            KM:RefreshUI()
        end
    end

    captureOverlay:SetScript("OnMouseDown", function(_, mouseBtn)
        local map = {
            MiddleButton = "BUTTON3",
            Button4 = "BUTTON4",
            Button5 = "BUTTON5",
        }
        local mapped = map[mouseBtn]
        if mapped then
            FinishCapture(mapped)
        end
    end)

    captureOverlay:SetScript("OnKeyDown", function(_, key)
        if key == "LSHIFT" or key == "RSHIFT" or key == "LCTRL" or key == "RCTRL" or key == "LALT" or key == "RALT" then
            return
        end
        FinishCapture(key)
    end)

    recordSideBtn:SetScript("OnClick", function()
        isRecordingSideKey = true
        captureOverlay:Show()
    end)

    -- 复选框列表
    local checkboxes = {}
    local cbDefs = {
        {
            key = "keepRightSlots",
            label = "保留右侧 7/8～12 格（默认保留 12 格供鼠标点杂项；取消则只显示精简 6/7 格）",
            tip = "决定编辑模式下每条动作条显示的格子总数：勾选=12格，取消=仅显示左手激活列数。",
        },
        {
            key = "keepSBackpedal",
            label = "保留 S 键向后退（默认不勾选，S 解放为中指正下方高频宏格）",
            tip = "勾选后 S 键保留 MOVEBACKWARD 并留空作为视觉锚点；不勾选则 S 绑定到条 3 第 3 格。",
        },
        {
            key = "clearModifierConflicts",
            label = "自动清理 Shift / Ctrl / Alt 组合键冲突（强烈推荐，防止吞掉宏的 [mod]）",
            tip = "自动解绑 Shift+1~6 翻页、Shift+滚轮翻页、Ctrl+1~6 宠物条、Alt+Z 隐藏界面等冲突键。",
        },
        {
            key = "disableAltSelfCast",
            label = "关闭默认 Alt 自我施法（防止按 Alt 触发宏时误判自我施法）",
            tip = "仅当系统自我施法按键为 ALT 时将其设为 NONE，还原键位时会自动恢复。",
        },
        {
            key = "preventShiftDrag",
            label = "锁定动作条并禁用 Shift 拖出技能（防止战斗中按住 Shift 误拖丢宏）",
            tip = "自动开启 lockActionBars 并将 PICKUPACTION 从 SHIFT 改为 NONE，一键还原时恢复原设置。",
        },
        {
            key = "migrateSystemKeys",
            label = "自动迁移被占用的系统单键（背包 B→I、人物 C→U、回复 R→BS、血条 V→F2、隐藏界面→Ctrl+Alt+Z）",
            tip = "不勾选则只解绑不代设新键；勾选后仅在对应系统功能当前无绑定时迁移到右侧闲置键。",
        },
        {
            key = "shortenKeyLabels",
            label = "美化动作条快捷键角标（清晰显示 滚↑ / 滚↓ / 侧退）",
            tip = "仅改纯视觉文本，零战斗污染（Taint）。",
        },
        {
            key = "showMoveKeycaps",
            label = "W / A / D 显示 3D 实体键帽外观（定位更醒目，且不占用任何宏位）",
            tip = "在 W / A / D 空位上绘制立体键盘键帽，若手动拖入技能/宏会自动隐藏避让，零 Taint。",
        },
    }

    for idx, def in ipairs(cbDefs) do
        local cb = CreateCheckbox(optCard, def.label, def.tip,
            function() return KM:GetSetting(def.key) end,
            function(val)
                KM:SetSetting(def.key, val)
                if def.key == "shortenKeyLabels" or def.key == "showMoveKeycaps" then
                    KM:RefreshKeyLabels()
                end
            end
        )
        cb:SetPoint("TOPLEFT", optCard, "TOPLEFT", 12, -94 - (idx - 1) * 23)
        table.insert(checkboxes, cb)
    end

    -- 键位预览与规则说明区
    local infoCard = CreatePanel(tab1, 716, 98, 0.78)
    infoCard:SetPoint("TOPLEFT", optCard, "BOTTOMLEFT", 0, -8)

    local infoTitle = infoCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    infoTitle:SetPoint("TOPLEFT", infoCard, "TOPLEFT", 12, -10)
    infoTitle:SetText("当前键位排布摘要")

    local infoBody = infoCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    infoBody:SetPoint("TOPLEFT", infoCard, "TOPLEFT", 12, -30)
    infoBody:SetPoint("BOTTOMRIGHT", infoCard, "BOTTOMRIGHT", -12, 8)
    infoBody:SetJustifyH("LEFT")
    infoBody:SetJustifyV("TOP")

    -- =========================================================
    -- Tab 2：可视化 4 行键盘 + 简易拖拽 / 高级源码双模式宏助手
    -- =========================================================
    local tab2 = CreateFrame("Frame", nil, f)
    tab2:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -78)
    tab2:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, 30)
    tab2:Hide()

    -- 上半部：4 行 × 7 列实时动作条镜像键盘
    local kbPanel = CreatePanel(tab2, 716, 206, 0.85)
    kbPanel:SetPoint("TOPLEFT", tab2, "TOPLEFT", 0, 0)

    local kbHint = kbPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    kbHint:SetPoint("TOPLEFT", kbPanel, "TOPLEFT", 12, -8)
    kbHint:SetText("|cff94a3b8点击任意技能格即可查看或编辑宏（实时同步动作条内容，绝不强行覆盖你手写的宏）|r")

    local slotButtons = {}
    for row = 1, 4 do
        local rowLbl = kbPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        rowLbl:SetPoint("TOPLEFT", kbPanel, "TOPLEFT", 12, -36 - (row - 1) * 42)
        rowLbl:SetText(KM.BARS[row].label)

        for col = 1, 7 do
            local slot = KM.SlotByPos[row][col]
            local sbtn = CreateFrame("Button", nil, kbPanel, BackdropTemplateMixin and "BackdropTemplate" or nil)
            sbtn:SetSize(90, 38)
            sbtn:SetPoint("TOPLEFT", kbPanel, "TOPLEFT", 52 + (col - 1) * 94, -26 - (row - 1) * 42)
            if sbtn.SetBackdrop then
                sbtn:SetBackdrop({
                    bgFile = "Interface\\Buttons\\WHITE8X8",
                    edgeFile = "Interface\\Buttons\\WHITE8X8",
                    edgeSize = 1,
                })
            end

            local tex = sbtn:CreateTexture(nil, "ARTWORK")
            tex:SetSize(26, 26)
            tex:SetPoint("LEFT", sbtn, "LEFT", 6, 0)
            tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            sbtn.iconTex = tex

            local keyFs = sbtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            keyFs:SetPoint("TOPLEFT", tex, "TOPRIGHT", 6, -1)
            keyFs:SetPoint("RIGHT", sbtn, "RIGHT", -4, 0)
            keyFs:SetJustifyH("LEFT")
            sbtn.keyText = keyFs

            local subFs = sbtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            subFs:SetPoint("BOTTOMLEFT", tex, "BOTTOMRIGHT", 6, 1)
            subFs:SetPoint("RIGHT", sbtn, "RIGHT", -4, 0)
            subFs:SetJustifyH("LEFT")
            sbtn.subText = subFs

            sbtn:SetScript("OnClick", function()
                if KM:GetEffectiveSlotKind(slot) == "move" then
                    SetStatus(true, slot.display .. " 是移动锚点键（" .. (slot.moveLabel or "") .. "），不放置技能宏。")
                    return
                end
                if not KM:IsSlotActive(slot) then
                    SetStatus(false, "第 7 列（" .. slot.display .. "）当前未开启，请在「布局与键位」中切到大手 7 列。")
                    return
                end
                selectedSlotId = slot.id
                local insp = KM:InspectActionSlot(slot)
                editorMode = KM:ShouldOpenSourceMode(slot, insp) and "source" or "easy"
                KM:LoadSelectedSlotIntoEditor()
                KM:RefreshUI()
            end)

            slotButtons[slot.id] = sbtn
        end
    end

    -- 下半部：选中格子双模式编辑器
    local edPanel = CreatePanel(tab2, 716, 236, 0.88)
    edPanel:SetPoint("TOPLEFT", kbPanel, "BOTTOMLEFT", 0, -10)

    local edHeader = edPanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    edHeader:SetPoint("TOPLEFT", edPanel, "TOPLEFT", 12, -10)

    local easyModeBtn = CreateActionButton(edPanel, "简易拖拽模式", 104, 22, function()
        editorMode = "easy"
        KM:RefreshEditorPanel()
    end)
    easyModeBtn:SetPoint("TOPRIGHT", edPanel, "TOPRIGHT", -118, -7)

    local sourceModeBtn = CreateActionButton(edPanel, "高级源码模式", 104, 22, function()
        editorMode = "source"
        KM:SyncSourceBoxFromEasyIfEmpty()
        KM:RefreshEditorPanel()
    end)
    sourceModeBtn:SetPoint("TOPRIGHT", edPanel, "TOPRIGHT", -10, -7)

    -- 作用域切换（角色专用宏 vs 账号通用宏）
    local scopeCharBtn = CreateActionButton(edPanel, "角色宏 (18)", 92, 22, function()
        local slot = KM.SlotById[selectedSlotId]
        if slot then
            KM:GetSlotDraft(slot).isPerChar = true
            KM:RefreshEditorPanel()
        end
    end)
    scopeCharBtn:SetPoint("TOPLEFT", edPanel, "TOPLEFT", 12, -34)

    local scopeGlobalBtn = CreateActionButton(edPanel, "通用宏 (120)", 98, 22, function()
        local slot = KM.SlotById[selectedSlotId]
        if slot then
            KM:GetSlotDraft(slot).isPerChar = false
            KM:RefreshEditorPanel()
        end
    end)
    scopeGlobalBtn:SetPoint("LEFT", scopeCharBtn, "RIGHT", 6, 0)

    local charCountFs = edPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    charCountFs:SetPoint("LEFT", scopeGlobalBtn, "RIGHT", 14, 0)

    -- A. 简易拖拽容器
    local easyContainer = CreateFrame("Frame", nil, edPanel)
    easyContainer:SetPoint("TOPLEFT", edPanel, "TOPLEFT", 10, -62)
    easyContainer:SetPoint("BOTTOMRIGHT", edPanel, "BOTTOMRIGHT", -10, 38)

    local dropWidgets = {}
    for i, modInfo in ipairs(MOD_SLOTS) do
        local box = CreatePanel(easyContainer, 168, 96, 0.80)
        box:SetPoint("TOPLEFT", easyContainer, "TOPLEFT", (i - 1) * 175, 0)

        local mTitle = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        mTitle:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -6)
        mTitle:SetText(modInfo.label)

        local dropBtn = CreateFrame("Button", nil, box, BackdropTemplateMixin and "BackdropTemplate" or nil)
        dropBtn:SetSize(152, 34)
        dropBtn:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -22)
        dropBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        if dropBtn.SetBackdrop then
            dropBtn:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                edgeSize = 1,
            })
            dropBtn:SetBackdropColor(0.12, 0.16, 0.22, 0.95)
            dropBtn:SetBackdropBorderColor(0.30, 0.38, 0.50, 1)
        end

        local dIcon = dropBtn:CreateTexture(nil, "ARTWORK")
        dIcon:SetSize(24, 24)
        dIcon:SetPoint("LEFT", dropBtn, "LEFT", 5, 0)
        dIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        local dName = dropBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        dName:SetPoint("LEFT", dIcon, "RIGHT", 6, 0)
        dName:SetPoint("RIGHT", dropBtn, "RIGHT", -4, 0)
        dName:SetJustifyH("LEFT")

        local function HandleDrop()
            local slot = KM.SlotById[selectedSlotId]
            if not slot then return end
            if slot.kind == "wheel" and modInfo.key == "ctrl" then
                SetStatus(false, "滚轮格的 Ctrl 已固定用于视角缩放，不能配置 Ctrl 宏。")
                return
            end
            local entry, err = KM:ReadCursorEntry()
            if not entry then
                SetStatus(false, err)
                return
            end
            local draft = KM:GetSlotDraft(slot)
            draft.entries[modInfo.key] = entry
            KM:RefreshEditorPanel()
        end

        dropBtn:SetScript("OnReceiveDrag", HandleDrop)
        dropBtn:SetScript("OnClick", function(_, mouseBtn)
            local slot = KM.SlotById[selectedSlotId]
            if not slot then return end
            if mouseBtn == "RightButton" then
                local draft = KM:GetSlotDraft(slot)
                draft.entries[modInfo.key] = nil
                KM:RefreshEditorPanel()
            elseif GetCursorInfo and GetCursorInfo() then
                HandleDrop()
            end
        end)

        local rankCb = CreateCheckbox(box, "保留等级", "默认不勾（升级自动释放最高级）；勾选则保留拖入时的具体等级（如 1 级寒冰箭）",
            function()
                local slot = KM.SlotById[selectedSlotId]
                local e = slot and KM:GetSlotDraft(slot).entries[modInfo.key]
                return e and e.keepRank or false
            end,
            function(val)
                local slot = KM.SlotById[selectedSlotId]
                local e = slot and KM:GetSlotDraft(slot).entries[modInfo.key]
                if e then
                    e.keepRank = val
                    KM:RefreshEditorPanel()
                end
            end
        )
        rankCb:SetPoint("TOPLEFT", box, "TOPLEFT", 4, -58)

        local moCb = CreateCheckbox(box, "鼠标指向", "优先对鼠标指向的目标施法，否则对当前目标施法",
            function()
                local slot = KM.SlotById[selectedSlotId]
                local e = slot and KM:GetSlotDraft(slot).entries[modInfo.key]
                return e and e.mouseover or false
            end,
            function(val)
                local slot = KM.SlotById[selectedSlotId]
                local e = slot and KM:GetSlotDraft(slot).entries[modInfo.key]
                if e then
                    e.mouseover = val
                    KM:RefreshEditorPanel()
                end
            end
        )
        moCb:SetPoint("TOPLEFT", box, "TOPLEFT", 82, -58)

        dropWidgets[modInfo.key] = {
            box = box,
            dropBtn = dropBtn,
            icon = dIcon,
            name = dName,
            rankCb = rankCb,
            moCb = moCb,
        }
    end

    -- 宏级快捷附加行
    local optStopCb = CreateCheckbox(easyContainer, "打断施法 (/stopcasting)", "在释放宏前先打断当前读条（保命/打断技常用）",
        function()
            local slot = KM.SlotById[selectedSlotId]
            return slot and KM:GetSlotDraft(slot).options.stopcasting or false
        end,
        function(val)
            local slot = KM.SlotById[selectedSlotId]
            if slot then KM:GetSlotDraft(slot).options.stopcasting = val; KM:RefreshEditorPanel() end
        end
    )
    optStopCb:SetPoint("TOPLEFT", easyContainer, "TOPLEFT", 0, -104)

    local optAtkCb = CreateCheckbox(easyContainer, "自动攻击 (/startattack)", "近战职业常用，防止切目标发呆",
        function()
            local slot = KM.SlotById[selectedSlotId]
            return slot and KM:GetSlotDraft(slot).options.startattack or false
        end,
        function(val)
            local slot = KM.SlotById[selectedSlotId]
            if slot then KM:GetSlotDraft(slot).options.startattack = val; KM:RefreshEditorPanel() end
        end
    )
    optAtkCb:SetPoint("TOPLEFT", easyContainer, "TOPLEFT", 225, -104)

    local optPetCb = CreateCheckbox(easyContainer, "宠物攻击 (/petattack)", "猎人/术士常用，顺手派宠物攻击当前目标",
        function()
            local slot = KM.SlotById[selectedSlotId]
            return slot and KM:GetSlotDraft(slot).options.petattack or false
        end,
        function(val)
            local slot = KM.SlotById[selectedSlotId]
            if slot then KM:GetSlotDraft(slot).options.petattack = val; KM:RefreshEditorPanel() end
        end
    )
    optPetCb:SetPoint("TOPLEFT", easyContainer, "TOPLEFT", 450, -104)

    -- B. 高级源码容器（支持 /castsequence、/petattack、!自动射击 等任意进阶宏）
    local sourceContainer = CreateFrame("Frame", nil, edPanel)
    sourceContainer:SetPoint("TOPLEFT", edPanel, "TOPLEFT", 10, -62)
    sourceContainer:SetPoint("BOTTOMRIGHT", edPanel, "BOTTOMRIGHT", -10, 38)
    sourceContainer:Hide()

    local srcBg = CreatePanel(sourceContainer, 696, 102, 0.92)
    srcBg:SetPoint("TOPLEFT", sourceContainer, "TOPLEFT", 0, 0)
    srcBg:EnableMouse(true)

    local scroll = CreateFrame("ScrollFrame", "KeyMatrixSourceScroll", srcBg, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", srcBg, "TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", srcBg, "BOTTOMRIGHT", -26, 6)

    local sourceEdit = CreateFrame("EditBox", "KeyMatrixSourceEditBox", scroll)
    sourceEdit:SetMultiLine(true)
    sourceEdit:SetFontObject("ChatFontNormal")
    sourceEdit:SetWidth(650)
    sourceEdit:SetHeight(90)
    sourceEdit:SetAutoFocus(false)
    sourceEdit:SetMaxLetters(255)
    sourceEdit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    sourceEdit:SetScript("OnTextChanged", function()
        KM:UpdateByteCounter()
    end)
    scroll:SetScrollChild(sourceEdit)
    srcBg:SetScript("OnMouseDown", function()
        sourceEdit:SetFocus()
    end)

    local tplMenuBtn = CreateActionButton(sourceContainer, "选择场景模板 v", 124, 22)
    tplMenuBtn:SetPoint("TOPLEFT", srcBg, "BOTTOMLEFT", 0, -6)
    tplMenuBtn:SetScript("OnClick", function(self)
        local slot = KM.SlotById[selectedSlotId]
        ShowScenarioMenu(self, slot, function(body, info)
            sourceEdit:SetText(body)
            sourceEdit:SetFocus()
            SetStatus(true, "已套用「" .. info.title .. "」模板，把技能名改掉后点保存即可。")
        end)
    end)

    local tplShowBtn = CreateActionButton(sourceContainer, "+ #showtooltip", 104, 22, function()
        local txt = sourceEdit:GetText() or ""
        if not txt:find("^#showtooltip") then
            sourceEdit:SetText("#showtooltip\n" .. txt)
        end
    end)
    tplShowBtn:SetPoint("LEFT", tplMenuBtn, "RIGHT", 6, 0)

    local tplHint = sourceContainer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tplHint:SetPoint("LEFT", tplShowBtn, "RIGHT", 10, 0)
    tplHint:SetText("|cff94a3b8缺省为空白基础模板；选场景后直接改技能名（支持法术书 Shift+点击贴入）|r")

    -- 底部保存按钮（默认使用问号图标，确保按住 mod 实时切换 CD 图标）
    local saveMacroBtn = CreateActionButton(edPanel, "保存并放到动作条（问号图标）", 210, 26, function()
        local slot = KM.SlotById[selectedSlotId]
        if not slot then return end
        local draft = KM:GetSlotDraft(slot)
        local body
        if editorMode == "easy" then
            body = KM:BuildMacroBody(draft.entries, draft.options)
            draft.lastGeneratedBody = body
        else
            body = sourceEdit:GetText() or ""
            draft.lastGeneratedBody = nil
        end
        local ok, msg = KM:SaveSlotMacro(slot, body, draft.isPerChar, true)
        SetStatus(ok, msg)
        KM:RefreshUI()
    end)
    saveMacroBtn:SetPoint("BOTTOMRIGHT", edPanel, "BOTTOMRIGHT", -10, 8)

    local previewNote = edPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    previewNote:SetPoint("BOTTOMLEFT", edPanel, "BOTTOMLEFT", 12, 14)
    previewNote:SetPoint("RIGHT", saveMacroBtn, "LEFT", -10, 0)
    previewNote:SetJustifyH("LEFT")

    -- 内部句柄挂载，供刷新函数调用
    f.widgets = {
        tab1 = tab1,
        tab2 = tab2,
        tab1Btn = tab1Btn,
        tab2Btn = tab2Btn,
        quotaText = quotaText,
        backupBadge = backupBadge,
        col6Btn = col6Btn,
        col7Btn = col7Btn,
        offsetValFs = offsetValFs,
        sideLabel = sideLabel,
        checkboxes = checkboxes,
        infoBody = infoBody,
        slotButtons = slotButtons,
        edHeader = edHeader,
        easyModeBtn = easyModeBtn,
        sourceModeBtn = sourceModeBtn,
        scopeCharBtn = scopeCharBtn,
        scopeGlobalBtn = scopeGlobalBtn,
        charCountFs = charCountFs,
        easyContainer = easyContainer,
        sourceContainer = sourceContainer,
        dropWidgets = dropWidgets,
        optStopCb = optStopCb,
        optAtkCb = optAtkCb,
        optPetCb = optPetCb,
        sourceEdit = sourceEdit,
        previewNote = previewNote,
    }

    mainFrame = f
    return f
end

function KM:UpdateByteCounter()
    if not mainFrame then return end
    local w = mainFrame.widgets
    local slot = self.SlotById[selectedSlotId]
    if not slot then return end

    local body = ""
    if editorMode == "easy" then
        local draft = self:GetSlotDraft(slot)
        body = self:BuildMacroBody(draft.entries, draft.options)
    else
        body = w.sourceEdit:GetText() or ""
    end

    local len = #body
    local color = (len > self.MAX_MACRO_CHARS) and "|cfff87171" or ((len > 220) and "|cfffacc15" or "|cff94a3b8")
    w.charCountFs:SetText(string.format("%s字数：%d / %d 字节|r", color, len, self.MAX_MACRO_CHARS))

    if editorMode == "easy" then
        local oneLine = KM:TruncateUTF8(body:gsub("\n", " | "), 68, "...")
        w.previewNote:SetText("|cff94a3b8预览：|r" .. oneLine)
    else
        w.previewNote:SetText("|cff94a3b8提示：自由编写任意宏命令，保存时自动设为问号图标并同步到动作条。|r")
    end
end

function KM:SyncSourceBoxFromEasyIfEmpty()
    if not mainFrame then return end
    local slot = self.SlotById[selectedSlotId]
    if not slot then return end
    local w = mainFrame.widgets
    local cur = w.sourceEdit:GetText() or ""
    if cur == "" or cur == "#showtooltip" then
        local draft = self:GetSlotDraft(slot)
        local body = self:BuildMacroBody(draft.entries, draft.options)
        if body == "#showtooltip" then
            body = self:GetScenarioTemplate("blank", slot)
        end
        w.sourceEdit:SetText(body)
    end
end

function KM:LoadSelectedSlotIntoEditor()
    if not mainFrame then return end
    local slot = self.SlotById[selectedSlotId]
    if not slot then return end
    local insp = self:InspectActionSlot(slot)
    local draft = self:GetSlotDraft(slot)
    if insp.actionType == "macro" then
        draft.isPerChar = insp.isPerChar
        mainFrame.widgets.sourceEdit:SetText(insp.body or "")
    else
        local body = self:BuildMacroBody(draft.entries, draft.options)
        if body == "#showtooltip" then
            body = self:GetScenarioTemplate("blank", slot)
        end
        mainFrame.widgets.sourceEdit:SetText(body)
    end
end

function KM:RefreshEditorPanel()
    if not mainFrame then return end
    local w = mainFrame.widgets
    local slot = self.SlotById[selectedSlotId]
    if not slot then return end

    local bar = self.BARS[slot.row]
    local keyName = self:GetSlotKey(slot)
    local insp = self:InspectActionSlot(slot)
    local draft = self:GetSlotDraft(slot)

    local curDesc = "（空）"
    if insp.actionType == "macro" then
        curDesc = string.format("当前宏：%s（%s）", insp.name or "未命名", insp.isPerChar and "角色宏" or "通用宏")
    elseif insp.actionType == "spell" or insp.actionType == "item" then
        curDesc = "当前放置：" .. (insp.name or insp.actionType)
    end

    w.edHeader:SetText(string.format("|cff38bdf8%s · 格%d  [%s]|r  %s", bar.label, slot.col, self:FormatKeyDisplay(keyName), curDesc))

    w.easyModeBtn:SetEnabled(editorMode ~= "easy")
    w.sourceModeBtn:SetEnabled(editorMode ~= "source")
    w.scopeCharBtn:SetEnabled(not draft.isPerChar)
    w.scopeGlobalBtn:SetEnabled(draft.isPerChar)

    if editorMode == "easy" then
        w.easyContainer:Show()
        w.sourceContainer:Hide()

        for _, modInfo in ipairs(MOD_SLOTS) do
            local dw = w.dropWidgets[modInfo.key]
            local locked = (slot.kind == "wheel" and modInfo.key == "ctrl")
            local entry = draft.entries[modInfo.key]

            if locked then
                dw.icon:SetTexture("Interface\\Icons\\INV_Misc_Spyglass_03")
                dw.name:SetText("|cff4ade80视角缩放占用|r")
                dw.rankCb:Hide()
                dw.moCb:Hide()
            else
                dw.rankCb:Show()
                dw.moCb:Show()
                if entry and entry.name then
                    dw.icon:SetTexture(entry.icon or QUESTION_ICON_TEXTURE)
                    local suffix = (entry.keepRank and entry.subtext and entry.subtext ~= "") and ("(" .. entry.subtext .. ")") or ""
                    dw.name:SetText(entry.name .. suffix)
                else
                    dw.icon:SetTexture(nil)
                    dw.name:SetText("|cff64748b拖入技能/物品|r")
                end
                dw.rankCb:Refresh()
                dw.moCb:Refresh()
            end
        end

        w.optStopCb:Refresh()
        w.optAtkCb:Refresh()
        w.optPetCb:Refresh()
    else
        w.easyContainer:Hide()
        w.sourceContainer:Show()
    end

    self:UpdateByteCounter()
end

function KM:RefreshUI()
    if not mainFrame or not mainFrame:IsShown() then
        return
    end

    local w = mainFrame.widgets
    local numGlobal, numPerChar, maxGlobal, maxChar = self:GetMacroCounts()
    w.quotaText:SetText(string.format("|cff94a3b8角色宏：%d/%d   通用宏：%d/%d|r", numPerChar, maxChar, numGlobal, maxGlobal))

    w.tab1:SetShown(currentTab == 1)
    w.tab2:SetShown(currentTab == 2)
    w.tab1Btn:SetEnabled(currentTab ~= 1)
    w.tab2Btn:SetEnabled(currentTab ~= 2)

    -- Tab 1 刷新
    if self:HasBindingsBackup() then
        w.backupBadge:SetText("|cff4ade80已备份原始键位与布局，随时可还原|r")
    else
        w.backupBadge:SetText("|cfffacc15尚未备份（首次应用时自动备份）|r")
    end

    local cols = self:GetSetting("columns") or 6
    w.col6Btn:SetEnabled(cols ~= 6)
    w.col7Btn:SetEnabled(cols ~= 7)
    w.offsetValFs:SetText(tostring(self:GetSetting("baseOffsetY") or 44) .. "px")

    local sidePref = self:GetSetting("mouseBackKey") or "AUTO"
    local resolvedSide = self:ResolveMouseBackKey()
    local modeTag = (sidePref == "AUTO") and "自动避让" or "手动指定"
    w.sideLabel:SetText(string.format("条 4 第 1 格鼠标侧键：|cff38bdf8%s|r（%s）", resolvedSide, modeTag))

    for _, cb in ipairs(w.checkboxes) do
        cb:Refresh()
    end

    local conflicts = self:InspectBindingConflicts()
    local sDesc = self:GetSetting("keepSBackpedal") and "S 保留后退" or "S 解放为技能宏格"
    local rDesc = self:GetSetting("keepRightSlots") and "保留 12 格（右侧供鼠标点击）" or string.format("仅显示 %d 列精简矩阵", cols)
    w.infoBody:SetText(string.format(
        "• 第 1 行：~  1  2  3  4  5%s\n" ..
        "• 第 2 行：滚轮↑（Tab保留切目标） Q  [W前进]  E  R  T%s\n" ..
        "• 第 3 行：滚轮↓  [A左平移]  %s  [D右平移]  F  G%s\n" ..
        "• 第 4 行：%s  Z  X  C  V  B%s   |   视角缩放：Ctrl + 滚轮↑/↓\n" ..
        "• 当前模式：%s  |  %s  |  检测到待处理冲突键：%d 项",
        cols == 7 and "  6" or "",
        cols == 7 and "  Y" or "",
        self:GetSetting("keepSBackpedal") and "[S后退]" or "S",
        cols == 7 and "  H" or "",
        resolvedSide,
        cols == 7 and "  N" or "",
        rDesc,
        sDesc,
        #conflicts
    ))

    -- Tab 2 键盘矩阵刷新
    for _, slot in ipairs(self.MATRIX) do
        local sbtn = w.slotButtons[slot.id]
        if sbtn then
            local active = self:IsSlotActive(slot)
            local kind = self:GetEffectiveSlotKind(slot)
            local keyName = self:GetSlotKey(slot)
            local label = (slot.id == "MBACK") and "侧退" or self:FormatKeyDisplay(keyName)
            local insp = self:InspectActionSlot(slot)

            sbtn.keyText:SetText(label)

            if kind == "move" then
                sbtn.iconTex:SetTexture(nil)
                sbtn.subText:SetText("|cff94a3b8" .. (slot.moveLabel or "移动") .. "|r")
                if sbtn.SetBackdropColor then
                    sbtn:SetBackdropColor(0.14, 0.16, 0.20, 0.65)
                    sbtn:SetBackdropBorderColor(0.24, 0.28, 0.34, 0.8)
                end
            elseif not active then
                sbtn.iconTex:SetTexture(nil)
                sbtn.subText:SetText("|cff64748b未开启|r")
                if sbtn.SetBackdropColor then
                    sbtn:SetBackdropColor(0.09, 0.11, 0.15, 0.45)
                    sbtn:SetBackdropBorderColor(0.20, 0.24, 0.30, 0.5)
                end
            else
                sbtn.iconTex:SetTexture(insp.icon or QUESTION_ICON_TEXTURE)
                if insp.actionType == "macro" then
                    local tag = insp.isPerChar and "|cff38bdf8角色宏|r" or "|cff4ade80通用宏|r"
                    sbtn.subText:SetText(tag)
                elseif insp.actionType == "spell" or insp.actionType == "item" then
                    sbtn.subText:SetText("|cfffacc15" .. KM:TruncateUTF8(insp.name or "已放置", 9) .. "|r")
                else
                    sbtn.subText:SetText("|cff64748b空位|r")
                end

                if sbtn.SetBackdropColor then
                    if slot.id == selectedSlotId then
                        sbtn:SetBackdropColor(0.12, 0.26, 0.40, 0.95)
                        sbtn:SetBackdropBorderColor(0.22, 0.74, 0.97, 1)
                    elseif kind == "wheel" or kind == "mousebtn" then
                        sbtn:SetBackdropColor(0.10, 0.20, 0.26, 0.90)
                        sbtn:SetBackdropBorderColor(0.20, 0.52, 0.62, 0.9)
                    else
                        sbtn:SetBackdropColor(0.11, 0.16, 0.24, 0.90)
                        sbtn:SetBackdropBorderColor(0.24, 0.34, 0.48, 0.9)
                    end
                end
            end
        end
    end

    if currentTab == 2 then
        self:RefreshEditorPanel()
    end
end

function KM:SelectTab(tabIdx)
    currentTab = tabIdx
    if tabIdx == 2 then
        self:LoadSelectedSlotIntoEditor()
    end
    self:RefreshUI()
end

function KM:ShowUI(tabIdx)
    local f = BuildMainUI()
    if not f then return end
    if tabIdx then
        currentTab = tabIdx
    end
    f:Show()
    if currentTab == 2 then
        self:LoadSelectedSlotIntoEditor()
    end
    self:RefreshUI()
end

function KM:ToggleUI()
    local f = BuildMainUI()
    if not f then return end
    if f:IsShown() then
        f:Hide()
    else
        self:ShowUI()
    end
end
