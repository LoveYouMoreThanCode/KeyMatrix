# KeyMatrix

**WYSIWYG 4-Row Keyboard-Mirrored Action Bars, Conflict-Free `[mod]` Bindings, 3D W/A/D Keycaps & 10 Macro Templates** for *World of Warcraft: Forever* (`16001`) and modern Edit Mode clients (`11.x` / `12.x`).

Zero external dependencies · Native Blizzard Edit Mode · Bilingual (`enUS` / `zhCN` / `zhTW`) · 1-Click Lossless Restore.

*(中文说明见下方 / Chinese README below)*

---

## Matrix Layout

| Bar | Col 1 | Col 2 | Col 3 | Col 4 | Col 5 | Col 6 | Col 7 (Large Hand) | Cols 8–12 |
|---|---|---|---|---|---|---|---|---|
| **Bar 1 (Main)** | `~` | `1` | `2` | `3` | `4` | `5` | `6` | Clickable extras (toggleable) |
| **Bar 2 (BottomLeft)** | `MW↑` | `Q` | **W (Fwd)** | `E` | `R` | `T` | `Y` | Clickable extras (toggleable) |
| **Bar 3 (BottomRight)** | `MW↓` | **A (Left)** | `S` | **D (Right)** | `F` | `G` | `H` | Clickable extras (toggleable) |
| **Bar 4 (Right1)** | `Mouse Back` | `Z` | `X` | `C` | `V` | `B` | `N` | Clickable extras (toggleable) |

### Key Highlights
- **Independent Edit Mode Layout**: Clones your current layout into `KeyMatrix 4-Row Layout`, aligns Bars 1–4 horizontally, hides Bar 1 art/page arrows for pixel-exact alignment, and offsets 44px from bottom to clear XP/Reputation bars (adjustable in `/km`).
- **3D Sculpted `W / A / D` Keycaps**: Pure-visual keycap landmarks using **0 macro slots** and zero taint; auto-hides if you drop a spell/macro there.
- **Conflict-Free `[mod]` Foundation**: Rebinds `A/D` to Strafe, frees `S` (optional toggle to keep backpedal), moves Camera Zoom to `Ctrl + Wheel`, auto-avoids `TOGGLEAUTORUN` on Mouse Side Button (with click-to-record), unbinds `Shift+1–6`, `Shift+Wheel`, `Ctrl+1–6`, `Alt+Z`, disables default `Alt` Self-Cast, and locks bars against `Shift`-drag pickup.
- **10 Zero-Ambiguity Macro Templates**: Available inside both `/km` and Blizzard's native `/m` window (`KM Templates`), automatically applying the red question mark icon for live `#showtooltip` updates.
- **1-Click Lossless Restore**: Full automatic snapshot of your keybindings, self-cast/drag settings, and previous Edit Mode layout before first apply.

### Installation & Commands
Copy the `KeyMatrix` folder into `Interface/AddOns/KeyMatrix`:
- **WoW Forever**: `World of Warcraft/_forever_/Interface/AddOns/KeyMatrix`
- **Retail**: `World of Warcraft/_retail_/Interface/AddOns/KeyMatrix`

Commands: `/km` (toggle panel), `/km macros` (open Macro Helper), `/km apply`, `/km restore`, `/km help`.

See [CURSEFORGE.md](CURSEFORGE.md) for CurseForge publishing steps and [CHANGELOG.md](CHANGELOG.md) for release notes.

---

# 简体中文说明

一款轻量、零外部依赖的魔兽世界插件（主适配 **《魔兽世界：无限》/ Interface 16001**，同时兼容现代编辑模式正式服），支持中英文客户端自动切换。

核心理念：**所见即所得——先把 4 行原生动作条按物理键盘排好、把无冲突键位打通，具体放什么技能或宏完全由玩家决定。**

## 核心特性
- **独立编辑模式 4 行排版**：克隆当前界面新建独立方案「KeyMatrix 4行布局」，默认保留 12 格（右侧 7/8～12 格供鼠标点炉石/食物/专业，也可一键隐藏为精简 6/7 列），默认底距 `44px` 避开经验条并支持微调。
- **无冲突键位 + 防误拖 + 无损还原**：`A/D` 改左右平移、`S` 解放为中指核心宏格（可选保留后退）、`Ctrl+滚轮` 缩放视角、条 4 第 1 格鼠标后退键自动避开自动奔跑并支持点击录制、自动清理 `Shift/Ctrl/Alt` 冲突键与默认 `Alt` 自我施法、锁定动作条防 `Shift` 误拖丢宏，首次应用自动全量备份，随时一键无损还原。
- **W / A / D 3D 实体键帽**：纯视觉立体机械键帽锚点，**不占任何宏位**，零战斗污染，拖入技能/宏自动隐藏避让。
- **10 大零歧义宏场景模板**：在 `/km` 源码模式和暴雪原生 `/m` 宏窗口（`KM 模板 v`）均可一键套用并自动设为红问号图标（一格多技能、高低等级组合、敌我一键、鼠标指向、鼠标位置瞬放、防连按误关、防打断引导、顺序释放连招、一键爆发、秒断施法）。

## 快速使用
1. 将 `KeyMatrix` 文件夹放入 `World of Warcraft/_forever_/Interface/AddOns/KeyMatrix`（或 `_retail_` 目录）。
2. 进游戏输入 `/km`（或点击小地图钥匙图标，右键直达键盘宏助手），点击 **「一键应用（布局 + 键位）」** 即可体验。
3. 上架 CurseForge 详细步骤与介绍页文案见 [CURSEFORGE.md](CURSEFORGE.md)。
