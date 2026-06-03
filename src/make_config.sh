#!/bin/bash

# Скрипт автоматической сборки клиентских конфигураций .ovpn
# (Выполняется на сервере, исключая передачу приватных ключей по сети)

NET_DIR="/etc/openvpn/server/keys"
OUTPUT_DIR="./clients"
BASE_CONFIG="./base.conf"

CLIENT_NAME=$1

if [ -z "$CLIENT_NAME" ]; then
    echo "Использование: $0 [имя_клиента]"
    exit 1
fi

mkdir -p $OUTPUT_DIR

# Сборка финального ovpn файла из шаблона и ключей
cat ${BASE_CONFIG} \
    <(echo -e '<ca>') \
    ${NET_DIR}/ca.crt \
    <(echo -e '</ca>\n<cert>') \
    ${NET_DIR}/${CLIENT_NAME}.crt \
    <(echo -e '</cert>\n<key>') \
    ${NET_DIR}/${CLIENT_NAME}.key \
    <(echo -e '</key>\n<tls-crypt>') \
    ${NET_DIR}/ta.key \
    <(echo -e '</tls-crypt>') \
    > ${OUTPUT_DIR}/${CLIENT_NAME}.ovpn

echo "Конфигурация для ${CLIENT_NAME} успешно создана в ${OUTPUT_DIR}/${CLIENT_NAME}.ovpn"
