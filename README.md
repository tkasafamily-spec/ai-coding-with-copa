# Oreoks Client updates

This branch only holds update files for the Oreoks Client launcher. It is separate from the rest of this repo.

- `latest.json` says the newest version, its size and its SHA-256.
- `app-<version>.asar` is the launcher's app file (about 2 MB).

Oreoks checks `latest.json` every few hours, downloads a newer app file, checks its size and SHA-256, and swaps it in when Oreoks closes. Your settings, mods and worlds are not touched.
