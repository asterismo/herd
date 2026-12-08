#!/bin/sh
# herd-install.sh - instala la manada: Herd Desktop Suite (Santiago Roland
# Alvarez (@asterismo)). Ocho programas chicos en C con GTK+ 2.
#
# Uso:  sh herd-install.sh [ACCIÓN] [OPCIONES] [PROGRAMA...]
#
# Acciones (por defecto, install):
#   install      baja, compila e instala (todos, o los que nombres)
#   build        baja y compila, sin instalar
#   update       trae la última versión y reinstala los que ya están
#   uninstall    desinstala solo los programas (make uninstall, o removepkg
#                si es paquete) y la categoría del menú; no toca tu
#                configuración, el código bajado ni las dependencias
#   check        solo muestra qué dependencias faltan y cómo instalarlas
#   download     solo baja el código (tarballs), para instalar sin conexión
#   list         la manada y qué hay instalado
#   menu         instala solo la categoría «Herd» del menú
#   defaults     deja los programas como predeterminados: imágenes con
#                LynxView, texto con OwlEdit, carpetas con CrowFiler...
#                (con --undo vuelve a los que había antes)
#
# Opciones:
#   --prefix DIR   dónde instalar (por defecto /usr/local)
#   --dry-run      muestra lo que haría, sin bajar, compilar ni instalar
#   --deps         instala antes las dependencias que falten (apt en
#                  Debian/Ubuntu; en Slackware, libstrophe con su SlackBuild)
#   --deps-all     como --deps, y además las opcionales
#   --package      Slackware: arma paquetes .txz con el SlackBuild y los
#                  instala con upgradepkg (se quitan con removepkg)
#   --skip PROG    no tocar ese programa (se puede repetir)
#   --src DIR      dónde guardar el código y los tarballs
#                  (por defecto ~/.cache/herd)
#   --offline      no usar la red: solo lo que ya está bajado
#   --jobs N       compilar con make -jN (por defecto 1, para poca RAM)
#   --destdir DIR  instalar en DIR/PREFIX (para armar paquetes a mano)
#   --no-menu      no instalar la categoría «Herd» del menú
#   --defaults     al terminar de instalar, dejarlos como predeterminados
#   --system       con defaults: para todos los usuarios (en /etc/xdg)
#   --undo         con defaults: volver a los predeterminados de antes
#   --force        con update: reinstalar aunque no haya cambios
#   -y, --yes      no preguntar nada (todos los programas)
#   -h, --help
#
# Programas: lynxview rhinochat pelicanmail otternews crowfiler owledit
#            dogreader batradio (en desarrollo: si no está o no compila,
#            se saltean)
#
# Compila de a uno y pide la contraseña de root (sudo o su) solo para
# instalar. Funciona en Slackware 15.0 (32 y 64 bits) y en Debian/Ubuntu,
# con sh, dash o bash.

HERD_VERSION=1.0.0
GITHUB=https://github.com/asterismo
ALL_APPS="lynxview rhinochat pelicanmail otternews crowfiler owledit dogreader batradio"

HERE=$(cd "$(dirname "$0")" && pwd)

# ---- opciones ----------------------------------------------------------
ACTION=install
PREFIX=/usr/local
DESTDIR=
DRY=no
DEPS=no
PACKAGE=no
SKIP=
SRC=${HERD_SRC:-${XDG_CACHE_HOME:-$HOME/.cache}/herd}
OFFLINE=no
JOBS=1
MENU=yes
DEFAULTS=ask
DEF_SYSTEM=no
DEF_UNDO=no
FORCE=no
YES=no
WANTED=

say()  { printf '%s\n' "$*"; }
warn() { printf 'Aviso: %s\n' "$*" >&2; }
die()  { printf '\nError: %s\n' "$*" >&2; exit 1; }
hr()   { say ""; say "== $*"; }

usage() {
    sed -n '3,51p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
}

need_arg() { [ -n "$2" ] || die "$1 necesita un valor (ver --help)"; }

while [ $# -gt 0 ]; do
    case "$1" in
        install|build|update|uninstall|check|download|list|menu|defaults) ACTION=$1 ;;
        --prefix)   need_arg "$1" "$2"; PREFIX=$2; shift ;;
        --prefix=*) PREFIX=${1#--prefix=} ;;
        --destdir)  need_arg "$1" "$2"; DESTDIR=$2; shift ;;
        --destdir=*) DESTDIR=${1#--destdir=} ;;
        --src)      need_arg "$1" "$2"; SRC=$2; shift ;;
        --src=*)    SRC=${1#--src=} ;;
        --jobs|-j)  need_arg "$1" "$2"; JOBS=$2; shift ;;
        --jobs=*)   JOBS=${1#--jobs=} ;;
        --skip)     need_arg "$1" "$2"; SKIP="$SKIP $2"; shift ;;
        --skip=*)   SKIP="$SKIP ${1#--skip=}" ;;
        --dry-run|-n) DRY=yes ;;
        --deps)     DEPS=yes ;;
        --deps-all) DEPS=all ;;
        --package)  PACKAGE=yes ;;
        --offline)  OFFLINE=yes ;;
        --no-menu)  MENU=no ;;
        --defaults) DEFAULTS=yes ;;
        --system)   DEF_SYSTEM=yes ;;
        --undo)     DEF_UNDO=yes ;;
        --force)    FORCE=yes ;;
        -y|--yes)   YES=yes ;;
        -h|--help)  usage ;;
        -*)         die "opción desconocida: $1 (ver --help)" ;;
        *)          WANTED="$WANTED $1" ;;
    esac
    shift
done

