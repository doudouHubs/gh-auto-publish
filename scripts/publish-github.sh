#!/usr/bin/env bash
# 把当前项目创建/关联到 GitHub 并推送（首次发布仓库）
set -euo pipefail

OWNER="${GITHUB_OWNER:-doudouHubs}"
VISIBILITY="${VISIBILITY:-public}" # public | private
REPO_NAME="${1:-}"
DRY_RUN="${DRY_RUN:-0}"
# 若已有非 GitHub 的 origin，默认使用名为 github 的 remote，避免覆盖
GITHUB_REMOTE="${GITHUB_REMOTE:-}"

if [[ ! -f package.json ]]; then
  echo "请在含 package.json 的项目根目录运行" >&2
  exit 1
fi

if ! command -v gh >/dev/null 2>&1; then
  echo "需要安装 GitHub CLI: https://cli.github.com/" >&2
  exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
  echo "请先登录: gh auth login" >&2
  exit 1
fi

if [[ -z "$REPO_NAME" ]]; then
  REPO_NAME="$(node -p "require('./package.json').name" | sed 's|.*/||')"
fi

if [[ -z "$REPO_NAME" || "$REPO_NAME" == "null" ]]; then
  echo "无法从 package.json 推断仓库名，请传入: bash scripts/publish-github.sh <repo-name>" >&2
  exit 1
fi

FULL_NAME="${OWNER}/${REPO_NAME}"
DESCRIPTION="$(node -p "require('./package.json').description || ''")"
GITHUB_URL="https://github.com/${FULL_NAME}.git"

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git init
  git checkout -b main
fi

if [[ -n "$(git status --porcelain)" ]]; then
  echo "提示: 工作区有未提交改动；若尚无 commit，将尝试自动创建初始提交"
fi

if ! git rev-parse HEAD >/dev/null 2>&1; then
  git add -A
  git commit -m "chore: initial commit"
fi

pick_remote() {
  local url
  if [[ -n "$GITHUB_REMOTE" ]]; then
    echo "$GITHUB_REMOTE"
    return
  fi
  if git remote get-url origin >/dev/null 2>&1; then
    url="$(git remote get-url origin)"
    if [[ "$url" == *"github.com"* ]]; then
      echo "origin"
      return
    fi
    # origin 已被占用（例如其它托管），使用 github remote
    echo "github"
    return
  fi
  echo "origin"
}

REMOTE="$(pick_remote)"

ensure_remote() {
  if git remote get-url "$REMOTE" >/dev/null 2>&1; then
    git remote set-url "$REMOTE" "$GITHUB_URL"
  else
    git remote add "$REMOTE" "$GITHUB_URL"
  fi
}

push_now() {
  local branch
  branch="$(git rev-parse --abbrev-ref HEAD)"
  git push -u "$REMOTE" "HEAD:refs/heads/${branch}"
}

if [[ "$DRY_RUN" == "1" ]]; then
  echo "[dry-run] 目标仓库: https://github.com/${FULL_NAME}"
  echo "[dry-run] remote: ${REMOTE} -> ${GITHUB_URL}"
  echo "[dry-run] visibility: ${VISIBILITY}"
  exit 0
fi

if gh repo view "$FULL_NAME" >/dev/null 2>&1; then
  echo "仓库已存在: https://github.com/${FULL_NAME}"
  ensure_remote
  push_now
else
  echo "创建仓库 https://github.com/${FULL_NAME} (${VISIBILITY})"
  ensure_remote
  CREATE_ARGS=(repo create "$FULL_NAME" "--${VISIBILITY}" --remote="$REMOTE" --source=. --push)
  if [[ -n "$DESCRIPTION" ]]; then
    CREATE_ARGS+=(--description "$DESCRIPTION")
  fi
  # gh repo create 若 remote 已存在会复用；先确保 URL 正确
  gh "${CREATE_ARGS[@]}"
fi

echo ""
echo "✅ GitHub 项目已发布: https://github.com/${FULL_NAME}"
echo "   remote: ${REMOTE}"
if [[ "$REMOTE" != "origin" ]]; then
  echo "   发版推送请用: git push ${REMOTE} HEAD --follow-tags"
  echo "   或: GITHUB_REMOTE=${REMOTE} npm run release:patch"
fi
echo "下一步发版: npm run release:patch"
echo "（可选）添加 Actions Secret NPM_TOKEN 以自动 npm publish"
