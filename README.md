# Kinoite Liquid Glass

A macOS Tahoe–style desktop for **Fedora Kinoite** (KDE Plasma): real liquid-glass blur and refraction, MacTahoe themes, and Flatpak apps that match. It's set up the atomic way: everything lives in your home folder except two layered packages, and it can all be undone.

<!-- Add a screenshot here, e.g. ![Desktop](docs/screenshot.png) -->

## What you get

| Piece | Upstream project | How it's installed |
|---|---|---|
| Glass KWin effect: blur, refraction, rounded corners, edge lighting | [4v3ngR/kwin-effects-glass](https://github.com/4v3ngR/kwin-effects-glass) | Built in a toolbox, layered as an RPM |
| MacTahoe global theme, Plasma style, colors, window buttons, Kvantum theme | [vinceliuice/MacTahoe-kde](https://github.com/vinceliuice/MacTahoe-kde) | Home folder |
| MacTahoe icons and cursors | [vinceliuice/MacTahoe-icon-theme](https://github.com/vinceliuice/MacTahoe-icon-theme) | Home folder |
| MacTahoe GTK theme (GTK and Flatpak apps) | [vinceliuice/MacTahoe-gtk-theme](https://github.com/vinceliuice/MacTahoe-gtk-theme) | `~/.themes` |
| Kvantum, the style engine that makes Qt apps match | [tsujan/Kvantum](https://github.com/tsujan/Kvantum) | Layered from Fedora's repos |
| Kvantum inside Flatpak KDE apps | [flathub/org.kde.KStyle.Kvantum](https://github.com/flathub/org.kde.KStyle.Kvantum) | From Flathub, or built locally for runtimes Flathub doesn't cover yet |

## Tested on

Fedora Kinoite 44 · Plasma 6.8.3 (KWin 6.8.3-2.fc44) · Wayland · Intel graphics (Surface Pro 10)

These steps were first done by hand on that machine. The scripts automate the same steps, plus update tracking. If something doesn't work on your setup, please open an issue.

## Requirements

- Fedora Kinoite 44 or newer (or another Fedora atomic image with KDE Plasma 6.6+)
- A **Wayland** session. The scripts build Glass for Wayland only.
- About 3 GB of free space for the build toolbox and, if needed, the KDE Flatpak SDK

## Install

```bash
git clone https://github.com/dylatrong/kinoite-liquid-glass ~/src/kinoite-liquid-glass
cd ~/src/kinoite-liquid-glass

./scripts/01-build-glass.sh       # builds Glass against your exact KWin (in a toolbox)
./scripts/02-install-themes.sh    # MacTahoe KDE, icons, cursors, GTK -> your home folder
./scripts/03-install.sh           # layers Glass + Kvantum
systemctl reboot
```

After you log back in:

```bash
cd ~/src/kinoite-liquid-glass
./scripts/04-apply.sh --reset-layout        # dark theme + MacTahoe top bar and dock (add --light for light)
./scripts/05-flatpaks.sh --migrate-fedora-kde
./scripts/enable-update-check.sh            # warns you at login when Glass needs a rebuild
```

Then log out and back in.

- `--reset-layout` replaces your panels. Your old layout is backed up first. Leave the flag off to keep your panels.
- `--migrate-fedora-kde` reinstalls KDE apps from Fedora's Flatpak repo as their Flathub builds, so they can be themed. App IDs and settings stay the same. Leave it off if you'd rather keep Fedora's builds.

### Finishing touches (optional)

- **Glass settings:** open `systemsettings kcm_kwin_effects` and click Glass's settings. Turn on force blur, set the corner radius to around 24, and keep refraction low.
- **Genie minimize:** turn on **Magic Lamp** on the same page.
- **Launchpad:** right-click the launcher in the top bar → *Show Alternatives* → **Application Dashboard**.
- **Spotlight:** press **Alt+Space** for KRunner.
- **Chromium:** Settings → Appearance → Theme → **GTK**.

## Keeping it working after updates

Most of this survives system updates on its own. The themes live in your home folder, Kvantum is a normal Fedora package, and Flatpak overrides persist.

**The exception is Glass.** It's compiled for one exact KWin version, and Kinoite installs updates automatically. So whenever Fedora ships a new KWin build:

1. Reboot into the update as usual. The glass effect may be missing until you rebuild.
2. If you ran `enable-update-check.sh`, a notification tells you a rebuild is needed. You can also check by hand with `./scripts/check-glass.sh`.
3. Run `./scripts/rebuild-glass.sh`, then reboot.

**If the desktop won't start after an update,** choose the previous entry in the boot menu, or run `rpm-ostree rollback`. Then rebuild.

**Fedora major upgrades (e.g. 44 → 45):** after rebasing, run `./scripts/rebuild-glass.sh`. It creates a fresh build toolbox for the new release by itself. You can delete the old one with `toolbox rm -f glass-build-f44`. If Glass doesn't support the new Plasma version yet, the build fails cleanly and nothing changes.

**Flathub runtime bumps:** when Flathub moves KDE apps to a new runtime (6.12 and so on), rerun `./scripts/05-flatpaks.sh`. It installs Flathub's Kvantum for the new runtime, or builds it if there isn't one yet. Once Flathub publishes its own build for a runtime you built yourself, you can remove yours with `flatpak uninstall --user org.kde.KStyle.Kvantum//<version>`.

**Theme updates:** rerun `./scripts/02-install-themes.sh` (it pulls the latest versions), then `./scripts/04-apply.sh`.

## Which Flatpak apps can be themed

| Kind of app | Result | Examples |
|---|---|---|
| GTK3 | Full MacTahoe look | GIMP, Audacity, LibreOffice, Remmina, FileZilla, PrusaSlicer |
| Qt/KDE on Flathub's KDE runtime | Full MacTahoe look via Kvantum | Okular, Gwenview, VLC, Kdenlive, qBittorrent |
| Qt/KDE on Fedora's Flatpak runtime | Dark colors only; use `--migrate-fedora-kde` | Fedora's builds of KDE apps |
| GTK4 / libadwaita | Follows light/dark only | Rnote, Trayscale |
| Electron or self-drawn | Their own look | Discord, VSCodium, Steam, Blender, Krita, OBS |

## Settings

All scripts read these environment variables, e.g. `THEME_VARIANT=Light ./scripts/05-flatpaks.sh`.

| Variable | Default | What it does |
|---|---|---|
| `THEME_VARIANT` | `Dark` | `Dark` or `Light` (also `--light` / `--dark` flags) |
| `GLASS_REF` | `origin/HEAD` | Pin Glass to a tag or commit |
| `SRC_DIR` | `~/src` | Where upstream sources are cloned |
| `TOOLBOX_NAME` | `glass-build-f<release>` | Build toolbox name |
| `MIGRATE_EXCLUDE` | `com.obsproject.Studio` | Apps to leave on Fedora's runtime when migrating |
| `KVANTUM_BASE_BRANCH` | `6.10` | Flathub recipe used when building Kvantum for newer runtimes |
| `DOCK_HIDING` | *(unchanged)* | `none`, `autohide`, `dodgewindows` or `windowsbelow` (used by `04-apply.sh`) |

## Turn it off (and back on) without uninstalling

```bash
./scripts/turn-off.sh     # back to Breeze Dark; nothing is deleted
./scripts/turn-on.sh      # everything comes back, including your panel layout
```

`turn-off.sh` saves your current panels, switches to Breeze Dark and KWin's normal blur, puts GTK apps back on Breeze, stops Flatpaks from forcing MacTahoe and Kvantum, and pauses the update check.
It keeps the theme files, the layered packages and your Glass settings, so turning it back on takes seconds. There's no rebuild and no reboot, unless KWin was updated in the meantime, and `turn-on.sh` tells you if so.

- **Your old panels:** add `--restore-layout <file>` to `turn-off.sh`, e.g. the `~/plasma-layout-backup-*.appletsrc` file saved by `04-apply.sh --reset-layout`.
- **Breeze Light:** run `RESTORE_LNF=org.kde.breeze.desktop ./scripts/turn-off.sh`.

## Uninstall

```bash
./scripts/uninstall.sh
```

This asks before each step. It switches back to Breeze Dark and the stock blur, removes the theme files and your locally built Kvantum extensions, and un-layers the packages (reboot afterwards). Flatpak overrides are left alone unless you add `--reset-flatpak-overrides`.

## Troubleshooting

See [TROUBLESHOOTING.md](TROUBLESHOOTING.md). It covers every error hit while setting this up.

## Credits and licenses

This repo contains only scripts and notes. All theme and effect code comes from the projects linked above. It's downloaded at install time and stays under each project's own license.

- **Glass** by 4v3ngR and contributors, a fork of KWin's blur effect
- **MacTahoe** themes by Vince Liuice
- **Kvantum** by Pedram Pourang (tsujan)
- **Kvantum Flatpak extension** packaging by Flathub contributors

The scripts in this repo are released under the [MIT License](LICENSE).
