#!/bin/bash

#0. CARGAR LA BASE DE DATOS
DB_FILE="$HOME/.config/fuzzel/scripts/base_datos.sh"
source "$DB_FILE"

#1. MOSTRAR SITIOS
selection=$(
	{
		printf "%s\n" "${!sites[@]}" | sort
		printf "%s\n" "+ Add new site "
		printf "%s\n" "- Delete sites"
		printf "%s\n" "~ Edit site"
	} | fuzzel --dmenu --prompt="Sitios: "
)

if [ -n "$selection" ]; then

	#2. SITIOS GUARDADOS --app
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

	#3. ABRIR URL DIRECTA COMO APLICACION --app
	elif [[ "$selection" =~ ^https?:// ]]; then

		brave-browser --new-window --app="$selection" &

	#4. BUSQUEDA AUTOMATICA EN GOOGLE --app
	elif [[ "$selection" != "+ Add new site " && "$selection" != "- Delete sites" && "$selection" != "~ Edit site" ]]; then

		query=$(python3 -c \
			'import sys, urllib.parse; print(urllib.parse.quote_plus(sys.argv[1]))' \
			"$selection")

		search_url="https://www.google.com/search?q=$query"

		brave-browser --new-window --app="$search_url" &
	fi
fi

#5. AÑADIR NUEVO SITIO A LA BASE DE DATOS
if [[ "$selection" == "+ Add new site " ]]; then

	name=$(printf '\n' | fuzzel --dmenu --prompt="Nombre: ")

	if [[ -z "$name" ]]; then
		exit 0
	fi

	url=$(printf '\n' | fuzzel --dmenu --prompt="URL: ")

	if [[ -z "$url" ]]; then
		exit 0
	fi

	#VALIDAR URL
	if [[ ! "$url" =~ ^https?:// ]]; then
		notify-send "Error" "URL no válida"
		exit 1
	fi

	#EVITAR DUPLICADOS
	if [[ -v "sites[$name]" ]]; then
		notify-send "Error" "El sitio ya existe"
		exit 1
	fi

	#GUARDAR EN BASE DE DATOS
	python3 - "$DB_FILE" "$name" "$url" <<'PY'
import sys
import re

file, name, url = sys.argv[1:]

with open(file, "r", encoding="utf-8") as f:
    content = f.read()

entry = f'\t["{name}"]="{url}"\n'

content = re.sub(
    r'(?m)^[ \t]*\)',
    lambda m: entry + m.group(),
    content,
    count=1
)

with open(file, "w", encoding="utf-8") as f:
    f.write(content)
PY

	notify-send "Sitio añadido" "$name guardado correctamente."

fi

#6. ELIMINAR SITIO DE LA BASE DE DATOS
if [[ "$selection" == "- Delete sites" ]]; then

	site_to_delete=$(
		printf "%s\n" "${!sites[@]}" | sort |
			fuzzel --dmenu --prompt="Eliminar sitio: "
	)

	if [[ -n "$site_to_delete" ]]; then

		confirmation=$(
			printf "No\nYes\n" |
				fuzzel --dmenu --prompt="¿Eliminar $site_to_delete? "
		)

		if [[ "$confirmation" == "Yes" ]]; then

			python3 - "$DB_FILE" "$site_to_delete" <<'PY'
import sys

file, name = sys.argv[1:]

with open(file, "r", encoding="utf-8") as f:
    lines = f.readlines()

prefix = f'["{name}"]='

new_lines = [
    line for line in lines
    if not line.lstrip().startswith(prefix)
]

with open(file, "w", encoding="utf-8") as f:
    f.writelines(new_lines)
PY

			notify-send "Sitio eliminado" "$site_to_delete eliminado correctamente."

		fi
	fi
fi

#7. EDITAR SITIO DE LA BASE DE DATOS
if [[ "$selection" == "~ Edit site" ]]; then

	site_to_edit=$(
		printf "%s\n" "${!sites[@]}" | sort |
			fuzzel --dmenu --prompt="Editar sitio: "
	)

	if [[ -n "$site_to_edit" ]]; then

		current_url="${sites[$site_to_edit]}"

		edit_option=$(
			printf "Editar nombre\nEditar URL\n" |
				fuzzel --dmenu --prompt="¿Qué deseas editar? "
		)

		case "$edit_option" in

		"Editar nombre")

			new_name=$(
				printf '%s\n' "$site_to_edit" |
					fuzzel --dmenu --prompt="Nuevo nombre: "
			)

			if [[ -n "$new_name" ]]; then

				if [[ "$new_name" != "$site_to_edit" && -v "sites[$new_name]" ]]; then
					notify-send "Error" "Ese nombre ya existe"
					exit 1
				fi

				confirmation=$(
					printf "No\nYes\n" |
						fuzzel --dmenu --prompt="¿Guardar nuevo nombre? "
				)

				if [[ "$confirmation" == "Yes" ]]; then

					python3 - "$DB_FILE" "$site_to_edit" "$new_name" <<'PY'
import sys
import re

file, old_name, new_name = sys.argv[1:]

with open(file, "r", encoding="utf-8") as f:
    content = f.read()

pattern = r'^([ \t]*)\["' + re.escape(old_name) + r'"\](=)'
replacement = lambda m: m.group(1) + '["' + new_name + '"]' + m.group(2)

content = re.sub(
    pattern,
    replacement,
    content,
    count=1,
    flags=re.MULTILINE
)

with open(file, "w", encoding="utf-8") as f:
    f.write(content)
PY

					notify-send "Sitio editado" "$site_to_edit ahora se llama $new_name"

				fi
			fi
			;;

		"Editar URL")

			new_url=$(
				printf '%s\n' "$current_url" |
					fuzzel --dmenu --prompt="Nueva URL: "
			)

			if [[ -n "$new_url" ]]; then

				if [[ ! "$new_url" =~ ^https?:// ]]; then
					notify-send "Error" "URL no válida"
					exit 1
				fi

				confirmation=$(
					printf "No\nYes\n" |
						fuzzel --dmenu --prompt="¿Guardar nueva URL? "
				)

				if [[ "$confirmation" == "Yes" ]]; then

					python3 - "$DB_FILE" "$site_to_edit" "$new_url" <<'PY'
import sys
import re

file, name, url = sys.argv[1:]

with open(file, "r", encoding="utf-8") as f:
    content = f.read()

pattern = r'^([ \t]*\["' + re.escape(name) + r'"\]=")[^"]*(")'
replacement = lambda m: m.group(1) + url + m.group(2)

content = re.sub(
    pattern,
    replacement,
    content,
    count=1,
    flags=re.MULTILINE
)

with open(file, "w", encoding="utf-8") as f:
    f.write(content)
PY

					notify-send "URL actualizada" "$site_to_edit"

				fi
			fi
			;;

		esac
	fi
fi
