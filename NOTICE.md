# 出处与本仓库改了什么

## 上游

- 项目：[Tasihi89/vibe-learning](https://github.com/Tasihi89/vibe-learning)
- 协议：MIT
- 上游是 macOS 专用：`.app` 图标、AppleScript、`open -a`，回答走 `claude -p`（Claude Code）。

## 这个仓库做了什么

**1. 移植到 Windows**

| 上游（macOS） | 这里（Windows） |
|---|---|
| `install.sh` + `mac/make-app.mjs` + `setup.mjs` | `install.ps1`：复制到 skill 目录、准备数据目录、桌面 `.lnk`、打开首页 |
| `open -a` 打开页面 | `cmd /c start` |
| `.app` 图标与 AppleScript | 无，桌面快捷方式直指 `node serve.mjs` |
| 无头 Chrome 截图做交互检查 | 删掉了（`check.mjs`、`e2e.mjs`），改成手动 + HTTP 冒烟 |

**2. 换掉后端：从「只能 Claude」变成可换**

- 默认 `dsh`：每次提问起一个 `dsh headless --json` 一次性进程，用本机 DeepSeek Harness 里已登录的账号，不需要另配 API key。
- 仍保留 `claude`：`backend.json` 里写 `{"backend":"claude"}` 就走原来的 `claude -p` + Opus。
- 适配 DeepSeek 的两个现实：输出上限比 Opus 小（回答被截断会自动带「写短一点」重问一次）；`--json` 模式没有逐字流式（改成默认模式，把 stderr 上的推理做成页面的实时进度）。

**3. 学习者画像可配置**

- 上游只有一段写死的默认 learner 文本。这里把「学习者是谁、怎么给他讲」抽成 `profiles/*.json`，安装时选一个复制成 `~/.vibe-learning/profile.json`。
- `profiles/embedded-driver.json` 是嵌入式驱动工程师的版本（先落到芯片/寄存器/时序，再讲抽象），`profiles/default.json` 是通用版本。
- `topic-spec.md` 增加了一条：技术类主题的资料优先芯片手册、厂商应用笔记、官方文档，底稿要写具体寄存器名/中断号/速率。

**4. 三个 harness 共用一份程序**

- DSH：`~/.dsh/skills/vibe-learning/SKILL.md`
- GitHub Copilot（VS Code / Copilot CLI）：`~/.copilot/skills/vibe-learning/SKILL.md`
- Claude Code：`~/.claude/skills/vibe-learning/SKILL.md`

三份 SKILL.md 都只是「怎么开、怎么开项目」的说明，程序和数据只有一份。

## 第三方库

页面用的开源库都在 `app/vendor/`，从本机发给页面，不从 CDN 取：marked、DOMPurify、KaTeX。各自的协议见 `app/vendor/` 下的 LICENSE 文件。
