# finding-02: the Qubes GNOME Software plugin isn't shipped for R4.3, and on Debian 13 its quit-on-close hook never attaches

Status: confirmed (repository metadata, builds, live). Kind and priority proposed for the judge: `[bug:low]`, tracker-only (packaging and behaviour of an unreleased feature; no user report, no security impact). Evidence tiers: repository metadata fetched 14 Dec 2026; Fedora 44 and Debian 13 container builds of `QubesOS/qubes-gnome-software-plugin` `13c83e04`; live standing nested Qubes OS 4.3.2 lab `e2e1-lab2` (KSM on at L0, dom0 boot_id `c9003412-a75d-4e74-b4a9-3f31cef0422d`), in clones of `debian-13-xfce` and `fedora-44-xfce` with GNOME Software installed from the distribution repositories (the same versions the `debian-13` and `fedora-44-gnome` templates have).

## What breaks

1. **Not shipped.** The plugin that makes GNOME Software behave in a template (`gs-plugin-qubes.c`: hide the "Open" button, drop screenshots, and quit GNOME Software when its window closes) is in no R4.3 repository: `yum.qubes-os.org/r4.3/{current,current-testing,security-testing}/vm/fc44` (212 package names) and `deb.qubes-os.org/r4.3/vm` `trixie` and `trixie-securitytesting` contain no `gnome-software` package (`poc/qubes-fc44-current-vm-packages.txt`, `poc/qubes-trixie-repo-packages.txt`). Only `qubes-builderv2` `example-configs/qubes-os-main.yml` (the R4.4 development config) lists it.
2. **Debian packaging.** The Debian build produces `qubes-gnome-software-plugin_1.0.0-1_all.deb`: `Architecture: all`, yet it contains an x86-64 ELF in a triplet directory, `/usr/lib/x86_64-linux-gnu/gnome-software/plugins-22/libgs_plugin_qubes.so`, and depends only on an unversioned `gnome-software`. The plugin loads only from the `plugins-<API>` directory of the GNOME Software it was built against (Debian 13: GNOME Software 48.3, API 22; Fedora 44: 50.4, API 23), so an update that changes the API leaves it installed but unused. lintian 2.122.0+deb13u1 (`poc/lintian.txt`) reports `E: arch-independent-package-contains-binary-or-object`, `E: triplet-dir-and-architecture-mismatch`, `E: unstripped-binary-or-object` and `E: no-copyright-file`, among others.
3. **On Debian 13 the quit-on-close hook never attaches.** The plugin connects GNOME Software's first window's `hide` signal to `g_application_quit()` inside `gs_plugin_qubes_init()`, the GObject instance initialiser, which returns early when there is no `GtkApplication` or no window yet. Live, with the window closed through `WM_DELETE_WINDOW`:

| Template clone | GNOME Software | Plugin loaded | After the window closed | Plugin message |
|---|---|---|---|---|
| debian-13-xfce + GNOME Software | 48.3-2 (API 22) | yes: `opened plugin /usr/lib/x86_64-linux-gnu/gnome-software/plugins-22/libgs_plugin_qubes.so: qubes` | still running 40 s later | none (neither "Window closed!" nor "Failed to find windows") |
| same, plugin moved away | 48.3-2 | no | still running 40 s later | none |
| fedora-44-xfce + GNOME Software | 50.4-2.fc44 (API 23) | yes: `opened plugin /usr/lib64/gnome-software/plugins-23/libgs_plugin_qubes.so: qubes` | exited | `GsPluginQubes Window closed! Exiting Gnome Software` |

So on Debian the plugin changes nothing about closing: GNOME Software stays running in the background exactly as without the plugin. On Fedora the hook works. (On Fedora my window-closing helper didn't find the GTK 4 window, so what hid it there is not established; the point is that the hook was attached and fired.)

4. **Who relies on it.** The GSoC 2026 user interface for installing software, `QubesOS/qubes-manager#460` (open, `e542289`, "Add 'Install applications' button", part of QubesOS/qubes-issues#6310), starts `qubes.StartApp+org.gnome.Software` in the root template with `run_service_for_stdio()` and waits for it to return. Its comment says the quit-on-close behaviour "is enforced by qubes-gnome-software-plugin". With a Debian template that wait would therefore not end when the user closes the window. Two more open PRs from the same project, QubesOS/qubes-builder-rpm#152 ("Add Gnome Software and PackageKit by default") and QubesOS/qubes-builder-debian#97 ("Add Gnome Software by default"), would put GNOME Software into every template, so the Debian case would become the default one. Not tested end to end: neither the plugin nor that PR is installable on R4.3 today. After GNOME Software returns, the PR only re-reads `qvm-appmenus --get-available` and doesn't run `qvm-sync-appmenus`; a Flatpak install doesn't trigger a menu sync either (SUMMARY, Flatpak section).

## Fix (not prepared; for the maintainer-view review)

- Plugin: attach the hook when the window exists, for example in `setup_async` or on the `GtkApplication` `window-added` signal, instead of in the instance initialiser. Not built or tested.
- Debian packaging: `Architecture: any`, `Depends: ${shlibs:Depends}, ${misc:Depends}` and a versioned `gnome-software` dependency matching the plugin API, so an API change becomes an install-time conflict instead of an unused plugin.
- Publishing the plugin for R4.3, or documenting that the qubes-manager button needs R4.4.

## Duplicate check (14 Dec 2026)

GitHub search `repo:QubesOS/qubes-issues gnome-software plugin`: QubesOS/qubes-issues#10983 ("Gnome Software cannot display app screenshots in templates", closed; the screenshot part of the plugin's job) and older unrelated items; `repo:QubesOS/qubes-issues flatpak` (69 results) has nothing on the plugin. Ledger e4 noted the `Architecture: all` line from source only. We don't comment on QubesOS/qubes-manager#460 (another contributor's open PR); the observation stays in this tracker note.
