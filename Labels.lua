local _, KM = ...

local hookedButtons = {}

-- 仅修改纯视觉 FontString（HotKey 文本），绝不碰安全按钮属性，零 Taint 风险
local function FormatButtonHotKey(btn, slot)
    if not btn or not btn.HotKey or not slot then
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
        -- 移动锚点格如果为空，显示极淡的字母锚点（W / A / D），帮助眼睛与键盘对齐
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
