#!/usr/bin/env bash

# Evitar instancias duplicadas
killall -q polybar

while pgrep -x polybar >/dev/null; do
	sleep 0.2
done

polybar main &
