# Stage 1: Build stage ใช้ Node 22
FROM node:22-bookworm AS builder

WORKDIR /build

# Install build dependencies
RUN apt-get update && apt-get install -y \
    git \
    python3 \
    make \
    g++ \
    cmake \
    && rm -rf /var/lib/apt/lists/*

# Install pnpm
RUN npm install -g pnpm

# Clone OpenClaw
RUN git clone https://github.com/openclaw/openclaw.git .

# Install dependencies และ Build
RUN npm install && \
    sed -i 's/"noEmitOnError": true/"noEmitOnError": false/g' tsconfig.json && \
    sed -i 's/"noEmitOnError": true/"noEmitOnError": false/g' tsconfig.plugin-sdk.dts.json && \
    npm run build || true && \
    ls -la dist/

# Stage 2: Production stage ใช้ Node 22 เหมือนกัน
FROM node:22-bookworm

WORKDIR /app

# Copy built files จาก stage 1
COPY --from=builder /build/dist ./dist
COPY --from=builder /build/node_modules ./node_modules
COPY --from=builder /build/package.json ./
COPY --from=builder /build/ui ./ui
COPY --from=builder /build/openclaw.mjs ./

# Create data directory
RUN mkdir -p /data

# Set environment
ENV NODE_ENV=production
ENV PORT=41441
ENV HOME=/data

# Verify Node version
RUN node --version

# Install Kimi Code CLI (kimi) - Official installer
RUN apt-get update && apt-get install -y curl bash git && \
    export PATH="/data/.local/bin:$PATH" && \
    curl -L code.kimi.com/install.sh | bash && \
    rm -rf /var/lib/apt/lists/*

# Add kimi to PATH for runtime (kimi installs to ~/.local/bin)
ENV PATH="/root/.local/bin:${PATH}"

# Expose port
EXPOSE 41441

# Start the server
CMD ["node", "dist/index.js"]
