# mac-server

Scripts to configure a Mac mini as a stable headless server.

Tunes power management, disables automatic updates and unused background
services, and turns off macOS features that cause spurious wake-ups, reboots,
or background work on a server.

## Files

- `apply.sh` — main script, idempotent and reversible
- `revert.sh` — restores typical macOS defaults
- `RESEARCH.md` — notes on why each setting was chosen, with sources

## Usage

Copy to the Mac mini and run:

```bash
scp -r ./ macmini:~/mac-server/
ssh macmini
cd ~/mac-server
./apply.sh --dry-run    # preview every command
./apply.sh              # actually apply
```

To undo:

```bash
./revert.sh
```

## What it does

| Area | Effect |
|------|--------|
| Power | Never sleep, never spin down disk, auto-restart after power loss, wake-on-LAN, TCP keepalive |
| Kernel panics | Auto-restart instead of staying frozen |
| Updates | Disable automatic macOS + App Store updates (patch on your schedule) |
| Spotlight | Indexing off, indexes purged |
| Screen saver | Off, no wake password |
| App Nap | Disabled globally (background apps run at full speed) |
| Handoff / Continuity | Off |
| Siri / Apple Intelligence | Off |
| User daemons | Disables homed, routined, parsecd, photoanalysisd, mediaanalysisd, suggestd, and others |
| SSH | Ensures Remote Login stays on |

Toggle individual sections via the `ENABLE_*` flags at the top of `apply.sh`.

## What it does NOT do

These need GUI clicks (can't be scripted reliably):

- Auto-login (Settings → Users & Groups)
- Sign out of iCloud / Apple ID
- Disable FileVault (use `sudo fdesetup disable` if you want — but read RESEARCH.md first)

## FileVault warning

If FileVault is on, the Mac will NOT boot unattended after a power outage —
it sits at a pre-boot unlock screen. For a true unattended server you either:

1. Disable FileVault (acceptable if the box is physically secure), or
2. Accept that power-loss = manual unlock.

## Sources

See `RESEARCH.md`.
