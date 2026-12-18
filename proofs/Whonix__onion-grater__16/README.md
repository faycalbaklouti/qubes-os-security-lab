# onion-grater `HS_DESC` filter: first end-to-end test (Whonix/onion-grater#16)

With the opt-in Bisq or OnionShare profile, one Whonix workstation could watch the onion services that another workstation on the same gateway publishes and looks up. Tor sends every `HS_DESC` event to every control connection that subscribed. With the `HS_DESC` fix on top of PR #16, the watcher got none of those events and the other workstation got every event it needed. The test ran twice on Whonix 18 KVM images connected to the real Tor network, and again on Qubes-Whonix on bare metal.

A known limit was reproduced and remains: if the watcher has looked up an address itself and then sends `SIGNAL NEWNYM`, it still gets the `RECEIVED` event when the other workstation visits that address.

The pull request is still open on 18 Dec 2026. Its branch is now one commit, and its description links [a later test of that commit](../Whonix__onion-grater__16-r2/README.md). This test used the earlier PR #16 head `9a658c5` with the fix on top.

## Result

Workstation A listens for `HS_DESC` events, and workstation B performs the actions below. Runs 1 and 2 gave identical counts.

| Case | PR #16 head (before) | PR #16 head + fix (after) |
|---|---|---|
| `40_bisq`: events A got about B's new onion | 16 `UPLOAD` + 16 `UPLOADED` | none |
| `40_bisq`: events A got about B's two `HSFETCH` lookups | `RECEIVED` + 6 `FAILED` | none |
| `40_bisq`: B's own events (UPLOAD/UPLOADED, RECEIVED, FAILED) | all | all (16/16 UPLOAD, 16 UPLOADED, RECEIVED, FAILED) |
| `40_onionshare`: events A got about B's onion | 2 `CREATED`, 16 `UPLOAD`, 14 `UPLOADED` | none |
| `40_onionshare`: the stem call of B with `await_publication=True` (see Commands) | completed in 3.6 s | completed in 3.5 s |
| B visits an onion over SOCKS that A never looked up | A got `RECEIVED` | A got nothing |
| Known limit: A sends `HSFETCH X`, `SIGNAL NEWNYM`; B then visits X | A got `RECEIVED X` | A got `RECEIVED X` (limit reproduced) |
| `--complain` with `40_bisq` | A got all 39 events | A got all 39 events (unchanged) |
| Browsing from A and B (check.torproject.org API, www.torproject.org) | `IsTor: true`, HTTP 200 | `IsTor: true`, HTTP 200 |
| onion-grater tracebacks in the journal | 0 | 0 |

onion-grater 3:14.4-1, as shipped in the image, behaves like the PR #16 head here. A got the same 39 events ([`run2/traces/shipped-bisq.txt`](run2/traces/shipped-bisq.txt)).

## Qubes-Whonix

The same cases ran twice on Qubes-Whonix: a Whonix-Gateway 18 qube and two Whonix-Workstation 18 qubes on Qubes OS 4.3.2 on bare metal. With the fix, workstation A got 0 `HS_DESC` events about B in every normal case, B kept all its own events, and the `NEWNYM` limit reproduced. Details, versions and traces are in [`qubes-whonix/README.md`](qubes-whonix/README.md).

## Setup of the KVM run

The live KVM test used a Whonix gateway and workstations on the real Tor network.

- Images: Whonix 18.2.4.3 for KVM, CLI flavour (`Whonix-CLI-18.2.4.3.Intel_AMD64.qcow2.libvirt.xz`, sha512 `eb54dd440a32861c...a06b105b0b`). The signature was checked against Patrick Schleizer's key, `916B 8D99 C38E AF5E 8ADC 7A2A 8D66 066A 2EEA CCDA`.
- Packages as shipped in the image, not upgraded. The gateway had `onion-grater 3:14.4-1`, `tor 0.4.9.18-1~d13.trixie+1` and kernel `6.12.118+deb13-amd64`. Both workstations had `python3-stem 1.8.2-1.1`.
- Network: one gateway and two workstations on one internal L2 segment. The gateway had eth0 on QEMU user NAT to the internet and eth1 at 10.152.152.10. Workstation A was 10.152.152.11 and B was 10.152.152.12, set in `/etc/network/interfaces.d/30_non-qubes-whonix`. A small UDP hub, `scripts/l2hub.py`, replaced the point-to-point UDP link of the image.
- QEMU 8.2.2 with KVM. KSM was on at the host. No timing or memory numbers are claimed here.
- Each VM got a throwaway command runner on a virtio-serial port (`scripts/d4-runner.py`, `scripts/inject.sh`). Apart from the address of B, that was the only change to the images. The VM overlays were deleted after the run.
- Tor bootstrapped with the default configuration of the image. onion-grater ran as the shipped systemd service, `/usr/lib/onion-grater --listen-interface eth1 --listen-port 9051`, with the merger in `ExecStartPre`.
- The profiles were enabled with `onion-grater-add 40_bisq` or `onion-grater-add 40_onionshare`. The real `onion-grater-merger` merged each with `30_whonix-default.yml`. `--complain` was added with a runtime drop-in, and `run2/all.log` shows the resulting `ExecStart`.

