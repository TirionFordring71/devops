#!/bin/bash
# Автоматизация развертывания Prometheus и Alertmanager (Спринт 3)
set -e

PROM_VERSION="2.52.0"
AM_VERSION="0.27.0"
ARCH="amd64"

echo "=== [1/5] Создание системных пользователей ==="
sudo useradd -M -r -s /bin/false prometheus || true
sudo useradd -M -r -s /bin/false alertmanager || true

echo "=== [2/5] Установка Prometheus ==="
cd /tmp
wget -q https://github.com{PROM_VERSION}/prometheus-${PROM_VERSION}.linux-${ARCH}.tar.gz
tar -xzf prometheus-${PROM_VERSION}.linux-${ARCH}.tar.gz
sudo mv prometheus-${PROM_VERSION}.linux-${ARCH}/prometheus /usr/local/bin/
sudo mv prometheus-${PROM_VERSION}.linux-${ARCH}/promtool /usr/local/bin/
sudo mkdir -p /etc/prometheus /var/lib/prometheus
sudo mv prometheus-${PROM_VERSION}.linux-${ARCH}/consoles /etc/prometheus/
sudo mv prometheus-${PROM_VERSION}.linux-${ARCH}/console_libraries /etc/prometheus/
sudo chown -R prometheus:prometheus /etc/prometheus /var/lib/prometheus
rm -rf prometheus-${PROM_VERSION}.linux-${ARCH}*

echo "=== [3/5] Установка Alertmanager ==="
wget -q https://github.com{AM_VERSION}/alertmanager-${AM_VERSION}.linux-${ARCH}.tar.gz
tar -xzf alertmanager-${AM_VERSION}.linux-${ARCH}.tar.gz
sudo mv alertmanager-${AM_VERSION}.linux-${ARCH}/alertmanager /usr/local/bin/
sudo mv alertmanager-${AM_VERSION}.linux-${ARCH}/amtool /usr/local/bin/
sudo mkdir -p /etc/alertmanager /var/lib/alertmanager
sudo chown -R alertmanager:alertmanager /etc/alertmanager /var/lib/alertmanager
rm -rf alertmanager-${AM_VERSION}.linux-${ARCH}*

echo "=== [4/5] Создание Systemd юнитов ==="
# Юнит Prometheus
cat <<EOF | sudo tee /etc/systemd/system/prometheus.service
[Unit]
Description=Prometheus Server
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/prometheus \
    --config.file=/etc/prometheus/prometheus.yml \
    --storage.tsdb.path=/var/lib/prometheus/ \
    --web.console.templates=/etc/prometheus/consoles \
    --web.console.libraries=/etc/prometheus/console_libraries

[Install]
WantedBy=multi-user.target
EOF

# Юнит Alertmanager
cat <<EOF | sudo tee /etc/systemd/system/alertmanager.service
[Unit]
Description=Alertmanager для оповещений
Wants=network-online.target
After=network-online.target

[Service]
User=alertmanager
Group=alertmanager
Type=simple
ExecStart=/usr/local/bin/alertmanager --config.file=/etc/alertmanager/alertmanager.yml --storage.path=/var/lib/alertmanager/

[Install]
WantedBy=multi-user.target
EOF

echo "=== [5/5] Перемещение конфигурационных файлов из репозитория ==="
# Определяем директорию, где лежит сам скрипт
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -f "${SCRIPT_DIR}/alert_rules.yml" ]; then
    sudo cp "${SCRIPT_DIR}/alert_rules.yml" /etc/prometheus/
    sudo chown prometheus:prometheus /etc/prometheus/alert_rules.yml
fi

# Запуск служб
sudo systemctl daemon-reload
sudo systemctl enable --now prometheus alertmanager

echo "=== Деплой завершен! Настройте prometheus.yml и alertmanager.yml в /etc/ ==="
