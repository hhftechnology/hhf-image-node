# Adapted from 11notes/docker-node (MIT); see LICENSE and PROVENANCE.md.
ARG BASE_IMAGE
ARG GO_IMAGE
FROM node@sha256:deb5d6677935319519001805859a80efb24b45a7e9e291f574809f3b938eba6f AS runtime
USER 0
# Source-built upstream ARM64 images omit /usr/local/LICENSE. Preserve the signed release notice.
COPY LICENSES/node-v24.24.0-LICENSE /tmp/node-release-LICENSE
ADD https://registry.npmjs.org/pnpm/-/pnpm-10.30.3.tgz /tmp/pnpm.tgz
RUN set -eux; echo 'c961d1e0a2d8e354ecaa5166b822516668b7f44cb5bd95122d590dd81922f606f5473b6d23ec4a5be05e7fcd18e8488d47d978bbe981872f1145d06e9a740017  /tmp/pnpm.tgz' | sha512sum -c -; mkdir -p /out/lib/pnpm /out/bin /out/lib64 /out/share/licenses /out/fs/node/var /out/fs/node/run; tar -xzf /tmp/pnpm.tgz --strip-components=1 -C /out/lib/pnpm; cp /usr/local/bin/node /out/bin/node; cp -L /lib/ld-musl-*.so.1 /out/lib64/; cp -L /usr/lib/libstdc++.so.6 /usr/lib/libgcc_s.so.1 /out/lib64/; echo '0d3371e921ea91519c5fb046f169eb2fb3ac3a9cee53d06a7e87604425dc491b  /tmp/node-release-LICENSE' | sha256sum -c -; if [ -e /usr/local/LICENSE ]; then cmp /tmp/node-release-LICENSE /usr/local/LICENSE; fi; cp /tmp/node-release-LICENSE /out/share/licenses/node-LICENSE; test -f /out/lib/pnpm/LICENSE; test "$(node --version)" = v24.24.0

FROM ${GO_IMAGE} AS entrypoint
USER 0
COPY build/entrypoint/main.go /tmp/entrypoint.go
RUN CGO_ENABLED=0 GOTOOLCHAIN=local go build -trimpath -ldflags='-s -w' -o /entrypoint /tmp/entrypoint.go

FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="HHF Node" org.opencontainers.image.version="24.24.0" org.opencontainers.image.licenses="MIT"
ENV APP_IMAGE=hhftechnology/node APP_NAME=node APP_VERSION=24.24.0 APP_ROOT=/node XDG_CONFIG_HOME=/node/run HOME=/node/run LD_LIBRARY_PATH=/usr/lib CI=true
COPY --from=runtime /out/bin/node /usr/local/bin/node
COPY --from=runtime /out/lib/pnpm /usr/local/lib/pnpm
COPY --from=runtime /out/lib64/ld-musl-*.so.1 /lib/
COPY --from=runtime /out/lib64/libstdc++.so.6 /out/lib64/libgcc_s.so.1 /usr/lib/
COPY --from=runtime /out/share/licenses /usr/share/licenses/node
COPY --from=runtime --chown=1000:1000 /out/fs/ /
COPY --from=entrypoint /entrypoint /usr/local/bin/entrypoint
COPY LICENSE /usr/share/licenses/hhf-node/LICENSE
USER 1000:1000
ENTRYPOINT ["/usr/local/bin/entrypoint"]
