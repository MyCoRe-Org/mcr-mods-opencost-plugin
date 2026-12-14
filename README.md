# mcr-mods-opencost-plugin

**BETA – For testing purposes only!**

This MyCoRe plugin adds basic openCost support to MODS records and provides an initial editor UI and OAI integration.  
The implementation is still experimental and subject to change.

---

## Installation & Usage in UBO / MIR

1. Check out the plugin from your repository.
2. Build it locally:
   ```bash
   mvn clean install
   ```
3. Copy the generated JAR file into the `lib` directory of your MyCoRe installation.  
4. **Important:** When using the plugin in **UBO**, the configured `MIR.EditorForms.CustomIncludes` is **not** applied.

## Current Implementation Status

- Embeds openCost information in `mods:extension/@type="openCost"`
  (`opencost:data/opencost:publication`, internal format openCost_intern).
- Provides an editor form for capturing openCost metadata (MIR).
- Adds the OAI metadata format and set `openCost` for MIR (provider `OAI2`) and UBO (provider `OAI`).
- Adds the Solr field `opencost` (`true` for objects with openCost cost data), used by the OAI set.

## Configuration

### Institution

openCost requires the institution paying the costs. Set it in the application or local `mycore.properties`:

```properties
MCR.OpenCost.Institution.ROR=https://ror.org/...
MCR.OpenCost.Institution.Name=Full name of the institution
MCR.OpenCost.Institution.ShortName=Short name
```

### Solr

The plugin adds the field `opencost` to the `main` core. After installing, reload the Solr
configuration and rebuild the index (e.g. `reload solr configuration main in core main`,
then reindex), otherwise the OAI set `openCost` is empty.

### OAI-PMH

- Metadata format `openCost`, set `openCost` (all objects with `opencost:true`,
  in MIR additionally `state:published`).
- The record is created by `xsl/mycoreobject2openCost.xsl` (MIR via the content transformer
  `oai-openCost`, UBO via `xslStyle:mycoreobject2{format}`). `xsl/mods2opencost.xsl` is kept
  for compatibility and includes it.
- Only fields of the openCost exchange format are exported; internal fields of openCost_intern
  (payment status, cost centre, GL account, ...) are not.
- Identifiers and publication type come from MODS. The publication type is mapped from the genre
  category ID (MIR `mir_genres`, UBO `ubogenre`), unknown genres become `other`. Additional
  mappings can be added via `MCR.URIResolver.xslIncludes.opencost` with templates in mode
  `opencost.publication_type` and `priority="1"`.
- MyCoRe has no per-format search restriction: harvest with `set=openCost`, records without
  cost data are not valid openCost.
- UBO defines no OAI sets, so the plugin sets `MCR.OAIDataProvider.OAI.Sets=openCost`. If your
  application defines further sets in a component loaded after this plugin, add `openCost` there.

---

## ToDos / Planned Extensions

- Add DataCite extensions according to the OpenCost specification  
  (see: <https://github.com/opencost-de/opencost/blob/main/doc/datacite/examples/datacite_minimal.xml>).
- Extend functionality with **Contract** support (classification alone is not sufficient).
- Expand towards the full internal representation format: openCost_intern
