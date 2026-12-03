# Vibe Learning：给维护它的 AI 看

新开一个会话，先读这一页：产品是什么、怎么运转、改东西要守的规矩。在这个目录里开会话，Claude Code 会自动读到它（`CLAUDE.md` 引用了它），Codex 也会读。给人看的说明在 `README.md`；页面和回答为什么是现在这样，在 `docs/design.md`。

**本机如果有 `local/` 文件夹**（不进 git），里面是维护者自己的笔记，先读 `local/NOTES.md`，它补充、也优先于这一页。

学习者用中文，回复也用中文，用大白话，少用缩写和行话。

**仓库布局**：这一页说的文件都在本文件夹（仓库的 `app/`）。`install.ps1` 把它们平铺到 `%USERPROFILE%\.dsh\skills\vibe-learning\`，再把 `../skills/dsh/SKILL.md` 放成那个目录的 `SKILL.md`、把 `../references/` 一起复制过去；`../profiles/` 只在仓库里，装完变成数据目录的 `profile.json`。

## Windows 版差异（这一份和上游 Mac 版不一样的地方）

上游是 `Tasihi89/vibe-learning`，MIT。移植到 Windows + DSH 时改了这些，改别的东西时别把它们改回去：

- **装**：`install.sh` + `mac/make-app.mjs` + `setup.mjs` 换成 `install.ps1`：复制到 `%USERPROFILE%\.dsh\skills\vibe-learning\`、准备数据目录、在桌面放 `.lnk` 快捷方式（目标 `node <skill>\serve.mjs`）、打开首页。没有 `.app`、没有 AppleScript、不下载 Node（要求本机已有 Node 18+）。
- **打开浏览器**：`serve.mjs` 的 `openBrowser()` 在 Windows 上用 `cmd /c start`，Mac 上还是 `open`。
- **后台服务**：`spawn(..., { detached: true, windowsHide: true })`，不弹黑框。
- **Claude 可执行文件**：`serve.mjs` 顶上的 `CLAUDE_BIN`，Windows 用 `claude.exe`，可用 `VIBE_LEARNING_CLAUDE` 覆盖。
- **AI 后端**：默认 `dsh`——`startDsh()` 每问起一个 `dsh headless --json` 一次性进程（任务从 stdin 给，因为提示词上万字，命令行放不下），读 `text` / `tool_call` / `final` 事件，用 `--permission-mode workspace-write` 把写限制在项目目录。`backend.json` 里写 `{"backend":"claude"}` 才走原来的 `startClaude()`。DeepSeek 的输出上限比 Opus 小，长图会写到一半断掉：`cutOff()` 发现最后一个 JSON 没写完，就带上 `DSH_SHORT`（要求画短）重问一次，页面靠 `onStatus` 的 reset 清掉上一次的字。改这一块要两头一起改。
- **学习者画像**：仓库的 `profiles/*.json` 是画像模板（`default` 通用、`embedded-driver` 嵌入式驱动工程师），安装时选一份复制成 `~/.vibe-learning/profile.json`，之后由学习者自己改。`topic-spec.md` 加了技术类主题的一条规则：sources 优先手册与官方文档，brief 要写具体寄存器/中断号/速率。这是「按学习者实际情况调整」的入口，不是写死在代码里的默认值。
- **学习路线**：`references/embedded-track.md`，他问「我该学什么」时按它挑，别整篇贴给他。
- **skill 位置**：DSH 扫描 `~/.dsh/skills/<名字>/SKILL.md`，所以这个文件夹本身就是 DSH 的 skill；在 Claude Code 里也能当 skill 用，但里面的命令是 PowerShell 的。
- **删掉的**：`setup.mjs`（Mac 应用图标）、`mac/`、`check.mjs`、`e2e.mjs`（它们都依赖 macOS 的 Chrome 路径和无头截图流程）。要恢复自动检查，需要在 Windows 上重写，别照抄。
- **沙箱**：服务要往 `~/.vibe-learning/` 写，DSH 的 pwsh 沙箱默认挡住；从 skill 里起服务时要一次完全访问权限。用户双击桌面图标起服务不受影响。

## 一分钟了解

一个在自己电脑上运行的学习小产品。学习者在首页写一句想学的，AI 回答，每个回答配一张 AI 自己画的图（SVG），帮他在脑子里搭起模型；讲的是有先后的事，这张图分几页亮出来，边讲边画：每页出一个变化，讲它的话就画在图里、挨着它（`answer-spec.md`「一步步翻」）。回答里哪段没懂，选中它接着问，问答挂在旁边的备注里，备注还能展开成整页；左边的目录、顶上的地图记着一路是怎么问下来的。想检查自己懂没懂，点白框右上角的图标开一页复述，用自己的话讲，AI 把他讲的模型画出来、和正确的对比、改正；改好的图可以收进首页的「思维模型」。

```
浏览器里的页面  ⇄  serve.mjs（本机服务，127.0.0.1:4178）  ⇄  dsh headless（这台电脑上已经登录的 DeepSeek Harness；也可以切成 claude -p）
                         │
                  ~/.vibe-learning/<项目>/：topic.json、data/qa/<id>.json、files/
```

- **装**：`install.ps1` 把这个文件夹放到 `%USERPROFILE%\.dsh\skills\vibe-learning\`（它本身就是 DSH 的 skill，`SKILL.md` 在根目录），把 `profile.default.json` 复制成 `%USERPROFILE%\.vibe-learning\profile.json`，在桌面放 `.lnk`，再打开首页。要求本机已有 Node 18+ 和 DeepSeek Harness（默认后端）。再运行一次 `install.ps1` 就是更新，学习记录不动。
- **打开**：点桌面上的「Vibe Learning」，或者 `node serve.mjs`，两者一样：服务没开就在后台开起来（`windowsHide`，不弹黑框），再在浏览器里打开首页 `http://127.0.0.1:4178/`。服务一直开到关机。在 DSH 里打 `/vibe-learning` 也行（照 `SKILL.md` 打开）。
- **开新项目**：首页写一句话 → `POST /api/new` 建好 `<项目>/topic.json`（带 `preparing`）→ 页面跳到 `/<项目>/?ask=<原话>`，自己开始回答这句话。同时服务在后台（`prepareTopic`）照 `topic-spec.md` 让 AI 起标题、写底稿、找资料、想几个接着问的问题，写回 `topic.json`；页面发现它变了，不刷新就换上新标题。
- **提问**：`template.html` 里的 `buildPrompt()` 把材料拼成一条消息：学习者是谁、项目、资料在哪、底稿、`answer-spec.md` 全文、这一页是怎么一路长出来的、这一页最近 5 个问答、是不是在备注卡片里问的、问题本身。发到 `api/ask`，服务用 `runAgent()` 按后端起进程（默认 `startDsh()`：`dsh headless --json`；切成 claude 时是 `claude -p` + Opus）。回答是一行一个 JSON（文字块、图块），服务边收边转给页面，页面边收边画，写完存成 `data/qa/<id>.json`。
- **AI 能碰什么**：能上网查；默认只读得到这个项目的文件夹和 `sources` 里写的路径（数据目录的 `settings.json` 里 `readAnywhere: true` 时整台电脑都读得到）；只能往项目的 `files/` 里写；不能运行命令。见 `serve.mjs` 的 `CLAUDE_TOOLS`。
- **页面自己更新**：开着的页面每两秒问一次 `api/rev`。`template.html`、`home.html`、`answer-spec.md` 改了就刷新；`topic.json` 变了就重新取项目信息。

## 换成别的 AI（Codex 等）

只有 `serve.mjs` 的 `startAgent()` 在挑后端：`startDsh()`（默认）和 `startClaude()`。两个函数的契约一样：输入一段文字（提示词），输出要边写边交出文字（`onDelta`），查资料时报个状态（`onStatus`），最后给出全文。换成别的命令行 AI，照着写第三个，再按它的权限模型给同样的边界（能上网、只读项目文件夹、只写 `files/`、不能运行命令）。画图的质量要实际问几个问题看看，回答格式在 `answer-spec.md`。

## 文件

| 文件 | 用途 |
|---|---|
| `SKILL.md` | 仓库里在 `../skills/dsh/`：DSH 的 skill（打开、我想学 X、我该学什么、更新、能读整台电脑、出问题、卸载）。`../skills/copilot/`、`../skills/claude/` 是另外两个 harness 的同款说明书 |
| `install.ps1` | 仓库根目录：安装和更新（复制 `app/` 到 `%USERPROFILE%\.dsh\skills\vibe-learning\`、准备数据目录、配 DSH headless、装 Copilot skill、桌面快捷方式、打开首页） |
| `../profiles/` | 学习者画像模板：`default.json`、`embedded-driver.json` |
| `../references/embedded-track.md` | 嵌入式驱动的学习路线，他问「该学什么」时按它挑 |
| `serve.mjs` | 本机服务，也是命令行：`node serve.mjs` 打开首页，`node serve.mjs <项目>` 打开某个项目，`stop` 关掉，`run` 前台运行。首页、开新项目（后台开题）、学习页、存取问答、提问都在这里 |
| `render.mjs` | 现场把 `topic.json` 和回答格式填进 `template.html`；首页的项目列表；检查一个项目的数据格式 |
| `template.html` | 学习页，所有项目共用，不为某个项目改它。AI 画的 SVG 在这里清理（去掉脚本和外部资源、给 id 加前缀）后放进页面 |
| `home.html` | 首页：开新项目、学过的项目、收进来的思维模型 |
| `answer-spec.md` | 回答格式：页面上的 AI 每次都照它答 |
| `topic-spec.md` | 开题：新项目建好后，后台的 AI 照它起标题、写底稿、想接着问的问题 |
| `schema.md` | 数据目录、`topic.json`、`data/qa/` 的格式 |
| `vendor/` | 页面用的开源库（marked、DOMPurify、KaTeX），服务从 `/_vendor/` 发给页面，不从 CDN 取 |
| `docs/design.md` | 设计记录 |
| `docs/learning-science.md` | 设计背后的研究证据 |

服务固定在 `127.0.0.1:4178`（`VIBE_LEARNING_PORT` 可改），数据目录 `~/.vibe-learning/`（`VIBE_LEARNING_HOME` 可改），见 `schema.md`。`serve.mjs`、`render.mjs` 改过以后再运行 `node serve.mjs`，会自动重启服务；`template.html`、`home.html`、`answer-spec.md` 改了不用重启，开着的页面两秒内自己刷新。

## 改东西

- 对页面有意见，改 `template.html`；要改回答格式，改 `answer-spec.md`；改了数据结构，同时改 `schema.md`。改完起一个测试服务，把首页和每个项目的页面都打开看一遍（`Invoke-WebRequest` 抓下来看有没有报错、看 `server.log`），别只看首页。
- 想要的是少。加功能前先问学习者；页面上不放操作说明类的文字。`docs/design.md` 里记着试过、去掉了的东西。
- 回答格式和发给 AI 的材料里，不写要不要读文件、要不要上网查，让它自己安排。
- 改了 `serve.mjs` 或 `render.mjs`，服务又正开着（`Invoke-RestMethod http://127.0.0.1:4178/__vl` 有回应、`code` 和现在的文件对不上），改完重启一次：再跑一遍 `node serve.mjs`，它发现代码变了会自己重启。页面会自己刷新，服务不会。
- 只在本地提交 git，推送前问学习者。提交说明、代码注释、文档会公开，不写学习者个人的事和他的原话。
- 定下来的设计决定，写进 `docs/design.md`，写清原因。

## 数据

- 学习者的问答和资料，不改不删，除非他要求。改数据前先看清 `data/qa/` 里有哪些文件、各是什么时候写的，他可能刚在页面上问过。
- 他对回答不满意（看不懂、太简略、太白话）：先找 `answer-spec.md` 里是哪一条让回答变成这样，改它。要重画已有的回答时，先把项目的 `data/` 和 `topic.json` 复制到数据目录下的 `_backup/<日期时间>-<项目>/`，再按新格式改写 `blocks`，问题和时间不动。
- 重画被备注引用过的回答：别的问答的 `anchor.text` 是在这个回答里选中的原文，页面靠它找位置。重画后要在新回答里挑对应的那一段，改掉 `anchor` 的 `text`、`start`、`end`，再在页面上确认备注还对得上。

## 测试

- Windows 版没有 `check.mjs`（Mac 版靠无头 Chrome 截图跑交互，Windows 上还没重写）。要看页面，起一个测试服务，用 `Invoke-WebRequest` 把 `/`、`/<项目>/` 抓下来，看 `server.log` 有没有异常，再自己动手点一遍。
- 要测真实的提问、开题，另起一个服务，用临时的数据目录和端口，测完删掉，别动学习者真实的数据：

```powershell
$env:VIBE_LEARNING_HOME = '<临时目录>'
$env:VIBE_LEARNING_PORT = '4188'
node serve.mjs run        # 前台跑；新开一个窗口，退出它服务就停了
```

- 测安装：`powershell -ExecutionPolicy Bypass -File install.ps1 -Destination '<临时目录>\skill' -DataDir '<临时目录>\data' -NoShortcut -NoOpen`，不碰真的 skill、桌面和数据。
- 本机请求别走系统代理；`Invoke-RestMethod` 会读 `HTTP_PROXY`，需要时加 `-NoProxy`。
