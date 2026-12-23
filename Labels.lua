local _, KM = ...

local hookedButtons = {}
local keycapOverlays = {}

local MOVE_SHORT_LABELS = {
    W = "前进",
    A = "左移",
    S = "后退",
    D = "右移",
}

-- 创建纯视觉 3D 机械键帽覆盖层（挂在原生按钮上，EnableMouse=false，零宏位消耗、零战斗 Taint）
local function GetOrCreateKeycapOverlay(btn, slot)
    local btnName = KM:GetSlotButtonName(slot)
    if keycapOverlays[btnName] then
        return keycapOverlays[btnName]
    end
    if not CreateFrame then
        return nil
    end

    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local cap = CreateFrame("Frame", nil, btn, template)
    cap:SetAllPoints(btn)
    cap:EnableMouse(false)
    if btn.GetFrameLevel then
        cap:SetFrameLevel(btn:GetFrameLevel() + 2)
    end

    -- 外层键帽底座（模拟键帽斜面阴影）
    if cap.SetBackdrop then
        cap:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        cap:SetBackdropColor(0.11, 0.14, 0.20, 0.94)
        cap:SetBackdropBorderColor(0.42, 0.54, 0.70, 0.95)
    end

    -- 内层键帽顶面（底部多留 4px 模拟 3D 立体按键厚度）
    local topFace = CreateFrame("Frame", nil, cap, template)
    topFace:SetPoint("TOPLEFT", cap, "TOPLEFT", 3, -2)
    topFace:SetPoint("BOTTOMRIGHT", cap, "BOTTOMRIGHT", -3, 5)
    topFace:EnableMouse(false)
    if topFace.SetBackdrop then
        topFace:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        topFace:SetBackdropColor(0.22, 0.27, 0.36, 0.96)
        topFace:SetBackdropBorderColor(0.55, 0.68, 0.84, 0.70)
    end
    cap.topFace = topFace

    -- 顶部高光细线
    local sheen = topFace:CreateTexture(nil, "ARTWORK")
    sheen:SetColorTexture(0.80, 0.90, 1.0, 0.22)
    sheen:SetPoint("TOPLEFT", topFace, "TOPLEFT", 1, -1)
    sheen:SetPoint("TOPRIGHT", topFace, "TOPRIGHT", -1, -1)
    sheen:SetHeight(2)

    -- 键帽主字母（居中大字：W / A / D）
    local letter = topFace:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    letter:SetPoint("CENTER", topFace, "CENTER", 0, 4)
    if letter.SetTextColor then
        letter:SetTextColor(0.95, 0.98, 1.0, 1.0)
    end
    cap.letter = letter

    -- 键帽底部方向小字（前进 / 左移 / 右移）
    local sub = topFace:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sub:SetPoint("BOTTOM", topFace, "BOTTOM", 0, 2)
    if sub.SetTextColor then
        sub:SetTextColor(0.65, 0.78, 0.92, 0.95)
    end
    -- 略微缩小字号以适配 45x45 按钮宽度
    if sub.GetFont and sub.SetFont then
        local fontPath, _, flags = sub:GetFont()
        if fontPath then
            sub:SetFont(fontPath, 9, flags or "OUTLINE")
        end
    end
    cap.sub = sub

    cap:Hide()
    keycapOverlays[btnName] = cap
    return cap
end

local function UpdateMoveKeycap(btn, slot)
    local btnName = KM:GetSlotButtonName(slot)
    local isMoveSlot = (KM:GetEffectiveSlotKind(slot) == "move") and KM:IsSlotActive(slot)
    local enabled = KM:GetSetting("showMoveKeycaps")
    local actionSlot = KM:GetActionSlotID(slot)
    local hasAction = HasAction and HasAction(actionSlot)

    if isMoveSlot and enabled and not hasAction then
        local cap = GetOrCreateKeycapOverlay(btn, slot)
        if cap then
            cap.letter:SetText(slot.display)
            cap.sub:SetText(MOVE_SHORT_LABELS[slot.display] or slot.moveLabel or "")
            cap:Show()
            -- 显示键帽时隐藏角落默认 HotKey，避免出现两个重叠的 W/A/D
            if btn.HotKey and btn.HotKey.SetText then
                btn.HotKey:SetText("")
            end
            return true
        end
    else
        local existing = keycapOverlays[btnName]
        if existing then
            existing:Hide()
        end
    end
    return false
