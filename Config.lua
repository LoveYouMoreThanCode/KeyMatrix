local addonName, KM = ...
local L = KM.L

local function ReadAddonVersion()
    local raw = nil
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        raw = C_AddOns.GetAddOnMetadata(addonName, "Version")
    elseif GetAddOnMetadata then
        raw = GetAddOnMetadata(addonName, "Version")
    end
    if not raw or raw == "" or raw == "@project-version@" then
        return "1.0.0"
    end
    return raw
end

KM.AddonName = addonName
KM.Version = ReadAddonVersion()
KM.LayoutName = L.LAYOUT_NAME
KM.MacroPrefix = "KM_"

KM.MAX_ACCOUNT_MACROS = MAX_ACCOUNT_MACROS or 120
KM.MAX_CHARACTER_MACROS = MAX_CHARACTER_MACROS or 18
KM.MAX_MACRO_CHARS = 255

-- 4-row action bar mapping to native Blizzard systems
-- Row 1 (Top): MainActionBar
-- Row 2: MultiBarBottomLeft
-- Row 3: MultiBarBottomRight
-- Row 4 (Bottom): MultiBarRight
KM.BARS = {
    [1] = {
        row = 1,
        label = string.format(L.BAR_LABEL, 1),
        systemIndex = 1,
        proxySetting = nil,
        bindingPrefix = "ACTIONBUTTON",
        buttonPrefix = "ActionButton",
        slotOffset = 0, -- slots 1..12
    },
    [2] = {
        row = 2,
        label = string.format(L.BAR_LABEL, 2),
        systemIndex = 2,
        proxySetting = "PROXY_SHOW_ACTIONBAR_2",
        bindingPrefix = "MULTIACTIONBAR1BUTTON",
        buttonPrefix = "MultiBarBottomLeftButton",
        slotOffset = 60, -- slots 61..72
    },
    [3] = {
        row = 3,
        label = string.format(L.BAR_LABEL, 3),
        systemIndex = 3,
        proxySetting = "PROXY_SHOW_ACTIONBAR_3",
        bindingPrefix = "MULTIACTIONBAR2BUTTON",
        buttonPrefix = "MultiBarBottomRightButton",
        slotOffset = 48, -- slots 49..60
    },
    [4] = {
        row = 4,
        label = string.format(L.BAR_LABEL, 4),
        systemIndex = 4,
        proxySetting = "PROXY_SHOW_ACTIONBAR_4",
        bindingPrefix = "MULTIACTIONBAR3BUTTON",
        buttonPrefix = "MultiBarRightButton",
        slotOffset = 24, -- slots 25..36
    },
}

-- 4-row x 7-column physical keyboard-mirrored matrix
-- tier = 6: standard left-hand 6 columns (through 5/T/G/B)
-- tier = 7: large-hand 7th column (6/Y/H/N)
KM.MATRIX = {
    -- Row 1: ~ 1 2 3 4 5 [6]
    { row = 1, col = 1, id = "TILDE", key = "`", display = "~", kind = "macro", tier = 6 },
    { row = 1, col = 2, id = "1", key = "1", display = "1", kind = "macro", tier = 6 },
    { row = 1, col = 3, id = "2", key = "2", display = "2", kind = "macro", tier = 6 },
    { row = 1, col = 4, id = "3", key = "3", display = "3", kind = "macro", tier = 6 },
    { row = 1, col = 5, id = "4", key = "4", display = "4", kind = "macro", tier = 6 },
    { row = 1, col = 6, id = "5", key = "5", display = "5", kind = "macro", tier = 6 },
    { row = 1, col = 7, id = "6", key = "6", display = "6", kind = "macro", tier = 7 },

    -- Row 2: WheelUp Q [W Forward] E R T [Y]
    { row = 2, col = 1, id = "MWU", key = "MOUSEWHEELUP", display = L.KEY_MWU, kind = "wheel", cameraCtrl = "CAMERAZOOMIN", tier = 6 },
    { row = 2, col = 2, id = "Q", key = "Q", display = "Q", kind = "macro", tier = 6 },
    { row = 2, col = 3, id = "W", key = "W", display = "W", kind = "move", command = "MOVEFORWARD", moveLabel = L.MOVE_DESC_W, tier = 6 },
    { row = 2, col = 4, id = "E", key = "E", display = "E", kind = "macro", tier = 6 },
    { row = 2, col = 5, id = "R", key = "R", display = "R", kind = "macro", tier = 6 },
    { row = 2, col = 6, id = "T", key = "T", display = "T", kind = "macro", tier = 6 },
    { row = 2, col = 7, id = "Y", key = "Y", display = "Y", kind = "macro", tier = 7 },

    -- Row 3: WheelDown [A StrafeLeft] S [D StrafeRight] F G [H]
    { row = 3, col = 1, id = "MWD", key = "MOUSEWHEELDOWN", display = L.KEY_MWD, kind = "wheel", cameraCtrl = "CAMERAZOOMOUT", tier = 6 },
    { row = 3, col = 2, id = "A", key = "A", display = "A", kind = "move", command = "STRAFELEFT", moveLabel = L.MOVE_DESC_A, tier = 6 },
    { row = 3, col = 3, id = "S", key = "S", display = "S", kind = "macro", optionalMove = "MOVEBACKWARD", moveLabel = L.MOVE_DESC_S, tier = 6 },
    { row = 3, col = 4, id = "D", key = "D", display = "D", kind = "move", command = "STRAFERIGHT", moveLabel = L.MOVE_DESC_D, tier = 6 },
    { row = 3, col = 5, id = "F", key = "F", display = "F", kind = "macro", tier = 6 },
    { row = 3, col = 6, id = "G", key = "G", display = "G", kind = "macro", tier = 6 },
    { row = 3, col = 7, id = "H", key = "H", display = "H", kind = "macro", tier = 7 },

    -- Row 4: Mouse Back Z X C V B [N]
    { row = 4, col = 1, id = "MBACK", key = "AUTO_SIDE", display = L.KEY_MBACK, kind = "mousebtn", tier = 6 },
    { row = 4, col = 2, id = "Z", key = "Z", display = "Z", kind = "macro", tier = 6 },
    { row = 4, col = 3, id = "X", key = "X", display = "X", kind = "macro", tier = 6 },
    { row = 4, col = 4, id = "C", key = "C", display = "C", kind = "macro", tier = 6 },
    { row = 4, col = 5, id = "V", key = "V", display = "V", kind = "macro", tier = 6 },
    { row = 4, col = 6, id = "B", key = "B", display = "B", kind = "macro", tier = 6 },
    { row = 4, col = 7, id = "N", key = "N", display = "N", kind = "macro", tier = 7 },
}

