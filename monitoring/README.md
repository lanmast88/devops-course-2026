# Мониторинг VM (ПР 14)

Prometheus, Grafana, Node Exporter, cAdvisor и учебный контейнер monitoring-demo на Docker Compose.
Все службы слушают только 127.0.0.1 VM.

## Запуск (на VM)

    mkdir -p ~/monitoring && cd ~/monitoring
    # скопировать compose.yml, prometheus.yml, datasources.yml
    sudo docker compose up -d
    sudo docker compose ps

## Доступ (с хоста, через SSH-туннель)

    ssh -i ~/.ssh/devops_vm -N -L 127.0.0.1:9090:127.0.0.1:9090 -L 127.0.0.1:3000:127.0.0.1:3000 devops@<IP_VM>

Prometheus: http://127.0.0.1:9090, Grafana: http://127.0.0.1:3000.
При первом входе в Grafana сменить пароль admin.

## Дашборд

Импортировать dashboard.json: Dashboards → New → Import.

## Остановка

    sudo docker compose down    # тома сохраняются
