# KeyMatrix — CurseForge 上架操作清单与介绍页文案

所有工程文件（`Locales.lua` 双语、`LICENSE`、`.pkgmeta`、`.github/workflows/release.yml`、`CHANGELOG.md`、`assets/logo_512.png`）均已就绪。

你只需要在 CurseForge 网页端完成下面 **5 步（约 5 分钟）** 即可正式上架并开启自动发版：

---

## 第一步：在 CurseForge 创建项目
1. 访问 https://authors.curseforge.com/ 登录并点击 **Start Project** → 选择 **World of Warcraft** → **Addons**。
2. 填写基础信息：
   - **Project Name**：`KeyMatrix`
   - **Summary (一句话简介)**：
     `4-row keyboard-mirrored Edit Mode action bars, conflict-free [mod] bindings, 3D W/A/D keycaps & 10 macro templates.`
   - **Primary Category**：`Action Bars`
   - **Additional Categories**：`Interface Enhancements`、`Miscellaneous`
   - **License**：`MIT License`
   - **Project Logo**：上传仓库里的 [assets/logo_512.png](assets/logo_512.png)（已裁为标准 `512×512` PNG）。
3. 粘贴下方「CurseForge 项目详情页文案」到 Description，并上传 2～3 张今晚无限服实机截图（底部 4 行动作条 + 3D 键帽、`/km` 设置面板、原生 `/m` 模板菜单）。

## 第二步：填回 `X-Curse-Project-ID`
1. 创建完项目后，在 CurseForge 项目页右侧 **About Project** 里复制纯数字的 **Project ID**（例如 `1234567`）。
2. 把这个数字填进 `KeyMatrix.toc` 的第 12 行：
   ```text
   ## X-Curse-Project-ID: 1234567
   ```
3. 提交并推送到 GitHub `main` 分支。

## 第三步：核对无限服实机 `Interface` 号
- 今晚进无限服在聊天框输入：
  ```text
  /run print((select(4, GetBuildInfo())))
  ```
- 确认输出结果包含在 `KeyMatrix.toc` 第一行的 `## Interface:` 列表中（目前已包含 `16001` 及正式服版本号）。

## 第四步：配置 GitHub 自动发版密钥
1. 在 CurseForge 后台右上角账号设置 → **API Tokens** 生成一个新 Token。
2. 打开你的 GitHub 仓库 → **Settings → Secrets and variables → Actions → New repository secret**：
   - **Name**：`CF_API_KEY`
   - **Secret**：粘贴刚才生成的 CurseForge API Token。

## 第五步：打 Tag 一键自动打包并发布到 CurseForge
```bash
git tag v1.0.0
git push origin v1.0.0
```
GitHub Actions（`BigWigsMods/packager@v2`）会自动打包纯净的 `KeyMatrix.zip`（自动剔除 `assets`、`CURSEFORGE.md`、`ROADMAP.md` 等非运行文件）、替换版本号、自动上传 CurseForge 并在 GitHub 同步创建 Release！

*(别忘了在 CurseForge 后台开启 **Authors Reward Program** 累计下载分成积分。)*

---

## CurseForge 项目详情页文案（可直接复制粘贴）

