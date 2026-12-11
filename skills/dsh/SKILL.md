---
name: chalk
description: 打开 Chalk：一个在本机网页里学东西的小程序，问一句，AI 边讲边画一张图讲给你听，图可以一页页翻。用户说「/chalk」「打开 Chalk」「打开学习页」「我想学 X」「用 Chalk 学 X」「我该学什么」「Chalk 怎么用」「更新 Chalk」「让 Chalk 能读我电脑上的文件」「Chalk 打不开 / 报错」「卸载 Chalk」时使用。
---

# Chalk

这个 skill 所在的文件夹就是整个程序，下面记作 `$VL`。学是在浏览器的网页里学，这边只负责打开、开项目、排错。跟用户说话用中文、大白话，除非他问，不讲技术细节。

```
浏览器里的学习页  ⇄  serve.mjs（本机服务，127.0.0.1:4178）  ⇄  dsh headless（本机已登录的 DeepSeek Harness）
                        │
                 %USERPROFILE%\.chalk\<项目>\：topic.json、data/qa/、files/
```

- **默认后端是 DeepSeek Harness**：每次提问起一个一次性的 `dsh headless` 进程，用本机已登录的账号，不用另外配 API key。
- 想换成 Claude Code（要先 `claude` 登录）：数据目录的 `backend.json` 里写 `{"backend":"claude"}`。
- 数据目录 `%USERPROFILE%\.chalk\` 和程序目录分开，更新、重装都不动学习记录。

**权限**：这个 skill 本身只发本机 HTTP 请求，不写文件——服务跑不跑、写不写 `%USERPROFILE%\.chalk\` 是服务的事，不是这次命令的事。所以**不要替用户起服务**（见下）。

## 打开

先看服务在不在跑：

```powershell
(Invoke-RestMethod -Uri 'http://127.0.0.1:4178/__vl' -TimeoutSec 2).app
```

有回应（`chalk`）就开页面：

```powershell
Start-Process 'http://127.0.0.1:4178/'
```

**没回应的话，不要自己起服务。** 服务要写 `%USERPROFILE%\.chalk\`，还自己再起 `dsh headless` 子进程；从这边启动的服务会继承会话的沙箱和进程生命周期，经常起得来写不进去，或者关掉会话就没了。告诉他二选一，然后等他回话：

- 双击桌面上的「Chalk」（最稳）；
- 或者在他自己的终端里跑 `node "$VL\serve.mjs"`（`$VL` 是 `%USERPROFILE%\.dsh\skills\chalk`）。

装的时候如果加过 `-AutoStart`，登录后服务一直是起着的，这一步通常不用做。

起好告诉他一句：首页在浏览器里开好了。他第一次用、或者问怎么用，照下面「怎么用」讲。

## 我想学 X

1. 照上面把服务开起来，确认 `__vl` 有回应。
2. 给他开一个项目，`$q` 换成他的原话：

```powershell
$q = '他的原话'
$body = @{ q = $q } | ConvertTo-Json -Compress
$r = Invoke-RestMethod -Uri 'http://127.0.0.1:4178/api/new' -Method Post `
  -ContentType 'application/json; charset=utf-8' `
  -Headers @{ Origin = 'http://127.0.0.1:4178' } `
  -Body ([System.Text.Encoding]::UTF8.GetBytes($body))
Start-Process ("http://127.0.0.1:4178/" + $r.slug + "/?ask=" + [uri]::EscapeDataString($q))
```

3. 页面会自己开始回答这句话。告诉他回答在浏览器里，一个回答通常 1 到 3 分钟。

**他还没想好学什么时**：先读 `%USERPROFILE%\.chalk\profile.json` 看他的画像。如果是嵌入式方向，读 `$VL\references\embedded-track.md`（按「挑顺序的办法」）给他两三个具体选择；别的方向就按他的工作场景提两三个，别把整篇贴出来。他选了再开项目。

## 怎么用（讲给他听）

- 首页写一句想学的东西，按回车。AI 一边讲一边画图；有先后的事，图分几页，点「下一步」翻。
- 哪段没看懂，选中它，点「问 AI」，问答挂在旁边；还能在备注里接着追问，或者点开成一整页。
- 想检查自己懂没懂：鼠标移到回答上，点右上角的复述图标，用自己的话讲一遍，AI 把他讲的画出来、和正确的对比、帮他改对；改好的图能收进首页的「思维模型」。
- **首页的「今天复习」**：从还没复述过的回答里挑最久以前的 3 个，点进去就是那个回答。别让他重看，让他用自己的话讲一遍；讲完这条就从列表里消失。
- 资料可以直接喂：把 Markdown/文本放进 `%USERPROFILE%\.chalk\<项目>\files\`，或者把绝对路径写进 `topic.json` 的 `sources`；PDF 要先转成文本。

## 看概念图

`http://127.0.0.1:4178/<项目>/graph`：这个项目里出现过的术语、哪些一起出现过、哪些所在的回答已经复述过（绿点）、哪些只是看过（灰点），下面还列着「这些术语还没复述过」和「别的项目里也出现过」。

- 打开：`Start-Process ("http://127.0.0.1:4178/" + $slug + "/graph")`
- 节点来自每个回答的 `terms`。旧回答没有这个字段，图会是空的，正常。
- 他问「我学过什么 / 哪些还没复习」时，先开这个页，别凭印象说。

