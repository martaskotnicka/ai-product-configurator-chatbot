# ---------------------------------------------------------------------------
#  AI Product Configurator Chatbot — n8n
#  Obraz zawiera dokładnie tę instancję n8n, na której powstała praca
#  inżynierska: tę samą wersję n8n, bazę SQLite (workflow, credentiale,
#  historia wykonań) oraz plik konfiguracyjny z kluczem szyfrującym.
# ---------------------------------------------------------------------------

# Wersja n8n, na której zbudowano projekt (odczytana z cache frontendu
# i migracji w bazie). Nie zmieniaj jej bez potrzeby — nowsze wersje
# uruchomią migracje bazy danych.
FROM n8nio/n8n:1.120.4

LABEL org.opencontainers.image.title="AI Product Configurator Chatbot (n8n)" \
      org.opencontainers.image.description="Chatbot AI dobierający wariant regału na podstawie zapytania klienta — prototyp z pracy inżynierskiej (PWr, 2026)" \
      org.opencontainers.image.authors="Marta Skotnicka" \
      org.opencontainers.image.version="1.0.0"

ENV GENERIC_TIMEZONE=Europe/Warsaw \
    TZ=Europe/Warsaw \
    # Pozwala logować się po http://<IP>:5678, nie tylko przez localhost
    N8N_SECURE_COOKIE=false \
    N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS=true \
    N8N_DIAGNOSTICS_ENABLED=false \
    N8N_PERSONALIZATION_ENABLED=false \
    # Przy pierwszym starcie zresetuj konto właściciela, aby osoba
    # testująca mogła założyć własny login (workflow i credentiale zostają).
    # Ustaw na "false", aby zachować oryginalne konto.
    N8N_DEMO_RESET_OWNER=true

# --- Folder domowy n8n (dokładnie ten z repozytorium) -----------------------
COPY --chown=node:node node/.n8n/config           /home/node/.n8n/config
COPY --chown=node:node node/.n8n/database.sqlite  /home/node/.n8n/database.sqlite
COPY --chown=node:node node/.n8n/nodes/package.json /home/node/.n8n/nodes/package.json

# --- Skrypt startowy --------------------------------------------------------
USER root
COPY docker/entrypoint.sh /usr/local/bin/demo-entrypoint.sh
# sed usuwa ewentualne końce linii CRLF (checkout na Windows)
RUN sed -i 's/\r$//' /usr/local/bin/demo-entrypoint.sh \
 && chmod 755 /usr/local/bin/demo-entrypoint.sh \
 && chmod 600 /home/node/.n8n/config
USER node

WORKDIR /home/node
EXPOSE 5678

HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
  CMD wget -qO- http://127.0.0.1:5678/healthz >/dev/null 2>&1 || exit 1

ENTRYPOINT ["tini", "--", "/usr/local/bin/demo-entrypoint.sh"]
