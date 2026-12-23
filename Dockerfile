# The first stage builds the operator with a released Limen; the second holds
# only its native binary and OpenSSL.
#   docker build -t limen-sandbox-operator:dev .
FROM debian:trixie AS build
ARG LIMEN_VERSION=0.9.12
RUN apt-get update && apt-get install -y --no-install-recommends \
      gcc libc6-dev libssl-dev ca-certificates curl git \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /limen
RUN deb=limen_${LIMEN_VERSION}_$(dpkg --print-architecture).deb \
    && base=https://github.com/AlfonsoCampodonico/homebrew-limen/releases/download/v${LIMEN_VERSION} \
    && curl -fsSLO "$base/$deb" \
    && curl -fsSLO "$base/SHA256SUMS" \
    && grep "  $deb\$" SHA256SUMS | sha256sum -c - \
    && apt-get update && apt-get install -y --no-install-recommends "./$deb" \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY limen.toml limen.lock main.lmn ./
COPY packages packages
RUN limen build main.lmn -o /sandbox-operator

FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends libssl3 \
    && rm -rf /var/lib/apt/lists/*
COPY --from=build /sandbox-operator /usr/local/bin/sandbox-operator
USER 65532:65532
ENTRYPOINT ["/usr/local/bin/sandbox-operator"]
