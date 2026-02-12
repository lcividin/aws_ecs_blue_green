# Build stage
FROM node:20-alpine AS builder

WORKDIR /app

COPY package*.json ./
RUN npm ci

COPY . .
RUN npm run build

# Production stage
FROM nginx:alpine

COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Create script to inject runtime environment variables
RUN cat > /docker-entrypoint.d/40-inject-env.sh <<'EOF'
#!/bin/sh
set -e

TARGET_GROUP_VALUE="${TARGET_GROUP:-Unknown}"
METADATA_URI_VALUE="${ECS_CONTAINER_METADATA_URI_V4}"

echo "=== Injecting Environment Variables ==="
echo "TARGET_GROUP: ${TARGET_GROUP_VALUE}"
echo "Metadata URI: ${METADATA_URI_VALUE}"

# Create the env-config.js file
cat > /usr/share/nginx/html/env-config.js <<JSEOF
window.ENV = window.ENV || {};
window.ENV.TARGET_GROUP = "${TARGET_GROUP_VALUE}";
window.ENV.ECS_CONTAINER_METADATA_URI_V4 = "${METADATA_URI_VALUE}";
JSEOF

echo "=== env-config.js created ==="
cat /usr/share/nginx/html/env-config.js
echo "==================================="
EOF

RUN chmod +x /docker-entrypoint.d/40-inject-env.sh

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
