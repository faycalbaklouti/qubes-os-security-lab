# Lane MV2: smaller revisions of four Mirage PRs (prepared, not posted)

Nothing was pushed, commented or opened. All four branches were built reproducibly and tested end to end on the
second bare-metal Qubes OS 4.3.2 host (perf3bm, boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9, Xen 4.19.6-7,
dom0 6.18.66-2, core-dom0 4.3.53, KSM off). Builds ran on aws2 with images made from each project's Dockerfile
(ssh-agent: `build/Dockerfile.sshagent`, the same pinned steps as the earlier L6 record, since the repo has none).
Every `main`/`master` rebuild reproduced the known hash (a2be6be5, 59ae6ee6, 55e9580e, c4aedfa5, 4c3e49ec).
Throwaway qubes `e2e-mv2-*`, kernel dirs and the policy file were removed; no LOCK needed (own qubes only).

| PR | Old diff (PR head) | New diff | Result (main -> branch) | Proof |
|---|---|---|---|---|
| mirage/qubes-mirage-firewall#242 | e76dc9a2: 2 files +24/-9 (rules.ml +23/-8, incl. unresolved-drop change) | 39f771f+0c4bfce: rules.ml +15/-14, hash +1/-1; 4 DNS match arms -> 1 ANDed check | non-DNS UDP with `accept proto=udp specialtarget=dns` forwarded 3/3 -> 0/3; unresolved drop rule unchanged (same as main, on purpose); regression + live reload identical | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c0ed8da6d579199d05ac99f1469cf76bd08cf8a/proofs/mirage__qubes-mirage-firewall__242-mv2/README.md |
| palainp/qubes-mirage-dnshole#13 | 7781c7e8: +112/-118 (handle_private rewrite, TCP change) | 2be745d+38ebeb2: unikernel.ml +27/-8 (DNS part +15/-7, anti-spoof +12/-1 unchanged), hash +1/-1; TCP as on main | blocked name on reused UDP port 53111: 198.51.100.99 -> 127.0.0.1; spoofed src dropped; :5353, TCP, ping, HTTP same as main | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0017c2be7d4b197ffffd770ff8ef942de654af20/proofs/palainp__qubes-mirage-dnshole__13-mv2/README.md |
| mirage/mirage-qubes#84 | 96213ff1: 5 files +103/-48, 1 commit | a113f5b, 7c62389, 3ebc2b1, bd97c03: 4 files +8/-14, 4 commits | read_line: "" loop -> all lines; clipboard rejected -> decoded; 64-byte path Not_found -> synced; negative length Invalid_argument -> Failure("Msg_chan: invalid body size"); firewall ProxyVM regression identical | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md |
| reynir/qubes-mirage-ssh-agent#20 | 8fda120b: +42/-10 | 4ca0c4d: +12/-5 (starts_with + 4-line length wrapper; rc 0 kept) | ssh-add/sign/remove over qubes.SshAgent+ fail -> work; 262144-byte msg accepted both; 262145 accepted -> rejected; 40 MiB header OOM -> rejected, keys kept; user:id Invalid_argument -> Wrong prefix rc 0 | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0dbef8665341b639fc1bbee240e1522edf7f7fbe/proofs/reynir__qubes-mirage-ssh-agent__20-mv2/README.md |

## Prepared texts (all in `drafts/`, placeholders filled except `<ISSUE>`)
- `drafts/mirage__qubes-mirage-firewall__242/`: `title.txt`, `pr-body.md` (with traces), `reply.md`.
- `drafts/mirage__qubes-mirage-firewall__239/comment.md`: the a/b/c question with the NXDOMAIN-vs-timeout fact.
- `drafts/palainp__qubes-mirage-dnshole__13/`: `reply.md` (offers the smaller diff inline, asks which he prefers;
  only after he answers the 13:29Z TCP question and a day after his review), `pr-body-if-chosen.md`, `dns-part.diff`.
- `drafts/mirage__mirage-qubes__issue-robustness/issue.md`: new issue (title inside, `[feat:low]`), questions on size
  caps, start_connection try_bind, read_line length, dom0-only/exit-code checks.
- `drafts/mirage__mirage-qubes__84/`: `title.txt`, `pr-body.md`, `reply.md` (`<ISSUE>` = number of the issue above;
  post the issue first, then update #84).
- `drafts/reynir__qubes-mirage-ssh-agent__20/`: `title.txt`, `pr-body.md`, `reply.md` (one question: move the check
  into ocaml-ssh-agent?).

## Branches
`branches/*.bundle` (git bundles from each base) and `build/patches/`. Commits are by faycalbaklouti (noreply), NOT
signed: sign when force-pushing (earlier #13/#25 heads were signed). Push targets: #242
`fix/dns-proto-and-openbsd-flip-238-239`, #13 `fix/client-anti-spoofing-and-dns-check` (only if palainp picks it),
#84 `fix/frame-bounds-and-raw-clipboard`, #20 `fix/qubes41-service-and-frame-bounds`.

## Notes for the orchestrator
- Firewall #242 hash `1dca37bb` conflicts with #241's hash file whichever lands second (as before).
- #242 `pr-body.md` is ~50 KB with traces (under GitHub's limit); the clarity judge may fold/trim the B/C traces.
- mirage-qubes: the first driver's qrexec cases used the DB/GUI peer script and timed out on both builds; re-run
  with `mq84_rexec_peer.py` (`run_rexec.sh`). The post-hugeframe ping is flaky in the peer on both builds (documented).
- `publish_proof.py` scrubs perf2bm but not perf3bm or its IP; I scrubbed these proofs by hand. Worth adding to SUBS.
- Evidence tier: live bare metal for all four; dom0 package freshness vs latest+security-testing not re-checked.
