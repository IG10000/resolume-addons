# Crash isolation

The 24 plugins listed in `crashing-24.txt` closed Arena while it was opening on the show PC (Dec 24 2026). Every build
packs them into their own download, so they can be tested apart from the 47 that worked:

- `IMMINENCE-Isolation-24.zip`: only these 24, with `ISOLATION-TEST.txt` (the test steps, from docs/ISOLATION-TEST.md).
- each of the 24 as its own release file (`IMMINENCE_<Name>.dll`).
- `IMMINENCE-Working-47.zip`: every other plugin, with the guides.
- `IMMINENCE-Windows.zip`: all 71, as before.

To move a plugin in or out of the isolation download, edit `crashing-24.txt` (one file name per line).
