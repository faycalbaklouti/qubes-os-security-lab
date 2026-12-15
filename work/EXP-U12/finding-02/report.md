# Finding 02: `qubes-pdf-converter` Follows Destination Symlinks Across `/tmp` -> `/home` (`EXDEV`)

When `qvm-convert-pdf` or `qvm-convert-file` sanitizes files inside an untrusted directory (such as an extracted `.tar` or `.zip` archive in `/home/user/...`), `Job._start()` moves the sanitized output from `/tmp` (`tmpfs`) to `self.path.parent` (`/rw` `ext4`) via `shutil.move()`. Across filesystems (`EXDEV`), `shutil.move()` falls back to `shutil.copy2()`, which opens an existing destination symlink (`<stem>.trusted.pdf` or `<stem>.trusted.ogv`) for writing without `O_NOFOLLOW` and overwrites the symlink target.

## Metadata

| Field | Value |
|---|---|
| **ID** | `EXP-U12-02` |
| **Severity** | `LOW` (arbitrary user-file clobber / directory redirection when sanitizing an untrusted directory containing symlinks) |
| **Component** | `QubesOS/qubes-app-linux-pdf-converter` (`qubespdfconverter/client.py`) |
| **Shipped Version / Upstream Commit** | `qubes-pdf-converter-2.2.1-1.fc44.noarch`; upstream `main` `7ea66b6b668d1005ca8bac66e4110803795a97ef` |
| **Affected Configuration** | **Default** Qubes OS 4.3.2 (`qubes-pdf-converter` is installed by default via `qubes-vm-recommended`). |
| **Trust Boundary** | Untrusted archive/directory contents -> caller AppVM/vault user files. |
| **Evidence Tier** | **Live bare-metal Qubes OS 4.3.2** (`st_dev(/tmp)=47`, `st_dev(/home/user)=51728`) + `pytest` (`96/96` passing). |
| **Duplicate Check** | New. `#11393` / PR `#67` covers `Job._archive()` `Path.rename()` failing with `EXDEV` when the input PDF itself sits in `/tmp`; `#11394`, `#11397`, Advisory 33, and Advisory 41 (`S6-16`) do not touch `Job._start()` output destination symlink checks. |

## Root Cause

`expand_dir()` (`qubespdfconverter/client.py:246-259`) explicitly skips symlinks (`if entry.is_symlink(): continue`) when enumerating `.pdf` inputs inside an untrusted directory. However, `Job._start()` (`client.py:832-837`) writes the reconstructed output to `/tmp/qvm-sanitize-XXXX/<stem>.trusted.pdf` and calls:

```python
shutil.move(self.output, Path(self.path.parent, self.output.name))
```

Because `/tmp` (`tmpfs`) and `/home/user` (`/dev/xvdb` `ext4`) reside on different filesystems, `os.rename()` raises `EXDEV` inside `shutil.move()`. `shutil.move()` first checks `os.path.isdir(dst)` (following symlinks to directories and placing the file inside the target directory) and otherwise calls `shutil.copy2(src, dst)` -> `open(dst, "wb")`, overwriting the target of any symlink `<stem>.trusted.pdf` planted next to `<stem>.pdf`.

## Live Bare-Metal Verification

Tested on live bare-metal Qubes OS 4.3.2 inside a `fedora-44-xfce` AppVM (`qubes-pdf-converter-2.2.1-1.fc44.noarch`):

```text
[live-f02] st_dev(/tmp)=47 st_dev(/home/user)=51728 cross_fs=True
[pre-f02] err=None canary_overwritten=True
[post-f02] err='RepresentationError: Refusing to overwrite symlink or directory: doc.trusted.pdf' canary_overwritten=False
```

## Minimal Maintainer-View Fix

Reject destination paths where `is_symlink()` or `is_dir()` is true before moving `self.output` in `Job._start()` (and before archiving in `Job._archive()`), raising `RepresentationError`. All `96/96` unit tests in `qubespdfconverter/tests/` pass.
