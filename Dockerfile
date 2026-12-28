# Use the same Alpine series as the tagged Shields server image.
FROM node:24.24.0-alpine3.24@sha256:0a86784c21bbebb1d901d01fcfb06659da580c0d7e81a712d93e4fa2fb3a89f0 AS node-runtime

# Keep the server's installed dependencies for cross-spawn (unchanged in 7.1.0).
ADD --checksum=sha256:45f2ecc5c1000c8043132b2b69fede0148a67d90ff07ce3eac8da7c74c2d3aa2 \
    https://registry.npmjs.org/cross-spawn/-/cross-spawn-7.1.0.tgz /tmp/cross-spawn.tgz
RUN mkdir /cross-spawn && tar -xzf /tmp/cross-spawn.tgz -C /cross-spawn --strip-components=1

FROM ghcr.io/badges/shields:server-2026-08-21@sha256:634ab7ab0bdda6bd1b568f77d17b98ad16c32d62b30255de85748e497ab554fa

LABEL org.opencontainers.image.title="Beevelop Shields" \
      org.opencontainers.image.description="Self-hosted Shields.io badge server" \
      org.opencontainers.image.source="https://github.com/beevelop/docker-shields"

# Clear the upstream version. start-shields sets it from the copied binary.
ENV INFOSITE=http://shields.io \
    NODE_VERSION=""

# Apply the runtime package fixes from the image's Alpine 3.24 repositories.
# Replace npm as a unit so obsolete bundled dependencies cannot survive.
RUN apk upgrade --no-cache && rm -rf /usr/local/lib/node_modules/npm

COPY --from=node-runtime /usr/local/bin/node /usr/local/bin/node
COPY --from=node-runtime /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/npm
COPY --from=node-runtime /cross-spawn/ /usr/src/app/node_modules/cross-spawn/
COPY --chmod=0755 start-shields.sh /usr/local/bin/start-shields

USER node

CMD ["/usr/local/bin/start-shields"]
