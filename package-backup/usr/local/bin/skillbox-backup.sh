#!/bin/bash

LOG_FILE="/home/backup-user/logs/backup.log"
DATE=$(date +%Y-%m-%d_%H-%M-%S)
RETENTION_DAYS=14
mkdir -p /home/backup-user/logs
mkdir -p /home/backup-user/storage/ca /home/backup-user/storage/vpn /home/backup-user/storage/monitoring

echo "=== Запуск бэкапа: $DATE ===" >> "$LOG_FILE"

# 1. Бэкап УЦ (10.1.2.16) — строго по нашему подтвержденному пути /etc/ca-server/pki/
echo "Сбор данных с УЦ (10.1.2.16)..." >> "$LOG_FILE"
mkdir -p /tmp/ca_backup

# Скачиваем файлы через рекурсивный SFTP-батч под защитой ИБ-замка
sftp -r backup-user@10.1.2.16 <<EOF >> "$LOG_FILE" 2>&1
get /etc/ca-server/pki/index.txt /tmp/ca_backup/
get /etc/ca-server/pki/issued /tmp/ca_backup/
EOF

if [ -f /tmp/ca_backup/index.txt ]; then
    tar -czf /home/backup-user/storage/ca/ca-backup-$DATE.tar.gz -C /tmp/ca_backup .
    echo "Бэкап УЦ успешно сохранен." >> "$LOG_FILE"
else
    echo "КРИТИЧЕСКАЯ ОШИБКА: Файлы УЦ не найдены по адресу /etc/ca-server/pki/!" >> "$LOG_FILE"
fi
rm -rf /tmp/ca_backup

# 2. Бэкап VPN (10.1.2.23)
echo "Сбор данных с VPN (10.1.2.23)..." >> "$LOG_FILE"
ssh yc-user@10.1.2.23 "sudo tar -czf - /etc/openvpn/ /var/log/openvpn/" > /home/backup-user/storage/vpn/vpn-backup-$DATE.tar.gz 2>> "$LOG_FILE"

if [ ${PIPESTATUS} -eq 0 ]; then
    echo "Бэкап VPN успешно сохранен." >> "$LOG_FILE"
else
    echo "ОШИБКА: Не удалось сделать бэкап VPN!" >> "$LOG_FILE"
fi

# 3. Бэкап Мониторинга (10.1.2.35)
echo "Сбор данных с Мониторинга (10.1.2.35)..." >> "$LOG_FILE"
ssh yc-user@10.1.2.35 "sudo tar -czf - /etc/prometheus/" > /home/backup-user/storage/monitoring/monitoring-backup-$DATE.tar.gz 2>> "$LOG_FILE"

if [ ${PIPESTATUS} -eq 0 ]; then
    echo "Бэкап Мониторинга успешно сохранен." >> "$LOG_FILE"
else
    echo "ОШИБКА: Не удалось сделать бэкап Мониторинга!" >> "$LOG_FILE"
fi

# 4. Ротация архивов (Retention Policy)
echo "Запуск ротации старых архивов..." >> "$LOG_FILE"
find /home/backup-user/storage/ -type f -mtime +$RETENTION_DAYS -name "*.tar.gz" -exec rm -f {} \; >> "$LOG_FILE" 2>&1

echo "=== Бэкап завершен: $(date +%Y-%m-%d_%H-%M-%S) ===" >> "$LOG_FILE"
echo "" >> "$LOG_FILE"
