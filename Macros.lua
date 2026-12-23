local _, KM = ...

local QUESTION_ICON = "INV_MISC_QUESTIONMARK"
local QUESTION_ICON_TEXTURE = 134400 -- 暴雪内置红色问号图标 FileDataID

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
        title = "空白基础（默认）",
        tip = "干净打底，不带等级后缀（升级自动施放最高级）",
        build = function()
            return "#showtooltip\n/cast 技能"
        end,
    },
    {
        id = "multi_mod",
        title = "1. 一格多技能（mod分流）",
        tip = "按住 Shift/Ctrl/Alt 切换不同技能，滚轮格自动省略 Ctrl",
        build = function(slot)
            if slot and slot.kind == "wheel" then
                return "#showtooltip\n/cast [mod:shift] 技能2\n/cast [mod:alt] 技能3\n/cast [nomod] 技能1"
            end
            return "#showtooltip\n/cast [mod:shift] 技能2\n/cast [mod:ctrl] 技能3\n/cast [mod:alt] 技能4\n/cast [nomod] 技能1"
        end,
    },
    {
        id = "rank_combo",
        title = "2. 高低等级组合",
        tip = "默认最高级，按住 Shift 放 1 级减速或低级省蓝",
        build = function()
            return "#showtooltip\n/cast [mod:shift] 技能(等级 1)\n/cast [nomod] 技能"
        end,
    },
    {
        id = "harm_help",
        title = "3. 敌我一键",
        tip = "类似魔兽争霸死亡缠绕：对怪伤害、对队友治疗或辅助",
        build = function()
            return "#showtooltip\n/cast [harm] 敌方技能; [help] 友方技能"
        end,
    },
    {
        id = "mouseover",
        title = "4. 鼠标指向施法（免选中）",
        tip = "鼠标悬停血条或头像直接施法，不切换当前目标",
        build = function()
            return "#showtooltip\n/cast [@mouseover,exists,nodead][] 技能"
        end,
    },
    {
        id = "cursor",
        title = "5. 鼠标位置瞬放（免绿圈）",
        tip = "直接对鼠标所在地面释放：照明弹、暴风雪、炸弹、大跳",
        build = function()
            return "#showtooltip\n/cast [@cursor] 技能"
        end,
    },
    {
        id = "anti_toggle",
        title = "6. 防连按误关（null锁）",
        tip = "防止强击光环等开关技 3 秒内连按关掉，锁死图标不闪问号",
        build = function()
            return "#showtooltip 技能\n/castsequence reset=3 技能, null"
        end,
    },
    {
        id = "nochannel",
        title = "7. 防打断引导（狂按不断条）",
        tip = "引导读条期间狂按不打断自己：治疗宠物、暴风雪、唤醒、吸取",
        build = function()
            return "#showtooltip\n/cast [nochanneling] 技能"
        end,
    },
    {
        id = "sequence",
        title = "8. 顺序释放连招",
        tip = "按顺序打出固定起手连招，切目标或脱战后自动重置",
        build = function()
            return "#showtooltip\n/castsequence reset=target/combat 技能1, 技能2, 技能3"
        end,
    },
    {
        id = "burst",
        title = "9. 一键爆发（绑双饰品）",
        tip = "开启核心爆发大招的同时自动触发上下两个主动饰品（13/14槽）",
        build = function()
            return "#showtooltip 爆发技能\n/use 13\n/use 14\n/cast 爆发技能"
        end,
    },
    {
        id = "stopcast",
        title = "10. 秒断施法（打断/保命）",
        tip = "立刻停手当前读条，瞬间释放打断技或保命技",
        build = function()
            return "#showtooltip 技能\n/stopcasting\n/cast [@mouseover,harm,nodead][] 技能"
        end,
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

-- 读取指定动作条格子当前实际放置的内容（实时与暴雪动作条同步，不篡改玩家手动内容）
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

-- 组装单条条件片段（例如 [@mouseover,exists,mod:shift][mod:shift] 治疗波(等级 1)）
local function FormatCastClause(modKey, entry)
    if not entry or not entry.name or Trim(entry.name) == "" then
        return nil
    end

    local targetName = Trim(entry.name)
    if entry.kind == "spell" and entry.keepRank and entry.subtext and entry.subtext ~= "" then
        targetName = targetName .. "(" .. entry.subtext .. ")"
    end

    local conds = {}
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

-- 根据简易模式配置生成紧凑宏文本（首行固定 #showtooltip，支持升级自动最高级）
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

    -- 修饰键必须排在默认无修饰分支之前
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
    -- 若超 255 字节，自动尝试用更短的 /use 和去掉 nodead 压缩
    if #body > self.MAX_MACRO_CHARS then
        body = body:gsub("\n/cast ", "\n/use ")
        body = body:gsub(",nodead", "")
    end

    return body, #body, (#body > self.MAX_MACRO_CHARS)
end

-- 获取或初始化某格子在简易模式下的本地记录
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

-- 判断当前动作条上的宏是否适合在简易模式展示（若为玩家手写的高级宏如 /castsequence，则自动进入源码模式，绝不覆盖）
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
    -- 如果包含 /castsequence、/script、/run、/click 或多条命令，一律视作进阶自定义宏，直接打开源码模式
    return true
end

-- 从鼠标光标读取当前拖起的技能或物品，并清空光标
function KM:ReadCursorEntry()
    if not GetCursorInfo then
        return nil, "光标 API 不可用"
    end
    local infoType, arg1, arg2, arg3 = GetCursorInfo()
    if not infoType then
        return nil, "请先从法术书或背包拖起一个技能/物品"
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
                keepRank = false, -- 默认关闭保留等级，实现无限服升级自动最高级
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
        return nil, "暂不支持直接拖放宠物栏图标，可在源码模式中写入 /cast 宠物技能名"
    else
        return nil, "该类型暂不支持简易拖放，可切换到「源码模式」自由编写"
    end

    if entry and ClearCursor then
        ClearCursor()
    end
    if not entry then
        return nil, "无法读取所拖放技能/物品的名称"
    end
    return entry
end

-- 查找指定作用域中已有的同名宏索引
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

-- 创建或更新该格子的宏，并放置到对应动作条格子（默认使用问号图标，确保 #showtooltip 动态切换 CD）
function KM:SaveSlotMacro(slot, body, isPerChar, useQuestionIcon, customName)
    if IsInCombat() then
        return false, "战斗中无法创建或修改宏，请脱战后重试。"
    end
    if not (CreateMacro and EditMacro and PickupMacro and PlaceAction) then
        return false, "宏管理 API 不可用。"
    end

    body = body or ""
    if #body > self.MAX_MACRO_CHARS then
        return false, string.format("宏长度超限（%d / %d 字节），请精简后再保存。", #body, self.MAX_MACRO_CHARS)
    end
    if Trim(body) == "" then
        return false, "宏内容为空，未保存。"
    end

    local inspection = self:InspectActionSlot(slot)
    local actionSlot = inspection.actionSlot
    local macroIndex = nil
    local targetName = (customName and Trim(customName) ~= "") and self:TruncateUTF8(Trim(customName), 16) or self:GetDefaultMacroName(slot)
    local iconToUse = (useQuestionIcon ~= false) and QUESTION_ICON or nil

    -- 1. 若格子当前已经是一个同作用域的宏，优先原地更新，不额外消耗宏位
    if inspection.actionType == "macro" and inspection.macroIndex and inspection.isPerChar == isPerChar then
        macroIndex = inspection.macroIndex
        local keepName = inspection.name or targetName
        EditMacro(macroIndex, keepName, iconToUse, body)
        return true, string.format("已更新宏「%s」（%d / %d 字节）。", keepName, #body, self.MAX_MACRO_CHARS), macroIndex
    end

    -- 2. 查找目标作用域下是否已存在同名托管宏
    macroIndex = self:FindMacroByName(targetName, isPerChar)
    if macroIndex then
        EditMacro(macroIndex, targetName, iconToUse, body)
    else
        -- 3. 检查宏数量上限
        local numGlobal, numPerChar, maxGlobal, maxChar = self:GetMacroCounts()
        if isPerChar and numPerChar >= maxChar then
            return false, string.format("角色专用宏已满（%d/%d），可切换到「账号通用宏」保存，或清理旧宏。", numPerChar, maxChar)
        end
        if (not isPerChar) and numGlobal >= maxGlobal then
            return false, string.format("账号通用宏已满（%d/%d），请清理部分旧宏。", numGlobal, maxGlobal)
        end

        macroIndex = CreateMacro(targetName, iconToUse or QUESTION_ICON, body, isPerChar and 1 or nil)
        if not macroIndex then
            return false, "创建宏失败，请确认宏名额未满。"
        end
    end

    -- 4. 将宏放置到对应的原生动作条格子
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

    local scopeText = isPerChar and "角色专用宏" or "账号通用宏"
    return true, string.format("已保存并放置到 %s 格%d（%s，%d / %d 字节）。", self.BARS[slot.row].label, slot.col, scopeText, #body, self.MAX_MACRO_CHARS), macroIndex
end
