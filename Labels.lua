local _, KM = ...
local L = KM.L

local hookedButtons = {}
local keycapOverlays = {}

local MOVE_SHORT_LABELS = {
    W = L.MOVE_W,
    A = L.MOVE_A,
    S = L.MOVE_S,
    D = L.MOVE_D,
}

-- Pure-visual 3D sculpted keycap overlay on W/A/D slots (0 macro slots used, EnableMouse=false, zero taint)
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

    if cap.SetBackdrop then
        cap:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        cap:SetBackdropColor(0.11, 0.14, 0.20, 0.94)
        cap:SetBackdropBorderColor(0.42, 0.54, 0.70, 0.95)
    end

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

    local sheen = topFace:CreateTexture(nil, "ARTWORK")
    sheen:SetColorTexture(0.80, 0.90, 1.0, 0.22)
    sheen:SetPoint("TOPLEFT", topFace, "TOPLEFT", 1, -1)
    sheen:SetPoint("TOPRIGHT", topFace, "TOPRIGHT", -1, -1)
    sheen:SetHeight(2)

    local letter = topFace:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    letter:SetPoint("CENTER", topFace, "CENTER", 0, 4)
    if letter.SetTextColor then
        letter:SetTextColor(0.95, 0.98, 1.0, 1.0)
    end
    cap.letter = letter

    local sub = topFace:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sub:SetPoint("BOTTOM", topFace, "BOTTOM", 0, 2)
    if sub.SetTextColor then
        sub:SetTextColor(0.65, 0.78, 0.92, 0.95)
    end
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

local function FormatButtonHotKey(btn, slot)
    if not btn or not slot then
        return
    end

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
        customText = L.KEY_MWU
    elseif boundKey == "MOUSEWHEELDOWN" then
        customText = L.KEY_MWD
    elseif boundKey == "`" then
        customText = "~"
    elseif slot.id == "MBACK" and (boundKey == "BUTTON4" or boundKey == "BUTTON5") then
        customText = L.KEY_MBACK
    elseif boundKey == "BUTTON4" then
        customText = L.KEY_MB4
    elseif boundKey == "BUTTON5" then
        customText = L.KEY_MB5
    elseif boundKey == "BUTTON3" then
        customText = L.KEY_MB3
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
