#!/bin/bash
# ==============================================================================
# Script : tailscale-watchdog.sh (L2_Script_tailscale_Paula.sh)
# Objet  : Supervision et relance automatique du service VPN Tailscale
# Auteur : Paula Contreras - Campus Mediaschool Toulouse
# ==============================================================================

PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

LOG_FILE="/var/log/tailscale-watchdog.log"
SYSTEMCTL="/usr/bin/systemctl"
TAILSCALE="/usr/bin/tailscale"
LOGGER="/usr/bin/logger"

log_message() {
    local LEVEL="$1"
    local MESSAGE="$2"
    local TIMESTAMP
    TIMESTAMP=$(date "+%Y-%m-%d %H:%M:%S")
    echo "[$TIMESTAMP] [$LEVEL] $MESSAGE" >> "$LOG_FILE"
    "$LOGGER" -t "tailscale-watchdog" "[$LEVEL] $MESSAGE"
}

# 1. Vérification de l'état du démon systemd
SERVICE_OK=0
if "$SYSTEMCTL" is-active --quiet tailscaled; then
    SERVICE_OK=1
fi

# 2. Vérification de l'état du tunnel (présence d'une adresse IPv4 Tailscale)
TUNNEL_IP=$("$TAILSCALE" ip -4 2>/dev/null | head -n 1)

if [ "$SERVICE_OK" -eq 1 ] && [ -n "$TUNNEL_IP" ]; then
    if [ "$1" = "--verbose" ]; then
        echo "OK : Service tailscaled actif et tunnel connecté ($TUNNEL_IP)."
    fi
    exit 0
fi

# 3. Anomalie détectée : journalisation et récupération progressive
log_message "WARN" "Anomalie détectée sur Tailscale (service=$SERVICE_OK, ip='$TUNNEL_IP'). Récupération..."

if [ "$SERVICE_OK" -eq 0 ]; then
    log_message "INFO" "Démarrage du service tailscaled..."
    "$SYSTEMCTL" start tailscaled
    sleep 5
fi

TUNNEL_IP=$("$TAILSCALE" ip -4 2>/dev/null | head -n 1)
if [ -z "$TUNNEL_IP" ]; then
    log_message "INFO" "Tunnel non connecté. Exécution de 'tailscale up'..."
    "$TAILSCALE" up >/dev/null 2>&1
    sleep 5
fi

TUNNEL_IP=$("$TAILSCALE" ip -4 2>/dev/null | head -n 1)
if [ -z "$TUNNEL_IP" ]; then
    log_message "WARN" "Redémarrage complet du service tailscaled..."
    "$SYSTEMCTL" restart tailscaled
    sleep 8
fi

# 4. Vérification finale
TUNNEL_IP=$("$TAILSCALE" ip -4 2>/dev/null | head -n 1)
if "$SYSTEMCTL" is-active --quiet tailscaled && [ -n "$TUNNEL_IP" ]; then
    log_message "OK" "Récupération réussie. Tunnel opérationnel ($TUNNEL_IP)."
    exit 0
else
    log_message "ERROR" "Échec critique : impossible de rétablir Tailscale."
    exit 1
fi
