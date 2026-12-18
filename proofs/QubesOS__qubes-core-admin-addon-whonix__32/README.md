# QubesOS/qubes-core-admin-addon-whonix#32: with the PR, Whonix qubes no longer read dom0's timezone

With the stock Whonix add-on, a Whonix-Workstation app qube read dom0's timezone from QubesDB. With the PR build, Whonix templates got `anon-timezone` after a qubesd restart. Then the read failed in Whonix-Workstation and Whonix-Gateway qubes, and a Fedora qube still got the timezone. The test set dom0's timezone to `America/New_York`. The runs were on Qubes OS 4.3.2 running nested under KVM, on 13 December 2026, and the logs are [`logs/before-stock.log`](logs/before-stock.log) and [`logs/after-pr32.log`](logs/after-pr32.log).

The installed file hashes below show that both test RPMs carry the add-on code of the shipped release 4.3.7, without and with the PR's change. An earlier version of this page said that the RPMs were built from main at `cc2b3689` and from the PR head `94a3dc3d`. The [record of 16 December 2026](../QubesOS__qubes-core-admin-addon-whonix__32-v3/README.md) corrected that, and it covers more paths with the same two RPMs. The description of [QubesOS/qubes-core-admin-addon-whonix#32](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32) now links that record.

## Result

The test used Whonix-Gateway and Whonix-Workstation template clones, and Whonix-Workstation and Fedora app qubes.

### `anon-timezone` on the template clones after a `qubesd` restart

| Build | Result |
|---|---|
| Stock | unset |
| PR | `1` on both templates, and the Whonix-Workstation app qube inherits it through `check_with_template()` |

### `qubesdb-read /qubes-timezone` in the Whonix-Workstation app qube

| Build | Result |
|---|---|
| Stock | `America/New_York` (`qdb-rc=0`) |
| PR | `Failed to read /qubes-timezone` (`qdb-rc=2`), and `date` prints UTC |

### The same read in the Fedora app qube

| Build | Result |
|---|---|
| Stock | `America/New_York` (`qdb-rc=0`), `EST` |
| PR | `America/New_York` (`qdb-rc=0`), `EST` |

### Switching the Whonix-Workstation app qube to `fedora-44-xfce` and back

This ran only with the PR. On Fedora the qube read `America/New_York` (`EST`). Back on the Whonix template, `/qubes-timezone` was omitted, and the qube showed `UTC`.

## Regression checks and restoring dom0

- The empty-string opt-out, `anon-timezone ''` on the Whonix-Workstation template, survived a qubesd restart unchanged. The feature read back `[]`, with `rc=0`.
- Setting `kicksecure=1` on a qube without a template skipped the `anon-timezone` assignment at the qubesd restart. Removing `kicksecure` enabled `anon-timezone=1` again.
- The Whonix-Gateway app qube booted with `anon-timezone=1`. It omitted `/qubes-timezone`, with `gw-qdb-rc=2`. It kept `onion-grater` active and bootstrapped Tor to `100% (done)`.
- Afterwards the stock `qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch` and the dom0 `UTC` timezone were restored. `rpm -V qubes-core-admin-addon-whonix` was clean.
- All throwaway test qubes were removed.

## What was tested

PR revisions:

- Base (`main`): `cc2b3689c8e0b1f7776dd377043887e4b9302dff`
- PR #32 head: `94a3dc3df92456281ad5876870fd11b782f996b9`

The three packages and the hashes of their installed `/usr/lib/python3.13/site-packages/qubeswhonix/__init__.py`:

- Shipped stock `4.3.7-1.fc41`:
  - RPM SHA-256 `8f3de9cc8800d5eacfa009679503b7d36630af4cfa2a338a9abeffb0b1a75c69`
  - file `f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad`
- Base rebuild `4.3.7-1.l5rebuild.fc41`, with the same file as the shipped one:
  - RPM SHA-256 `4e104f5d9cec923185887ef2fcd379a2a35702c2f064e3c284cebc109d713ae7`
  - file `f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad`
- PR #32 build `4.3.7-1.pr32.fc41`:
  - RPM SHA-256 `6e7e8795ddb29628c83d1e579447c5d333dbd6b65fb06caec1f8d75f0bf73f26`
  - file `7a233c241eb3f69d70149d75705342c9cef628dd61a223cf23cacde54d1d1352`

The "Stock" results above come from the base rebuild, and the "PR" results from the PR #32 build.

## Environment and versions

| Component | Version / Details |
|---|---|
| Host environment | Qubes OS 4.3.2 running nested under QEMU/KVM |
| dom0 boot | `boot_id` `4d6f005e-c18b-4773-b40e-82a531d9513a` |
| Xen hypervisor | `4.19.6` |
| dom0 kernel | `6.18.64-1.qubes.fc41.x86_64` |
| `qubes-core-dom0` | `4.3.53-1.fc41.noarch` |
| `qubes-core-admin-client` | `4.3.36-1.fc41.noarch` |
| Stock addon RPM | `qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch` |
| Whonix templates cloned | `whonix-gateway-18`, `whonix-workstation-18` (Debian 13.5) |
| Fedora template tested | `fedora-44-xfce` |

KSM was enabled on the outer KVM host (`mem-merge=on`) for test capacity and disabled inside dom0. All checks here are functional QubesDB and feature-inheritance tests, with no timing or memory-accounting measurements.

## Reproduction commands

In these commands the Whonix-Workstation template clone ends in `-wst` and its app qube in `-ws`.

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

## What was not covered

This run didn't repeat a fresh Whonix template installation with `qvm-template install`. The checks used the existing template load (`domain-load`) and explicit feature settings on cloned Whonix 18 templates. The [record of 16 December 2026](../QubesOS__qubes-core-admin-addon-whonix__32-v3/README.md) tests the fresh-install path.

## Files

- [`logs/before-stock.log`](logs/before-stock.log): the run with the base rebuild `4.3.7-1.l5rebuild.fc41`.
- [`logs/after-pr32.log`](logs/after-pr32.log): the run with the PR #32 RPM `4.3.7-1.pr32.fc41`.
- [`logs/regressions-and-restore.log`](logs/regressions-and-restore.log): the template switch, the opt-out, the Kicksecure skip, the Tor bootstrap and the restore with `rpm -V`.
- [`logs/unit-ci.log`](logs/unit-ci.log): the lint output on `94a3dc3d`. pylint rated it `10.00/10`, and the log also has the output of `black -l 80 --check`.
- [`logs/full-live-e2e.log`](logs/full-live-e2e.log): the complete dom0 session log.

Models used: tests by Gemini 4 Carbon, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
