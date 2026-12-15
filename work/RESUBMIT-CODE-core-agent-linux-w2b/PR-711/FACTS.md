# Facts for the text of QubesOS/qubes-core-agent-linux#711 (revision of 14 Dec 2026)

For the prose step. Written by Claude Opus 5.5 on 14 Dec 2026 after a provider fallback, from the final diff (commit
`d11c2dec`, tree `326210b1`), the proof folder and its logs. Nothing here comes from the body now on the PR.

Places: V visible, F fold, P proof folder only, X drop. Reasons for V: S symptom, C cause, W why this fix, T
verification, L limit, R reference.

`<PROOF>` stands for the proof folder once the judge has published it: `proofs/QubesOS__qubes-core-agent-linux__711-dns-conntrack/`
in the tracker. In this lane it is `proof-for-publish/QubesOS__qubes-core-agent-linux__711-dns-conntrack/`.

## The change as it is now

- Commit `d11c2deca33cfbec0465e884804821bc02215f69`, tree `326210b1f00e0d154cb0dccb7fa69bab8de226b1`, parent `main` `573c5c05`.
  It replaces the PR's only commit `672cdac4`.
- Diff against `main`: 1 file, 11 insertions, 1 deletion, in `network/qubes-setup-dnat-to-ns`. The PR head has 3 files,
  263 insertions, 2 deletions.
- Subject: "network: delete DNS conntrack entries when DNS servers change". The PR title becomes that subject plus
  ` [bug:mid]`. Kind and priority stay `bug:mid` (the cross-family check SEC-KIND-XFAM found no security grounds).
- Commit message: `PR-711/commit-msg.txt`. Its first sentence names no file or function.

## Fact list

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | A client qube keeps using the old DNS server after its net qube switches to a new one, on every UDP socket and TCP connection that already sent to a Qubes DNS address. | V [S] | `<PROOF>` README, Result |
| 2 | It also keeps reaching the old server when the net qube has no DNS server left and the new rules drop DNS. | V [S] | same, "no DNS server" column |
| 3 | Who: clients that reuse a socket, for example a resolver library or a long-running program. Issue QubesOS/qubes-issues#11376. | V [S], a few words | issue |
| 4 | Cause: NAT rules apply only to new connections, and the script replaced the rules without the old conntrack entries. | V [C] | diff; commit message |
| 5 | The change: after the new rules are loaded, delete the UDP and TCP port 53 conntrack entries for the Qubes DNS addresses. Deleting them first would let a new query recreate the old mapping. | V [W] | diff |
| 6 | conntrack's output is discarded and its status ignored, as `conntrack_drop()` does since d8fb3534 (QubesOS/qubes-issues#9760). | V [W], one clause, only if a maintainer asks | repository |
| 7 | Live result: the table below. | V [T] | `<PROOF>/logs/live/summary-tables.md` |
| 8 | Built as shipped: RPMs and a .deb from v4.3.48 plus the commit; a control build of v4.3.48 the same way. The script is identical on v4.3.48, release4.3 and main. | V [T], a few words | `<PROOF>/logs/build/` |
| 9 | NetworkManager as the trigger, Fedora 44 with SELinux enforcing: the open UDP socket moves to the new server (0 / 24), the TCP connection is reset; 0 SELinux denials. Released and control stay on the old server (24 / 0). | F | `<PROOF>/logs/live/nm-*.log` |
| 10 | Debian 13 net qube with the .deb: the same pattern as on Fedora. | V [T], one clause | `<PROOF>/logs/live/dns-debian-*.log` |
| 11 | Still working: new sockets after each change, other traffic, exit status 0 and 100, a failing nft gives status 1. | F | `<PROOF>` README, "Still working" |
| 12 | Limit: a failing conntrack is not reported; the rules are loaded and the status is 0. | V [L] or F | `<PROOF>/logs/live/failing-conntrack.log` |
| 13 | Limit: the loop also deletes the entries of an unchanged address. An open TCP connection there survives only with `net.netfilter.nf_conntrack_tcp_loose=1`, the value in every tested qube. | P | `<PROOF>/logs/live/tcp-loose.log` |
| 14 | Not tested: a Whonix gateway. | V [L], one clause | `<PROOF>` README, Not covered |
| 15 | `./run-tests` 35 tests and CI's shellcheck line pass on main and on the commit. | F | `<PROOF>/logs/ci/` |
| 16 | Test system: bare-metal Qubes OS 4.3.2. KSM state and versions beyond the release stay out of the visible text (D2.5). | X | log headers |
| 17 | Reference line: `Fixes QubesOS/qubes-issues#11376`. | V [R] | commit message |
| 18 | Proof link: `<PROOF>` README, one link. | V [R] | - |

Visible limits: fact 12 or fact 14, one sentence (D6 row 5). The rest stays in the fold or the proof folder.

## One example (D1.3)

What the stand-in DNS servers received from the client's UDP socket to the primary Qubes DNS address, as OLD / NEW:

| Package | DNS server changed to NEW | no DNS server |
|---|---|---|
| released 4.3.48 | 22 / 0 | 34 / 0 |
| 4.3.48 + this commit | 0 / 23 | 0 / 0 |
| 4.3.48 rebuilt, control | 23 / 0 | 33 / 0 |

## Folds

One fold per run, from `<PROOF>/logs/live/`: released (`dns-stock.log`), with the commit (`dns-patched.log`),
control (`dns-control.log`), NetworkManager (`nm-patched.log` against `nm-stock.log`), Debian (`dns-debian-patched.log`).
The logs already use role names (client, test-netvm, uplink). Long conntrack listings may be cut to the lines of the
client's own ports.

## What the body on the PR says that no longer holds

Read at 21:26 UTC (10,203 characters). Write the text again from this list (D2.9).
- The posted code (nft through a pipe, the helper, the missing-binary branch, the `dns` argument, the mocked test
  file and its "pytest" results) is gone.
- The qube names `test-n711s`, `test-f711`, `test-t711`, `test-up` and the old proof link belong to the first commit.
- The title changes with the new subject.
- The `Models used:` line is missing.

## Model record for the `Models used:` line

| Step | Model | Source |
|---|---|---|
| finding | unknown (the record names no session for it) | `RESUBMIT-ATTRIB/attribution.json`, entry for this PR |
| verification | Claude Fable 5.2 (this lane: CI, packages, every live run of the revision); earlier runs by Claude Opus 5.5, reviews by Claude Fable 5.2 and Gemini 4 Carbon | this lane; same entry |
| patch | Claude Fable 5.2 (commit d11c2dec). The posted patch was by Gemini 4 Carbon. | this lane; same entry |
| review | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (council RCALW2B-711, rounds 1 to 4) | council record |
| text | the prose step. The body now on the PR is by Claude Opus 5.5 and Gemini 4 Neon. | same entry |

Suggested line: `Models used: verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra,
Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by <model>.`

## State of the thread

Hourly snapshot of 21:26 UTC on 14 Dec 2026: open, not a draft, head `672cdac4`, base `main`. No review and no comment
by a person; the only comment is the Codecov bot's. QubesOS/qubes-issues#11376 is open.
