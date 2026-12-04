# Windows-Samuel

这台 Windows 机器的开发环境档案：装了什么、怎么配的、踩过哪些坑。

新机器重装、换电脑、或者半年后忘了当初怎么配的，看这个仓库就够了。

- GitHub：[@JasmineMilkGreenTea](https://github.com/JasmineMilkGreenTea)
- 用途：个人环境记录 + 可复用的自检脚本

## 当前环境

| 项目 | 内容 |
|---|---|
| 系统 | Windows（本机） |
| Git | Git for Windows 2.56.1，路径 `C:\Program Files\Git\cmd\git.exe` |
| 默认分支 | `main` |
| SSH | OpenSSH（系统自带），ed25519，`~/.ssh/id_ed25519`，无密码短语 |
| 认证方式 | SSH，`git@github.com`，免密推送 |

## 目录

```
.
├── README.md
├── docs/
│   └── 环境与踩坑记录.md    # 六个真实卡点，症状/原因/处置
└── scripts/
    └── check-env.ps1        # 一键自检：Git / 身份 / 密钥 / 连通性
```

## 一键自检

换了机器、或者 `git push` 突然不通时，先跑这个：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\check-env.ps1
```

它会依次检查 Git 是否可用、提交身份是否配置、私钥是否存在且没有密码短语、以及 SSH 能否认证到 GitHub，最后给出通过项和失败项数量，失败时退出码为 1。

## 常用命令

```powershell
# 看当前身份
git config --global --list

# 看某次提交是谁提的
git log --oneline -5

# 验证 SSH
ssh -T git@github.com

# 改密码短语（密钥不变，GitHub 上不用重新添加）
ssh-keygen -p -f "$env:USERPROFILE\.ssh\id_ed25519"
```

## 换新机器的步骤

1. 装 Git：`winget install --id Git.Git -e --source winget`
2. 配置身份：`git config --global user.name` / `user.email`
3. 生成密钥：`ssh-keygen -t ed25519 -C "<邮箱>"`
4. 公钥贴到 GitHub：Settings → SSH and GPG keys → New SSH key，类型选 **Authentication Key**
5. 验证：`ssh -T git@github.com`，看到 `Hi <用户名>!` 就成了
6. 跑一遍 `scripts/check-env.ps1` 收尾

第 3 步在 PowerShell 里有坑，务必看 [`docs/环境与踩坑记录.md`](docs/环境与踩坑记录.md) 第二节。

## License

MIT
