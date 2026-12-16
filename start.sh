#!/usr/bin/env bash
# Lance l'environnement local de Jxphp : MariaDB + Mailpit + serveur PHP
# Usage : ./start.sh [port]   (8000 par défaut)

SCRIPT="$(readlink -f "$0")"

# Lancé par un double-clic (sans terminal) : on ouvre une fenêtre Konsole
if [ ! -t 0 ] && [ ! -t 1 ] && [ -z "$JXPHP_TERMINAL" ]; then
    export JXPHP_TERMINAL=1
    exec konsole --separate --hold -e "$SCRIPT" "$@"
fi

cd "$(dirname "$SCRIPT")" || exit 1
PORT="${1:-8000}"

if systemctl is-active --quiet mariadb; then
    echo "MariaDB : déjà démarré"
else
    echo "MariaDB : démarrage (mot de passe sudo demandé)"
    sudo systemctl start mariadb || { echo "Erreur : MariaDB n'a pas démarré."; exit 1; }
fi

if [ -n "$(ss -ltnH "sport = :$PORT")" ]; then
    echo "Erreur : le port $PORT est déjà utilisé (serveur déjà lancé ?)."
    echo "Arrête-le avec Ctrl+C dans son terminal, ou choisis un autre port : ./start.sh 8001"
    exit 1
fi

# Mailpit garde les emails du site au lieu de les envoyer (facultatif)
MAILPIT_PID=""
if ! command -v mailpit >/dev/null; then
    echo "Mailpit : non installé, les emails ne partiront pas (paru -S mailpit-bin)"
elif [ -n "$(ss -ltnH "sport = :1025")" ]; then
    echo "Mailpit : déjà démarré, emails sur http://localhost:8025"
else
    mailpit >/dev/null 2>&1 &
    MAILPIT_PID=$!
    echo "Mailpit : emails sur http://localhost:8025"
fi

# Ctrl+C arrête aussi le Mailpit lancé ici
stop_mailpit() {
    [ -n "$MAILPIT_PID" ] && kill "$MAILPIT_PID" 2>/dev/null
    MAILPIT_PID=""
}
trap stop_mailpit EXIT
trap 'exit 130' INT TERM

echo "Site    : http://localhost:$PORT  (Ctrl+C pour arrêter)"
# opcache.revalidate_freq=0 : les modifications du code sont visibles tout de suite
php -d opcache.revalidate_freq=0 -S "127.0.0.1:$PORT" -t public
