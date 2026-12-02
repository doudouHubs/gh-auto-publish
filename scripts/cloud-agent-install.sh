#!/usr/bin/env bash
# Cloud Agent install：可重复执行；有 NPM_TOKEN 时写入鉴权并校验 whoami
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

chmod +x scripts/*.sh

# 发布鉴权走官方 registry；安装镜像仍由项目 .npmrc 提供
if [[ -n "${NPM_TOKEN:-}" ]]; then
  echo "NPM_TOKEN present; configuring auth"
  bash scripts/npm-manage.sh login
  bash scripts/npm-manage.sh whoami
else
  echo "NPM_TOKEN not present in this session; skip auth login"
fi

bash scripts/verify.sh
echo "cloud-agent-install done"
