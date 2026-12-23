#!/usr/bin/env bash
# Crea el cluster kind (si no existe), construye las imágenes y despliega la app.
# Se puede volver a ejecutar: solo cambia lo que cambió.
set -euo pipefail
cd "$(dirname "$0")"

CLUSTER=craftech
NAMESPACE=craftech
# Kubeconfig propio: no se toca ~/.kube/config ni el contexto actual del usuario.
export KUBECONFIG="$PWD/.kubeconfig"
k() { kubectl --context "kind-$CLUSTER" "$@"; }

for cmd in docker kind kubectl openssl; do
  command -v "$cmd" >/dev/null || { echo "Falta $cmd" >&2; exit 1; }
done

if grep -qx "$CLUSTER" <<<"$(kind get clusters)"; then
  kind export kubeconfig --name "$CLUSTER" --kubeconfig "$KUBECONFIG"
else
  kind create cluster --config kind-config.yaml --kubeconfig "$KUBECONFIG"
fi

# El tag es el ID de la imagen: si el código cambia, cambia el tag y los pods se actualizan;
# si no cambia, el tag es el mismo y no hay rollout. Sin provenance el ID es reproducible.
build() {
  local name=$1 context=$2 tag
  docker build --quiet --provenance=false -t "craftech/$name:build" "$context" >/dev/null
  tag=$(docker image inspect -f '{{.Id}}' "craftech/$name:build" | cut -d: -f2 | cut -c1-12)
  docker tag "craftech/$name:build" "craftech/$name:$tag"
  kind load docker-image --name "$CLUSTER" "craftech/$name:$tag" >/dev/null
  echo "$tag"
}
echo "Construyendo imágenes..."
BACKEND_TAG=$(build backend ../backend)
FRONTEND_TAG=$(build frontend ../frontend)
echo "backend:$BACKEND_TAG frontend:$FRONTEND_TAG"

# Se generan una sola vez: si cambiaran, la contraseña dejaría de coincidir con el volumen de Postgres.
if [ ! -f app/.secrets/app.env ]; then
  mkdir -p app/.secrets
  (umask 077; printf 'POSTGRES_PASSWORD=%s\nSECRET_KEY=%s\n' \
    "$(openssl rand -hex 16)" "$(openssl rand -hex 32)" > app/.secrets/app.env)
fi

k apply -f traefik/traefik.yaml
k -n traefik rollout status deployment/traefik --timeout=180s

mkdir -p .build
cat > .build/kustomization.yaml <<EOF
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ../app
images:
  - name: craftech/backend
    newTag: "$BACKEND_TAG"
  - name: craftech/frontend
    newTag: "$FRONTEND_TAG"
EOF

k -n "$NAMESPACE" delete job migrate --ignore-not-found
k apply -k .build
k -n "$NAMESPACE" wait --for=condition=complete job/migrate --timeout=300s
k -n "$NAMESPACE" rollout status statefulset/postgres --timeout=180s
k -n "$NAMESPACE" rollout status deployment/backend --timeout=180s
k -n "$NAMESPACE" rollout status deployment/frontend --timeout=180s

echo
echo "Listo: http://localhost:8081"
echo "Para usar kubectl: export KUBECONFIG=$KUBECONFIG"
