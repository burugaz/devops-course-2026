# Мониторинг учебной VM

Только для изолированной Linux VM. cAdvisor использует привилегированный режим и системные каталоги. Проверить наличие /dev/kmsg, доступность тегов и отсутствие конфликтов портов. Файлы YAML должны читаться процессами контейнеров.

1. Проверить конфигурацию командой `docker compose config -q`. Запустить `docker compose up -d`.
2. Открыть туннель `ssh -N -L 3000:127.0.0.1:3000 -L 9090:127.0.0.1:9090 devops`. Сменить начальный пароль Grafana, импортировать dashboard.json. Проверить три UP в http://127.0.0.1:9090/targets и наличие monitoring-demo.
3. После минуты наблюдения выполнить `docker exec monitoring-demo python -c 'import time; b=bytearray(67108864); end=time.monotonic()+120; exec("while time.monotonic()<end: pass")'`. Во втором терминале снять `docker stats --no-stream monitoring-demo`.
4. Выполнить `docker compose stop node-exporter`. Через 45 секунд проверить up, затем `docker compose start node-exporter`. Убедиться в восстановлении.
5. Пересоздать через `docker compose down && docker compose up -d`, сравнить историю и дашборд. Не добавлять -v. После проверки остановить стек.
