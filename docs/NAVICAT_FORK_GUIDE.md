# DBX Navicat 17 Fork 维护与上游 PR 指南

本仓库已经为你整理好 **3 条清晰分支**，既支持「个人 Fork 自动同步 + 云端打包 + 应用内一键更新」，也支持「向官方 `t8y2/dbx` 提交干净的 PR」：

| 分支 | 内容 | 用途 |
|---|---|---|
| `main` | 干净追踪 `upstream/main`（`t8y2/dbx`） | 上游基线 |
| `pr/navicat-17-shell` | **仅包含纯前端 Navicat 17 改动**（不含个人 CI 脚本，0 后端改动，0 `tokens.css` 改动） | **直接用于向 `t8y2/dbx` 提 PR** |
| `navicat-17` | `pr/navicat-17-shell` + 个人 Fork 自动同步与云端发版 Actions | **长期自用分支（自动跟随上游 + 云端打安装包）** |

---

## 一、快速接入你的 GitHub Fork（首次 3 分钟）

1. 在浏览器打开 `https://github.com/t8y2/dbx`，点击右上角 **Fork** 到你自己的账号（例如 `https://github.com/<你的用户名>/dbx`）。
2. 在本地仓库 `D:\common\myCode\dbx` 绑定你的 Fork 为 `origin` 并推送两条分支（`upstream` 已指向 `https://github.com/t8y2/dbx.git`）：

```powershell
Set-Location D:\common\myCode\dbx
git remote add origin https://github.com/<你的用户名>/dbx.git

# 1. 推送个人自用分支（含自动同步 & 云端打包 Actions）
git push -u origin navicat-17

# 2. 推送干净的 PR 分支（用于向上游提 PR）
git push -u origin pr/navicat-17-shell
```

> 若因浅克隆遇到推送提示，可执行一次 `git fetch upstream --deepen=50` 后再 push。

3. 打开你 Fork 仓库的 **Actions** 页签，点击启用 GitHub Actions。

---

## 二、云端自动打 Windows 安装包（无需本机编译 Rust）

### 方式 A：零配置立即体验（不配任何 Secret 也能打安装包）
1. 进入你 Fork 仓库的 **Actions → Navicat Fork - Build Desktop Release**；
2. 点击 **Run workflow**，Branch 选择 `navicat-17`，直接点运行；
3. 等待构建完成后，去你 Fork 的 **Releases** 页面下载 `DBX_*_x64-setup.exe` 安装即可。

### 方式 B：开启桌面端「一键自动更新」（可选，配 1 次以后永久生效）
如果你想每次云端出新包后，桌面端像官方一样弹窗提示并一键升级：

1. 在本地生成一对 Tauri 更新签名密钥（私钥千万不要提交到 Git）：

```powershell
Set-Location D:\common\myCode\dbx
pnpm.cmd tauri signer generate -w "$env:USERPROFILE\.tauri\dbx-navicat.key"
```

2. 打开你 Fork 仓库的 **Settings → Secrets and variables → Actions**：
   - 在 **Secrets** 新增：
     - `TAURI_SIGNING_PRIVATE_KEY`：粘贴 `$env:USERPROFILE\.tauri\dbx-navicat.key` 的完整文件内容
     - `TAURI_SIGNING_PRIVATE_KEY_PASSWORD`：你刚才设置的密钥密码（如未设密码可留空）
   - 在 **Variables** 新增：
     - `NAVICAT_UPDATER_PUBKEY`：粘贴 `$env:USERPROFILE\.tauri\dbx-navicat.key.pub` 的完整文件内容
3. 重新跑一次 **Navicat Fork - Build Desktop Release**，Workflow 会自动在构建期注入你的 `endpoints` 和 `pubkey`（不修改 Git 里的 `src-tauri/tauri.conf.json`，零上游冲突），并自动发布 `latest.json` 与 `.sig` 签名文件。

---

## 三、定期同步官方 `t8y2/dbx` 新功能

