# 更新记录

## 0.0.1 — 2026-12-03

- 开题产出 outline（3–6 块 + 依赖顺序），回答被要求「只讲一块里的一个机制」；页面把骨架一起发给导师。
- 首页「今天复习」：从还没复述过的回答里按时间挑 3 个，点进去就是那个回答（检索练习，不是重看）。
- 每个 iew 块带 	erms（3–6 个真术语），新增只读路由 /<项目>/graph：概念图 + 复述状态（绿=复述过，灰=只是看过）+ 「还没复述过的术语」清单。
- 新增 nswer-spec.md「没有现成方案时：借鉴、对比、推断」：要判断/设计的问题，先标推断、找相似先例、用 compare 讲清边界、给结论前提和可验证实验；这一节预算放宽到 400 字 + 一张 compare 图。

第一个 Windows / DeepSeek Harness 版。

**能用**

- 本机网页学习页：一问一答，每个回答配一张 AI 自己画的 SVG 图；有先后的事可以一页页翻（`steps`）。
- 选中一段追问、备注卡片、复述页、首页的「思维模型」。
- 开题：新项目自动起标题、写底稿、找资料、想 3 个可以接着问的问题。
- 数据全在本机 `%USERPROFILE%\.chalk\`，删项目只挪到 `_deleted/`。

**和上游（macOS + Claude Code）的差别**

- Windows 移植：`install.ps1` 取代 `install.sh` + `.app` + AppleScript；桌面 `.lnk` 快捷方式；`cmd /c start` 开页面。
- 可换后端：默认 `dsh`（`dsh headless --json`，用本机 DSH 已登录的账号），可切 `claude`（原来的 `claude -p` + Opus）。
- 适配 DeepSeek 的输出上限：回答有硬预算（正文 150 字、一张图、SVG 4KB、查资料 3+4 次），被截断时自动带「写短一点」重问一次。
- 回答预算收紧到 120 字 / 一张图 / 4 样东西 / SVG 3KB；思考强度默认 `low`（实测 105 秒，`high` 会卡到十几分钟）`n- 新增 `answer-spec.md`「没有现成方案时：借鉴、对比、推断」——无先例的主题要求找相似先例、讲清边界、给可验证实验`n- 思考强度默认写 `high`（`deepseek-flash` 支持 `low`/`high`/`max`，不支持 `medium`）；默认档一个回答能想几万个 token，要三五分钟。
- headless 的 `--json` 事件只在一段话写完才回传，没有逐字流式；页面在等待时显示已用秒数。试过用默认模式读 stderr 的推理增量，Windows 上管道会攒到最后才给，没用，已回退。
- 学习者画像可配置：`profiles/default.json`、`profiles/embedded-driver.json`，安装时选。
- `topic-spec.md` 增加技术类主题的资料规则（优先芯片手册、厂商应用笔记、官方文档；底稿写具体寄存器/中断号/速率）。
- 新增 `references/embedded-track.md`：嵌入式驱动的学习路线。
- 三个 harness 的 SKILL.md（DSH / Copilot / Claude Code）共用同一份程序和数据。
- 删掉 macOS 专用、依赖无头 Chrome 的 `check.mjs`、`e2e.mjs`、`mac/`。
