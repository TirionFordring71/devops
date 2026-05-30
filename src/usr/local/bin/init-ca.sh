#!/bin/bash

# Флаг остановки при любой ошибке
set -e

echo "=== Запуск автоматической инициализации Удостоверяющего Центра ==="

TARGET_DIR="/etc/ca-server"

# 1. Проверяем права суперпользователя
if [ "$EUID" -ne 0 ]; then
    echo "Ошибка: Этот скрипт должен быть запущен от имени root (sudo)." >&2
    exit 1
fi

# 2. Создаем целевую директорию, если её нет
mkdir -p "$TARGET_DIR"
cd "$TARGET_DIR"

# 3. Инициализируем PKI (Public Key Infrastructure)
echo "Инициализация структуры каталогов PKI..."
/usr/share/easy-rsa/easyrsa init-pki --batch

# 4. Генерируем корневой сертификат CA (без пароля для автоматизации)
echo "Генерация корневого сертификата CA..."
export EASYRSA_BATCH=1
export EASYRSA_REQ_CN="DesignStudio Root CA"

/usr/share/easy-rsa/easyrsa build-ca nopass

echo "=== Инициализация CA успешно завершена! ==="
echo "Корневой сертификат: $TARGET_DIR/pki/ca.crt"
echo "Приватный ключ CA:  $TARGET_DIR/pki/private/ca.key"
