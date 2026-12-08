# Herd Desktop Suite: lo mismo que herd-install.sh, con make, como en cada
# programa de la manada.
#
#   make                  baja y compila los siete programas
#   make install          los compila y los instala (PREFIX=/usr/local)
#   make uninstall        desinstala solo los programas (y el menú «Herd»)
#   make update           trae lo último y reinstala lo que cambió
#   make check            qué dependencias faltan y cómo instalarlas
#   make download         baja los tarballs, para instalar sin conexión
#
# Variables: PREFIX, DESTDIR, APPS (por ejemplo APPS="owledit crowfiler"),
# JOBS (por defecto 1), HERD_FLAGS (otras opciones de herd-install.sh, por
# ejemplo HERD_FLAGS="--deps --offline").

PREFIX  ?= /usr/local
DESTDIR ?=
JOBS    ?= 1
APPS    ?=
HERD_FLAGS ?=

# el código de los programas queda en apps/, así «make» y «sudo make install»
# usan el mismo (herd-install.sh solo usa ~/.cache/herd)
HERD = sh ./herd-install.sh --yes --src "$(CURDIR)/apps" --prefix "$(PREFIX)" --jobs $(JOBS) \
       $(if $(DESTDIR),--destdir "$(DESTDIR)") $(HERD_FLAGS)

all:
	$(HERD) build $(APPS)

install:
	$(HERD) install $(APPS)

uninstall:
	$(HERD) uninstall $(APPS)

update:
	$(HERD) update $(APPS)

check:
	$(HERD) check $(APPS)

download:
	$(HERD) download $(APPS)

.PHONY: all install uninstall update check download
