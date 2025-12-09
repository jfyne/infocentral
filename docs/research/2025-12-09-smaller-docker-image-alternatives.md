---
date: 2025-12-09T12:00:00Z
researcher: Claude
topic: "Smaller Docker Image Alternatives for InfoCentral"
tags: [research, docker, wine, webtop, optimization, image-size]
last_updated: 2025-12-09
last_updated_by: Claude
last_updated_note: "Added DOSBox-X deep dive research"
---

# Research: Smaller Docker Image Alternatives for InfoCentral

## Research Question

The current webtop approach is creating a very large docker image (~7GB). Are there any other ways to achieve the same goal with a much smaller image?

## Summary

The current InfoCentral Docker image is approximately **6.99GB** in size. The main contributors to this size are:
- LinuxServer Webtop base image (Ubuntu-XFCE desktop + KasmVNC): ~2.5GB
- WineHQ stable installation with 32-bit libraries: ~2.07GB
- WINE prefix initialization (corefonts, win95 mode): ~672MB
- APT package installations (cabextract, winetricks, etc.): ~701MB

Several alternative approaches exist that could significantly reduce image size, though each involves trade-offs in features, complexity, or compatibility.

---

## Current Implementation Analysis

### Image Layer Breakdown

From the Docker history of `infocentral-infocentral:latest`:

| Layer | Size | Description |
|-------|------|-------------|
| Base (webtop:ubuntu-xfce) | ~2.5GB | Full XFCE desktop + KasmVNC for browser access |
| Wine installation | 2.07GB | `winehq-stable` + 32-bit dependencies |
| APT packages | 701MB | wget, software-properties-common, cabextract, winetricks |
| WINE prefix init | 672MB | `wineboot --init`, win95 mode, corefonts |
| WINE prefix permissions | 679MB | `chmod -R 777` (creates new layer) |
| InfoCentral files | ~17MB | SetupIC.zip + WPIC_fixed.zip + extracted files |

### Architecture

```
Browser (localhost:3000/3001)
    |
    v
[Docker Container - 6.99GB]
    |-- KasmVNC (browser rendering)
    |-- XFCE Desktop Environment
    |-- WINE (Windows emulation)
    |-- InfoCentral 7.0.2
    |-- /config volume (desktop settings)
    |-- /data volume (iBases)
```

---

## Alternative Approaches

### Approach 1: noVNC + X11 + WINE (No Desktop Environment)

**Estimated Size:** 1-2GB

**Implementation:** Use `solarkennedy/wine-x11-novnc-docker` or similar approach with:
- Xvfb (virtual framebuffer)
- x11vnc (VNC server)
- noVNC (HTML5 VNC viewer)
- Fluxbox or no window manager
- WINE

**Architecture:**
```
Browser (localhost:8080)
    |
    v
[Docker Container - ~1-2GB]
    |-- Xvfb (headless X11)
    |-- x11vnc (VNC server)
    |-- noVNC (HTML5 client)
    |-- Fluxbox (lightweight WM) or none
    |-- WINE
    |-- InfoCentral 7.0.2
```

