# Chalk（Windows / DSH 版）

[![CI](https://github.com/D-Veda/chalk/actions/workflows/ci.yml/badge.svg)](https://github.com/D-Veda/chalk/actions/workflows/ci.yml)


问一句，AI 边讲边画一张图讲给你听。图能一页页翻，讲的是有先后的事；哪段没看懂，选中它接着问；想检查自己懂没懂，用自己的话复述一遍，它把你讲的画出来、和正确的对比。

在你自己的电脑上运行：学习记录存在本机，提问用你本机的 AI 账号（默认 DeepSeek Harness，可切 Claude Code），不经过任何别人的服务器。

```
浏览器里的学习页  ⇄  serve.mjs（本机服务 127.0.0.1:4178）  ⇄  dsh headless（或 claude -p）
                            │
                     %USERPROFILE%\.chalk\<项目>\
```

> 这是一个 Windows 移植版，上游是 [Tasihi89/vibe-learning](https://github.com/Tasihi89/vibe-learning)（MIT，macOS + Claude Code）。改了哪些地方、为什么改，见 [NOTICE.md](NOTICE.md)。

## 需要什么

- Windows 10 / 11
- Node.js 18 以上
- 二选一：
  - **DeepSeek Harness**（桌面版，装好并登录）——默认用它，不花 Claude 额度
  - **Claude Code**（`claude` 已登录）——切过去就是原来的 Opus 后端

## 安装

拿代码，两种都行：

- 从 [Releases](https://github.com/D-Veda/chalk/releases) 下载 chalk-x.y.z.zip，解压后进那个目录；
- 或者 clone：

```powershell
git clone https://github.com/D-Veda/chalk.git
cd chalk
```

然后在 PowerShell 里运行：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

它会做五件事：

1. 把程序复制到 `%USERPROFILE%\.dsh\skills\chalk\`（同时就是 DSH 的 skill）
2. 建数据目录 `%USERPROFILE%\.chalk\`，写一份学习者画像
3. 在桌面放「Chalk」快捷方式
4. 给 DSH 的 headless profile 打开存储凭据、把思考强度设成 `high`（不打开凭据会报 `MISSING_CREDENTIAL`；用 `-SkipDshConfig` 跳过）
5. 装 Copilot 的个人 skill 到 `%USERPROFILE%\.copilot\skills\chalk\`

常用开关：

| 开关 | 作用 |
|---|---|
| `-Profile embedded-driver` | 用嵌入式驱动工程师那份学习者画像（默认 `default`） |
| `-Profile <json 路径>` | 用你自己的画像文件 |
| `-SkipDshConfig` | 不动 `~/.dsh/profiles/headless/cordis.patch.yml` |
| `-SkipCopilot` / `-Claude` | 不装 Copilot skill / 额外装 Claude Code skill |
| `-AutoStart` | 登录时自启服务（网页和 AI 助手就都只当客户端，谁都不用管起服务） |
| `-NoShortcut` / `-NoOpen` | 不建快捷方式 / 装完不打开页面 |
| `-Destination`、`-DataDir` | 换安装位置和数据目录（测试用） |

再运行一次就是更新：程序覆盖，学习记录不动。

## 用

- **打开**：双击桌面「Chalk」，浏览器里就是学习页（服务开了就一直开着）。双击不会弹黑框——快捷方式走的是隐藏启动器 `chalk.vbs`，不是直接跑 node。
- **学**：首页写一句想学的东西，按回车。AI 边讲边画图；有先后的事分几页，点「下一步」翻。
- **追问**：哪段没看懂，用鼠标选中它，点「问 AI」，问答挂在旁边。
- **复述**：鼠标移到回答上，点右上角的复述图标，用自己的话讲一遍。
- **文档**：把资料（Markdown / 文本）放进 `%USERPROFILE%\.chalk\<项目>\files\`，或者把绝对路径写进该项目 `topic.json` 的 `sources`，AI 会去读。PDF 要先转成文本。
- **今天复习**：首页会列 3 个「还没复述过、最久以前」的回答，点进去自己讲一遍；讲过的就不再出现。
- **PDF**：点输入框左边那个回形针，选一份 PDF。服务会把它转成文字（`files/<名字>.pdf.md`），之后的提问就能读到它——它会用 grep 找关键词，不通读。
- **看概念图**：`http://127.0.0.1:4178/<项目>/graph`——这个项目出现过哪些术语、哪些一起出现、哪些所在的回答已经复述过（绿点）、哪些只是看过（灰点），下面还列着「还没复述过的术语」和「别的项目里也出现过」。

### 在哪儿都能叫它起来

| harness | 怎么说 |
|---|---|
| DeepSeek Harness | 打 `/chalk`，或者说「我想学 X」 |
| VS Code 的 GitHub Copilot | 打 `/chalk`（需要 Agent 模式；看不到就打开设置 `chat.useAgentSkills`） |
| Claude Code | 打 `/chalk` |
| 不用 AI 助手 | 直接双击桌面图标，在首页写问题 |

## 学习者画像

每个学习项目都带着 `%USERPROFILE%\.chalk\profile.json` 里的 `learner` 文本，它决定「怎么给他讲」。仓库里带两份：

- `profiles/default.json`：通用，从零学起，术语配大白话。
- `profiles/embedded-driver.json`：嵌入式驱动工程师。先落到芯片/寄存器/时序这些硬件事实上，再讲抽象；术语用真名字；讲 C 并说清跑在中断还是线程；没学过的基础（指针、volatile、对齐、临界区、Cache）先补一句。

改这一段就够，不用改回答格式。已经画好的回答不会变，下一次提问生效。

## 回答为什么慢（以及本仓库怎么处理）

DeepSeek 的输出上限比 Opus 小，而且默认思考档很能想。所以：

- 每次回答有**硬预算**：正文 150 字、一张图、最多 5 样东西、SVG 4KB、查资料最多 3+4 次。写长了会被截断，服务会自动带「写短一点」重问一次。
- **思考强度默认 `low`**：`install.ps1` 会往 `~/.dsh/profiles/headless/cordis.patch.yml` 里写 `reasoningEffort: low`。默认档一个回答能想几万个 token，三五分钟起；`high` 还出现过十几分钟不返回。`deepseek-flash` 支持 `low` / `high` / `max`（不支持 `medium`）。
- **没有逐字流式**：`dsh headless` 的 `--json` 事件只在一段话写完时回传，所以页面在等的时候只显示已用秒数，字不会一个个冒出来。这是 headless 的投影方式决定的，不改 DSH 绕不过去。
- 本机实测（同一道 CDC-NCM 题、带 4KB 底稿）：默认思考档 294 秒 → `high` 148 秒 → `low` + 更紧的预算 **105 秒**。剩下的时间基本是模型出字速度，再压就只能牺牲内容了。

## 换成别的 AI

`app/serve.mjs` 顶部有 `BACKEND`：

- `dsh`（默认）：`startDsh()`，每次提问起一个 `dsh headless` 进程，任务从 stdin 给，读 `text`/`tool_call`/`final` 事件。
- `claude`：`startClaude()`，原来的 `claude -p --output-format stream-json`。

在 `%USERPROFILE%\.chalk\backend.json` 里写 `{"backend":"claude"}` 就切过去。想接 Codex 之类的，照这两个函数再写一个，契约是：输入一段提示词，边写边回调文字，查资料时报状态，最后给全文。

## 目录结构

```
app/                 程序本体（装到 skill 目录的就是这些）
  serve.mjs          本机服务 + 命令行（open / run / stop）
  render.mjs         把 topic.json 和回答格式填进 template.html
  template.html      学习页   home.html  首页
  answer-spec.md     回答格式（AI 每次都照它答）
  topic-spec.md      开题（起标题、写底稿、找资料、想接着问的问题）
  schema.md          数据格式   docs/ 设计与学习科学的依据   AGENTS.md 维护者说明
  vendor/            marked / DOMPurify / KaTeX，本机发，不取 CDN
skills/              三个 harness 的 SKILL.md：dsh / copilot / claude（只是说明书）
profiles/            学习者画像模板
references/          嵌入式驱动学习路线（可选，配合 embedded-driver 画像用）
install.ps1          安装 / 更新
```

## 数据

- 学习记录：`%USERPROFILE%\.chalk\<项目>\`（`topic.json`、`data/qa/*.json`、`files/`）。
- 删掉的项目挪进 `_deleted/`，不真删。
## 卸载

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -Dry     # 先看会删什么
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1          # 真删，保留学习记录
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -DeleteData   # 连学习记录一起删
```

它会反向清掉 `install.ps1` 动过的每一处：停服务、删 skill 目录、Copilot / Claude skill、桌面和登录自启快捷方式、DSH headless profile 里加的那几行（清完是合法的 `[]`）、Chalk 留下的会话日志（只删名字里带 `.chalk` 的）。清完自己验一遍，有残留就列出来并返回非零。

默认**保留学习记录**（`%USERPROFILE%\.chalk\`）；要一起删加 `-DeleteData`。会话日志想留着加 `-KeepSessions`。

## 页面和 AI 助手混着用

推荐的分工：**服务由系统拥有，两个入口都只当客户端。**

- 装的时候加 `-AutoStart`：登录时自动起一次 `node serve.mjs run`，之后网页、DSH、Copilot 谁连上都行，谁都不用负责起服务。
- 网页是唯一的学习界面：看图、选段追问、复述、概念图、今天复习都在页面上。
- AI 助手只做三件事：确认服务在跑（`GET /__vl`）、用一句话建项目（`POST /api/new`）、把页面开到你问的那一题。
- **DSH 里不要让助手去起服务**：它会继承会话的沙箱和进程生命周期，经常起得来写不进数据、或者会话一关就没了。没在跑就双击桌面图标（或者在你自己的终端里跑）。
- 两边共用同一份程序、同一个数据目录 `%USERPROFILE%\.chalk\`，不存在两套记录。

## 改完先跑回归探针

改 `answer-spec.md` / `topic-spec.md` / `serve.mjs` 里的预算之后，别凭感觉——跑一遍固定题目，看回答的「形状」有没有坏：

```powershell
node tools/probe.mjs --slug <项目>        # 5 道题，约 2–4 分钟
node tools/probe.mjs --only infer        # 只跑一道
node tools/probe.mjs --json              # 机器可读
```

每题检查：块数有没有超、有没有被截断、`terms` 有没有、推断题有没有标「推断」、有没有 `compare` 图、用了多少秒。任何一条不过就以非零退出，适合挂在你自己的流程里。

题目在 `tools/golden.json`，按你的领域改；`--only` 里的 id 就是那里面的 `id`。探针只发请求，**不写学习记录**（问答是页面存的）。

## PDF 是怎么读的

PDF 是二进制，模型读不了，所以先转成文字：

- 用 `tools/pdf2text.py`（依赖 Python 3 + `pypdf`）。首次用请跑 `install.ps1 -Pdf`，或者自己 `python -m pip install --user pypdf`。
- 转换结果放在项目的 `files/<名字>.pdf.md`，按「`## 第 N 页`」分页；导师的回答里会先 grep 关键词，再读那一段（几万字的规范不可能通读）。
- 默认只转前 150 页（`CHALK_PDF_PAGES` 可改）；正规规范、手册足够，整本书请自行调大或拆开。
- **扫描件读不了**：如果一页字都抽不到，会明确告诉你是扫描件、需要先 OCR，不会假装读过。

命令行也能加：

```powershell
node serve.mjs pdf <项目> "D:\资料\规范.pdf"
```

## 排错

| 现象 | 处理 |
|---|---|
| 双击图标弹黑框 | `chalk.vbs` 没生效（少数系统禁用了 wscript）。重跑 `install.ps1`，不行时它会自动退回直接跑 node |
| 页面打不开 | 看 `%USERPROFILE%\.chalk\server.log`；端口被占就设 `CHALK_PORT` |
| 说「找不到回答问题的命令行工具」 | DeepSeek Harness 不在默认位置时，在 `backend.json` 里写 `dshExe`、`dshBin` |
| 说「AI 那边还没登录」 | 在 DeepSeek Harness 里登录；或检查 `~/.dsh/profiles/headless/cordis.patch.yml` 里那三行 |
| 回答画到一半断 | 输出上限到了，服务会自动重问；再断就让它问小一点 |
| Copilot 里看不到 skill | 用 Agent 模式、打开 `chat.useAgentSkills`，或放到项目的 `.github\skills\chalk\` |

## 协议

MIT，见 [LICENSE](LICENSE)。第三方库协议见 `app/vendor/`。
