# Klotski (GTK 4)

**WARNING: Do not publish!**

> This is 100% (Claude Code) port of GNOME Klotski. Not intended to be published on any software store.

---

An unofficial GTK 4 and libadwaita port of GNOME Klotski, a set of block
sliding puzzles. Move the patterned block to the area bordered by green
markers, sliding the other blocks out of the way, in as few moves as
possible.

Application ID: `io.github.sabriunal.claude-klotski`

This port is not affiliated with the GNOME project and is maintained
separately from the upstream repository.

## Building

With Flatpak:

    flatpak run org.flatpak.Builder --user --install --force-clean build-dir io.github.sabriunal.claude-klotski.yaml
    flatpak run io.github.sabriunal.claude-klotski

With Meson (requires GTK ≥ 4.20, libadwaita ≥ 1.8, libgee, librsvg and Vala):

    meson setup _build
    meson compile -C _build
    meson test -C _build

libgnome-games-support is bundled as a Meson subproject.

## Credits

Based on GNOME Klotski by Lars Rydlinge, Robert Ancell, John Cheetham,
Michael Catanzaro, Arnaud Bonatti and many contributors and translators.
Licensed under the GNU General Public License, version 3 or later.
