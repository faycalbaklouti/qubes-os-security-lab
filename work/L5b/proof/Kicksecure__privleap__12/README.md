# Kicksecure/privleap#12 end-to-end test

I built `privleap` (`3:7.2-1`) as Debian packages from base `f78dcfdd` and PR head `643255e8`, installed each into Qubes `whonix-workstation-18` and `whonix-gateway-18` template clones on Qubes OS 4.3.2, and tested `privleapd` + `leaprun` live. On the base package, setting `StreamStdin=true` on `[action:l5-first]` bled into a following `[action:l5-second]` (`Command=/usr/bin/cat`) that omitted `StreamStdin`, echoing `L5-STDIN-BLEED-MARKER`, and duplicate `StreamStdin` keys in one action were silently accepted. With PR #12, `l5-second` received no stdin (`output=[]`), `privleapd` rejected the duplicate-key config with `Multiple 'StreamStdin' keys in action 'l5-dup'`, and real `anondate` privleap actions on the gateway continued to succeed (`rc=0`).

## What was tested

PR: [Kicksecure/privleap#12](https://github.com/Kicksecure/privleap/pull/12)

| Revision | Commit SHA |
|---|---|
| Base (`master`) | `f78dcfdd585f6f90ef8b32133967a98afaa90ba3` |
| PR #12 head | `643255e82a77467a41b7dd6b390fceb066862595` |

## Environment and versions

| Component | Version / Details |
|---|---|
| Host environment | Nested Qubes OS 4.3.2 lab under QEMU/KVM (`boot_id` `4d6f005e-c18b-4773-b40e-82a531d9513a`, Xen `4.19.6`) |
| Guest OS | Whonix 18 (Debian 13.5, VM kernel `6.18.64-1.qubes.fc41.x86_64`) |
| `privleap` | `3:7.2-1` `.deb` built from base and PR head |

KSM was enabled on the outer KVM host (`mem-merge=on`) for test capacity and disabled inside dom0. All checks here are functional daemon configuration and IPC checks, with no timing or memory-accounting measurements.

| Build | `.deb` SHA-256 | `/usr/lib/python3/dist-packages/privleap/privleap.py` SHA-256 |
|---|---|---|
| Base `f78dcfdd` | `f700d81057b7ef30477302c2200a7a04964715d41175b3b5468101ccdb962c1a` | `bac5aa8766c7aea22a92199dd48c22751adaa02bfc8c731ecb7ea45f9bf81276` |
| PR #12 `643255e8` | `adb5253f191e1df8a6d3589de7fba26c74571d13fd1758e4b8b8d5d843549814` | `9eaf5bda18bd030aa9a2cc91e235971fb62b942776cd4f98fbb444e076558653` |

## Reproduction commands

```sh
# Case A: two sections where only the first sets StreamStdin=true
cat > /etc/privleap/conf.d/l5-stdin.conf << 'EOF'
[action:l5-first]
Command=/usr/bin/true
AuthorizedUsers=user
StreamStdin=true

[action:l5-second]
Command=/usr/bin/cat
AuthorizedUsers=user
EOF
systemctl restart privleapd
printf 'L5-STDIN-BLEED-MARKER
' | leaprun l5-second

# Case B: duplicate StreamStdin keys in one section
cat > /etc/privleap/conf.d/l5-dup.conf << 'EOF'
[action:l5-dup]
Command=/usr/bin/cat
AuthorizedUsers=user
StreamStdin=false
StreamStdin=true
EOF
systemctl restart privleapd
journalctl -u privleapd -n 10 --no-pager
```

## Results

| Scenario | Base `f78dcfdd` DEB | PR #12 `643255e8` DEB |
|---|---|---|
| Multi-section config (`StreamStdin=true` only in `[action:l5-first]`), `printf ... \| leaprun l5-second` | `rc=0`, `output=[L5-STDIN-BLEED-MARKER]` (stdin bled into `l5-second`) | `rc=0`, `output=[]` (`l5-second` received no stdin) |
| Duplicate `StreamStdin=false` + `StreamStdin=true` in `[action:l5-dup]` | Accepted; `privleapd` active, `leaprun l5-dup` echoed `L5-DUP-STDIN-MARKER` | Rejected; `privleapd` logged `Multiple 'StreamStdin' keys in action 'l5-dup'` and refused startup |
| Real gateway `anondate-verified-only-*` actions via `leaprun` | `rc=0` | `rc=0` |

## What was not covered

- Upstream `autopkgtest` was not used as a pass/fail gate; instead, the packaged `privleapd` systemd service and `leaprun` client were exercised directly on live Qubes-Whonix 18 VMs alongside a direct `parse_config_file` unit check.

## Files

- [`logs/before-base.log`](logs/before-base.log): live `privleapd` + `leaprun` run on base `f78dcfdd` DEB.
- [`logs/after-head.log`](logs/after-head.log): live `privleapd` + `leaprun` run on PR #12 `643255e8` DEB.
- [`logs/regression-actions.log`](logs/regression-actions.log): cleanup and normal-use `anondate-verified-only-*` `leaprun` regression on Whonix-Gateway.
- [`logs/unit-ci.log`](logs/unit-ci.log): direct `parse_config_file` unit comparison on base vs head.
