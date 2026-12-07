#!/usr/bin/env bash
set -euo pipefail
# Suitable for a single-instance FYP deployment. On paid/multi-instance services,
# run migrations once in Render's pre-deploy command and set this flag false.
if [[ "${RUN_MIGRATIONS_ON_START:-false}" == "true" ]]; then
  if [[ -n "${MIGRATION_DATABASE_URL:-}" ]]; then
    DATABASE_URL="$MIGRATION_DATABASE_URL" python manage.py migrate --noinput
  else
    python manage.py migrate --noinput
  fi
fi
exec gunicorn config.wsgi:application \
  --bind "0.0.0.0:${PORT:-8000}" \
  --workers "${WEB_CONCURRENCY:-1}" --threads "${GUNICORN_THREADS:-4}" \
  --timeout 60 --access-logfile - --error-logfile -