case "$JOBS" in ''|*[!0-9]*|0) die "--jobs necesita un número (1, 2...)" ;; esac
case "$PREFIX" in /*) ;; *) die "--prefix tiene que ser una ruta absoluta" ;; esac
PREFIX=${PREFIX%/}; [ -n "$PREFIX" ] || PREFIX=/
case "$SRC" in /*) ;; *) SRC=$(pwd)/$SRC ;; esac
# make -jN que venga del entorno no cuenta: acá se compila de a $JOBS
unset MAKEFLAGS MFLAGS GNUMAKEFLAGS

# ---- ejecutar (o mostrar, con --dry-run) -------------------------------
quote() {
    for a; do
        case "$a" in
            *[!A-Za-z0-9_./=:+-]*|'') printf "'%s' " "$(printf '%s' "$a" | sed "s/'/'\\\\''/g")" ;;
            *) printf '%s ' "$a" ;;
        esac
    done
}

run() {
    say "  \$ $(quote "$@")"
    [ $DRY = yes ] && return 0
    "$@"
}

# ¿hace falta root para escribir en DIR? (mira el primer padre que existe)
need_root_for() {
    [ "$(id -u)" -eq 0 ] && return 1
    d=$1
    while [ ! -e "$d" ]; do d=$(dirname "$d"); done
    [ -w "$d" ] && return 1
    return 0
}

ROOT_HOW=
as_root() {
    if [ "$(id -u)" -eq 0 ]; then
        run "$@"
        return
    fi
    if [ -z "$ROOT_HOW" ]; then
        if command -v sudo >/dev/null 2>&1; then ROOT_HOW=sudo; else ROOT_HOW=su; fi
    fi
    if [ $ROOT_HOW = sudo ]; then
        run sudo "$@"
    else
        say "  (como root, con su)"
        run su -c "$(quote "$@")"
    fi
}

# como root solo si hace falta para escribir en $1
maybe_root() {
    _mr=$1; shift
    if need_root_for "$_mr"; then as_root "$@"; else run "$@"; fi
}

ask_yes() {   # ask_yes "pregunta" -> 0 si sí (Enter = sí)
    [ $YES = yes ] && return 0
    [ -t 0 ] || return 0
    printf '%s [S/n] ' "$1"
    read -r ans || ans=
    case "$ans" in [nN]*) return 1 ;; esac
    return 0
}

# ---- sistema -----------------------------------------------------------
if [ -f /etc/slackware-version ]; then
    DISTRO=slackware
    DISTRO_NAME=$(cat /etc/slackware-version)
elif [ -f /etc/debian_version ] || command -v apt-get >/dev/null 2>&1; then
    DISTRO=debian
    DISTRO_NAME=$( (. /etc/os-release 2>/dev/null && printf '%s' "$PRETTY_NAME") )
    [ -n "$DISTRO_NAME" ] || DISTRO_NAME="Debian $(cat /etc/debian_version 2>/dev/null)"
else
    DISTRO=otro
    DISTRO_NAME=$( (. /etc/os-release 2>/dev/null && printf '%s' "$PRETTY_NAME") )
    [ -n "$DISTRO_NAME" ] || DISTRO_NAME=$(uname -s)
fi
ARCH=$(uname -m)
case "$ARCH" in i?86) BITS=32 ;; x86_64|aarch64) BITS=64 ;; *) BITS="?" ;; esac

if [ $PACKAGE = yes ]; then
    [ $DISTRO = slackware ] || die "--package es para Slackware (arma paquetes .txz con makepkg)"
    if [ "$PREFIX" != /usr/local ] && [ "$PREFIX" != /usr ]; then
        warn "con --package los programas van siempre en /usr, como todo paquete de Slackware"
    fi
    PREFIX=/usr
fi

# ---- la manada ---------------------------------------------------------
# Las dependencias salen de la sección «Dependencias» del README de cada
# repo (diciembre de 2026). Si un programa no está en esta tabla (o es
# nuevo), se leen los PC_DEPS / DEB_PKGS / SLACK_SBO del install.sh de su
# repo, sin ejecutarlo.
#
#   DEVEL   en desarrollo: si no compila, se saltea sin cortar lo demás
#   PC      módulos de pkg-config que hacen falta para compilar
#   TOOLS   programas para compilar, además de gcc, make y pkg-config
#   DEB     paquetes de Debian/Ubuntu (apt)
#   DEB_OPT paquetes opcionales de Debian/Ubuntu
#   SLACK   lo que usa de Slackware 15.0 (viene en la instalación completa)
#   SBO     lo que hay que bajar de SlackBuilds.org (obligatorio)
#   OPT     extras opcionales, uno por línea:
#           tipo:qué se busca:para qué:paquete Debian:SlackBuild o serie
#           (tipo pc = módulo de pkg-config; cmd = programa; file = archivo)
app_info() {
    NAME= DESC= PC= TOOLS= DEB= DEB_OPT= SLACK= SBO= OPT= DEVEL=no LOGO=
    case "$1" in
    lynxview)
        NAME=LynxView; DESC="visor de imágenes al estilo IrfanView"
        PC="gtk+-2.0 gio-2.0"
        DEB="build-essential pkg-config gettext libgtk2.0-dev"
        DEB_OPT="webp-pixbuf-loader libavif-gdk-pixbuf"
        SLACK="gtk+2, glib2, gdk-pixbuf2 (serie l); gcc, make, pkg-config, gettext-tools (serie d)"
        OPT="file:/usr/lib*/gdk-pixbuf-2.0/2.10.0/loaders/libpixbufloader-webp.so:abrir WebP:webp-pixbuf-loader:webp-pixbuf-loader (SBo)" ;;
    rhinochat)
        NAME=RhinoChat; DESC="mensajería XMPP con OMEMO, al estilo Pidgin"
        PC="gtk+-2.0 libstrophe sqlite3 libcurl gstreamer-1.0 gstreamer-pbutils-1.0 libcrypto fontconfig"
        DEB="build-essential pkg-config gettext libgtk2.0-dev libstrophe-dev libsqlite3-dev libcurl4-openssl-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev gstreamer1.0-plugins-good gstreamer1.0-libav libssl-dev"
        SLACK="gtk+2, gstreamer, gst-plugins-base, gst-plugins-good, gst-plugins-libav (serie l); sqlite (ap); openssl, curl (n); gcc, make, pkg-config, gettext-tools (d)"
        SBO="libstrophe" ;;
    pelicanmail)
        NAME=PelicanMail; DESC="correo al estilo Sylpheed, con OpenPGP"
        PC="gtk+-2.0 gmime-3.0 gio-2.0"
        DEB="build-essential pkg-config gettext libgtk2.0-dev libgmime-3.0-dev glib-networking gnupg pinentry-gtk2"
        DEB_OPT="libgtkspell-dev hunspell-es"
        SLACK="gtk+2, glib2, gmime, glib-networking (serie l); gpgme, gnupg2, pinentry (n); gcc, make, pkg-config, gettext-tools (d)"
        OPT="pc:gtkspell-2.0:corrector ortográfico:libgtkspell-dev:gtkspell, enchant, hunspell (serie l)
file:/usr/share/hunspell/es_*.dic:diccionario de español:hunspell-es:hunspell-es (SBo)" ;;
    otternews)
        NAME=OtterNews; DESC="grupos de noticias (Usenet/NNTP) y RSS, como un foro"
        PC="gtk+-2.0 gio-2.0 libxml-2.0"
        DEB="build-essential pkg-config gettext libgtk2.0-dev libxml2-dev glib-networking ca-certificates"
        SLACK="gtk+2, glib2, glib-networking, libxml2 (serie l); ca-certificates (n); gcc, make, pkg-config, gettext-tools (d)" ;;
    crowfiler)
        NAME=CrowFiler; DESC="administrador de archivos entre ROX-Filer y PCManFM"
        PC="gtk+-2.0 gio-2.0"
        DEB="build-essential pkg-config gettext libgtk2.0-dev gvfs zip unzip xterm"
        DEB_OPT="libvte-dev ffmpegthumbnailer p7zip-full xarchiver"
        SLACK="gtk+2, glib2, shared-mime-info (serie l); gvfs, udisks2, polkit; xdg-utils, xterm (x); tar, gzip, xz, bzip2, zip, unzip (a, ap); gcc, make, pkg-config, gettext-tools (d)"
        OPT="pc:vte:terminal integrada (sin ella, xterm):libvte-dev:vte2 (SBo)
cmd:ffmpegthumbnailer:miniaturas de videos:ffmpegthumbnailer:ffmpegthumbnailer (SBo)
cmd:7z:.7z y .rar:p7zip-full:p7zip (SBo)
cmd:xarchiver:mirar adentro de un comprimido:xarchiver:xarchiver (SBo)" ;;
    owledit)
        NAME=OwlEdit; DESC="editor de texto al estilo Geany"
        PC="gtk+-2.0 gio-2.0 gmodule-2.0"
        TOOLS="g++"
        DEB="build-essential g++ pkg-config gettext libgtk2.0-dev"
        SLACK="gtk+2, glib2 (serie l); gcc, gcc-g++, make, pkg-config, gettext-tools (serie d)" ;;
    dogreader)
        NAME=DogReader; DESC="lector de PDF con formularios y comentarios"
        PC="gtk+-2.0 gio-2.0 poppler-glib"
        DEB="build-essential pkg-config gettext libgtk2.0-dev libpoppler-glib-dev"
        SLACK="gtk+2, glib2, poppler, poppler-data, shared-mime-info (serie l); xdg-utils (x); gcc, make, pkg-config, gettext-tools (d)"
        DEVEL=yes ;;
    batradio)
        NAME=BatRadio; DESC="radio por internet, al estilo Goodvibes"
        PC="gtk+-2.0 gstreamer-1.0 gstreamer-pbutils-1.0 libcurl json-glib-1.0"
        DEB="build-essential pkg-config gettext libgtk2.0-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev libcurl4-openssl-dev libjson-glib-dev iso-codes gstreamer1.0-plugins-base gstreamer1.0-plugins-good"
        DEB_OPT="gstreamer1.0-libav gstreamer1.0-plugins-bad"
        SLACK="gtk+2, glib2, gstreamer, gst-plugins-base, gst-plugins-good, glib-networking, json-glib, iso-codes (serie l); curl (n); xdg-utils (x); gcc, make, pkg-config, gettext-tools (d)"
        OPT="file:/usr/lib*/gstreamer-1.0/libgstlibav.so /usr/lib/*/gstreamer-1.0/libgstlibav.so:radios en AAC:gstreamer1.0-libav:gst-plugins-libav (serie l)
file:/usr/lib*/gstreamer-1.0/libgsthls.so /usr/lib/*/gstreamer-1.0/libgsthls.so:radios en HLS (.m3u8):gstreamer1.0-plugins-bad:gst-plugins-bad-free (serie l)"
        DEVEL=yes ;;
    *)  return 1 ;;
    esac
    return 0
}

# Para un programa sin datos en la tabla: los lee de su install.sh (sin
# ejecutarlo, solo las líneas VAR="...")
app_info_from_repo() {
    f=$SRC/$1/install.sh
    [ -n "$PC$DEB" ] && return 0
    [ -f "$f" ] || return 0
    PC=$(sed -n 's/^PC_DEPS="\([^"]*\)".*/\1/p' "$f" | head -n 1)
    DEB=$(sed -n 's/^DEB_PKGS="\([^"]*\)".*/\1/p' "$f" | head -n 1)
    SBO=$(sed -n 's/^SLACK_SBO="\([^"]*\)".*/\1/p' "$f" | head -n 1)
    [ -n "$SLACK" ] || SLACK="ver la sección Dependencias de su README"
}

