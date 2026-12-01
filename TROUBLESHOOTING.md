# Troubleshooting

These are the problems hit while setting this up on a Surface Pro 10 (Fedora Kinoite 44, Plasma 6.8.3), plus a few likely ones.

## Building

**Lots of `Failed to connect to system scope bus` or `fchownat() ... Operation not permitted` while installing build tools.**
This is harmless. Some packages try to talk to systemd when they install, and a toolbox doesn't have one. If dnf ends with `Complete!`, it worked. All of it happens inside the toolbox, so your real system isn't affected.

**`Couldn't get kwin-devel-<version> in the toolbox`.**
The toolbox needs KWin's development files at exactly the version your system runs. Fedora's repos only keep the newest build, so this usually means your system is behind. Run `sudo rpm-ostree upgrade`, reboot, and run the build again.

**`The RPM has no KWin effect inside`.**
CMake didn't find KWin's development files, so it built an empty package. Check that the toolbox's `kwin-devel` version matches `rpm -q kwin` on the host.

**The build fails right after a new Plasma release.**
Glass sometimes needs a code change for a new Plasma version. Check [Glass's issues and pull requests](https://github.com/4v3ngR/kwin-effects-glass/pulls). Until it's fixed, nothing changes on your system, and the effect stays off.

## After applying the theme

**Apps are still light, or menus still look like stock KDE.**
Log out and back in, since apps only pick up a new style when they restart. Then check these settings:

```bash
kreadconfig6 --file kdeglobals --group KDE --key widgetStyle          # expect kvantum-dark (or kvantum)
kreadconfig6 --file ~/.config/Kvantum/kvantum.kvconfig --group General --key theme   # expect MacTahoeDark
kreadconfig6 --file kwinrc --group Plugins --key glassEnabled         # expect true
```

Plasma's own pieces (the app launcher, tray popups, notifications) keep KDE's layout. Only their colors and materials change. See *Finishing touches* in the README for more Mac-like options.

**My panels were replaced.**
`04-apply.sh --reset-layout` swaps your panels for MacTahoe's, and saves the old layout first. To restore it:

```bash
systemctl --user stop plasma-plasmashell
cp ~/plasma-layout-backup-<date>.appletsrc ~/.config/plasma-org.kde.plasma.desktop-appletsrc
systemctl --user start plasma-plasmashell
```

**The dock hides when a window touches it.**
That's MacTahoe's default ("Dodge windows"). To change it, right-click the dock → *Show Panel Configuration* → *Visibility*. Or run `DOCK_HIDING=none ./scripts/04-apply.sh`.

**Cursor lag or stutter with Glass.**
Glass can be GPU-heavy with lots of windows open. Its README suggests the environment variable `KWIN_DRM_NO_AMS=1`, and switching the software cursor on or off. Lowering the refraction strength also helps.

## Flatpaks

**`error: Failed to install ...: Update is older than current version`** when switching an app from Fedora's Flatpak repo to Flathub with `--reinstall`.
This happens when Fedora's build is newer than Flathub's, which made Flatpak refuse the swap. Uninstall the app first, then install it from Flathub. Uninstalling keeps the app's data in `~/.var/app`. `05-flatpaks.sh --migrate-fedora-kde` does this for you, and puts Fedora's version back if Flathub doesn't have the app.

**`error: Nothing matches org.kde.KStyle.Kvantum in remote flathub`.**
Flathub hasn't published Kvantum for that KDE runtime yet. At the time of writing, that's runtime 6.11. `05-flatpaks.sh` builds it locally from Flathub's own recipe.

**A KDE Flatpak still looks like stock KDE.**
Run it from a terminal (e.g. `flatpak run org.kde.kcalc`) and look for a line saying the `kvantum` style wasn't found. Then check which runtime it uses with `flatpak list --app --columns=application,runtime`:
- `org.fedoraproject.KDE6Platform`: Kvantum can't plug into Fedora's runtime. Migrate the app with `--migrate-fedora-kde`.
- `org.kde.Platform/<version>`: rerun `./scripts/05-flatpaks.sh` to install or build Kvantum for that version.

**A GNOME app looks broken after the GTK override.**
libadwaita apps aren't designed to be themed. Turn it off for just that app:

```bash
flatpak override --user --unset-env=GTK_THEME <app.id>
```

## Fedora upgrades

**`nothing provides system-release(44) needed by rpmfusion-free-release-44-3.noarch from @commandline`** when upgrading to a new Fedora release.
This isn't caused by this project. RPM Fusion's repo packages were installed from a URL, so they're pinned to the old release. Switch them to normal repo packages, reboot, then upgrade again:

```bash
sudo rpm-ostree update \
  --uninstall rpmfusion-free-release --uninstall rpmfusion-nonfree-release \
  --install rpmfusion-free-release --install rpmfusion-nonfree-release
systemctl reboot
```

After the upgrade, run `./scripts/rebuild-glass.sh` and reboot. It creates a new build toolbox for the new release.

## Recovery

**The desktop won't start after an update.**
Choose the previous entry in the boot menu, or run `rpm-ostree rollback` from a text console (Ctrl+Alt+F3) and reboot. Then run `./scripts/rebuild-glass.sh`. To take Glass out entirely, run `sudo rpm-ostree uninstall kwin-glass` and reboot.
