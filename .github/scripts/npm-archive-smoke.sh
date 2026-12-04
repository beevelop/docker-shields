#!/bin/sh
set -eu

test "$(npm --version)" = 11.21.3
test "$(npx --version)" = 11.21.3
node <<'JS'
const assert = require('node:assert/strict')
const { createRequire } = require('node:module')
const shields = createRequire('/usr/src/app/package.json')
const gyp = createRequire('/usr/src/app/node_modules/node-gyp/package.json')
assert.equal(require('/usr/local/lib/node_modules/npm/node_modules/tar/package.json').version, '8.1.2')
assert.equal(gyp('tar/package.json').version, '8.1.2')
assert.equal(shields('node-gyp/package.json').dependencies.tar, '8.1.2')
const RE2 = shields('re2')
assert(new RE2('^shields$').test('shields'))
JS

workdir=$(mktemp -d)
trap 'rm -rf "$workdir"' EXIT
export npm_config_cache="$workdir/npm-cache"
cd "$workdir"

mkdir package modified consumer
printf '%s\n' '{"name":"npm-archive-smoke","version":"1.0.0","main":"index.js","bin":"index.js"}' > package/package.json
printf '%s\n' '#!/usr/bin/env node' 'module.exports = "archive smoke";' > package/index.js
npm pack --offline --ignore-scripts --pack-destination "$workdir" ./package
archive="$workdir/npm-archive-smoke-1.0.0.tgz"

printf '%s\n' '{"name":"npm-archive-consumer","version":"1.0.0","private":true}' > consumer/package.json
npm install --prefix consumer --offline --ignore-scripts --no-audit --no-fund "$archive"
node -e 'if (require("./consumer/node_modules/npm-archive-smoke") !== "archive smoke") process.exit(1)'
test -x consumer/node_modules/npm-archive-smoke/index.js

cp package/package.json modified/package.json
printf '%s\n' '#!/usr/bin/env node' 'module.exports = "second archive";' > modified/index.js
npm pack --offline --ignore-scripts --pack-destination "$workdir/modified" ./modified
npm diff --offline --ignore-scripts --diff-name-only \
    --diff="file:$archive" --diff="file:$workdir/modified/$(basename "$archive")" > diff.txt
grep -Fx index.js diff.txt

npm_cli=$(readlink -f "$(command -v npm)")
npm_dir=$(dirname "$(dirname "$npm_cli")")
npm ls --prefix "$npm_dir" tar --all
node_version=$(node -p 'process.versions.node')
header="node-v$node_version/include/node/node.h"
mkdir -p "headers/$(dirname "$header")"
printf '%s\n' '#define BEEVELOP_NPM_ARCHIVE_SMOKE 1' > "headers/$header"
tar -C headers -czf node-headers-smoke.tgz "node-v$node_version"
for gyp_dir in "$npm_dir/node_modules/node-gyp" /usr/src/app/node_modules/node-gyp; do
    gyp_cache=$(mktemp -d "$workdir/gyp-cache.XXXXXX")
    node "$gyp_dir/bin/node-gyp.js" install "$node_version" \
        --devdir="$gyp_cache" --tarball="$workdir/node-headers-smoke.tgz"
    grep -Fx '#define BEEVELOP_NPM_ARCHIVE_SMOKE 1' "$gyp_cache/$node_version/include/node/node.h"
done