is_app() { app_info "$1" >/dev/null 2>&1; }

in_list() {   # in_list PALABRA LISTA
    for w in $2; do [ "$w" = "$1" ] && return 0; done
    return 1
}

# ---- qué hay instalado -------------------------------------------------
STATE=$PREFIX/share/herd/installed

slack_pkg() {   # ¿hay un paquete de Slackware con ese nombre exacto? -> nombre completo
    for d in /var/lib/pkgtools/packages /var/log/packages; do
        [ -d "$d" ] || continue
        for f in "$d/$1"-*; do
            [ -e "$f" ] || continue
            n=${f##*/}
            [ "${n%-*-*-*}" = "$1" ] && { printf '%s\n' "$n"; return 0; }
        done
    done
    return 1
}

installed_where() {   # -> "paquete NOMBRE" | "make" | ""
    if [ $DISTRO = slackware ] && p=$(slack_pkg "$1"); then
        printf 'paquete %s\n' "$p"
    elif [ -x "$DESTDIR$PREFIX/bin/$1" ]; then
        printf 'make\n'
    fi
}

state_get() {   # versión y commit con que se instaló
    [ -f "$STATE" ] && sed -n "s/^$1 //p" "$STATE" | head -n 1
}

state_set() {   # state_set APP "versión commit fecha" | state_set APP ""
    [ $DRY = yes ] && return 0
    [ -n "$DESTDIR" ] && return 0
    tmp=$(mktemp "${TMPDIR:-/tmp}/herd-state.XXXXXX") || return 0
    [ -f "$STATE" ] && grep -v "^$1 " "$STATE" > "$tmp"
    [ -n "$2" ] && printf '%s %s\n' "$1" "$2" >> "$tmp"
    if need_root_for "$STATE"; then
        as_root sh -c "mkdir -p '$(dirname "$STATE")' && cat '$tmp' > '$STATE' && chmod 644 '$STATE'" >/dev/null
    else
        mkdir -p "$(dirname "$STATE")" && cat "$tmp" > "$STATE"
    fi
    rm -f "$tmp"
}

# ---- qué programas -----------------------------------------------------
for w in $WANTED $SKIP; do
    is_app "$w" || die "no conozco el programa «$w» (son: $ALL_APPS)"
done

choose_apps() {
    if [ -n "$WANTED" ]; then
        APPS=$WANTED
        return
    fi
    case "$ACTION" in
    update|uninstall)
        # los que están instalados
        APPS=
        for a in $ALL_APPS; do
            [ -n "$(installed_where "$a")" ] && APPS="$APPS $a"
        done
        [ -n "$APPS" ] || { say "No hay ningún programa de la manada instalado en $PREFIX."; exit 0; }
        return ;;
    check|download|list|menu)
        APPS=$ALL_APPS
        return ;;
    defaults)
        APPS=
        for a in $ALL_APPS; do
            [ -n "$(installed_where "$a")" ] && APPS="$APPS $a"
        done
        return ;;
    esac
    APPS=$ALL_APPS
    [ $YES = yes ] && return
    [ -t 0 ] || return
    say ""
    say "La manada:"
    i=1
    for a in $ALL_APPS; do
        app_info "$a"
        extra=
        in_list "$a" "$SKIP" && extra=" (salteado)"
        [ $DEVEL = yes ] && extra="$extra (en desarrollo)"
        w=$(installed_where "$a")
        [ -n "$w" ] && extra="$extra [instalado]"
        printf '  %d) %-12s %s%s\n' $i "$NAME" "$DESC" "$extra"
        i=$((i + 1))
    done
    printf '¿Cuáles instalo? Números o nombres separados por espacios (Enter = todos): '
    read -r ans || ans=
    [ -n "$ans" ] || return
    APPS=
    for w in $ans; do
        case "$w" in
            *[!0-9]*) is_app "$w" || die "no conozco «$w»"; APPS="$APPS $w" ;;
            *) j=1; found=
               for a in $ALL_APPS; do [ $j -eq "$w" ] && found=$a; j=$((j + 1)); done
               [ -n "$found" ] || die "no hay programa número $w"
               APPS="$APPS $found" ;;
        esac
    done
}

choose_apps
SEL=
for a in $APPS; do
    in_list "$a" "$SKIP" || in_list "$a" "$SEL" || SEL="$SEL $a"
done
APPS=$SEL

# ---- bajar el código ---------------------------------------------------
# Cada programa queda en $SRC/PROGRAMA: un clon de git (si hay git) o el
# tarball de GitHub descomprimido. Los tarballs se guardan en $SRC/tarballs
# y también se buscan en tarballs/ al lado de este script: copiando eso a
# otra máquina se instala sin conexión.

fetch_url() {   # fetch_url URL ARCHIVO
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL --retry 2 -o "$2" "$1"
    elif command -v wget >/dev/null 2>&1; then
        wget -q -O "$2" "$1"
    else
        return 1
    fi
}

find_tarball() {   # -> ruta de un tarball ya bajado de $1, si hay
    for d in "$SRC/tarballs" "$HERE/tarballs"; do
        for f in "$d/$1-main.tar.gz" "$d/$1.tar.gz" "$d/$1"-[0-9]*.tar.gz; do
            [ -f "$f" ] && { printf '%s\n' "$f"; return 0; }
        done
    done
    return 1
}

download_tarball() {   # baja el tarball de main a $SRC/tarballs
    t=$SRC/tarballs/$1-main.tar.gz
    run mkdir -p "$SRC/tarballs"
    [ $DRY = yes ] && { say "  \$ (bajar $GITHUB/$1/archive/refs/heads/main.tar.gz)"; return 0; }
    if fetch_url "$GITHUB/$1/archive/refs/heads/main.tar.gz" "$t.part"; then
        mv "$t.part" "$t"
        return 0
    fi
    rm -f "$t.part"
    return 1
}

unpack_tarball() {   # unpack_tarball APP TARBALL
    run rm -rf "$SRC/$1.new"
    run mkdir -p "$SRC/$1.new"
    run tar -xzf "$2" -C "$SRC/$1.new"
    [ $DRY = yes ] && return 0
    top=$(ls "$SRC/$1.new")
    [ "$(printf '%s\n' "$top" | wc -l)" -eq 1 ] && [ -d "$SRC/$1.new/$top" ] \
        || { rm -rf "$SRC/$1.new"; return 1; }
    rm -rf "${SRC:?}/$1"
    mv "$SRC/$1.new/$top" "$SRC/$1" && rm -rf "$SRC/$1.new"
    cksum < "$2" | cut -d' ' -f1 > "$SRC/$1/.herd-tarball"
}

src_rev() {   # identifica la versión del código: commit de git o cksum del tarball
    if [ -d "$SRC/$1/.git" ]; then
        git -C "$SRC/$1" rev-parse --short HEAD 2>/dev/null
    elif [ -f "$SRC/$1/.herd-tarball" ]; then
        printf 'tar-%s\n' "$(cat "$SRC/$1/.herd-tarball")"
    else
        printf 'local\n'
    fi
}

# fetch APP [fresh]: deja el código en $SRC/APP. Con «fresh», trae lo último.
fetch() {
    app=$1; fresh=${2:-}
    dir=$SRC/$app
    if [ -d "$dir/.git" ]; then
        # sin Makefile (un programa que recién empezaba): trae lo último
        [ -f "$dir/Makefile" ] || fresh=fresh
        if [ "$fresh" = fresh ] && [ $OFFLINE = no ]; then
            say "  $app: actualizando con git"
            if run git -C "$dir" fetch -q --depth 1 origin main; then
                run git -C "$dir" reset -q --hard FETCH_HEAD
            else
                warn "$app: no se pudo actualizar (¿sin conexión?); sigo con lo que hay"
            fi
        fi
        return 0
    fi
    if [ -f "$dir/Makefile" ] && [ "$fresh" != fresh ]; then
        return 0      # ya estaba bajado (de un tarball)
    fi
    # git, si hay
    if [ $OFFLINE = no ] && command -v git >/dev/null 2>&1; then
        say "  $app: clonando $GITHUB/$app"
        if [ $DRY = yes ]; then
            run git clone -q --depth 1 -b main "$GITHUB/$app.git" "$dir"
            return 0
        fi
        mkdir -p "$SRC"
        rm -rf "$dir.clone"
        if GIT_TERMINAL_PROMPT=0 git clone -q --depth 1 -b main "$GITHUB/$app.git" "$dir.clone" 2>/dev/null; then
            rm -rf "$dir"
            mv "$dir.clone" "$dir"
            return 0
        fi
        rm -rf "$dir.clone"
        say "  $app: git no pudo; pruebo con el tarball"
    fi
    # el tarball: lo bajo (si hay red) o uso uno que ya esté
    if [ $OFFLINE = no ] && { [ "$fresh" = fresh ] || ! find_tarball "$app" >/dev/null; }; then
        say "  $app: bajando el tarball"
        download_tarball "$app" || say "  $app: no se pudo bajar el tarball"
    fi
    if t=$(find_tarball "$app"); then
        say "  $app: usando $t"
        unpack_tarball "$app" "$t" && return 0
        warn "$app: $t no es un tarball válido"
    fi
    [ $DRY = yes ] && return 0
    [ -f "$dir/Makefile" ] && { warn "$app: uso el código que ya estaba en $dir"; return 0; }
    return 1
}

