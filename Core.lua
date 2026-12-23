local addonName, KM = ...
local L = KM.L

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
            local _, msgL = KM:ApplyLayout()
            local _, msgB = KM:ApplyBindings()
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
            KM:Print(L.HELP_HEADER)
            KM:Print(L.HELP_KM)
            KM:Print(L.HELP_MACROS)
            KM:Print(L.HELP_APPLY)
            KM:Print(L.HELP_RESTORE)
        end
    end
end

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
                KM:Print(string.format(L.WELCOME, KM.Version))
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
