local _, KM = ...
local L = KM.L

local QUESTION_ICON = "INV_MISC_QUESTIONMARK"
local QUESTION_ICON_TEXTURE = 134400

local function IsInCombat()
    return InCombatLockdown and InCombatLockdown()
end

local function Trim(s)
    if type(s) ~= "string" then
        return ""
    end
    return s:match("^%s*(.-)%s*$") or ""
end

KM.MACRO_SCENARIOS = {
    {
        id = "blank",
        title = L.SC_BLANK_TITLE,
        tip = L.SC_BLANK_TIP,
        build = function() return L.SC_BLANK_BODY end,
    },
    {
        id = "multi_mod",
        title = L.SC_MULTI_MOD_TITLE,
        tip = L.SC_MULTI_MOD_TIP,
        build = function(slot)
            if slot and slot.kind == "wheel" then
                return L.SC_MULTI_MOD_WHEEL
            end
            return L.SC_MULTI_MOD_NORMAL
        end,
    },
    {
        id = "rank_combo",
        title = L.SC_RANK_TITLE,
        tip = L.SC_RANK_TIP,
        build = function() return L.SC_RANK_BODY end,
    },
    {
        id = "harm_help",
        title = L.SC_HARM_HELP_TITLE,
        tip = L.SC_HARM_HELP_TIP,
        build = function() return L.SC_HARM_HELP_BODY end,
    },
    {
        id = "mouseover",
        title = L.SC_MOUSEOVER_TITLE,
        tip = L.SC_MOUSEOVER_TIP,
        build = function() return L.SC_MOUSEOVER_BODY end,
    },
    {
        id = "cursor",
        title = L.SC_CURSOR_TITLE,
        tip = L.SC_CURSOR_TIP,
        build = function() return L.SC_CURSOR_BODY end,
    },
    {
        id = "anti_toggle",
        title = L.SC_ANTITOGGLE_TITLE,
        tip = L.SC_ANTITOGGLE_TIP,
        build = function() return L.SC_ANTITOGGLE_BODY end,
    },
    {
        id = "nochannel",
        title = L.SC_NOCHAN_TITLE,
        tip = L.SC_NOCHAN_TIP,
        build = function() return L.SC_NOCHAN_BODY end,
    },
    {
        id = "sequence",
        title = L.SC_SEQ_TITLE,
        tip = L.SC_SEQ_TIP,
        build = function() return L.SC_SEQ_BODY end,
    },
    {
        id = "burst",
        title = L.SC_BURST_TITLE,
        tip = L.SC_BURST_TIP,
        build = function() return L.SC_BURST_BODY end,
    },
    {
        id = "stopcast",
        title = L.SC_STOPCAST_TITLE,
        tip = L.SC_STOPCAST_TIP,
        build = function() return L.SC_STOPCAST_BODY end,
    },
}

KM.MacroScenarioById = {}
for _, sc in ipairs(KM.MACRO_SCENARIOS) do
    KM.MacroScenarioById[sc.id] = sc
end

function KM:GetScenarioTemplate(scenarioId, slot)
    local sc = self.MacroScenarioById[scenarioId] or self.MACRO_SCENARIOS[1]
    return sc.build(slot), sc
end

function KM:GetMacroCounts()
    local numGlobal, numPerChar = 0, 0
    if GetNumMacros then
        numGlobal, numPerChar = GetNumMacros()
    end
    return numGlobal or 0, numPerChar or 0, self.MAX_ACCOUNT_MACROS, self.MAX_CHARACTER_MACROS
end

function KM:GetDefaultMacroName(slot)
    return self.MacroPrefix .. slot.id
end

function KM:InspectActionSlot(slot)
    local actionSlot = self:GetActionSlotID(slot)
    local result = {
        slot = slot,
        actionSlot = actionSlot,
        actionType = "empty",
        name = nil,
        icon = nil,
        body = nil,
        macroIndex = nil,
        isPerChar = nil,
    }

    if not GetActionInfo then
        return result
    end

    local actionType, id, subType = GetActionInfo(actionSlot)
    local texture = GetActionTexture and GetActionTexture(actionSlot) or nil

    if not actionType then
        return result
    end

    result.actionType = actionType
    result.id = id
    result.subType = subType
    result.icon = texture

    if actionType == "macro" and GetMacroInfo then
        local mName, mIcon, mBody = GetMacroInfo(id)
        result.macroIndex = id
        result.name = mName
        result.icon = texture or mIcon or QUESTION_ICON_TEXTURE
        result.body = mBody or ""
        result.isPerChar = (type(id) == "number" and id > self.MAX_ACCOUNT_MACROS)
    elseif actionType == "spell" then
        local sName, sIcon, sRank = self:GetSpellInfoCompat(id)
        result.name = sName
        result.icon = texture or sIcon
        result.subtext = sRank
    elseif actionType == "item" then
        local iName, iIcon = self:GetItemInfoCompat(id)
        result.name = iName
        result.icon = texture or iIcon
    end

    return result
