# ==========================================
# STAGE 1: Base Environment
# ==========================================
FROM node:26.15.1-alpine AS base

RUN apk update && apk upgrade && rm -rf /var/cache/apk/*
RUN mkdir -p /home/node/app && chown node:node /home/node/app
WORKDIR /home/node/app
USER node

COPY --chown=node package*.json ./

# ==========================================
# STAGE 2: Development Configuration
# ==========================================
FROM base AS development
RUN npm ci
COPY --chown=node . .
CMD [ "npm", "run", "dev" ]

# ==========================================
# STAGE 3: Production Build
# ==========================================
FROM development AS build
RUN npm run build
RUN npm prune --omit=dev

# ==========================================
# STAGE 4: Final Hardened Production Runtime
# ==========================================
FROM node:26.15.1-alpine AS production

RUN apk add --no-cache curl

WORKDIR /home/node/app
USER node

COPY public ./public
COPY database.sql .
COPY test-data.sql .
COPY --chown=node --from=build /home/node/app/node_modules ./node_modules
COPY --chown=node --from=build /home/node/app/dist ./dist

ENV HOST=0.0.0.0
ENV PORT=3000

CMD ["node", "dist/index.js"]
