#!/usr/bin/env bash
set -uo pipefail
rc=0
check(){
  local label=$1
  shift
  if "$@"; then echo "OK $label"; else echo "FAIL $label"; rc=1; fi
}
echo '[4] Веб-сервер'
check nginx systemctl is-active --quiet nginx
check config sudo nginx -t
check expiry openssl x509 -in /etc/ssl/certs/devops.crt -noout -checkend "$((86400 * ${DAYS:-30}))"
secure_files(){
  local bad
  bad=$(find /var/www/devops-site -perm -o+w -print -quit) || return 1
  [[ -z "$bad" && $(sudo stat -c %a /etc/ssl/private/devops.key) == 600 ]]
}
check permissions secure_files
exit "$rc"
