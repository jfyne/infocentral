---
date: 2025-12-09T00:00:00Z
researcher: Claude
topic: "InfoCentral Docker Containerization with Webtop"
tags: [research, docker, webtop, wine, infocentral, legacy-windows]
last_updated: 2025-12-09
last_updated_by: Claude
---

# Research: InfoCentral Docker Containerization with Webtop

## Research Question

I have the files from https://macros.koenecke.us/InfoCentral/ - I want to get InfoCentral running in a Docker container in which I can then view through a web interface. Webtop has been suggested, is it possible to write a Dockerfile to set this all up?

## Summary

**Yes, it is possible to write a Dockerfile that sets up InfoCentral running in Webtop with web browser access.**

The recommended approach combines LinuxServer's Webtop (Ubuntu-XFCE base) with WINE to run this legacy 1996 Windows personal information manager in a containerized Linux desktop accessible via any modern web browser.

---

## Detailed Findings

### Current Directory Contents

**Location:** `/home/josh/p/src/github.com/jfyne/infocentral`

| File | Size | Description |
|------|------|-------------|
| `SetupIC.zip` | 3.8 MB | InfoCentral 7.0.2 installer package (83 files, dated 1996-2002) |
| `WPIC_fixed.zip` | 1.1 MB | Fixed executable for Windows 10/11 compatibility (dated 2025-09-29) |
| `Dockerfile` | 1 byte | Empty Dockerfile (placeholder) |

#### SetupIC.zip Contents

The archive contains the complete InfoCentral installation:

- **Main executable:** `WPIC.EXE` (4.0 MB) - the core application
- **DLLs:** Multiple 32-bit Windows DLLs including `CID32API.DLL`, `ICWIN.EXE`, `WPICPRNT.DLL`, etc.
- **Help files:** `ICW32US.HLP`, `ICW32US.CNT`
- **Data files:** `.DBL` files (country, area, name databases), `.INI` configuration files
- **Templates (iBases):** `.ZIB` files containing pre-built databases (Business, Travel, Wines, Contacts, etc.)
- **Macros:** `.MAC` and `.MXE` files for automation
- **Fonts:** `WPICFONT.FON` custom font file

#### WPIC_fixed.zip Contents

Contains a single patched executable `WPIC_fixed.EXE` (4.0 MB) that provides Windows 10/11 compatibility.

---

### InfoCentral Application

#### What is InfoCentral?

InfoCentral is a personal information management (PIM) application originally developed by WordPerfect Corp, later owned by Novell, and finally Corel Corporation. It organizes contacts, addresses, and data through customizable databases called "Intelligence Bases" (iBases).

#### Key Features

- Object-oriented tree structure for organizing information
- Customizable database (iBases) system
- Infinite linking between entities (people, companies, groups)
- Calendar and time management modules
- Mail-enabled via VIM or MAPI standards
- Built-in dialer
- Pre-populated reference databases (business contacts, travel info, wines)

#### System Requirements (Original)

- 386 processor or higher
- 4 MB RAM
- Microsoft Windows 3.1 or later
- 5-9 MB hard disk space

#### Modern Compatibility

| Platform | Status | Notes |
|----------|--------|-------|
| Windows 98/XP | Native | Original target platforms |
| Windows Vista/7 | Does not work | Requires VM with Windows 98/XP |
| Windows 10/11 | Works with fix | Requires WPIC_fixed.exe replacement |
| Linux (WINE) | Works | Runs via WINE emulation |

**Installation Steps for Windows 10/11:**
1. Run the standard SetupIC installer
2. Extract `WPIC_fixed.zip`
3. Rename original `WPIC.EXE` to `WPIC_original.exe`
4. Copy `WPIC_fixed.exe` and rename to `WPIC.EXE`

#### WINE Compatibility on Linux

InfoCentral runs successfully under WINE on Linux distributions. A Puppy Linux forum thread documents a working portable WINE setup with InfoCentral.

---

### LinuxServer Webtop

#### What is Webtop?

Webtop is a Docker container project from LinuxServer.io that provides full Linux desktop environments accessible via any modern web browser. It uses KasmVNC/Selkies for browser-based rendering.

#### Available Base Images

