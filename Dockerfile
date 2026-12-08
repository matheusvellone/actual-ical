ARG NODE_VERSION=22.14.0

# better-sqlite3 may need to compile from source (node-gyp) on alpine/musl,
# so the stages that run `npm ci` get the toolchain. The final image does not.
FROM node:${NODE_VERSION}-alpine AS deps-base
RUN apk add --no-cache python3 make g++

FROM deps-base AS builder
WORKDIR /app

COPY package*.json ./
RUN npm ci

COPY . .
RUN npm run build

FROM deps-base AS prod-deps
WORKDIR /app

COPY package*.json ./
RUN npm ci --omit=dev

FROM node:${NODE_VERSION}-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV ACTUAL_SYNC_YEARS=1

COPY package*.json ./
COPY --from=prod-deps /app/node_modules ./node_modules
COPY --from=builder /app/dist ./dist

HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://localhost:${PORT:-3000}/healthcheck || exit 1

EXPOSE ${PORT:-3000}

CMD ["node", "dist/src/bin/server.js"]
