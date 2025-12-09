# InfoCentral 7.0.2 Docker Container
# Runs legacy 1996 Windows PIM in browser-accessible Linux desktop via WINE
#
# Access via: http://localhost:3000 or https://localhost:3001

FROM linuxserver/webtop:ubuntu-xfce

# ============================================
# WINE Installation
# ============================================

# Enable 32-bit architecture (required for legacy Windows apps)
RUN dpkg --add-architecture i386

# Install prerequisites, winetricks, and cabextract (needed for font installation)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        wget \
        software-properties-common \
        gnupg2 \
        unzip \
        cabextract \
        winetricks \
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
# WINE Prefix Setup (at build time)
# ============================================

# Create a pre-configured WINE prefix with fonts
# Configure for Windows 95 compatibility (InfoCentral is from 1996)
RUN mkdir -p /opt/wine-prefix && \
    WINEARCH=win32 WINEPREFIX=/opt/wine-prefix wineboot --init && \
    wineserver --wait && \
    WINEPREFIX=/opt/wine-prefix winetricks -q win95 && \
    wineserver --wait && \
    WINEPREFIX=/opt/wine-prefix winetricks -q corefonts && \
    wineserver --wait && \
    mkdir -p /opt/wine-prefix/drive_c/users/abc/Desktop

# ============================================
# InfoCentral Installation (on WINE C: drive)
# ============================================

# Copy installation files
COPY SetupIC.zip /tmp/
COPY WPIC_fixed.zip /tmp/

# Install InfoCentral to C:\WPIC (standard Windows location)
# This avoids file dialog issues with Z: drive (Linux root)
RUN mkdir -p /opt/wine-prefix/drive_c/WPIC/Local /opt/wine-prefix/drive_c/WPIC/Import && \
    unzip /tmp/SetupIC.zip -d /opt/wine-prefix/drive_c/WPIC && \
    unzip /tmp/WPIC_fixed.zip -d /tmp/ && \
    mv /opt/wine-prefix/drive_c/WPIC/WPIC.EXE /opt/wine-prefix/drive_c/WPIC/WPIC_original.EXE && \
    mv /tmp/WPIC_fixed.EXE /opt/wine-prefix/drive_c/WPIC/WPIC.EXE && \
    rm /tmp/*.zip

# Copy custom font to Windows fonts directory
RUN cp /opt/wine-prefix/drive_c/WPIC/WPICFONT.FON /opt/wine-prefix/drive_c/windows/Fonts/

# Use the original 1996 menu file (the 2002 koenecke version has Import/Export
# removed from certain menu views which breaks OMG import functionality)
RUN cp /opt/wine-prefix/drive_c/WPIC/wpicmenu.old /opt/wine-prefix/drive_c/WPIC/wpicmenu.mnw

# Create WPIC.INI configuration file with C: drive paths
RUN printf '[Licensee]\n\
User Name=\n\
Organization=\n\
Title=Title\n\
License#=\n\
Language=US\n\
NewBase=C:\\WPIC\\STANDARD.ZIB\n\
\n\
[Preferences]\n\
LocalAreaCode=000\n\
LocalCountryCode=1\n\
SystemMenu=C:\\WPIC\\wpicmenu.mnw\n' > /opt/wine-prefix/drive_c/WPIC/WPIC.INI

# Set permissions - make writable for abc user
RUN chmod -R 777 /opt/wine-prefix

# ============================================
# Initialization Script
# ============================================

# Copy initialization script (copies WINE prefix on first run)
COPY scripts/init-wine.sh /etc/cont-init.d/99-init-wine

# ============================================
# Desktop Integration
# ============================================

# Create launcher script that fixes WINE prefix ownership before running
# This handles the case where abc user UID is set dynamically by LinuxServer
RUN printf '#!/bin/bash\n\
# Fix ownership if needed (first run after container start)\n\
if [ ! -O /opt/wine-prefix ]; then\n\
    sudo chown -R $(id -u):$(id -g) /opt/wine-prefix 2>/dev/null || true\n\
fi\n\
cd /opt/wine-prefix/drive_c/WPIC\n\
WINEARCH=win32 WINEPREFIX=/opt/wine-prefix wine C:\\\\WPIC\\\\WPIC.EXE\n' > /opt/wine-prefix/drive_c/WPIC/launch.sh && \
    chmod +x /opt/wine-prefix/drive_c/WPIC/launch.sh

# Create desktop shortcut for InfoCentral
# Note: /defaults is copied to /config on first run in LinuxServer containers
RUN mkdir -p /defaults/Desktop && \
    printf '[Desktop Entry]\n\
Type=Application\n\
Name=InfoCentral\n\
Comment=Personal Information Manager (1996)\n\
Exec=/opt/wine-prefix/drive_c/WPIC/launch.sh\n\
Path=/opt/wine-prefix/drive_c/WPIC\n\
Icon=wine\n\
Terminal=false\n\
Categories=Office;\n\
StartupNotify=true\n' > /defaults/Desktop/InfoCentral.desktop && \
    chmod +x /defaults/Desktop/InfoCentral.desktop

# ============================================
# Container Configuration
# ============================================

# Expose Webtop ports (HTTP and HTTPS)
EXPOSE 3000 3001

# Persistent storage for user data and WINE prefix
VOLUME /config

# User data volume - iBases, Import/Export directories
# This provides a user-friendly location for all InfoCentral user data
VOLUME /data
