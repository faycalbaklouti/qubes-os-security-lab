# dom0 Salt keeps rendering an old formula file when an update leaves its mtime unchanged

Kind: bug, low. No security impact demonstrated. Tracker note only: seen while testing, no user report, and not shown with official packages.

Salt's local file server in dom0 caches the files it renders under `/var/cache/salt/minion/files/`. It keeps one `hash:mtime` record per file in the `roots/hash/` directory next to it, and it reads a file again only when the mtime changed. If a package update replaces a formula file with different content and the same mtime, `qubesctl` keeps rendering the old cached copy.

## How it was seen

Two test builds of qubes-mgmt-salt-dom0-virtual-machines made on the same day were installed one after the other on Qubes OS 4.3.2 (Salt 3007.15). rpmbuild clamps file mtimes to the changelog date, so both builds installed `qvm/template-gui.jinja` with mtime 2026-12-14 00:00:00 UTC. After the second install, with `rpm -V` clean:

| What | Value |
|---|---|
| sha256 of the installed `/srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja` | `64bebbc2...` (the second build) |
| sha256 of Salt's copy `/var/cache/salt/minion/files/base/qvm/template-gui.jinja` | `8043389f...` (the first build) |
| `/var/cache/salt/minion/roots/hash/base/qvm/template-gui.jinja.hash.md5` | `ea98e1506c70309341bcfbfb1b9e1230:1797206400.0` |
| mtime of the installed file (`stat -c %Y`) | `1797206400` |

The state run then used the first build's macro. `qubesctl saltutil.clear_cache` followed by `qubesctl saltutil.sync_all refresh=true` made Salt read the installed file.

## What is and isn't known

- The official 4.3.19 package carries the date of its version commit as mtime of every file (21 Oct 2026 00:00:00 UTC), so official versions tagged on different days differ. Whether two official builds ever shared a date was not checked.
- On Qubes OS 4.3.2 the install scripts of qubes-mgmt-salt-base, qubes-mgmt-salt-base-topd, qubes-mgmt-salt-dom0-qvm and qubes-mgmt-salt-dom0-update call `saltutil.clear_cache`. Those of qubes-mgmt-salt-dom0-virtual-machines don't.

## Possible change, not sent

Run `qubesctl saltutil.clear_cache` in this package's `%post`, as those four packages do. Not tested, and no user has reported the problem, so it stays here.

Models used: finding by Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
