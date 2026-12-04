FROM ghcr.io/badges/shields:server-2026-08-21@sha256:634ab7ab0bdda6bd1b568f77d17b98ad16c32d62b30255de85748e497ab554fa

LABEL org.opencontainers.image.title="Beevelop Shields" \
      org.opencontainers.image.description="Self-hosted Shields.io badge server" \
      org.opencontainers.image.source="https://github.com/beevelop/docker-shields"

ENV INFOSITE=http://shields.io

COPY --chmod=0755 start-shields.sh /usr/local/bin/start-shields

USER node

CMD ["/usr/local/bin/start-shields"]