end

local function FormatCastClause(modKey, entry)
    if not entry or not entry.name or Trim(entry.name) == "" then
        return nil
    end

    local targetName = Trim(entry.name)
    if entry.kind == "spell" and entry.keepRank and entry.subtext and entry.subtext ~= "" then
        targetName = targetName .. "(" .. entry.subtext .. ")"
    end

    if modKey == "none" then
        if entry.mouseover then
            return "[@mouseover,exists,nodead][] " .. targetName
        else
            return targetName
        end
    else
        local modCond = "mod:" .. modKey
        if entry.mouseover then
            return string.format("[@mouseover,exists,nodead,%s][%s] %s", modCond, modCond, targetName)
        else
            return string.format("[%s] %s", modCond, targetName)
        end
    end
end

function KM:BuildMacroBody(entries, options)
    entries = entries or {}
    options = options or {}

    local lines = { "#showtooltip" }
    if options.stopcasting then
        table.insert(lines, "/stopcasting")
    end
    if options.startattack then
        table.insert(lines, "/startattack")
    end
    if options.petattack then
        table.insert(lines, "/petattack")
    end

    local order = { "shift", "ctrl", "alt", "none" }
    local clauses = {}
    local hasItem = false

    for _, modKey in ipairs(order) do
        local entry = entries[modKey]
        if entry and entry.name and Trim(entry.name) ~= "" then
            if entry.kind == "item" then
                hasItem = true
            end
            local clause = FormatCastClause(modKey, entry)
            if clause then
                table.insert(clauses, clause)
            end
        end
    end

    if #clauses > 0 then
        local verb = hasItem and "/use " or "/cast "
        table.insert(lines, verb .. table.concat(clauses, "; "))
    end

    local body = table.concat(lines, "\n")
    if #body > self.MAX_MACRO_CHARS then
        body = body:gsub("\n/cast ", "\n/use ")
        body = body:gsub(",nodead", "")
    end

    return body, #body, (#body > self.MAX_MACRO_CHARS)
end

function KM:GetSlotDraft(slot)
    if not self.charDB then
        self:InitDB()
    end
    local prefs = self.charDB.slotPrefs[slot.id]
    if type(prefs) ~= "table" then
        prefs = {
            entries = {},
            options = {
                stopcasting = false,
                startattack = false,
                petattack = false,
            },
            lastGeneratedBody = nil,
            isPerChar = true,
        }
        self.charDB.slotPrefs[slot.id] = prefs
    end
    prefs.entries = prefs.entries or {}
    prefs.options = prefs.options or {}
    return prefs
end

function KM:ShouldOpenSourceMode(slot, inspection)
    if not inspection or inspection.actionType ~= "macro" then
        return false
    end
    local body = Trim(inspection.body or "")
    if body == "" then
        return false
    end
    local draft = self:GetSlotDraft(slot)
    if draft.lastGeneratedBody and Trim(draft.lastGeneratedBody) == body then
        return false
    end
    return true
end

