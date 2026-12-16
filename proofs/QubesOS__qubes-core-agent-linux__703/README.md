# QubesOS/qubes-core-agent-linux#703: qubes.ConnectUDP and qvm-connect-udp (live test)

**Result: the PR's current branch works end to end on a bare-metal Qubes OS 4.3.2 system, installed from built
packages.** A client qube with no net qube sent DNS queries through `qvm-connect-udp` to a small resolver on
127.0.0.1:53 in a server qube. All 200 queries in a row came back with matching ids. A WireGuard tunnel between the two
qubes came up through the forwarder and carried pings. Without a policy rule, or for a port the rule doesn't name, the
call was refused and the forwarder exited. `qvm-connect-tcp` still worked. The stock 4.3.48 agent has neither the tool
nor the service.

This page calls the two qubes client and server. The logs use the lab's own names for them, ending in `-uc` for the client
and `-us` for the server.

| Check (client, no net qube, to server) | Result on 16 Dec |
|---|---|
| Stock 4.3.48 template | no `/usr/bin/qvm-connect-udp`, no `/etc/qubes-rpc/qubes.ConnectUDP` |
| No policy rule for `qubes.ConnectUDP` | `qubes.ConnectUDP+53 was refused`, forwarder exits |
| Rule `qubes.ConnectUDP +53 client server allow`, 2 DNS queries via `qvm-connect-udp 1053:server:53` | answered, ids match |
| Same rule, 200 queries in a row | 200/200 answered with matching ids |
| Same rule, a call to +5353 | refused |
| WireGuard, client endpoint `127.0.0.1:51821`, `qvm-connect-udp 51821:server:51820`, rule `+51820` | handshake, 5/5 pings over the tunnel |
| Regression: `qvm-connect-tcp 2222:server:2222` with its own rule | `tcp-ok` |

The decisive lines of `logs/2026-12-16/run-wireguard.txt`:

```
qvm-connect-udp: qubes.ConnectUDP+53 was refused
answered with matching id: 200/200
qvm-connect-udp: qubes.ConnectUDP+5353 was refused
5 packets transmitted, 5 received, 0% packet loss, time 2005ms
tcp-ok
```

With the stock 4.3 dom0 policy, a late `qubes.ConnectUDP * @anyvm @anyvm allow` rule also lets calls through (step 2 of
the run). The default deny line is QubesOS/qubes-core-admin#997, a separate PR.

## What was tested

The branch has two commits on main `573c5c05`. The first, `e1822e24`, adds both programs, their packaging and the man
page. The second, `b2c60a4f`, adds the tests. The tree that was reviewed last is `87e1e5f6`.

Qubes OS 4.3 ships agent 4.3.48, so both commits were cherry-picked onto the `v4.3.48` tag. Two files differ from the
branch. `README.md` doesn't exist in 4.3.48 and was left out. `qubes-rpc/Makefile` keeps the PR's build and install
lines without `vm-log`, which exists only on main. Every other changed line is identical, as
`logs/2026-12-16/backport-equivalence-rv3.txt` shows.

The packages were built as `4.3.48-1.rv3cal703.fc44` RPMs in a Fedora 44 container. Cargo built offline from the
distribution's crates, as the spec does (`logs/2026-12-16/rpm-build.log`, `rpm-SHA256SUMS`). They were installed with
`dnf upgrade` into a clone of the Fedora 44 template, which both qubes used (`logs/2026-12-16/template-install.txt`). The
Fedora 44 package of `wireguard-tools` was added to that clone for the WireGuard step.

The host gives qubes no uplink. So the server runs a minimal DNS responder on 127.0.0.1:53 that answers A 192.0.2.80
for any name. The harness is `logs/2026-12-16/harness/s703.sh`, the script of 12 Dec with this run's qube names.

Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, `qubes-core-dom0` 4.3.53 with its stock policy,
`qubes-core-qrexec` 4.3.15. Kernel samepage merging was off. The dom0 boot_id was `2b9452b8`.

## CI on each commit

Each commit passes `./run-tests` and the shellcheck line of the repository's CI on its own. They ran in a Fedora 44
image with the Rust packages CI installs. The first commit builds the crate and passes 35 Python tests. The second
passes 25 Rust unit tests, 4 doc tests and 61 Python tests (`logs/ci/`).

One test checks that a reader's old pace is forgotten after 250 ms of silence. In a scratch copy without that reset, the
test fails: it gets a pause of 3.3 ms where 0.1 ms is expected (`logs/ci/scratch-703-no-pace-reset.txt`).

## The earlier run

The PR's earlier head `47c7d183` passed the same checks on 12 Dec on another boot of bare-metal Qubes OS 4.3.2. Those
logs are in `logs/2026-12-12/`. The run there with the dom0 package of QubesOS/qubes-core-admin#997 is
`run-with-997-dom0.txt`.

## Not covered

Only the Fedora 44 packages were installed. The Debian packages were built in the PR's CI but not run here. A real
upstream DNS server and QUIC weren't used. This run didn't exercise `--bind 0.0.0.0` or `--max-senders`. Throughput and
pacing under load are measured in the PR's comments, not here.

Models used: a Qubes user asked for the feature (QubesOS/qubes-issues#11335); GPT 6.2 Astra wrote the first version of the code on 3 Dec; the models of the revisions of 4-9 Dec are not in our records; Claude Opus 5.5 made the revision of 16 Dec, ran the builds, CI and both live runs, and wrote this page; GPT 6.3 Astra reviewed the code in four rounds and cut the PR text, which Claude Fable 5.1 wrote.

Written with AI assistance: AI models wrote the code, ran the builds and tests, and wrote this page, and no step was done by hand.

<!-- models: QubesOS/qubes-core-agent-linux#703 -->
## Models used for each step of QubesOS/qubes-core-agent-linux#703

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| request | a Qubes user (QubesOS/qubes-issues#11335) |
| code first version | GPT 6.2 Astra (3 Dec) |
| code revisions 4 9 dec | unknown (not in our records) |
| code revision 16 dec | Claude Opus 5.5 (commit split, test rewrite, two redundant lines removed as the orchestrator decided) |
| verification | Claude Opus 5.5 (RPM builds, CI on each commit, live runs of 12 and 16 Dec) |
| review | GPT 6.3 Astra (RV3CAL-703 rounds 1-4) |
| text | Claude Fable 5.1 (prose_writer, MODEL.txt claude-fable-5-1); cut and reader by GPT 6.3 Astra; disclosure sentence and fact sheet by Claude Opus 5.5 |
| proof page | Claude Opus 5.5 |
<!-- /models: QubesOS/qubes-core-agent-linux#703 -->
