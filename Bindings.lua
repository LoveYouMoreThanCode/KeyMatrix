local _, KM = ...
local L = KM.L

local function IsInCombat()
    return InCombatLockdown and InCombatLockdown()
end

local function GetCVarCompat(name)
    if C_CVar and C_CVar.GetCVar then
        return C_CVar.GetCVar(name)
    elseif GetCVar then
        return GetCVar(name)
    end
    return nil
end

local function SetCVarCompat(name, value)
    if C_CVar and C_CVar.SetCVar then
        return pcall(C_CVar.SetCVar, name, tostring(value))
    elseif SetCVar then
        return pcall(SetCVar, name, tostring(value))
    end
    return false
end

local function ClearCommandBindings(command)
    if not GetBindingKey or not SetBinding then
        return
    end
    local keys = { GetBindingKey(command) }
    for _, key in ipairs(keys) do
        if key and key ~= "" then
            SetBinding(key)
        end
    end
end

local function UnbindKey(key)
    if not key or key == "" or not SetBinding then
        return
    end
    SetBinding(key)
end

function KM:BackupBindings(force)
    if not self.db then
        self:InitDB()
    end
    if self.db.backupBindings and not force then
        return false, L.ERR_BACKUP_EXISTS
    end
    if not GetNumBindings or not GetBinding then
        return false, L.ERR_NO_BACKUP_API
    end

    local snapshot = {
        timestamp = time and time() or 0,
        bindingSet = GetCurrentBindingSet and GetCurrentBindingSet() or 1,
        selfCastMod = GetModifiedClick and GetModifiedClick("SELFCAST") or nil,
        pickupActionMod = GetModifiedClick and GetModifiedClick("PICKUPACTION") or nil,
        lockActionBars = GetCVarCompat("lockActionBars"),
        commands = {},
    }

    local numBindings = GetNumBindings()
    for i = 1, numBindings do
        local vals = { GetBinding(i) }
        local command = vals[1]
        if command and command ~= "" then
            local keys = { GetBindingKey(command) }
            if #keys > 0 then
                snapshot.commands[command] = keys
            end
        end
    end

    self.db.backupBindings = snapshot
    return true, L.MSG_BACKUP_DONE
end

function KM:HasBindingsBackup()
    return self.db and type(self.db.backupBindings) == "table" and type(self.db.backupBindings.commands) == "table"
end

function KM:InspectBindingConflicts()
    local conflicts = {}
    if not GetBindingAction then
        return conflicts
    end

    local seen = {}
    local function CheckKey(key, reason)
        if not key or key == "" or seen[key] then
            return
        end
        seen[key] = true
        local current = GetBindingAction(key)
        if current and current ~= "" then
            table.insert(conflicts, {
                key = key,
                currentCommand = current,
                reason = reason,
            })
        end
    end

    local clearMods = self:GetSetting("clearModifierConflicts")
    for _, slot in ipairs(self.MATRIX) do
        if self:IsSlotActive(slot) then
            local kind = self:GetEffectiveSlotKind(slot)
            if kind ~= "move" then
                local key = self:GetSlotKey(slot)
                local targetCmd = self:GetSlotBindingCommand(slot)
                local current = GetBindingAction(key)
                if current and current ~= "" and current ~= targetCmd then
                    table.insert(conflicts, {
                        key = key,
                        currentCommand = current,
                        reason = string.format(L.CONFLICT_BIND_TO, self.BARS[slot.row].label, slot.col),
                    })
                end
                if clearMods then
                    CheckKey("SHIFT-" .. key, string.format(L.CONFLICT_CLEAR_MOD, "Shift", "shift"))
                    if kind ~= "wheel" then
                        CheckKey("CTRL-" .. key, string.format(L.CONFLICT_CLEAR_MOD, "Ctrl", "ctrl"))
                    end
                    CheckKey("ALT-" .. key, string.format(L.CONFLICT_CLEAR_MOD, "Alt", "alt"))
                end
            end
        end
    end
    return conflicts
end

