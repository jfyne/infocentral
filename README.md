# InfoCentral Docker Container

Run InfoCentral 7.0.2, a legacy 1996 Windows personal information manager (PIM), in a browser-accessible environment using Docker and WINE.

## Quick Start

1. Build the container:
   ```bash
   docker-compose build
   ```

2. Start the container:
   ```bash
   docker-compose up -d
   ```

3. Access InfoCentral in your browser at: **http://localhost:6080/vnc.html**

InfoCentral launches automatically.

## Prerequisites

- Docker
- Docker Compose

## Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `DISPLAY_WIDTH` | 1024 | Display width in pixels |
| `DISPLAY_HEIGHT` | 768 | Display height in pixels |

### Volumes

| Host Path | Container Path | Description |
|-----------|----------------|-------------|
| `./data` | `C:\data` | User data directory for iBases and Import/Export files |

## Using iBases

InfoCentral stores databases as "iBases" (a collection of `.ic*` files).

### Creating a New iBase

1. In InfoCentral, go to **File > New iBase**
2. Choose a template (e.g., STANDARD, BUSINESS, CONTACT, DAYPLANR, TRAVEL)
3. Save to `C:\data\iBases\` so it persists in your `./data/` volume

### Opening an Existing iBase

1. In InfoCentral, go to **File > Open iBase**
2. Navigate to `C:\data\iBases\`
3. Select the `.ica` file for the iBase you want to open

### Importing OMG Export Files

InfoCentral export files (`.omg`) can be imported:

1. Copy your `.omg` file to the `./data/Import/` directory on your host machine

2. In InfoCentral, go to **File > Import > Import objects exported from another iBase**

3. Navigate to `C:\data\Import\` and select your file

### Exporting Data

To export data from InfoCentral:

1. In InfoCentral, go to **File > Export**
2. Save the export to `C:\data\Export\`
3. The exported `.omg` file will be available in `./data/Export/` on your host

### Backing Up Your Data

All your InfoCentral data is stored in the `./data/` directory on your host machine:

```
./data/
  |-- iBases/       # Your iBase databases
  |-- Import/       # Files to import
  |-- Export/       # Exported files
```

To backup your data, simply copy the entire `./data/` directory.

## Stopping the Container

```bash
docker-compose down
```

## Architecture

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
    |-- ./data volume -> C:\data
```

## Troubleshooting

### WINE Issues

If InfoCentral fails to start, check the container logs:

```bash
docker logs infocentral

# Check specific log
docker exec infocentral cat /var/log/supervisor/infocentral.err
```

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
