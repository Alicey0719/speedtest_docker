# syntax=docker/dockerfile:1
#
# speedtest.alicey.dev — LibreSpeed speedtest-go + the speedtest frontend in assets/.
#
# speedtest-go is built from a pinned release tag with a current Go toolchain,
# rather than using the upstream release binary (built with an older Go) or the
# upstream image (only a moving `:master` tag). Rebuilding with a newer golang
# image is how Go standard-library security fixes reach this service.
# settings.toml is not baked in: mount it at /app/settings.toml (see
# settings.example.toml; the Kubernetes one is in mond-k8s-manifests/alicey-speedtest/).

# ---- build stage -----------------------------------------------------------
# Docker Official Images mirror on Amazon ECR Public (same digests as Docker
# Hub). Anonymous Docker Hub pulls from GitHub runners fail with 429.
FROM public.ecr.aws/docker/library/golang:1.27.5-alpine3.24 AS build

# renovate: datasource=git-tags depName=https://github.com/librespeed/speedtest-go
ARG SPEEDTEST_GO_VERSION=v1.1.6
ARG SPEEDTEST_GO_COMMIT=7bbfadeeed710500752496f952bbcfb66ab3bdb9

RUN apk add --no-cache git
WORKDIR /src
# Clone the tag, then refuse to build unless it is the expected commit
# (guards against a moved or re-pointed tag).
RUN git clone --depth 1 --branch "${SPEEDTEST_GO_VERSION}" \
        https://github.com/librespeed/speedtest-go.git . \
 && test "$(git rev-parse HEAD)" = "${SPEEDTEST_GO_COMMIT}"

# Static binary, module checksums verified against go.sum, no toolchain switch.
ENV CGO_ENABLED=0 GOTOOLCHAIN=local GOFLAGS=-mod=readonly
RUN go build -trimpath -buildvcs=false -ldflags "-s -w" -o /out/speedtest .

# ---- runtime stage ---------------------------------------------------------
FROM scratch

LABEL org.opencontainers.image.source="https://github.com/Alicey0719/speedtest_docker" \
      org.opencontainers.image.description="LibreSpeed speedtest-go with the speedtest.alicey.dev frontend" \
      org.opencontainers.image.licenses="LGPL-3.0-only"

WORKDIR /app
COPY --from=build /out/speedtest /app/speedtest
COPY assets/ /app/assets/

# Non-root. Nothing is written at runtime when database_type="none", so the
# root filesystem can be read-only.
USER 12345:12345
EXPOSE 8989

ENTRYPOINT ["/app/speedtest", "-c", "/app/settings.toml"]
