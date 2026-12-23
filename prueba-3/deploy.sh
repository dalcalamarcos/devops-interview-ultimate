#!/usr/bin/env bash
# Uso: deploy.sh <staging|production> <imagen>
# Despliega la imagen en el ambiente y espera el healthcheck. Si falla, vuelve a la imagen
# que estaba corriendo y termina con error. Funciona igual en el runner, en local o en una VM
# (DOCKER_HOST=ssh://usuario@host).
set -euo pipefail
cd "$(dirname "$0")"

usage="uso: deploy.sh <staging|production> <imagen>"
ENVIRONMENT=${1:?$usage}
NEW_IMAGE=${2:?$usage}
case "$ENVIRONMENT" in
  staging) PORT=8082 ;;
  production) PORT=8083 ;;
  *) echo "Ambiente inválido: $ENVIRONMENT. $usage" >&2; exit 2 ;;
esac
PROJECT="craftech-$ENVIRONMENT"

up() {
  IMAGE=$1 PORT=$PORT docker compose -p "$PROJECT" up -d --wait --wait-timeout 60
}

PREVIOUS_IMAGE=$(docker inspect -f '{{.Config.Image}}' "$PROJECT-web-1" 2>/dev/null || true)
echo "[$ENVIRONMENT] anterior: ${PREVIOUS_IMAGE:-ninguna} -> nueva: $NEW_IMAGE"

if up "$NEW_IMAGE"; then
  echo "[$ENVIRONMENT] OK: $NEW_IMAGE en http://localhost:$PORT"
  exit 0
fi

echo "[$ENVIRONMENT] ERROR: $NEW_IMAGE no pasó el healthcheck." >&2
IMAGE=$NEW_IMAGE PORT=$PORT docker compose -p "$PROJECT" logs --tail 20 >&2 || true

if [ -z "$PREVIOUS_IMAGE" ] || [ "$PREVIOUS_IMAGE" = "$NEW_IMAGE" ]; then
  IMAGE=$NEW_IMAGE PORT=$PORT docker compose -p "$PROJECT" down
  echo "[$ENVIRONMENT] Primer deploy fallido: no hay versión anterior a la cual volver." >&2
  exit 1
fi

echo "[$ENVIRONMENT] Rollback a $PREVIOUS_IMAGE" >&2
if up "$PREVIOUS_IMAGE"; then
  echo "[$ENVIRONMENT] Rollback OK: sigue $PREVIOUS_IMAGE" >&2
else
  echo "[$ENVIRONMENT] Rollback FALLIDO: el ambiente quedó sin servicio." >&2
fi
exit 1
