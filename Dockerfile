# Backend Dockerfile
FROM node:18-alpine

WORKDIR /app

# Copy all package files (root + all workspaces)
COPY package*.json ./
COPY apps/backend/package*.json ./apps/backend/
COPY packages/shared-types/package*.json ./packages/shared-types/
COPY packages/db-client/package*.json ./packages/db-client/
COPY packages/rag-engine/package*.json ./packages/rag-engine/

# Install all dependencies
RUN npm install

# Copy all source code
COPY apps/backend ./apps/backend
COPY packages ./packages
COPY tsconfig.json ./

# Build packages first, then backend
RUN npm run build --workspace=@aaas/shared-types && \
    npm run build --workspace=@aaas/db-client && \
    npm run build --workspace=@aaas/rag-engine && \
    npm run build --workspace=@aaas/backend

# Expose port
EXPOSE 4000

# Start server from the backend directory
WORKDIR /app/apps/backend
CMD ["node", "dist/src/server.js"]
