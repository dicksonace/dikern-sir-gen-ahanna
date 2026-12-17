# Builds the admin site, then serves it, the landing site, the APK and the API over HTTPS.
# Build context: the repo root.
FROM node:22-alpine AS admin
WORKDIR /web
COPY web/package.json web/package-lock.json ./
RUN npm ci
COPY web/ ./
ARG VITE_API_URL=https://api.sirgenahanna.com
ENV VITE_API_URL=$VITE_API_URL
RUN npm run build -- --base /

FROM caddy:2-alpine
COPY deploy/caddy/Caddyfile /etc/caddy/Caddyfile
COPY site/ /srv/site/
# Caddy only needs to see which files exist; PHP runs in the app container.
COPY backend/public/ /var/www/html/public/
COPY --from=admin /web/dist/ /srv/admin/
