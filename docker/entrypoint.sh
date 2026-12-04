#!/bin/sh
# Skrypt startowy kontenera z konfiguratorem.
#
# Przy pierwszym uruchomieniu (o ile N8N_DEMO_RESET_OWNER=true) resetuje
# konto właściciela instancji n8n. Workflow, credentiale i historia wykonań
# zostają nietknięte — zmienia się tylko to, że po otwarciu
# http://localhost:5678 pojawi się ekran "Set up owner account", na którym
# osoba testująca zakłada własny login.
set -e

N8N_DIR="/home/node/.n8n"
MARKER="$N8N_DIR/.demo-owner-reset-done"

if [ "${N8N_DEMO_RESET_OWNER:-true}" = "true" ] && [ ! -f "$MARKER" ]; then
  echo "[demo] Pierwsze uruchomienie: resetuję konto właściciela n8n (workflow zostaje)..."
  n8n user-management:reset
  touch "$MARKER"
  echo "[demo] Gotowe. Otwórz http://localhost:5678 i załóż własne konto."
fi

exec /docker-entrypoint.sh "$@"
