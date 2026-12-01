# Path traversal in `dom0` `Appmenus.appicons_create()` overwrites and re-tints other qubes' menu icons

| | |
|---|---|
| **Finding ID** | `H05B-03` |
| **Severity** | **MEDIUM** (`dom0` path traversal / cross-qube menu-icon color spoofing and unisolated `PIL` parsing) |
| **Why this is outside the QSB folder** | Confirmed live in `dom0` against installed `qubes-desktop-linux-common-4.3.1-1.fc41`, but bounded in impact (`v05b-backup-restore`: `CONFIRMED_NON_QSB`, `MEDIUM`). Because the same unsanitized `icon` path is passed to both source and destination `os.path.join()`, an attacker **cannot** inject arbitrary new file content into `dom0` (`src == dst`). Impact is limited to (1) re-tinting another qube's existing menu PNG icon in place with the restored qube's label color (window border colors are NOT affected), and (2) passing an already-existing `.png` file on `dom0` disk to `PIL.Image.open()` (which violates `qubesimgconverter`'s "always load trusted images" rule, but only exposes PIL to untrusted image bytes if the user previously placed an untrusted `.png` in `dom0`). |
| **How it was proven** | **Live `dom0` test using installed `qubes-desktop-linux-common-4.3.1-1.fc41`** (in an isolated temp basedir) + deterministic unit test (`reproducers/H05B-01-to-03-paranoid-restore-and-appicons/run_invariant_tests.py::test_03_appmenus_icon_whitelist_path_traversal`, OK): setting `vm.features['menu-items'] = '../../vault/apps.icons/terminal.desktop'` and calling `Appmenus().appicons_create(vm, force=True)` overwrote `vault/apps.icons/terminal.png` in place, changing pixel `(0, 255, 0)` (green) to `(255, 0, 0)` (red, attacker label `0xcc0000`). **Honest proof bound:** the installed-package PoC called `appicons_create()` directly in a temp basedir; the full `admin.vm.feature.Set +menu-items` -> `qubes.UpdateAppMenusFor` (`--force`) trigger chain was verified line-by-line in installed `dom0` packages. |
| **Affected packages** | `qubes-desktop-linux-common` (`origin/HEAD` `992d022cd39b`, live `qubes-desktop-linux-common-4.3.1-1.fc41`), interacting with `qubes-core-admin` (`4.3.53`) and `qubes-core-admin-client` (`4.3.36`) |
| **Adversarial review** | Hunter [`h05b-backup-restore`](../../verification/adversarial-review/third-pass/h05b-backup-restore-result.json) -> Opposite-family verifier [`v05b-backup-restore`](../../verification/adversarial-review/third-pass/v05b-backup-restore-verdict.json) (`CONFIRMED_NON_QSB`, `MEDIUM`) |
| **Reproducer** | [`reproducers/H05B-01-to-03-paranoid-restore-and-appicons/run_invariant_tests.py`](../../reproducers/H05B-01-to-03-paranoid-restore-and-appicons/run_invariant_tests.py) |
| **Verified fix** | [`patches/third-pass/08-qubes-desktop-linux-common-appicons-traversal.patch`](../../patches/third-pass/08-qubes-desktop-linux-common-appicons-traversal.patch) |

## Plain-English summary

During a normal or `--paranoid-mode` backup restore, an untrusted backup archive (or compromised restore disposable) can set a restored qube's `menu-items` feature to a path containing `../` (for example `../../vault/apps.icons/terminal.desktop`) or an absolute path. `dom0` automatically runs `qvm-appmenus --update --force` on that feature change, and `Appmenus.appicons_create()` joins the unsanitized path directly onto the icon directories without stripping directory components. As a result, `dom0` opens another qube's `.png` icon with Python `PIL` and overwrites it in place with the restored qube's security-label color.

## Technical details

### Root cause

1. **Unrestricted path characters in `menu-items`:** During backup restore, `_handle_appmenus_list()` (`qubesadmin/backup/restore.py:1944-1954`) and feature restore (`restore.py:2179-2185`) call `admin.vm.feature.Set +menu-items` (permitted by wildcard `85-admin-backup-restore.policy:18` in `--paranoid-mode`). `qubes/api/admin.py:1552` (live `1179`) accepts any printable ASCII string matching `\A[\x20-\x7E]*\Z`, which allows `/` and `..`.
2. **Automatic `--force` icon regeneration in `dom0`:** `AppmenusExtension.on_feature_set_menu_items()` (`qubesappmenusext/__init__.py:216-223`) invokes `qubes.UpdateAppMenusFor` -> `qvm-appmenus --update --force --quiet -- <vm.name>` as the `dom0` desktop user (`--force` bypasses the `mtime` check).
3. **Missing basename validation in `Appmenus.appicons_create()`:** Unlike `appmenus_create()` (which checks `os.path.basename`), `Appmenus.appicons_create()` (`qubesappmenus/__init__.py:547-580`, live `509-556`) splits `vm.features['menu-items']` on spaces, computes `icon = os.path.splitext(x)[0] + '.png'`, and passes `icon` directly to `template_for_file(srcdirs, icon)` and `os.path.join(dstdir, icon)`.
4. **In-place overwrite and `PIL` parsing:** For `../../vault/apps.icons/terminal.desktop`, `basedir/<restored-vm>/apps.tempicons/../../vault/apps.icons/terminal.png` resolves to `vault`'s real icon file (`os.path.exists` succeeds), and `qubesimgconverter.tint(src_icon, dst_icon, vm.label.color)` (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:180-185, 339-345`) runs `PIL.Image.open(src_icon).convert('RGBA')` and `img.save(dst_icon)` directly in `dom0`.

### Why impact is bounded

- Because `icon` is identical for both `src_icon` and `dst_icon`, an attacker cannot copy attacker-controlled bytes to an arbitrary `dom0` destination.
- Only existing `.png` files writable by the `dom0` desktop user can be re-tinted/overwritten in place. Qubes window borders (drawn by `xfwm4`/`qubes-guid`) remain unaffected.

## Am I affected? (Safe `dom0` self-check)

```bash
# In dom0: check if any qube has '/' or '..' in menu-items features, and check installed code
qvm-ls --raw-list | while read -r vm; do
  for f in menu-items default-menu-items netvm-menu-items; do
    val=$(qvm-features "$vm" "$f" 2>/dev/null || true)
    echo "$val" | grep -qE '/|\.\.' && echo "SUSPICIOUS $vm $f=$val"
  done
done

grep -n 'splitext' /usr/lib/python3.*/site-packages/qubesappmenus/__init__.py
```

## Workaround, fix, and verification

- **Immediate workaround:** Before restoring an untrusted backup in `--paranoid-mode`, deny `admin.vm.feature.Set +menu-items`, `+default-menu-items`, and `+netvm-menu-items` from `@tag:backup-restore-mgmt` in a drop-in policy file (for example `/etc/qubes/policy.d/30-hardened-backup-restore.policy`). If any qube's icons were re-tinted, regenerate them with `qvm-appmenus --update --force <qube>`.
- **Permanent fix:** [`patches/third-pass/08-qubes-desktop-linux-common-appicons-traversal.patch`](../../patches/third-pass/08-qubes-desktop-linux-common-appicons-traversal.patch) validates every entry in `menu-items` / `default-menu-items` / `netvm-menu-items` (both on `domain-feature-pre-set:*` and inside `Appmenus.appicons_create()`) against a strict basename regex (`\A[a-zA-Z0-9._-]+\.desktop\Z`), rejecting `/`, `..`, and leading `.` traversal components.
- **Verify after patching:** Run `python3 reproducers/H05B-01-to-03-paranoid-restore-and-appicons/run_invariant_tests.py` (`test_03_appmenus_icon_whitelist_path_traversal` fails to overwrite `sibling-vm/apps.icons/term.png` once patched).
