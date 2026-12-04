#!/usr/bin/env bash
set -euo pipefail

image=$1
container_id=

cleanup() {
    if [[ -n "$container_id" ]]; then
        docker rm -f "$container_id" >/dev/null
        container_id=
    fi
}
trap cleanup EXIT

start() {
    container_id=$(docker run -d -p 127.0.0.1::80 "$@" "$image")
    address=$(docker port "$container_id" 80/tcp)
    if ! svg=$(curl --fail --silent --show-error --retry 12 --retry-all-errors \
        --retry-delay 1 --retry-max-time 25 --max-time 4 "http://$address/badge/smoke-passing-brightgreen.svg"); then
        docker logs "$container_id" >&2
        return 1
    fi
    grep -q '<svg' <<< "$svg"
    grep -q 'smoke: passing' <<< "$svg"
}

check_redirect() {
    test "$(curl --silent --show-error --max-time 4 --output /dev/null \
        --write-out '%{http_code} %{redirect_url}' "http://$address/")" = "302 $1"
}

start
check_redirect http://shields.io/
test "$(docker exec "$container_id" id -u)" != 0
cleanup

start --env INFOSITE=https://example.com/compat --env GH_CLIENT_ID=null --env GH_CLIENT_SECRET=null
check_redirect https://example.com/compat
cleanup

start --env INFOSITE=https://example.com/compat --env REDIRECT_URI=https://example.com/upstream
check_redirect https://example.com/upstream
