# InfoCentral Docker Container

Run InfoCentral 7.0.2, a legacy 1996 Windows personal information manager (PIM), in a browser-accessible Linux desktop using Docker and WINE.

## Prerequisites

- Docker
- Docker Compose

## Quick Start

1. Build the container:
   ```bash
   docker-compose build
   ```

2. Start the container:
   ```bash
   docker-compose up -d
   ```

3. Access the desktop in your browser:
   - HTTP: http://localhost:3000
   - HTTPS: https://localhost:3001

4. Double-click the **InfoCentral** icon on the desktop to launch the application.

## Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `PUID` | 1000 | User ID for file permissions |
| `PGID` | 1000 | Group ID for file permissions |
| `TZ` | Europe/London | Timezone |
| `PASSWORD` | (none) | HTTP Basic authentication password |
| `CUSTOM_USER` | abc | HTTP Basic authentication username |

### Ports

| Port | Protocol | Description |
|------|----------|-------------|
| 3000 | HTTP | Unencrypted web access |
| 3001 | HTTPS | Encrypted web access (self-signed certificate) |

### Volumes

| Path | Description |
|------|-------------|
| `./config:/config` | Persistent storage for desktop settings and WINE prefix |
| `./data:/data` | User data directory for your iBases and Import/Export files |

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
  |-- MyPersonal/      # Your custom iBases
  |-- Work/            # Another custom iBase
  ...
```

To backup your data, simply copy the entire `./data/` directory. Built-in templates are stored in the container image and don't need to be backed up.

## Stopping the Container

```bash
docker-compose down
```

## Troubleshooting

### WINE Issues

If InfoCentral fails to start:

1. Open a terminal in the desktop environment
2. Run manually to see errors:
   ```bash
   WINEARCH=win32 WINEPREFIX=/opt/wine-prefix wine C:\\WPIC\\WPIC.EXE
   ```

### File Dialogs

The file dialogs work correctly with the patched WPIC.EXE. Navigate using `C:\WPIC\` paths for application files and `C:\WPIC\Data\` for your user data.

### Font Issues

The custom InfoCentral font (`WPICFONT.FON`) is automatically installed to the WINE fonts directory on first run.

## Architecture

```
Browser (localhost:3000/3001)
    |
    v
[Docker Container]
    |-- KasmVNC (browser rendering)
    |-- XFCE Desktop Environment
    |-- WINE (Windows emulation)
    |-- InfoCentral 7.0.2
    |-- /config volume (desktop settings, WINE prefix)
    |-- /data volume (iBases, Import/Export) -> C:\WPIC\Data
```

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
- Base container: [LinuxServer Webtop](https://docs.linuxserver.io/images/docker-webtop/)
