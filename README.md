# InfoCentral Docker Container

Run InfoCentral 7.0.2, a legacy 1996 Windows personal information manager (PIM), in a browser-accessible environment using Docker and WINE.

## Two Deployment Options

### Option 1: Lightweight noVNC (Recommended)

A smaller (~3.6GB) image using noVNC for browser access. InfoCentral launches automatically.

```bash
docker-compose -f docker-compose.novnc.yml build
docker-compose -f docker-compose.novnc.yml up -d
```

Access at: **http://localhost:6080/vnc.html**

### Option 2: Full Desktop (Original)

A larger (~7GB) image with a full XFCE desktop environment using LinuxServer Webtop.

```bash
docker-compose build
docker-compose up -d
```

Access at: **http://localhost:3000** or **https://localhost:3001**

## Prerequisites

- Docker
- Docker Compose

## Configuration

### noVNC Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `DISPLAY_WIDTH` | 1024 | Display width in pixels |
| `DISPLAY_HEIGHT` | 768 | Display height in pixels |

### Webtop Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `PUID` | 1000 | User ID for file permissions |
| `PGID` | 1000 | Group ID for file permissions |
| `TZ` | Europe/London | Timezone |
| `PASSWORD` | (none) | HTTP Basic authentication password |
| `CUSTOM_USER` | abc | HTTP Basic authentication username |

### Ports

| Port | Option | Description |
|------|--------|-------------|
| 6080 | noVNC | Browser access via noVNC HTML5 client |
| 3000 | Webtop | HTTP web access |
| 3001 | Webtop | HTTPS web access (self-signed certificate) |

### Volumes

| Path | Description |
|------|-------------|
| `./data:/data` | User data directory for your iBases and Import/Export files |
| `./config:/config` | (Webtop only) Desktop settings and WINE prefix |

## Using iBases

InfoCentral stores databases as "iBases" (a collection of `.ic*` files).

### Creating a New iBase

1. In InfoCentral, go to **File > New iBase**
2. Choose a template (e.g., STANDARD, BUSINESS, CONTACT, DAYPLANR, TRAVEL)
3. Save to `C:\WPIC\Data\` so it persists in your `./data/` volume

### Opening an Existing iBase

1. In InfoCentral, go to **File > Open iBase**
2. Navigate to `C:\WPIC\Data\` for your saved iBases
3. Select the `.ica` file for the iBase you want to open

### Importing OMG Export Files

InfoCentral export files (`.omg`) can be imported easily:

1. Copy your `.omg` file to the `./data/Import/` directory on your host machine

2. In InfoCentral, go to **File > Import > Import objects exported from another iBase**

3. When the file dialog appears, type the path directly in the filename field:
   ```
   C:\WPIC\Data\Import\yourfile.omg
   ```
   (The file dialog may crash when browsing, but typing the path directly works)

### Exporting Data

To export data from InfoCentral:

1. In InfoCentral, go to **File > Export**
2. Save the export to `C:\WPIC\Data\Export\`
3. The exported `.omg` file will be available in `./data/Export/` on your host

### Backing Up Your Data

All your InfoCentral data is stored in the `./data/` directory on your host machine:

```
./data/
  |-- iBases/       # Your custom iBases
  |-- Import/       # Files to import
  |-- Export/       # Exported files
```

To backup your data, simply copy the entire `./data/` directory. Built-in templates are stored in the container image and don't need to be backed up.

## Stopping the Container

```bash
# noVNC
docker-compose -f docker-compose.novnc.yml down

# Webtop
docker-compose down
```

## Architecture

### noVNC Option

```
Browser (localhost:6080/vnc.html)
    |
    v
[Docker Container - ~3.6GB]
    |-- Supervisor (process manager)
    |     |-- Xvfb (virtual X server)
    |     |-- x11vnc (VNC server)
    |     |-- noVNC + websockify (HTML5 client)
    |     |-- WINE + InfoCentral 7.0.2
    |-- /data volume (user iBases)
```

### Webtop Option

```
Browser (localhost:3000/3001)
    |
    v
[Docker Container - ~7GB]
    |-- KasmVNC (browser rendering)
    |-- XFCE Desktop Environment
    |-- WINE (Windows emulation)
    |-- InfoCentral 7.0.2
    |-- /config volume (desktop settings, WINE prefix)
    |-- /data volume (iBases, Import/Export) -> C:\WPIC\Data
```

## Troubleshooting

### WINE Issues

If InfoCentral fails to start, check the container logs:

```bash
# noVNC
docker logs infocentral

# Check specific log
docker exec infocentral cat /var/log/supervisor/infocentral.err
```

### File Dialogs

The file dialogs work correctly with the patched WPIC.EXE. Navigate using `C:\WPIC\` paths for application files and `C:\WPIC\Data\` for your user data.

### Font Issues

The custom InfoCentral font (`WPICFONT.FON`) is automatically installed to the WINE fonts directory during the build.

## About InfoCentral

InfoCentral is a personal information management application originally developed by WordPerfect Corp (later Novell, then Corel). It organizes contacts, addresses, and data through customizable databases called "Intelligence Bases" (iBases).

Key features:
- Object-oriented tree structure for organizing information
- Customizable database (iBases) system
- Infinite linking between entities
- Calendar and time management modules
- Pre-populated reference databases

## Credits

- InfoCentral source and compatibility fix: https://macros.koenecke.us/InfoCentral/
- noVNC: https://novnc.com/
- Full desktop container: [LinuxServer Webtop](https://docs.linuxserver.io/images/docker-webtop/)
