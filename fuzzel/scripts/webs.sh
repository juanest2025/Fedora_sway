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
		printf "%s\n" "~ Browser settings"
	} | fuzzel --dmenu --prompt="Sitios: "
)

if [ -n "$selection" ]; then

	#2. SITIOS GUARDADOS --app

	if [[ -v "sites[$selection]" ]]; then

		if [[ -v "chrome_sites[$selection]" ]]; then
			google-chrome-stable --app="${sites[$selection]}" &

		elif [[ -v "tor_sites[$selection]" ]]; then
			brave-browser --tor "${sites[$selection]}" &

		else
			brave-browser --app="${sites[$selection]}" &
		fi

	#3. ABRIR URL DIRECTA COMO APLICACIÓN

	elif [[ "$selection" =~ ^https?:// ]]; then

		brave-browser --new-window --app="$selection" &

	#4. BUSQUEDA AUTOMATICA EN GOOGLE COMO APLICACIÓN

	elif [[ "$selection" != "+ Add new site " &&
		"$selection" != "- Delete sites" &&
		"$selection" != "~ Edit site" &&
		"$selection" != "~ Browser settings" ]]; then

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

					if python3 - "$DB_FILE" "$site_to_edit" "$new_name" <<'PY'
import sys
import re

file, old_name, new_name = sys.argv[1:]

with open(file, "r", encoding="utf-8") as f:
	content = f.read()


# Escapar el nuevo nombre para Bash
def bash_quote(value):
	return '"' + (
		value.replace('\\', '\\\\')
		.replace('"', '\\"')
		.replace('$', '\\$')
		.replace('`', '\\`')
	) + '"'


old_pattern = re.compile(
	r'(?m)^([ \t]*\[")' + re.escape(old_name) + r'("\][ \t]*=)'
)

new_key = new_name.replace('\\', '\\\\').replace('"', '\\"') 

# Actualizar el nombre en todos los arrays
content, replacements = old_pattern.subn(
	lambda m: m.group(1) + new_key + m.group(2),
	content
)

if replacements == 0:
	raise SystemExit("No se encontró el sitio en la base de datos")

with open(file, "w", encoding="utf-8") as f:
	f.write(content)

PY
					then
						notify-send "Sitio editado" \
							"$site_to_edit ahora se llama $new_name"
					else
						notify-send "Error" \
							"No se pudo actualizar el nombre."
					fi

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

					if python3 - "$DB_FILE" "$site_to_edit" "$new_url" <<'PY'
import sys
import re

file, name, url = sys.argv[1:]

with open(file, "r", encoding="utf-8") as f:
	content = f.read()


# Buscar únicamente la entrada dentro del array sites
pattern = re.compile(
	r'(?m)^([ \t]*\["' + re.escape(name) + r'"\]=")[^"]*(")'
)

content, replacements = pattern.subn(
	lambda m: m.group(1) + url + m.group(2),
	content,
	count=1
)

if replacements == 0:
	raise SystemExit("No se encontró la URL del sitio")

with open(file, "w", encoding="utf-8") as f:
	f.write(content)

PY
					then
						notify-send "URL actualizada" "$site_to_edit"
					else
						notify-send "Error" \
							"No se pudo actualizar la URL."
					fi

				fi
			fi
			;;

		esac
	fi
fi

#8. CONFIGURAR NAVEGADOR POR SITIO

if [[ "$selection" == "~ Browser settings" ]]; then

	site_to_configure=$(
		printf "%s\n" "${!sites[@]}" | sort |
			fuzzel --dmenu --prompt="Configurar navegador: "
	)

	if [[ -n "$site_to_configure" ]]; then

		current_browser="default"

		if [[ -v "chrome_sites[$site_to_configure]" ]]; then
			current_browser="chrome"

		elif [[ -v "tor_sites[$site_to_configure]" ]]; then
			current_browser="tor"
		fi

		case "$current_browser" in
		chrome) current_label="Chrome" ;;
		tor) current_label="Brave Tor" ;;
		*) current_label="Predeterminado" ;;
		esac

		new_browser=$(
			printf "Chrome\nBrave Tor\nNavegador predeterminado\n" |
				fuzzel --dmenu --prompt="Actual: $current_label | Elegir: "
		)

		if [[ -n "$new_browser" ]]; then

			case "$new_browser" in
			"Chrome")
				browser_value="chrome"
				;;
			"Brave Tor")
				browser_value="tor"
				;;
			"Navegador predeterminado")
				browser_value="default"
				;;
			*)
				exit 0
				;;
			esac

			python3 - "$DB_FILE" "$site_to_configure" "$browser_value" <<'PY'
import sys
import re

file, name, browser = sys.argv[1:]

with open(file, "r", encoding="utf-8") as f:
	content = f.read()


def update_array(array_name, add):
	global content

	pattern = re.compile(
		r'(?ms)^(declare -A ' + re.escape(array_name) + r'=\()\n(.*?)^\)'
	)

	match = pattern.search(content)

	if not match:
		raise SystemExit(f"No se encontró el array {array_name}")

	# Obtener las entradas existentes
	entries = match.group(2).splitlines()

	# Eliminar líneas vacías y la entrada del sitio seleccionado
	clean_entries = []

	for entry in entries:
		line = entry.strip()

		if not line:
			continue

		if re.match(
			r'^\[\s*"' + re.escape(name) + r'"\s*\]\s*=',
			line
		):
			continue

		clean_entries.append(line)

	# Añadir el sitio al navegador elegido
	if add:
		clean_entries.append(f'["{name}"]=1')

	# Reconstruir el array con una sola tabulación
	new_body = "\n".join(
		"\t" + entry for entry in clean_entries
	)

	if new_body:
		new_body += "\n"

	new_block = match.group(1) + "\n" + new_body + ")"

	content = (
		content[:match.start()]
		+ new_block
		+ content[match.end():]
	)


# Eliminar del navegador anterior y asignar el nuevo
update_array("chrome_sites", browser == "chrome")
update_array("tor_sites", browser == "tor")

with open(file, "w", encoding="utf-8") as f:
	f.write(content)

PY

			if [[ $? -eq 0 ]]; then
				notify-send "Navegador actualizado" \
					"$site_to_configure → $new_browser"
			else
				notify-send "Error" "No se pudo actualizar la configuración."
			fi

		fi
	fi
fi
