---
name: vibe-learning
description: 打开 Vibe Learning：一个在本机网页里学东西的小程序，问一句，AI 边讲边画一张图讲给你听，图可以一页页翻。用户说「/vibe-learning」「打开 Vibe Learning」「打开学习页」「我想学 X」「Vibe Learning 怎么用」「更新 Vibe Learning」「卸载 Vibe Learning」时使用。
---

# Vibe Learning（Claude Code）

学是在浏览器的网页里学；Claude Code 这边只负责打开、开项目、排错。Windows + PowerShell（macOS 上把 `Start-Process` 换成 `open`，把 `%USERPROFILE%` 换成 `~`）。

程序在 `%USERPROFILE%\.dsh\skills\vibe-learning\`，数据在 `%USERPROFILE%\.vibe-learning\`。默认后端是 DeepSeek Harness；想用 Claude Code 回答，把 `backend.json` 写成 `{"backend":"claude"}`（要用 `claude` 登录）。

## 打开

```powershell
(Invoke-RestMethod -Uri 'http://127.0.0.1:4178/__vl' -TimeoutSec 2).app
```

有回应就 `Start-Process 'http://127.0.0.1:4178/'`；没有就：

```powershell
$VL = "$env:USERPROFILE\.dsh\skills\vibe-learning"
Start-Process -FilePath 'node' -ArgumentList @("`"$VL\serve.mjs`"")
```

## 我想学 X

```powershell
$q = '他的原话'
$body = @{ q = $q } | ConvertTo-Json -Compress
$r = Invoke-RestMethod -Uri 'http://127.0.0.1:4178/api/new' -Method Post `
  -ContentType 'application/json; charset=utf-8' `
  -Headers @{ Origin = 'http://127.0.0.1:4178' } `
  -Body ([System.Text.Encoding]::UTF8.GetBytes($body))
Start-Process ("http://127.0.0.1:4178/" + $r.slug + "/?ask=" + [uri]::EscapeDataString($q))
```

## 怎么用（讲给他听）

- 首页写一句想学的，按回车；AI 边讲边画，有先后的事分几页翻。
- 选中一段点「问 AI」，问答挂在旁边。
- 鼠标移到回答上点复述图标，用自己的话讲一遍，它画出来和正确的对比。
- 资料放 `%USERPROFILE%\.vibe-learning\<项目>\files\`，或写进 `topic.json` 的 `sources`。

## 出问题

- 页面打不开：看 `%USERPROFILE%\.vibe-learning\server.log`。
- 说「AI 那边还没登录」：跑 `claude` 登录，或者回 DeepSeek Harness 里登录。