## 他要把一份 PDF 加进来

页面输入框左边有回形针，他自己点最省事。他要你帮忙加，用命令行（`$VL` 是 skill 目录）：

```powershell
node "$VL\serve.mjs" pdf <项目 slug> "D:\资料\xxx.pdf"
```

- 转好的文字在项目 `files/<名字>.pdf.md`，按页分；之后的回答会自动带上「这个项目里的资料」清单。
- 报 `no_python`：让他跑 `python -m pip install --user pypdf`。
- 报「扫描件」：这份 PDF 没有文字层，得先 OCR 再放回来；别告诉他能读。
- 只转前 150 页；整本书要读，把 `CHALK_PDF_PAGES` 调大或拆开。

## 学习者画像

`%USERPROFILE%\.chalk\profile.json` 里的 `learner` 决定「怎么给他讲」，每个项目都带着它。

- 他觉得讲得太浅、太绕、太像教科书：改这一段，别改回答格式。改完下次提问生效，已经画好的回答不会变。
- 仓库里有两份模板：`profiles/default.json`（通用）、`profiles/embedded-driver.json`（嵌入式驱动工程师）。换法：`install.ps1 -Profile embedded-driver`。
- 这一段是「他怎么学」，别往里写具体课程内容；课程内容属于那个项目的 `topic.json`。

## 换后端

`%USERPROFILE%\.chalk\backend.json`：

```json
{ "backend": "claude" }
```

改完重启服务（`node "$VL\serve.mjs" stop`，再打开一次）。不写这个文件就是 `dsh`。切 `claude` 前确认 `claude` 已经登录。

DeepSeek 输出上限比 Opus 小：服务把「写短一点」写进了给它的提示，回答被截断时自动重问一次；还在截断就让他问得更小一点（一次只问一个点）。

## 更新

```powershell
& '<仓库目录>\install.ps1' -Source '<新下载的仓库目录>'
```

学习记录不动。

## 让他能读电脑上的文件

页面上的 AI 默认只读得到项目自己的文件夹。他想让它讲自己电脑上的代码、项目、手册时，先说清风险：打开后它能读这台电脑上的所有文件，也会上网查资料，网页里藏的骗人的话可能骗它去读私人文件。他同意了，写 `%USERPROFILE%\.chalk\settings.json`：

```json
{ "readAnywhere": true }
```

下一次提问起生效；想关掉就删掉这一项。

## 在 VS Code 的 Copilot 里用

同一份程序也是 Copilot 的 agent skill，个人 skill 在 `%USERPROFILE%\.copilot\skills\chalk\`（VS Code 和 Copilot CLI 都读）。在 VS Code 里打 `/chalk`，或者说「我想学 X」。

他问「VS Code 里怎么没看到」：检查 Chat 是 Agent 模式、设置里 `chat.useAgentSkills` 打开；只想给一个项目用就放到项目的 `.github\skills\chalk\`。

## 出问题

- **页面打不开、图标没反应**：看 `%USERPROFILE%\.chalk\server.log`；也可以前台跑 `node "$VL\serve.mjs" run`。端口 4178 被占了就用 `CHALK_PORT` 换一个。
- **说「找不到回答问题的命令行工具」**：既没有 `claude` 也找不到 DeepSeek Harness。DSH 装在别处时，在 `backend.json` 里写 `dshExe`（`DeepSeek Harness.exe` 的完整路径）和 `dshBin`（`...\resources\app.asar\dsh\node_modules\@deepseek-ai\dsh\lib\bin.js`）。
- **说「AI 那边还没登录」**：DSH 没登录，或者 headless 用的凭据被关了。`%USERPROFILE%\.dsh\profiles\headless\cordis.patch.yml` 里要保留这三行（`install.ps1` 会写）：

  ```yaml
  - id: credentials
    disabled: false
  - id: authorization
    disabled: false
  - id: deepseek-account
    disabled: false
  ```

- **回答画到一半就断**：输出上限到了，服务会自动重问；再断就让他问小一点。
- **用量到上限**：等额度恢复再问。
- **磁盘/会话变多**：跑 `node "$VL\serve.mjs" sweep 7`（默认清 7 天前 Chalk 留下的 headless 会话日志，加 `--dry` 只列不删）——只动 `~/.dsh/sessions` 里带 `.chalk` 的目录，不碰学习记录。
- **起服务被沙箱拒绝**：别在这里起，让他双击桌面图标；起服务这件事不归你管。

## 卸载

在仓库目录里跑（先加 `-Dry` 看会删什么）：

```powershell
powershell -ExecutionPolicy Bypass -File .\<仓库目录>\uninstall.ps1 -Dry
powershell -ExecutionPolicy Bypass -File .\<仓库目录>\uninstall.ps1
```

默认保留学习记录（`%USERPROFILE%\.chalk\`）；要全清就加 `-DeleteData`。

仓库不在手边时手动三步：`node "$VL\serve.mjs" stop`、删掉 `$VL` 目录、删掉桌面 `Chalk.lnk` 和 `%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\Chalk.lnk`；再提醒他 `~/.dsh/profiles/headless/cordis.patch.yml` 里 Chalk 加的那几行可以删。
## 改它

想改页面、回答的样子：在 `$VL` 里开一个会话，先读 `AGENTS.md`。回答格式在 `answer-spec.md`，开题在 `topic-spec.md`，数据结构在 `schema.md`。