function KM:ReadCursorEntry()
    if not GetCursorInfo then
        return nil, L.ERR_CURSOR_API
    end
    local infoType, arg1, arg2, arg3 = GetCursorInfo()
    if not infoType then
        return nil, L.ERR_CURSOR_EMPTY
    end

    local entry = nil
    if infoType == "spell" then
        local spellID = arg3
        if not spellID then
            if C_SpellBook and C_SpellBook.GetSpellBookItemInfo then
                local sbInfo = C_SpellBook.GetSpellBookItemInfo(arg1, Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0)
                spellID = sbInfo and (sbInfo.actionID or sbInfo.spellID)
            elseif GetSpellBookItemInfo then
                local _, id = GetSpellBookItemInfo(arg1, arg2)
                spellID = id
            end
        end
        local name, icon, subtext = self:GetSpellInfoCompat(spellID or arg1)
        if name then
            entry = {
                kind = "spell",
                id = spellID,
                name = name,
                icon = icon,
                subtext = subtext,
                keepRank = false,
                mouseover = false,
            }
        end
    elseif infoType == "item" then
        local itemID = arg1
        local name, icon = self:GetItemInfoCompat(itemID)
        if name then
            entry = {
                kind = "item",
                id = itemID,
                name = name,
                icon = icon,
                subtext = nil,
                keepRank = false,
                mouseover = false,
            }
        end
    elseif infoType == "petaction" then
        return nil, L.ERR_CURSOR_PET
    else
        return nil, L.ERR_CURSOR_UNSUPPORTED
    end

    if entry and ClearCursor then
        ClearCursor()
    end
    if not entry then
        return nil, L.ERR_CURSOR_NO_NAME
    end
    return entry
end

function KM:FindMacroByName(macroName, isPerChar)
    if not GetMacroInfo then
        return nil
    end
    local numGlobal, numPerChar = self:GetMacroCounts()
    local startIdx, endIdx
    if isPerChar then
        startIdx = self.MAX_ACCOUNT_MACROS + 1
        endIdx = self.MAX_ACCOUNT_MACROS + numPerChar
    else
        startIdx = 1
        endIdx = numGlobal
    end

    for idx = startIdx, endIdx do
        local name = GetMacroInfo(idx)
        if name == macroName then
            return idx
        end
    end
    return nil
end

function KM:SaveSlotMacro(slot, body, isPerChar, useQuestionIcon, customName)
    if IsInCombat() then
        return false, L.ERR_IN_COMBAT_MACRO
    end
    if not (CreateMacro and EditMacro and PickupMacro and PlaceAction) then
        return false, L.ERR_NO_MACRO_API
    end

    body = body or ""
    if #body > self.MAX_MACRO_CHARS then
        return false, string.format(L.ERR_MACRO_TOO_LONG, #body, self.MAX_MACRO_CHARS)
    end
    if Trim(body) == "" then
        return false, L.ERR_MACRO_EMPTY
    end

    local inspection = self:InspectActionSlot(slot)
    local actionSlot = inspection.actionSlot
    local macroIndex = nil
    local targetName = (customName and Trim(customName) ~= "") and self:TruncateUTF8(Trim(customName), 16) or self:GetDefaultMacroName(slot)
    local iconToUse = (useQuestionIcon ~= false) and QUESTION_ICON or nil

    if inspection.actionType == "macro" and inspection.macroIndex and inspection.isPerChar == isPerChar then
        macroIndex = inspection.macroIndex
        local keepName = inspection.name or targetName
        EditMacro(macroIndex, keepName, iconToUse, body)
        return true, string.format(L.MSG_MACRO_UPDATED, keepName, #body, self.MAX_MACRO_CHARS), macroIndex
    end

    macroIndex = self:FindMacroByName(targetName, isPerChar)
    if macroIndex then
        EditMacro(macroIndex, targetName, iconToUse, body)
    else
        local numGlobal, numPerChar, maxGlobal, maxChar = self:GetMacroCounts()
        if isPerChar and numPerChar >= maxChar then
            return false, string.format(L.ERR_CHAR_MACROS_FULL, numPerChar, maxChar)
        end
        if (not isPerChar) and numGlobal >= maxGlobal then
            return false, string.format(L.ERR_GLOBAL_MACROS_FULL, numGlobal, maxGlobal)
        end

        macroIndex = CreateMacro(targetName, iconToUse or QUESTION_ICON, body, isPerChar and 1 or nil)
        if not macroIndex then
            return false, L.ERR_MACRO_CREATE_FAIL
        end
    end

    if ClearCursor then
        ClearCursor()
    end
    PickupMacro(macroIndex)
    PlaceAction(actionSlot)
    if ClearCursor then
        ClearCursor()
    end

    if self.RefreshKeyLabels then
        self:RefreshKeyLabels()
    end

    local scopeText = isPerChar and L.SCOPE_CHAR or L.SCOPE_GLOBAL
    return true, string.format(L.MSG_MACRO_SAVED, self.BARS[slot.row].label, slot.col, scopeText, #body, self.MAX_MACRO_CHARS), macroIndex
end
