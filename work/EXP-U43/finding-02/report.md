# finding-02: unsanitized menu-items in qmcp.SetFeatureAIManaged overwrites arbitrary dom0 PNG files

- Target: `alex-schose/qubes-mcp` v1.2.0 (`9bf3b7df5118df678fe6c02333120580f17542f5`) on Qubes OS 4.3.2 (`qubes-desktop-linux-common-4.3.1-1.fc41.noarch`)
- Component: `dom0/qmcp/services.py` (`FEATURE_KEYS`, `svc_set_feature`)
- Evidence tier: live bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1`, `qubes-desktop-linux-common-4.3.1-1`, Xen 4.19.6, KSM off) + 3-arm offline harness

## What breaks

`qmcp.SetFeatureAIManaged` allows the hub and every project lead to set `menu-items` and `default-menu-items` to any string up to 4096 characters (`dom0/qmcp/services.py:48, 607-619`), on the premise that allowed feature keys change nothing outside the qube.

On shipped Qubes OS 4.3.2 (`qubes-desktop-linux-common-4.3.1-1`), writing `menu-items` triggers `qubesd`'s `domain-feature-set:menu-items` handler (`qubesappmenusext`), which invokes `/etc/qubes-rpc/qubes.UpdateAppMenusFor+<vm>` -> `runuser -u <dom0-user> -- env DISPLAY=:0 /usr/bin/qvm-appmenus --update --force --quiet -- <vm>`. `Appmenus.appicons_create()` splits `menu-items` on `' '`, builds `expected_icons = [os.path.splitext(x)[0] + '.png' for x in whitelist]`, and joins each entry directly into `srcdirs` and `dstdir` without rejecting slashes or `..` (upstream tracking: `QubesOS/qubes-issues#11324`, not fixed in shipped 4.3.1).

When the hub or a project lead sets `menu-items` to an absolute path (`/home/user/target.desktop`) or a traversal path (`../../vault/apps.icons/org.xfce.terminal.desktop`), `os.path.join` resolves both source and destination to that out-of-directory PNG, and because `UpdateAppMenusFor` passes `--force`, `qubesimgconverter.tint()` unconditionally overwrites the dom0 PNG file in place with a copy tinted in the AI qube's label color.

## Threat model

- Attacker: a compromised hub (`mcp-control`) or any compromised project lead (`ai-<label>-lead`).
- Configuration: default `qubes-mcp` 1.2.0 installation on shipped Qubes OS 4.3.2 (`qubes-desktop-linux-common-4.3.1-1`).
- Boundary crossed: untrusted AI principal (hub or lead) -> dom0 user filesystem integrity (overwriting existing dom0-user-writable PNGs, including user images under `/home/user/` and other qubes' menu icons under `~/.local/share/qubes-appmenus/<other-vm>/apps.icons/` or `apps.tempicons/`). Impact is bounded to overwriting existing PNGs with color-tinted versions (no arbitrary non-PNG content or code execution).

## Fix

Patch: `patch/0001-services-restrict-menu-items-and-default-menu-items-.patch` (based on `9bf3b7d`).

Validate `menu-items` and `default-menu-items` in `svc_set_feature`: allow empty string `""` (to clear) or ASCII-space-separated `.desktop` basenames matching `\A[A-Za-z0-9_][A-Za-z0-9_.+@:-]{0,250}\.desktop\Z` with no control characters (`ord(c) < 32` or `127`) and no `".."`. Update the three dummy `"1"`/`"7"` values in `tests/test_dom0.py` (`Funnel` capping tests) to `"firefox.desktop"` so the full upstream suite passes cleanly.

## Three-arm proof (live bare-metal Qubes OS 4.3.2, KSM off)

Full raw logs: `live-proof/04-arm1-before.txt`, `live-proof/05-arm2-after-and-regression.txt`, `live-proof/06-arm3-reverted.txt`, plus 3-arm harness outputs in `poc/harness-{before,after,reverted}.txt`.

| Arm | `qmcp.SetFeatureAIManaged` reply | `/home/user/e2e-u43-victim.png` in dom0 |
|---|---|---|
| Before (`9bf3b7d`) | `rc=0` (`{"ok": true, ...}`) | SHA-256 changed `02face63...` -> `0a4a9cfd...`; pixel `(0,0)` overwritten `(0,255,0,255)` -> `(255,0,0,255)` |
| After (patched) | `rc=1` (`menu items must be space-separated .desktop file names`) | SHA-256 unchanged `02face63...`; pixel `(0,0)` untouched `(0,255,0,255)` |
| Reverted (`9bf3b7d`) | `rc=0` (`{"ok": true, ...}`) | SHA-256 changed `02face63...` -> `0a4a9cfd...`; pixel `(0,0)` overwritten `(255,0,0,255)` again |

Normal-use regression check after patch: setting `menu-items` to `"org.xfce.terminal.desktop"` returned `rc=0` (`{"ok": true, ...}`).
