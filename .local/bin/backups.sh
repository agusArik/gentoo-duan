#!/bin/sh
# Uso: backups.sh [-m] [-h]
#   -m  incluir la blockchain de Monero (pide la contraseña de doas)
#   -h  mostrar esta ayuda

COPIAR_MONERO=0
while getopts "mh" opcion; do
	case "$opcion" in
	m) COPIAR_MONERO=1 ;;
	h)
		echo "Uso: $(basename "$0") [-m] [-h]"
		echo "  -m  incluir la blockchain de Monero (pide la contraseña de doas)"
		echo "  -h  mostrar esta ayuda"
		exit 0
		;;
	*)
		echo "Uso: $(basename "$0") [-m] [-h]" >&2
		exit 2
		;;
	esac
done

USUARIO=$(whoami)
DISPOSITIVO="Seagate-Backup"
MONTAJE=/run/media/"$USUARIO"/"$DISPOSITIVO"
DEST="$MONTAJE"/backup/
BACKUP_FILTER="${XDG_DATA_HOME:-$HOME/.local/share}/backup.filter"

# Blockchain de Monero (archivos de monero:monero con permisos 600: se copia con doas)
MONERO_DATA=/home/monero/bitmonero/
MONERO_DEST="$MONTAJE"/monero/
MONEROD_PARADO=0

if [ ! -s "$BACKUP_FILTER" ]; then
	cat <<EOF >"$BACKUP_FILTER"
# Exclude patterns
- *.tmp
- *.log
- *.git
- .thumbnails/
- .cache/
- .Rhistory
- .RData
- .vagrant/
- .vscode/
- target/
- data/
- *.part
- bin/
- obj/
- .DS_Store
- node_modules/
EOF
fi

# Si se cancela con monerod detenido, volver a arrancarlo
reanudar_monerod() {
	if [ "$MONEROD_PARADO" -eq 1 ]; then
		doas systemctl start monerod
		MONEROD_PARADO=0
	fi
}

trap 'reanudar_monerod; notify-send "Backup cancelado por el usuario. nwn" ; exit 130' INT

echo "Procediendo al backup nwn..."

# Comprobar que el disco esté montado ANTES de crear nada
if ! mountpoint -q "$MONTAJE"; then
	notify-send "Error en Backup nwn" "El disco $DISPOSITIVO no está conectado o montado."
	exit 1
fi

mkdir -p "$DEST"

# backup completo del sistema preservando atributos extendidos y ACLs
echo "Sincronizando archivos desde $HOME... nwn"
cd "$HOME" || exit 1

if rsync -aAXHv --delete --filter="merge $BACKUP_FILTER" \
	--exclude=docker-volumes --exclude=ISO \
	Descargas Documentos Imágenes Música Vídeos Escritorio Proyectos \
	~/.local/share/Obsidian ~/.themes ~/.icons ~/.ssh "$DEST"; then
	ARCHIVOS_OK=1
else
	ARCHIVOS_OK=0
fi

# Blockchain de Monero (solo con -m): hay que detener monerod para que la
# copia de la base de datos (LMDB) quede consistente.
MONERO_OK=1
if [ "$COPIAR_MONERO" -eq 1 ]; then
	echo "Sincronizando blockchain de Monero... nwn"
fi
if [ "$COPIAR_MONERO" -eq 1 ] && doas test -d "$MONERO_DATA"; then
	if systemctl is-active --quiet monerod; then
		doas systemctl stop monerod && MONEROD_PARADO=1
	fi

	doas mkdir -p "$MONERO_DEST"
	if ! doas rsync -aAXHS --delete "$MONERO_DATA" "$MONERO_DEST"; then
		MONERO_OK=0
	fi

	reanudar_monerod
fi

HOY=$(date +%c)
if [ "$ARCHIVOS_OK" -eq 1 ] && [ "$MONERO_OK" -eq 1 ]; then
	notify-send "Backup completo nwn" "$HOY"
else
	notify-send "Error en Backup nwn" "Hubo un problema durante la sincronización (archivos: $ARCHIVOS_OK, monero: $MONERO_OK) el $(date +%b_%d_%H:%M)"
fi
