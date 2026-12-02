# npm 配置

把 npm 配成国内可用的默认设置：项目级 `.npmrc` + 一键写入用户级 `~/.npmrc`。

## 已包含的配置

- **registry**：`https://registry.npmmirror.com`（npmmirror）
- **二进制镜像**：Electron、node-sass、chromedriver 等常见 CDN
- **体验默认值**：关闭 `fund` 提示、保留 `audit`、合理重试

项目根目录的 [`.npmrc`](./.npmrc) 会在本仓库内自动生效。若要在本机全局生效，运行下面的脚本。

## 一键配置（本机全局）

```bash
# 使用国内镜像（默认）
npm run configure
# 或
bash scripts/configure-npm.sh mirror

# 切回官方源
npm run configure:official

# 查看当前状态
npm run configure:status
```

自定义镜像地址：

```bash
NPM_REGISTRY=https://registry.npmmirror.com bash scripts/configure-npm.sh mirror
```

## 验证

```bash
npm run verify
```

应能成功 `PING` 当前 registry，并读到 `lodash` 版本号。

## 恢复官方源

```bash
npm run configure:official
# 或手动
npm config set registry https://registry.npmjs.org/
```
