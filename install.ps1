# Chalk：Windows 安装 / 更新
#
#   powershell -ExecutionPolicy Bypass -File .\install.ps1
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -Profile embedded-driver
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -Source D:\下载\chalk
#
# 做五件事：把 app/ 装成 skill（同时是程序本体）、准备数据目录和学习者画像、
# 给 DSH 的 headless profile 打开存储凭据、装 Copilot 的个人 skill、在桌面放快捷方式。
# 再运行一次就是更新：程序覆盖，学习记录（%USERPROFILE%\.chalk\）不动。

[CmdletBinding()]
param(
  [string]$Source = $PSScriptRoot,
  [string]$Destination = (Join-Path $env:USERPROFILE '.dsh\skills\chalk'),
  [string]$DataDir = (Join-Path $env:USERPROFILE '.chalk'),
  [string]$Profile = 'default',
  [string]$Node,
  [switch]$SkipDshConfig,
  [switch]$SkipCopilot,
  [switch]$Claude,
  [switch]$AutoStart,
  [switch]$Pdf,
  [switch]$NoShortcut,
  [switch]$NoOpen
)

$ErrorActionPreference = 'Stop'
function Say($m) { Write-Host $m }

# ---------- node ----------
if (-not $Node) {
  $cmd = Get-Command node.exe -ErrorAction SilentlyContinue
  if ($cmd) { $Node = $cmd.Source }
  elseif (Test-Path (Join-Path $env:ProgramFiles 'nodejs\node.exe')) { $Node = Join-Path $env:ProgramFiles 'nodejs\node.exe' }
}
if (-not $Node -or -not (Test-Path $Node)) {
  throw '没找到 node。先装 Node.js 18 以上（https://nodejs.org），装好重开一个终端再运行这个脚本。'
}
Say "Node：$Node"

$Source = (Resolve-Path $Source).Path
$appDir = Join-Path $Source 'app'
if (-not (Test-Path (Join-Path $appDir 'serve.mjs'))) {
  throw "在 $Source 下没找到 app\serve.mjs。这个脚本要在仓库根目录运行。"
}

# ---------- 程序 ----------
$Destination = [System.IO.Path]::GetFullPath($Destination)
Say "复制程序：$appDir → $Destination"
New-Item -ItemType Directory -Force -Path $Destination | Out-Null
Get-ChildItem -LiteralPath $appDir -Force | ForEach-Object {
  Copy-Item -LiteralPath $_.FullName -Destination $Destination -Recurse -Force
}
# skill 说明放在 skill 根目录（DSH 读的是这里的 SKILL.md）
Copy-Item (Join-Path $Source 'skills\dsh\SKILL.md') (Join-Path $Destination 'SKILL.md') -Force
Copy-Item (Join-Path $Source 'LICENSE') (Join-Path $Destination 'LICENSE') -Force -ErrorAction SilentlyContinue
# 学习路线之类的参考资料也跟着走，SKILL.md 里按 $VL\references\ 找
$toolsSrc = Join-Path $Source 'tools'
if (Test-Path $toolsSrc) {
  Copy-Item $toolsSrc (Join-Path $Destination 'tools') -Recurse -Force
}
$refSrc = Join-Path $Source 'references'
if (Test-Path $refSrc) {
  Copy-Item $refSrc (Join-Path $Destination 'references') -Recurse -Force
}
$serve = Join-Path $Destination 'serve.mjs'
if (-not (Test-Path $serve)) { throw "装完没找到 $serve。" }

# ---------- 数据目录和学习者画像 ----------
New-Item -ItemType Directory -Force -Path $DataDir | Out-Null
$profilePath = Join-Path $DataDir 'profile.json'
if (Test-Path $profilePath) {
  Say "学习者画像已经有，不动：$profilePath"
} else {
  $candidate = Join-Path $Source "profiles\$Profile.json"
  if (-not (Test-Path $candidate)) { $candidate = $Profile }
  if (-not (Test-Path $candidate)) {
    $names = (Get-ChildItem (Join-Path $Source 'profiles') -Filter *.json | ForEach-Object { $_.BaseName }) -join '、'
    throw "没有这份画像：$Profile。仓库里有的：$names；也可以直接给一个 .json 的路径。"
  }
  Copy-Item $candidate $profilePath
  Say "写好学习者画像（$([System.IO.Path]::GetFileNameWithoutExtension($candidate))）：$profilePath"
}

