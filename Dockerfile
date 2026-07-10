# ---- Build Angular app ----
FROM node:22.22.3-bookworm AS build

WORKDIR /app

RUN corepack enable && corepack prepare pnpm@10.34.4 --activate

COPY package.json pnpm-lock.yaml ./
RUN pnpm install --frozen-lockfile

COPY . .
RUN pnpm run build

# ---- Serve with nginx on Cloud Run ----
FROM nginx:1.27-alpine

# Cloud Run expects the container to listen on $PORT (we use 8080)
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist/realworld-angular/browser /usr/share/nginx/html

EXPOSE 8080

CMD ["nginx", "-g", "daemon off;"]
