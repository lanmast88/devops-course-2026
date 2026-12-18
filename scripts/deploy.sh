#!/usr/bin/env bash
set -euo pipefail
fail() { echo "$1" >&2; exit 1; }
args=()
if (( $# )); then
    [[ $# == 1 && "$1" == --dry-run ]] || fail 'Использование: deploy.sh [--dry-run]'
    args+=(--dry-run)
fi
cd "$(dirname "$0")/.." || exit 1
[[ -f site/index.html ]] || fail 'Отсутствует site/index.html'
changes=$(git status --porcelain --untracked-files=all) || exit 1
[[ -z "$changes" ]] || fail 'Сначала зафиксируйте изменения'
revision=$(git rev-parse --short HEAD) || exit 1
rsync -avz --delete --chmod=Du=rwx,Dgo=rx,Fu=rw,Fgo=r "${args[@]}" -e 'ssh -o BatchMode=yes -o ConnectTimeout=5' site/ devops:/var/www/devops-site/ || exit 1
(( $# == 0 )) || exit 0
curl -fsS --max-time 10 --cacert "$HOME/devops.crt" https://devops.local/ >/dev/null || fail 'Ошибка проверки HTTPS'
echo "Доставлен коммит $revision"
