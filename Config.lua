local addonName, KM = ...

KM.AddonName = addonName
KM.Version = "1.0.0"
KM.LayoutName = "KeyMatrix 4行布局"
KM.MacroPrefix = "KM_"

KM.MAX_ACCOUNT_MACROS = MAX_ACCOUNT_MACROS or 120
KM.MAX_CHARACTER_MACROS = MAX_CHARACTER_MACROS or 18
KM.MAX_MACRO_CHARS = 255

-- 4 行动作条与暴雪原生系统映射
-- Row 1 (最上方): 主动作条 1 (MainActionBar)
-- Row 2: 动作条 2 (MultiBarBottomLeft)
-- Row 3: 动作条 3 (MultiBarBottomRight)
-- Row 4 (最下方): 动作条 4 (MultiBarRight)
KM.BARS = {
    [1] = {
        row = 1,
        label = "条 1",
        systemIndex = 1,
        proxySetting = nil, -- 主动作条常驻显示
        bindingPrefix = "ACTIONBUTTON",
        buttonPrefix = "ActionButton",
        slotOffset = 0, -- 槽位 1..12
    },
    [2] = {
        row = 2,
        label = "条 2",
        systemIndex = 2,
        proxySetting = "PROXY_SHOW_ACTIONBAR_2",
        bindingPrefix = "MULTIACTIONBAR1BUTTON",
        buttonPrefix = "MultiBarBottomLeftButton",
        slotOffset = 60, -- 槽位 61..72
    },
    [3] = {
        row = 3,
        label = "条 3",
        systemIndex = 3,
        proxySetting = "PROXY_SHOW_ACTIONBAR_3",
        bindingPrefix = "MULTIACTIONBAR2BUTTON",
        buttonPrefix = "MultiBarBottomRightButton",
        slotOffset = 48, -- 槽位 49..60
    },
    [4] = {
        row = 4,
        label = "条 4",
        systemIndex = 4,
        proxySetting = "PROXY_SHOW_ACTIONBAR_4",
        bindingPrefix = "MULTIACTIONBAR3BUTTON",
        buttonPrefix = "MultiBarRightButton",
        slotOffset = 24, -- 槽位 25..36
    },
}

