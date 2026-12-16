# onion-grater: `HS_DESC` events reach only the workstation they concern (Whonix/onion-grater#16)

A compromised Whonix-Workstation, which controls only its own connection to the control port of the gateway, could watch the onion services that the other workstations behind the same Whonix-Gateway publish and look up. That breaks the isolation between workstations. It needs one of the opt-in Bisq, Cwtch, Haveno or OnionShare profiles on the gateway. Tor sends every `HS_DESC` event to every control connection that subscribed, and onion-grater passed them all on. The leak is shown below on a real Whonix 18 gateway with two workstations. The commit of #16 stops it, and it comes back when the commit is reverted. The workstation doing the work still gets every event its app waits for.

Tested commit: `e86e28f2e0a1447fba7b6989ac01d1f298ca54ad` with tree `763c7a60a4ba1e923e64b416f178d08ffd7ba61d`. It changes one file, `usr/lib/onion-grater`, on top of `master` `347c8f0`. The pushed commit has the same tree. Only its signature differs.

## Result

Workstation A only subscribes to `HS_DESC` and listens. Workstation B does the work.

| Case | onion-grater 3:14.4-1 from the image | `master` `347c8f0` | this commit | commit reverted |
|---|---|---|---|---|
| 40_bisq: events A got about the new onion of B and the two lookups of B (run A / run B) | 39 / 38 | 37 / 38 | 0 / 0 | 37 / 39 |
| 40_onionshare: events A got about the new onion of B (run A / run B) | not run | 34 / 34 | 0 / 0 | 34 / 34 |
| B opens an onion over SOCKS that A never looked up | not run | A gets `RECEIVED` in both runs | nothing in both runs | not run |

Both runs give the same picture. The counts differ a little between cases because Tor uploads to a varying number of HSDirs before B removes its onion.

## What kept working

- With this commit, B got its own events in both runs. It got `UPLOADED` for 15 or 16 of its 16 uploads before it removed the onion. Every arm shows the same 15 or 16, depending on how fast the uploads finish. It also got `RECEIVED` for the existing onion and `FAILED` for the one that was never published.
- Four more cases ran with this commit and the `--debug` log of onion-grater on: three with 40_bisq and one with 40_onionshare. onion-grater dropped 48 events with 40_bisq and 34 with 40_onionshare from the connection of A, and none from the connection of B. B got 16 of 16 `UPLOADED` each time (`runX/`). The private keys in the logged `ADD_ONION` replies are redacted.
- The call OnionShare makes, `create_ephemeral_hidden_service(await_publication=True)` in stem, finished in about 3 seconds in every arm: 3.2 and 3.4 seconds on `master`, 3.2 and 3.3 with this commit, 3.4 and 3.1 with it reverted.
- With `--complain` and this commit, A got all 39 events in both runs, as before.
- With the default profile alone, on `master` and with this commit, every command a workstation uses answered as before. `GETINFO version` gave `250-version=0.4.9.18`, `GETINFO status/circuit-established` gave `250-status/circuit-established=1`, and `GETINFO net/listeners/socks` gave `250-net/listeners/socks="127.0.0.1:9150"`. `SIGNAL NEWNYM` gave `250 OK`, and `SETEVENTS HS_DESC` stayed filtered with `510 Command filtered`.
- Browsing from A and B through the gateway worked on `master` and with this commit. The check.torproject.org API said `IsTor: true`, and www.torproject.org answered HTTP 200.

## The known limit, reproduced

A sends `HSFETCH` for the DuckDuckGo onion, gets its own `RECEIVED`, and sends `SIGNAL NEWNYM`, which clears the descriptor cache of Tor. When B then opens that onion over SOCKS, A gets `HS_DESC RECEIVED` for it. This happened on `master` and with this commit, in both runs. Tor doesn't say which connection caused a lookup. So a filter on the address can't tell the later lookups of A from those of B. A visit of B to an onion that A never looked up reaches A only on `master`. The test used the onion of torproject.org for that.

## Environment