# ---- dependencias ------------------------------------------------------
deb_installed() {
    [ "$(dpkg-query -W -f='${Status}' "$1" 2>/dev/null)" = "install ok installed" ]
}

deb_available() {
    c=$(LC_ALL=C apt-cache policy "$1" 2>/dev/null | sed -n 's/^ *Candidate: *//p')
    [ -n "$c" ] && [ "$c" != "(none)" ]
}

opt_present() {   # opt_present tipo qué
    case "$1" in
        pc)   pkg-config --exists "$2" 2>/dev/null ;;
        cmd)  command -v "$2" >/dev/null 2>&1 ;;
        file) for f in $2; do [ -e "$f" ] && return 0; done; return 1 ;;
        *)    return 1 ;;
    esac
}

# check_app APP: llena MISS_PC, MISS_TOOLS, MISS_DEB, MISS_DEB_OPT,
# NA_DEB (no están en los repositorios), MISS_SBO y MISS_OPT
check_app() {
    app_info "$1"
    app_info_from_repo "$1"
    MISS_PC= MISS_TOOLS= MISS_DEB= MISS_DEB_OPT= NA_DEB= MISS_SBO= MISS_OPT=
    for t in make pkg-config $TOOLS; do
        command -v "$t" >/dev/null 2>&1 || MISS_TOOLS="$MISS_TOOLS $t"
    done
    command -v "${CC:-gcc}" >/dev/null 2>&1 || command -v cc >/dev/null 2>&1 \
        || MISS_TOOLS="$MISS_TOOLS gcc"
    if command -v pkg-config >/dev/null 2>&1; then
        for p in $PC; do
            pkg-config --exists "$p" 2>/dev/null || MISS_PC="$MISS_PC $p"
        done
    else
        MISS_PC=$PC
    fi
    if [ $DISTRO = debian ] && command -v dpkg-query >/dev/null 2>&1; then
        for p in $DEB; do
            deb_installed "$p" && continue
            if deb_available "$p"; then MISS_DEB="$MISS_DEB $p"; else NA_DEB="$NA_DEB $p"; fi
        done
        for p in $DEB_OPT; do
            deb_installed "$p" && continue
            if deb_available "$p"; then MISS_DEB_OPT="$MISS_DEB_OPT $p"; else NA_DEB="$NA_DEB $p"; fi
        done
    fi
    if [ $DISTRO = slackware ]; then
        for s in $SBO; do
            case "$s" in
                libstrophe) pkg-config --exists libstrophe 2>/dev/null || MISS_SBO="$MISS_SBO $s" ;;
                *) slack_pkg "$s" >/dev/null || MISS_SBO="$MISS_SBO $s" ;;
            esac
        done
    fi
    if [ -n "$OPT" ]; then
        old_ifs=$IFS
        IFS='
'
        for line in $OPT; do
            IFS=:
            # shellcheck disable=SC2086
            set -- $line
            IFS='
'
            opt_present "$1" "$2" || MISS_OPT="$MISS_OPT
$line"
        done
        IFS=$old_ifs
    fi
}

app_ready() { [ -z "$MISS_PC$MISS_TOOLS$MISS_DEB$MISS_SBO" ]; }

sbo_url() { printf 'https://slackbuilds.org/result/?search=%s&sv=15.0\n' "$1"; }

# Muestra el informe y junta en ALL_* lo que falta de todos
ALL_DEB= ALL_DEB_OPT= ALL_SBO= SBO_OPT_ALL= READY= NOT_READY=
report_deps() {
    hr "Dependencias ($DISTRO_NAME, $ARCH)"
    for a in $APPS; do
        app_info "$a"
        if [ ! -f "$SRC/$a/Makefile" ] && [ $DRY = no ] && [ -z "$PC" ]; then
            continue
        fi
        check_app "$a"
        if [ -z "$PC$DEB" ]; then
            say "  $NAME: sin datos de dependencias (mirá su README)"
            READY="$READY $a"
            continue
        fi
        if app_ready; then
            say "  $NAME: está todo"
            READY="$READY $a"
        else
            say "  $NAME: falta algo"
            NOT_READY="$NOT_READY $a"
            [ -n "$MISS_TOOLS" ] && say "      para compilar:$MISS_TOOLS"
            [ -n "$MISS_PC" ] && say "      bibliotecas (pkg-config):$MISS_PC"
            case $DISTRO in
            debian)
                [ -n "$MISS_DEB" ] && say "      paquetes:$MISS_DEB" ;;
            slackware)
                [ -n "$MISS_SBO" ] && say "      de SlackBuilds.org:$MISS_SBO"
                if [ -n "$MISS_PC$MISS_TOOLS" ]; then
                    say "      viene en la instalación completa de Slackware 15.0:"
                    say "        $SLACK"
                fi ;;
            esac
        fi
        if [ -n "$MISS_OPT" ]; then
            printf '%s\n' "$MISS_OPT" | while IFS=: read -r _t what why debp sbop; do
                [ -n "$what" ] || continue
                case $DISTRO in
                    debian)    how=$debp ;;
                    slackware) how=$sbop ;;
                    *)         how=$what ;;
                esac
                say "      opcional: $why (${how})"
            done
        fi
        [ -n "$NA_DEB" ] && say "      no están en tus repositorios (se saltean):$NA_DEB"
        for p in $MISS_DEB; do in_list "$p" "$ALL_DEB" || ALL_DEB="$ALL_DEB $p"; done
        for p in $MISS_DEB_OPT; do in_list "$p" "$ALL_DEB_OPT" || ALL_DEB_OPT="$ALL_DEB_OPT $p"; done
        for p in $MISS_SBO; do in_list "$p" "$ALL_SBO" || ALL_SBO="$ALL_SBO $p"; done
        if [ $DISTRO = slackware ] && [ -n "$MISS_OPT" ]; then
            for s in $(printf '%s\n' "$MISS_OPT" | sed -n 's/.*:\([^:]*\) (SBo)$/\1/p'); do
                in_list "$s" "$SBO_OPT_ALL" || SBO_OPT_ALL="$SBO_OPT_ALL $s"
            done
        fi
    done

    # cómo instalarlas
    case $DISTRO in
    debian)
        if [ -n "$ALL_DEB" ]; then
            say ""
            say "Para instalar lo que falta:"
            say "    sudo apt install$ALL_DEB"
            say "(o volvé a correr esto con --deps)"
        fi
        if [ -n "$ALL_DEB_OPT" ]; then
            say ""
            say "Opcionales:"
            say "    sudo apt install$ALL_DEB_OPT"
            say "(o con --deps-all)"
        fi ;;
    slackware)
        if [ -n "$ALL_SBO" ]; then
            say ""
            say "No vienen con Slackware 15.0 y hacen falta:$ALL_SBO"
            for s in $ALL_SBO; do say "    $(sbo_url "$s")"; done
            say "Con sbopkg:    sbopkg -i \"$(printf '%s' "$ALL_SBO" | sed 's/^ //')\""
            say "Con slpkg:     slpkg install$ALL_SBO"
            in_list libstrophe "$ALL_SBO" && say "o con --deps: compila libstrophe con el SlackBuild que trae RhinoChat."
        fi
        if [ -n "$SBO_OPT_ALL" ]; then
            say ""
            say "Opcionales, de SlackBuilds.org:$SBO_OPT_ALL"
            for s in $SBO_OPT_ALL; do say "    $(sbo_url "$s")"; done
            say "(compilalos antes que el programa: por ejemplo vte2 antes que CrowFiler,"
            say " para que la terminal quede integrada)"
        fi ;;
    *)
        [ -n "$NOT_READY" ] && say "Instalá con tu gestor de paquetes los equivalentes de lo que falta (con sus archivos de desarrollo)." ;;
    esac
}