**Key Projects:**
- [solarkennedy/wine-x11-novnc-docker](https://github.com/solarkennedy/wine-x11-novnc-docker) - Base Docker image with Xvfb + x11vnc + noVNC
- [jlesage/docker-baseimage-gui](https://github.com/jlesage/docker-baseimage-gui) - Minimal baseimage for X graphical applications
- [sykuang/docker-wine-x11-novnc](https://github.com/sykuang/docker-wine-x11-novnc) - Windows applications on Synology NAS

**Trade-offs:**
- (+) Significantly smaller image (no full desktop environment)
- (+) Lower memory usage
- (-) No desktop icons, file manager, or familiar desktop experience
- (-) Application launches directly; no desktop to organize multiple apps
- (-) More limited clipboard/audio support compared to KasmVNC

---

### Approach 2: XPRA-based Browser Access

**Estimated Size:** 1-1.5GB

**Implementation:** Use XPRA (persistent remote display server) instead of VNC:
- XPRA with HTML5 web client
- Minimal X11 dependencies
- No desktop environment needed

**Architecture:**
```
Browser (localhost:14500)
    |
    v
[Docker Container - ~1-1.5GB]
    |-- XPRA (HTML5 display server)
    |-- WINE
    |-- InfoCentral 7.0.2
```

**Key Projects:**
- [ffeldhaus/docker-xpra-html5-minimal](https://github.com/ffeldhaus/docker-xpra-html5-minimal) - Minimal XPRA HTML5 base image
- [tinysun212/docker-wine-xpra](https://github.com/tinysun212/docker-wine-xpra) - Wine + SSH + XPRA
- [JAremko/docker-x11-bridge](https://github.com/JAremko/docker-x11-bridge) - X11 bridge with browser access

**Trade-offs:**
- (+) Very lightweight rendering
- (+) Better latency than VNC in some cases
- (+) Native clipboard support
- (-) Less mature than VNC solutions
- (-) May have compatibility issues with older applications

---

### Approach 3: 32-bit Debian Slim Base (IL2HorusTeam approach)

**Estimated Size:** ~500MB-1GB (without GUI)

**Implementation:** Use `i386/debian:buster-slim` as base with only 32-bit WINE:

**Key Project:**
- [IL2HorusTeam/docker-wine](https://github.com/IL2HorusTeam/docker-wine) - 32-bit Wine on Debian slim

**From the repository:**
> "While it's possible to build this image using 64-bit architecture and to run 32-bit apps in it, wine still will require 32-bit dependencies, which will just double the image size. Hence, for the sake of space usage, 32-bit architecture is used inside of the container."

**Trade-offs:**
- (+) Much smaller base image (32-bit only)
- (+) No duplicate 32/64-bit libraries
- (-) Requires separate GUI layer (VNC/XPRA/X11 forwarding)
- (-) May have less active maintenance than 64-bit solutions

---

### Approach 4: Alpine Linux Base

**Estimated Size:** Very small base (~5MB) but WINE compatibility is problematic

**Key Projects:**
- [marinobantli/alpine-wine](https://github.com/marinobantli/Alpine-Wine) - Alpine + Wine + openbox + Xvnc
- [rsmoorthy/wine-alpine](https://hub.docker.com/r/rsmoorthy/wine-alpine) - Minimal alpine-based wine

**Important Limitation:**
> "Because the Alpine Linux repositories do not include 32-bit Wine, only 64-bit Windows apps are supported. However, many 64-bit Windows apps cannot be installed because they have 32-bit installers or 32-bit components."

Since InfoCentral is a 32-bit Windows application from 1996, Alpine-based WINE solutions would **not work** for this use case.

**Trade-offs:**
- (+) Smallest possible base image
- (-) No 32-bit WINE support (InfoCentral is 32-bit)
- (-) musl libc instead of glibc causes compatibility issues

---

### Approach 5: DOSBox-X (Windows 3.1 or Windows 95 emulation)

**Estimated Size:** ~50-100MB (base) + Windows installation (~50-200MB)

**Implementation:** Run InfoCentral in Windows 3.1 or Windows 95 environment emulated by DOSBox-X

**Windows Versions Supported:**
- Windows 3.x (3.0, 3.1, 3.11) - Full support, runs directly from integrated DOS
- Windows 95/98/ME - Full support, requires booting full OS in virtual HDD image
- Win32s - 32-bit runtime for Windows 3.1x (v1.30c works without issues)

**Key Projects:**
- [Shrizt/docker-dosbox](https://github.com/Shrizt/docker-dosbox) - Docker image with VNC access (port 5901)
- [Mantene/dosbox-novnc](https://github.com/Mantene/dosbox-novnc) - NoVNC + websockify for HTML5 browser access
- [theonemule/dos-game](https://github.com/theonemule/dos-game) - Browser-based streaming via `/vnc.html`

**32-bit Application Support:**
- DOSBox-X can run 32-bit apps IF they target Windows 95/98/ME (Win32 API)
- Requires installing full Windows 95/98/ME in a virtual HDD image
- Alternatively: Windows 3.1 + Win32s runtime for some 32-bit apps
- CPU emulation: 8086 through Pentium III only

**Recommended Strategy for InfoCentral:**
1. **Try Windows 3.1 first** - Simpler, lightweight, adequate for 1996 app
2. **Add Win32s runtime** - If InfoCentral needs 32-bit APIs on Win 3.1
3. **Fall back to Windows 95** - Only if Win3.1 + Win32s fails

InfoCentral's original requirements (per the research doc):
- 386 processor or higher
- 4 MB RAM
- Microsoft Windows 3.1 or later

**Trade-offs:**
- (+) Dramatically smaller image (~100-300MB total vs 7GB)
- (+) True DOS/Windows emulation (more period-accurate)
- (+) Better 16-bit component support than WINE
- (+) Docker images with noVNC already exist
- (-) Requires Windows installation media/license
- (-) More complex initial setup (HDD image creation)
- (-) File sharing requires additional configuration
- (-) Higher CPU overhead than WINE (full OS emulation)

---

### Approach 6: X11 Forwarding to Host (No Web Access)

**Estimated Size:** ~1-2GB

**Implementation:** Forward X11 from container to host display instead of using browser

**Key Project:**
- [scottyhardy/docker-wine](https://github.com/scottyhardy/docker-wine) - Wine with X11 forwarding or RDP

**From the repository:**
> "The default is to use X11 forwarding which utilizes your machine's X server to render graphics directly into your current session."

**Trade-offs:**
- (+) No VNC/web overhead
- (+) Native graphics performance
- (-) Requires X server on host (Linux only, or XQuartz on macOS)
- (-) No remote browser access
- (-) Not portable across different client systems

---

## Size Comparison Summary

| Approach | Estimated Size | Browser Access | 32-bit Support | Complexity |
|----------|----------------|----------------|----------------|------------|
| Current (Webtop) | ~7GB | Yes (KasmVNC) | Yes | Low |
| noVNC + WINE | ~1-2GB | Yes (noVNC) | Yes | Medium |
| XPRA + WINE | ~1-1.5GB | Yes (XPRA) | Yes | Medium |
| 32-bit Debian Slim | ~500MB-1GB | Requires addition | Yes | Medium-High |
| Alpine + WINE | ~300-500MB | Requires addition | **No (64-bit only)** | High |
| DOSBox-X + Win3.1 | ~100-200MB | Via noVNC | Yes (Win32s) | High |
| DOSBox-X + Win95 | ~200-400MB | Via noVNC | Yes (native) | High |
| X11 Forwarding | ~1-2GB | No (X11 only) | Yes | Low |

---

## Code References

- `Dockerfile:1-58` - Current Docker configuration using webtop base
- `docker-compose.yml:1-18` - Docker Compose setup with port mappings
- `scripts/init-wine.sh:1-27` - WINE initialization script
- `docs/research/2025-12-09-infocentral-docker-webtop.md` - Original webtop research

---

## Sources

### Codebase Files
- `/home/josh/p/src/github.com/jfyne/infocentral/Dockerfile` - Current Docker configuration
- `/home/josh/p/src/github.com/jfyne/infocentral/docker-compose.yml` - Docker Compose setup
- `/home/josh/p/src/github.com/jfyne/infocentral/docs/research/2025-12-09-infocentral-docker-webtop.md` - Original webtop research

### Web Sources
- [solarkennedy/wine-x11-novnc-docker](https://github.com/solarkennedy/wine-x11-novnc-docker) - noVNC + Wine Docker base image
- [jlesage/docker-baseimage-gui](https://github.com/jlesage/docker-baseimage-gui) - Minimal Docker baseimage for GUI apps
- [IL2HorusTeam/docker-wine](https://github.com/IL2HorusTeam/docker-wine) - 32-bit Wine on Debian slim
- [ffeldhaus/docker-xpra-html5-minimal](https://github.com/ffeldhaus/docker-xpra-html5-minimal) - Minimal XPRA HTML5 image
- [marinobantli/Alpine-Wine](https://github.com/marinobantli/Alpine-Wine) - Alpine Linux with Wine
- [scottyhardy/docker-wine](https://github.com/scottyhardy/docker-wine) - Wine with X11/RDP support
- [LinuxServer Webtop Documentation](https://docs.linuxserver.io/images/docker-webtop/)
- [DOSBox-X - Windows 3.1x Installation Guide](https://dosbox-x.com/wiki/Guide:Installing-Windows-3.1x)

---

## Open Questions

1. ~~**DOSBox-X Compatibility** - Would InfoCentral 7.0.2 run under Windows 3.1 in DOSBox-X, or does it require Windows 95+?~~ **Worth testing** - DOSBox-X supports Win3.1 + Win32s runtime, and Win95/98 if needed.

2. ~~**noVNC Feature Parity** - Does noVNC provide sufficient clipboard and audio support for InfoCentral's needs?~~ **Confirmed sufficient** by user.

3. **WINE Prefix Optimization** - Could the WINE prefix be pre-built and cached differently to reduce layer size?

4. **Multi-stage Build** - Would a multi-stage Docker build help reduce final image size by excluding build-time dependencies?

5. **Windows License** - DOSBox-X approach requires Windows 3.1 or 95 installation media. Abandonware status may apply for personal use.

---

## Follow-up Research: DOSBox-X Deep Dive (2025-12-09)

### DOSBox-X Windows Support Details

**Confirmed capabilities:**
- Windows 3.x runs directly from integrated DOS (simplest setup)
- Windows 95/98/ME require booting full OS in virtual HDD image
- Win32s runtime (v1.30c) enables 32-bit apps on Windows 3.1
- CPU emulation covers 8086 through Pentium III

**Docker images with browser access:**
- `Shrizt/docker-dosbox` - VNC on port 5901
- `Mantene/dosbox-novnc` - HTML5 via websockify
- `theonemule/dos-game` - Browser streaming at `/vnc.html`

**Testing recommendation:**
1. Start with Windows 3.1 + Win32s (smallest footprint)
2. If InfoCentral fails, try Windows 95 in HDD image
3. Both options dramatically smaller than current 7GB WINE approach
