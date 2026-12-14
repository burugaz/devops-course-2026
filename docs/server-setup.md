# Конфигурация виртуальной машины devops-vm

## 1. Параметры машины

VirtualBox — Ubuntu 24.04.5 LTS x86_64, 2048 МБ, 2 vCPU, динамический диск 25 ГБ. Сверить с настройками машины перед восстановлением.

## 2. Сетевые интерфейсы

NAT для выхода в интернет, Host-only для связи с хостом. До отката enp0s3 получил 10.0.2.15/24, enp0s8 — 192.168.56.101/24. Проверить адрес Host-only через ip -br address. На хосте сопоставить этот адрес с devops.local.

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

### Восстановление перед ПР6

Перед откатом сохранить отдельный снимок 03b-ufw-configured с правилами UFW и настроенным именем. Сохранить новые файлы вне ВМ. Копию этой инструкции открыть на хосте. Восстановить 01-clean-install. В консоли VirtualBox войти как student, проверить sudo и сеть.

```bash
sudo -v
ip -br address
sudo ss -ltnp | grep ssh
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```

Если SSH на порту 22 допускает вход student, из WSL передать только открытый ключ. Сверить отпечаток с консолью перед первым подключением. При другом адресе enp0s8 заменить адрес в командах, в hosts Windows и в профиле devops в WSL.

```bash
scp -P 22 ~/.ssh/devops_vm.pub student@192.168.56.101:devops_vm.pub
ssh -p 22 student@192.168.56.101
```

На чистой ВМ под student выполнить команды ниже. При ошибке остановиться. Сохранить доступ к консоли VirtualBox до проверки нового подключения.

```bash
sudo adduser devops
sudo usermod -aG sudo devops
sudo install -d -m 700 -o devops -g devops /home/devops/.ssh
sudo install -m 600 -o devops -g devops ~/devops_vm.pub /home/devops/.ssh/authorized_keys
sudo hostnamectl set-hostname devops-vm
sudo sed -i 's/^127\.0\.1\.1[[:space:]].*/127.0.1.1 devops-vm.devops.local devops-vm/' /etc/hosts
hostname -f
```

До отключения пароля проверить из отдельной вкладки WSL вход по ключу на текущий порт.

```bash
ssh -o BatchMode=yes -i ~/.ssh/devops_vm -p 22 devops@192.168.56.101 whoami
```

После ответа devops в консоли ВМ выполнить от имени student.

```bash
sudo tee /etc/ssh/sshd_config.d/99-hardening.conf >/dev/null <<'SSHCFG'
Port 2222
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
PermitEmptyPasswords no
MaxAuthTries 3
LoginGraceTime 30
AllowUsers devops
X11Forwarding no
ClientAliveInterval 300
ClientAliveCountMax 2
SSHCFG
sudo sshd -t && sudo sshd -T | grep -E '^(port|passwordauthentication|permitrootlogin|maxauthtries|allowusers) '
```

Если 50-cloud-init.conf задаёт PasswordAuthentication yes раньше 99-hardening.conf, исправить конфликтующую директиву на no через sudoedit и повторить проверку. Продолжать только при порте 2222, запрете паролей и root, лимите 3 и AllowUsers devops.

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw limit 2222/tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo systemctl disable --now ssh.socket
sudo systemctl enable ssh.service
sudo sshd -t && sudo systemctl restart ssh.service
sudo ss -ltnp | grep ssh
```

Проверить из WSL командой ssh devops, что вход на 2222 работает. В этом новом сеансе выполнить sudo ufw enable и sudo ufw status verbose. Сверить проброс NAT с разделом 3. Из WSL повторить проверку.

```bash
ssh devops "whoami; hostname -f; rsync --version | head -1"
```

Ожидаются devops, devops-vm.devops.local и версия rsync. До отката на стенде была версия 3.2.8.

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
