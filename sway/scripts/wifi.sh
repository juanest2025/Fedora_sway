#!/bin/bash

SSID="INTERYA_OMERO"

# Apagar el Wi-Fi
echo "Apagando Wi-Fi..."
nmcli radio wifi off
sleep 3

# Encender el Wi-Fi
echo "Encendiendo Wi-Fi..."
nmcli radio wifi on
sleep 5

# Conectar a la red especificada (usa la clave ya guardada)
echo "Conectando a $SSID..."
nmcli device wifi connect "$SSID"

if [ $? -eq 0 ]; then
	echo "✅ Conectado correctamente a $SSID"
else
	echo "❌ Error al conectar a $SSID"
fi
