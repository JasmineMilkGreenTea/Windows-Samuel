<#
.SYNOPSIS
    开发环境自检：Git、提交身份、SSH 密钥、GitHub 连通性。

.DESCRIPTION
    逐项检查本地 Git 与 GitHub 的推送链路是否可用，打印结果并在有失败项时以退出码 1 结束。
    不修改任何配置，只读检查，可以放心反复运行。

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\check-env.ps1

.NOTES
    需要 OpenSSH 客户端（Windows 10/11 自带）。
#>

$ErrorActionPreference = 'SilentlyContinue'
$script:pass = 0
$script:fail = 0

function Write-Item {
    param([bool]$Ok, [string]$Name, [string]$Detail)
    if ($Ok) {
        Write-Host ("  [ OK ]  " + $Name + $(if ($Detail) { "  " + $Detail } else { "" })) -ForegroundColor Green
        $script:pass++
    }
    else {
        Write-Host ("  [FAIL]  " + $Name + $(if ($Detail) { "  -> " + $Detail } else { "" })) -ForegroundColor Red
        $script:fail++
    }
}

function Find-Git {
    $cmd = Get-Command git -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    foreach ($p in @("$env:ProgramFiles\Git\cmd\git.exe", "${env:ProgramFiles(x86)}\Git\cmd\git.exe")) {
        if (Test-Path -LiteralPath $p) { return $p }
    }
    return $null
}

Write-Host ""
Write-Host "开发环境自检" -ForegroundColor Cyan
Write-Host ("=" * 46)

# 1. Git
$git = Find-Git
Write-Item ([bool]$git) "找到 git" $(if ($git) { $git } else { "未安装，或装完没刷新 PATH" })

if ($git) {
    $ver = (& $git --version) 2>$null
    Write-Item ([bool]$ver) "git 可执行" $ver

    # 2. 提交身份
    $name = (& $git config --global user.name) 2>$null
    $mail = (& $git config --global user.email) 2>$null
    Write-Item ([bool]$name) "user.name" $(if ($name) { $name } else { "未设置：git config --global user.name <名字>" })
    Write-Item ([bool]$mail) "user.email" $(if ($mail) { $mail } else { "未设置：git config --global user.email <邮箱>" })
    if ($mail) {
        Write-Host ("          提示：该邮箱需与 GitHub 账户已验证邮箱一致，否则提交不会归属到你") -ForegroundColor DarkGray
    }
}

# 3. SSH 私钥
$sshDir = Join-Path $env:USERPROFILE ".ssh"
$key = Join-Path $sshDir "id_ed25519"
$hasKey = Test-Path -LiteralPath $key
Write-Item $hasKey "私钥存在" $(if ($hasKey) { $key } else { "执行 ssh-keygen -t ed25519 生成" })

$keygen = "$env:SystemRoot\System32\OpenSSH\ssh-keygen.exe"
if (-not (Test-Path -LiteralPath $keygen)) { $keygen = (Get-Command ssh-keygen -ErrorAction SilentlyContinue).Source }

if ($hasKey -and $keygen) {
    $pub = (& $keygen -y -P "" -f $key) 2>$null
    $noPass = [bool]$pub
    Write-Item $noPass "私钥无密码短语" $(if ($noPass) { "推送时不会提示输密码" } else { "私钥带密码，可用 ssh-keygen -p 去除" })
    if ($pub) {
        $fp = (& $keygen -lf ($key + ".pub")) 2>$null
        if ($fp) { Write-Host ("          指纹：" + $fp) -ForegroundColor DarkGray }
    }
}

# 4. GitHub 连通性
$ssh = "$env:SystemRoot\System32\OpenSSH\ssh.exe"
if (-not (Test-Path -LiteralPath $ssh)) { $ssh = (Get-Command ssh -ErrorAction SilentlyContinue).Source }

if ($ssh -and $hasKey) {
    $out = (& $ssh -o StrictHostKeyChecking=accept-new -o BatchMode=yes -o ConnectTimeout=20 -T git@github.com) 2>&1 | Out-String
    $ok = $out -match "Hi\s+(\S+?)!"
    $who = if ($ok) { $Matches[1] } else { "" }
    Write-Item $ok "SSH 认证到 GitHub" $(if ($ok) { "已登录为 " + $who } else { "未通过，检查公钥是否已加到账户、类型是否为 Authentication Key" })
}

# 汇总
Write-Host ("=" * 46)
if ($script:fail -eq 0) {
    Write-Host ("全部通过（" + $script:pass + " 项）") -ForegroundColor Green
    exit 0
}
else {
    Write-Host ("通过 " + $script:pass + " 项，失败 " + $script:fail + " 项") -ForegroundColor Yellow
    exit 1
}
