# 🤖 คู่มือติดตั้ง Kimi Code CLI ใน OpenClaw Container

## ⚡ ติดตั้งอย่างรวดเร็ว

หลังจาก container รันแล้ว รันคำสั่งนี้ครั้งเดียว:

```bash
# ติดตั้ง Kimi + สร้าง symlink
docker exec openclaw-git bash -c 'export PATH="/data/.local/bin:$PATH" && curl -L code.kimi.com/install.sh | bash' && \
docker exec openclaw-git ln -sf /data/.local/bin/kimi /usr/local/bin/kimi && \
docker exec openclaw-git ln -sf /data/.local/bin/kimi-cli /usr/local/bin/kimi-cli && \
docker exec openclaw-git kimi --version
```

---

## 📋 ขั้นตอนแบบละเอียด

### 1. ติดตั้ง Kimi ผ่าน Official Installer

```bash
docker exec openclaw-git bash -c 'export PATH="/data/.local/bin:$PATH" && curl -L code.kimi.com/install.sh | bash'
```

**สิ่งที่ติดตั้ง:**
- `uv` - Python package manager
- `uvx` - Python tool runner
- `kimi` - Kimi Code CLI
- `kimi-cli` - Kimi CLI tool

### 2. สร้าง Symlink (สำคัญ!)

```bash
# สร้าง symlink ให้ใช้งานได้ทั่วทั้ง container
docker exec openclaw-git ln -sf /data/.local/bin/kimi /usr/local/bin/kimi
docker exec openclaw-git ln -sf /data/.local/bin/kimi-cli /usr/local/bin/kimi-cli
```

### 3. ตรวจสอบการติดตั้ง

```bash
docker exec openclaw-git kimi --version
# Output: kimi, version 1.12.0
```

---

## 🔧 การใช้งาน Kimi

### จาก Host (เครื่องหลัก)

```bash
# ดู version
docker exec openclaw-git kimi --version

# ดู help
docker exec openclaw-git kimi --help

# รัน Kimi TUI
docker exec -it openclaw-git kimi
```

### จากภายใน Container

```bash
# เข้าไปใน container
docker exec -it openclaw-git bash

# ใช้งาน Kimi ได้เลย
kimi --help
kimi
```

---

## 🐛 แก้ไขปัญหา

### ปัญหา: `kimi: command not found`

**สาเหตุ:** ยังไม่ได้สร้าง symlink หรือติดตั้งไม่สมบูรณ์

**แก้ไข:**
```bash
# ตรวจสอบว่าติดตั้งที่ไหน
docker exec openclaw-git ls -la /data/.local/bin/

# สร้าง symlink ใหม่
docker exec openclaw-git ln -sf /data/.local/bin/kimi /usr/local/bin/kimi
```

### ปัญหา: `uv not found after installation`

**สาเหตุ:** PATH ไม่ถูกต้องตอนติดตั้ง

**แก้ไข:**
```bash
# ติดตั้งใหม่โดยระบุ PATH ชัดเจน
docker exec openclaw-git bash -c '
  export PATH="/data/.local/bin:$PATH" && \
  curl -L code.kimi.com/install.sh | bash
'
```

### ปัญหา: Permission Denied

**แก้ไข:**
```bash
# ให้สิทธิ์ execute
docker exec openclaw-git chmod +x /data/.local/bin/kimi
docker exec openclaw-git chmod +x /data/.local/bin/kimi-cli
```

---

## 📁 ตำแหน่งไฟล์ Kimi

| ไฟล์ | ตำแหน่ง | คำอธิบาย |
|------|---------|----------|
| `kimi` | `/data/.local/bin/kimi` | Main executable |
| `kimi-cli` | `/data/.local/bin/kimi-cli` | CLI tool |
| `uv` | `/data/.local/bin/uv` | Python package manager |
| `uvx` | `/data/.local/bin/uvx` | Python tool runner |
| Config | `/data/.openclaw/` | OpenClaw config (shared) |

---

## 💡 เคล็ดลับ

### บันทึกการตั้งค่า Kimi

หากต้องการให้ Kimi คงอยู่หลัง restart container:
```bash
# Commit changes ไปยัง image
docker commit openclaw-git openclaw-git:latest

# หรือเพิ่มคำสั่งติดตั้ง Kimi ใน Dockerfile
```

### ใช้งานร่วมกับ OpenClaw

Kimi สามารถใช้งานร่วมกับ OpenClaw ได้โดย:
```bash
# จากใน container
kimi "/data"  # เปิด Kimi ที่ data directory
```

---

## 📚 References

- Kimi Official: https://code.kimi.com
- Kimi Docs: https://docs.kimi.com
- ติดตั้งบนระบบอื่น: `curl -L code.kimi.com/install.sh | bash`
