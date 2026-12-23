#!/usr/bin/env bash
# Borra el cluster y los archivos locales que generó up.sh (kubeconfig, secretos, overlay).
set -euo pipefail
cd "$(dirname "$0")"

kind delete cluster --name craftech --kubeconfig "$PWD/.kubeconfig"
rm -rf .kubeconfig .build app/.secrets
