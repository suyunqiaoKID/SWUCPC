#!/usr/bin/env bash
# Local and GitHub Actions entrypoint. Never pushes images.
set -euo pipefail
cd "$(dirname "$0")/.."
image=${1:-swucpc-api:local}
revision=${2:-$(git rev-parse HEAD)}
[[ "$revision" =~ ^[a-f0-9]{40}$ ]] || { echo 'Expected a full Git SHA' >&2; exit 1; }

cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DSWUCPC_STATIC=ON \
    -DBUILD_TESTING=ON -DREVISION="$revision"
cmake --build build --parallel 2
ctest --test-dir build --output-on-failure --no-tests=error

bash -n deploy/update.sh
API_IMAGE="$image" docker compose -p swucpc-check -f deploy/compose.yml config --quiet
docker build -f backend/Dockerfile --label "org.opencontainers.image.revision=$revision" \
    -t "$image" build
cid=$(docker run -d --read-only --cap-drop ALL --security-opt no-new-privileges:true \
    --pids-limit 64 --memory 128m -p 127.0.0.1::8080 "$image")
cleanup() {
    docker logs "$cid" || true
    docker rm -f "$cid" >/dev/null
}
trap cleanup EXIT
url="http://$(docker port "$cid" 8080/tcp)"
curl --noproxy '*' --fail --silent --show-error --retry 5 --retry-connrefused \
    --retry-delay 1 --max-time 3 "$url/healthz" >/dev/null
docker exec "$cid" /app/api --healthcheck
python3 tests/smoke.py "$url" "$revision"
echo "Verified $image"
