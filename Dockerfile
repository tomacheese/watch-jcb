FROM ghcr.io/pnpm/pnpm:12.28.0-alpine AS pnpm

FROM node:26-alpine AS base

ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME/bin:$PATH"

COPY --from=pnpm /opt/pnpm /opt/pnpm
RUN ln -s /opt/pnpm/pnpm /usr/local/bin/pnpm

WORKDIR /app

COPY pnpm-lock.yaml package.json pnpm-workspace.yaml ./

RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm fetch

# 全依存をインストールして TypeScript をコンパイルする
FROM base AS builder

RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm install --frozen-lockfile --offline

COPY tsconfig.json tsconfig.build.json ./
COPY src src

RUN pnpm run build

# 本番依存のみをインストールする
# pnpm fetch が全依存の仮想ストアを node_modules に作るため、消してから --prod で入れ直す
FROM base AS prod-deps

RUN --mount=type=cache,id=pnpm,target=/pnpm/store \
  rm -rf node_modules && pnpm install --frozen-lockfile --offline --prod

# 実行用イメージ。pnpm・TypeScript・ソースは含めず、コンパイル済み JS を node で実行する
FROM node:26-alpine AS runner

# hadolint ignore=DL3018
RUN apk update && \
  apk upgrade && \
  apk add --update --no-cache tzdata && \
  cp /usr/share/zoneinfo/Asia/Tokyo /etc/localtime && \
  echo "Asia/Tokyo" > /etc/timezone && \
  apk del tzdata

WORKDIR /app

COPY --from=prod-deps /app/node_modules ./node_modules
COPY --from=builder /app/dist ./dist

ENV NODE_ENV=production
ENV CONFIG_PATH=/data/config.json
ENV NOTIFIED_PATH=/data/notified.json

COPY entrypoint.sh .
RUN chmod +x entrypoint.sh

VOLUME [ "/data" ]

ENTRYPOINT [ "/app/entrypoint.sh" ]