install_deps() {
    case $DISTRO in
    debian)
        list=$ALL_DEB
        [ $DEPS = all ] && list="$list$ALL_DEB_OPT"
        [ -n "$list" ] || return 0
        hr "Instalando dependencias con apt"
        as_root env DEBIAN_FRONTEND=noninteractive apt-get update -q || return 1
        # shellcheck disable=SC2086
        as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-install-recommends $list ;;
    slackware)
        in_list libstrophe "$ALL_SBO" || return 0
        hr "Compilando libstrophe (SlackBuild de RhinoChat)"
        build_slack_dep libstrophe "$SRC/rhinochat/slackbuild/deps/libstrophe" ;;
    esac
}

# ---- compilar e instalar -----------------------------------------------
make_version() { sed -n 's/^VERSION *= *//p' "$SRC/$1/Makefile" 2>/dev/null | head -n 1; }

build_install() {   # build_install APP  (con make)
    app=$1
    app_info "$app"
    dir=$SRC/$app
    ver=$(make_version "$app")
    hr "$NAME ${ver:-?}: compilando (make -j$JOBS)"
    run make -C "$dir" -j"$JOBS" PREFIX="$PREFIX" || return 1
    [ "$ACTION" = build ] && return 0
    hr "$NAME: instalando en $DESTDIR$PREFIX"
    if [ -n "$DESTDIR" ]; then
        maybe_root "$DESTDIR" make -C "$dir" install PREFIX="$PREFIX" DESTDIR="$DESTDIR" || return 1
    else
        maybe_root "$PREFIX" make -C "$dir" install PREFIX="$PREFIX" || return 1
    fi
    state_set "$app" "${ver:-?} $(src_rev "$app") $(date +%Y-%m-%d)"
}

# ---- Slackware: paquetes .txz ------------------------------------------
SB=$HERE/slackbuild
OUTPUT=${OUTPUT:-/tmp}

build_slack_dep() {   # build_slack_dep NOMBRE CARPETA  (SlackBuild al estilo SBo)
    name=$1; dir=$2
    [ -f "$dir/$name.info" ] || die "no encuentro $dir/$name.info (¿bajaste RhinoChat?)"
    DOWNLOAD=$(sed -n 's/^DOWNLOAD="\(.*\)"/\1/p' "$dir/$name.info")
    MD5SUM=$(sed -n 's/^MD5SUM="\(.*\)"/\1/p' "$dir/$name.info")
    f=$dir/${DOWNLOAD##*/}
    if [ ! -f "$f" ]; then
        t=$(find_tarball "${DOWNLOAD##*/}" 2>/dev/null) || t=
        for d in "$SRC/tarballs" "$HERE/tarballs"; do
            [ -f "$d/${DOWNLOAD##*/}" ] && t=$d/${DOWNLOAD##*/}
        done
        if [ -n "$t" ]; then
            run cp "$t" "$f"
        elif [ $OFFLINE = yes ]; then
            die "falta ${DOWNLOAD##*/} (ponelo en $SRC/tarballs)"
        else
            run mkdir -p "$SRC/tarballs"
            say "  \$ (bajar $DOWNLOAD)"
            [ $DRY = yes ] || fetch_url "$DOWNLOAD" "$f" || die "no se pudo bajar $DOWNLOAD"
            [ $DRY = yes ] || cp "$f" "$SRC/tarballs/"
        fi
    fi
    if [ $DRY = no ]; then
        sum=$(md5sum "$f" | cut -d' ' -f1)
        [ "$sum" = "$MD5SUM" ] || { rm -f "$f"; die "md5 incorrecto en $f ($sum; se esperaba $MD5SUM)"; }
    fi
    as_root env PKGTYPE=txz OUTPUT="$OUTPUT" MAKEFLAGS=-j"$JOBS" sh "$dir/$name.SlackBuild" || return 1
    p=$(PKGTYPE=txz OUTPUT="$OUTPUT" PRINT_PACKAGE_NAME=1 sh "$dir/$name.SlackBuild")
    as_root /sbin/upgradepkg --install-new --reinstall "$OUTPUT/$p"
}

build_package() {   # build_package APP  (herd-app.SlackBuild + upgradepkg)
    app=$1
    app_info "$app"
    dir=$SRC/$app
    ver=$(make_version "$app")
    [ -n "$ver" ] || { warn "$NAME: no encuentro VERSION en su Makefile"; return 1; }
    hr "$NAME $ver: armando el paquete .txz"
    work=$(mktemp -d "${TMPDIR:-/tmp}/herd-src.XXXXXX") || return 1
    run mkdir -p "$work/$app-$ver"
    say "  \$ (copiar $dir a $work/$app-$ver, sin .git ni objetos)"
    if [ $DRY = no ]; then
        ( cd "$dir" && tar cf - --exclude=.git --exclude='*.o' --exclude=./build \
              --exclude=./locale --exclude="./$app" . ) \
            | ( cd "$work/$app-$ver" && tar xf - ) || return 1
    fi
    run tar -C "$work" -czf "$work/$app-$ver.tar.gz" "$app-$ver"
    as_root env PRGNAM="$app" VERSION="$ver" SRCTAR="$work/$app-$ver.tar.gz" \
        OUTPUT="$OUTPUT" MAKEJOBS="$JOBS" sh "$SB/herd-app.SlackBuild" || { rm -rf "$work"; return 1; }
    p=$(PRGNAM="$app" VERSION="$ver" PRINT_PACKAGE_NAME=1 sh "$SB/herd-app.SlackBuild")
    as_root /sbin/upgradepkg --install-new --reinstall "$OUTPUT/$p" || { rm -rf "$work"; return 1; }
    rm -rf "$work"
    state_set "$app" "$ver $(src_rev "$app") $(date +%Y-%m-%d)"
}

# ---- menú «Herd» -------------------------------------------------------
# XFCE y LXDE leen los .menu de applications-merged; WindowMaker, un menú
# en formato de lista (OPEN_PLMENU) que se arma acá o con wmmenugen.
# Cada menú lee NOMBRE-merged al lado suyo: applications.menu (el genérico),
# xfce-applications.menu (XFCE) y lxde-applications.menu (LXDE).
MERGE_DIRS="applications-merged xfce-applications-merged lxde-applications-merged"
menu_dirs() {
    case "$PREFIX" in
        "$HOME"/*) XDG_MENU_DIR=${XDG_CONFIG_HOME:-$HOME/.config}/menus ;;
        *)         XDG_MENU_DIR=/etc/xdg/menus ;;
    esac
    SHARE=$PREFIX/share
}

wm_menu() {   # el submenú de WindowMaker, con los programas instalados
    printf '("Herd",\n'
    first=yes
    for a in $ALL_APPS; do
        [ -n "$(installed_where "$a")" ] || [ -n "$1" ] || continue
        app_info "$a"
        [ $first = yes ] || printf ',\n'
        printf '  ("%s", EXEC, "%s")' "$NAME" "$a"
        first=no
    done
    printf '\n)\n'
}

install_menu() {
    menu_dirs
    hr "Menú: categoría «Herd»"
    for f in herd.directory herd.menu; do
        [ -f "$HERE/data/$f" ] || { warn "falta data/$f; no instalo el menú"; return 0; }
    done
    maybe_root "$DESTDIR$SHARE" install -Dm644 "$HERE/data/herd.directory" \
        "$DESTDIR$SHARE/desktop-directories/herd.directory"
    for m in $MERGE_DIRS; do
        maybe_root "$DESTDIR$XDG_MENU_DIR" install -Dm644 "$HERE/data/herd.menu" \
            "$DESTDIR$XDG_MENU_DIR/$m/herd.menu"
    done
    # WindowMaker
    if [ $DRY = yes ]; then
        say "  \$ (escribir $DESTDIR$SHARE/herd/wmaker-menu con los programas instalados)"
    else
        tmp=$(mktemp "${TMPDIR:-/tmp}/herd-wm.XXXXXX")
        wm_menu "" > "$tmp"
        maybe_root "$DESTDIR$SHARE" install -Dm644 "$tmp" "$DESTDIR$SHARE/herd/wmaker-menu"
        rm -f "$tmp"
    fi
    say ""
    say "En XFCE y LXDE aparece sola (si no, cerrá y volvé a abrir la sesión)."
    say "En WindowMaker: WPrefs → Menú → agregar «Generated PL Menu» con el comando"
    say "    cat $SHARE/herd/wmaker-menu"
    command -v wmmenugen >/dev/null 2>&1 && \
        say "(o «wmmenugen -parser:xdg $SHARE/applications», que arma todo el menú)"
}

uninstall_menu() {
    menu_dirs
    for a in $ALL_APPS; do
        [ -n "$(installed_where "$a")" ] && return 0     # quedan programas
    done
    if [ $DISTRO = slackware ] && slack_pkg herd >/dev/null; then
        hr "Menú: quitando el paquete herd"
        as_root /sbin/removepkg herd
        f=/usr/share/herd/installed
        [ -f "$f" ] && [ ! -s "$f" ] && as_root rm -f "$f"
        [ -d /usr/share/herd ] && as_root rmdir /usr/share/herd 2>/dev/null
        return 0
    fi
    hr "Menú: quitando la categoría «Herd»"
    for f in "$SHARE/desktop-directories/herd.directory" "$SHARE/herd/wmaker-menu"; do
        [ -e "$f" ] && maybe_root "$f" rm -f "$f"
    done
    for m in $MERGE_DIRS; do
        f=$XDG_MENU_DIR/$m/herd.menu
        [ -e "$f" ] && maybe_root "$f" rm -f "$f"
    done
    [ -f "$STATE" ] && [ ! -s "$STATE" ] && maybe_root "$STATE" rm -f "$STATE"
    [ -d "$SHARE/herd" ] && maybe_root "$SHARE/herd" rmdir "$SHARE/herd" 2>/dev/null
    return 0
}

# ---- programas predeterminados ----------------------------------------
# Cada programa queda como predeterminado para los tipos de archivo que
# declara en su lanzador (MimeType=): imágenes LynxView, texto OwlEdit,
# carpetas CrowFiler, .eml PelicanMail, PDF DogReader, listas de radios
# (.m3u, .pls) BatRadio. Se escribe en
# mimeapps.list (el estándar de freedesktop: lo leen xdg-open, XFCE, LXDE y
# los diálogos «Abrir con»). En XFCE, además, CrowFiler queda como
# administrador de archivos de «Aplicaciones preferidas» (helpers.rc).
# Lo que había antes se anota, y defaults --undo lo vuelve a poner.

desktop_file() {   # el .desktop instalado de un programa
    for d in "$DESTDIR$PREFIX/share/applications" /usr/share/applications /usr/local/share/applications \
             "${XDG_DATA_HOME:-$HOME/.local/share}/applications"; do
        [ -f "$d/$1.desktop" ] && { printf '%s\n' "$d/$1.desktop"; return 0; }
    done
    return 1
}

# mimeapps_edit ARCHIVO PARES ANTES: deja en [Default Applications] los
# pares «tipo valor» de PARES (valor vacío = sacar la línea) y anota en
# ANTES lo que había («tipo<TAB>valor»). El resultado sale por stdout.
mimeapps_edit() {
    { [ -f "$1" ] && cat "$1"; } | awk -v pairs="$2" -v prevout="$3" '
    BEGIN { while ((getline l < pairs) > 0) { split(l, a, " "); want[a[1]] = a[2]; order[++n] = a[1] }
            printf "" > prevout }
    function flush(   i, m) {
        for (i = 1; i <= n; i++) { m = order[i]; if (want[m] != "") print m "=" want[m] }
        done = 1
    }
    /^\[/ { if (insec && !done) flush()
            insec = ($0 == "[Default Applications]"); if (insec) seen = 1
            print; next }
    insec && /=/ { k = $0; sub(/=.*/, "", k)
                   if (k in want) { v = $0; sub(/^[^=]*=/, "", v); print k "\t" v > prevout; next } }
    { print }
    END { if (insec && !done) flush()
          else if (!seen) { if (NR) print ""; print "[Default Applications]"; flush() } }'
}