| Distribution | Desktop Environments |
|--------------|---------------------|
| Alpine | XFCE, KDE, MATE, i3 |
| Ubuntu | XFCE, KDE, MATE, i3 |
| Fedora | XFCE, KDE, MATE, i3 |
| Arch | XFCE, KDE, MATE, i3 |
| Debian | XFCE, KDE, MATE, i3 |

#### Key Specifications

- **HTTP Port:** 3000
- **HTTPS Port:** 3001
- **Persistent Volume:** `/config` (user home directory)
- **Browser Access:** https://localhost:3001 or http://localhost:3000

#### Environment Variables

| Variable | Purpose |
|----------|---------|
| `PUID` | User ID (default: 1000) |
| `PGID` | Group ID (default: 1000) |
| `TZ` | Timezone |
| `PASSWORD` | HTTP Basic auth password |
| `CUSTOM_USER` | HTTP Basic auth username |

#### Application Installation Methods

1. **PRoot Apps (Persistent):** Portable applications installed to `/config` that survive container recreation
2. **Native Packages (Non-Persistent):** Using apt/apk/dnf, lost on container recreation
3. **Docker Mods:** Environment-based package installation at startup
4. **Custom Dockerfile:** Baking applications into the image

---

### Docker Containerization Approaches

#### Approach A: Extend LinuxServer Webtop with WINE (Recommended)

This approach uses the Ubuntu-based Webtop as a foundation and adds WINE for Windows application support.

**Base Image:** `linuxserver/webtop:ubuntu-xfce`

**Required Components:**
1. Enable 32-bit architecture (`dpkg --add-architecture i386`)
2. Add WineHQ repository
3. Install `winehq-stable` package
4. Copy InfoCentral files into container
5. Configure WINE prefix

#### Approach B: scottyhardy/docker-wine with RDP

An alternative approach using a dedicated WINE Docker image with RDP access.

**Base Image:** `scottyhardy/docker-wine`

**Features:**
- Pre-configured WINE environment
- X11 forwarding or RDP server mode
- Winetricks included
- Persistent `winehome` volume

**RDP Access:**
- Port: 3389
- Default credentials: wineuser/wineuser

#### Approach C: XPRA-based Browser Access

Uses XPRA for browser-based access to WINE applications without a full desktop environment.

#### Approach D: 32-bit Dedicated WINE Container

For minimal image size with 32-bit legacy apps using `i386/debian:buster-slim` as base.

---

### Recommended Dockerfile Structure

Based on the research, the recommended approach combines LinuxServer Webtop (Ubuntu-XFCE) with WINE:

```dockerfile
# Use Ubuntu-based Webtop for better WINE compatibility
FROM linuxserver/webtop:ubuntu-xfce

# ============================================
# WINE Installation
# ============================================

# Enable 32-bit architecture (required for legacy Windows apps)
RUN dpkg --add-architecture i386

# Install prerequisites
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        wget \
        software-properties-common \
        gnupg2 \
        unzip \
    && rm -rf /var/lib/apt/lists/*

# Add WineHQ repository and install stable Wine
RUN mkdir -pm755 /etc/apt/keyrings && \
    wget -O /etc/apt/keyrings/winehq-archive.key https://dl.winehq.org/wine-builds/winehq.key && \
    . /etc/os-release && \
    wget -NP /etc/apt/sources.list.d/ "https://dl.winehq.org/wine-builds/ubuntu/dists/${VERSION_CODENAME}/winehq-${VERSION_CODENAME}.sources" && \
    apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --install-recommends winehq-stable && \
    rm -rf /var/lib/apt/lists/*

# ============================================
# InfoCentral Installation
# ============================================

# Create InfoCentral directory
RUN mkdir -p /opt/infocentral

# Copy installation files
COPY SetupIC.zip /tmp/
COPY WPIC_fixed.zip /tmp/

# Extract InfoCentral files
RUN unzip /tmp/SetupIC.zip -d /opt/infocentral && \
    unzip /tmp/WPIC_fixed.zip -d /tmp/ && \
    mv /opt/infocentral/WPIC.EXE /opt/infocentral/WPIC_original.EXE && \
    mv /tmp/WPIC_fixed.EXE /opt/infocentral/WPIC.EXE && \
    rm /tmp/*.zip

# ============================================
# Desktop Integration
# ============================================

# Create desktop shortcut for InfoCentral
RUN mkdir -p /config/Desktop && \
    echo '[Desktop Entry]\n\
Type=Application\n\
Name=InfoCentral\n\
Exec=wine /opt/infocentral/WPIC.EXE\n\
Icon=wine\n\
Terminal=false\n\
Categories=Office;' > /defaults/Desktop/InfoCentral.desktop

# Set permissions
RUN chmod +x /defaults/Desktop/InfoCentral.desktop

# ============================================
# Container Configuration
# ============================================

# Expose Webtop ports
EXPOSE 3000 3001

# Persistent storage
VOLUME /config
```