```markdown
# KeyMatrix — WYSIWYG 4-Row Keyboard-Mirrored Action Bars

**Stop memorizing scattered hotkeys.** KeyMatrix turns Blizzard's **native Edit Mode** Action Bars 1–4 into a clean **4-row physical keyboard mirror**, automatically clears conflicting `[mod]` shortcuts, adds pure-visual **3D W/A/D keycaps** (using 0 macro slots), and bundles **10 zero-ambiguity macro templates** directly into `/km` and Blizzard's native `/m` Macro UI.

Designed for **World of Warcraft: Forever** (`16001`) and modern **Edit Mode** clients, with zero external library dependencies and **1-click lossless restore**.

---

## Keyboard-Mirrored Layout

| Bar | Col 1 | Col 2 | Col 3 | Col 4 | Col 5 | Col 6 | Col 7 (Large Hand) | Cols 8–12 |
|---|---|---|---|---|---|---|---|---|
| **Bar 1 (Main)** | `~` | `1` | `2` | `3` | `4` | `5` | `6` | Clickable extras (toggleable) |
| **Bar 2 (BottomLeft)** | `Wheel↑` | `Q` | **[W Fwd]** | `E` | `R` | `T` | `Y` | Clickable extras (toggleable) |
| **Bar 3 (BottomRight)** | `Wheel↓` | **[A Left]** | `S` | **[D Right]** | `F` | `G` | `H` | Clickable extras (toggleable) |
| **Bar 4 (Right1)** | `Mouse Back` | `Z` | `X` | `C` | `V` | `B` | `N` | Clickable extras (toggleable) |

- **Native Edit Mode, Zero UI Replacement**: Clones your active layout into an independent profile (`KeyMatrix 4-Row Layout`) so your existing HUD stays completely safe.
- **3D Sculpted `W / A / D` Keycaps**: Visual landmark keycaps on movement slots without wasting any of your 18 character macro slots; auto-hides if you drop a spell/macro there.
- **Conflict-Free `[mod]` Ready**:
  - `A / D` rebound to **Strafe Left / Right**; `S` freed as a prime combat slot (optional toggle to keep backpedal); `Tab` kept for targeting.
  - Camera Zoom moved to **`Ctrl + Mouse Wheel`**.
  - Mouse Back button **auto-avoids `TOGGLEAUTORUN`** (cross-platform Windows & macOS safe) and supports click-to-record.
  - Automatically unbinds `Shift+1–6` paging, `Shift+Wheel` paging, `Ctrl+1–6` pet bar, `Alt+Z` Hide UI, disables default `Alt` Self-Cast, and locks bars against accidental `Shift`-drag pickup in combat.
- **10 Curated Macro Templates (in `/km` & native `/m`)**:
  1. Multi-Skill Slot (`[mod]` — Wheel slots auto-omit `Ctrl`)
  2. Max / Rank 1 Combo (ideal for Classic/Forever leveling & Rank 1 slows)
  3. Harm / Help Dual-Use
  4. Mouseover Cast (`@mouseover`)
  5. Instant `@cursor` Drop (Flare, Blizzard, bombs, Heroic Leap)
  6. Anti-Double-Tap Lock (`reset=3 Spell, null` with locked `#showtooltip`)
  7. Protect Channeled Cast (`[nochanneling]` for Mend Pet, Blizzard, Evocation)
  8. Cast Sequence Combo (`reset=target/combat`)
  9. Burst + Trinkets (`13` / `14`)
  10. Stopcasting Interrupt / Defensive
- **1-Click Lossless Restore**: Automatically backs up your entire keybinding table, self-cast/drag settings, and previous Edit Mode layout before first apply.

## Slash Commands
- `/km` or `/keymatrix` — Open main panel (or click the minimap button)
- `/km macros` — Open 4-Row Keyboard Macro Helper directly
- `/km apply` — One-click apply layout & bindings
- `/km restore` — Losslessly restore original bindings & layout

---

## 简体中文简介
**所见即所得的 4 行物理键盘镜像动作条插件**（原生编辑模式零替换、零外部依赖、支持无限服 `16001` 与正式服）：
- **独立编辑模式 4 行对齐**：克隆当前界面新建独立方案，默认保留右侧 12 格供鼠标点杂项（可一键切换精简 6/7 列），默认底距 `44px` 避开经验条。
- **无冲突 `[mod]` 键位与一键还原**：`A/D` 改平移、`S` 解放、`Ctrl+滚轮` 缩放视角、鼠标侧键自动避开自动奔跑并支持录制、自动清理 `Shift/Ctrl/Alt` 冲突与 `Shift` 误拖、全量快照随时一键无损还原。
- **零宏位 3D `W/A/D` 实体键帽**：醒目立体定位锚点，不占任何宏位，零战斗污染。
- **10 大零歧义宏场景模板**：内置于 `/km` 与暴雪原生 `/m` 宏窗口（`KM 模板`），一键填入并自动设为红色问号图标。
```
