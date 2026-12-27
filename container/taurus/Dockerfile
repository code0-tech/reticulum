ARG RETICULUM_IMAGE_TAG=local
ARG RUST_TAG=$RETICULUM_IMAGE_TAG

FROM ghcr.io/code0-tech/reticulum/ci-builds/rust:$RUST_TAG AS chef
WORKDIR /taurus

FROM chef AS planner
COPY projects/taurus .
RUN cargo chef prepare --recipe-path recipe.json --bin taurus

FROM chef AS builder
COPY --from=planner /taurus/recipe.json recipe.json
RUN cargo chef cook --release --recipe-path recipe.json -p taurus

COPY projects/taurus .
RUN cargo build --release -p taurus

FROM alpine:3.24

RUN apk --update add libc6-compat
COPY --from=builder /taurus/target/release/taurus /taurus

ARG RETICULUM_IMAGE_TAG=local
ENV TAURUS_VERSION=$RETICULUM_IMAGE_TAG

CMD ["/taurus"]
