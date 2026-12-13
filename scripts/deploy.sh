#!/usr/bin/env bash
set -euo pipefail
fail(){ echo "$*" >&2; exit 1; }
dry=()
case "$#:$*" in
  0:) ;;
  1:--dry-run) dry=(--dry-run) ;;
  *) fail 'Usage: deploy.sh [--dry-run]' ;;
esac
cd "$(git rev-parse --show-toplevel)" || exit 1
[[ -f site/index.html ]] || fail 'Missing site/index.html'
changes=$(git status --porcelain) || exit 1
[[ -z "$changes" ]] || fail 'Uncommitted changes'
rsync -av --delete --chmod=D755,F644 "${dry[@]}" \
  -e "ssh -o BatchMode=yes -o ConnectTimeout=5" \
  site/ devops:/var/www/devops-site/ || exit 1
if (( ${#dry[@]} )); then exit 0; fi
curl -fsS --max-time 10 --cacert "$HOME/devops.crt" https://devops.local/ -o /dev/null || exit 1
git rev-parse --short HEAD
