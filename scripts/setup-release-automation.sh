#!/usr/bin/env bash
# 把本仓库的 GitHub 自动发布工作流安装到目标项目
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="${1:-.}"
TARGET="$(cd "$TARGET" && pwd)"

if [[ ! -f "$TARGET/package.json" ]]; then
  echo "目标目录缺少 package.json: $TARGET" >&2
  exit 1
fi

mkdir -p "$TARGET/.github/workflows"
cp "$ROOT/.github/workflows/release.yml" "$TARGET/.github/workflows/release.yml"

if [[ ! -f "$TARGET/.npmrc" ]]; then
  cat >"$TARGET/.npmrc" <<'EOF'
# 安装用国内镜像；GitHub Actions 发布时使用官方 registry
registry=https://registry.npmmirror.com
fund=false
EOF
fi

mkdir -p "$TARGET/scripts"
cp "$ROOT/scripts/release.sh" "$TARGET/scripts/release.sh"
cp "$ROOT/scripts/publish-github.sh" "$TARGET/scripts/publish-github.sh"
chmod +x "$TARGET/scripts/release.sh" "$TARGET/scripts/publish-github.sh"

export TARGET
node <<'NODE'
const fs = require('fs');
const path = require('path');
const pkgPath = path.join(process.env.TARGET, 'package.json');
const pkg = JSON.parse(fs.readFileSync(pkgPath, 'utf8'));
pkg.scripts = pkg.scripts || {};
const defaults = {
  release: 'bash scripts/release.sh',
  'release:patch': 'bash scripts/release.sh patch',
  'release:minor': 'bash scripts/release.sh minor',
  'release:major': 'bash scripts/release.sh major',
  'publish:github': 'bash scripts/publish-github.sh',
};
let changed = false;
for (const [k, v] of Object.entries(defaults)) {
  if (!pkg.scripts[k]) {
    pkg.scripts[k] = v;
    changed = true;
  }
}
if (changed) {
  fs.writeFileSync(pkgPath, JSON.stringify(pkg, null, 2) + '\n');
  console.log('已更新 package.json scripts');
} else {
  console.log('package.json scripts 已存在，跳过');
}
NODE

cat <<EOF

✅ 已安装自动发布配置到: $TARGET

接下来：
1. （可选）npm 发布：在 GitHub → Settings → Secrets → Actions 添加 NPM_TOKEN
2. 提交并推送 .github/workflows/release.yml
3. 首次上架 GitHub：npm run publish:github
4. 发版：npm run release:patch

说明：
- 推送 v* tag → Actions 创建 GitHub Release
- package.json 非 private 且有 NPM_TOKEN → 同时 npm publish
- 只要 GitHub Release：设置 "private": true
EOF