function KM:ApplyBindings()
    if IsInCombat() then
        return false, L.ERR_IN_COMBAT_BIND
    end
    if not SetBinding or not SaveBindings then
        return false, L.ERR_NO_BIND_API
    end
    if not self.db then
        self:InitDB()
    end

    if not self:HasBindingsBackup() then
        self:BackupBindings(false)
    end

    local clearMods = self:GetSetting("clearModifierConflicts")
    local keepS = self:GetSetting("keepSBackpedal")
    local appliedKeys = {}
    local activeKeySet = {}
    local clearedModsCount = 0

    for _, slot in ipairs(self.MATRIX) do
        ClearCommandBindings(self:GetSlotBindingCommand(slot))
    end

    ClearCommandBindings("MOVEFORWARD")
    ClearCommandBindings("STRAFELEFT")
    ClearCommandBindings("STRAFERIGHT")
    SetBinding("W", "MOVEFORWARD")
    SetBinding("A", "STRAFELEFT")
    SetBinding("D", "STRAFERIGHT")
    activeKeySet["W"] = true
    activeKeySet["A"] = true
    activeKeySet["D"] = true

    if keepS then
        ClearCommandBindings("MOVEBACKWARD")
        SetBinding("S", "MOVEBACKWARD")
        activeKeySet["S"] = true
    else
        if GetBindingAction and GetBindingAction("S") == "MOVEBACKWARD" then
            UnbindKey("S")
        end
    end

    for _, slot in ipairs(self.MATRIX) do
        if self:IsSlotActive(slot) then
            local kind = self:GetEffectiveSlotKind(slot)
            if kind ~= "move" then
                local key = self:GetSlotKey(slot)
                local cmd = self:GetSlotBindingCommand(slot)
                if key and key ~= "" then
                    SetBinding(key, cmd)
                    activeKeySet[key] = true
                    table.insert(appliedKeys, key)

                    if clearMods then
                        local mods = (kind == "wheel") and { "SHIFT", "ALT" } or { "SHIFT", "CTRL", "ALT" }
                        for _, mod in ipairs(mods) do
                            local combo = mod .. "-" .. key
                            if GetBindingAction then
                                local prev = GetBindingAction(combo)
                                if prev and prev ~= "" then
                                    clearedModsCount = clearedModsCount + 1
                                end
                            end
                            UnbindKey(combo)
                        end
                    end
                end
            end
        end
    end

    ClearCommandBindings("CAMERAZOOMIN")
    ClearCommandBindings("CAMERAZOOMOUT")
    SetBinding("CTRL-MOUSEWHEELUP", "CAMERAZOOMIN")
    SetBinding("CTRL-MOUSEWHEELDOWN", "CAMERAZOOMOUT")

    local clearedSelfCast = false
    if self:GetSetting("disableAltSelfCast") and GetModifiedClick and SetModifiedClick then
        if GetModifiedClick("SELFCAST") == "ALT" then
            SetModifiedClick("SELFCAST", "NONE")
            clearedSelfCast = true
        end
    end

    local lockedShiftDrag = false
    if self:GetSetting("preventShiftDrag") then
        SetCVarCompat("lockActionBars", "1")
        if GetModifiedClick and SetModifiedClick and GetModifiedClick("PICKUPACTION") == "SHIFT" then
            SetModifiedClick("PICKUPACTION", "NONE")
        end
        lockedShiftDrag = true
    end

    local migratedCount = 0
    if self:GetSetting("migrateSystemKeys") and GetBindingKey then
        for _, item in ipairs(self.SYSTEM_KEY_MIGRATIONS) do
            local existing = GetBindingKey(item.command)
            if (not existing or existing == "") and not activeKeySet[item.key] then
                SetBinding(item.key, item.command)
                migratedCount = migratedCount + 1
            end
        end
    end

    local bindingSet = GetCurrentBindingSet and GetCurrentBindingSet() or 1
    SaveBindings(bindingSet)

    if self.RefreshKeyLabels then
        self:RefreshKeyLabels()
    end

    local summary = string.format(
        L.MSG_BIND_APPLIED,
        #appliedKeys,
        self:FormatKeyDisplay(self:ResolveMouseBackKey()),
        clearedModsCount
    )
    if clearedSelfCast then
        summary = summary .. L.MSG_BIND_CLEARED_SELFCAST
    end
    if lockedShiftDrag then
        summary = summary .. L.MSG_BIND_LOCKED_SHIFT
    end
    if migratedCount > 0 then
        summary = summary .. string.format(L.MSG_BIND_MIGRATED, migratedCount)
    end
    return true, summary
end

function KM:RestoreBindings()
    if IsInCombat() then
        return false, L.ERR_IN_COMBAT_RESTORE
    end
    if not self:HasBindingsBackup() then
        return false, L.ERR_NO_BACKUP
    end
    if not SetBinding or not SaveBindings then
        return false, L.ERR_NO_BIND_API
    end

    local backup = self.db.backupBindings

    for _, slot in ipairs(self.MATRIX) do
        ClearCommandBindings(self:GetSlotBindingCommand(slot))
        local key = self:GetSlotKey(slot)
        if key and key ~= "" then
            UnbindKey(key)
            UnbindKey("SHIFT-" .. key)
            UnbindKey("CTRL-" .. key)
            UnbindKey("ALT-" .. key)
        end
    end
    UnbindKey("CTRL-MOUSEWHEELUP")
    UnbindKey("CTRL-MOUSEWHEELDOWN")
    for _, item in ipairs(self.SYSTEM_KEY_MIGRATIONS) do
        UnbindKey(item.key)
    end

    local restoredCommands = 0
    for command, keys in pairs(backup.commands) do
        ClearCommandBindings(command)
        for _, key in ipairs(keys) do
            if key and key ~= "" then
                SetBinding(key, command)
            end
        end
        restoredCommands = restoredCommands + 1
    end

    if backup.selfCastMod ~= nil and SetModifiedClick then
        SetModifiedClick("SELFCAST", backup.selfCastMod)
    end
    if backup.pickupActionMod ~= nil and SetModifiedClick then
        SetModifiedClick("PICKUPACTION", backup.pickupActionMod)
    end
    if backup.lockActionBars ~= nil then
        SetCVarCompat("lockActionBars", backup.lockActionBars)
    end

    local bindingSet = backup.bindingSet or (GetCurrentBindingSet and GetCurrentBindingSet() or 1)
    SaveBindings(bindingSet)

    if self.RefreshKeyLabels then
        self:RefreshKeyLabels()
    end

    return true, string.format(L.MSG_BIND_RESTORED, restoredCommands)
end
