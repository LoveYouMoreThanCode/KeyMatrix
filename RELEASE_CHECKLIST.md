# KeyMatrix 发布执行清单（跨电脑接力版）

这份清单专门按**时间与环境**拆分：能现在完成的尽量现在做完，晚上回家换游戏电脑只做「实机验证 → 截图 → 打 Tag 发版」。

---

## 阶段一：现在即可完成（无需游戏客户端，约 3 分钟）

> CurseForge 新建项目在上传首个包前处于草稿状态，完全可以先建好项目拿 ID、配好自动化密钥。

- [ ] **1. 在 CurseForge 创建项目草稿**
  - 打开 https://authors.curseforge.com/ → **Start Project** → **World of Warcraft** → **Addons**
  - **Name**：`KeyMatrix`
  - **Summary**：`4-row keyboard-mirrored Edit Mode action bars, conflict-free [mod] bindings, 3D W/A/D keycaps & 10 macro templates.`
  - **Categories**：主选 `Action Bars`，副选 `Interface Enhancements`、`Miscellaneous`
  - **License**：`MIT License`
  - **Logo**：上传本仓库的 `assets/logo_512.png`
  - **Description**：直接复制 `CURSEFORGE.md` 底部代码块里的中英双语文案粘贴进去
- [ ] **2. 获取 Project ID 并写入 `KeyMatrix.toc`**
  - 创建后在项目右侧 **About Project** 复制纯数字 **Project ID**（如 `1234567`）
  - 填到 `KeyMatrix.toc` 的 `## X-Curse-Project-ID: <数字ID>` 并推送到 `main` 分支
- [ ] **3. 配置 GitHub Actions 自动发版密钥**
  - 在 CurseForge 右上角账号设置 → **API Tokens** 生成一个 Token
  - 打开 https://github.com/LoveYouMoreThanCode/KeyMatrix/settings/secrets/actions → **New repository secret**
    - Name：`CF_API_KEY`
    - Value：粘贴刚才生成的 CurseForge API Token
- [ ] **4. 开启创作者分成（可选）**
  - 在 CurseForge 后台启用 **Authors Reward Program**，后续有效下载会自动累计分成。

---

## 阶段二：晚上回家（换游戏电脑 · 实机测试与发版）

### 1. 拉取插件到无限服 `AddOns` 目录

**Windows（PowerShell / Git Bash）**：
```powershell
cd "<你的魔兽安装路径>\World of Warcraft\_forever_\Interface\AddOns"
git clone https://github.com/LoveYouMoreThanCode/KeyMatrix.git
```
*(若之前已克隆过，进入 `KeyMatrix` 目录执行 `git pull origin main` 即可。)*

**macOS**：
```bash
cd "/Applications/World of Warcraft/_forever_/Interface/AddOns"
git clone https://github.com/LoveYouMoreThanCode/KeyMatrix.git
```

---

### 2. 进游戏开启报错显示 & 核对客户端 `Interface` 版本号
进入角色后，在聊天框依次输入两条命令：
```text
/console scriptErrors 1
/run print("Interface =", (select(4, GetBuildInfo())))
```
- [ ] **核对版本号**：看聊天框打印出来的数字（例如 `16001`）是否在 `KeyMatrix.toc` 第 1 行 `## Interface:` 列表里；如果不一样，把它补进第 1 行并提交推送。

---

### 3. 10 分钟实机验收清单（按顺序测一遍）
输入 `/km` 或点击小地图钥匙图标打开面板：

- [ ] **一键应用（布局 + 键位）**：点「一键应用」，确认无 Lua 报错。
- [ ] **检查 4 行视觉排版**：
  - 4 行是否居中水平对齐、宽度一致（条 1 无狮鹫和翻页箭头）；
  - 第 4 行默认底距 `44px` 是否压到经验条/声望条（若压到，用面板里 `底边距 - / +` 微调后点「仅应用 4 行布局」）；
  - 切一次「保留右侧 12 格」取消勾选并点「仅应用 4 行布局」，确认能正常缩成 6 列，再切回 12 格；
  - 如有宠物动作条/施法条叠在上面，按 `ESC → 编辑模式` 把它们拖到第 1 行上方并保存。
- [ ] **检查键位与防冲突**：
  - `W` 前进、`A` 左平移、`D` 右平移、`S` 触发条 3 格 3；
  - `滚轮↑` 触发条 2 格 1、`滚轮↓` 触发条 3 格 1、`Ctrl + 滚轮↑/↓` 缩放视角；
  - 条 4 格 1 鼠标后退键是否避开了自动奔跑（如果不对，点「点击录制鼠标后退键」录一下再点「仅应用键位」）；
  - 按 `Shift + 1`、`Shift + 滚轮`、`Alt + Z` 确认不再翻条/隐藏界面；
  - 按住 `Shift` 左键点动作条按钮，确认不会误拖出技能。
- [ ] **检查 3D 键帽 & 角标美化**：
  - `W / A / D` 空位是否清晰显示立体键帽（`W 前进`、`A 左移`、`D 右移`）；
  - 往 `W` 临时拖一个技能进去，确认键帽自动隐藏；清掉技能后键帽自动恢复；
  - 条 2/3/4 格 1 角标是否清晰显示 `滚↑`、`滚↓`、`侧退`。
- [ ] **检查键盘宏助手 & 原生 `/m` 模板**：
  - 切到 `/km` 第 2 页「键盘宏助手」，点空位检查源码模式是否默认带 `#showtooltip /cast 技能`；
  - 点「选择场景模板 v」，分别试选「1. 一格多技能」（在普通键与滚轮键上确认滚轮键无 `ctrl`）、「6. 防连按误关」、「7. 防打断引导」，点保存后确认动作条格出现红问号宏；
  - 在「简易拖拽模式」从法术书拖一个技能到槽位，确认能正常读取技能名与图标；
  - 敲 `/m` 打开暴雪原生宏窗口，确认右上角出现 `KM 模板 v` 按钮且点击可展开 11 项菜单并一键套用问号图标。
- [ ] **检查一键无损还原**：
  - 点「一键无损还原」，确认原编辑模式布局与原按键全部恢复；测完后再点回「一键应用」。

*(如果实机过程中弹出任何 Lua 报错框，直接把报错框里的文字全选复制下来，或截屏发给 AI，立刻就能定位修复。)*

---

### 4. 截 3 张实机图上传到 CurseForge 项目页
- [ ] **图 1（主图）**：底部 4 行动作条实机画面（展示 `W/A/D` 3D 键帽 + `滚↑/滚↓/侧退` 角标 + 技能图标）。
- [ ] **图 2**：`/km` 第 1 页「布局与键位」面板。
- [ ] **图 3**：`/km` 第 2 页「键盘宏助手」或原生 `/m` 展开 `KM 模板` 菜单。

上传到 CurseForge 项目页的 **Images / Gallery** 栏目。

---

### 5. 一键打 Tag 自动发布到 CurseForge
确认实机零报错且 `X-Curse-Project-ID` 与 `Interface` 号均已推送到 `main` 后，执行：
```bash
git tag v1.0.0
git push origin v1.0.0
```
- 去 GitHub 仓库的 **Actions** 页看 `Package and Release to CurseForge` 跑绿；
- 几分钟内包会自动传到 CurseForge 进入首次审核（通常几小时～1 天通过审核并公开上架）。
