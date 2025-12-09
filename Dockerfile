# InfoCentral 7.0.2 Docker Container
# Runs legacy 1996 Windows PIM in browser via noVNC + WINE (~3.6GB)
#
# Access via: http://localhost:6080/vnc.html

FROM debian:bookworm-slim

# Build arguments
ARG WINE_BRANCH=stable
ARG DEBIAN_FRONTEND=noninteractive

# Environment variables
ENV DISPLAY=:1 \
    DISPLAY_WIDTH=1024 \
    DISPLAY_HEIGHT=768 \
    VNC_PORT=5900 \
    NOVNC_PORT=6080 \
    WINEPREFIX=/opt/wine-prefix \
    WINEARCH=win32 \
    WINEDEBUG=-all

# ============================================
# System Dependencies
# ============================================

# Enable 32-bit architecture and install core packages
RUN dpkg --add-architecture i386 && \
    apt-get update && \
    apt-get install -y --no-install-recommends \
        # X11 virtual display
        xvfb \
        # VNC server
        x11vnc \
        # Window manager (lightweight)
        openbox \
        # noVNC and websockify
        novnc \
        websockify \
        # Process manager
        supervisor \
        # Utilities
        wget \
        ca-certificates \
        gnupg2 \
        unzip \
        cabextract \
        # Font support
        xfonts-base \
        fonts-dejavu \
    && rm -rf /var/lib/apt/lists/*

# ============================================
# WINE Installation
# ============================================

# Add WineHQ repository and install stable Wine
RUN mkdir -pm755 /etc/apt/keyrings && \
    wget -O /etc/apt/keyrings/winehq-archive.key https://dl.winehq.org/wine-builds/winehq.key && \
    echo "deb [signed-by=/etc/apt/keyrings/winehq-archive.key] https://dl.winehq.org/wine-builds/debian/ bookworm main" > /etc/apt/sources.list.d/winehq.list && \
    apt-get update && \
    apt-get install -y --install-recommends winehq-${WINE_BRANCH} && \
    rm -rf /var/lib/apt/lists/*

# Install winetricks for configuration
RUN wget -O /usr/local/bin/winetricks https://raw.githubusercontent.com/Winetricks/winetricks/master/src/winetricks && \
    chmod +x /usr/local/bin/winetricks

# ============================================
# WINE Prefix Setup (at build time)
# ============================================

# Create pre-configured WINE prefix with Windows 95 compatibility
RUN mkdir -p ${WINEPREFIX} && \
    # Initialize WINE prefix
    wineboot --init && \
    wineserver --wait && \
    # Set Windows version to Windows 95 (InfoCentral is from 1996)
    winetricks -q win95 && \
    wineserver --wait && \
    # Install core fonts
    winetricks -q corefonts && \
    wineserver --wait

# ============================================
# InfoCentral Installation (on WINE C: drive)
# ============================================

# Copy installation files
COPY SetupIC.zip /tmp/
COPY WPIC_fixed.zip /tmp/

# Install InfoCentral to C:\WPIC
RUN mkdir -p ${WINEPREFIX}/drive_c/WPIC/Local ${WINEPREFIX}/drive_c/WPIC/Import && \
    unzip /tmp/SetupIC.zip -d ${WINEPREFIX}/drive_c/WPIC && \
    unzip /tmp/WPIC_fixed.zip -d /tmp/ && \
    mv ${WINEPREFIX}/drive_c/WPIC/WPIC.EXE ${WINEPREFIX}/drive_c/WPIC/WPIC_original.EXE && \
    mv /tmp/WPIC_fixed.EXE ${WINEPREFIX}/drive_c/WPIC/WPIC.EXE && \
    rm /tmp/*.zip

# Copy custom font to Windows fonts directory
RUN cp ${WINEPREFIX}/drive_c/WPIC/WPICFONT.FON ${WINEPREFIX}/drive_c/windows/Fonts/

# Use the original 1996 menu file (has Import/Export functionality)
RUN cp ${WINEPREFIX}/drive_c/WPIC/wpicmenu.old ${WINEPREFIX}/drive_c/WPIC/wpicmenu.mnw

# Create WPIC.INI configuration file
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
SystemMenu=C:\\WPIC\\wpicmenu.mnw\n' > ${WINEPREFIX}/drive_c/WPIC/WPIC.INI

# ============================================
# noVNC and Supervisor Configuration
# ============================================

# Create directories
RUN mkdir -p /app /var/log/supervisor

# Copy configuration files
COPY docker/supervisord.conf /etc/supervisor/conf.d/supervisord.conf
COPY scripts/entrypoint.sh /app/entrypoint.sh
RUN chmod +x /app/entrypoint.sh

# Create symlink for noVNC index
RUN ln -sf /usr/share/novnc/vnc_lite.html /usr/share/novnc/index.html

# ============================================
# Container Configuration
# ============================================

# Expose noVNC port
EXPOSE 6080

# User data volume - mounted directly to C:\data in WINE
# Mount point: /opt/wine-prefix/drive_c/data

# Working directory
WORKDIR /app

# Start supervisor (manages Xvfb, x11vnc, noVNC, and WINE)
ENTRYPOINT ["/app/entrypoint.sh"]
CMD ["supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"]
