# Desktop apps

Click an icon in the bottom dock, open **Apps**, or press **Alt+F2** to search.
On first launch, a notification above the dock shows setup progress. The app
opens automatically when ready. The same commands work in a shell, including
arguments and paths with spaces.

```bash
blender 'scene 01.blend'
kdenlive
godot --project-manager
inkscape logo.svg --export-filename=logo.png
krita
gimp
flameshot gui
ghostty
```

The third dock icon and **Ctrl+Alt+T** open Ghostty. If setup fails, the desktop shows
the error and opens LXTerminal. Launch Ghostty again to retry.

The first launch needs internet access. The launcher runs as the current
user and stores each app and its dependencies under
`$XDG_DATA_HOME/clor/apps` (by default `~/.local/share/clor/apps`).
Subsequent launches work offline. Apps have separate copies of their
dependencies. Installing several can use more disk than one shared install.

Debian packages come from signed repositories. Godot uses its official
archive and Ghostty uses the community pkgforge-dev AppImage. Both archives
have per-architecture SHA-256 pins. These installations do not update
themselves. A changed recipe, shared helper or image package set selects a
new installation on the next launch. Earlier copies stay on disk. To force
a fresh download, close the app and move its directory out of the store.

## Adding an app

1. Copy [the Inkscape recipe](apps/inkscape.sh) to `apps/NAME.sh`.
   Use a lowercase command name. The image creates its CLI symlink.
2. Have `app::install` write to `payload/` in the private staging directory.
   Debian packages are extracted without running maintainer scripts.
   For upstream archives use `desktop::asset` with a pinned checksum.
3. Have `app::run` locate its resources under `$ROOT` and forward `"$@"`.
   Keep any environment changes local to that app. Avoid launching the
   wrapper recursively by using the absolute executable path.
4. Add `applications/NAME.desktop` with `Exec=/usr/local/bin/desktop-app NAME`
   and include its icon in the Dockerfile. Test a fresh launch as the space
   user, a real operation and a second launch without network access.