KM.SlotById = {}
KM.SlotByPos = {}
for _, slot in ipairs(KM.MATRIX) do
    KM.SlotById[slot.id] = slot
    KM.SlotByPos[slot.row] = KM.SlotByPos[slot.row] or {}
    KM.SlotByPos[slot.row][slot.col] = slot
end

KM.SYSTEM_KEY_MIGRATIONS = {
    { command = "OPENALLBAGS", key = "I" },
    { command = "TOGGLECHARACTER0", key = "U" },
    { command = "REPLY", key = "BACKSPACE" },
    { command = "NAMEPLATES", key = "F2" },
    { command = "TOGGLEUI", key = "CTRL-ALT-Z" },
}

KM.DEFAULTS = {
    columns = 6,
    keepRightSlots = true,
    keepSBackpedal = false,
    mouseBackKey = "AUTO",
    clearModifierConflicts = true,
    disableAltSelfCast = true,
    preventShiftDrag = true,
    migrateSystemKeys = false,
    shortenKeyLabels = true,
    showMoveKeycaps = true,
    baseOffsetY = 44,
    verticalGap = 2,
    minimapAngle = 215,
}

-- UTF-8 safe truncation (never cuts mid-multibyte character)
function KM:TruncateUTF8(str, maxBytes, suffix)
    if type(str) ~= "string" then
        return ""
    end
    if #str <= maxBytes then
        return str
    end
    suffix = suffix or ""
    local limit = maxBytes - #suffix
    if limit <= 0 then
        return suffix:sub(1, maxBytes)
    end
    local i = 1
    local lastGood = 0
    while i <= #str do
        local c = string.byte(str, i)
        local charLen = 1
        if c >= 0xF0 then
            charLen = 4
        elseif c >= 0xE0 then
            charLen = 3
        elseif c >= 0xC0 then
            charLen = 2
        end
        if (i + charLen - 1) > limit then
            break
        end
        lastGood = i + charLen - 1
        i = i + charLen
    end
    return str:sub(1, lastGood) .. suffix
end

function KM:DeepCopy(src)
    if type(src) ~= "table" then
        return src
    end
    local dst = {}
    for k, v in pairs(src) do
        dst[k] = self:DeepCopy(v)
    end
    return dst
end

function KM:InitDB()
    if type(KeyMatrixDB) ~= "table" then
        KeyMatrixDB = {}
    end
    if type(KeyMatrixDB.settings) ~= "table" then
        KeyMatrixDB.settings = {}
    end
    for k, v in pairs(self.DEFAULTS) do
        if KeyMatrixDB.settings[k] == nil then
            KeyMatrixDB.settings[k] = v
        end
    end
    if type(KeyMatrixCharDB) ~= "table" then
        KeyMatrixCharDB = {}
    end
    if type(KeyMatrixCharDB.slotPrefs) ~= "table" then
        KeyMatrixCharDB.slotPrefs = {}
    end
    self.db = KeyMatrixDB
    self.charDB = KeyMatrixCharDB
