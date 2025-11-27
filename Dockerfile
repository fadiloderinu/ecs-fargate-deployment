# Build stage
FROM node:18-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm install

# Production stage
FROM node:18-alpine
WORKDIR /app
RUN mkdir -p /data && chmod 777 /data
COPY --from=builder /app/node_modules ./node_modules
COPY . .
ENV SQLITE_DB_PATH=/data/db.sqlite
EXPOSE 3000
CMD ["npm", "start"]
