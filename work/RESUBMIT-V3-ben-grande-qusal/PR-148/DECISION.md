# ben-grande/qusal#148: decision

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T04:30Z
guide read: no `references/repos/qusal.md` exists (code skill and STYLE-* dirs on the lab host checked 2026-12-16T04:28Z); the repository's own rules were read instead: `.pre-commit-config.yaml`, `.gitlint`, `.editorconfig`, `.github/workflows/main.yaml`, `docs/CONTRIBUTE.md`, `scripts/shell-lint.sh` (78-column limit).

PR head read: `5d329b7a163b64f1c02011f53eee2f5e10adc0e8` (one commit), base `main` `ec65bd82b62600d336563e4462609b6831d3f84b`, state OPEN, snapshot of 2026-12-16T04:07Z.

## Decision: rewrite

1. **Code provenance.** DEEP-ATTRIB (RESUBMIT-ATTRIB/attribution.json, ben-grande/qusal#148, step patch) gives the original commit `ade68792aa` to Gemini 4 Carbon (session ses_d9bc18197ffeTlvZoRRrEif0cA wrote 39 of its 65 distinct added lines). Lane I-qusal148 (Claude Opus 5.5, ses_d96ea4168ffeNHyn6zSHGay77t) amended it into `5d329b7a`. Gemini-written code that is submitted must be written again, so every changed line is written in this lane (Claude Opus 5.5).
2. **One commit holds four changes** (Endpoint parsing, the DNS drop, the audiovm policy events, a `bitcoin-clinet` typo). C1.6: one logical change per commit. The rewrite has one commit per problem from #147.
3. **The `bitcoin-clinet` typo is not part of #147** and has nothing to do with the other three changes. It leaves this PR and becomes a tracker note (C3.3, "Do only what the problem needs").
4. **The DNS fix on the head has a defect.** It inserts the drop rules into `custom-forward`. After a configuration change, `qvm-wireguard` runs the network hook (`network-hooks.d/50-sys-wireguard`), which runs only 50 and 60, and 60 flushes only `dnat-dns` and `custom-dnat`. So on that path each run adds four more rules, and after the user adds `DNS=` the old drops stay until the next full qubes-firewall reload (where `55-sys-wireguard-tunnel` flushes `custom-forward`) and still block DNS. The harness shows it: harness-output.txt part 3, `head`. The owner of these rules is `custom-dnat`: `set_nft_dnat()` writes the `DNS=` rules there with the match `iifgroup 2 <proto> dport 53`, and `60-sys-wireguard-nat` flushes that chain. The fix keeps the drop in `custom-dnat` and gives it the same match. (A `drop` verdict in that nat chain loads and takes effect; the trace from `main` on the proof page shows the bare drop doing that.)
5. **`qvm-wireguard` can be smaller.** The head adds 28 and removes 9 lines (three case branches with their own error messages, gawk-only `IGNORECASE`). The rewrite reads the first `Endpoint` value with POSIX awk (lowercased, which also covers upper-case host names and IPv6 hex), splits host and port in one `case`, and refuses anything but one host or address and one port with a single allow-list check.
6. **Audiovm events: behaviour kept.** The four `_` rules in sys-audio and sys-usb are what qubesd queries, and the live run on 12 Dec showed the `pre-` event is the only one that reaches the old audio qube when a qube leaves it (ben asked; the 12 Dec reply answered it). The lines are typed again in this lane, with the same content.

## Not changed / not done

- No reply is owed. ben's last review (2026-12-11T21:47Z) had three threads; all three were answered on 2026-12-12T08:17Z (SshAgent dropped, endpoint scope, `pre-` events). His DNS thread says "Not sure, will have to check it later": that is his to-do. The revision changes the DNS fix, so the body says what it does now and he can check it.
- No tests are added to the repository: qusal has no test suite. CI runs pre-commit (shellcheck with a 78-column check, unicode, spelling, markdown, python lint), editorconfig-checker and gitlint. The stub-tool harness for `qvm-wireguard` stays on the proof page.

## Records reused

- Proof run of 12 Dec (tracker `51103dc`, proofs/ben-grande__qusal__148, perf2bm bare metal, lane I-qusal148, Claude Opus 5.5): the `main` arm still holds (`main` is still `ec65bd82`). The patched arm must be re-run because the code changes.
- Harness `test_qvm_wireguard.py` (lane I-qusal148, Claude Opus 5.5): reused, with the `VPN.example.com` case moved to the accepted cases, because the rewrite lowercases the endpoint.
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T07:19:52Z (resumed session 3)

## Round 5 (16 Dec, GRANT-ROUND-5)

Shape round 5 on tree `effefb8824fdecc07512eacb74ab3761871b7edf` by GPT 6.3 Astra said `ship` with no blocking points (round-5/RESPONSES.md). The end-to-end run on bare-metal Qubes OS 4.3.2 was repeated on that tree with the arms main, the posted head, effefb88 and effefb88 with each commit reverted (harness/e2e-r5.log, boot_id in the log). The new two-line case showed that the posted head passes a multi-line Endpoint to `qvm-firewall`, which refuses it after the qube was paused and its firewall emptied; effefb88 refuses it first. The old hold (HOLD-after-round-4.md) is resolved, and the item is queued as `pr-revision`.