# ---------- DSH：headless profile 要能读到存储的登录凭据，思考强度也别拉满 ----------
if (-not $SkipDshConfig) {
  $patchDir = Join-Path $env:USERPROFILE '.dsh\profiles\headless'
  $patch = Join-Path $patchDir 'cordis.patch.yml'
  New-Item -ItemType Directory -Force -Path $patchDir | Out-Null
  $text = if (Test-Path $patch) { Get-Content $patch -Raw } else { '' }
  $body = ($text -replace '(?m)^\s*\[\]\s*$', '').TrimEnd()

  $need = @('credentials', 'authorization', 'deepseek-account')
  $missing = @()
  foreach ($id in $need) {
    if ($body -notmatch "(?m)^\s*-\s*id:\s*$id\s*$") { $missing += $id }
  }
  $add = ''
  if ($missing.Count) {
    $add += "`n# Chalk：headless 要用本机已登录的账号，打开存储凭据（要撤销就删掉这几行）`n"
    foreach ($id in $missing) { $add += "- id: $id`n  disabled: false`n" }
  }
  # deepseek-flash 默认思考档太能想（一个回答几万 token）；high 快得多，画图够用
  if ($body -notmatch '(?m)^\s*-\s*id:\s*agent-default-model\s*$') {
    $add += "`n# Chalk：学习页的问答不需要拉满思考（deepseek-flash 支持 low / high / max；high 实测会卡十几分钟不返回，用 low）`n"
    $add += "- id: agent-default-model`n  name: '@deepseek-ai/dsh-agent-default-model'`n  config:`n    provider: deepseek-official`n    model: deepseek-flash`n    reasoningEffort: low`n"
  }
  if ($add) {
    Set-Content -Path $patch -Value ($body + "`n" + $add) -Encoding utf8
    Say "写好 DSH headless 配置：$patch"
  } else {
    Say "DSH headless 配置已经就绪，不动：$patch"
  }
}

# ---------- Copilot / Claude Code 的 skill ----------
if (-not $SkipCopilot) {
  $cp = Join-Path $env:USERPROFILE '.copilot\skills\chalk'
  New-Item -ItemType Directory -Force -Path $cp | Out-Null
  Copy-Item (Join-Path $Source 'skills\copilot\SKILL.md') (Join-Path $cp 'SKILL.md') -Force
  Say "Copilot 个人 skill：$cp\SKILL.md"
}
if ($Claude) {
  $cl = Join-Path $env:USERPROFILE '.claude\skills\chalk'
  New-Item -ItemType Directory -Force -Path $cl | Out-Null
  Copy-Item (Join-Path $Source 'skills\claude\SKILL.md') (Join-Path $cl 'SKILL.md') -Force
  Say "Claude Code skill：$cl\SKILL.md"
}

# ---------- 隐藏启动器：双击图标不弹黑框 ----------
# node.exe 是控制台程序，直接做快捷方式的目标一定会闪一个黑框；
# 用 wscript 起一个 .vbs，以「隐藏窗口」方式调 node，就完全不出现控制台。
$launcher = Join-Path $Destination 'chalk.vbs'
$vbs = @"
' Chalk 启动器：由 install.ps1 生成。作用是隐藏窗口地调用 node，避免弹黑框。
' 注意：VBScript 的 And 不短路，别把 WScript.Arguments(0) 直接写进条件里——不带参数时会「下标越界」。
Dim sh, node, script, q, mode
Set sh = CreateObject("WScript.Shell")
node = "$Node"
script = "$serve"
q = Chr(34)
mode = ""
If WScript.Arguments.Count > 0 Then mode = LCase(WScript.Arguments(0))
' 带参数 run 时不打开页面，只保证服务在跑（登录自启用这个）
If mode = "run" Then
  sh.Run q & node & q & " " & q & script & q & " run", 0, False
Else
  sh.Run q & node & q & " " & q & script & q, 0, False
