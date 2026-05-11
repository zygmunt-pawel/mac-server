# Mac mini as headless server — research notes

Synthesis of best practices from multiple sources (see Sources at bottom).
Goal: maximum stability + uptime for a Mac mini running headless as a server.

## Stability priorities (ranked by impact)

1. **Never sleep, ever** — laptops sleep, servers don't. Most Mac-mini-as-server
   problems are sleep/wake bugs. macOS Sequoia 15.3+ has a known sleep/wake
   regression — always run with `sleep 0`.
2. **Auto-restart after power loss** — `pmset autorestart 1` brings the box
   back online without intervention after an outage.
3. **Auto-restart after kernel panic** — `systemsetup -setrestartfreeze on`.
4. **Disable automatic OS updates** — silent reboots in the middle of the
   night are the #2 cause of unexpected downtime. Patch on your schedule.
5. **Auto-login** — without it, after every restart you need to manually log
   in (FileVault complicates this further; see FileVault note below).
6. **Disable background work you don't need** — Spotlight indexing, Photos
   analysis, Siri/Apple Intelligence ML compilers, Time Machine if not used.
   Reduces I/O, CPU spikes, memory pressure, and crash surface.
7. **App Nap off** — macOS aggressively throttles background apps; on a
   server you want background processes to run at full speed.

## Concrete commands

### Power management (`pmset`)

```bash
sudo pmset -a sleep 0          # never sleep system
sudo pmset -a disksleep 0      # never spin down disk
sudo pmset -a displaysleep 0   # display can sleep, but the system shouldn't
sudo pmset -a powernap 0       # no background wake to check mail/iCloud
sudo pmset -a halfdim 0        # no pre-sleep dimming
sudo pmset -a womp 1           # wake-on-LAN (optional)
sudo pmset -a autorestart 1    # restart after power failure
sudo pmset -a tcpkeepalive 1   # keep TCP connections alive
pmset -g                       # verify
```

`-a` applies to all power sources. On a Mac mini there's only AC, but `-a`
is the safe default. Some sources use `-c` (AC only); equivalent here.

### Restart after kernel panic

```bash
sudo systemsetup -setrestartfreeze on
```

### Disable automatic updates

```bash
sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticCheckEnabled -bool false
sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticDownload -bool false
sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate ConfigDataInstall -bool false
sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate CriticalUpdateInstall -bool false
sudo defaults write /Library/Preferences/com.apple.commerce AutoUpdate -bool false
sudo softwareupdate --schedule off
```

`ConfigDataInstall` / `CriticalUpdateInstall` control security responses.
Leave them on if you want auto security patches (at the cost of possible
reboots); turn off for full control.

### Spotlight off

```bash
sudo mdutil -a -i off
sudo mdutil -a -E               # purge existing indexes
```

### Time Machine off (only if Mac mini is NOT your TM target)

```bash
sudo tmutil disable
```

### Screen saver off

```bash
defaults -currentHost write com.apple.screensaver idleTime -int 0
defaults write com.apple.screensaver askForPassword -int 0
```

### App Nap off

```bash
defaults write NSGlobalDomain NSAppSleepDisabled -bool YES
```

### Handoff / Continuity off

```bash
defaults write com.apple.coreservices.useractivityd ActivityAdvertisingAllowed -bool false
defaults write com.apple.coreservices.useractivityd ActivityReceivingAllowed -bool false
```

### Siri / Apple Intelligence off

```bash
defaults write com.apple.assistant.support "Assistant Enabled" -bool false
defaults write com.apple.CloudSubscriptionFeatures.optIn device-enabled -bool false
```

### Ensure SSH stays on

```bash
sudo systemsetup -setremotelogin on
```

### User-level launchd services to disable

Disabling per-user with `launchctl disable user/<uid>/<label>` is reversible
via `launchctl enable`. These are background daemons not needed on a server:

- `com.apple.homed` — HomeKit
- `com.apple.routined` — Significant Locations
- `com.apple.parsecd` — Siri suggestions / search
- `com.apple.knowledge-agent` — On-device knowledge graph
- `com.apple.photoanalysisd` — Photos scene/face analysis
- `com.apple.mediaanalysisd` — Media analysis
- `com.apple.assistantd` — Siri daemon
- `com.apple.Siri.agent` — Siri UI agent
- `com.apple.suggestd` — Spotlight suggestions
- `com.apple.proactiveeventtrackerd` — Proactive engine
- `com.apple.followupd` — Account follow-ups

## Things requiring manual GUI interaction (cannot script reliably)

- **Auto-login** — `Settings → Users & Groups → Automatic login`.
  Incompatible with FileVault.
- **Sign out of iCloud / Apple ID** — Settings only; kills `identityservicesd`,
  `chronod`, `homed`, etc. permanently.
- **Wi-Fi off** — if you're on Ethernet only, turn off Wi-Fi via
  `networksetup -setairportpower en1 off` (verify interface name first).
- **Bluetooth off** — can be done via `defaults`, but unreliable across macOS
  versions; GUI is safer.

## FileVault caveat

If FileVault is enabled, the disk is encrypted and the Mac **will not boot
to your user session** after a power-cycle without unlocking. The Mac sits
at a pre-boot screen waiting for a password.

Workarounds:
1. **Disable FileVault** — simplest, fine for a server in a physically
   secure location. `sudo fdesetup disable`.
2. **`fdesetup authrestart`** — works only for planned reboots; you stage
   the unlock token before rebooting. Useless for power-loss recovery.
3. **Keep FileVault, accept manual unlock after outages.**

## Sources

- [Mac Mini M4 Headless Server Guide — agileguy.ca](https://www.agileguy.ca/content/files/2026/03/headless-mac-guide.html)
- [2026 Rent Mac Mini 7×24: pmset, caffeinate & Low Power Batch Stability Matrix — runmini.com](https://runmini.com/en/blog/articles/2026-rent-mac-mini-724-pmset-caffeinate-power-matrix.html)
- [soulmachine/claude-code-skills mac-mini-as-headless-server SKILL.md](https://github.com/soulmachine/claude-code-skills/blob/main/mac-mini-as-headless-server/SKILL.md)
- [quanhua92/headless-mac-server](https://github.com/quanhua92/headless-mac-server)
- [famstack.dev — Prepare your Mac as a home server](https://famstack.dev/guides/prepare-your-mac-as-a-home-server/)
- [greenmini.nl — Best practices for configuring your macOS server](https://support.greenmini.nl/support/solutions/articles/4000170481-best-practices-for-configuring-your-macos-server)
- [iboysoft — Disable auto updates on Mac](https://iboysoft.com/tips/how-to-disable-auto-updates-on-mac.html)
- [Hexnode — Script to disable automatic download of OS updates on Mac](https://www.hexnode.com/mobile-device-management/help/script-to-disable-automatic-download-of-os-updates-on-mac/)
- [williamlam.com — Enable auto startup after power failure](https://williamlam.com/2013/02/enable-auto-startup-after-power-failure.html)
- [cyberciti.biz — Mac OS X disable unnecessary services](https://www.cyberciti.biz/faq/disabling-unnecessary-mac-osx-services/)