- Whonix version 18.2.4.3 KVM images in the CLI flavour, `Whonix-CLI-18.2.4.3.Intel_AMD64.qcow2.libvirt.xz`. The signature was checked against the key of Patrick Schleizer, `916B 8D99 C38E AF5E 8ADC 7A2A 8D66 066A 2EEA CCDA`, and the sha512 sum matched.
- The packages are the ones shipped in the image, not upgraded. The gateway has onion-grater 3:14.4-1, Tor 0.4.9.18-1~d13.trixie+1 and the kernel 6.12.118+deb13-amd64. Both workstations have python3-stem 1.8.2-1.1.
- One gateway and two workstations share one internal network (`scripts/l2hub.py`). The gateway has the internal address 10.152.152.10 and reaches the internet through QEMU user networking. Workstation A has 10.152.152.11. Workstation B has 10.152.152.12, the only change to the network settings of the image.
- QEMU 8.2.2 ran the VMs with KVM and one vCPU each, on a cloud host with KSM on. This record makes no timing or memory claims.
- onion-grater ran as the systemd service of the image, `/usr/lib/onion-grater --listen-interface eth1 --listen-port 9051`, with `onion-grater-merger` in `ExecStartPre`. Each case installed the `onion-grater` file of its arm over the one in the image. The merger and the profiles came from the same tree and are unchanged by the commit. Each case then enabled the profile with `onion-grater-add`, which merges it with `30_whonix-default.yml`, and restarted the service. The `all.log` of each run shows the install output with the file hashes.
- `onion-grater-merger` merges the enabled profiles into one filter, `/etc/onion-grater.d/30_autogenerated.yml`. Its `hosts: '*'` rule matches every workstation, so one opt-in profile applies to all of them. The default profile alone, `30_whonix-default.yml`, allows neither the `HS_DESC` event nor `HSFETCH`.
- Each VM got a throwaway test runner on a virtio-serial port (`scripts/d4-runner.py`, `scripts/inject.sh`). The overlays are deleted.

| Arm | sha256 of `/usr/lib/onion-grater` | Source |
|---|---|---|
| shipped | `c62deb7fc39ba83d81aadfa63ccee14da13327a21688899c0b6c8db92a2fef64` | the Whonix image, onion-grater 3:14.4-1 |
| stock | `a7c2a2270e6e565cef15844f99a6c2796109a678e428f23a3d2cebde5e58e749` | `master` `347c8f0` |
| fix | `f1a589728e47d4c5acd6a8f7ce0194dfb3203d11a93ea8e7b4552f9d4a9685f6` | commit `e86e28f2` |
| reverted | `a7c2a2270e6e565cef15844f99a6c2796109a678e428f23a3d2cebde5e58e749` | `git revert` of the commit, tree equal to `master` |

## Commands

On the host, `scripts/start-vms.sh` starts the VMs and `scripts/drive.sh <logdir> all` runs every case. Inside the workstations, as user `user`:

```
# workstation A: subscribe to HS_DESC and log every event
python3 og_client.py listen 10.152.152.10 1200 A.json
# workstation B, Bisq-style: ADD_ONION, wait for its own UPLOADED, HSFETCH an existing and a never-published onion, DEL_ONION
python3 og_client.py bisq 10.152.152.10 B.json duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid
# workstation B, OnionShare-style: stem create_ephemeral_hidden_service({80: 17601}, key_type="NEW", key_content="ED25519-V3", await_publication=True)
python3 og_client.py share 10.152.152.10 B.json
# known limit: A sends HSFETCH X and SIGNAL NEWNYM; B visits an onion A never asked for, then X
python3 og_client.py watch 10.152.152.10 A.json duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad
curl -sS -m 150 -o /dev/null http://2gzyxa5ihm7nsggfxnu52rck2vv4rvmdlkiu3zzui5du4xyclen53wid.onion/
curl -sS -m 150 -o /dev/null https://duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad.onion/
# default profile only: the commands every workstation uses
python3 og_client.py defaults 10.152.152.10 A.json
```

`am55b27i...` is a valid v3 address of a key that was never published. `scripts/drive2.sh <logdir> extra` runs the four `--debug` cases.

## Other checks

- The tests of the repository live in `org-ai-assisted/dist-ai`. I ran them the way its CI does, at commit `09c734bc`, in `debian:trixie-slim` with the packages the CI installs and Python 3.13.5. `dist-ai-tests-all --core --component onion-grater` passed, and `onion-grater-tests-e2e` passed 15 of 15, on `master` and on the commit (`ci/`). These suites test profile matching, not event filtering.
- `harness/test_hsdesc_session.py` runs the real onion-grater code with a mock Tor, two clients from two source addresses and a loopback client. With this commit 43 of 43 checks pass. On `master` and with the commit reverted 19 of 43 pass, because every leak and routing check fails there. The harness also covers `FAILED` by reason, `DEL_ONION`, a refused `HSFETCH`, the 1000-lookup bound, the response rewriting of the profile and a second connection from the same client.
- One harness case forces the event of the owner into the same write as the reply from Tor. Tor doesn't send these events that way. With this commit the owner then lost about 30 of 40 events.
- What the apps wait for, from their source: Bisq 2 (`bisq-network/tor` `bf20e2a0`) waits for `UPLOAD` and `UPLOADED` of its own service and for `RECEIVED` or `FAILED` after its own `HSFETCH`. Haveno waits for `UPLOADED` (`haveno-dex/netlayer` `bedaba08`). OnionShare waits through stem for `UPLOAD` and `UPLOADED` of its own service (`onionshare` `064bb64b`). Cwtch (`openprivacy/bine` v0.0.5) uses `NoWait` and doesn't wait for `HS_DESC` at all. Each uses one control connection.
- The source of Tor 0.4.9.15 shows when each event is sent. The lookup results `RECEIVED` and `FAILED` and the content event come only from the HSDir response handlers in `hs_client.c`. `CREATED`, `UPLOAD` and `UPLOADED` come only from the periodic service event in `hs_service.c` and from the upload response in `dirclient.c`. The only event written together with a command reply is `REQUESTED`, right after `send_control_done` in `handle_control_hsfetch`. No shipped profile passes it.

