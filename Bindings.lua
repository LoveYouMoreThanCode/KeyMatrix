local _, KM = ...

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

-- 解绑某个命令上当前绑定的所有按键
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

-- 解绑指定按键
local function UnbindKey(key)
    if not key or key == "" or not SetBinding then
        return
    end
    SetBinding(key)
end

-- 收集当前所有已绑定按键，用于无损备份
function KM:BackupBindings(force)
    if not self.db then
        self:InitDB()
    end
    if self.db.backupBindings and not force then
        return false, "已存在原始键位备份（保留初次备份以防覆盖）"
    end
    if not GetNumBindings or not GetBinding then
        return false, "当前环境不支持按键备份 API"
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
        -- 现代客户端 GetBinding(i) 返回: command, category, key1, key2, ...
        -- 老客户端可能返回: command, key1, key2, ...（category 为 nil 或按键名）
        local vals = { GetBinding(i) }
        local command = vals[1]
        if command and command ~= "" then
            -- 使用 GetBindingKey(command) 最稳妥，完全避免 category 列差异
            local keys = { GetBindingKey(command) }
            if #keys > 0 then
                snapshot.commands[command] = keys
            end
        end
    end

    self.db.backupBindings = snapshot
    return true, "已完整备份当前键位"
end

function KM:HasBindingsBackup()
    return self.db and type(self.db.backupBindings) == "table" and type(self.db.backupBindings.commands) == "table"
end

-- 统计本次应用将覆盖或清理的冲突键（便于界面预览）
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
                        reason = "绑定到 " .. self.BARS[slot.row].label .. " 格" .. slot.col,
                    })
                end
                if clearMods then
                    CheckKey("SHIFT-" .. key, "清理 Shift 冲突以支持 [mod:shift]")
                    if kind ~= "wheel" then
                        CheckKey("CTRL-" .. key, "清理 Ctrl 冲突以支持 [mod:ctrl]")
                    end
                    CheckKey("ALT-" .. key, "清理 Alt 冲突以支持 [mod:alt]")
                end
            end
        end
    end
    return conflicts
end

-- 一键应用 KeyMatrix 键位与防冲突清理
function KM:ApplyBindings()
    if IsInCombat() then
        return false, "战斗中无法修改按键，请脱战后重试。"
    end
    if not SetBinding or not SaveBindings then
        return false, "按键设置 API 不可用。"
    end

    if not self.db then
        self:InitDB()
    end

    -- 首次应用前自动创建原始键位全量备份
    if not self:HasBindingsBackup() then
        self:BackupBindings(false)
    end

    local clearMods = self:GetSetting("clearModifierConflicts")
    local keepS = self:GetSetting("keepSBackpedal")
    local appliedKeys = {}
    local activeKeySet = {}
    local clearedModsCount = 0

    -- 1. 清理 4 行前 7 格的旧绑定，避免移动锚点位（W/A/D）和未启用第 7 列残留旧键位
    for _, slot in ipairs(self.MATRIX) do
        ClearCommandBindings(self:GetSlotBindingCommand(slot))
    end

    -- 2. 写入移动键（W 前进、A 左平移、D 右平移；可选 S 后退）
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
        -- 若 S 当前仍绑在 MOVEBACKWARD 上则清掉，下面会把 S 绑到条 3 格 3
        if GetBindingAction and GetBindingAction("S") == "MOVEBACKWARD" then
            UnbindKey("S")
        end
    end

    -- 3. 为激活列（6 列或 7 列）的非移动格写入绑定，并清理同键位的 Shift/Ctrl/Alt 冲突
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

    -- 4. 视角缩放改为 Ctrl + 滚轮上 / 下
    ClearCommandBindings("CAMERAZOOMIN")
    ClearCommandBindings("CAMERAZOOMOUT")
    SetBinding("CTRL-MOUSEWHEELUP", "CAMERAZOOMIN")
    SetBinding("CTRL-MOUSEWHEELDOWN", "CAMERAZOOMOUT")

    -- 5. 处理默认 Alt 自我施法冲突 & 防止按住 Shift 误拖走动作条宏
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

    -- 6. 可选：迁移被占用的常用系统键（仅在命令当前无绑定且目标键不在矩阵内时执行）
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
        "已写入 %d 个动作条键位（侧键：%s），清理 %d 个组合键冲突",
        #appliedKeys,
        self:FormatKeyDisplay(self:ResolveMouseBackKey()),
        clearedModsCount
    )
    if clearedSelfCast then
        summary = summary .. "，已关闭默认 Alt 自我施法"
    end
    if lockedShiftDrag then
        summary = summary .. "，已锁定动作条防 Shift 误拖"
    end
    if migratedCount > 0 then
        summary = summary .. string.format("，已迁移 %d 个系统快捷键", migratedCount)
    end
    return true, summary
end

-- 一键无损还原原始键位
function KM:RestoreBindings()
    if IsInCombat() then
        return false, "战斗中无法还原按键，请脱战后重试。"
    end
    if not self:HasBindingsBackup() then
        return false, "未找到原始键位备份。"
    end
    if not SetBinding or not SaveBindings then
        return false, "按键设置 API 不可用。"
    end

    local backup = self.db.backupBindings

    -- 1. 先清理矩阵相关槽位、移动键、视角键及可选迁移键上的当前绑定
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

    -- 2. 按备份快照逐一恢复所有命令和按键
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

    -- 3. 恢复自我施法修饰键、防误拖设置与动作条锁定状态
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

    return true, string.format("已从备份恢复 %d 项原始按键设置。", restoredCommands)
end