- **云端自动同步**：[navicat-sync-upstream.yml](../.github/workflows/navicat-sync-upstream.yml) 每周一 10:00（UTC+8）自动拉取 `t8y2/dbx` 最新代码合并到 `navicat-17`，跑完 Navicat 单测与前端构建验证后自动推送；你也可以在 Actions 里手动点 **Run workflow** 并勾选 `trigger_release` 同步完直接触发发版。
- **若某次上游改动触发冲突**：Workflow 会自动中止合并并在你的 Fork 自动提一个 Issue 列出冲突文件；在本地执行下面命令解决即可：

```powershell
# 本地一键同步 + 跑单测（加 -TagRelease 可顺手打 tag 触发云端发版）
.\scripts\navicat-sync-and-tag.ps1 -Push
```

---

## 四、向官方 `t8y2/dbx` 提交 PR（使用 `pr/navicat-17-shell`）

推送 `pr/navicat-17-shell` 到你的 Fork 后，打开以下链接即可直接创建 PR：

`https://github.com/t8y2/dbx/compare/main...<你的用户名>:dbx:pr/navicat-17-shell?expand=1`

可直接复制下面的 PR 标题与正文：

### 建议 PR 标题
`feat(ui): add optional Navicat 17-style desktop shell & theme (pure frontend)`

### 建议 PR 正文

```markdown
## Summary

Adds an optional, non-invasive **Navicat 17-style desktop shell & theme** (`Light` / `Dark`) for DBX — implemented **100% on the frontend** with **zero Rust/backend changes** and **zero changes to `tokens.css`**.

Users can switch freely between the **Navicat 17 Shell** and **DBX Native Shell** at any time from **Settings → Appearance** or the bottom status bar.

### Highlights
- **Double-layer Desktop Chrome**: Classic menu bar (`NavicatMenuBar`) + icon-and-label ribbon (`NavicatRibbonToolbar`) with full parity to `AppToolbar.vue` (all 31 props & 27 emits preserved, responsive narrow-window overflow, macOS traffic-light safe inset, Windows drag/dblclick).
- **Navicat 17 Visual Language**: Custom duotone SVG icon suite (`NavicatIcons`), crisp flush tabs, bottom-docked sidebar search, airy 24px zebra DataGrid with Navicat blue selection & muted `(Null)`, inline column type + Chinese/localized comment truncation on line 2 of column headers, flat underline query result tabs, and compact text labels on `EditorToolbar`.
- **Resizable Right Inspector (`NavicatRightInspector`)**: Left-edge drag resize (`220px–680px`, double-click reset), Table Info / Formatted & Shiki syntax-highlighted DDL (with Compact & Word Wrap toggles) / Columns / SQL Snippets dock.
- **Status Bar (`NavicatStatusBar`)**: Connection liveness indicator, sanitized endpoint (`host:port` with IPv6 & credential redaction), active database/schema, open tab count, theme toggle, and one-click restore to DBX Native shell.
- **Strictly Scoped & Reversible**: All theme variables live in `apps/desktop/src/styles/navicat.css` under `html.theme-navicat` / `html[data-ui-shell="navicat"]`. Switching back to DBX Native restores the user's previous layout, density, and palette cleanly.

### Maintainer Note on Default Shell
In this branch, fresh users default to the Navicat shell while existing DBX users keep their current preference. If upstream prefers keeping `dbx` as the default for fresh installs (making Navicat strictly opt-in in Appearance Settings), I am happy to flip the single default constant in `apps/desktop/src/lib/app/uiShell.ts` immediately.

### Verification
- **Zero Rust/backend edits** (`crates/`, `src-tauri/` untouched) and **zero edits to `tokens.css`**.
- `oxlint --vue-plugin`: 0 warnings, 0 errors.
- Vitest: Added 66 unit & regression tests (`uiShell.spec.ts`, `NavicatShell.spec.ts`, `NavicatPolish.spec.ts`); all affected suites pass (191/191).
- `pnpm typecheck`, `pnpm build`, and `pnpm build:docs-export` all pass cleanly.
```
