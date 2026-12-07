# Environnement Python du projet : pipeline + notebooks.
# Le code et les données ne sont pas copiés dans l'image : le dépôt est monté dans /app (voir docker-compose.yml).
FROM python:3.12-slim

# Client PostgreSQL (psql, createdb, pg_dump) pour inspecter la base depuis le conteneur.
# Optionnel (le pipeline n'en a pas besoin) : si le réseau bloque deb.debian.org, la construction continue sans lui.
RUN (apt-get update \
     && apt-get install -y --no-install-recommends postgresql-client \
     || echo "postgresql-client non installé (dépôts Debian injoignables)") \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONPATH=/app:/app/pipeline

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

EXPOSE 8888
# Par défaut : JupyterLab sur http://localhost:8888 (sans jeton : usage local uniquement)
CMD ["jupyter", "lab", "--ip=0.0.0.0", "--port=8888", "--no-browser", "--allow-root", \
     "--ServerApp.token=", "--ServerApp.password=", "--notebook-dir=/app"]