def_paths() {
    if [ $DEF_SYSTEM = yes ]; then
        MIMEAPPS=/etc/xdg/mimeapps.list
        DEF_RECORD=/etc/xdg/herd-defaults
    else
        MIMEAPPS=${XDG_CONFIG_HOME:-$HOME/.config}/mimeapps.list
        DEF_RECORD=${XDG_CONFIG_HOME:-$HOME/.config}/herd/defaults
    fi
    HELPERS_RC=${XDG_CONFIG_HOME:-$HOME/.config}/xfce4/helpers.rc
    HELPER_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/xfce4/helpers
}

put_file() {   # put_file ORIGEN DESTINO (con root si hace falta)
    if need_root_for "$2"; then
        as_root sh -c "mkdir -p '$(dirname "$2")' && cat '$1' > '$2' && chmod 644 '$2'" >/dev/null
    else
        run mkdir -p "$(dirname "$2")"
        [ $DRY = yes ] || cat "$1" > "$2"
    fi
}

drop_file() {
    [ -e "$1" ] || return 0
    if need_root_for "$1"; then as_root rm -f "$1"; else run rm -f "$1"; fi
}

# ¿está XFCE? (para el administrador de archivos de «Aplicaciones preferidas»)
have_xfce() {
    command -v exo-open >/dev/null 2>&1 || command -v xfce4-session >/dev/null 2>&1
}

xfce_helper() {
    printf '%s\n' '[Desktop Entry]' 'NoDisplay=true' 'Version=1.0' 'Encoding=UTF-8' \
        'Type=X-XFCE-Helper' 'X-XFCE-Category=FileManager' 'X-XFCE-Commands=crowfiler' \
        'X-XFCE-CommandsWithParameter=crowfiler "%s"' 'Icon=crowfiler' 'Name=CrowFiler'
}

set_defaults() {   # set_defaults PROGRAMA...
    def_paths
    if [ "$(id -u)" -eq 0 ] && [ $DEF_SYSTEM = no ] && [ -n "${SUDO_USER:-}" ]; then
        warn "estás como root (sudo): los predeterminados quedarían para root. Corré"
        warn "«sh herd-install.sh defaults» con tu usuario, o usá --system para todos."
        return 1
    fi
    if [ $DEF_SYSTEM = yes ]; then
        hr "Programas predeterminados, para todos los usuarios ($MIMEAPPS)"
    else
        hr "Programas predeterminados ($MIMEAPPS)"
    fi
    tmp=$(mktemp -d "${TMPDIR:-/tmp}/herd-def.XXXXXX") || return 1
    : > "$tmp/pairs"
    if [ -f "$DEF_RECORD" ]; then cat "$DEF_RECORD" > "$tmp/record"; else : > "$tmp/record"; fi
    for a in "$@"; do
        app_info "$a"
        f=$(desktop_file "$a") || { say "  $NAME: no está instalado"; continue; }
        types=$(sed -n 's/^MimeType=//p' "$f" | head -n 1 | tr ';' ' ')
        if [ -z "$types" ]; then
            say "  $NAME: no abre tipos de archivo, no hay nada que cambiar"
            continue
        fi
        n=0
        for t in $types; do printf '%s %s.desktop\n' "$t" "$a" >> "$tmp/pairs"; n=$((n + 1)); done
        case "$a" in
            lynxview)    what="imágenes" ;;
            owledit)     what="texto y código" ;;
            crowfiler)   what="carpetas" ;;
            pelicanmail) what="correos guardados (.eml)" ;;
            dogreader)   what="PDF" ;;
            batradio)    what="listas de radios (.m3u, .pls, .xspf)" ;;
            *)           what="sus archivos" ;;
        esac
        if [ $n -eq 1 ]; then say "  $NAME: $what"; else say "  $NAME: $what ($n tipos)"; fi
    done
    if [ -s "$tmp/pairs" ]; then
        mimeapps_edit "$MIMEAPPS" "$tmp/pairs" "$tmp/prev" > "$tmp/new"
        # se anota lo que había, solo la primera vez que se cambia cada tipo
        while IFS='	' read -r t v; do
            grep -q "^mime	$t	" "$tmp/record" || printf 'mime\t%s\t%s\n' "$t" "$v" >> "$tmp/record"
        done < "$tmp/prev"
        while read -r t _d; do
            grep -q "^mime	$t	" "$tmp/record" || printf 'mime\t%s\t\n' "$t" >> "$tmp/record"
        done < "$tmp/pairs"
        say "  \$ (escribir $MIMEAPPS; lo de antes queda anotado en $DEF_RECORD)"
        put_file "$tmp/new" "$MIMEAPPS"
    fi
    # XFCE: CrowFiler como administrador de archivos
    if in_list crowfiler "$*" && desktop_file crowfiler >/dev/null && have_xfce && [ $DEF_SYSTEM = no ]; then
        say "  XFCE: CrowFiler como administrador de archivos («Aplicaciones preferidas»)"
        xfce_helper > "$tmp/helper"
        put_file "$tmp/helper" "$HELPER_DIR/crowfiler.desktop"
        prev=$(sed -n 's/^FileManager=//p' "$HELPERS_RC" 2>/dev/null | head -n 1)
        grep -q '^xfce	FileManager	' "$tmp/record" || printf 'xfce\tFileManager\t%s\n' "$prev" >> "$tmp/record"
        { [ -f "$HELPERS_RC" ] && grep -v '^FileManager=' "$HELPERS_RC"; echo "FileManager=crowfiler"; } > "$tmp/helpers"
        put_file "$tmp/helpers" "$HELPERS_RC"
    fi
    [ -s "$tmp/record" ] && put_file "$tmp/record" "$DEF_RECORD"
    rm -rf "$tmp"
    [ $DEF_SYSTEM = yes ] && say "  (lo que cada usuario elija en su ~/.config/mimeapps.list tiene prioridad)"
    say "  Para volver a como estaba:  sh herd-install.sh defaults --undo"
    return 0
}

