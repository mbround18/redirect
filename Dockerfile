# Specify the Rust version
ARG RUST_VERSION=1.100.1
FROM rust:${RUST_VERSION} AS base

RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/home/root/app/target \
    cargo install cargo-chef

# ----------------- #
# ---- Planner ---- #
# ----------------- #
FROM base AS planner
WORKDIR /app

COPY Cargo.toml Cargo.lock ./
COPY src/ src/

RUN cargo chef prepare --recipe-path recipe.json

# ----------------- #
# ---- Builder ---- #
# ----------------- #
FROM base AS builder
WORKDIR /app

COPY --from=planner /app/recipe.json recipe.json

RUN cargo chef cook --release --recipe-path recipe.json

COPY . .

RUN cargo build --profile release

# ----------------- #
# ---- Runtime ---- #
# ----------------- #
# Distroless (glibc + libgcc, no shell or package manager) keeps the CVE
# surface small; must match the Debian release of the rust builder image.
FROM gcr.io/distroless/cc-debian13:nonroot AS runtime
WORKDIR /app

COPY --from=builder /app/target/release/redirect /usr/local/bin/redirect

USER nonroot

EXPOSE 8080

ENTRYPOINT ["/usr/local/bin/redirect"]
