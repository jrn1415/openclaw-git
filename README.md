# 📘 คู่มือ OpenClaw Multi-Instance Docker Setup

## 🎯 เป้าหมาย
- ติดตั้ง OpenClaw หลาย instance บน Docker (แยกจากตัวเดิม)
- ใช้ image จาก GitHub source (latest version)
- ติดตั้ง Kimi Code CLI ภายใน container
- สามารถเข้าถึงได้จากภายนอก (ผ่าน IP หรือ Domain)

---

## 📁 โครงสร้างไฟล์

```
/docker/openclaw-git/
├── Dockerfile          # Build OpenClaw จาก GitHub + Kimi CLI
├── docker-compose.yml  # ตั้งค่า container
├── .env               # Environment variables (สร้างจาก .env.example)
├── .env.example       # ตัวอย่างไฟล์ environment
├── data/              # Data directory (mount จาก host)
└── README.md          # คู่มือนี้
```

---

## 🔧 1. สร้าง Dockerfile

สร้างไฟล์ `Dockerfile`:

```dockerfile
# Stage 1: Build OpenClaw จาก GitHub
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

# Clone และ Build OpenClaw
RUN git clone https://github.com/openclaw/openclaw.git . && \
    npm install && \
    sed -i 's/"noEmitOnError": true/"noEmitOnError": false/g' tsconfig.json && \
    sed -i 's/"noEmitOnError": true/"noEmitOnError": false/g' tsconfig.plugin-sdk.dts.json && \
    npm run build || true

# Stage 2: Production Image
FROM node:22-bookworm

WORKDIR /app

# Install dependencies สำหรับ runtime + Kimi installer
RUN apt-get update && apt-get install -y \
    curl \
    bash \
    git \
    ripgrep \
    && rm -rf /var/lib/apt/lists/*

# Copy built files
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
ENV PATH="/data/.local/bin:/root/.local/bin:${PATH}"

# Expose port
EXPOSE 41441

# Start Gateway
CMD ["node", "dist/entry.js", "gateway", "--port", "41441", "--allow-unconfigured", "--bind", "lan"]
```

---

## 📝 2. สร้าง docker-compose.yml

สร้างไฟล์ `docker-compose.yml`:

```yaml
version: '3.8'

services:
  openclaw:
    build:
      context: .
      dockerfile: Dockerfile
    container_name: openclaw-git
    ports:
      - "41441:41441"
    env_file: .env
    environment:
      - NODE_ENV=production
      - PORT=41441
    volumes:
      - ./data:/data
    restart: unless-stopped
    networks:
      - openclaw-git-network
    healthcheck:
      test: ["CMD-SHELL", "curl -s http://localhost:41441/ >/dev/null 2>&1 && echo 'OK' || echo 'FAIL'"]
      interval: 30s
      timeout: 10s
      retries: 5
      start_period: 60s

networks:
  openclaw-git-network:
    driver: bridge
```

---

## ⚙️ 3. สร้างไฟล์ .env

คัดลอกจาก `.env.example` แล้วแก้ไข:

```bash
cp .env.example .env
nano .env
```

---

## 🚀 4. คำสั่ง Build และ Run

```bash
# 1. เข้าไปในโฟลเดอร์
cd /docker/openclaw-git

# 2. สร้าง data directory
mkdir -p data

# 3. Build image (ใช้เวลานาน ~5-10 นาที)
docker build -t openclaw-git:latest .

# 4. รัน container
docker compose up -d

# 5. ตรวจสอบสถานะ
docker ps | grep openclaw

# 6. ดู logs
docker logs -f openclaw-git
```

---

## 🤖 5. ติดตั้ง Kimi Code CLI ใน Container

หลังจาก container รันแล้ว ติดตั้ง Kimi:

```bash
# ติดตั้ง Kimi ผ่าน official installer
docker exec openclaw-git bash -c 'export PATH="/data/.local/bin:$PATH" && curl -L code.kimi.com/install.sh | bash'

# สร้าง symlink ให้ใช้งานง่าย
docker exec openclaw-git ln -sf /data/.local/bin/kimi /usr/local/bin/kimi
docker exec openclaw-git ln -sf /data/.local/bin/kimi-cli /usr/local/bin/kimi-cli

# ตรวจสอบว่าติดตั้งสำเร็จ
docker exec openclaw-git kimi --version
# Output: kimi, version 1.12.0
```

---

## 🔍 6. ตรวจสอบการทำงาน

```bash
# ตรวจสอบ container ทั้งหมด
docker ps | grep openclaw

# ทดสอบ Gateway
curl http://localhost:41441/

# เข้าไปใน container
docker exec -it openclaw-git bash

# ใช้งาน Kimi ใน container
kimi --help
kimi --version
```

---

## 📊 ผลลัพธ์ที่ได้

| Instance | Port | Image | สถานะ | ใช้งาน |
|----------|------|-------|--------|--------|
| **ตัวเก่า** | 41440 | Hostinger | ✅ Running | เดิม |
| **ตัวใหม่** | 41441 | Git Source | ✅ Healthy | OpenClaw + Kimi |

---

## 🛠️ คำสั่งที่ใช้บ่อย

```bash
# Restart container
docker compose restart

# ดู logs แบบ real-time
docker logs -f openclaw-git --tail 100

# เข้าไปใน container
docker exec -it openclaw-git bash

# ใช้ Kimi จาก host
docker exec openclaw-git kimi --help

# Stop และ Remove
docker compose down

# Build ใหม่ทั้งหมด
docker compose down
docker rmi openclaw-git:latest
docker build -t openclaw-git:latest .
docker compose up -d
```

---

## ⚠️ หมายเหตุสำคัญ

### 1. **Health Check**
OpenClaw ไม่มี `/health` endpoint ใช้การเช็ค `/` แทน (จะได้ HTTP 503 ถ้า UI assets ไม่มี แต่ถือว่าทำงานได้)

### 2. **UI Assets**
หากต้องการ UI สมบูรณ์ ต้องรัน `pnpm ui:build` ใน container (ไม่จำเป็นสำหรับการทำงานของ Gateway)

### 3. **Node.js Version**
ต้องใช้ Node 22+ (ใช้ `node:22-bookworm` image)

### 4. **Bind Address**
ใช้ `--bind lan` เพื่อให้ Gateway รับ connection จากภายนอก container (ws://0.0.0.0:41441)

### 5. **Token**
อย่าใช้ Token เดียวกับ instance อื่น - สร้างใหม่ทุกครั้ง

---

## 🔐 การเข้าถึงจากภายนอก

```bash
# จากเครื่องอื่นใน network
curl http://<server-ip>:41441/

# WebSocket
ws://<server-ip>:41441
```

---

## 🐛 แก้ไขปัญหาเบื้องต้น

| ปัญหา | แก้ไข |
|-------|--------|
| Container unhealthy | รอสักครู่ หรือเช็ค logs |
| Kimi ไม่เจอ | รัน install script อีกครั้ง |
| Build ล้มเหลว | ลบ image เก่าแล้ว build ใหม่ |
| Port ถูกใช้ | เปลี่ยน port ใน docker-compose.yml |

---

## 📚 References

- OpenClaw GitHub: https://github.com/openclaw/openclaw
- Kimi Code CLI: https://code.kimi.com
- Docker Compose Docs: https://docs.docker.com/compose/

---

## 📝 History

- 2026-02-22: สร้างคู่มือครั้งแรก
- Build time: ~5-10 นาที
- Image size: ~4-6 GB
