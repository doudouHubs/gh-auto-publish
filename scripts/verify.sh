#!/usr/bin/env bash
# 本地校验：脚本可执行、工作流存在、dry-run 发版逻辑正常
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

fail=0
check() {
  local name="$1"
  shift
  if "$@"; then
    echo "OK  $name"
  else
    echo "FAIL $name" >&2
    fail=1
  fi
}

check "workflow exists" test -f .github/workflows/release.yml
check "release.sh executable" test -x scripts/release.sh
check "publish-github.sh executable" test -x scripts/publish-github.sh
check "setup script executable" test -x scripts/setup-release-automation.sh
check "npm-manage.sh executable" test -x scripts/npm-manage.sh
check "package.json valid" node -e "JSON.parse(require('fs').readFileSync('package.json','utf8'))"
check "workflow mentions NPM_TOKEN" grep -q NPM_TOKEN .github/workflows/release.yml
check "workflow triggers on tags" grep -q 'tags:' .github/workflows/release.yml
check "gh auth" gh auth status
check "release dry-run" env DRY_RUN=1 FORCE_BRANCH=1 bash scripts/release.sh patch
check "npm-manage status" bash scripts/npm-manage.sh status
check "npm registry reachable" npm ping

if [[ "$fail" -ne 0 ]]; then
  echo "" >&2
  echo "校验未通过" >&2
  exit 1
fi

echo ""
echo "✅ 本地校验通过"
echo "首次上架: npm run publish:github"
echo "发版:     npm run release:patch"
