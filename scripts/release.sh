#!/usr/bin/env bash
#  bump 版本 → 提交 → 打 tag → 推送，触发 GitHub Actions 自动发布
set -euo pipefail

BUMP="${1:-patch}" # patch | minor | major | x.y.z
DRY_RUN="${DRY_RUN:-0}"

if [[ ! -f package.json ]]; then
  echo "请在含 package.json 的项目根目录运行" >&2
  exit 1
fi

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "当前目录不是 git 仓库" >&2
  exit 1
fi

if [[ "$DRY_RUN" != "1" && -n "$(git status --porcelain)" ]]; then
  echo "工作区有未提交改动，请先 commit 或 stash" >&2
  git status --short
  exit 1
fi

BRANCH="$(git rev-parse --abbrev-ref HEAD)"
if [[ "$BRANCH" != "main" && "$BRANCH" != "master" ]]; then
  echo "当前分支是 $BRANCH。建议在 main/master 上发版（可用 FORCE_BRANCH=1 跳过）。" >&2
  if [[ "${FORCE_BRANCH:-0}" != "1" ]]; then
    exit 1
  fi
fi

case "$BUMP" in
  patch|minor|major)
    if [[ "$DRY_RUN" == "1" ]]; then
      echo "[dry-run] npm version $BUMP"
    else
      npm version "$BUMP" -m "chore(release): %s"
    fi
    ;;
  *)
    if [[ ! "$BUMP" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
      echo "版本格式无效: $BUMP（期望 patch|minor|major|x.y.z）" >&2
      exit 1
    fi
    if [[ "$DRY_RUN" == "1" ]]; then
      echo "[dry-run] npm version $BUMP"
    else
      npm version "$BUMP" -m "chore(release): %s"
    fi
    ;;
esac

VERSION="$(node -p "require('./package.json').version")"
TAG="v${VERSION}"

# 优先推到 GitHub remote（origin 若不是 GitHub，则用 github / GITHUB_REMOTE）
resolve_push_remote() {
  if [[ -n "${GITHUB_REMOTE:-}" ]]; then
    echo "$GITHUB_REMOTE"
    return
  fi
  local url
  if git remote get-url origin >/dev/null 2>&1; then
    url="$(git remote get-url origin)"
    if [[ "$url" == *"github.com"* ]]; then
      echo "origin"
      return
    fi
  fi
  if git remote get-url github >/dev/null 2>&1; then
    echo "github"
    return
  fi
  echo "origin"
}

REMOTE="$(resolve_push_remote)"

echo "准备发布 ${TAG} → remote:${REMOTE}"

if [[ "$DRY_RUN" == "1" ]]; then
  echo "[dry-run] git push ${REMOTE} HEAD --follow-tags"
  exit 0
fi

git push "$REMOTE" HEAD --follow-tags

echo ""
echo "✅ 已推送 ${TAG}"
echo "GitHub Actions 将创建 Release"
if node -p "String(!require('./package.json').private)" | grep -q true; then
  echo "并在配置了 NPM_TOKEN 时发布到 npm"
fi
echo "查看: gh run list --workflow=release.yml --limit 5"
