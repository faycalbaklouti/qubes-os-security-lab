# QubesOS/qubes-core-admin-addon-whonix#32 end-to-end test

I built `qubes-core-admin-addon-whonix` as Fedora 41 dom0 RPMs from base `cc2b3689` and PR head `94a3dc3d`, installed each in a Qubes OS 4.3.2 dom0 with `America/New_York` configured as the dom0 timezone, and tested Whonix and Fedora qubes against both builds. With the stock rebuild, Whonix templates did not receive `anon-timezone`, and `qubesdb-read /qubes-timezone` inside a Whonix-Workstation AppVM returned `America/New_York`. With the PR #32 RPM, restarting `qubesd` set `anon-timezone=1` on the Whonix template clones, `qubesdb-read /qubes-timezone` inside both Whonix-Workstation and Whonix-Gateway exited `2` (`Failed to read /qubes-timezone`), and switching the AppVM's template to `fedora-44-xfce` restored `America/New_York`.

## What was tested

PR: [QubesOS/qubes-core-admin-addon-whonix#32](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32)

| Revision | Commit SHA |
|---|---|
| Base (`main`) | `cc2b3689c8e0b1f7776dd377043887e4b9302dff` |
| PR #32 head | `94a3dc3df92456281ad5876870fd11b782f996b9` |

## Environment and versions

| Component | Version / Details |
|---|---|
| Host environment | Nested Qubes OS 4.3.2 lab under QEMU/KVM (`boot_id` `4d6f005e-c18b-4773-b40e-82a531d9513a`) |
| Xen hypervisor | `4.19.6` |
| dom0 kernel | `6.18.64-1.qubes.fc41.x86_64` |
| `qubes-core-dom0` | `4.3.53-1.fc41.noarch` |
| `qubes-core-admin-client` | `4.3.36-1.fc41.noarch` |
| Stock addon RPM | `qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch` |
| Whonix templates cloned | `whonix-gateway-18`, `whonix-workstation-18` (Debian 13.5) |
| Fedora template tested | `fedora-44-xfce` |

KSM was enabled on the outer KVM host (`mem-merge=on`) for test capacity and disabled inside dom0. All checks here are functional QubesDB and feature-inheritance tests, with no timing or memory-accounting measurements.

| Artifact | RPM SHA-256 | `/usr/lib/python3.13/site-packages/qubeswhonix/__init__.py` SHA-256 |
|---|---|---|
| Shipped stock `4.3.7-1.fc41` | `8f3de9cc8800d5eacfa009679503b7d36630af4cfa2a338a9abeffb0b1a75c69` | `f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad` |
| Base rebuild `4.3.7-1.l5rebuild.fc41` | `4e104f5d9cec923185887ef2fcd379a2a35702c2f064e3c284cebc109d713ae7` | `f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad` |
| PR #32 build `4.3.7-1.pr32.fc41` | `6e7e8795ddb29628c83d1e579447c5d333dbd6b65fb06caec1f8d75f0bf73f26` | `7a233c241eb3f69d70149d75705342c9cef628dd61a223cf23cacde54d1d1352` |

## Reproduction commands

```sh
timedatectl set-timezone America/New_York
rpm -Uvh --oldpackage --force qubes-core-admin-addon-whonix-4.3.7-1.l5rebuild.fc41.noarch.rpm
systemctl restart qubesd
qvm-features e2e-l5-wst anon-timezone
qvm-run -p -u user e2e-l5-ws 'qubesdb-read /qubes-timezone; echo qdb-rc=$?; date'

rpm -Uvh --force qubes-core-admin-addon-whonix-4.3.7-1.pr32.fc41.noarch.rpm
systemctl restart qubesd
qvm-features e2e-l5-wst anon-timezone
qvm-run -p -u user e2e-l5-ws 'qubesdb-read /qubes-timezone; echo qdb-rc=$?; date'
```

## Results

| Scenario (dom0 timezone `America/New_York`) | Base `cc2b3689` RPM | PR #32 `94a3dc3d` RPM |
|---|---|---|
| `anon-timezone` feature on `e2e-l5-gwt` and `e2e-l5-wst` after `qubesd` restart | Unset | `1` on both templates (AppVM `e2e-l5-ws` inherits via `check_with_template()`) |
| `qubesdb-read /qubes-timezone` inside Whonix AppVM `e2e-l5-ws` | `America/New_York` (`qdb-rc=0`) | `Failed to read /qubes-timezone` (`qdb-rc=2`), `date` prints UTC |
| `qubesdb-read /qubes-timezone` inside Fedora AppVM `e2e-l5-fed` | `America/New_York` (`qdb-rc=0`), `EST` | `America/New_York` (`qdb-rc=0`), `EST` |
| Switching `e2e-l5-ws` template to `fedora-44-xfce` and back to `e2e-l5-wst` | n/a | `America/New_York` (`EST`) on Fedora; `/qubes-timezone` omitted (`UTC`) back on Whonix |

## Regression checks and dom0 restoration

- Empty-string opt-out (`qvm-features e2e-l5-wst anon-timezone ''`) survived a `qubesd` restart unchanged (`[]`, `rc=0`).
- Setting `kicksecure=1` on a template-less qube skipped `anon-timezone` assignment on `qubesd` restart; removing `kicksecure` re-enabled `anon-timezone=1`.
- Whonix-Gateway AppVM `e2e-l5-gw` booted with `anon-timezone=1`, omitted `/qubes-timezone` (`gw-qdb-rc=2`), kept `onion-grater` active, and bootstrapped Tor to `100% (done)`.
- Stock `qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch` and dom0 `UTC` timezone were restored afterwards (`rpm -V qubes-core-admin-addon-whonix` clean), and all throwaway `e2e-l5-*` qubes were removed.

## What was not covered

- Fresh installation of a Whonix template via `qvm-template install` during the run was not repeated; existing template load (`domain-load`) and explicit feature-set paths were exercised directly on cloned Whonix 18 templates.

## Files

- [`logs/before-stock.log`](logs/before-stock.log): before run with rebuilt base RPM `4.3.7-1.l5rebuild.fc41`.
- [`logs/after-pr32.log`](logs/after-pr32.log): after run with PR #32 RPM `4.3.7-1.pr32.fc41`.
- [`logs/regressions-and-restore.log`](logs/regressions-and-restore.log): template-switch, empty-string opt-out, Kicksecure skip, Tor bootstrap regression, and `rpm -V` stock restoration.
- [`logs/unit-ci.log`](logs/unit-ci.log): `pylint` (`10.00/10`) and `black -l 80 --check` output on `94a3dc3d`.
- [`logs/full-live-e2e.log`](logs/full-live-e2e.log): complete unbroken dom0 session log.
