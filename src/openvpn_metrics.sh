#!/bin/bash
STATUS_LOG="/var/log/openvpn-status.log"
OUTPUT_DIR="/var/lib/prometheus/node-exporter"
OUTPUT_FILE="${OUTPUT_DIR}/openvpn.prom"

if [ ! -f "$STATUS_LOG" ]; then
    exit 1
fi

# Считаем количество активных пользователей
ACTIVE_USERS=$(sed -n '/CLIENT LIST/,/ROUTING TABLE/p' "$STATUS_LOG" | grep -vE "CLIENT LIST|HEADER|ROUTING TABLE" | wc -l)

# Записываем метрику в формате Prometheus
echo "# HELP openvpn_active_users Number of active OpenVPN connections" > "$OUTPUT_FILE"
echo "# TYPE openvpn_active_users gauge" >> "$OUTPUT_FILE"
echo "openvpn_active_users $ACTIVE_USERS" >> "$OUTPUT_FILE"
