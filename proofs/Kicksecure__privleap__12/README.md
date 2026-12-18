# privleap#12: standard input reached the next action of a config file, and the head stopped it

privleap gave standard input to the second of two actions in a config file, even though only the first one enabled it. It also accepted two `StreamStdin` keys in one action without an error. With the head of the pull request, the second action got no input, and privleapd refused to start with the duplicate key. Two real actions on the gateway worked with both builds.

Both revisions were built as Debian packages. They ran in clones of the Qubes `whonix-workstation-18` and `whonix-gateway-18` templates on Qubes OS 4.3.2, running nested under KVM. The test used the packaged privleapd service and the leaprun client. The full output is in [`logs/full-base.log`](logs/full-base.log) and [`logs/full-head.log`](logs/full-head.log).

Pull request: [Kicksecure/privleap#12](https://github.com/Kicksecure/privleap/pull/12), closed without merging on 14 December 2026. The commit [ArrayBolt3/privleap@64790b1](https://github.com/ArrayBolt3/privleap/commit/64790b14684257eaf8da7b10a2c1d0dca2bc726d) of the maintainer, on the `arraybolt3/trixie` branch, has the same reset. So the audit's account closed the pull request in its favour. These runs cover head `643255e8` of the pull request, not that commit. The issue, [Kicksecure/privleap#11](https://github.com/Kicksecure/privleap/issues/11), was still open on 18 December 2026.

## Result

| Case | Base `f78dcfdd` | Head `643255e8` |
|---|---|---|
| A: two actions, only the first enables stdin | `rc=0`, `output=[L5-STDIN-BLEED-MARKER]` | `rc=0`, `output=[]` |
| B: the same key twice in one action | accepted, `leaprun l5-dup` echoed the input marker | refused, privleapd didn't start |
| The two real actions on the gateway, through `leaprun` | `rc=0` | `rc=0` |

In case A, the first action sets `StreamStdin=true`, and the second runs `Command=/usr/bin/cat` without that key. The test then sent a marker to the second action with `printf ... | leaprun l5-second`. Case B puts `StreamStdin=false` and `StreamStdin=true` in `[action:l5-dup]`, and the head logged `Multiple 'StreamStdin' keys in action 'l5-dup'`. The two real actions are the `anondate-verified-only-*` actions of the gateway. The decisive lines of the base, from [`logs/before-base.log`](logs/before-base.log):

```text
--- Case A: two sections where only first sets StreamStdin=true:
[...]
leaprun l5-second rc=0 output=[L5-STDIN-BLEED-MARKER]
[...]
--- Case B: duplicate StreamStdin keys in a single action:
[...]
leaprun l5-dup rc=0 output=[L5-DUP-STDIN-MARKER]
```

The same cases with the head, from [`logs/after-head.log`](logs/after-head.log):

```text
--- Case A: two sections where only first sets StreamStdin=true:
[...]
leaprun l5-second rc=0 output=[]
[...]
--- Case B: duplicate StreamStdin keys in a single action:
[...]
parse_config_file: ERROR: Error parsing config: '/etc/privleap/conf.d/l5-dup.conf:5:error:Multiple 'StreamStdin' keys in action 'l5-dup''
main: CRITICAL: Failed initial config load!
[...]
leaprun l5-dup rc=1 output=[ERROR: Could not connect to privleapd!]
```

A direct check of `parse_config_file` agrees with the live runs on both revisions, from [`logs/unit-ci.log`](logs/unit-ci.log):

```text
base: multi_section=[('a1', True), ('a2', True)] | duplicate_key='ACCEPTED_WITHOUT_ERROR'
head: multi_section=[('a1', True), ('a2', False)] | duplicate_key="/tmp/tmptv1zs42b/2.conf:5:error:Multiple 'StreamStdin' keys in action 'dup'"
```

## Reproduction commands

The quoted line break in `printf` appears as `\n` in the logs.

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

## What was tested

- Base (`master`): `f78dcfdd585f6f90ef8b32133967a98afaa90ba3`
- PR #12 head: `643255e82a77467a41b7dd6b390fceb066862595`

Version `3:7.2-1` of privleap was built as a Debian package from each revision. The SHA-256 values:

- Base `f78dcfdd` DEB: `f700d81057b7ef30477302c2200a7a04964715d41175b3b5468101ccdb962c1a`
- Base, installed module: `bac5aa8766c7aea22a92199dd48c22751adaa02bfc8c731ecb7ea45f9bf81276`
- PR #12 `643255e8` DEB: `adb5253f191e1df8a6d3589de7fba26c74571d13fd1758e4b8b8d5d843549814`
- PR #12, installed module: `9eaf5bda18bd030aa9a2cc91e235971fb62b942776cd4f98fbb444e076558653`

The installed module is `/usr/lib/python3/dist-packages/privleap/privleap.py`.

## Environment

| Component | Version |
|---|---|
| Host | Qubes OS 4.3.2 nested under QEMU/KVM, Xen `4.19.6` |
| Guests | Whonix 18 (Debian 13.5), qube kernel `6.18.64-1.qubes.fc41.x86_64` |
| `privleap` | `3:7.2-1` `.deb`, built from the base and from the head |

The dom0 `boot_id` was `4d6f005e-c18b-4773-b40e-82a531d9513a`. KSM was on in the outer KVM host (`mem-merge=on`) for test capacity and off inside dom0. All checks here are functional checks of the daemon configuration and IPC, with no timing or memory-accounting measurements.

## Not covered

- Upstream `autopkgtest` as a pass or fail gate. Instead, the run used the packaged `privleapd` systemd service and the leaprun client directly on live Qubes-Whonix 18 qubes. It added a direct `parse_config_file` unit check.
- The maintainer's commit `64790b1`.

## Files

- [`logs/full-base.log`](logs/full-base.log) and [`logs/full-head.log`](logs/full-head.log): the complete runs, with the cleanup and the gateway check.
- [`logs/before-base.log`](logs/before-base.log): the base run, up to case B.
- [`logs/after-head.log`](logs/after-head.log): the same with the head.
- [`logs/regression-actions.log`](logs/regression-actions.log): the cleanup and the normal-use check on Whonix-Gateway with the head.
- [`logs/unit-ci.log`](logs/unit-ci.log): the direct `parse_config_file` comparison of base and head.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces in folded blocks, and the summary written for the pull request.

Models used: tests by Gemini 4 Carbon, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
