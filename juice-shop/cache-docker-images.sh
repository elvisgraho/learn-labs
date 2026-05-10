#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
mkdir -p docker-cache

save_image() {
  local image="$1"
  local archive="$2"

  echo "==> Pulling ${image}"
  docker pull "${image}"

  echo "==> Saving ${image} to docker-cache/${archive}"
  docker save "${image}" | gzip -c > "docker-cache/${archive}"
}

save_image "bkimminich/juice-shop:latest" "juice-shop.latest.tar.gz"
save_image "sasanlabs/owasp-vulnerableapp:latest" "owasp-vulnerableapp.latest.tar.gz"
save_image "webgoat/webgoat:latest" "webgoat.latest.tar.gz"

echo "==> Docker image cache ready in ./docker-cache"
