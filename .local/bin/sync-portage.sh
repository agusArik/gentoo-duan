#!/bin/sh

USER=$(whoami)
PORTAGE=/etc/portage
DEST="$HOME"/Proyectos/Gentoo/portage/
mkdir -p "$DEST"

doas rsync -av --delete "$PORTAGE"/make.conf "$PORTAGE"/package.accept_keywords "$PORTAGE"/package.license "$PORTAGE"/package.use "$DEST"

doas chown -R "$USER":"$USER" "$DEST"
