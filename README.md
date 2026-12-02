# gh-auto-publish

给任意 Node/npm 项目装上 **GitHub 自动发布**：一键创建仓库、打 tag 发版，Actions 自动生成 GitHub Release，可选同步 `npm publish`。

## 你以后怎么用

### A. 新项目 / 已有本地项目 → 发布到 GitHub

```bash
# 1. 进入你的项目
cd /path/to/your-project

# 2. 装上本工具包的工作流与脚本（从本仓库复制）
bash /path/to/gh-auto-publish/scripts/setup-release-automation.sh .

# 3. 首次推到 GitHub（默认账号 doudouHubs，可用 GITHUB_OWNER 覆盖）
npm run publish:github
# 或指定仓库名 / 私有库：
# VISIBILITY=private bash scripts/publish-github.sh my-cool-lib
```

### B. 之后每次发版

```bash
npm run release:patch   # 1.0.0 -> 1.0.1
npm run release:minor   # 1.0.0 -> 1.1.0
npm run release:major   # 1.0.0 -> 2.0.0
```

脚本会：`npm version` → 提交 → 打 `v*` tag → push。  
GitHub Actions（[`.github/workflows/release.yml`](./.github/workflows/release.yml)）随后会：

1. 跑 `build` / `test`（有对应 script 才跑）
2. 创建 **GitHub Release**（自动生成 Release notes）
3. 若 `package.json` **不是** `"private": true`，且仓库配置了 `NPM_TOKEN` → **npm publish**

## 一次性密钥（仅需发 npm 时）

在目标仓库：

**Settings → Secrets and variables → Actions → New repository secret**

| Name | 值 |
| --- | --- |
| `NPM_TOKEN` | [npmjs.com](https://www.npmjs.com/) → Access Tokens → **Automation** |

只要 GitHub Release、不发 npm：在 `package.json` 保持 `"private": true`（默认本工具包即如此）。

## 本仓库命令

| 命令 | 作用 |
| --- | --- |
| `npm run setup -- /path/to/project` | 把自动化装进另一个项目 |
| `npm run publish:github` | 创建/关联 GitHub 仓库并推送 |
| `npm run release:patch` | 打 patch 版并触发 Actions |
| `npm run verify` | 本地校验脚本与工作流 |
| `npm run configure` | 本机 npm 改用 npmmirror |

## 流程示意

```text
本地改代码 → commit → npm run release:patch
                         ↓
              push tag v1.2.3
                         ↓
         GitHub Actions: Release
              ├─ GitHub Release
              └─ npm publish（可选）
```
