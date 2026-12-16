# onion-grater HS_DESC filter: end-to-end test on a real Whonix gateway (Whonix/onion-grater#16)

With the opt-in Bisq or OnionShare profile, one Whonix workstation could watch the onion services
another workstation on the same gateway publishes and looks up, because Tor sends every `HS_DESC`
event to every subscriber. With the HS_DESC fix on top of PR #16, the watching workstation sees none
of those events, while the workstation doing the work still gets every event it needs. One known
limit (an address the watcher looked up itself, plus `SIGNAL NEWNYM`) was reproduced and remains.

## Result (run 2; run 1 gave the same numbers)

| Case | PR #16 head (before) | PR #16 head + fix (after) |
|---|---|---|
| `40_bisq`: events A got about B's new onion | 16 `UPLOAD` + 16 `UPLOADED` | none |
| `40_bisq`: events A got about B's two `HSFETCH` lookups | `RECEIVED` + 6 `FAILED` | none |
| `40_bisq`: B's own events (UPLOAD/UPLOADED, RECEIVED, FAILED) | all | all (16/16 UPLOAD, 16 UPLOADED, RECEIVED, FAILED) |
| `40_onionshare`: events A got about B's onion | 2 `CREATED`, 16 `UPLOAD`, 14 `UPLOADED` | none |
| `40_onionshare`: B's `create_ephemeral_hidden_service(await_publication=True)` | completed in 3.6 s | completed in 3.5 s |
| B visits an onion over SOCKS that A never looked up | A got `RECEIVED` | A got nothing |
| Known limit: A sends `HSFETCH X`, `SIGNAL NEWNYM`; B then visits X | A got `RECEIVED X` | A got `RECEIVED X` (limit reproduced) |
| `--complain` with `40_bisq` | A got all 39 events | A got all 39 events (unchanged) |
| Browsing from A and B (check.torproject.org API, www.torproject.org) | `IsTor: true`, HTTP 200 | `IsTor: true`, HTTP 200 |
| onion-grater tracebacks in the journal | 0 | 0 |

The gateway's onion-grater as shipped in the image (3:14.4-1) behaves like the PR #16 head here
(`run2/traces/shipped-bisq.txt`: A got the same 39 events).

## Qubes-Whonix

The same cases were repeated on Qubes-Whonix: a Whonix-Gateway 18 qube and two Whonix-Workstation 18 qubes
on Qubes OS 4.3.2 on bare metal, run twice. The results match the table above: with the fix, workstation A got
0 `HS_DESC` events about B in every normal case, B kept all its own events, and the `NEWNYM` limit reproduced.
Details, versions and traces: [`qubes-whonix/README.md`](qubes-whonix/README.md).

## Environment

Evidence tier: live, real Whonix gateway and workstations, real Tor network. This KVM run is not
Qubes-Whonix; the Qubes-Whonix run is in the section above.

