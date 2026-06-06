#!/bin/bash
# Автоматизация развертывания Node Exporter (Спринт 3)
set -e

NODE_VERSION="1.8.1"
ARCH="amd64"

echo "=== [1/4] Скачивание и установка Node Exporter v${NODE_VERSION} ==="
cd /tmp
wget -q https://github.com{NODE_VERSION}/node_exporter-${NODE_VERSION}.linux-${ARCH}.tar.gz
tar -xzf node_exporter-${NODE_VERSION}.linux-${ARCH}.tar.gz
sudo mv node_exporter-${NODE_VERSION}.linux-${ARCH}/node_exporter /usr/local/bin/
rm -rf node_exporter-${NODE_VERSION}.linux-${ARCH}*

echo "=== [2/4] Создание системного пользователя и директорий ==="
sudo useradd -M -r -s /bin/false prometheus || true
sudo mkdir -p /var/lib/prometheus/node-exporter
sudo chown -R prometheus:prometheus /var/lib/prometheus

echo "=== [3/4] Создание службы systemd ==="
cat <<EOF | sudo tee /etc/systemd/system/node_exporter.service
[Unit]
Description=Prometheus Node Exporter
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/node_exporter --collector.textfile.directory=/var/lib/prometheus/node-exporter

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now node_exporter

# Специфичный шаг для шлюза VPN (развертывание кастомного сборщика метрик)
if [ -f "/etc/openvpn/server.conf" ]; then
    echo "=== [Подшаг] Обнаружен OpenVPN. Настройка DevOps-сборщика метрик ==="
    
    # Предполагается, что openvpn_metrics.sh лежит в той же директории репозитория при деплое
    # Если скрипта еще нет на сервере, создаем его структуру:
    cat <<'INNEREOF' | sudo tee /usr/local/bin/openvpn_metrics.sh
#!/bin/bash
STATUS_FILE="/var/log/openvpn-status.log"
TARGET_DIR="/var/lib/prometheus/node-exporter"
if [ -f "$STATUS_FILE" ]; then
    CLIENT_COUNT=$(sed -n '/OpenVPN CLIENT LIST/,/ROUTING TABLE/p' "$STATUS_FILE" | grep -vE 'OpenVPN CLIENT LIST|Updated|Common Name|ROUTING TABLE' | sed '/^$/d' | wc -l)
    echo "openvpn_active_users $CLIENT_COUNT" > "$TARGET_DIR/openvpn.prom"
fi
INNEREOF
    
    sudo chmod +x /usr/local/bin/openvpn_metrics.sh
    echo "* * * * * root /usr/local/bin/openvpn_metrics.sh" | sudo tee /etc/cron.d/openvpn_metrics
    sudo systemctl restart cron
fi

echo "=== [4/4] Установка завершена успешно! Проверка статуса: ==="
sudo systemctl status node_exporter --no-pager
