# syntax=docker/dockerfile:1.7

FROM node:22-bookworm-slim AS dashboard-build
ENV CI=1 \
    PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
WORKDIR /app/dashboard-react

COPY dashboard-react/package*.json ./
RUN npm ci --no-audit --no-fund

COPY dashboard-react/ ./
RUN npm run build

FROM nginx:1.27-alpine AS web
COPY docker/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=dashboard-build /app/dashboard-react/dist/ /usr/share/nginx/html/
RUN set -eux; \
    printf '[]\n' > /usr/share/nginx/html/recordings.json; \
    mkdir -p /usr/share/nginx/html/audio /usr/share/nginx/html/analysis
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
