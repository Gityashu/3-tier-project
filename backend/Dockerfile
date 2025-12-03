# Build stage
FROM node:18-alpine AS builder
WORKDIR /app
COPY package*.json ./
#RUN npm ci --only=production
RUN npm install --no-audit --prefer-offline --no-fund \
  && npm cache clean --force
# Production stage
FROM node:18-alpine
WORKDIR /app

COPY --from=builder /app/node_modules ./node_modules
COPY . .

EXPOSE 5050

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD node -e "require('http').get('http://localhost:5050/health', (r) => {if (r.statusCode !== 200) throw new Error(r.statusCode)})"

CMD ["npm", "start"]