undo_defaults() {   # undo_defaults [PROGRAMA...]  (sin programas: todos)
    def_paths
    [ -f "$DEF_RECORD" ] || { say "No hay predeterminados de Herd para deshacer ($DEF_RECORD)."; return 0; }
    hr "Volviendo a los programas predeterminados de antes"
    tmp=$(mktemp -d "${TMPDIR:-/tmp}/herd-def.XXXXXX") || return 1
    : > "$tmp/pairs"; : > "$tmp/keep"
    { [ -f "$MIMEAPPS" ] && cat "$MIMEAPPS"; } \
        | awk '/^\[/ { s = ($0 == "[Default Applications]"); next } s && /=/ { print }' > "$tmp/cur"
    while IFS='	' read -r kind key prev; do
        case "$kind" in
        mime)
            now=$(awk -v k="$key" 'index($0, k "=") == 1 { print substr($0, length(k) + 2); exit }' "$tmp/cur")
            app=${now%%.desktop*}
            if [ $# -gt 0 ] && ! in_list "$app" "$*"; then
                printf '%s\t%s\t%s\n' "$kind" "$key" "$prev" >> "$tmp/keep"; continue
            fi
            # solo si sigue siendo uno de la manada (si después elegiste otro, se respeta)
            is_app "$app" && printf '%s %s\n' "$key" "$prev" >> "$tmp/pairs" ;;
        xfce)
            if [ $# -gt 0 ] && ! in_list crowfiler "$*"; then
                printf '%s\t%s\t%s\n' "$kind" "$key" "$prev" >> "$tmp/keep"; continue
            fi
            if [ "$(sed -n 's/^FileManager=//p' "$HELPERS_RC" 2>/dev/null)" = crowfiler ]; then
                { grep -v '^FileManager=' "$HELPERS_RC"; [ -n "$prev" ] && echo "FileManager=$prev"; } > "$tmp/helpers"
                say "  XFCE: administrador de archivos ${prev:-el de siempre}"
                put_file "$tmp/helpers" "$HELPERS_RC"
            fi
            drop_file "$HELPER_DIR/crowfiler.desktop" ;;
        esac
    done < "$DEF_RECORD"
    if [ -s "$tmp/pairs" ]; then
        n=$(wc -l < "$tmp/pairs" | tr -d ' ')
        if [ "$n" -eq 1 ]; then w="tipo de archivo vuelve"; else w="tipos de archivo vuelven"; fi
        say "  $n $w a lo de antes, en $MIMEAPPS"
        mimeapps_edit "$MIMEAPPS" "$tmp/pairs" "$tmp/prev" > "$tmp/new"
        put_file "$tmp/new" "$MIMEAPPS"
    fi
    if [ -s "$tmp/keep" ]; then
        put_file "$tmp/keep" "$DEF_RECORD"
    else
        drop_file "$DEF_RECORD"
        [ $DEF_SYSTEM = no ] && [ $DRY = no ] && rmdir "$(dirname "$DEF_RECORD")" 2>/dev/null
    fi
    rm -rf "$tmp"
}

# ---- las acciones ------------------------------------------------------
say "Herd Desktop Suite $HERD_VERSION - $DISTRO_NAME ($ARCH, $BITS bits)"
[ $DRY = yes ] && say "(--dry-run: solo muestro lo que haría)"

FAILED= DONE= SKIPPED= BUILT=

do_list() {
    say ""
    say "Instalados (con make install, en $PREFIX; o como paquete):"
    for a in $ALL_APPS; do
        app_info "$a"
        w=$(installed_where "$a")
        st=$(state_get "$a")
        if [ -n "$w" ]; then
            case "$w" in paquete*) how=$w ;; *) how="make install${st:+, }$st" ;; esac
            printf '  %-12s %s\n' "$NAME" "sí ($how)"
        else
            dev=; [ $DEVEL = yes ] && dev=" (en desarrollo)"
            printf '  %-12s %s\n' "$NAME" "no$dev"
        fi
    done
    say ""
    say "Código bajado en $SRC"
}

# para bajar hace falta git, curl o wget (con --deps en Debian/Ubuntu, se instala git)
need_downloader() {
    [ $OFFLINE = yes ] && return 0
    command -v git >/dev/null 2>&1 && return 0
    command -v curl >/dev/null 2>&1 && return 0
    command -v wget >/dev/null 2>&1 && return 0
    if [ $DISTRO = debian ] && [ $DEPS != no ]; then
        hr "Instalando git para bajar el código"
        as_root env DEBIAN_FRONTEND=noninteractive apt-get update -q &&
            as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-install-recommends git ca-certificates &&
            return 0
    fi
    [ $DRY = yes ] && return 0
    say ""
    say "Para bajar el código hace falta git, curl o wget:"
    case $DISTRO in
        debian)    say "    sudo apt install git     (o volvé a correr esto con --deps)" ;;
        slackware) say "    git, curl y wget vienen en la serie d y n de Slackware" ;;
    esac
    say "o, sin conexión, los tarballs en $SRC/tarballs (ver la acción download)."
    say "Sigo solo con lo que ya está bajado."
    OFFLINE=yes
}

fetch_all() {   # fetch_all [fresh]
    need_downloader
    hr "Código ($SRC)"
    OK=
    for a in $APPS; do
        app_info "$a"
        if fetch "$a" "$1"; then
            if { [ $DRY = no ] || [ -d "$SRC/$a" ]; } && [ ! -f "$SRC/$a/Makefile" ]; then
                if [ $DEVEL = yes ]; then
                    say "  $NAME todavía no tiene código para compilar (no hay Makefile en main): lo salteo"
                    SKIPPED="$SKIPPED $a"
                else
                    warn "$NAME: no hay Makefile en $SRC/$a"
                    FAILED="$FAILED $a"
                fi
                continue
            fi
            OK="$OK $a"
        elif [ $DEVEL = yes ]; then
            say "  $NAME todavía no está publicado (o no se pudo bajar): lo salteo"
            SKIPPED="$SKIPPED $a"
        else
            warn "$NAME: no se pudo bajar"
            FAILED="$FAILED $a"
        fi
    done
    APPS=$OK
}

build_all() {
    for a in $APPS; do
        app_info "$a"
        if [ $PACKAGE = yes ]; then build_package "$a"; else build_install "$a"; fi
        rc=$?
        if [ $rc -eq 0 ]; then
            DONE="$DONE $a"; BUILT="$BUILT $a"
        elif [ $DEVEL = yes ]; then
            warn "$NAME está en desarrollo y no compiló: lo salteo"
            SKIPPED="$SKIPPED $a"
        else
            warn "$NAME no se pudo compilar o instalar"
            FAILED="$FAILED $a"
        fi
    done
}

names() { for a in $1; do app_info "$a"; printf ' %s' "$NAME"; done; }

summary() {
    hr "Resumen"
    if [ $DRY = yes ]; then
        [ -n "$DONE" ] && say "  Haría:$(names "$DONE")   (--dry-run: no cambié nada)"
    else
        [ -n "$DONE" ] && say "  Listo:$(names "$DONE")"
    fi
    [ -n "$SKIPPED" ] && say "  Salteados:$(names "$SKIPPED")"
    [ -n "$FAILED" ] && say "  Con problemas:$(names "$FAILED")"
    [ -z "$FAILED" ]
}

