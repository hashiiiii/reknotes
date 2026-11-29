FROM oven/bun:1.4.5-slim@sha256:b780593f3e10918cbdaec3d5a08d52224b9198069a65eb47812085c2ec007643 AS base
# The pinned Bun image predates available Debian security fixes for apt and zlib.
RUN apt-get update && apt-get upgrade --yes && rm -rf /var/lib/apt/lists/*

# The remote app uses Cloudflare for embeddings. The CPU runtime is included in the ONNX package.
ARG ONNXRUNTIME_NODE_INSTALL=skip

FROM base AS build
WORKDIR /app

# Install dependencies before copying source so source edits can reuse this layer.
COPY package.json bun.lock ./
RUN bun install --frozen-lockfile

COPY src/ src/
COPY public/ public/
COPY scripts/ scripts/

RUN bun run build

# A separate stage keeps build-only dependencies out of the runtime image.
FROM base
WORKDIR /app
RUN chown bun:bun /app
USER bun

COPY --chown=bun:bun package.json bun.lock ./
RUN bun install --frozen-lockfile --production

COPY --from=build /app/dist dist/

COPY public/ public/
COPY src/ src/
COPY scripts/ scripts/
COPY drizzle.config.ts ./

EXPOSE 3000

CMD ["bun", "run", "src/index.ts"]
