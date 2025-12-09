# Implementation Plan: Smaller Docker Image

**Status: COMPLETED (with pivot to WINE+noVNC approach)**

Originally planned DOSBox-X approach, but pivoted to lightweight WINE+noVNC after discovering DOSBox-X requires Windows installation media.

**Final Result:** Reduced from ~7GB to ~3.6GB (48% reduction) using WINE+noVNC without desktop environment.

## Context

### Current State
- Current image size: **6.99GB** using LinuxServer Webtop + WINE
- Image breakdown:
  - Webtop base (Ubuntu-XFCE + KasmVNC): ~2.5GB
  - WINE installation + 32-bit libraries: ~2.07GB
  - WINE prefix initialization: ~672MB
  - APT packages: ~701MB

### Target State
- DOSBox-X + noVNC browser access
- Target image size: **100-400MB** (17-57x smaller)
- DOS-based approach running Windows 3.1 or Windows 95

### InfoCentral Requirements (from research)
- 386 processor or higher
- 4 MB RAM
- Microsoft Windows 3.1 or later
- 5-9 MB hard disk space
- 32-bit Windows application (WPIC.EXE is 4.0MB)

### Key Files
- `/home/josh/p/src/github.com/jfyne/infocentral/Dockerfile` - Current WINE-based Dockerfile to replace
- `/home/josh/p/src/github.com/jfyne/infocentral/docker-compose.yml` - Docker Compose configuration
- `/home/josh/p/src/github.com/jfyne/infocentral/scripts/init-wine.sh` - Initialization script (will need replacement)
- `/home/josh/p/src/github.com/jfyne/infocentral/SetupIC.zip` - InfoCentral installation files
- `/home/josh/p/src/github.com/jfyne/infocentral/WPIC_fixed.zip` - Fixed executable for modern compatibility

