# End-to-End Proof: `QubesOS/qubes-core-qrexec` `ValidateParser` include containment

- **Upstream base (`main`)**: `af105736920a03d5ad1baa4c0406c67578404d20`
- **Patch commit (unsigned, ready to sign)**: `aa6f9c8d3604299cba6ee5764ed6421a8ee0e298` (tree `101a5a625c79f0c28ecd388aa0fe976a2fc0db28`)
- **Shipped R4.3.2 package tested live**: `qubes-core-qrexec-4.3.15-1.fc41.x86_64` / `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64` (`parser.py` stock sha256 `15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e` -> patched sha256 `2570e4bfa88ee2016e9d8336474cab9014edce2c20f77dd662aa5e9e21729e66`, restored after test)
- **Environment**: Nested Qubes OS 4.3.2 lab (`KSM on at L0`; `hostname=dom0`, `boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, AppVM `e2e-u17-polclient` based on `fedora-44-xfce`).

Note on privilege level verified live: `qubes-policy-admin` runs in `dom0` as the desktop user (`user`, group `qubes`), not `root`. Root-only `0600` files return `Internal error` (`PermissionError`), while `user:user` `0600` files (`/home/user/*`), `root:qubes` `0660` files (`/var/lib/qubes/qubes.xml`), and world-readable files (`/etc/fstab`) are opened and parsed, leaking invalid tokens verbatim on stderr to the calling qube.

## Summary of Results

| Check (from AppVM with argument-scoped `policy.include.Replace +e2e-u17-demo` and `policy.Replace +30-e2e-u17-dir`) | Stock (`4.3.15-1.fc41`) | Patched | Raw Log |
|---|---|---|---|
| `policy.include.Replace+e2e-u17-demo` with `!include /home/user/u17_dom0_secret.txt` (`0600 user:user`) | Leaked `invalid action: DOM0_USER_SECRET_8822` on stderr (`EXIT=1`) | Rejected: `invalid path /home/user/u17_dom0_secret.txt, only paths inside the directories /etc/qubes/policy.d and /etc/qubes/policy.d/include are considered` (`EXIT=1`, no leak) | [before-stock-4.3.15-1.txt](before-stock-4.3.15-1.txt), [after-patched-4.3.15-1.txt](after-patched-4.3.15-1.txt) |
| `policy.include.Replace+e2e-u17-demo` with `!include /var/lib/qubes/qubes.xml` (`0660 root:qubes`) & `/etc/fstab` | Opened both files (`wrong number of fields` / `invalid action: ext4`) | Both rejected before open (`only paths inside the directories ...`) | [before-stock-4.3.15-1.txt](before-stock-4.3.15-1.txt), [after-patched-4.3.15-1.txt](after-patched-4.3.15-1.txt) |
| `policy.Replace+30-e2e-u17-dir` with `!include-dir /tmp/e2e-u17-outside` | Accepted (`EXIT=0`), wrote `/etc/qubes/policy.d/30-e2e-u17-dir.policy` | Rejected (`EXIT=1`), file not created (`CONFIRMED_NOT_CREATED`); `!include-dir .` also rejected cleanly | [before-stock-4.3.15-1.txt](before-stock-4.3.15-1.txt), [after-patched-4.3.15-1.txt](after-patched-4.3.15-1.txt) |
| Regression: valid `!include include/e2e-u17-demo2` + upstream `pytest`, `black`, `pylint` | Works | Live `EXIT=0` + `qubes-policy-lint: OK`; `215 passed` in Fedora 41 container, `black -l 80 --check` clean, `pylint` `10.00/10` | [after-patched-4.3.15-1.txt](after-patched-4.3.15-1.txt), [unit-pytest-215.txt](unit-pytest-215.txt) |

## Untested Scope

- `parser.py` was patched in place on `qubes-core-qrexec-4.3.15-1.fc41.x86_64` (with stock/patched sha256 hashes recorded and restored afterwards) rather than rebuilding the C+Python `qubes-core-qrexec` x86_64 RPM (`qubes-libvchan-devel` not cached in the build container).
- Not tested with custom local `dom0` administrator symlinks pointing outside `/etc/qubes/policy.d` (note `FilePolicy` itself is unchanged; only `ValidateParser` used by `PolicyAdmin` enforces Policy API bounds).