End If
"@
try {
  Set-Content -Path $launcher -Value $vbs -Encoding Unicode
  Say "隐藏启动器：$launcher"
} catch {
  Say "隐藏启动器没写成：$($_.Exception.Message)"
}
$wscript = Join-Path $env:SystemRoot 'System32\wscript.exe'
$viaVbs = (Test-Path $launcher) -and (Test-Path $wscript)


# ---------- PDF：装 pypdf（可选） ----------
if ($Pdf) {
  $py = (Get-Command python -ErrorAction SilentlyContinue).Source
  if (-not $py) {
    Say '没找到 python。PDF 需要 Python 3 + pypdf；装好 python 后重跑 -Pdf，或者他自己运行：python -m pip install --user pypdf'
  } else {
    Say '装 pypdf（PDF 转文字用）……'
    & $py -m pip install --user --disable-pip-version-check pypdf 2>&1 | Select-Object -Last 3 | ForEach-Object { Say "  $_" }
    $v = & $py -c "import pypdf;print(pypdf.__version__)" 2>&1
    if ($LASTEXITCODE -eq 0) { Say "  pypdf $v 就绪" } else { Say '  pypdf 没装成，PDF 暂时读不了（其他功能不受影响）' }
  }
}

# ---------- 桌面快捷方式 ----------
if (-not $NoShortcut) {
  try {
    $desktop = [Environment]::GetFolderPath('Desktop')
    $lnk = Join-Path $desktop 'Chalk.lnk'
    $sh = New-Object -ComObject WScript.Shell
    $s = $sh.CreateShortcut($lnk)
    if ($viaVbs) {
      $s.TargetPath = $wscript
      $s.Arguments = '"' + $launcher + '"'
    } else {
      $s.TargetPath = $Node
      $s.Arguments = '"' + $serve + '"'
    }
    $s.WorkingDirectory = $Destination
    $s.WindowStyle = 7
    $s.IconLocation = "$Node,0"
    $s.Description = 'Chalk：问一句，AI 边讲边画一张图讲给你听'
    $s.Save()
    Say "桌面快捷方式：$lnk$(if ($viaVbs) { '（隐藏启动，不弹黑框）' } else { '' })"
  } catch {
    Say "桌面快捷方式没做成（不影响使用）：$($_.Exception.Message)"
  }
}

# ---------- 登录自启：服务常驻，网页和 AI 会话都只当客户端 ----------
if ($AutoStart) {
  try {
    $startup = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'
    New-Item -ItemType Directory -Force -Path $startup | Out-Null
    $lnk2 = Join-Path $startup 'Chalk.lnk'
    $sh2 = New-Object -ComObject WScript.Shell
    $s2 = $sh2.CreateShortcut($lnk2)
    if ($viaVbs) {
      $s2.TargetPath = $wscript
      $s2.Arguments = '"' + $launcher + '" run'
    } else {
      $s2.TargetPath = $Node
      $s2.Arguments = '"' + $serve + '" run'
    }
    $s2.WorkingDirectory = $Destination
    $s2.WindowStyle = 7
    $s2.IconLocation = "$Node,0"
    $s2.Description = 'Chalk 服务（登录时自启，127.0.0.1:4178）'
    $s2.Save()
    Say "登录自启：$lnk2（不想开机就起，删掉它，或用 -AutoStart:`$false 重装）"
  } catch {
    Say "登录自启没做成（不影响使用）：$($_.Exception.Message)"
  }
}

# ---------- 开起来 ----------
if (-not $NoOpen) {
  Say '打开学习页……'
  Start-Process -FilePath $Node -ArgumentList @("`"$serve`"") | Out-Null
}

Say ''
Say '装好了。以后这么用：'
Say '  · 打开：双击桌面上的「Chalk」，浏览器里就是学习页。'
Say '  · 学：首页写一句想学的东西，按回车。AI 边讲边画图，有先后的事可以一页页翻。'
Say '  · 追问：哪段没看懂，用鼠标选中它，点「问 AI」。'
Say '  · 复述：鼠标移到回答上，点右上角的复述图标，用自己的话讲一遍，看自己懂没懂。'
Say '  · 学习记录在 %USERPROFILE%\.chalk\，只在这台电脑上。'
Say '  · 回答默认用本机的 DeepSeek Harness；想换回 Claude Code，见 README「换成别的 AI」。'
