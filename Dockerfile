# Use the same Alpine series as the tagged Shields server image.
FROM node:24.24.0-alpine3.24@sha256:0a86784c21bbebb1d901d01fcfb06659da580c0d7e81a712d93e4fa2fb3a89f0 AS node-runtime

FROM ghcr.io/badges/shields:server-2026-08-21@sha256:634ab7ab0bdda6bd1b568f77d17b98ad16c32d62b30255de85748e497ab554fa

LABEL org.opencontainers.image.title="Beevelop Shields" \
      org.opencontainers.image.description="Self-hosted Shields.io badge server" \
      org.opencontainers.image.source="https://github.com/beevelop/docker-shields"

# Clear the upstream version. start-shields sets it from the copied binary.
ENV INFOSITE=http://shields.io \
    NODE_VERSION=""

# Apply the runtime package fixes from the image's Alpine 3.24 repositories.
RUN apk upgrade --no-cache

COPY --from=node-runtime /usr/local/bin/node /usr/local/bin/node
COPY --chmod=0755 start-shields.sh /usr/local/bin/start-shields

USER node

CMD ["/usr/local/bin/start-shields"]