- Whonix 18.2.4.3 KVM images, CLI flavour (`Whonix-CLI-18.2.4.3.Intel_AMD64.qcow2.libvirt.xz`, sha512
  `eb54dd440a32861c...a06b105b0b`, signature checked against Patrick Schleizer's key `916B 8D99 C38E AF5E 8ADC 7A2A 8D66 066A 2EEA CCDA`).
  Packages as shipped in the image (not upgraded): Gateway `onion-grater 3:14.4-1`,
  `tor 0.4.9.18-1~d13.trixie+1`, kernel `6.12.118+deb13-amd64`; both Workstations `python3-stem 1.8.2-1.1`.
- One Gateway (eth0 = QEMU user NAT to the internet, eth1 = 10.152.152.10) and two Workstations
  (A = 10.152.152.11, B = 10.152.152.12; B's address changed in `/etc/network/interfaces.d/30_non-qubes-whonix`)
  on one internal L2 segment (a small UDP hub, `scripts/l2hub.py`, replacing the image's point-to-point UDP link).
  QEMU 8.2.2/KVM on an AWS host; KSM was on at the host (no timing or memory numbers are claimed here).
- Each VM got a throwaway command runner on a virtio-serial port (`scripts/d4-runner.py`,
  `scripts/inject.sh`), the only change to the images besides B's address. Throwaway overlays,
  deleted after the run.
- Tor bootstrapped with the image's default configuration. onion-grater ran as the shipped
  systemd service (`/usr/lib/onion-grater --listen-interface eth1 --listen-port 9051`, merger in
  `ExecStartPre`); profiles were enabled with `onion-grater-add 40_bisq` / `onion-grater-add 40_onionshare`,
  merged with `30_whonix-default.yml` by the real `onion-grater-merger`. `--complain` was added with a
  runtime drop-in (`ExecStart` shown in `run2/all.log`).

Tested files (`tested-files.sha256`):

| Variant | `/usr/lib/onion-grater` sha256 | Source |
|---|---|---|
| shipped | `c62deb7fc39ba83d81aadfa63ccee14da13327a21688899c0b6c8db92a2fef64` | Whonix image |
| before | `b7219527fe539f1e769d313182b56c431464fcb6ea732d04fd40c7f2b0e9a304` | PR #16 head `9a658c5451b427b0a36df3d32ab00c1e8737c950` (also its `onion-grater-merger`, `40_bisq.yml`, `40_onionshare.yml`) |
| after | `cc7588b1d85fdc338f243bea03d3d2b5a709093bbdefc44920e907454874ba4a` | PR #16 head + `hsdesc-fix.diff` (commit `0001-*.patch`) |

## Commands

On the host (`scripts/start-vms.sh`, then `scripts/drive.sh <logdir> all`). Inside the VMs, as user `user`:

```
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

## Files

- `run2/all.log`: the whole run, including `gw.sh install` output (file hashes, active profile, `ExecStart`) for every case.
- `run2/traces/*.txt`: per case, the commands, client output and every `HS_DESC` event each workstation received.
- `run2/*.A.json`, `*.B.json`: raw client records; `*.onion-grater.journal`: `journalctl -u onion-grater` for each case.
- `run2/summary.json`: counts computed by `scripts/analyze.py`; `run2/versions.out`: versions and the shipped service config.
- `run1/`: first full run, same results. Its two `--complain` cases started onion-grater with
  `--complain` repeated (a harness bug, harmless for a flag); `run1/complain-execstart-check.out` shows it.
  Run 2 has the fixed harness.
- `unit/`: `onion-grater-tests` (96/96) and `onion-grater-tests-e2e` (15/15) from dist-ai `09c734b` on the final tree, in a container.
- `scripts/`: everything used to set up and drive the run.

## Not covered

- A normal `sys-net` uplink for the Qubes-Whonix gateway: that host has no `sys-net`, so Tor reached its relays
  through a SOCKS5 relay over qrexec (see `qubes-whonix/README.md`). An earlier try on the nested labs failed
  (`qubes-whonix-attempt.log`, `qubes-whonix/main-lab-attempt/`).
- Real Bisq 2, Haveno, Cwtch or OnionShare applications. The clients send the same control commands
  (stem's OnionShare call; Bisq's raw `ADD_ONION`/`HSFETCH`).
- The 1-second hold under a slow Tor; Tor answered every command here well within it.
- The first commit of PR #16 (regex anchors, `DEL_ONION`/`DisableNetwork` isolation, merger fixes) is only
  covered to the extent that `ADD_ONION`, `HSFETCH`, `DEL_ONION`, profile merging and browsing worked in every case.

## Pushed commit

The "after" code is commit `aecec285eff460ff3c7ee934ba6c7378755ced05` on the PR branch: the tested commit
`2e04319` (`0001-*.patch`) re-signed, with the same tree (`baac9fdd2c9d48d2f7261130415aed85a507d898`).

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