### Docker Compose Configuration

```yaml
version: "3.8"
services:
  infocentral:
    build: .
    container_name: infocentral
    environment:
      - PUID=1000
      - PGID=1000
      - TZ=Europe/London
      - PASSWORD=changeme  # Optional: HTTP Basic auth
    volumes:
      - ./config:/config
    ports:
      - "3000:3000"  # HTTP
      - "3001:3001"  # HTTPS
    shm_size: "1gb"
    restart: unless-stopped
```

### Usage

1. Build the container: `docker-compose build`
2. Start the container: `docker-compose up -d`
3. Access via browser: `https://localhost:3001` or `http://localhost:3000`
4. Double-click the InfoCentral icon on the desktop

---

### Technical Considerations

#### WINE Prefix Configuration

InfoCentral is a 32-bit Windows application. WINE may need to be configured with a 32-bit prefix:

```bash
WINEARCH=win32 WINEPREFIX=~/.wine32 wine /opt/infocentral/WPIC.EXE
```

#### Font Support

InfoCentral includes a custom font (`WPICFONT.FON`). This may need to be registered with WINE:

```bash
cp WPICFONT.FON ~/.wine/drive_c/windows/Fonts/
```

#### File Associations

InfoCentral uses `.ica` files for its databases. WINE may require MIME type registration for proper file association.

#### Container Security Notes

- The container provides privileged desktop access
- HTTPS is recommended for browser access
- Built-in passwordless sudo terminal is available
- Consider using `PASSWORD` environment variable for authentication

---

## Code References

- `SetupIC.zip` - Complete InfoCentral 7.0.2 installation (83 files including WPIC.EXE, DLLs, help files, templates)
- `WPIC_fixed.zip` - Patched executable for modern compatibility
- `Dockerfile` - Currently empty placeholder file

---

## Sources

- [macros.koenecke.us/InfoCentral/](https://macros.koenecke.us/InfoCentral/) - InfoCentral download and compatibility information
- [WinWorld: InfoCentral 1.10](https://winworldpc.com/product/infocentral/110) - Historical documentation
- [Novell Press Release: InfoCentral 2.0](https://www.novell.com/news/press/archive/1995/04/pr00049.html) - Product history
- [LinuxServer Webtop Documentation](https://docs.linuxserver.io/images/docker-webtop/) - Official Webtop documentation
- [GitHub - linuxserver/docker-webtop](https://github.com/linuxserver/docker-webtop) - Webtop source repository
- [GitHub - scottyhardy/docker-wine](https://github.com/scottyhardy/docker-wine) - Docker WINE reference
- [Puppy Linux Forum - InfoCentral for Wine Portable](https://forum.puppylinux.com/viewtopic.php?t=923) - WINE compatibility notes
- [Running Legacy Windows Apps via XPRA](https://blog.ouseful.info/2019/04/18/running-legacy-windows-desktop-applications-under-wine-directly-in-the-browser-via-xpra-containers/) - XPRA containerization pattern
- [GitHub - IL2HorusTeam/docker-wine](https://github.com/IL2HorusTeam/docker-wine) - 32-bit WINE container

---

## Open Questions

1. **WINE version compatibility** - Which specific WINE version works best with InfoCentral 7.0.2?
2. **Font registration** - Does the custom WPICFONT.FON require special registration in WINE?
3. **Database persistence** - Where does InfoCentral store its `.ica` database files by default, and should this path be mapped to a persistent volume?
4. **32-bit vs 64-bit WINE prefix** - Does InfoCentral require a dedicated 32-bit WINE prefix, or will the default work?
