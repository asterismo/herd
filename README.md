# Herd Desktop Suite

*La manada entera, con un solo comando.* — *Eight small, fast, old-school
GTK2 apps in C, with one installer.*

Herd junta a los ocho programas de la familia: chicos, rápidos, escritos
en C con GTK+ 2 y con el mismo aspecto de siempre (íconos al estilo
GNUstep / WindowMaker, cada uno con su animal). Andan bien en máquinas
viejas, con poca memoria, y en Slackware 15.0 de 32 bits.

Este repo no tiene código de los programas: trae el instalador que los
baja de GitHub, revisa las dependencias, los compila de a uno y los
instala. También sabe actualizarlos y desinstalarlos, armar paquetes de
Slackware y juntarlos en una categoría **Herd** del menú.

## La familia

| Logo | Ícono | Programa | Para qué |
|---|---|---|---|
| <img src="https://raw.githubusercontent.com/asterismo/lynxview/main/data/icons/hicolor/48x48/apps/lynxview-logo.png" width="48" alt=""> | <img src="https://raw.githubusercontent.com/asterismo/lynxview/main/data/icons/hicolor/32x32/apps/lynxview.png" width="32" alt=""> | [**LynxView**](https://github.com/asterismo/lynxview) | visor de imágenes al estilo IrfanView: una imagen por ventana, rotar, recortar, niveles, y un atajo de teclado para cada cosa |
| <img src="https://raw.githubusercontent.com/asterismo/rhinochat/main/data/icons/rhinochat-logo-48.png" width="48" alt=""> | <img src="https://raw.githubusercontent.com/asterismo/rhinochat/main/data/icons/rhinochat-32.png" width="32" alt=""> | [**RhinoChat**](https://github.com/asterismo/rhinochat) | mensajería XMPP (Jabber) con cifrado OMEMO, al estilo Pidgin |
| <img src="https://raw.githubusercontent.com/asterismo/pelicanmail/main/data/icons/hicolor/48x48/apps/pelicanmail-logo.png" width="48" alt=""> | <img src="https://raw.githubusercontent.com/asterismo/pelicanmail/main/data/icons/hicolor/32x32/apps/pelicanmail.png" width="32" alt=""> | [**PelicanMail**](https://github.com/asterismo/pelicanmail) | correo (IMAP y SMTP) al estilo Sylpheed, con OpenPGP |
| <img src="https://raw.githubusercontent.com/asterismo/otternews/main/data/icons/hicolor/48x48/apps/otternews-logo.png" width="48" alt=""> | <img src="https://raw.githubusercontent.com/asterismo/otternews/main/data/icons/hicolor/32x32/apps/otternews.png" width="32" alt=""> | [**OtterNews**](https://github.com/asterismo/otternews) | grupos de noticias (Usenet/NNTP) y canales RSS, leídos como un foro |
| <img src="https://raw.githubusercontent.com/asterismo/crowfiler/main/data/icons/hicolor/48x48/apps/crowfiler-logo.png" width="48" alt=""> | <img src="https://raw.githubusercontent.com/asterismo/crowfiler/main/data/icons/hicolor/32x32/apps/crowfiler.png" width="32" alt=""> | [**CrowFiler**](https://github.com/asterismo/crowfiler) | administrador de archivos a medio camino entre ROX-Filer y PCManFM, con terminal abajo |
| <img src="https://raw.githubusercontent.com/asterismo/owledit/main/data/icons/hicolor/48x48/apps/owledit-logo.png" width="48" alt=""> | <img src="https://raw.githubusercontent.com/asterismo/owledit/main/data/icons/hicolor/32x32/apps/owledit.png" width="32" alt=""> | [**OwlEdit**](https://github.com/asterismo/owledit) | editor de texto al estilo Geany, con resaltado y edición en varias columnas |
| <img src="https://raw.githubusercontent.com/asterismo/dogreader/main/data/icons/hicolor/48x48/apps/dogreader-logo.png" width="48" alt=""> | <img src="https://raw.githubusercontent.com/asterismo/dogreader/main/data/icons/hicolor/32x32/apps/dogreader.png" width="32" alt=""> | [**DogReader**](https://github.com/asterismo/dogreader) | lector de PDF con formularios y comentarios (*en desarrollo*) |
| <img src="https://raw.githubusercontent.com/asterismo/batradio/main/data/icons/hicolor/48x48/apps/batradio-logo.png" width="48" alt=""> | <img src="https://raw.githubusercontent.com/asterismo/batradio/main/data/icons/hicolor/32x32/apps/batradio.png" width="32" alt=""> | [**BatRadio**](https://github.com/asterismo/batradio) | radio por internet al estilo Goodvibes: lista de radios, el tema que suena, reconexión sola (*en desarrollo*) |

Todos se compilan e instalan igual (`make`, `make install`,
`make uninstall`), así que el instalador los trata a todos igual.
DogReader y BatRadio todavía están en desarrollo. DogReader (versión
0.1.0) abre, muestra y tiene marcadores; los formularios y los comentarios
vienen después. BatRadio (versión 0.1.0) ya escucha radios de una lista,
con el tema que suena y reconexión automática; el buscador de Radio
Browser, el ecualizador, grabar y la bandeja vienen después. Se instalan
con los demás, pero si en algún momento su `main` no compila, el
instalador los saltea y sigue con el resto.

## Instalar todo con un comando

```sh
git clone https://github.com/asterismo/herd
cd herd
sh herd-install.sh --deps
```

Eso es todo. El instalador:

1. detecta el sistema (Slackware 15.0 de 32 o 64 bits, o Debian/Ubuntu);
2. baja los ocho programas a `~/.cache/herd` (con `git clone`, o el
   tarball de GitHub si no hay git);
3. muestra qué dependencias faltan para cada uno y el comando para
   instalarlas; con `--deps` las instala solo (con `apt` en
   Debian/Ubuntu; en Slackware, libstrophe con su SlackBuild);
4. compila los programas **de a uno**, con `make -j1`, para que no se
   quede sin memoria en una máquina vieja;
5. los instala en `/usr/local` (pide la contraseña de root, con `sudo` o
   `su`, solo para ese paso) y arma la categoría **Herd** del menú.

Si no lo corrés con `-y`, primero te muestra la lista y te pregunta cuáles
querés (Enter = todos). Sin git, también se puede bajar así:

```sh
wget https://github.com/asterismo/herd/archive/refs/heads/main.tar.gz -O herd.tar.gz
tar xzf herd.tar.gz && cd herd-main && sh herd-install.sh --deps
```

Con `make` es lo mismo, como en cada programa de la familia:

```sh
make                 # baja y compila los ocho (sin instalar)
sudo make install    # compila e instala; PREFIX=/usr/local por defecto
sudo make uninstall  # desinstala solo los programas
```

Con `make`, el código queda en `apps/`, adentro de esta carpeta (así
`make` y `sudo make install` usan el mismo); con `herd-install.sh`, en
`~/.cache/herd`.

## Instalar uno solo (o algunos)

Se nombran al final:

```sh
sh herd-install.sh owledit                 # solo OwlEdit
sh herd-install.sh crowfiler lynxview      # dos
sh herd-install.sh --skip rhinochat        # todos menos RhinoChat
make install APPS="owledit crowfiler"      # lo mismo, con make
```

O, a mano, desde el código de cada programa: `make && sudo make install`
(cada README explica sus dependencias y trae su propio `install.sh`).

## Todas las opciones

```sh
sh herd-install.sh [ACCIÓN] [OPCIONES] [PROGRAMA...]
```

| Acción | Qué hace |
|---|---|
| `install` | (la de siempre) baja, compila e instala |
| `build` | baja y compila, sin instalar |
| `update` | trae la última versión de los que ya están instalados y reinstala los que cambiaron |
| `uninstall` | desinstala **solo los programas** (y la categoría del menú) |
| `check` | solo muestra qué dependencias faltan y cómo instalarlas |
| `download` | baja los tarballs, para instalar después sin conexión |
| `list` | qué hay instalado, con qué versión y desde qué commit |
| `menu` | instala solo la categoría «Herd» del menú |
| `defaults` | los deja como programas predeterminados (ver abajo); `defaults --undo` vuelve a los de antes |

| Opción | Qué hace |
|---|---|
| `--prefix DIR` | dónde instalar (por defecto `/usr/local`); con `--prefix ~/.local` no pide root |
| `--dry-run` | muestra cada comando que correría, sin bajar, compilar ni instalar nada |
| `--deps` / `--deps-all` | instala las dependencias que falten / también las opcionales |
| `--package` | Slackware: arma paquetes `.txz` y los instala con `upgradepkg` |
| `--jobs N` | compilar con `make -jN` (por defecto 1) |
| `--skip PROG` | dejar afuera un programa (se puede repetir) |
| `--src DIR` | dónde guardar el código y los tarballs (por defecto `~/.cache/herd`) |
| `--offline` | no usar la red: solo lo que ya está bajado |
| `--destdir DIR` | instalar en `DIR/PREFIX`, para armar paquetes a mano |
| `--no-menu` | sin la categoría «Herd» |
| `--defaults` | al terminar de instalar, dejarlos como predeterminados (si no, pregunta) |
| `--system` / `--undo` | con `defaults`: para todos los usuarios / volver a los de antes |
| `--force` | con `update`, reinstalar aunque no haya cambios |
| `-y` | no preguntar nada |

El script es `sh` puro (POSIX): anda con el `sh` de Slackware, con `dash`
y con `bash`.

## Dependencias

El instalador las revisa por programa y dice exactamente qué falta. Salen
de la sección *Dependencias* del README de cada uno; en resumen:

**Debian / Ubuntu** — todo con `apt` (lo hace `--deps`):

| Programa | Paquetes | Opcionales |
|---|---|---|
| todos | `build-essential pkg-config gettext libgtk2.0-dev` | |
| LynxView | — | `webp-pixbuf-loader libavif-gdk-pixbuf` (WebP, AVIF) |
| RhinoChat | `libstrophe-dev libsqlite3-dev libcurl4-openssl-dev libssl-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev gstreamer1.0-plugins-good gstreamer1.0-libav` | |
| PelicanMail | `libgmime-3.0-dev glib-networking gnupg pinentry-gtk2` | `libgtkspell-dev hunspell-es` (corrector) |
| OtterNews | `libxml2-dev glib-networking ca-certificates` | |
| CrowFiler | `gvfs zip unzip xterm` | `libvte-dev` (terminal integrada), `ffmpegthumbnailer p7zip-full xarchiver` |
| OwlEdit | `g++` | |
| DogReader | `libpoppler-glib-dev` | |
| BatRadio | `libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev libcurl4-openssl-dev gstreamer1.0-plugins-base gstreamer1.0-plugins-good` | `gstreamer1.0-libav` (radios en AAC), `gstreamer1.0-plugins-bad` (HLS) |

**Slackware 15.0** (32 o 64 bits) — casi todo viene en la instalación
completa (series a, ap, d, l, n y x). Lo único que hay que bajar de
[SlackBuilds.org](https://slackbuilds.org):

| Programa | Obligatorio | Opcional |
|---|---|---|
| RhinoChat | `libstrophe` (`--deps` lo compila con el SlackBuild que trae RhinoChat) | |
| PelicanMail | | `hunspell-es` (diccionario) |
| CrowFiler | | `vte2` (terminal integrada; si no, usa xterm), `ffmpegthumbnailer`, `p7zip`, `xarchiver` |
| LynxView | | `webp-pixbuf-loader` |

Los opcionales de CrowFiler conviene compilarlos **antes** que CrowFiler:
por ejemplo, con `vte2` instalado, la terminal queda integrada. Si los
agregás después, `sh herd-install.sh update --force crowfiler` lo recompila.

## Slackware: paquetes

En Slackware se pueden instalar como paquetes de verdad, que después se
quitan con `removepkg`:

```sh
su -
sh herd-install.sh --deps --package
```

Para cada programa arma un `.txz` con `slackbuild/herd-app.SlackBuild` (uno
general para los ocho, al estilo de SlackBuilds.org: detecta i586/i686 o
x86_64, compila con `PREFIX=/usr`, de a un archivo, y usa el `slack-desc`
de cada programa), y lo instala con `upgradepkg --install-new`. La
categoría del menú va en su propio paquete, `herd`
(`slackbuild/herd.SlackBuild`). Los paquetes quedan en `/tmp`:

```
/tmp/lynxview-0.3.0-i586-1_SBo.txz
/tmp/owledit-0.1.0-i586-1_SBo.txz
...
/tmp/herd-1.0.0-noarch-1_SBo.txz
```

y se pueden llevar a otras máquinas e instalar con `installpkg`. A mano,
con el código de un programa en `PROGRAMA-VERSION.tar.gz`:

```sh
cd slackbuild
PRGNAM=owledit VERSION=0.1.0 ./herd-app.SlackBuild
installpkg /tmp/owledit-0.1.0-*-1_SBo.txz
```

`uninstall` se da cuenta solo de qué está como paquete y usa `removepkg`.

## Sin conexión

En una máquina con red:

```sh
sh herd-install.sh download
```

deja los tarballs en `~/.cache/herd/tarballs` (y el de libstrophe, para
Slackware). Si no hay curl ni wget, los arma desde git (`git archive`). Copiá esa carpeta como `tarballs/`, al lado de
`herd-install.sh`, a la otra máquina (un pendrive alcanza), y ahí:

```sh
sh herd-install.sh --offline
```

## Actualizar

```sh
sh herd-install.sh update            # todos los instalados
sh herd-install.sh update owledit    # uno
```

Trae la última versión de `main` de cada uno y vuelve a compilar e
instalar solo los que cambiaron (`--force` para reinstalar igual). En
Slackware, si están instalados como paquetes, los actualiza como paquetes
(con `upgradepkg`), aunque no pongas `--package`.

## Desinstalar

```sh
sh herd-install.sh uninstall              # los ocho
sh herd-install.sh uninstall pelicanmail  # uno
sudo make uninstall                       # lo mismo, con make
```

Borra **solo los programas**: corre `make uninstall` de cada uno (o
`removepkg`, si es un paquete), con el mismo `--prefix` con que se
instalaron, y saca la categoría «Herd» del menú cuando ya no queda
ninguno (en Slackware, con `removepkg herd`). **No toca** tu configuración ni tus datos (cuentas, correo,
historial de chats, preferencias), ni el código bajado en `~/.cache/herd`,
ni las dependencias. Para borrar también la configuración de un programa
está el `./uninstall.sh --purge` de su código.

## El menú «Herd»

Además de aparecer cada uno en su categoría (Gráficos, Internet,
Accesorios, Sistema, Multimedia), los ocho quedan juntos en una categoría **Herd**:

- **XFCE y LXDE**: aparece sola. Se instala `herd.menu` en
  `/etc/xdg/menus/applications-merged/`, `xfce-applications-merged/` y
  `lxde-applications-merged/` (cada menú lee la carpeta que lleva su
  nombre), y `herd.directory` en `share/desktop-directories/`. Con
  `--prefix` dentro de tu carpeta personal, va en `~/.config/menus/`. Si no
  aparece, cerrá y volvé a abrir la sesión.
- **WindowMaker**: se arma el submenú en `share/herd/wmaker-menu`, con los
  programas que estén instalados. En *WPrefs → Menú*, arrastrá un
  *Generated PL Menu* al menú y poné como comando
  `cat /usr/local/share/herd/wmaker-menu`. Si preferís que WindowMaker lea
  todos los lanzadores, `wmmenugen -parser:xdg /usr/local/share/applications`.

## Programas predeterminados

Al terminar de instalar, el instalador pregunta si querés que la manada
quede como predeterminada (o lo hace solo con `--defaults`). También se
puede hacer después, en cualquier momento:

```sh
sh herd-install.sh defaults          # todos los instalados
sh herd-install.sh defaults owledit  # solo OwlEdit
sh herd-install.sh defaults --undo   # volver a los de antes
```

Cada programa queda para los tipos de archivo que declara en su lanzador:

| Programa | Abre |
|---|---|
| LynxView | imágenes (JPEG, PNG, GIF, WebP, TIFF, SVG…) |
| OwlEdit | texto y código (C, Python, shell, Markdown, HTML, JSON…) |
| CrowFiler | carpetas; en XFCE, además, queda como administrador de archivos en *Aplicaciones preferidas* |
| PelicanMail | correos guardados (`.eml`) |
| DogReader | PDF |
| BatRadio | listas de radios (`.m3u`, `.pls`, `.xspf`) |

RhinoChat y OtterNews no abren archivos, así que no cambian nada.

Se escribe en `~/.config/mimeapps.list`, el archivo estándar que leen
XFCE, LXDE, `xdg-open` y los «Abrir con» (en XFCE, el administrador de
archivos va en `~/.config/xfce4/helpers.rc`). Es para tu usuario y no pide
root; con `--system` va en `/etc/xdg/mimeapps.list`, para todos, aunque lo
que cada uno elija en el suyo tiene prioridad.

Antes de cambiar nada anota lo que había (en `~/.config/herd/defaults`), y
`defaults --undo` lo vuelve a poner tal cual: si tenías Thunar, vuelve
Thunar. Si después de `defaults` elegiste otro programa para algún tipo,
`--undo` lo respeta. Y si desinstalás un programa de la manada, sus tipos
vuelven solos a lo de antes (así XFCE no se queda sin administrador de
archivos, por ejemplo).

## Máquinas viejas

- Compila de a un programa y de a un archivo (`make -j1`); con más memoria,
  `--jobs 2`.
- OwlEdit trae Scintilla, que está en C++: es el que más tarda la primera
  vez (unos minutos). Los demás compilan en segundos.
- No hace falta nada fuera de Slackware salvo libstrophe para RhinoChat
  (DogReader usa el poppler que ya trae Slackware 15.0, y BatRadio, el
  GStreamer y el curl).

## Probado

- **Ubuntu 24.04**, desde cero (sin git ni compilador): `sh
  herd-install.sh --deps` instala git y las dependencias con apt, y
  compila e instala los siete que había entonces (antes de BatRadio); la
  categoría «Herd» aparece en los menús de XFCE y LXDE. `defaults` y `defaults --undo`, comprobados con
  `xdg-mime`, sobre asociaciones anteriores (eog, gedit, Thunar). También `update`, `uninstall`, `--dry-run`, `make`
  / `make install` / `make uninstall`, y `--offline --prefix ~/.local`
  (sin red, sin git y sin root) con los tarballs de `download`.
- **Slackware 15.0**: revisado a mano y simulado (con `makepkg`,
  `upgradepkg` y `removepkg` de prueba): `--package` arma los `.txz`,
  `--deps` compila libstrophe con su SlackBuild, y `update` y `uninstall`
  usan `upgradepkg` y `removepkg`. Falta probarlo en un Slackware de
  verdad, de 32 y de 64 bits.

## Estructura

```
herd-install.sh                el instalador (sh POSIX)
Makefile                       make / make install / make uninstall
data/herd.menu                 la categoría «Herd» (XFCE, LXDE)
data/herd.directory            la categoría, con su descripción en seis idiomas
data/wmaker-menu               el submenú de WindowMaker, con los ocho
slackbuild/herd-app.SlackBuild el SlackBuild general de los programas
slackbuild/herd.SlackBuild     el paquete herd (menú e instalador)
slackbuild/slack-desc, ...     descripción, doinst.sh y .info
```

## Apoyá el proyecto

Herd y los programas de la manada son software libre, hechos en
Uruguay en mis ratos libres. Si te sirven y querés ayudar a que la manada
siga creciendo, podés hacer una donación por PayPal:

<p align="center"><a href="https://www.paypal.com/donate/?hosted_button_id=79X56QG5C8SQ6"><img src="https://img.shields.io/badge/Donar_con-PayPal-00457C?style=for-the-badge" alt="Donar con PayPal"></a></p>

También ayuda mucho avisar de errores, proponer mejoras o sumar una
traducción. ¡Gracias!

## Licencia

GPL versión 3 o posterior (ver `COPYING`), como cada programa de la
familia. Los SlackBuilds, con la licencia de SlackBuilds.org.
