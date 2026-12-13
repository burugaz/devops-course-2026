## 8. Веб-сервер

На Ubuntu 24.04 установить nginx, openssl и rsync. Создать /var/www/devops-site с владельцем devops, режимом 755 и файлами 644. Установить конфигурацию nginx/devops-site в /etc/nginx/sites-available/devops-site и активировать ссылкой из sites-enabled. На клиенте сопоставить devops.local с адресом VM.

Создать сертификат на 365 дней в административной оболочке.

```bash
openssl req -x509 -nodes -days 365 -newkey rsa:2048 -subj /CN=devops.local -addext subjectAltName=DNS:devops.local -keyout /etc/ssl/private/devops.key -out /etc/ssl/certs/devops.crt
chmod 600 /etc/ssl/private/devops.key
chmod 644 /etc/ssl/certs/devops.crt
nginx -t && systemctl reload nginx
```

Скопировать только открытый сертификат в ~/devops.crt на клиенте. Проверить план через scripts/deploy.sh --dry-run. После фиксации изменений выполнить scripts/deploy.sh. Синхронизация удаляет лишние файлы внутри каталога сайта. Сценарий audit.sh содержит проверки с раздела 4, начальные проверки ПР5 хранятся отдельно.
