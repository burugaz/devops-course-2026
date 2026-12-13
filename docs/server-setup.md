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

## 9. Контейнеризация

Для VM установить Docker Engine и Compose plugin из официального apt-репозитория Docker для Ubuntu. На тестовом стенде Docker Engine 29.9.2. На VM зафиксировать фактическую версию через docker version и состав группы через getent group docker. Доступ devops к Docker эквивалентен административному.

Доставить app/ в ~/app/ с исключением .env. Создать ~/app/.env по .env.example с уникальным паролем, установить режим 600. Запустить docker compose up -d --build из ~/app. В сети backend имя db разрешается средствами Docker. Данные PostgreSQL находятся в томе app_db_data. Порт 5432 наружу не публикуется. Nginx отправляет /app/ на http://127.0.0.1:5000/ без префикса, передаёт адрес клиента, Host и схему. Проверить nginx -t и /app/health. Для остановки с сохранением данных использовать docker compose down без -v.