end

-- 仅修改纯视觉 FontString 与键帽层，绝不碰安全按钮属性，零 Taint 风险
local function FormatButtonHotKey(btn, slot)
    if not btn or not slot then
        return
    end

    -- 优先处理 W / A / D 实体键帽层
    local showedKeycap = UpdateMoveKeycap(btn, slot)
    if showedKeycap then
        return
    end

    if not btn.HotKey then
        return
    end
    if not KM:GetSetting("shortenKeyLabels") then
        return
    end
    if not KM:IsSlotActive(slot) then
        return
    end

    local kind = KM:GetEffectiveSlotKind(slot)
    if kind == "move" then
        -- 关闭键帽但开启角标美化时，保留极淡角落字母
        local actionSlot = KM:GetActionSlotID(slot)
        local hasAction = HasAction and HasAction(actionSlot)
        if not hasAction then
            btn.HotKey:SetText(slot.display)
            if btn.HotKey.SetVertexColor then
                btn.HotKey:SetVertexColor(0.55, 0.55, 0.55, 0.75)
            end
            if btn.HotKey.Show then
                btn.HotKey:Show()
            end
        end
        return
    end

    local cmd = KM:GetSlotBindingCommand(slot)
    local boundKey = GetBindingKey and GetBindingKey(cmd)
    if not boundKey or boundKey == "" then
        return
    end

    local customText = nil
    if boundKey == "MOUSEWHEELUP" then
        customText = "滚↑"
    elseif boundKey == "MOUSEWHEELDOWN" then
        customText = "滚↓"
    elseif boundKey == "`" then
        customText = "~"
    elseif slot.id == "MBACK" and (boundKey == "BUTTON4" or boundKey == "BUTTON5") then
        customText = "侧退"
    elseif boundKey == "BUTTON4" then
        customText = "侧4"
    elseif boundKey == "BUTTON5" then
        customText = "侧5"
    elseif boundKey == "BUTTON3" then
        customText = "中键"
    end

    if customText then
        btn.HotKey:SetText(customText)
        if btn.HotKey.SetVertexColor then
            btn.HotKey:SetVertexColor(0.92, 0.96, 1.0, 1.0)
        end
        if btn.HotKey.Show then
            btn.HotKey:Show()
        end
    end
end

function KM:GetKeycapOverlayForTest(btnName)
    return keycapOverlays[btnName]
end

function KM:RefreshKeyLabels()
    for _, slot in ipairs(self.MATRIX) do
        local btnName = self:GetSlotButtonName(slot)
        local btn = _G and _G[btnName]
        if btn then
            FormatButtonHotKey(btn, slot)
        end
    end
end

function KM:InitKeyLabelHooks()
    if not hooksecurefunc then
        return
    end

    for _, slot in ipairs(self.MATRIX) do
        local btnName = self:GetSlotButtonName(slot)
        local btn = _G and _G[btnName]
        if btn and not hookedButtons[btnName] then
            hookedButtons[btnName] = true
            if btn.UpdateHotkeys then
                hooksecurefunc(btn, "UpdateHotkeys", function(selfBtn)
                    FormatButtonHotKey(selfBtn, slot)
                end)
            end
        end
    end

    -- 兼容旧式全局函数 ActionButton_UpdateHotkeys
    if type(ActionButton_UpdateHotkeys) == "function" and not hookedButtons.__global then
        hookedButtons.__global = true
        hooksecurefunc("ActionButton_UpdateHotkeys", function(selfBtn)
            if not selfBtn or not selfBtn.GetName then
                return
            end
            local name = selfBtn:GetName()
            for _, slot in ipairs(KM.MATRIX) do
                if KM:GetSlotButtonName(slot) == name then
                    FormatButtonHotKey(selfBtn, slot)
                    break
                end
            end
        end)
    end

    self:RefreshKeyLabels()
end
