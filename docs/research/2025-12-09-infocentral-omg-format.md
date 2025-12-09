---
date: 2025-12-09T00:00:00Z
researcher: Claude
topic: "InfoCentral OMG Export Format"
tags: [research, infocentral, omg, export, import, file-format]
last_updated: 2025-12-09
last_updated_by: Claude
---

# Research: InfoCentral OMG Export Format

## Research Question

Research the infocentral *.omg format. It appears that this version of InfoCentral doesn't know what the OMG format is. Can it be converted?

## Summary

The OMG format is InfoCentral's **iBase-to-iBase export file format**. It is a proprietary binary format used exclusively for transferring data between InfoCentral databases (iBases). The format is fully supported by InfoCentral 7.0/7.0.2 - the version running in this project.

**Key Finding:** InfoCentral 7.0.2 **does** support OMG files. The import is accessed via **File > Import > Import objects exported from another iBase**, not through the standard Open dialog.

## Detailed Findings

### What is the OMG Format?

From ICManual.pdf (Page 60):

> "IMPORTANT: iBase-to-iBase export files must have a .OMG extension. It is best to accept the filename Corel InfoCentral assigns to the export file."

The OMG format preserves:
- Objects (people, organizations, events, things)
- Connections between objects
- Connection descriptions
- Field data for all categories
- Tab configurations (optionally)

### How OMG Files Are Created

**Export Process (File > Export > iBase):**
1. Display the information to export in the Outline view
2. Select export scope: "Objects and first-level connections on current tab" or "Objects and connections on current tab"
3. InfoCentral saves the export with a .OMG extension

### How OMG Files Are Imported

**Import Process (File > Import > iBase):**
1. Mount the OMG file into the container (see docker-compose.yml volumes)
2. Copy the file to a writable location: `C:\WPIC\Local\` or `C:\WPIC\`
3. Open the destination iBase in InfoCentral
4. Ensure you are in **Outline view** (not Calendar view) - the Import menu only appears in Outline view
5. Select **File > Import > iBase...**
6. In the file dialog, type the full path: `C:\WPIC\PERSONAL.OMG`
7. Click OK
8. Add fields, connections, or objects if prompted to ensure all information imports correctly

**Note:** This is NOT the same as File > Open. The OMG import is a separate menu option specifically for importing exported data into an existing iBase.

**IMPORTANT for Docker/WINE setup:**
- The file must be in a **writable** location (not mounted with `:ro`)
- The Windows user Desktop directory must exist: `C:\users\abc\Desktop`
- The original 1996 menu file (`wpicmenu.old`) must be used instead of the 2002 koenecke version

### OMG File Structure Analysis

Based on hex dump analysis of the PERSONAL.omg file (13,725,317 bytes / ~13.7 MB):

**Header Structure:**
- Bytes 0-2: `E9 03 00` - File signature
- Bytes 3-143: Null padding / reserved space
- Bytes 144+: Data records begin

**Data Format:**
- Plain text strings (object names, descriptions, notes)
- Date fields in MM/DD/YYYY format (e.g., "08/24/1994", "03/19/1996")
- Phone numbers in formatted strings (e.g., "[1] (801) 555-1234")
- Address data (street, city, state, ZIP)
- Category identifiers and field metadata
- Connection relationship data
- Binary control bytes (0x02, 0x03) as field/record delimiters

### Version Support

| Version | OMG Support |
|---------|-------------|
| InfoCentral 1.10 (1994, DOS) | Unknown - predates OMG documentation |
| InfoCentral 7.0 (1996, Windows 95) | Full support - documented in manual |
| InfoCentral 7.0.2 (patched) | Full support - this is what runs in the Docker container |

### Conversion Options

**Within InfoCentral (requires running the application):**

1. **Export to ASCII/CSV**: File > Export > Data creates comma-delimited or tab-delimited ASCII files
2. **Export to WordPerfect Merge**: Using the ExpoList macro exports to WordPerfect Merge Data format

**Third-Party Macros (from macros.koenecke.us):**

- **ExpoList Macro**: Exports iBase data to "ASCII comma-delimited format"
- **PalmExpoList**: Exports person/organization data formatted for Palm Desktop 4 import
- **ICAccess**: Enables WordPerfect integration for data selection and export

**No Direct OMG Converters:**

No standalone tools exist that directly convert OMG files to modern formats (CSV, vCard, JSON) without running InfoCentral itself. The OMG format is proprietary and requires InfoCentral to parse.

### Workflow to Extract Data from OMG

1. Import the OMG file into an iBase using File > Import > Import objects exported from another iBase
2. Once data is in an iBase, use File > Export > Data to export as ASCII/CSV
3. The resulting comma-delimited file can be opened in modern applications

## Code References

- `ICManual.pdf` - Official Corel InfoCentral 7 User's Guide, pages 58-63 cover import/export
- `PERSONAL.omg` - Sample OMG export file (13.7 MB) containing contacts and organizations
- `SetupIC.zip` - Contains ICW32US.HLP help file with additional documentation
- `README.md:87-104` - Current project documentation for OMG import instructions

## Architecture Documentation

The OMG format is a serialized binary export of InfoCentral's internal object graph:

```
OMG File Structure (simplified):
+------------------+
| File Header      |  E9 03 00 + padding
+------------------+
| Object Records   |  Names, categories, field data
+------------------+
| Connection Data  |  Relationships between objects
+------------------+
| Tab Configs      |  Optional view configurations
+------------------+
```

Objects in InfoCentral are organized in a tree structure with arbitrary connections between any nodes. The OMG format preserves this graph structure for transfer between iBases.

## Related Documentation

- [Mike's Macros & Tips - InfoCentral](https://www.macros.koenecke.us/InfoCentral/index.html) - Macros and compatibility patches
- [WinWorld: Corel Office 7](https://winworldpc.com/product/corel-office/7) - Historical software archive

## Troubleshooting

### Import Menu Not Visible

If the **File > Import** menu is not visible, the menu file may not be loading correctly due to case sensitivity:

1. Check `WPIC.INI` has the correct case for `SystemMenu`:
   ```
   SystemMenu=C:\WPIC\wpicmenu.mnw
   ```
   (lowercase `wpicmenu.mnw`, not `WPICMenu.mnw`)

2. Restart InfoCentral after editing the INI file

### Menu Structure Clarification

The File menu has TWO separate sections:

- **File > iBase Management** - Contains Backup/Restore (for full iBase backups)
- **File > Import** - Contains import options including `iBase...` for OMG files

These are different features:
- **Restore** = Restore a full iBase backup
- **Import > iBase** = Import objects from an OMG export file into the current iBase

## Open Questions

1. **File dialog workaround**: Since file dialogs crash under WINE, can the import path be typed directly in the filename field?
2. **Batch conversion**: Is there a way to script the export of OMG data to CSV without GUI interaction?
3. **Field mapping**: When importing, how does InfoCentral handle field name mismatches between the OMG source and destination iBase?