case "$ACTION" in
list)
    do_list
    exit 0 ;;

download)
    hr "Bajando tarballs a $SRC/tarballs (para instalar sin conexión)"
    [ $OFFLINE = yes ] && die "download necesita conexión"
    for a in $APPS; do
        app_info "$a"
        if download_tarball "$a"; then
            say "  $NAME: listo"
        elif command -v git >/dev/null 2>&1 && fetch "$a" fresh && [ -d "$SRC/$a/.git" ]; then
            # sin curl ni wget (o sin acceso a los tarballs): lo arma desde el clon
            run sh -c "git -C '$SRC/$a' archive --format=tar --prefix='$a-main/' HEAD | gzip -9 > '$SRC/tarballs/$a-main.tar.gz'" \
                && say "  $NAME: listo (armado con git archive)" \
                || { warn "$NAME: no se pudo armar el tarball"; FAILED="$FAILED $a"; }
        elif [ $DEVEL = yes ]; then
            say "  $NAME todavía no está publicado: lo salteo"
        else
            warn "$NAME: no se pudo bajar"; FAILED="$FAILED $a"
        fi
    done
    if in_list rhinochat "$APPS"; then
        say "  libstrophe (para el paquete de RhinoChat en Slackware):"
        if [ $DRY = no ] && fetch rhinochat && \
           u=$(sed -n 's/^DOWNLOAD="\(.*\)"/\1/p' "$SRC/rhinochat/slackbuild/deps/libstrophe/libstrophe.info" 2>/dev/null) && [ -n "$u" ]; then
            if fetch_url "$u" "$SRC/tarballs/${u##*/}"; then
                say "    ${u##*/}"
            else
                rm -f "$SRC/tarballs/${u##*/}"
                say "    no se pudo bajar $u (hace falta curl o wget; solo se usa en Slackware)"
            fi
        fi
    fi
    say ""
    say "Copiá $SRC/tarballs a la carpeta tarballs/ al lado de herd-install.sh (o usá"
    say "--src) en la otra máquina, y corré:  sh herd-install.sh --offline"
    [ -z "$FAILED" ] ;
    exit $? ;;

menu)
    install_menu
    exit 0 ;;

defaults)
    if [ $DEF_UNDO = yes ]; then
        # shellcheck disable=SC2086
        undo_defaults $WANTED
    else
        [ -n "$APPS" ] || { say "No hay ningún programa de la manada instalado."; exit 0; }
        # shellcheck disable=SC2086
        set_defaults $APPS
    fi
    exit $? ;;

check)
    fetch_all
    report_deps
    [ -z "$NOT_READY" ]
    exit $? ;;

uninstall)
    hr "Desinstalando de $PREFIX:$(names "$APPS")"
    if [ $YES = no ] && [ -t 0 ] && [ $DRY = no ]; then
        ask_yes "¿Sigo?" || exit 1
    fi
    for a in $APPS; do
        app_info "$a"
        w=$(installed_where "$a")
        case "$w" in
        paquete*)
            if as_root /sbin/removepkg "$a"; then
                DONE="$DONE $a"
                keep_state=$STATE; STATE=/usr/share/herd/installed
                state_set "$a" ""; STATE=$keep_state
            else
                FAILED="$FAILED $a"
            fi ;;
        make)
            if [ ! -f "$SRC/$a/Makefile" ]; then
                say "  $NAME: no está el código en $SRC; lo bajo para el make uninstall"
                fetch "$a" || { FAILED="$FAILED $a"; continue; }
            fi
            if maybe_root "$PREFIX" make -C "$SRC/$a" uninstall PREFIX="$PREFIX"; then
                DONE="$DONE $a"; state_set "$a" ""
            else
                FAILED="$FAILED $a"
            fi ;;
        *)
            say "  $NAME no está instalado en $PREFIX" ;;
        esac
    done
    [ $DRY = no ] && uninstall_menu
    # si eran predeterminados, vuelve a los de antes (si no, XFCE se quedaría
    # sin administrador de archivos, por ejemplo)
    def_paths
    if [ -n "$DONE" ] && [ -f "$DEF_RECORD" ] && [ $DRY = no ]; then
        # shellcheck disable=SC2086
        undo_defaults $DONE
    fi
    say ""
    say "Tu configuración (~/.config/PROGRAMA y compañía) no se toca: cada programa"
    say "tiene ./uninstall.sh --purge en su código para borrarla."
    summary
    exit $? ;;

install|build|update)
    [ "$ACTION" = build ] && PACKAGE=no && MENU=no
    if [ "$ACTION" = update ] && [ $DISTRO = slackware ] && [ $PACKAGE = no ]; then
        for a in $APPS; do
            case "$(installed_where "$a")" in
            paquete*)
                say ""
                say "Están instalados como paquetes: los actualizo como paquetes (--package)."
                PACKAGE=yes; PREFIX=/usr; STATE=$PREFIX/share/herd/installed
                break ;;
            esac
        done
    fi
    if [ "$ACTION" = update ]; then
        hr "Actualizando:$(names "$APPS")"
        # se acuerda de cómo estaba antes de traer lo nuevo
        for a in $APPS; do
            eval "OLD_$a=\$(src_rev $a 2>/dev/null)"
        done
        fetch_all fresh
        if [ $FORCE = no ]; then
            keep=
            for a in $APPS; do
                app_info "$a"
                eval "old=\$OLD_$a"
                st=$(state_get "$a")
                now=$(src_rev "$a")
                case " $st " in
                    *" $now "*) say "  $NAME: ya está en la última versión ($now)"; DONE="$DONE $a" ;;
                    *) keep="$keep $a" ;;
                esac
            done
            APPS=$keep
        fi
    else
        if [ "$ACTION" = build ]; then
            hr "Compilando:$(names "$APPS")"
        else
            hr "Instalando en $DESTDIR$PREFIX:$(names "$APPS")"
        fi
        fetch_all
    fi
    if [ -n "$APPS" ]; then
        report_deps
        if [ -n "$NOT_READY" ] && [ $DEPS != no ]; then
            install_deps || warn "no se pudieron instalar todas las dependencias"
            READY= NOT_READY= ALL_DEB= ALL_DEB_OPT= ALL_SBO= SBO_OPT_ALL=
            report_deps
        fi
        if [ -n "$NOT_READY" ] && [ $DRY = no ]; then
            say ""
            if [ -z "$READY" ]; then
                say "No hay ningún programa con todas sus dependencias: instalalas y volvé a correr esto."
                exit 1
            fi
            ask_yes "¿Sigo con los que tienen todo ($(names "$READY") )?" || exit 1
            for a in $NOT_READY; do
                app_info "$a"
                if [ $DEVEL = yes ]; then SKIPPED="$SKIPPED $a"; else FAILED="$FAILED $a"; fi
            done
            APPS=$READY
        fi
        build_all
    fi
    if [ $MENU = yes ] && [ -n "$BUILT" ]; then
        if [ $PACKAGE = yes ]; then
            hr "Menú «Herd»: paquete herd"
            as_root env OUTPUT="$OUTPUT" sh "$SB/herd.SlackBuild" \
                && as_root /sbin/upgradepkg --install-new --reinstall \
                     "$OUTPUT/$(PRINT_PACKAGE_NAME=1 sh "$SB/herd.SlackBuild")"
        else
            install_menu
        fi
    fi
    if [ $PACKAGE = yes ] && [ -n "$BUILT" ]; then
        say ""
        say "Los paquetes quedaron en $OUTPUT; se quitan con removepkg (o con «uninstall»)."
    fi
    if [ "$ACTION" = install ] && [ -n "$BUILT" ] && [ -z "$DESTDIR" ]; then
        if [ $DEFAULTS = ask ] && [ $YES = no ] && [ -t 0 ] && [ $DRY = no ]; then
            say ""
            say "¿Los dejo como programas predeterminados (imágenes con LynxView, texto"
            printf 'con OwlEdit, carpetas con CrowFiler...)? Se puede deshacer. [s/N] '
            read -r ans || ans=
            case "$ans" in s|S|si|sí|y|Y|yes) DEFAULTS=yes ;; esac
        fi
        if [ $DEFAULTS = yes ]; then
            # shellcheck disable=SC2086
            set_defaults $BUILT
        elif [ $DEFAULTS = ask ]; then
            say ""
            say "Para dejarlos como programas predeterminados:  sh herd-install.sh defaults"
        fi
    fi
    summary
    exit $? ;;
esac
