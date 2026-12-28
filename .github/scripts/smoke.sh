#!/usr/bin/env bash
set -euo pipefail

image=$1
expected_node=$(sed -nE 's/^FROM node:([0-9]+\.[0-9]+\.[0-9]+)-.* AS node-runtime$/\1/p' Dockerfile)
if [[ -z "$expected_node" ]]; then
    echo "Cannot determine Node.js version from the Dockerfile runtime tag" >&2
    exit 1
fi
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
        --write-out '%{http_code} %{redirect_url}' "http://$address$1")" = "$2"
}

start
check_redirect / '302 http://shields.io/'
docker exec -e EXPECTED_NODE="$expected_node" "$container_id" sh -ec '
    test "$(id -u)" != 0
    node_version=$(node --version)
    printf "Node.js: %s (%s)\n" "$node_version" "$(node -p process.arch)"
    if [ "$node_version" != "v$EXPECTED_NODE" ]; then
        echo "Expected Node.js v$EXPECTED_NODE from Dockerfile, found $node_version" >&2
        exit 1
    fi
    tr "\\000" "\\n" < /proc/1/environ | grep -Fx "NODE_VERSION=$EXPECTED_NODE"
    test "$(cut -d. -f1,2 /etc/alpine-release)" = 3.24
    apk info -e \
        "busybox>=1.37.0-r32" "busybox-binsh>=1.37.0-r32" "ssl_client>=1.37.0-r32" \
        "libcrypto3>=3.5.10-r0" "libssl3>=3.5.10-r0" "zlib>=1.4-r0" \
        "musl>=1.2.6-r3" "musl-utils>=1.2.6-r3"
    apk list -I busybox busybox-binsh ssl_client libcrypto3 libssl3 zlib musl musl-utils
'
docker exec "$container_id" node --input-type=module --eval '
    import assert from "node:assert/strict"
    const { createRequire } = await import("node:module")
    const require = createRequire(import.meta.url)
    const result = require("cross-spawn").sync(process.execPath, ["--version"])
    assert.equal(result.status, 0)
    assert.equal(result.stdout.toString().trim(), process.version)
    const response = await fetch(
        "http://127.0.0.1/static/v1.json?label=release&message=passing&color=blue",
        { signal: AbortSignal.timeout(4000) },
    )
    assert.equal(response.status, 200)
    const { label, message, color } = await response.json()
    assert.deepEqual({ label, message, color }, { label: "release", message: "passing", color: "blue" })
'
cleanup

start --env INFOSITE=https://example.com/compat --env GH_CLIENT_ID=null --env GH_CLIENT_SECRET=null
check_redirect / '302 https://example.com/compat'
cleanup

start --env INFOSITE=https://example.com/compat --env REDIRECT_URI=https://example.com/upstream \
    --env RASTER_URL=https://raster.example.com
check_redirect / '302 https://example.com/upstream'
check_redirect /badge/smoke-passing-brightgreen.png '301 https://raster.example.com/badge/smoke-passing-brightgreen.png'
