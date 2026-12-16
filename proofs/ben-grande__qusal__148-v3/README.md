# ben-grande/qusal#148: test record for the revision of 16 Dec

This page records how the revision of [ben-grande/qusal#148](https://github.com/ben-grande/qusal/pull/148) was tested. It fixes three problems from [#147](https://github.com/ben-grande/qusal/issues/147), one per commit:

1. `qvm-wireguard` puts the WireGuard `Endpoint` it reads from the WireGuard qube into the dom0 firewall rules without checking it.
2. Without `DNS=` in `wireguard.conf`, `50-sys-wireguard-var` drops every new connection from client qubes, not only DNS.
3. The sys-audio and sys-usb policies don't let the audio qube receive the `audiovm` property events of its clients.

Tested tree: `effefb8824fdecc07512eacb74ab3761871b7edf` (head `bbd72b9c91e155eaef686cb5ef965d0f34079efc`). Base: qusal `main` at `ec65bd82b62600d336563e4462609b6831d3f84b`. The patch is in `qusal-pr148-effefb88.patch`.

## Where it ran

Qubes OS 4.3.2 dom0 on bare metal. Packages: `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41` and `xen-4.19.6-7.fc41`. The test qubes were AppVMs of `fedora-44-xfce`, and all of them were removed at the end: the last line of `e2e.log` says `e2e-q148 qubes left: 0`. The run took place on 16 Dec 2026 at 07:23 UTC. The first lines of the log give the boot_id of the host and the commit and tree of each arm.

The script ran the real files of six trees:

| arm | commit | tree |
|---|---|---|
| `main` | `ec65bd82` | `8642c322` |
| `head` (the posted PR head) | `5d329b7a` | `27b50961` |
| `new` (this revision) | `bbd72b9c` | `effefb88` |
| `revA` (`new` without the Endpoint commit) | `363c162d` | `22514416` |
| `revB` (`new` without the audiovm commit) | `ef0896b7` | `308d0370` |
| `revC` (`new` without the DNS commit) | `5bbb94a3` | `19132024` |

## Results

| Check | `main` | posted head | this revision | its revert arm |
|---|---|---|---|---|
| `Endpoint = vpn.example.com:51820` (normal use) | accept vpn.example.com udp/tcp 51820, then drop | same | same | same |
| `Endpoint=198.51.100.7:51820` (no spaces) | `Endpoint (IP:Port) not found`, firewall not changed | accept 198.51.100.7/32 | accept 198.51.100.7/32 | as `main` |
| `Endpoint = [2001:db8::1]:51820` | `line 55: ip: unbound variable` | accept 2001:db8::1/128 | accept 2001:db8::1/128 | as `main` |
| `Endpoint = 0.0.0.0/0:1-65535` | accept any host, udp/tcp 1-65535 | refused | `Endpoint (IP:Port) not found or invalid`, firewall not changed | as `main` |
| the WireGuard qube answers with two lines | passed to `qvm-firewall`, which refuses it; qube left paused, firewall empty | same as `main` | `Endpoint (IP:Port) not found or invalid`, qube not paused, firewall not changed | as `main` |
| audiovm events delivered to the audio qube | none | (not run) | `property-set` on join, `property-pre-reset` on reset, `property-pre-set` (newvalue dom0) on leave | none |
| no `DNS=`: client ping to the net qube | 0 of 2 | 2 of 2 | 2 of 2 | 0 of 2 |
| no `DNS=`: client TCP/443, UDP/53, TCP/53 forwarded | 0, 0, 0 | 3, 0, 0 | 3, 0, 0 | 0, 0, 0 |
| `DNS =` added, then the network hook runs | 3, 3, 3 | 3, 0, 0 (old drops stay) | 3, 3, 3 | 3, 3, 3 |

The two-line case shows a defect of the posted head. It accepts a multi-line answer and passes it to `qvm-firewall`. On this system `qvm-firewall` refused the value with `ValueError: Invalid IP address`, so no wider rule was written. But `qvm-wireguard` had already paused the qube and removed its rules, so the qube stayed paused with an empty firewall. This revision refuses the answer before it pauses the qube.

## How each part ran

- Part A, `qvm-wireguard`: dom0 runs `qvm-wireguard` against a running qube whose `/home/user/wireguard.conf` holds the Endpoint line, then lists the firewall with `qvm-firewall <qube> list`. The qube has no `wg-quick`, so the script's last step exits with status 127 after the firewall rules are written. For the two-line case, a small `awk` script in the qube's `/usr/local/bin` prints two lines, whatever dom0 asks it.
- Part B, audiovm events: the `admin.Events` rules of the sys-audio policy, rendered for a test audio qube, are installed as a dom0 policy file. A subscriber then connects to the qubesd socket as that audio qube while dom0 sets a client's `audiovm`, resets it and moves it back. qubesd applies the same per-event policy filter here as it does for a real audio qube.
- Part C, DNS: in a qube with `provides_network`, `50-sys-wireguard-var` and `60-sys-wireguard-nat` run as the network hook does, and also as a full reload with `55-sys-wireguard-tunnel`. A dummy interface with a default route stands in for the tunnel. Counters on that interface count the client packets that are forwarded.

## Harness

`harness-output.txt` has the output of `test_qvm_wireguard.py`. The test runs `qvm-wireguard` with stubbed `qvm-*` tools through 22 cases under mawk and under gawk. In 3 of the cases the qube answers with two or three lines. This revision passes all 22 cases and `main` fails 15. The posted head fails 6: the 3 multi-line cases, an upper-case host, trailing junk and `[::1]:51820]:51820`. The round-4 candidate `b7df35c0` fails the 3 multi-line cases. `run-harness.sh` also parses both rendered policy files with the qrexec policy parser.

On each commit, the repository's CI checks pass: shell-lint (shellcheck with all checks, 78 columns), unicode-lint, spell-lint, editorconfig-checker and reuse lint. gitlint also passes on the range.

## Not covered

- There was no real WireGuard tunnel. The test net qube has no `wg-quick`, and a dummy uplink stands in for the tunnel.
- No audio qube was running. A subscriber on the qubesd socket received the events, not `qvm-start-daemon`.
- No IPv6 traffic was sent, because the test qubes have no IPv6 uplink. The ip6 rules were checked by count.
- The sys-usb copy of the policy was checked with the policy parser only.
- The host check is a character allow-list, not a full address parser. A malformed host made only of allowed characters is passed to `qvm-firewall`, which parses it.

## Files

- `e2e.log`: the full end-to-end log, written by `run-e2e.sh`.
- `harness-output.txt`, `test_qvm_wireguard.py`, `run-harness.sh`: the harness and its output.
- `qusal-pr148-effefb88.patch`: the three tested commits.

Written with AI assistance: an AI model wrote the patch, the test scripts and this page, and ran the tests on a Qubes OS 4.3.2 system.

<!-- models: ben-grande/qusal#148 -->
## Models used for each step of ben-grande/qusal#148

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: found in the 9-12 Dec expansion passes, no session record ties it) |
| verification | Claude Opus 5.5 (this lane, RESUBMIT-V3-ben-grande-qusal: 22-case harness on effefb88, the posted head and b7df35c0; end-to-end run on bare-metal Qubes OS 4.3.2 on the final tree effefb88, 16 Dec 07:23 UTC, and earlier on 830a88df); earlier: Claude Opus 5.5 (I-qusal148, TR2d), Claude Fable 5.2 and Gemini 4 Carbon (review field of tracker advisory 56) |
| code | Claude Opus 5.5 (this lane wrote every changed line again, including the round-4 change: case-pattern checks and For: trailers; the original 11 Dec commit ade68792aa was by Gemini 4 Carbon and its 12 Dec amendment by Claude Opus 5.5 in I-qusal148, neither reused as code) |
| review | GPT 6.3 Astra (council rounds 1 plan, 2 patch, 3 shape, this lane), Gemini 4 Neon via ai-gateway (council round 4 shape on tree b7df35c0; GPT 6.3 Astra returned an empty answer that round), GPT 6.3 Astra (council round 5 shape on tree effefb88: ship), GPT 6.3 Astra (prose round 1 on the body, cut and reader), GPT 6.3 Astra (prose round 2 on the body without the checklist, cut and reader), Claude Opus 5.5 (earlier: CJ-148 judge, 12 Dec) |
| text | Claude Opus 5.5 (body by prose_writer.py in a clean context, then the cut-only rounds' text (prose rounds 1 and 2) with wordings restored by Claude Opus 5.5 in this lane; the checklist removal of round 2 by Claude Opus 5.5; proof README and commit messages by Claude Opus 5.5, this lane); earlier body texts by Gemini 4 Neon (11 Dec original) and Claude Opus 5.5 (T3, I-qusal148, CJ-148) |
| kind judgement | Claude Opus 5.5 (this lane: [bug:mid] kept; ben's review comment that a compromised sys-wireguard can name any single endpoint, so no security impact is shown) |
<!-- /models: ben-grande/qusal#148 -->