### Reference Projects
- [shrizt/dosbox-x](https://hub.docker.com/r/shrizt/dosbox-x) - DOSBox-X Docker image with VNC
- [shrizt/docker-dosbox](https://github.com/Shrizt/docker-dosbox) - DOSBox Docker with VNC (pattern reference)
- [bebechien/docker-dosbox](https://github.com/bebechien/docker-dosbox) - noVNC DOSBox approach
- [DOSBox-X Windows 3.1 Guide](https://dosbox-x.com/wiki/Guide:Installing-Windows-3.1x)
- [DOSBox-X Windows 95 Guide](https://dosbox-x.com/wiki/Guide:Installing-Windows-95)

## What Was Implemented (WINE+noVNC Approach)

DOSBox-X approach was abandoned because it requires Windows 95 installation media.

### Files Created/Modified

- [x] `Dockerfile.novnc` - New lightweight Dockerfile using WINE + noVNC
- [x] `docker-compose.novnc.yml` - Docker Compose for noVNC approach
- [x] `docker/supervisord.conf` - Supervisor config for Xvfb, x11vnc, noVNC, WINE
- [x] `scripts/entrypoint.sh` - Updated for noVNC container
- [x] `README.md` - Updated with both deployment options

### Architecture (Implemented)

```
Browser (localhost:6080/vnc.html)
    |
    v
[Docker Container - ~3.6GB]
    |-- Supervisor (process manager)
    |     |-- Xvfb (virtual X server on :1)
    |     |-- openbox (minimal window manager)
    |     |-- x11vnc (VNC server on :5900)
    |     |-- websockify (noVNC on :6080)
    |     |-- WINE + InfoCentral 7.0.2
    |-- /data volume (user iBases)
```

## Original DOSBox-X Plan (Not Implemented)

The following was the original plan, preserved for reference if Windows installation media becomes available.

### Phase 1: Preparation and Testing Strategy

- [ ] **Determine Windows version to use**
  - Option A: Windows 3.1 + Win32s runtime (smallest footprint, ~100-200MB)
  - Option B: Windows 95 (native 32-bit, ~200-400MB)
  - Recommendation: Start with Windows 3.1 + Win32s, fall back to Windows 95 if needed
  - Note: InfoCentral's official requirement is "Windows 3.1 or later" but `WPIC_fixed.EXE` may require Win32 APIs

- [ ] **Acquire Windows installation media**
  - Windows 3.1 installation files (or ISO)
  - Win32s 1.30c runtime (if using Windows 3.1)
  - OR Windows 95 installation CD (ISO format)
  - Note: Consider abandonware sources for personal use; document licensing implications in README

- [ ] **Local testing of InfoCentral in DOSBox-X** (before Dockerizing)
  - Install DOSBox-X locally (`snap install dosbox-x` or from Debian trixie)
  - Create test HDD image with Windows 3.1 or 95
  - Verify InfoCentral launches and functions correctly
  - Document any DOSBox-X configuration tweaks needed

### Phase 2: Docker Image Architecture

- [ ] **Create new Dockerfile based on DOSBox-X pattern**
  - Base image options:
    1. `debian:bookworm-slim` + install DOSBox-X from Debian repos
    2. `ubuntu:24.04` + snap install DOSBox-X
    3. Build from existing pattern like `shrizt/dosbox-x`
  - Install components:
    - DOSBox-X
    - Xvfb (virtual framebuffer)
    - x11vnc or TightVNC
    - noVNC + websockify
    - Supervisor (process management)
  - Reference: `/home/josh/p/src/github.com/jfyne/infocentral/Dockerfile` lines 1-141 for current structure

- [ ] **Create DOSBox-X configuration file** (`dosbox-x.conf`)
  - Configure for Windows 3.1 or Windows 95 boot
  - Essential settings:
    ```ini
    [sdl]
    autolock=true

    [dosbox]
    title=InfoCentral
    memsize=256

    [cpu]
    cputype=pentium
    core=normal

    [ide, primary]
    int13fakeio=true
    int13fakev86io=false

    [autoexec]
    # Mount HDD image and boot Windows
    IMGMOUNT C /opt/infocentral/hdd.img
    BOOT C:
    ```

- [ ] **Create pre-configured HDD image with Windows + InfoCentral**
  - Create FAT16 HDD image (500MB-1GB sufficient)
  - Install Windows 3.1 or Windows 95
  - Install InfoCentral to `C:\WPIC`
  - Configure WPIC.INI with correct paths
  - Install custom font (WPICFONT.FON)
  - Compress and include in Docker build context

### Phase 3: Browser Access Integration

- [ ] **Set up noVNC for browser access**
  - Configure TightVNC or x11vnc server
  - Install noVNC HTML5 client
  - Set up websockify to bridge WebSocket to VNC
  - Configure Supervisor to manage all processes
  - Target access URL: `http://localhost:6080/vnc.html`

- [ ] **Create Supervisor configuration** (`supervisord.conf`)
  ```ini
  [supervisord]
  nodaemon=true

  [program:xvfb]
  command=/usr/bin/Xvfb :1 -screen 0 1024x768x16

  [program:x11vnc]
  command=/usr/bin/x11vnc -display :1 -forever -shared -nopw

  [program:novnc]
  command=/usr/share/novnc/utils/launch.sh --vnc localhost:5900 --listen 6080

  [program:dosbox-x]
  command=/usr/bin/dosbox-x -conf /opt/dosbox-x.conf
  environment=DISPLAY=":1"
  ```

- [ ] **Create entrypoint script** (replace `scripts/init-wine.sh`)
  - Initialize display environment
  - Set up data volume symlinks
  - Start Supervisor (manages all processes)

### Phase 4: Data Volume and Persistence

- [ ] **Configure data persistence**
  - Map `/data` volume to DOSBox-X drive (D: or network share)
  - Options for file sharing:
    1. Mount host directory as DOSBox drive letter
    2. Use DOSBox-X's built-in file sharing
    3. Include shared folder in HDD image
  - Ensure iBases can be saved/loaded from `/data` volume
  - Reference: Current implementation at `/home/josh/p/src/github.com/jfyne/infocentral/scripts/init-wine.sh` lines 26-55

- [ ] **Configure DOSBox-X host folder mounting**
  - Add to autoexec section: `MOUNT D /data`
  - Update WPIC.INI to use `D:\` for user data
  - Or configure symbolic link within Windows environment

### Phase 5: Update Docker Compose and Documentation

- [ ] **Update docker-compose.yml**
  - Change port from 3000/3001 to 6080 (noVNC)
  - Update volume mounts if needed
  - Adjust resource limits (shm_size may not be needed)
  - Reference: `/home/josh/p/src/github.com/jfyne/infocentral/docker-compose.yml`

- [ ] **Update README.md**
  - Document new access URL and instructions
  - Note Windows licensing considerations
  - Update system requirements
  - Reference: `/home/josh/p/src/github.com/jfyne/infocentral/README.md`

### Phase 6: Optimization (Post-MVP)

- [ ] **Optimize image size**
  - Use multi-stage build to exclude build dependencies
  - Compress HDD image with gzip/xz
  - Remove unnecessary DOSBox-X features
  - Consider Alpine-based image if DOSBox-X compatibility allows

- [ ] **Consider hybrid approach** (fallback plan)
  - If DOSBox-X approach fails, try lighter WINE alternatives:
    - `i386/debian:buster-slim` + 32-bit WINE only
    - noVNC + Xvfb + WINE (no desktop environment)
    - Reference: `/home/josh/p/src/github.com/jfyne/infocentral/docs/research/2025-12-09-smaller-docker-image-alternatives.md` Approach 3

## Architecture Diagram

```
Browser (localhost:6080/vnc.html)
    |
    v
[Docker Container - ~100-400MB]
    |-- Supervisor (process manager)
    |     |-- Xvfb (virtual X server)
    |     |-- x11vnc (VNC server)
    |     |-- noVNC (HTML5 client on :6080)
    |     |-- DOSBox-X
    |           |-- Windows 3.1/95 (in HDD image)
    |           |-- InfoCentral 7.0.2
    |-- /config volume (dosbox-x settings)
    |-- /data volume (user iBases)
```

## Risk Assessment

| Risk | Impact | Mitigation |
|------|--------|------------|
| InfoCentral incompatible with DOSBox-X | High | Test locally before Dockerizing; fall back to Windows 95 if Win3.1 fails |
| Windows licensing concerns | Medium | Document as abandonware; user responsible for licensing |
| HDD image size bloats container | Medium | Pre-compress image; use FAT16 for smaller size |
| noVNC performance issues | Low | Established pattern from multiple DOSBox Docker projects |
| Complex initial setup | Medium | Document thoroughly; provide pre-built images if possible |

## Success Criteria

1. InfoCentral launches and functions correctly in browser
2. Final Docker image size under 500MB (ideally under 300MB)
3. User data persistence works via `/data` volume
4. Build process is reproducible and documented

## Refs

- [Research: Smaller Docker Image Alternatives](../research/2025-12-09-smaller-docker-image-alternatives.md)
- [Current Dockerfile](../../Dockerfile)
- [shrizt/dosbox-x Docker Hub](https://hub.docker.com/r/shrizt/dosbox-x)
- [DOSBox-X Windows 3.1 Installation Guide](https://dosbox-x.com/wiki/Guide:Installing-Windows-3.1x)
- [DOSBox-X Windows 95 Installation Guide](https://dosbox-x.com/wiki/Guide:Installing-Windows-95)
- [bebechien/docker-dosbox](https://github.com/bebechien/docker-dosbox) - noVNC pattern reference
