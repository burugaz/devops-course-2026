# Конфигурация виртуальной машины devops-vm

## 1. Параметры машины

По методике VirtualBox — Ubuntu x86_64, 2048 МБ, 2 vCPU, динамический диск 25 ГБ. Сверить с настройками машины перед восстановлением.

## 2. Сетевые интерфейсы

NAT для выхода в интернет, Host-only для связи с хостом. Адрес 192.168.56.101 из примера заменить фактическим из ip -br address. На хосте сопоставить этот адрес с devops.local.

## 3. Проброс порта

На скриншотах ПР5 клиент подключается к 127.0.0.1:2222. В состоянии после настройки SSH гостевой порт также 2222. При переходе со штатного порта сверить правило NAT в VirtualBox.

## 4. Учётные записи

student — исходный администратор. devops — пользователь с sudo и входом по ключу. У каталога .ssh режим 700, у authorized_keys — 600. Закрытый ключ остаётся на клиенте.

## 5. Служба SSH

Целевой файл /etc/ssh/sshd_config.d/99-hardening.conf. Проверить порядок drop-in и фактическую конфигурацию через sudo sshd -T. На снимках видны порт 2222, MaxAuthTries 3, PermitRootLogin no, PasswordAuthentication no и AllowUsers devops. По методике также нужны PubkeyAuthentication yes, PermitEmptyPasswords no, LoginGraceTime 30, X11Forwarding no, ClientAliveInterval 300 и ClientAliveCountMax 2. Перед перезагрузкой проверить sudo sshd -t и держать доступ к консоли VM до успешного второго входа.

## 6. Правила межсетевого экрана

Целевые политики UFW — deny incoming и allow outgoing. Предусмотрены LIMIT 2222/tcp и ALLOW 80/tcp, 443/tcp. До включения убедиться в наличии правила для действующего SSH-порта и доступности консоли. Фактическое состояние подтвердить sudo ufw status verbose.

## 7. Снимки состояния

01-clean-install — чистая система. 02-keys-configured — вход по ключу. 03-ssh-hardened — проверены ограничения входа. Для следующих работ предусмотрены 04-nginx-https, 05-docker-compose и 06-before-kr2. Сверить список с VirtualBox.

## 8. Веб-сервер

На Ubuntu 24.04 установить nginx, openssl и rsync. Создать /var/www/devops-site с владельцем devops, режимом 755 и файлами 644. Установить конфигурацию nginx/devops-site в /etc/nginx/sites-available/devops-site и активировать ссылкой из sites-enabled. На клиенте сопоставить devops.local с адресом VM.

Создать сертификат на 365 дней в административной оболочке.

```bash
openssl req -x509 -nodes -days 365 -newkey rsa:2048 -subj /CN=devops.local -addext subjectAltName=DNS:devops.local -keyout /etc/ssl/private/devops.key -out /etc/ssl/certs/devops.crt
chmod 600 /etc/ssl/private/devops.key
chmod 644 /etc/ssl/certs/devops.crt
nginx -t && systemctl reload nginx
```

Скопировать только открытый сертификат в ~/devops.crt на клиенте. Проверить план через scripts/deploy.sh --dry-run. После фиксации изменений выполнить scripts/deploy.sh. Синхронизация удаляет лишние файлы внутри каталога сайта. Для ПР5 выполнить scripts/audit.sh --ssh-only.

## 9. Контейнеризация

Для VM установить Docker Engine и Compose plugin из официального apt-репозитория Docker для Ubuntu. На тестовом стенде Docker Engine 29.9.2. На VM зафиксировать фактическую версию через docker version и состав группы через getent group docker. Доступ devops к Docker эквивалентен административному.

Доставить app/ в ~/app/ с исключением .env. Создать ~/app/.env по .env.example с уникальным паролем, установить режим 600. Запустить docker compose up -d --build из ~/app. В сети backend имя db разрешается средствами Docker. Данные PostgreSQL находятся в томе app_db_data. Порт 5432 наружу не публикуется. Nginx отправляет /app/ на http://127.0.0.1:5000/ без префикса, передаёт адрес клиента, Host и схему. Проверить nginx -t и /app/health. Для остановки с сохранением данных использовать docker compose down без -v.