-- 4 行 × 7 列物理键盘镜像矩阵定义
-- tier = 6: 标准左手 6 列（到 5 / T / G / B）
-- tier = 7: 大手扩展第 7 列（6 / Y / H / N）
KM.MATRIX = {
    -- 第 1 行：~ 1 2 3 4 5 [6]
    { row = 1, col = 1, id = "TILDE", key = "`", display = "~", kind = "macro", tier = 6, desc = "第1行第1格（波浪键）" },
    { row = 1, col = 2, id = "1", key = "1", display = "1", kind = "macro", tier = 6, desc = "第1行第2格" },
    { row = 1, col = 3, id = "2", key = "2", display = "2", kind = "macro", tier = 6, desc = "第1行第3格" },
    { row = 1, col = 4, id = "3", key = "3", display = "3", kind = "macro", tier = 6, desc = "第1行第4格" },
    { row = 1, col = 5, id = "4", key = "4", display = "4", kind = "macro", tier = 6, desc = "第1行第5格" },
    { row = 1, col = 6, id = "5", key = "5", display = "5", kind = "macro", tier = 6, desc = "第1行第6格" },
    { row = 1, col = 7, id = "6", key = "6", display = "6", kind = "macro", tier = 7, desc = "大手扩展列" },

    -- 第 2 行：滚轮上 Q [W前进] E R T [Y]
    { row = 2, col = 1, id = "MWU", key = "MOUSEWHEELUP", display = "滚↑", kind = "wheel", cameraCtrl = "CAMERAZOOMIN", tier = 6, desc = "原Tab位改滚轮上（Tab保留切目标；Ctrl+滚轮上=拉近视角）" },
    { row = 2, col = 2, id = "Q", key = "Q", display = "Q", kind = "macro", tier = 6, desc = "高频技能宏格" },
    { row = 2, col = 3, id = "W", key = "W", display = "W", kind = "move", command = "MOVEFORWARD", moveLabel = "前进", tier = 6, desc = "移动锚点（前进）" },
    { row = 2, col = 4, id = "E", key = "E", display = "E", kind = "macro", tier = 6, desc = "高频技能宏格" },
    { row = 2, col = 5, id = "R", key = "R", display = "R", kind = "macro", tier = 6, desc = "高频技能宏格" },
    { row = 2, col = 6, id = "T", key = "T", display = "T", kind = "macro", tier = 6, desc = "第2行第6格" },
    { row = 2, col = 7, id = "Y", key = "Y", display = "Y", kind = "macro", tier = 7, desc = "大手扩展列" },

    -- 第 3 行：滚轮下 [A左平移] S [D右平移] F G [H]
    { row = 3, col = 1, id = "MWD", key = "MOUSEWHEELDOWN", display = "滚↓", kind = "wheel", cameraCtrl = "CAMERAZOOMOUT", tier = 6, desc = "原Caps位改滚轮下（Ctrl+滚轮下=拉远视角）" },
    { row = 3, col = 2, id = "A", key = "A", display = "A", kind = "move", command = "STRAFELEFT", moveLabel = "左平移", tier = 6, desc = "移动锚点（改为向左平移）" },
    { row = 3, col = 3, id = "S", key = "S", display = "S", kind = "macro", optionalMove = "MOVEBACKWARD", moveLabel = "后退", tier = 6, desc = "取消慢速后退，释放中指黄金宏格" },
    { row = 3, col = 4, id = "D", key = "D", display = "D", kind = "move", command = "STRAFERIGHT", moveLabel = "右平移", tier = 6, desc = "移动锚点（改为向右平移）" },
    { row = 3, col = 5, id = "F", key = "F", display = "F", kind = "macro", tier = 6, desc = "核心顺手位" },
    { row = 3, col = 6, id = "G", key = "G", display = "G", kind = "macro", tier = 6, desc = "第3行第6格" },
    { row = 3, col = 7, id = "H", key = "H", display = "H", kind = "macro", tier = 7, desc = "大手扩展列" },

    -- 第 4 行：鼠标后退键 Z X C V B [N]
    { row = 4, col = 1, id = "MBACK", key = "AUTO_SIDE", display = "侧退", kind = "mousebtn", tier = 6, desc = "原Shift位改鼠标后退键（自动避开自动奔跑，支持录制）" },
    { row = 4, col = 2, id = "Z", key = "Z", display = "Z", kind = "macro", tier = 6, desc = "第4行第2格（自动清理Alt+Z冲突）" },
    { row = 4, col = 3, id = "X", key = "X", display = "X", kind = "macro", tier = 6, desc = "第4行第3格" },
    { row = 4, col = 4, id = "C", key = "C", display = "C", kind = "macro", tier = 6, desc = "第4行第4格" },
    { row = 4, col = 5, id = "V", key = "V", display = "V", kind = "macro", tier = 6, desc = "第4行第5格" },
    { row = 4, col = 6, id = "B", key = "B", display = "B", kind = "macro", tier = 6, desc = "边缘位（适合放坐骑/炉石等通用宏）" },
    { row = 4, col = 7, id = "N", key = "N", display = "N", kind = "macro", tier = 7, desc = "大手扩展列" },
}

-- 索引表：按 id 与 (row, col) 快速检索
KM.SlotById = {}
KM.SlotByPos = {}
for _, slot in ipairs(KM.MATRIX) do
    KM.SlotById[slot.id] = slot
    KM.SlotByPos[slot.row] = KM.SlotByPos[slot.row] or {}
    KM.SlotByPos[slot.row][slot.col] = slot
end

-- 可选：系统单键迁移推荐表（仅当玩家勾选“自动迁移被占用的系统键”时生效）
KM.SYSTEM_KEY_MIGRATIONS = {
    { command = "OPENALLBAGS", key = "I", label = "打开所有背包 (B → I)" },
    { command = "TOGGLECHARACTER0", key = "U", label = "角色面板 (C → U)" },
    { command = "REPLY", key = "BACKSPACE", label = "回复密语 (R → Backspace)" },
    { command = "NAMEPLATES", key = "F2", label = "敌方姓名板 (V → F2)" },
    { command = "TOGGLEUI", key = "CTRL-ALT-Z", label = "隐藏界面 (Alt+Z → Ctrl+Alt+Z)" },
}