The sha256 of `/usr/lib/onion-grater` in each variant (`tested-files.sha256`):

- shipped, from the Whonix image: `c62deb7fc39ba83d81aadfa63ccee14da13327a21688899c0b6c8db92a2fef64`
- before, the PR #16 head `9a658c5451b427b0a36df3d32ab00c1e8737c950`, which also provided `onion-grater-merger`, `40_bisq.yml` and `40_onionshare.yml`: `b7219527fe539f1e769d313182b56c431464fcb6ea732d04fd40c7f2b0e9a304`
- after, the PR #16 head plus `hsdesc-fix.diff` (commit `0001-*.patch`): `cc7588b1d85fdc338f243bea03d3d2b5a709093bbdefc44920e907454874ba4a`

## Commands

On the host, `scripts/start-vms.sh`, then `scripts/drive.sh <logdir> all`. Inside the VMs, as user `user`:

```sh
# workstation A (listener)
python3 og_client.py listen 10.152.152.10 1200 A.json
# workstation B, Bisq-style: ADD_ONION, wait for own UPLOADED, HSFETCH an existing and a non-existent onion, DEL_ONION
python3 og_client.py bisq 10.152.152.10 B.json duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid
# workstation B, OnionShare-style: stem create_ephemeral_hidden_service({80: 17601}, key_type="NEW", key_content="ED25519-V3", await_publication=True)
python3 og_client.py share 10.152.152.10 B.json
# known-limit check: A does HSFETCH X + SIGNAL NEWNYM; B visits an onion A never asked for, then X
python3 og_client.py watch 10.152.152.10 A.json duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad
curl -sS -m 150 -o /dev/null http://2gzyxa5ihm7nsggfxnu52rck2vv4rvmdlkiu3zzui5du4xyclen53wid.onion/
curl -sS -m 150 -o /dev/null https://duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad.onion/
```

The non-existent onion `am55b27i...` is a valid v3 address from a freshly generated key that was never published.

## Not covered

- A normal `sys-net` uplink for the Qubes-Whonix gateway. That host has no `sys-net`, so Tor reached its relays through a SOCKS5 relay over qrexec (see `qubes-whonix/README.md`). An earlier try on nested test systems failed (`qubes-whonix-attempt.log`, `qubes-whonix/main-lab-attempt/`).
- Real Bisq 2, Haveno, Cwtch or OnionShare applications. The test clients send the same control commands: the OnionShare call of stem, and the raw `ADD_ONION` and `HSFETCH` that Bisq sends.
- The 1-second hold under a slow Tor. Tor answered every command here well within it.
- The first commit of PR #16 (regex anchors, `DEL_ONION`/`DisableNetwork` isolation, merger fixes). It is covered only as far as `ADD_ONION`, `HSFETCH`, `DEL_ONION`, profile merging and browsing worked in every case.

## Commit pushed after this test

The "after" code went to the PR branch as commit `aecec285eff460ff3c7ee934ba6c7378755ced05`. It is the tested commit `2e04319` (`0001-*.patch`) signed again, with the same tree, `baac9fdd2c9d48d2f7261130415aed85a507d898`. 

## Files

- `run2/all.log`: the whole run, with the `gw.sh install` output of every case (file hashes, active profile, `ExecStart`).
- `run2/traces/*.txt`: per case, the commands, the client output and every `HS_DESC` event each workstation received.
- `run2/*.A.json` and `run2/*.B.json`: raw client records. `run2/*.onion-grater.journal`: `journalctl -u onion-grater` for each case.
- `run2/summary.json`: the counts that `scripts/analyze.py` computed. `run2/versions.out`: versions and the shipped service config.
- `run1/`: the first full run, with the same results. Its two `--complain` cases started onion-grater with `--complain` twice, a harness bug that is harmless for a flag (`run1/complain-execstart-check.out`). Run 2 used the fixed harness.
- `unit/`: `onion-grater-tests` passed 96 of 96, and `onion-grater-tests-e2e` passed 15 of 15. Both are from dist-ai `09c734b` and ran on the final tree in a container.
- `scripts/`: everything used to set up and drive the run.

<!-- models: Whonix/onion-grater#15 -->
## Models used for each step of Whonix/onion-grater#15

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon |
| verification | unknown (attribution.json); Qubes-Whonix live run in the #16 proof |
| review | Claude Opus 5.5 (SEC-KIND-XFAM kind check) |
| text | Claude Opus 5.5 (prose_writer.py, this lane) |
| prose council | GPT 6.3 Astra (openai/gpt-6.3-astra, actual gpt-6.3-astra): cut-only prose rounds 1 and 2 on this text; its cuts are in the final body, and its reader check passed in both rounds |
| fact sheet plan and edits after council | Claude Opus 5.5 (this lane): FACTS.md, PLAN.md, the restored facts after the cut rounds, the queue item and this hold fix |
| hold fix plan review | GPT 6.3 Astra: plan council rounds 1-3 on the hold fixes (COUNCIL/RESUBMIT-V3-ISSUES-other-1-holdfix); no change to this text came from it |
<!-- /models: Whonix/onion-grater#15 -->

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
