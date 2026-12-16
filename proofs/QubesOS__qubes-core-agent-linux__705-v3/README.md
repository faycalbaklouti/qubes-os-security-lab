# Net qubes stop forwarding new connections from their uplink (QubesOS/qubes-core-agent-linux#705)

A net qube forwards new connections from its uplink to any interface that isn't a vif: a VPN tunnel, a second NIC, a
container bridge, or between wired Ethernet and Wi-Fi in sys-net (QubesOS/qubes-issues#11320). With the commit the
forward chain of the `qubes` table drops new connections by default. It still accepts them from downstream qubes,
from interfaces that NetworkManager shares, and from bridges in group 0.

## The change

Commit `f752f1b4` on main `573c5c05`, tree `9ffd21e4246d72d95de82e6e9f77e62d01372dad`, 3 files, +36 -2. The patch is
in `patch/`.

- `network/qubes-ipv4.nft` and `network/qubes-ipv6.nft`: `policy drop` in `chain forward`, then `iifgroup { 2, 3 }
  accept` and `iifgroup 0 meta iifkind "bridge" accept` after the existing rules.
- `network/qubes-nmhook`: on `up` and `reapply` it reads the applied connection over D-Bus. It puts the interface in
  group 3 if IPv4 or IPv6 is shared. On `down`, or when sharing stops, it puts it back in group 0.

## Result

A throwaway net qube with NetworkManager, emulated interfaces and a client qube behind it. Each cell is ping replies
out of 4 (`logs/live/705-*.log`).

| Path | Official 4.3.48 | Control build of v4.3.48 | v4.3.48 + the commit |
|---|---|---|---|
| uplink -> inner interface 10.200.0.2 | 4 | 4 | 0 |
| uplink -> second NIC 198.51.100.2 | 4 | 4 | 0 |
| uplink -> bridge 10.88.0.2 | 4 | 4 | 0 |
| bridge 10.88.0.2 -> uplink | 4 | 4 | 4 |
| downstream qube -> uplink | 4 | 4 | 4 |
| uplink -> 10.200.0.2 with a custom-forward rule | 4 | 4 | 4 |
| NetworkManager shared connection: client -> uplink | 4 | 4 | 4 |

The interface group of the shared connection, in the same runs:

| Step | Official and control | With the commit |
|---|---|---|
| after `nmcli con up` (method shared) | 0 | 3 |
| after `nmcli device modify hs0 ipv4.method disabled` (the profile stays shared) | 0 | 0 |
| after modifying it back to shared | 0 | 3 |
| after `nmcli con down` | 0 | 0 |

With the commit the forward chain reads `policy drop` and the two accept rules. On the official package and the
control build it reads `policy accept`. `./run-tests` passes 35 tests and CI's shellcheck line is clean on the commit
(`logs/ci/`).

## How it ran

- Bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and `qubes-core-dom0-4.3.53`.
- The three changed files are identical on v4.3.48 and main. The commit was cherry-picked onto v4.3.48, and RPMs
  were built from it and from v4.3.48 alone (`scripts/agent-rpm.sh`, `logs/build/`). Each set was installed with
  dnf into a throwaway clone of fedora-44-xfce (`scripts/mktpl.sh`). The official arm used fedora-44-xfce itself.
- In the net qube, `isp0`, `wl0` and `tun9` are veth pairs into network namespaces, `br-t` is a Linux bridge with a
  veth into a "container" namespace, and the hotspot is a NetworkManager connection with `ipv4.method shared` on veth
  `hs0`. A debian-13-xfce client qube sits behind the net qube. The script is `scripts/s705.sh`.

## Not covered

- Debian templates, a real Docker daemon, a real Wi-Fi hotspot and IPv6 traffic were not run. The IPv6 rules load
  (checked with nft 1.1.6) but carried no traffic.
- Forwarding an incoming connection from the uplink to another interface, for example to a published container
  port, now needs a rule in the custom-forward chain. A bridge in group 0 stays accepted whatever it is used for.

Written with AI assistance: AI models wrote the change and this page and ran the live tests and the repository's checks, with nothing checked by hand.

<!-- models: QubesOS/qubes-core-agent-linux#705 -->
## Models used for each step of QubesOS/qubes-core-agent-linux#705

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: item opened before session records begin; no lane record names the finder) |
| verification | Claude Opus 5.5 (bare-metal live runs, official/control/patched, ./run-tests and shellcheck, this lane, 16 Dec); Claude Opus 5.5 (earlier live runs, lane L4-e2e-net, 12 Dec) |
| code | Claude Opus 5.5 (this lane: every changed line written again; the posted commit 64d6fd7d was by Gemini 4 Carbon) |
| review | Claude Opus 5.5 (judge JQ22-L4, 12 Dec), GPT 6.3 Astra (council of this lane: plan, patch, shape and prose cut/reader rounds), rounds 1-3 and body round 1 |
| text | Claude Opus 5.5 (prose_writer.py), cut by GPT 6.3 Astra in the prose round; trailer lines and disclosure by Claude Opus 5.5 (this lane) |
| kind judgement | unknown ([bug:mid] set at creation by an unrecorded session; kept unchanged in this lane) |
<!-- /models: QubesOS/qubes-core-agent-linux#705 -->
