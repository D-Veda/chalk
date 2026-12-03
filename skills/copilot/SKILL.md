---
name: vibe-learning
description: 打开 Vibe Learning：一个在本机网页里学东西的小程序，问一句，AI 边讲边画一张图讲给你听，图可以一页页翻。用户说「打开 Vibe Learning」「打开学习页」「我想学 X」「用 Vibe Learning 学 X」「我该学什么」「Vibe Learning 怎么用」「更新 Vibe Learning」「Vibe Learning 打不开」时使用。
---

# Vibe Learning

学是在浏览器的网页里学；这个 skill 只负责打开、开项目、排错。Windows + PowerShell。

程序在 `%USERPROFILE%\.dsh\skills\vibe-learning\`（`install.ps1` 装的），数据在 `%USERPROFILE%\.vibe-learning\`。回答默认用本机的 DeepSeek Harness（已登录的账号），不花 Claude 的额度。

## 打开

```powershell
(Invoke-RestMethod -Uri 'http://127.0.0.1:4178/__vl' -TimeoutSec 2).app
```

有回应（`vibe-learning`）就开页面：

```powershell
Start-Process 'http://127.0.0.1:4178/'
```

没有就起服务：

```powershell
$VL = "$env:USERPROFILE\.dsh\skills\vibe-learning"
Start-Process -FilePath 'node' -ArgumentList @("`"$VL\serve.mjs`"")
```

## 我想学 X

服务开着的前提下，给他开一个项目（`$q` 换成他的原话）：

```powershell
$q = '他的原话'
$body = @{ q = $q } | ConvertTo-Json -Compress
$r = Invoke-RestMethod -Uri 'http://127.0.0.1:4178/api/new' -Method Post `
  -ContentType 'application/json; charset=utf-8' `
  -Headers @{ Origin = 'http://127.0.0.1:4178' } `
  -Body ([System.Text.Encoding]::UTF8.GetBytes($body))
Start-Process ("http://127.0.0.1:4178/" + $r.slug + "/?ask=" + [uri]::EscapeDataString($q))
```

页面会自己开始回答，一个回答通常 1 到 3 分钟。告诉他回答在浏览器里。

他还没想好学什么时：先看 `%USERPROFILE%\.vibe-learning\profile.json` 里的画像；嵌入式方向可以读 `$VL\references\embedded-track.md`，按「挑顺序的办法」给他两三个具体选择，别整篇贴出来。

## 怎么用（讲给他听）

- 首页写一句想学的，按回车。AI 边讲边画图；有先后的事分几页，点「下一步」翻。
- 哪段没看懂，选中它，点「问 AI」，问答挂在旁边。
- 想检查自己懂没懂：鼠标移到回答上，点右上角的复述图标，用自己的话讲一遍，它把你讲的画出来和正确的对比。
- 资料直接喂：Markdown/文本放进 `%USERPROFILE%\.vibe-learning\<项目>\files\`，或把绝对路径写进 `topic.json` 的 `sources`。

## 别做的

- 不要删改 `%USERPROFILE%\.vibe-learning\` 里的学习记录，那是他的历史。
- 不要为了快就把 `answer-spec.md` 里的画图规则删掉：图是这个产品的主干。

## 出问题

- 页面打不开：看 `%USERPROFILE%\.vibe-learning\server.log`；端口被占就设 `VIBE_LEARNING_PORT`。
- 说「找不到回答问题的命令行工具」：DeepSeek Harness 找不到，检查它是否装在 `%LOCALAPPDATA%\Programs\DeepSeek Harness\`。
- 说「AI 那边还没登录」：在 DeepSeek Harness 里登录一次。
