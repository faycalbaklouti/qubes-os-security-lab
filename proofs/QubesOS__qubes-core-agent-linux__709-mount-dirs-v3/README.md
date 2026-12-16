# qubes-mount-dirs: no systemd reload at boot (QubesOS/qubes-core-agent-linux#709)

With this change, a qube running systemd no longer asks PID 1 to reload its configuration from
`qubes-mount-dirs.service` at boot. On a live Qubes OS 4.3.2 system, reload requests during boot went from 1 to 0,
in a normal boot and in a custom-persist boot. Mounts, unit states and `/home` stayed the same.

## Live test (12 Dec 2026)

Bare-metal Qubes OS 4.3.2 with Xen 4.19.6. The change was cherry-picked onto `v4.3.48`, built as
`qubes-core-agent` RPMs and installed in a clone of the Fedora 44 template. Each package booted an AppVM twice. Boot
A was a normal boot. Boot B had custom-persist enabled and only `/usr/local` persistent.

| Boot | Stock 4.3.48 | With the change |
|---|---|---|
| Reload requests by `qubes-mount-dirs.service`, A / B | 1 / 1 | 0 / 0 |
| `qubes-mount-dirs` result | success | success |
| Unit states (`dev-disk-by*` left out), mounts, writing to `/home` | baseline | same as stock |

Stock, boot A, from PID 1's journal:

```
[    3.347331] fedora systemd[1]: Reload requested from client PID 419 ('systemctl') (unit qubes-mount-dirs.service)...
reload requests during boot: 1
```

With the change, same boot:

```
reload requests during boot: 0
```

Full logs, unit lists and scripts: [12 Dec proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c0e3bac089a79ddf08a399f352ebb3d844fa1eec/proofs/QubesOS__qubes-core-agent-linux__709/README.md).

The PR branch now has two commits: the fix, then a unit test. The file that ships, `vm-systemd/mount-dirs.sh`, is
byte-identical to the one tested live (git blob `62c58926e67f`). Only the unit test was written again since.

## Repository tests (16 Dec 2026)

`./run-tests` and the shellcheck line of the CI, in a Fedora 44 container set up like the repository's CI
([ci-main.txt](ci-main.txt), [ci-commit1.txt](ci-commit1.txt), [ci-commit2.txt](ci-commit2.txt)):

| Revision | `./run-tests` | shellcheck (113 files) |
|---|---|---|
| main 573c5c05 | 35 tests OK | clean |
| commit 1, the fix | 35 tests OK | clean |
| commit 2, the test | 37 tests OK | clean |

The new test's systemd case fails on main, passes with the fix, and fails again with the fix reverted
([arms.txt](arms.txt)):

```
### arm 709-test-on-main: base origin/main, overlays: qubesagent/test_mount_dirs.py:v3-709
test_00_custom_persist_without_reload (qubesagent.test_mount_dirs.TestMountDirs.test_00_custom_persist_without_reload) ... FAIL
### arm 709-fix-and-test: base v3-709, overlays: 
Ran 2 tests in 0.030s
OK
```

## Not covered

- Debian templates (only Fedora 44 ran live).
- A unit file that a template links into `/rw`. The removed reload used to load it at boot. Without it, such a unit
  is not loaded at boot, as on R4.2. Not tested.
- Boot time. It was not measured, and no speed-up is claimed.

Written with AI assistance: an AI model wrote this page and ran the repository tests, and the live run of 12 Dec is linked with its own logs.

<!-- models: QubesOS/qubes-core-agent-linux#709 -->
## Models used for each step of QubesOS/qubes-core-agent-linux#709

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: no record ties the finding to a session) |
| verification | Claude Opus 5.5 (live bare-metal boots, lane L4-e2e-net, 12 Dec); Claude Opus 5.5 (./run-tests, shellcheck and three test arms, this lane, 16 Dec) |
| code | Claude Opus 5.5 (this lane: every changed line written again, fix and test commits; the posted commit 594b7e6f had no recorded author) |
| review | Claude Opus 5.5 (judge JQ22-L4, 12 Dec), GPT 6.3 Astra (council plan round 1, shape round 2, prose cut and reader round 3, this lane) |
| text | Claude Fable 5.1 (prose_writer.py), cut by GPT 6.3 Astra in prose round 3; one restored clause and the disclosure sentence by Claude Opus 5.5 |
| kind judgement | unknown ([perf:low] set at creation by an unrecorded session; kept unchanged in this lane) |
<!-- /models: QubesOS/qubes-core-agent-linux#709 -->
