# syntax=docker/dockerfile:1
FROM ghcr.io/badges/shields:server-2026-08-21@sha256:634ab7ab0bdda6bd1b568f77d17b98ad16c32d62b30255de85748e497ab554fa AS shields-upstream

# Use the same Alpine series as the tagged Shields server image.
FROM node:24.23.0-alpine3.24@sha256:da569d43a16b0fb87cfd57abdbf55e8bf7175a19683ebca4328bbddb68061a4c AS node-runtime

COPY --from=shields-upstream /usr/src/app/node_modules/node-gyp /opt/shields-node-gyp
COPY --from=shields-upstream /usr/src/app/node_modules/tar/package.json /opt/shields-tar-before.json

# Patch the two version-specific consumers of tar in this runtime.
RUN --mount=type=bind,source=patches,target=/tmp/archive-patches \
    set -eu; \
    apk add --no-cache curl patch tar; \
    npm_dir=/usr/local/lib/node_modules/npm; \
    npm_tar_dir="$npm_dir/node_modules/tar"; \
    test "$(npm --version)" = 11.21.3; \
    test "$(node -p "require('$npm_tar_dir/package.json').version")" = 7.5.22; \
    test "$(node -p "require('/opt/shields-node-gyp/package.json').version")" = 13.0.1; \
    test "$(node -p "require('/opt/shields-tar-before.json').version")" = 7.5.21; \
    tmp_dir=$(mktemp -d); \
    trap 'rm -rf "$tmp_dir"' EXIT; \
    curl --fail --silent --show-error --location --retry 4 \
        https://registry.npmjs.org/tar/-/tar-8.1.2.tgz \
        --output "$tmp_dir/tar.tgz"; \
    printf '%s  %s\n' cb37600ca3ea445944601b532553fdd614f6cf24f069d4730002e519c7261a1358b9c576889c928502d3752021fd863d79f2e68cd8e492db2f03085583a4a27f "$tmp_dir/tar.tgz" \
        | sha512sum -c; \
    patch --batch --forward --fuzz=0 -p1 -d "$npm_dir" < /tmp/archive-patches/npm-11.21.3-tar-8.patch; \
    patch --batch --forward --fuzz=0 -p1 -d /opt/shields-node-gyp < /tmp/archive-patches/node-gyp-13.0.1-tar-8.patch; \
    rm -rf "$npm_tar_dir"; \
    mkdir -p /opt/shields-tar "$npm_tar_dir"; \
    tar -xzf "$tmp_dir/tar.tgz" -C /opt/shields-tar --strip-components=1 --no-same-owner; \
    cp -a /opt/shields-tar/. "$npm_tar_dir/"

FROM shields-upstream

LABEL org.opencontainers.image.title="Beevelop Shields" \
      org.opencontainers.image.description="Self-hosted Shields.io badge server" \
      org.opencontainers.image.source="https://github.com/beevelop/docker-shields"

# Keep NODE_VERSION in sync with the runtime image tag above.
ENV INFOSITE=http://shields.io \
    NODE_VERSION=24.23.0

# Apply the runtime package fixes from the image's Alpine 3.24 repositories.
RUN apk upgrade --no-cache \
    && rm -rf /usr/local/lib/node_modules/npm /usr/src/app/node_modules/node-gyp /usr/src/app/node_modules/tar \
    && rm -f /usr/src/app/node_modules/.package-lock.json \
    && ln -sf ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && ln -sf ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

COPY --from=node-runtime /usr/local/bin/node /usr/local/bin/node
COPY --from=node-runtime /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/npm
COPY --from=node-runtime /opt/shields-node-gyp /usr/src/app/node_modules/node-gyp
COPY --from=node-runtime /opt/shields-tar /usr/src/app/node_modules/tar
COPY --chmod=0755 start-shields.sh /usr/local/bin/start-shields

USER node

CMD ["/usr/local/bin/start-shields"]
