# Use the same Alpine series as the tagged Shields server image.
FROM node:24.23.0-alpine3.24@sha256:da569d43a16b0fb87cfd57abdbf55e8bf7175a19683ebca4328bbddb68061a4c AS node-runtime

FROM ghcr.io/badges/shields:server-2026-08-21@sha256:634ab7ab0bdda6bd1b568f77d17b98ad16c32d62b30255de85748e497ab554fa

LABEL org.opencontainers.image.title="Beevelop Shields" \
      org.opencontainers.image.description="Self-hosted Shields.io badge server" \
      org.opencontainers.image.source="https://github.com/beevelop/docker-shields"

# Keep NODE_VERSION in sync with the runtime image tag above.
ENV INFOSITE=http://shields.io \
    NODE_VERSION=24.23.0

# Alpine 3.24 fixes CVE-2026-107891 in musl 1.2.6-r3.
RUN apk add --no-cache --upgrade 'musl>=1.2.6-r3' 'musl-utils>=1.2.6-r3'

COPY --from=node-runtime /usr/local/bin/node /usr/local/bin/node
COPY --chmod=0755 start-shields.sh /usr/local/bin/start-shields

USER node

CMD ["/usr/local/bin/start-shields"]
