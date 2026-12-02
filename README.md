# npm 代管 + GitHub 自动发布

目标：**把 npm 交给 Cloud Agent 代管**（查询、登录态、发布），并可选联动 GitHub Release。

> 你不需要把 token 发到聊天里。把 `NPM_TOKEN` 加到 Cursor Secrets 后，我就能替你操作。

## 你需要完成的一次配置

1. 打开 [npm Access Tokens](https://www.npmjs.com/settings/~/tokens)
2. **Generate New Token → Automation**
3. 在 Cursor 弹出的 Secrets 表单里填入 `NPM_TOKEN`（或 Cloud Agents → Secrets）

添加成功后告诉我一声，我会执行：

```bash
npm run npm:status    # 确认已注入
npm run npm:whoami    # 确认账号
npm run npm:sync-secret  # 同步到 GitHub Actions，供自动发版使用
```

## Agent 代管命令

| 命令 | 作用 |
| --- | --- |
| `npm run npm:status` | 检查 token 是否注入、当前用户 |
| `npm run npm:whoami` | 显示 npm 用户名 |
| `npm run npm:login` | 把 token 写入本机 `~/.npmrc` |
| `npm run npm:publish:dry` | 发布演练（不真正上传） |
| `npm run npm:publish` | 发布当前包到 npm |
| `npm run npm:sync-secret` | 同步 `NPM_TOKEN` 到 GitHub Actions Secret |

底层脚本：[`scripts/npm-manage.sh`](./scripts/npm-manage.sh)

## 发版到 GitHub（可选）

token 配好并 `npm run npm:sync-secret` 之后：

```bash
npm run release:patch
```

会推送 `v*` tag，Actions 创建 GitHub Release；若包不是 `private`，会同时 `npm publish`。

## 装到其它项目

```bash
bash scripts/setup-release-automation.sh /path/to/your-project
```
