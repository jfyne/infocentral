# InfoCentral 7.0.2 Docker Container
# Runs legacy 1996 Windows PIM in browser via noVNC + WINE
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
# System Dependencies + WINE Installation
# ============================================
RUN dpkg --add-architecture i386 && \
    apt-get update && \
    # Install core packages
    apt-get install -y --no-install-recommends \
        xvfb \
        x11vnc \
        openbox \
        novnc \
        websockify \
        supervisor \
        wget \
        ca-certificates \
        gnupg2 \
        unzip \
        cabextract \
        xfonts-base \
        fonts-dejavu \
    && \
    # Add WineHQ repository and install Wine in same layer
    mkdir -pm755 /etc/apt/keyrings && \
    wget -O /etc/apt/keyrings/winehq-archive.key https://dl.winehq.org/wine-builds/winehq.key && \
    echo "deb [signed-by=/etc/apt/keyrings/winehq-archive.key] https://dl.winehq.org/wine-builds/debian/ bookworm main" > /etc/apt/sources.list.d/winehq.list && \
    apt-get update && \
    apt-get install -y --install-recommends winehq-${WINE_BRANCH} && \
    # Install winetricks
    wget -O /usr/local/bin/winetricks https://raw.githubusercontent.com/Winetricks/winetricks/master/src/winetricks && \
    chmod +x /usr/local/bin/winetricks && \
    # Clean up apt caches
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# ============================================
# WINE Prefix Setup
# ============================================
RUN mkdir -p ${WINEPREFIX} && \
    wineboot --init && \
    wineserver --wait && \
    winetricks -q win95 && \
    wineserver --wait && \
    winetricks -q corefonts && \
    wineserver --wait && \
    rm -rf /root/.cache/winetricks /root/.cache/wine

# ============================================
# InfoCentral Installation (on WINE C: drive)
# ============================================
COPY SetupIC.zip WPIC_fixed.zip /tmp/

RUN mkdir -p ${WINEPREFIX}/drive_c/WPIC/Local ${WINEPREFIX}/drive_c/WPIC/Import && \
    unzip /tmp/SetupIC.zip -d ${WINEPREFIX}/drive_c/WPIC && \
    unzip /tmp/WPIC_fixed.zip -d /tmp/ && \
    mv ${WINEPREFIX}/drive_c/WPIC/WPIC.EXE ${WINEPREFIX}/drive_c/WPIC/WPIC_original.EXE && \
    mv /tmp/WPIC_fixed.EXE ${WINEPREFIX}/drive_c/WPIC/WPIC.EXE && \
    cp ${WINEPREFIX}/drive_c/WPIC/WPICFONT.FON ${WINEPREFIX}/drive_c/windows/Fonts/ && \
    cp ${WINEPREFIX}/drive_c/WPIC/wpicmenu.old ${WINEPREFIX}/drive_c/WPIC/wpicmenu.mnw && \
    printf '[Licensee]\n\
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
SystemMenu=C:\\WPIC\\wpicmenu.mnw\n' > ${WINEPREFIX}/drive_c/WPIC/WPIC.INI && \
    rm -rf /tmp/*

# ============================================
# noVNC and Supervisor Configuration
# ============================================
COPY docker/supervisord.conf /etc/supervisor/conf.d/supervisord.conf
COPY scripts/entrypoint.sh /app/entrypoint.sh

RUN mkdir -p /app /var/log/supervisor && \
    chmod +x /app/entrypoint.sh && \
    ln -sf /usr/share/novnc/vnc_lite.html /usr/share/novnc/index.html

# ============================================
# Container Configuration
# ============================================
EXPOSE 6080

WORKDIR /app

ENTRYPOINT ["/app/entrypoint.sh"]
CMD ["supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"]
