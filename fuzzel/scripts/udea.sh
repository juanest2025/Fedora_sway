#!/bin/bash

declare -A sites=(
    ["Ude@"]="https://udearroba.udea.edu.co/internos/my/"
    ["Ingeni@"]="https://virtualingenieriaudea.co/my/"
    ["Calculo integral"]="https://udearroba.udea.edu.co/internos/course/view.php?id=26948"
    ["Fisica Mecanica"]="https://udearroba.udea.edu.co/internos/course/view.php?id=26186"
    ["Ingles V"]="https://virtualingenieriaudea.co/course/view.php?id=4969"
    ["Algebra lineal"]="https://udearroba.udea.edu.co/internos/course/view.php?id=27000"
    ["Classroom Fisica"]="https://classroom.google.com/c/ODc0MzgwMTMwMTMy"
    ["Grabaciones ingles"]="https://ingenia.udea.edu.co/zoom/meeting/97057341996"
    ["Drive Ingles"]="https://udeaeduco-my.sharepoint.com/shared?listurl=https%3A%2F%2Fudeaeduco%2Dmy%2Esharepoint%2Ecom%2Fpersonal%2Faracelly%5Fospina%5Fudea%5Fedu%5Fco%2FDocuments&e=5%3Abb3aac9a086840b9859382a8c185882f&sharingv2=true&fromShare=true&at=9&id=%2Fpersonal%2Faracelly%5Fospina%5Fudea%5Fedu%5Fco%2FDocuments%2F2026%2D2%20EforE%20students%2FEnglish%20V%2FGroup%2018%20%2D%202026%2D2&FolderCTID=0x012000A5F08FC96EEC3B468C71B876883C6992"
    ["OneDrive Ingles"]="https://udeaeduco-my.sharepoint.com/"
    ["Carpeta Presentacion Profesional profile"]="https://drive.google.com/drive/folders/1udqOb8UD6zzgAKWqZV-OOza8nkxCr39B?usp=sharing"
    ["Presentacion Profesional profile"]="https://drive.google.com/file/d/1mQsNVn0c3d04YML9xMvHisWvMjEqgGh3/view?usp=sharing"
    ["Carpeta Motivational letter"]="https://drive.google.com/drive/folders/1rpgzlln3ltxtsXz3OfXqvy-9sHPrl46A?usp=sharing"
    ["Motivational letter"]="https://docs.google.com/document/d/1_MNQVCIHd5s1tKJvONOyUB1UQkkzL_RaIPIouIBShGI/edit?usp=sharing"
    ["Quiz4bono alg-lineal"]="https://udearroba.udea.edu.co/internos/mod/quiz/view.php?id=2815290"
    ["Quiz4 fisica"]="https://classroom.google.com/c/ODc0MzgwMTMwMTMy"
    ["Parcial ingles reading"]="https://virtualingenieriaudea.co/mod/quiz/view.php?id=877209"
    ["Quiz4 calc-integral"]="https://udearroba.udea.edu.co/internos/course/view.php?id=26948&section=21#tabs-tree-start"
    ["notas academicas"]="https://www.udea.edu.co/wps/myportal/udea/web/inicio/somos-udea/estudiantes/vida-academica/Contenido/asMenuLateral/notas-academicas#Z7_NQ5E12C0LORV00AMM9F770HFC1"
    ["Cambiar autentificacion udea email"]="https://www.udea.edu.co/wps/portal/udea/web/generales/interna/asSomosUdeA/empleados/asContenidos/asListado/Doble-Autenticacion?utm_source=brevo&utm_medium=email&utm_campaign=Ser%20Estudiante%20UdeA%20-%20Pregrado%20%20Ed%20144&utm_id=1853"
)

# ==========================================
# ABRIR TODAS LAS PÁGINAS
# ==========================================

open_all() {
    google-chrome-stable \
        "https://mail.google.com/mail/u/0/#inbox" \
        "${sites[Ude@]}" \
        "${sites[Algebra lineal]}" \
        "${sites[Calculo integral]}" \
        "${sites[Fisica Mecanica]}" \
        "${sites[Classroom Fisica]}" \
        "${sites[Ingles V]}" \
        "https://www.udea.edu.co/wps/portal/udea/web/inicio" \
        "${sites[Grabaciones ingles]}" \
        "https://udeaeduco-my.sharepoint.com/shared?id=%2Fpersonal%2Faracelly%5Fospina%5Fudea%5Fedu%5Fco%2FDocuments%2F2026%2D2%20EforE%20students%2FEnglish%20V%2FGroup%2018%20%2D%202026%2D2%2FUnit%201%20%2D%20Modules%20and%20Audios&listurl=%2Fpersonal%2Faracelly%5Fospina%5Fudea%5Fedu%5Fco%2FDocuments&viewid=0a05c85d%2D8d6b%2D469e%2Daefa%2D33b93e49ce4e&sharingv2=true&fromShare=true&at=9&FolderCTID=0x012000A5F08FC96EEC3B468C71B876883C6992" &
}

selection=$(
    printf "%s\n" "${!sites[@]}" "All subjects UdeA" |
    sort |
    fuzzel --dmenu --prompt="Materias: "
)

if [[ "$selection" == "All subjects UdeA" ]]; then
    open_all

elif [[ -n "$selection" && -v "sites[$selection]" ]]; then
    google-chrome-stable "${sites[$selection]}" &
fi
