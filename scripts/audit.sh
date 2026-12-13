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
echo '[5] Контейнеризация'
check docker systemctl is-active --quiet docker
db_health(){ [[ $(docker inspect -f '{{.State.Health.Status}}' app-db-1) == healthy ]]; }
check postgres db_health
local_ports(){
  local sockets
  sockets=$(ss -H -ltn '( sport = :5000 or sport = :5432 )') || return 1
  awk '$4 !~ /^127[.]0[.]0[.]1:/ {exit 1}' <<<"$sockets"
}
check ports local_ports
env_mode(){ [[ $(stat -c %a "$HOME/app/.env") == 600 ]]; }
check env env_mode
exit "$rc"
