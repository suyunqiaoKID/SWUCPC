#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
exec 9>.deploy.lock
flock -n 9 || exit 0
image=ghcr.io/suyunqiaokid/swucpc
compose() {
  API_IMAGE="$1" docker compose -p swucpc-dev -f compose.yml up -d --wait --wait-timeout 45 --pull never
}
verify() {
  local version
  version=$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.revision"}}' "$1") || return 1
  [[ "$version" =~ ^[a-f0-9]{40}$ ]] || return 1
  curl -fsS --max-time 5 http://127.0.0.1:18080/healthz | grep -Fq "\"revision\":\"$version\""
}
old=$(docker container inspect --format '{{.Image}}' swucpc-dev-api 2>/dev/null || true)
if [[ "${1:-}" == "rollback" ]]; then
  touch .paused
  compose swucpc-dev-local:previous
  verify swucpc-dev-local:previous
  echo 'Rolled back. Automatic updates paused.'
  exit 0
fi
if [[ -f .paused ]]; then echo 'Updates paused'; exit 0; fi
docker pull --quiet "$image:dev"
new=$(docker image inspect --format '{{.Id}}' "$image:dev")
if [[ "$new" == "$old" ]] && verify "$image:dev"; then exit 0; fi
if [[ -n "$old" && "$new" != "$old" ]]; then
  docker tag "$old" swucpc-dev-local:previous
fi
if compose "$image:dev" && verify "$image:dev"; then
  echo "Running $new"
  exit 0
fi
touch .paused
echo 'Deployment failed. Automatic updates paused.' >&2
if [[ -n "$old" && "$new" != "$old" ]]; then
  compose swucpc-dev-local:previous
  verify swucpc-dev-local:previous
  echo 'Previous image restored.'
fi
exit 1
