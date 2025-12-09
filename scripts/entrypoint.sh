#!/bin/bash
# Entrypoint script for InfoCentral noVNC container
# Sets up data volume and starts supervisor

set -e

DATA_DIR="/opt/wine-prefix/drive_c/data"

echo "[init] InfoCentral noVNC Container Starting..."

# Create data subdirectories if they don't exist
mkdir -p "${DATA_DIR}/iBases" "${DATA_DIR}/Import" "${DATA_DIR}/Export"
echo "[init] Data directory: C:\\data"

# ============================================
# Display Configuration
# ============================================

# Set defaults if not provided
export DISPLAY_WIDTH=${DISPLAY_WIDTH:-1024}
export DISPLAY_HEIGHT=${DISPLAY_HEIGHT:-768}
export VNC_PORT=${VNC_PORT:-5900}
export NOVNC_PORT=${NOVNC_PORT:-6080}

echo "[init] Display: ${DISPLAY_WIDTH}x${DISPLAY_HEIGHT}"
echo "[init] VNC port: ${VNC_PORT}"
echo "[init] noVNC port: ${NOVNC_PORT}"
echo "[init] Access URL: http://localhost:${NOVNC_PORT}/vnc.html"

# ============================================
# Start Application
# ============================================

echo "[init] Starting supervisor..."
exec "$@"
