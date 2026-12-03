# Chalk：完整卸载
#
#   powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -Dry     # 只看会删什么
#   powershell -ExecutionPolicy Bypass -File .\uninstall.ps1          # 真删（保留学习记录）
#   powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -DeleteData   # 连学习记录一起删
#
# install.ps1 动过的每一处都在这里反向清掉：服务、skill 目录、Copilot/Claude skill、
# 桌面与登录自启快捷方式、DSH headless profile 里加的几行、Chalk 留下的会话日志。
# 清完会自己验一遍，有残留就列出并返回非零。

[CmdletBinding()]
param(
  [string]$Destination = (Join-Path $env:USERPROFILE '.dsh\skills\chalk'),
  [string]$DataDir = (Join-Path $env:USERPROFILE '.chalk'),
  [string]$PatchPath = (Join-Path $env:USERPROFILE '.dsh\profiles\headless\cordis.patch.yml'),
  [string]$SessionsDir = (Join-Path $env:USERPROFILE '.dsh\sessions'),
  [string]$Node,
  [int]$Port = 4178,
  [string]$CopilotSkill = (Join-Path $env:USERPROFILE '.copilot\skills\chalk'),
  [string]$ClaudeSkill = (Join-Path $env:USERPROFILE '.claude\skills\chalk'),
  [string]$DesktopShortcut = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Chalk.lnk'),
  [string]$StartupShortcut = (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup\Chalk.lnk'),
  [switch]$DeleteData,
  [switch]$KeepSessions,
  [switch]$Dry
)

$ErrorActionPreference = 'Stop'
$done = @()
$kept = @()
function Say($m) { Write-Host $m }
function Act($what, $path) {
  if ($Dry) { Say "  会删 $what：$path"; return }
  try { Say "  删 $what：$path" } catch {}
}
function RemoveOne($what, $path) {
  if (-not $path -or -not (Test-Path -LiteralPath $path)) { return }
  if ($Dry) { Say "  会删 $what：$path"; return }
  try {
    Remove-Item -LiteralPath $path -Recurse -Force -ErrorAction Stop
    Say "  删 $what：$path"
    $script:done += $path
  } catch {
    Say "  删不掉 $what：$path（$($_.Exception.Message)）"
  }
}

if (-not $Node) {
  $cmd = Get-Command node.exe -ErrorAction SilentlyContinue
  if ($cmd) { $Node = $cmd.Source }
}

Say ($Dry ? 'Chalk 卸载（预演，不会动任何东西）' : 'Chalk 卸载')
Say ''

# ---------- 1. 先停服务 ----------
$serve = Join-Path $Destination 'serve.mjs'
if (Test-Path -LiteralPath $serve) {
  if ($Dry) { Say "  会停掉正在跑的服务（node serve.mjs stop）" }
  else {
    try {
      $env:CHALK_PORT = "$Port"
      & $Node $serve stop 2>&1 | Out-Null
      Say '  停服务：已停'
    } catch { Say '  停服务：没停成，下面按端口再试一次' }
  }
}
# 兜底：谁在占 4178，就把它停掉（只在它确实是 Chalk 的 node 进程时）
try {
  $conn = Get-NetTCPConnection -State Listen -LocalPort $Port -ErrorAction SilentlyContinue
  foreach ($c in $conn) {
    $p = Get-CimInstance Win32_Process -Filter "ProcessId=$($c.OwningProcess)" -ErrorAction SilentlyContinue
    if ($p -and $p.CommandLine -match 'serve\.mjs') {
      if ($Dry) { Say "  会停掉占用 $Port 的进程：$($p.ProcessId)" }
      else { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue; Say "  停掉占用 $Port 的进程：$($p.ProcessId)" }
    } elseif ($p) {
      Say "  $Port 被别的程序占着（$($p.Name)，PID $($p.ProcessId)），不动它"
    }
  }
} catch { /* 没有 4178 就跳过 */ }

# ---------- 2. skill 目录（程序本体 + chalk.vbs + SKILL.md + references） ----------
RemoveOne 'skill 目录' $Destination
RemoveOne 'Copilot skill' $CopilotSkill
RemoveOne 'Claude Code skill' $ClaudeSkill

# ---------- 3. 快捷方式 ----------
RemoveOne '桌面快捷方式' $DesktopShortcut
RemoveOne '登录自启快捷方式' $StartupShortcut
# 老版本（还没改隐藏启动器时）可能叫过 Vibe Learning
RemoveOne '旧的桌面快捷方式' (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Vibe Learning.lnk')

# ---------- 4. DSH headless profile 里 install.ps1 加的几行 ----------
if (Test-Path -LiteralPath $PatchPath) {
  $lines = @(Get-Content -LiteralPath $PatchPath)
  $keep = New-Object System.Collections.Generic.List[string]
  $removed = New-Object System.Collections.Generic.List[string]
  $i = 0
  while ($i -lt $lines.Count) {
    $line = $lines[$i]
    if ($line -match '^#\s*(Chalk|Vibe Learning|学习页的问答|deepseek-flash)') {
      while ($i -lt $lines.Count -and $lines[$i] -match '^\s*#') { $removed.Add($lines[$i]); $i++ }
      continue
    }
    if ($line -match '^-\s*id:\s*(credentials|authorization|deepseek-account|agent-default-model)\s*$') {
      # 这些 id 是 Chalk 加的（只加在缺的时候）；连同下面的缩进行一起去掉
      $removed.Add($line)
      $i++
      while ($i -lt $lines.Count -and $lines[$i] -match '^\s+\S') { $removed.Add($lines[$i]); $i++ }
      continue
    }
    $keep.Add($line)
    $i++
  }
  if ($removed.Count) {
    $rest = @($keep | Where-Object { $_.Trim() -and $_ -notmatch '^\s*#' })
    $newText = (($keep -join "`n").TrimEnd())
    if (-not $rest.Count) { $newText = "[]`n" } else { $newText += "`n" }
    if ($Dry) {
      Say "  会从 DSH headless profile 去掉 $($removed.Count) 行：$PatchPath"
      foreach ($r in $removed) { Say "      - $r" }
    } else {
      Set-Content -LiteralPath $PatchPath -Value $newText -Encoding utf8
      Say "  DSH headless profile：去掉 $($removed.Count) 行（$PatchPath）"
      $done += $PatchPath
    }
  } else {
    Say "  DSH headless profile：没有 Chalk 加的内容，不动"
  }
} else {
  Say "  DSH headless profile：不存在，跳过"
}

# ---------- 5. Chalk 留下的 DSH 会话日志 ----------
if (-not $KeepSessions -and (Test-Path -LiteralPath $SessionsDir)) {
  $sess = Get-ChildItem -LiteralPath $SessionsDir -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '\.chalk' }
  if ($sess) {
    foreach ($s in $sess) { RemoveOne '会话日志' $s.FullName }
  } else {
    Say '  会话日志：没有 Chalk 的'
  }
} elseif ($KeepSessions) {
  $kept += "会话日志：$SessionsDir"
}

# ---------- 6. 数据（学习记录） ----------
if (Test-Path -LiteralPath $DataDir) {
  if (-not $DeleteData) {
    $kept += "学习记录：$DataDir"
    Say "  留 学习记录：$DataDir（要一起删就加 -DeleteData）"
  } else {
    RemoveOne '学习记录' $DataDir
  }
}

# ---------- 7. 验一遍有没有残留 ----------
Say ''
$left = @()
if (Test-Path -LiteralPath $Destination) { $left += "skill 目录：$Destination" }
foreach ($p in @(
  $CopilotSkill,
  $ClaudeSkill,
  $DesktopShortcut,
  $StartupShortcut
)) { if (Test-Path -LiteralPath $p) { $left += $p } }
if (Test-Path -LiteralPath $PatchPath) {
  $txt = Get-Content -LiteralPath $PatchPath -Raw -ErrorAction SilentlyContinue
  if ($txt -match '(Chalk|Vibe Learning)') { $left += "profile 里还有 Chalk 的行：$PatchPath" }
}
try {
  $conn2 = Get-NetTCPConnection -State Listen -LocalPort $Port -ErrorAction SilentlyContinue
  if ($conn2) { $left += "$Port 还有进程在听（可能是别的程序，先确认）" }
} catch { }

if ($Dry) {
  Say '预演结束：上面列的就是真跑时会删/会停的东西。'
} elseif ($left.Count) {
  Say '还有残留：'
  foreach ($l in $left) { Say "  - $l" }
  exit 1
} else {
  Say '清干净了：服务已停、skill 目录和快捷方式都没了、DSH profile 恢复原样。'
  if ($kept.Count) { Say '保留的：'; foreach ($k in $kept) { Say "  - $k" } }
}
