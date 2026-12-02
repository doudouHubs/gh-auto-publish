#!/usr/bin/env bash
# 使用环境变量 NPM_TOKEN 代管 npm（发布、查询、同步 GitHub Secret）
set -euo pipefail

CMD="${1:-help}"
shift || true

OFFICIAL_REGISTRY="https://registry.npmjs.org/"

require_token() {
  if [[ -z "${NPM_TOKEN:-}" ]]; then
    cat >&2 <<'EOF'
缺少 NPM_TOKEN。

请在 Cursor Cloud Agent Secrets 中添加 NPM_TOKEN（Automation 类型），
不要把 token 粘贴到聊天里。添加后重新开一轮对话或等密钥注入后再试。

创建入口: https://www.npmjs.com/settings/~/tokens
EOF
    exit 2
  fi
}

# 发布/鉴权必须走官方 registry；安装仍可用项目 .npmrc 镜像
with_auth_env() {
  env \
    npm_config_registry="$OFFICIAL_REGISTRY" \
    NODE_AUTH_TOKEN="$NPM_TOKEN" \
    NPM_TOKEN="$NPM_TOKEN" \
    "$@"
}

auth_npmrc_user() {
  require_token
  # 写入用户级鉴权，供后续 npm 命令使用（不提交到 git）
  local auth_line="//registry.npmjs.org/:_authToken=${NPM_TOKEN}"
  local file="$HOME/.npmrc"
  touch "$file"
  if grep -q '^//registry.npmjs.org/:_authToken=' "$file" 2>/dev/null; then
    sed -i "s|^//registry.npmjs.org/:_authToken=.*|${auth_line}|" "$file"
  else
    printf '\n%s\n' "$auth_line" >>"$file"
  fi
  # 确保有官方 registry 行（发布用）；保留其它镜像配置不影响本脚本（脚本强制官方）
  if ! grep -q '^registry=' "$file" 2>/dev/null; then
    echo "registry=${OFFICIAL_REGISTRY}" >>"$file"
  fi
}

cmd_help() {
  cat <<'EOF'
用法: bash scripts/npm-manage.sh <command>

  status              检查 NPM_TOKEN 是否可用、当前 npm 用户
  whoami              显示已登录的 npm 用户
  login               把 NPM_TOKEN 写入 ~/.npmrc（仅本机/本 VM）
  info [pkg]          查看包信息（默认读 package.json name）
  publish [--dry-run] 发布当前包到 npm（官方 registry）
  pack                本地打包预览
  sync-github-secret  把 NPM_TOKEN 同步到当前 GitHub 仓库的 Actions Secret
  help                显示帮助

环境变量:
  NPM_TOKEN           npm Automation token（由 Cursor Secrets 注入）
  GITHUB_OWNER/REPO   sync-github-secret 时可覆盖目标仓库
EOF
}

cmd_status() {
  echo "node: $(node -v)"
  echo "npm:  $(npm -v)"
  if [[ -n "${NPM_TOKEN:-}" ]]; then
    echo "NPM_TOKEN: 已注入 (${#NPM_TOKEN} chars)"
  else
    echo "NPM_TOKEN: 未注入"
  fi
  if [[ -n "${NPM_TOKEN:-}" ]]; then
    echo -n "whoami: "
    with_auth_env npm whoami 2>/dev/null || echo "(鉴权失败)"
  fi
}

cmd_whoami() {
  require_token
  with_auth_env npm whoami
}

cmd_login() {
  auth_npmrc_user
  echo "已写入 ~/.npmrc 官方 registry 鉴权"
  with_auth_env npm whoami
}

cmd_info() {
  local pkg="${1:-}"
  if [[ -z "$pkg" ]]; then
    pkg="$(node -p "require('./package.json').name")"
  fi
  # 查询公开信息可不强制 token；有 token 也能查私有
  if [[ -n "${NPM_TOKEN:-}" ]]; then
    with_auth_env npm view "$pkg" --json
  else
    npm_config_registry="$OFFICIAL_REGISTRY" npm view "$pkg" --json
  fi
}

cmd_pack() {
  with_auth_env npm pack --dry-run
}

cmd_publish() {
  require_token
  local dry=0
  if [[ "${1:-}" == "--dry-run" ]]; then
    dry=1
  fi

  local private
  private="$(node -p "String(Boolean(require('./package.json').private))")"
  if [[ "$private" == "true" ]]; then
    echo "package.json private=true，拒绝 publish。请先改为 false。" >&2
    exit 1
  fi

  if [[ "$dry" == "1" ]]; then
    with_auth_env npm publish --access public --dry-run
  else
    with_auth_env npm publish --access public
  fi
}

cmd_sync_github_secret() {
  require_token
  if ! command -v gh >/dev/null 2>&1; then
    echo "需要 gh CLI" >&2
    exit 1
  fi
  local repo="${GITHUB_REPO:-}"
  if [[ -z "$repo" ]]; then
    # 优先 github remote
    local url
    url="$(git remote get-url github 2>/dev/null || git remote get-url origin 2>/dev/null || true)"
    if [[ "$url" =~ github.com[:/](.+/[^/.]+)(\.git)?$ ]]; then
      repo="${BASH_REMATCH[1]}"
    fi
  fi
  if [[ -z "$repo" ]]; then
    echo "无法推断仓库，请设置 GITHUB_REPO=owner/name" >&2
    exit 1
  fi
  printf '%s' "$NPM_TOKEN" | gh secret set NPM_TOKEN --repo "$repo"
  echo "已同步 NPM_TOKEN → GitHub Actions Secret（$repo）"
}

case "$CMD" in
  status) cmd_status "$@" ;;
  whoami) cmd_whoami "$@" ;;
  login) cmd_login "$@" ;;
  info) cmd_info "$@" ;;
  pack) cmd_pack "$@" ;;
  publish) cmd_publish "$@" ;;
  sync-github-secret) cmd_sync_github_secret "$@" ;;
  help|-h|--help) cmd_help ;;
  *)
    echo "未知命令: $CMD" >&2
    cmd_help >&2
    exit 1
    ;;
esac
