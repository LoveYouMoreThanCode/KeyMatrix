local addonName, KM = ...

-- 注册斜杠命令 /km 与 /keymatrix
local function RegisterSlashCommands()
    SLASH_KEYMATRIX1 = "/km"
    SLASH_KEYMATRIX2 = "/keymatrix"
    SlashCmdList["KEYMATRIX"] = function(input)
        local cmd = (input or ""):lower():match("^%s*(%S*)")
        if cmd == "" or cmd == "ui" or cmd == "config" then
            KM:ToggleUI()
        elseif cmd == "macros" or cmd == "macro" or cmd == "m" then
            KM:ShowUI(2)
        elseif cmd == "apply" then
            local okL, msgL = KM:ApplyLayout()
            local okB, msgB = KM:ApplyBindings()
            KM:Print(msgL)
            KM:Print(msgB)
        elseif cmd == "layout" then
            local _, msg = KM:ApplyLayout()
            KM:Print(msg)
        elseif cmd == "bind" or cmd == "bindings" then
            local _, msg = KM:ApplyBindings()
            KM:Print(msg)
        elseif cmd == "restore" then
            local _, msgB = KM:RestoreBindings()
            local _, msgL = KM:RestoreLayout()
            KM:Print(msgB)
            KM:Print(msgL)
        else
            KM:Print("可用命令：")
            KM:Print("  /km         - 打开主界面（布局与键位设置）")
            KM:Print("  /km macros  - 直接打开 4 行键盘宏助手")
            KM:Print("  /km apply   - 一键应用 4 行布局与无冲突键位（首次自动备份）")
            KM:Print("  /km restore - 一键无损还原原始键位与编辑模式布局")
        end
    end
end

-- 事件分发器
if CreateFrame then
    local eventFrame = CreateFrame("Frame", "KeyMatrixEventFrame")
    eventFrame:RegisterEvent("ADDON_LOADED")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("UPDATE_BINDINGS")
    eventFrame:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
    eventFrame:RegisterEvent("UPDATE_MACROS")

    eventFrame:SetScript("OnEvent", function(_, event, arg1)
        if event == "ADDON_LOADED" and arg1 == addonName then
            KM:InitDB()
            RegisterSlashCommands()
        elseif event == "ADDON_LOADED" and arg1 == "Blizzard_MacroUI" then
            KM:InitNativeMacroHelper()
        elseif event == "PLAYER_ENTERING_WORLD" then
            KM:InitDB()
            KM:InitMinimapButton()
            KM:InitKeyLabelHooks()
            KM:InitNativeMacroHelper()
            if not KM._welcomed then
                KM._welcomed = true
                KM:Print("已加载 v" .. KM.Version .. "，输入 |cff38bdf8/km|r 或点击小地图图标打开面板。")
            end
        elseif event == "UPDATE_BINDINGS" then
            KM:RefreshKeyLabels()
            KM:RefreshUI()
        elseif event == "ACTIONBAR_SLOT_CHANGED" or event == "UPDATE_MACROS" then
            KM:RefreshKeyLabels()
            KM:RefreshUI()
        end
    end)
end
