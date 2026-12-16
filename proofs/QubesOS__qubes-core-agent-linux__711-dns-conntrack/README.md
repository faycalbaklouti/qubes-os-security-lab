# Old DNS servers stay in use after a net qube's DNS changes (QubesOS/qubes-core-agent-linux#711)

A client qube can keep using the old DNS server after its net qube switches to a new one. It happens to every UDP
socket and TCP connection that already sent to a Qubes DNS address. It also happens when the net qube has no DNS
server left. NAT rules apply only to new connections, and `qubes-setup-dnat-to-ns` left the old conntrack entries
in place.

Commit `d11c2dec` runs nft as a child process. Then it deletes the UDP and TCP port 53 conntrack
entries for the Qubes DNS addresses. It discards conntrack's output, as the firewall code already does. The patch
is in `patch/`.

## Result

The table shows what the two stand-in DNS servers received from each client socket, as OLD / NEW. The net qube is
based on Fedora 44. The numbers come from `logs/live/summary-tables.md`.

| Client socket | Package | OLD + NEW | NEW only | no DNS server |
|---|---|---|---|---|
| UDP to the primary Qubes DNS address | released 4.3.48-1.fc44 | 19 / 0 | 22 / 0 | 34 / 0 |
| | 4.3.48 + this commit | 21 / 0 | 0 / 23 | 0 / 0 |
| | 4.3.48 rebuilt, control | 18 / 0 | 23 / 0 | 33 / 0 |
| UDP to the secondary Qubes DNS address | released 4.3.48-1.fc44 | 19 / 0 | 22 / 0 | 34 / 0 |
| | 4.3.48 + this commit | 0 / 21 | 0 / 23 | 0 / 0 |
| | 4.3.48 rebuilt, control | 18 / 0 | 23 / 0 | 33 / 0 |
| TCP to the primary address, port 53 | released 4.3.48-1.fc44 | 19 / 0 | 22 / 0 | 34 / 0 |
| | 4.3.48 + this commit | 21 / 0 | reset by the new server | - |

In the OLD + NEW phase only the secondary address gets a new server. With the commit, the socket and the connection
to the primary address go on. After its entry is deleted, the open TCP connection reaches the new server, which
resets it. A new connection then works.

NetworkManager gives the same result. On Fedora 44 with SELinux enforcing, a second connection with its own DNS
server comes up while a UDP socket and a TCP connection are open. The logs are `logs/live/nm-*.log`.

| Package | UDP socket after the change | TCP connection after the change | SELinux denials |
|---|---|---|---|
| released 4.3.48-1.fc44 | 24 / 0 | 24 / 0 | 0 |
| 4.3.48 + this commit | 0 / 24 | reset by the new server | 0 |
| 4.3.48 rebuilt, control | 24 / 0 | 24 / 0 | 0 |

A Debian 13 net qube behaves the same. There the script reads `/etc/resolv.conf`. With the released package both UDP
sockets stay on OLD. With a .deb built from v4.3.48 plus the commit they move to NEW, and get no answer with no DNS
server. The logs are `logs/live/dns-debian-*.log`.

## Still working with the commit

- New client sockets get answers on both Qubes DNS addresses after each change. With no DNS server the rules drop
  their queries.
- Other traffic doesn't change. This covers UDP to port 53 of the old server's own address, TCP to port 8080 there,
  and UDP to port 5353 of a Qubes DNS address.
- The exit status is 0 after a change and 100 when nothing changed. A run that changes nothing keeps the entries.
- A failing nft gives exit status 1 and a traceback.
- A failing conntrack is not reported. The exit status is 0 and the new rules are loaded. See
  `logs/live/failing-conntrack.log`.
- conntrack writes nothing to the net qube's journal, also at start. With its stderr left visible, every start and
  every change added four status lines. That earlier version is in `logs/earlier/`.

## How it ran

- The host is bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and `qubes-core-dom0-4.3.53`. Each log starts with its
  dom0 boot_id.
- Three throwaway qubes form the chain client, test-netvm and uplink. The uplink runs two stand-in DNS servers,
  OLD 192.0.2.53 and NEW 198.51.100.53. They answer UDP queries and count TCP messages.
- The client holds UDP sockets and TCP connections with fixed source ports. The scripts are `cli.py` and
  `wan_dns.py`.
- The net qube runs on five templates. These are the installed fedora-44-xfce and debian-13-xfce, two clones with
  packages built from v4.3.48 plus the commit, and one clone with packages built from v4.3.48 alone.
- Build logs and hashes are in `logs/build/`. Each run log prints the hash of the installed script.
- The script is identical on v4.3.48, release4.3 and main, with sha256 `446823d3...`. With the commit it is
  `aa458b95...`.
- The phases are DNS = OLD, then OLD + NEW, then NEW only, then no DNS server. The second phase changes only the
  secondary Qubes DNS address. `dns711.sh` makes the change, and `nm711.sh` makes it through NetworkManager.
- The conntrack listings show entries with a source port from 40000 to 40999. A few unrelated entries in that range
  show up, such as DNS traffic from the qubes to public root servers.
- `./run-tests` passes 35 tests and CI's shellcheck line is clean, on main and on the commit (14 and 16 Dec runs). The logs are in
  `logs/ci/`.

## Not covered

- A Whonix gateway, IPv6 DNS servers and an integration test in qubes-core-admin were not run.
- `net.netfilter.nf_conntrack_tcp_loose` was 1 in the tested qubes. With 0, deleting the entry of an open TCP
  connection to an unchanged server would cut it. See `logs/live/tcp-loose.log`.

## Files

- `patch/` has the commit as a patch.
- `logs/live/` has every run on the final commit, summed up in `summary-tables.md`.
- `logs/earlier/` has the runs that showed conntrack's status lines and two experiments made while planning.
- `logs/build/` and `logs/ci/` have the package builds and the repository's own checks.
- `scripts/` has everything that ran, in dom0 and in the qubes.

Written with AI assistance: AI models wrote the change and this page and ran the live tests and the repository's checks, with nothing checked by hand.

<!-- models: QubesOS/qubes-core-agent-linux#711 -->
## Models used for each step of QubesOS/qubes-core-agent-linux#711

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: found in the 9-12 Dec expansion passes; no record ties it to a session) |
| verification | Claude Fable 5.2 (bare-metal live runs, packages, lane RESUBMIT-CODE-core-agent-linux-w2b, 14 Dec); Claude Opus 5.5 (./run-tests and shellcheck on the commit, this lane, 16 Dec); earlier runs by Claude Opus 5.5 (lane L4-e2e-net) |
| code | Claude Fable 5.2 (commit d11c2dec, lane RESUBMIT-CODE-core-agent-linux-w2b, transcript /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/attempt-2/out.jsonl on aws2), reused unchanged; the posted commit 672cdac4 was by Gemini 4 Carbon |
| review | Claude Opus 5.5 (judge JQ22-L4, 12 Dec), GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (council RCALW2B-711, 14 Dec), Gemini 4 Neon (plan round 1, this lane), GPT 6.3 Astra (shape round 2 and body round 1, this lane) |
| text | Claude Opus 5.5 (prose_writer.py), cut by GPT 6.3 Astra in the prose round; trailer lines and disclosure by Claude Opus 5.5 (this lane) |
| kind judgement | unknown ([bug:mid] set at creation by an unrecorded session; SEC-KIND-XFAM kept it a bug) |
<!-- /models: QubesOS/qubes-core-agent-linux#711 -->
