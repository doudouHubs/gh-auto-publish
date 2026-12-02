#!/usr/bin/env bash
# 将国内友好的 npm 配置写入用户级 ~/.npmrc
set -euo pipefail

REGISTRY="${NPM_REGISTRY:-https://registry.npmmirror.com}"
MODE="${1:-mirror}"

usage() {
  cat <<'EOF'
用法: ./scripts/configure-npm.sh [mirror|official|status]

  mirror     使用 npmmirror 国内镜像（默认）
  official   切回官方 registry.npmjs.org
  status     打印当前 registry 与关键配置

环境变量:
  NPM_REGISTRY  自定义 registry（仅 mirror 模式）
EOF
}

write_user_npmrc_mirror() {
  local target="$HOME/.npmrc"
  cat >"$target" <<EOF
registry=${REGISTRY}
electron_mirror=https://npmmirror.com/mirrors/electron/
electron_builder_binaries_mirror=https://npmmirror.com/mirrors/electron-builder-binaries/
sass_binary_site=https://npmmirror.com/mirrors/node-sass/
phantomjs_cdnurl=https://npmmirror.com/mirrors/phantomjs/
chromedriver_cdnurl=https://npmmirror.com/mirrors/chromedriver/
fund=false
audit=true
fetch-retries=3
fetch-retry-mintimeout=10000
fetch-retry-maxtimeout=60000
EOF
  echo "已写入 $target（registry=${REGISTRY}）"
}

write_user_npmrc_official() {
  local target="$HOME/.npmrc"
  cat >"$target" <<'EOF'
registry=https://registry.npmjs.org/
fund=false
audit=true
fetch-retries=3
fetch-retry-mintimeout=10000
fetch-retry-maxtimeout=60000
EOF
  echo "已写入 $target（registry=https://registry.npmjs.org/）"
}

show_status() {
  echo "node: $(node -v 2>/dev/null || echo '未安装')"
  echo "npm:  $(npm -v 2>/dev/null || echo '未安装')"
  echo "registry: $(npm config get registry 2>/dev/null || echo '未知')"
  if [[ -f "$HOME/.npmrc" ]]; then
    echo "用户配置: $HOME/.npmrc"
  else
    echo "用户配置: 无 ~/.npmrc"
  fi
  if [[ -f "$(pwd)/.npmrc" ]]; then
    echo "项目配置: $(pwd)/.npmrc"
  fi
}

case "$MODE" in
  mirror)
    write_user_npmrc_mirror
    show_status
    ;;
  official)
    write_user_npmrc_official
    show_status
    ;;
  status)
    show_status
    ;;
  -h|--help|help)
    usage
    ;;
  *)
    echo "未知参数: $MODE" >&2
    usage >&2
    exit 1
    ;;
esac