-- 默认配置
KM.DEFAULTS = {
    columns = 6, -- 6 = 标准到 5/T/G/B，7 = 大手到 6/Y/H/N
    keepRightSlots = true, -- 默认保留 12 格（右侧 7/8~12 供鼠标点杂项），false 则隐藏右侧
    keepSBackpedal = false, -- 默认取消 S 后退，作为技能宏格
    mouseBackKey = "AUTO", -- "AUTO" | "BUTTON4" | "BUTTON5" | 自定义录制键
    clearModifierConflicts = true, -- 清理会吞掉宏 [mod] 的默认 Shift/Ctrl/Alt 组合键
    disableAltSelfCast = true, -- 清空默认 Alt 自我施法，避免与 [mod:alt] 冲突
    preventShiftDrag = true, -- 自动锁定动作条并清除默认 Shift 拖出技能，防止战斗中按住 Shift 拖丢宏
    migrateSystemKeys = false, -- 默认只安全解绑，勾选后自动迁移 B/C/R/V/Alt+Z
    shortenKeyLabels = true, -- 将动作条角标简写为 滚↑ / 滚↓ / 侧退
    showMoveKeycaps = true, -- 在 W / A / D 移动锚点格绘制纯视觉 3D 机械键帽（不占用任何宏位）
    baseOffsetY = 44, -- 底部第 4 行距屏幕底边的像素偏移（避开经验条与声望条）
    verticalGap = 2, -- 4 行之间的额外像素间距
    minimapAngle = 215, -- 小地图按钮角度
}

-- UTF-8 安全截断（绝不在多字节中文字符中间切开）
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

-- 深拷贝工具（兼容 WoW 原生 CopyTable）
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

-- 初始化 SavedVariables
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

-- 解析条 4 第 1 格的实际鼠标后退键（自动避开当前绑了 TOGGLEAUTORUN 的那个侧键）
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
    -- 如果未检测到自动奔跑绑定，Mac 客户端默认常见后退为 BUTTON5，Windows 为 BUTTON4
    if IsMacClient and IsMacClient() then
        return "BUTTON5"
    end
    return "BUTTON4"
end

-- 判断某格子在当前配置下是 "move" 还是可绑技能格 ("macro" / "wheel" / "mousebtn")
function KM:GetEffectiveSlotKind(slot)
    if slot.id == "S" and self:GetSetting("keepSBackpedal") then
        return "move"
    end
    return slot.kind
end

-- 获取格子的实际 WoW 按键名
function KM:GetSlotKey(slot)
    if slot.key == "AUTO_SIDE" then
        return self:ResolveMouseBackKey()
    end
    return slot.key
end

-- 获取格子对应的暴雪按键命令（如 ACTIONBUTTON1 / MULTIACTIONBAR1BUTTON2）
function KM:GetSlotBindingCommand(slot)
    local bar = self.BARS[slot.row]
    return bar.bindingPrefix .. tostring(slot.col)
end

-- 获取格子对应的暴雪原生按钮 Frame 名称
function KM:GetSlotButtonName(slot)
    local bar = self.BARS[slot.row]
    return bar.buttonPrefix .. tostring(slot.col)
end

-- 获取格子当前对应的动作槽 ID（优先读按钮实时的 .action，自动兼容姿态/潜行/变形翻页）
function KM:GetActionSlotID(slot)
    local btnName = self:GetSlotButtonName(slot)
    local btn = _G and _G[btnName]
    if btn and type(btn.action) == "number" and btn.action > 0 then
        return btn.action
    end
    local bar = self.BARS[slot.row]
    return bar.slotOffset + slot.col
end

-- 当前配置下该列是否在左手激活范围内（6 列或 7 列）
function KM:IsSlotActive(slot)
    return slot.tier <= (self:GetSetting("columns") or 6)
end

-- 格式化简短显示名（用于 UI 与角标）
function KM:FormatKeyDisplay(key)
    if not key or key == "" then
        return ""
    end
    local map = {
        ["`"] = "~",
        ["MOUSEWHEELUP"] = "滚↑",
        ["MOUSEWHEELDOWN"] = "滚↓",
        ["BUTTON3"] = "中键",
        ["BUTTON4"] = "侧4",
        ["BUTTON5"] = "侧5",
        ["BACKSPACE"] = "BS",
    }
    if map[key] then
        return map[key]
    end
    return key
end

-- 聊天框输出助手
function KM:Print(msg)
    local prefix = "|cff38bdf8[KeyMatrix]|r "
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(prefix .. tostring(msg))
    else
        print("[KeyMatrix] " .. tostring(msg))
    end
end

-- 跨版本 Spell / Item 信息兼容层（支持无限服 16001、正式服 11.x/12.x 及怀旧服）
function KM:GetSpellInfoCompat(spellIDOrName)
    if not spellIDOrName then
        return nil, nil, nil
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