## Not covered

- Qubes-Whonix with this commit. The leak itself was shown there before with the shipped package (`proofs/Whonix__onion-grater__16/qubes-whonix/`). The code that decides which client gets an event is the same on both platforms.
- The real Bisq 2, Haveno, Cwtch and OnionShare apps. The test clients send the same control commands: the OnionShare call of stem, and the raw `ADD_ONION` and `HSFETCH` of Bisq.
- An `HS_DESC` event that Tor writes in the same packet as the reply to a command of the client. The harness case above covers it, and Tor doesn't send the awaited events that way.

## Files

- `runA/` and `runB/` hold, per case, the output of the clients (`*.A.out`, `*.B.out`). The JSON records (`*.A.json`, `*.B.json`) list every `HS_DESC` event each workstation received. `*.onion-grater.journal` is `journalctl -u onion-grater` for the case.
- `all.log` in each run directory is the whole run with the install output and file hashes. `summary.json` holds the counts from `scripts/analyze.py`, and `versions.out` the versions.
- `runX/` holds the four `--debug` cases, and `scripts/drops.py` counts their dropped events.
- `harness/` and `ci/` hold the logs of the harness and of the repository tests per arm.
- `scripts/` holds everything used to set up and drive the runs.
- `0001-Restrict-HS_DESC-events-to-the-client-s-onions-and-l.patch` is the tested commit.

Models used: finding and first harness check by earlier Claude sessions of the audit (reviewed by Claude Fable 5.2 and Gemini 4 Carbon), rewrite decision, patch, tests, end-to-end runs and this page by Claude Opus 5.5, review of the plan, the patch and the final tree by GPT 6.3 Astra, PR text by Claude Opus 5.5 in a separate session, with a cut-only edit by GPT 6.3 Astra.

Written with AI assistance: AI agents found the bug, wrote the patch, this page and the PR text, and ran every test listed here, with nothing checked by hand.

<!-- models: Whonix/onion-grater#16 -->
## Models used for each step of Whonix/onion-grater#16

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | earlier Claude sessions of the audit (3-12 Dec); the tracker's advisory 49 records reviews by Claude Fable 5.2 and Gemini 4 Carbon; the earlier e2e records of #16 name no model |
| decision patch commit message tests e2e proof readme facts item | Claude Opus 5.5 (this lane; transcript: 579+ assistant messages, all anthropic/claude-opus-5-5, no refusal fallback; Fable 5.2 was unavailable at start, family.note) |
| review | council RESUBMIT-V3-Whonix-onion-grater-PR-16: round 1 plan, round 2 patch, round 3 shape on tree 763c7a60 (ship), each by openai/gpt-6.3-astra (actual gpt-6.3-astra) |
| text | PR body: Claude Opus 5.5 in the clean-context writer session that prose_writer.py sets up (its PROMPT.md from WRITER-CARD.md, FACTS.md, the patch and the three most recent merged Whonix/onion-grater PR bodies). prose_writer.py itself timed out three times (high, high, medium thinking) because the omo process stays alive after agent_end while memory reflection runs; the text was taken from the same session started by hand with the same command and environment (PR-16/writer-manual.jsonl), using the tool's own rule (last assistant text, Claude only). Cut-only round and reader test: GPT 6.3 Astra (council RESUBMIT-V3-Whonix-onion-grater-PR-16-body round 1, clean). The author (Claude Opus 5.5) restored one word ('shown', a security-grounds fact the cut removed), moved 'Fixes #15' to the end and added the disclosure sentence. |
| title | PR title: chosen by Claude Opus 5.5 (this lane, plan section in PR-16/PLAN.md; the commit subject plus the tag, as the pre-judge asked). Plan round 1 and cut-only prose round 2 with reader test: GPT 6.3 Astra (council RESUBMIT-V3-Whonix-onion-grater-PR-16-title, both clean). The one cut offered (Restrict -> Limit) was not taken, because the title must stay equal to the commit subject (round-2/RESPONSES.md). |
<!-- /models: Whonix/onion-grater#16 -->
