#!/bin/bash

#0.CARGAR LA BASE DE DATOS
source "$HOME/.config/fuzzel/scripts/base_datos.sh"

selection=$(printf "%s\n" "${!sites[@]}" | sort |
	fuzzel --dmenu --prompt="Sitios: ")

if [ -n "$selection" ]; then

	#1.SITIOS GUARDADOS --app
	if [[ -v "sites[$selection]" ]]; then

		case "$selection" in
		"Correo UdeA" | "Ude@" | "Matricula" | "UdeA Drive" | "Ingeni@" | "Zoom - Algebra lineal" | "Zoom - Calculo integral" | "Zoom - Fisica Mecanica" | "Zoom - Ingles V")
			google-chrome-stable --app="${sites[$selection]}" &
			;;

		"XVideos" | "Pornhub")
			brave-browser --tor "${sites[$selection]}" &
			;;

		*)
			brave-browser --app="${sites[$selection]}" &
			;;
		esac

	#2.ABRIR URL DIRECTA COMO APLICACION --app
	elif [[ "$selection" =~ ^https?:// ]]; then

		brave-browser --new-window --app="$selection" &

	#3.BUSQUEDA AUTOMATICA EN GOOGLE --app
	else

		query=$(python3 -c \
			'import sys, urllib.parse; print(urllib.parse.quote_plus(sys.argv[1]))' \
			"$selection")

		search_url="https://www.google.com/search?q=$query"

		brave-browser --new-window --app="$search_url" &
	fi

fi
