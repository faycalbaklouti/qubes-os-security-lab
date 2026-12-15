# Finding 04: `initialize_home` Follows User Symlinks as Root During UID/GID Migration & Nautilus `recent://` Fails on Percent-Encoded Paths

1. **Defense-in-depth (`init/functions:295,297,308,313`):** During boot (`qubes-mount-dirs.service`), `initialize_home()` runs as `root` and adjusts ownership of `/rw/home/<user>` when a template switch changes a user's UID or GID (`find "$home_root/$homedirwithouthome" -uid "$homedir_uid" -print0 | xargs -0 chown "$uid"`). Because `find` matches symlinks via `lstat()` while `chown` and `chgrp` are invoked **without `-h` (`--no-dereference`)**, `root` follows any symlink inside `/rw/home/<user>` owned by the previous UID/GID and changes ownership of the target file on `/`. (Matters only in multi-user, `user-sysmaint-split`, or minimal qubes without `qubes-core-agent-passwordless-root` when switching between templates with differing UIDs/GIDs.)
2. **Functional bug (`qubes-rpc/nautilus/qvm_{dvm,copy,move}_nautilus.py`):** For files selected from GNOME Nautilus **Recent** (`recent://`), `target_uri` is a percent-encoded `file:///...` URI (e.g. `file:///home/user/My%20Report.pdf`), and all three extensions extract `target_uri[7:]` without URL-decoding (`Gio.File.new_for_uri(target_uri).get_path()`), failing on any file whose path contains spaces or non-ASCII characters (and `qvm_dvm_nautilus.py` omits `--` before `file_path`).

## Metadata

| Field | Value |
|---|---|
| **ID** | `EXP-U12-04` |
| **Severity** | `LOW` (defense-in-depth hardening + Nautilus functional bugfix) |
| **Component** | `QubesOS/qubes-core-agent-linux` (`init/functions`, `qubes-rpc/nautilus/qvm_*_nautilus.py`) |
| **Shipped Version / Upstream Commits** | `qubes-core-agent-4.3.48-1.fc44.x86_64`; upstream `main` `573c5c057134`, `release4.3` `e1cf5585c031` |
| **Affected Configuration** | `initialize_home`: opt-in non-passwordless-root qubes undergoing a UID/GID-changing template switch; Nautilus `recent://`: `qubes-core-agent-nautilus` on GNOME templates. |
| **Trust Boundary** | Unprivileged VM user -> VM `root` across UID-changing template switch (`initialize_home`); functional (`nautilus`). |
| **Evidence Tier** | **Live bare-metal Qubes OS 4.3.2** + `aws2` regression script (`bash -n`, `py_compile` clean). |
| **Duplicate Check** | New (checked Advisories 01–65, all tracker patches, and `QubesOS/qubes-issues`). |

## Live Bare-Metal Verification

Tested on live bare-metal Qubes OS 4.3.2 inside a `fedora-44-xfce` AppVM (`qubes-core-agent-4.3.48-1.fc44.x86_64`):

```text
initialize_home: adjusting ownership on /tmp/u12-f04-x402wgbg/rw_home/user to 1000
initialize_home: adjusting groupship on /tmp/u12-f04-x402wgbg/rw_home/user to 1000
[pre-f04] outside_uid:gid=1000:1000 symlink_lstat=1002:1002
initialize_home: adjusting ownership on /tmp/u12-f04-l94bn0oo/rw_home/user to 1000
initialize_home: adjusting groupship on /tmp/u12-f04-l94bn0oo/rw_home/user to 1000
[post-f04] outside_uid:gid=0:0 symlink_lstat=1000:1000
[pre-f04] target_uri[7:] -> '/home/user/My%20Report%202026.pdf'
[post-f04] Gio.File.new_for_uri().get_path() -> '/home/user/My Report 2026.pdf'
```

## Minimal Maintainer-View Fix

Pass `-h` to `chown`/`chgrp` (and `-r` to `xargs`) in `init/functions`, decode `target_uri` via `Gio.File.new_for_uri(target_uri).get_path()` in `qvm_{dvm,copy,move}_nautilus.py`, and pass `'--'` before `file_path` in `qvm_dvm_nautilus.py`.
