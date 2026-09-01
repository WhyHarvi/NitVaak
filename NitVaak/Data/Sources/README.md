# Gurbani database source

Run `Scripts/setup-gurbani-database.sh` to install the pinned Shabad OS 4.8.7 SQLite release as `gurbani.sqlite` in this directory.

The binary is intentionally not committed. It is read-only at runtime and belongs only to the main app target. `DatasetMetadata.json` records the upstream release, expected asset size, and NitVaak-pinned SHA-256 of the downloaded release asset. GitHub did not publish a digest for this release; the recorded digest was calculated from the asset downloaded over HTTPS. The setup script also validates SQLite integrity, the required schema, and the expected Sri Guru Granth Sahib Ji source row.

Regenerate the offline widget catalog with `node Scripts/generate-short-gurbani.mjs`. The generator uses complete `Pankti` records, retains source IDs and attribution, deduplicates exact Gurmukhi, and samples across the full Granth. Pass a positive count to override the default 2,500 entries.
