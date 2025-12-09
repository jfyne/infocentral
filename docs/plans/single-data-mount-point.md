# Implementation Plan

Create a unified `/data` mount point that provides a single, user-friendly location for storing and managing all InfoCentral user data (iBases), replacing the current scattered storage approach.

## Context

**Current Storage Architecture:**

The current setup has multiple storage locations:
1. `./config:/config` - Persistent storage for desktop settings, WINE prefix (LinuxServer standard)
2. `./PERSONAL.omg:/opt/wine-prefix/drive_c/WPIC/Import/PERSONAL.omg:ro` - Read-only OMG import file
3. iBases currently stored at `/opt/wine-prefix/drive_c/WPIC/iBases/` (inside the container, not user-accessible)

**Problem:**
- Users cannot easily access or backup their InfoCentral databases from outside the container
- iBases are buried deep in the WINE prefix path which is not intuitive
- No clear separation between application configuration and user data
- The current `/config` volume mixes user data with system configuration

**Solution:**
Create a dedicated `/data` mount point that:
- Maps to a simple `./data` directory on the host
- Provides direct access to user iBases
- Separates user data from system configuration
- Makes backup and data management straightforward

**Relevant Files:**
- `/home/josh/p/src/github.com/jfyne/infocentral/Dockerfile` (lines 60-75) - iBases directory setup
- `/home/josh/p/src/github.com/jfyne/infocentral/docker-compose.yml` (lines 14-16) - Current volume mounts
- `/home/josh/p/src/github.com/jfyne/infocentral/scripts/init-wine.sh` - Initialization script
- `/home/josh/p/src/github.com/jfyne/infocentral/README.md` (lines 77-84) - Current iBase documentation

## Task list

- [x] **Modify Dockerfile to create `/data` volume mount point**
  - Add `VOLUME /data` declaration to Dockerfile (after line 190)
  - Create symlink from `/opt/wine-prefix/drive_c/WPIC/Data` -> `/data` so InfoCentral can access data via WINE's C: drive path

- [x] **Update init-wine.sh to handle data directory initialization**
  - Add logic to check if `/data` is mounted
  - Copy default template iBases to `/data` on first run if empty
  - Ensure proper ownership (abc:abc) on `/data` contents
  - Create/verify symlink at `/opt/wine-prefix/drive_c/WPIC/Data`

- [x] **Update docker-compose.yml with the new volume mount**
  - Add volume: `./data:/data`
  - Remove the PERSONAL.omg read-only mount; users place OMG files in `./data/Import/`

- [x] **Update WPIC.INI to reference the new data path**
  - Modify Dockerfile line 95 to change `Last_IBase=C:\WPIC\iBases\STANDARD\Standard` to `Last_IBase=C:\WPIC\Data\STANDARD\Standard`

- [x] **Update switch-ibase.sh script to use new data location**
  - Modify IBASES_DIR variable (Dockerfile line 126) from `$WPIC_DIR/iBases` to `/data`
  - Ensure the path conversion in the script handles the new location

- [x] **Update README.md documentation**
  - Add `/data` volume to the volumes table
  - Update "Creating New iBases" section to reference `./data/` directory
  - Update "Importing OMG Export Files" section to use `./data/Import/`
  - Add section about backing up data

- [x] **Create directory structure in data volume**
  - `/data/` - Root data directory
  - `/data/Import/` - For OMG import files
  - `/data/Export/` - For OMG export files
  - Template iBases copied from image on first run

## Implementation Details

### Recommended Directory Structure

```
./data/                          # Host mount point
  |-- Import/                    # OMG files for import
  |-- Export/                    # OMG files exported from InfoCentral
  |-- STANDARD/                  # Default iBase (copied on first run)
  |-- BUSINESS/                  # Template iBase (copied on first run)
  |-- MyPersonal/                # User-created iBase
  ...
```

### WINE Path Mapping

Inside the container:
- `/data` -> `C:\WPIC\Data` (via symlink at `/opt/wine-prefix/drive_c/WPIC/Data`)
- Users reference paths as `C:\WPIC\Data\MyIBase\mybase`

### Docker-compose.yml Changes

```yaml
volumes:
  - ./config:/config
  - ./data:/data
```

### Initialization Script Logic

The init-wine.sh script should:
1. Check if `/data` directory is empty
2. If empty, copy default iBases from image
3. Create Import/Export subdirectories
4. Set ownership to abc:abc
5. Create/verify symlink at `/opt/wine-prefix/drive_c/WPIC/Data`

## Refs

- Dockerfile: `/home/josh/p/src/github.com/jfyne/infocentral/Dockerfile`
- docker-compose: `/home/josh/p/src/github.com/jfyne/infocentral/docker-compose.yml`
- Init script: `/home/josh/p/src/github.com/jfyne/infocentral/scripts/init-wine.sh`
- README: `/home/josh/p/src/github.com/jfyne/infocentral/README.md`
- LinuxServer Webtop docs: https://docs.linuxserver.io/images/docker-webtop/