end

function KM:GetSetting(key)
    if self.db and self.db.settings and self.db.settings[key] ~= nil then
        return self.db.settings[key]
    end
    return self.DEFAULTS[key]
end

function KM:SetSetting(key, value)
    if not self.db then
        self:InitDB()
    end
    self.db.settings[key] = value
end

-- Auto-resolve Bar 4 Slot 1 side mouse button while avoiding TOGGLEAUTORUN
function KM:ResolveMouseBackKey()
    local pref = self:GetSetting("mouseBackKey")
    if pref and pref ~= "AUTO" and pref ~= "" then
        return pref
    end
    if GetBindingAction then
        local b4 = GetBindingAction("BUTTON4")
        local b5 = GetBindingAction("BUTTON5")
        if b4 == "TOGGLEAUTORUN" and b5 ~= "TOGGLEAUTORUN" then
            return "BUTTON5"
        end
        if b5 == "TOGGLEAUTORUN" and b4 ~= "TOGGLEAUTORUN" then
            return "BUTTON4"
        end
    end
    if IsMacClient and IsMacClient() then
        return "BUTTON5"
    end
    return "BUTTON4"
end

function KM:GetEffectiveSlotKind(slot)
    if slot.id == "S" and self:GetSetting("keepSBackpedal") then
        return "move"
    end
    return slot.kind
end

function KM:GetSlotKey(slot)
    if slot.key == "AUTO_SIDE" then
        return self:ResolveMouseBackKey()
    end
    return slot.key
end

function KM:GetSlotBindingCommand(slot)
    local bar = self.BARS[slot.row]
    return bar.bindingPrefix .. tostring(slot.col)
end

function KM:GetSlotButtonName(slot)
    local bar = self.BARS[slot.row]
    return bar.buttonPrefix .. tostring(slot.col)
end

function KM:GetActionSlotID(slot)
    local btnName = self:GetSlotButtonName(slot)
    local btn = _G and _G[btnName]
    if btn and type(btn.action) == "number" and btn.action > 0 then
        return btn.action
    end
    local bar = self.BARS[slot.row]
    return bar.slotOffset + slot.col
end

function KM:IsSlotActive(slot)
    return slot.tier <= (self:GetSetting("columns") or 6)
end

function KM:FormatKeyDisplay(key)
    if not key or key == "" then
        return ""
    end
    local map = {
        ["`"] = "~",
        ["MOUSEWHEELUP"] = L.KEY_MWU,
        ["MOUSEWHEELDOWN"] = L.KEY_MWD,
        ["BUTTON3"] = L.KEY_MB3,
        ["BUTTON4"] = L.KEY_MB4,
        ["BUTTON5"] = L.KEY_MB5,
        ["BACKSPACE"] = "BS",
    }
    return map[key] or key
end

function KM:Print(msg)
    local prefix = "|cff38bdf8[KeyMatrix]|r "
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(prefix .. tostring(msg))
    else
        print("[KeyMatrix] " .. tostring(msg))
    end
end

function KM:GetSpellInfoCompat(spellIDOrName)
    if not spellIDOrName then
        return nil, nil, nil, nil
    end
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(spellIDOrName)
        if info then
            local subtext = nil
            if C_Spell.GetSpellSubtext then
                subtext = C_Spell.GetSpellSubtext(info.spellID or spellIDOrName)
            elseif GetSpellSubtext then
                subtext = GetSpellSubtext(info.spellID or spellIDOrName)
            end
            return info.name, info.iconID, subtext, info.spellID
        end
    elseif GetSpellInfo then
        local name, rank, icon, _, _, _, spellID = GetSpellInfo(spellIDOrName)
        if name then
            local subtext = rank
            if (not subtext or subtext == "") and GetSpellSubtext then
                subtext = GetSpellSubtext(spellID or spellIDOrName)
            end
            return name, icon, subtext, spellID
        end
    end
    return nil, nil, nil, nil
end

function KM:GetItemInfoCompat(itemIDOrLink)
    if not itemIDOrLink then
        return nil, nil
    end
    if C_Item and C_Item.GetItemInfo then
        local name, _, _, _, _, _, _, _, _, icon = C_Item.GetItemInfo(itemIDOrLink)
        if name then
            return name, icon
        end
    elseif GetItemInfo then
        local name, _, _, _, _, _, _, _, _, icon = GetItemInfo(itemIDOrLink)
        if name then
            return name, icon
        end
    end
    if C_Item and C_Item.GetItemNameByID and type(itemIDOrLink) == "number" then
        local name = C_Item.GetItemNameByID(itemIDOrLink)
        local icon = C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemIDOrLink)
        return name, icon
    end
    return nil, nil
end
