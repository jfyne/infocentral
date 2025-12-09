#!/usr/bin/with-contenv bash
# Initialization script for LinuxServer containers
# This runs on container startup via s6-overlay

CONFIG_DESKTOP="/config/Desktop"
WINE_PREFIX="/opt/wine-prefix"
DATA_DIR="/data"
WPIC_DIR="$WINE_PREFIX/drive_c/WPIC"

echo "[init] Checking desktop shortcuts..."

# Ensure desktop shortcuts exist and are up to date
if [ -d "$CONFIG_DESKTOP" ]; then
    echo "[init] Installing desktop shortcuts..."
    cp /defaults/Desktop/*.desktop "$CONFIG_DESKTOP/" 2>/dev/null || true
    chown abc:abc "$CONFIG_DESKTOP"/*.desktop 2>/dev/null || true
    echo "[init] Desktop shortcuts installed"
fi

echo "[init] Setting WINE prefix ownership..."
# WINE requires the prefix to be owned by the user running it
chown -R abc:abc "$WINE_PREFIX"
echo "[init] WINE prefix ownership set"

# ============================================
# Data Volume Initialization
# ============================================

echo "[init] Setting up /data volume..."

# Set ownership on /data contents (if any exist)
chown -R abc:abc "$DATA_DIR" 2>/dev/null || true

# Create/verify symlink from WINE C: drive to /data
SYMLINK_PATH="$WPIC_DIR/Data"
if [ -L "$SYMLINK_PATH" ]; then
    # Symlink exists, verify it points to the right place
    current_target=$(readlink "$SYMLINK_PATH")
    if [ "$current_target" != "$DATA_DIR" ]; then
        echo "[init] Fixing Data symlink (was: $current_target)"
        rm "$SYMLINK_PATH"
        ln -s "$DATA_DIR" "$SYMLINK_PATH"
    fi
elif [ -e "$SYMLINK_PATH" ]; then
    # Something exists but it's not a symlink - back it up
    echo "[init] Warning: $SYMLINK_PATH exists but is not a symlink, backing up"
    mv "$SYMLINK_PATH" "${SYMLINK_PATH}.bak.$(date +%s)"
    ln -s "$DATA_DIR" "$SYMLINK_PATH"
else
    # Nothing exists, create the symlink
    echo "[init] Creating Data symlink: $SYMLINK_PATH -> $DATA_DIR"
    ln -s "$DATA_DIR" "$SYMLINK_PATH"
fi

echo "[init] Data volume setup complete"
echo "[init] Initialization complete"
