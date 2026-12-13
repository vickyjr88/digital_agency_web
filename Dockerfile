# Stage 1: Build
FROM node:22-alpine as build
WORKDIR /app
COPY package*.json ./
RUN npm install --legacy-peer-deps
COPY . .

# Accept API URL as build argument
ARG VITE_API_URL=${VITE_API_URL}
ENV VITE_API_URL=${VITE_API_URL}

# Catalogue snapshot for /sitemap.xml and /llms-full.txt if the API is down at runtime.
RUN node scripts/write-seo-fallbacks.mjs || echo "SEO API unreachable; keeping static fallbacks"
RUN npm run build

# Stage 2: Serve
FROM nginx:alpine
ARG VITE_API_URL
ENV VITE_API_URL=${VITE_API_URL}
COPY --from=build /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/dexter.template.conf
COPY docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh
EXPOSE 80
ENTRYPOINT ["/docker-entrypoint.sh"]
