# 更新记录

## 未发布

- 能读 PDF：输入框左边加了回形针，选一份 PDF 就上传并转成文字（`files/<名字>.pdf.md`），之后的提问会带着「这个项目里的资料」清单，导师先 grep 关键词再读那一段。
- 新增 `tools/pdf2text.py`（Python 3 + pypdf）：按页提取，`## 第 N 页` 分页；扫描件明确报「没有文字层，需要 OCR」；默认前 150 页。
- 新增 `POST /<项目>/api/upload`（application/pdf，上限 80MB）和 `node serve.mjs pdf <项目> <文件>`。

## 0.0.4 — 2026-12-05

- 双击桌面图标不再弹黑框：快捷方式改成 `wscript` + 隐藏启动器 `chalk.vbs`（窗口样式 0），登录自启同样走它。
- 修启动器「下标越界」：VBScript 的 `And` 不短路，不带参数时 `WScript.Arguments(0)` 会抛运行时错误 9。改成先取参数再判断，并在生成的文件里留了注释。
- 服务加 `uncaughtException` / `unhandledRejection` 兜底：之前一个请求出错能把整个服务带走，而且什么都不留。
- 新增 `uninstall.ps1`：反向清掉 install 动过的每一处（服务、skill 目录、两个 skill、两个快捷方式、headless profile 里加的行、会话日志），清完自验；默认保留学习记录，`-DeleteData` 才连记录一起删，`-Dry` 只预演。

## 0.0.3 — 2026-12-04

**网页和 AI 助手混着用（服务归系统，两端都当客户端）**

- `install.ps1 -AutoStart`：登录时自启 `node serve.mjs run`，服务常驻；网页、DSH、Copilot 谁连上都行。
- DSH 的 `SKILL.md` 改成**绝不起服务**：没在跑就让他双击图标。从会话里起的服务会继承沙箱和进程生命周期，起得来写不进、或者关掉会话就没了。
- 首页每 3 秒问一次服务：在 DSH / Copilot 里新建的项目、新冒出的复习项，开着的首页不用刷新就出现。
- 同一个项目同时只回答一个问题：第二个请求直接返回「正在回答上一个问题」（不同项目之间不影响，开题也不占这个名额）。
- `node serve.mjs sweep [天]`：清掉 Chalk 留在 `~/.dsh/sessions` 里的 headless 会话日志（默认 7 天前，`--dry` 只列不删）。


- 首页每 3 秒问一次服务：在 DSH / Copilot 里新建的项目、新冒出的复习项，开着的首页不用刷新就出现。
- 同一个项目同时只回答一个问题：第二个请求直接返回「正在回答上一个问题」（不同项目之间不受影响，开题也不占这个名额）。
- `node serve.mjs sweep [天]`：清掉 Chalk 留在 `~/.dsh/sessions` 里的 headless 会话日志（默认 7 天前，`--dry` 只列不删）。

## 0.0.2 — 2026-12-04

**先看整体结构，再一次只讲一个点**

- 开题时产出 `outline`：3–6 块，每块一句话，带「先学哪块」的依赖顺序；页面把骨架一起发给导师。
- `answer-spec.md` 新增「一次只讲一个点」：一个问题只答一个机制，开头半句定位，不在结尾堆「下一步」清单。
- 回答预算收紧到 120 字 / 一张图 / 最多 4 样东西 / SVG 3KB——AI 回复一长，人只会看前几句。

**没有现成方案时，靠推断而不是编**

- `answer-spec.md` 新增「没有现成方案时：借鉴、对比、推断」：先说这是推断（正文标「（推断）」）、找两三个结构相似的先例、用 `compare` 逐项对比、讲清哪些前提不能迁移、给结论也给前提、给一个十几分钟能验证的实验。
- 这一节有预算豁免：400 字左右 + 一张 `compare` 图，因为塞不进 120 字。

**概念图与复习（把「学过」和「验证过」分开）**

- 每个 `view` 块带 `terms`（3–6 个真术语）。
- 新增只读路由 `/<项目>/graph`：节点=术语、边=同一次回答里一起出现、**绿=那个回答复述过、灰=只是看过**，下面列「还没复述过的术语」和「别的项目里也出现过」。
- 首页新增「今天复习」：从还没复述过的回答里按时间挑 3 个，点进去直接到那个回答（检索练习，不是重看）。

**速度与稳定**

- 默认思考强度 `low`。同一道 CDC-NCM 题实测：默认档 294 秒 → `high` 148 秒 → `low` + 更紧预算 **105 秒**；`high` 还出现过两次十几分钟不返回。
- `deepseek-flash` 支持 `low` / `high` / `max`，**不支持 `medium`**（会报 `UNSUPPORTED_REASONING_EFFORT`）。
- 回答被输出上限截断时，自动带「写短一点」重问一次；重问前会清掉页面上次的内容。

## 0.0.1 — 2026-12-03

第一个 Windows / DeepSeek Harness 版。

**能用**

- 本机网页学习页：一问一答，每个回答配一张 AI 自己画的 SVG 图；有先后的事可以一页页翻（`steps`）。
- 选中一段追问、备注卡片、复述页、首页的「思维模型」。
- 开题：新项目自动起标题、写底稿、找资料、想 3 个可以接着问的问题。
- 数据全在本机 `%USERPROFILE%\.chalk\`，删项目只挪到 `_deleted/`。

**和上游（macOS + Claude Code）的差别**

- Windows 移植：`install.ps1` 取代 `install.sh` + `.app` + AppleScript；桌面 `.lnk` 快捷方式；`cmd /c start` 开页面。
- 可换后端：默认 `dsh`（`dsh headless --json`，用本机 DSH 已登录的账号），可切 `claude`（原来的 `claude -p` + Opus）。
- 适配 DeepSeek 的输出上限与速度：硬预算、截断重问、思考强度可调。
- 学习者画像可配置：`profiles/default.json`、`profiles/embedded-driver.json`，安装时选。
- `topic-spec.md` 增加技术类主题的资料规则（优先芯片手册、厂商应用笔记、官方文档；底稿写具体寄存器/中断号/速率）。
- 新增 `references/embedded-track.md`：嵌入式驱动的学习路线。
- 三个 harness 的 SKILL.md（DSH / Copilot / Claude Code）共用同一份程序和数据。
- 删掉 macOS 专用、依赖无头 Chrome 的 `check.mjs`、`e2e.mjs`、`mac/`。
- CI（Windows 冒烟）与 Release 工作流（打 zip + sha256，挂到 Release）。
