# Implementation Plan

This plan implements a Docker containerization solution for InfoCentral, a legacy 1996 Windows personal information manager (PIM), using LinuxServer's Webtop with WINE to provide browser-based access to the application.

## Context

**Goal:** Create a Docker container that runs InfoCentral 7.0.2 in a browser-accessible Linux desktop environment using WINE for Windows application emulation.

**Current State:**
- `/home/josh/p/src/github.com/jfyne/infocentral/Dockerfile` - Empty placeholder file (1 byte)
- `/home/josh/p/src/github.com/jfyne/infocentral/SetupIC.zip` - InfoCentral 7.0.2 installation (83 files, 8.5 MB uncompressed)
- `/home/josh/p/src/github.com/jfyne/infocentral/WPIC_fixed.zip` - Patched executable for modern Windows compatibility

**Key Technical Decisions:**
1. **Base Image:** `linuxserver/webtop:ubuntu-xfce` - Ubuntu-based for better WINE compatibility and apt package management
2. **WINE:** winehq-stable from official WineHQ repository
3. **Access Ports:** 3000 (HTTP), 3001 (HTTPS)
4. **Desktop Integration:** XFCE desktop shortcut for easy application launch

**Architecture:**
```
Browser (localhost:3000/3001)
    |
    v
[Webtop Container]
    |-- KasmVNC (browser rendering)
    |-- XFCE Desktop Environment
    |-- WINE (Windows emulation)
    |-- InfoCentral 7.0.2
    |-- Persistent /config volume
```

## Task List

- [x] **Create the Dockerfile** (`/home/josh/p/src/github.com/jfyne/infocentral/Dockerfile`)
  - Base image: `linuxserver/webtop:ubuntu-xfce`
  - Enable 32-bit architecture with `dpkg --add-architecture i386`
  - Install prerequisites: wget, software-properties-common, gnupg2, unzip
  - Add WineHQ repository and GPG key
  - Install winehq-stable package
  - Create `/opt/infocentral` directory
  - Copy and extract SetupIC.zip to `/opt/infocentral`
  - Copy and extract WPIC_fixed.zip, rename original WPIC.EXE, replace with fixed version
  - Create desktop shortcut in `/defaults/Desktop/InfoCentral.desktop`
  - Expose ports 3000 and 3001
  - Configure /config volume

- [x] **Create docker-compose.yml** (`/home/josh/p/src/github.com/jfyne/infocentral/docker-compose.yml`)
  - Service name: infocentral
  - Build context: current directory
  - Environment variables: PUID, PGID, TZ, PASSWORD (optional)
  - Volume mapping: `./config:/config`
  - Port mappings: 3000:3000, 3001:3001
  - shm_size: 1gb (required for browser rendering)
  - restart: unless-stopped

- [x] **Create startup script for WINE initialization** (`/home/josh/p/src/github.com/jfyne/infocentral/scripts/init-wine.sh`)
  - Initialize WINE prefix on first run
  - Set WINEARCH=win32 for 32-bit compatibility
  - Copy custom font (WPICFONT.FON) to WINE fonts directory
  - Set appropriate file permissions
  - Ensure desktop shortcut is copied to /config/Desktop/

- [x] **Create .dockerignore file** (`/home/josh/p/src/github.com/jfyne/infocentral/.dockerignore`)
  - Exclude: config/, docs/, .git/, *.md, .claude/

- [x] **Create README.md with usage instructions** (`/home/josh/p/src/github.com/jfyne/infocentral/README.md`)
  - Project description
  - Prerequisites (Docker, Docker Compose)
  - Build and run instructions
  - Access URLs (http://localhost:3000, https://localhost:3001)
  - Configuration options (environment variables)
  - Troubleshooting section for WINE issues
  - Data persistence notes

- [x] **Test the container build and functionality**
  - Build with `docker-compose build`
  - Run with `docker-compose up -d`
  - Verify browser access works
  - Verify InfoCentral launches via desktop shortcut
  - Verify data persistence in /config volume

## Implementation Details

### Dockerfile Structure

```dockerfile
# /home/josh/p/src/github.com/jfyne/infocentral/Dockerfile
FROM linuxserver/webtop:ubuntu-xfce

# Enable 32-bit architecture
RUN dpkg --add-architecture i386

# Install prerequisites
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        wget software-properties-common gnupg2 unzip && \
    rm -rf /var/lib/apt/lists/*

# Add WineHQ repository
RUN mkdir -pm755 /etc/apt/keyrings && \
    wget -O /etc/apt/keyrings/winehq-archive.key https://dl.winehq.org/wine-builds/winehq.key && \
    . /etc/os-release && \
    wget -NP /etc/apt/sources.list.d/ "https://dl.winehq.org/wine-builds/ubuntu/dists/${VERSION_CODENAME}/winehq-${VERSION_CODENAME}.sources" && \
    apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --install-recommends winehq-stable && \
    rm -rf /var/lib/apt/lists/*

# Install InfoCentral
RUN mkdir -p /opt/infocentral
COPY SetupIC.zip WPIC_fixed.zip /tmp/
RUN unzip /tmp/SetupIC.zip -d /opt/infocentral && \
    unzip /tmp/WPIC_fixed.zip -d /tmp/ && \
    mv /opt/infocentral/WPIC.EXE /opt/infocentral/WPIC_original.EXE && \
    mv /tmp/WPIC_fixed.EXE /opt/infocentral/WPIC.EXE && \
    rm /tmp/*.zip

# Desktop shortcut (note: use /defaults for LinuxServer containers)
RUN mkdir -p /defaults/Desktop && \
    printf '[Desktop Entry]\nType=Application\nName=InfoCentral\nExec=wine /opt/infocentral/WPIC.EXE\nIcon=wine\nTerminal=false\nCategories=Office;\n' \
    > /defaults/Desktop/InfoCentral.desktop && \
    chmod +x /defaults/Desktop/InfoCentral.desktop

EXPOSE 3000 3001
VOLUME /config
```

### Important Notes

1. **LinuxServer Container Defaults:** The `/defaults` directory is copied to `/config` on first run, so desktop shortcuts should be placed in `/defaults/Desktop/`

2. **WINE 32-bit Prefix:** InfoCentral is a 32-bit Windows application. The startup script should initialize a 32-bit WINE prefix:
   ```bash
   WINEARCH=win32 WINEPREFIX=/config/.wine32 wineboot
   ```

3. **Custom Font:** The WPICFONT.FON file should be copied to the WINE fonts directory for proper rendering

4. **Database Persistence:** InfoCentral stores `.ica` files; users should save databases to `/config` for persistence

## Refs

- Research document: `/home/josh/p/src/github.com/jfyne/infocentral/docs/research/2025-12-09-infocentral-docker-webtop.md`
- LinuxServer Webtop: https://docs.linuxserver.io/images/docker-webtop/
- WineHQ Ubuntu Installation: https://wiki.winehq.org/Ubuntu
- InfoCentral source: https://macros.koenecke.us/InfoCentral/

---

### Critical Files for Implementation

- `/home/josh/p/src/github.com/jfyne/infocentral/Dockerfile` - Main container definition to implement (currently empty)
- `/home/josh/p/src/github.com/jfyne/infocentral/SetupIC.zip` - InfoCentral installation archive (83 files including WPIC.EXE, DLLs, templates)
- `/home/josh/p/src/github.com/jfyne/infocentral/WPIC_fixed.zip` - Patched executable for modern compatibility
- `/home/josh/p/src/github.com/jfyne/infocentral/docs/research/2025-12-09-infocentral-docker-webtop.md` - Detailed research with tested Dockerfile template
