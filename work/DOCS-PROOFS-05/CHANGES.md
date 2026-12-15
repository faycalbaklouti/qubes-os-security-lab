# DOCS-PROOFS-05: intended changes per file

Every difference the comparison script reports between the old and the new page is listed here. The script compares fenced blocks (inside the fence), table rows cell by cell, backticked tokens, numbers and URLs.

On all pages: paragraphs are no longer hard-wrapped; upstream items and local files are explicit links; legacy terms follow the glossary (net qube, app qube, interface qube); lab qube names are replaced by roles; 'nested lab' is 'nested under KVM'; the KSM state stays with one sentence on why it matters; each page ends with the model line and `Written with AI assistance.`

## agent-linux__705

- Lab name of the net qube replaced by its role; the logs are matched by the end of the name.
- Added one sentence that names the four regression rows of the table.
- Script: table rows that differ from the old page: 1. Old backticked tokens no longer on the page: 1 (`e2e-l4-net`). Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-linux__706

- Status corrected: the author closed the PR on 12 Dec 2026, unmerged, with a comment that gives this result. Source: docs/submissions.md (Closed section) and ops/completion-2026-12-12/ACTIONS.md. The old advice to change the PR description is gone.
- `logs/integrity-*.txt` written out as the two real file names.
- Script: table rows that differ from the old page: 0. Old backticked tokens no longer on the page: 1 (`logs/integrity-*.txt`). Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-linux__707

- The drop-in line moved from a table cell to the sentence below the table (phone width).
- Script: table rows that differ from the old page: 2. Old backticked tokens no longer on the page: 0. Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-linux__709

- The two boot times are labelled stock first; checked in logs/before-stock.txt and logs/after-pr709.txt (4.934 s, 5.274 s, 5.029 s, 4.806 s).
- Script: table rows that differ from the old page: 1. Old backticked tokens no longer on the page: 0. Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-linux__710

- Lab names replaced by roles. The global address and the route moved from table cells to the sentence below (phone width). 'on AWS' is now 'on a cloud host'.
- Script: table rows that differ from the old page: 4. Old backticked tokens no longer on the page: 5 (`e2e-l4-cl`, `e2e-l4-f710`, `e2e-l4-fws`, `e2e-l4-up`, `logs/regression-ipv6-on-*.txt`). Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-linux__711

- Lab names replaced by roles.
- Script: table rows that differ from the old page: 0. Old backticked tokens no longer on the page: 4 (`e2e-l4-cl`, `e2e-l4-f711`, `e2e-l4-n711s`, `e2e-l4-up`). Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-linux__712

- New lead with the security grounds, taken from the PR body (attacker on an update mirror, community Arch template as precondition), and a sentence that the package-install step is shown in qubes-issues#11350, not here. Source: snapshot of the PR body.
- The key fingerprint, the key directory, the hook counter and the script path moved from table cells to a list below (the table was 600 px too wide for a phone).
- The two raw logs are reached through the folder link: their file names match the checker's pattern for lab qube names and can't be renamed.
- Script: table rows that differ from the old page: 4. Old backticked tokens no longer on the page: 2 (`e2e-live-arch-keyring-gpg-stderr.log`, `e2e-live-arch-keyring.log`). Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-linux__dnat-dns-default-route-9582

- Status added: the patch was not sent and needs rework. A review before posting found that it changes the DNS servers of qubes whose resolver comes from /etc/resolv.conf (the Tailscale case of upstream commit 59736122); model of the function, not a live run. Source: held note of the posting queue (13 Dec); the commit was verified in the upstream clone.
- The stock runs are described as an outage, not a leak (same source).
- The wide table is split in two: the results, and the dnat-dns and tcpdump details behind them. The unit-test row became a sentence.
- A not-covered item for resolv.conf setups was added. The 'Fixes' line is gone because nothing was submitted.
- Bold-label bullets and em dashes removed.
- Script: table rows that differ from the old page: 5. Old backticked tokens no longer on the page: 1 (`KSM on at L0`). Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-linux__forwarding-waits-for-firewall

- Status added: the change has not been sent upstream. Source: held note of 14 Dec; no such PR in docs/submissions.md.
- The headings 'What is tested' and 'Versions' are kept: startup-shutdown-counts.md links both anchors.
- The summary table lost its constant column (the tables were missing in all three cases; now a sentence) and its 'Arm' label.
- The six per-run tables are unchanged inside and folded, each with a summary line. '(lab C)' is now '(second system)'.
- The journal block is byte-identical inside; the fence got the tag `text`.
- Script: table rows that differ from the old page: 7. Old backticked tokens no longer on the page: 1 (`qvm-features <qube> service.qubes-firewall ''`). Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-linux__ipv6-meta-l4proto

- Status added: the same one-line fix is open as qubes-core-agent-linux#714, which links the other record; this branch was not sent separately; the named patch file is not in the folder. Source: snapshot of #714 and the held note of 12 Dec.
- The part-B log is reached through the folder link (its name matches the checker's pattern).
- Script: table rows that differ from the old page: 0. Old backticked tokens no longer on the page: 1 (`e2e-fw-partB.log`). Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-linux__ipv6-nexthdr-padn

- Status corrected: 'Not reported upstream yet' is now 'sent upstream on 12 December 2026 as #714'. Source: snapshot (created 2026-12-12T15:26:39Z).
- The CAP_NET_RAW paragraph now says the advisory was corrected (advisory 24 carries the correction).
- `0002-...patch` written out as the real file name and linked. Lab names replaced by roles.
- Script: table rows that differ from the old page: 0. Old backticked tokens no longer on the page: 4 (`0002-...patch`, `e2e-b2b-cli`, `e2e-b2b-fw`, `e2e-b2b-net`). Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-linux__qopen-in-vm-long-path

- No status change (tracker record only). 'nested lab, KSM on at L0' reworded.
- Script: table rows that differ from the old page: 0. Old backticked tokens no longer on the page: 0. Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-linux__qubes-open-desktop-entry

- Status added: sent upstream as qubes-core-agent-linux#715. Source: snapshot and the done note of 12 Dec.
- Lab names in the policy line and the command replaced by <CALLER_QUBE> and <TARGET_QUBE>. 'KVM on AWS' is now 'on a cloud host'.
- The file names of the two test files moved from the table header to the sentence above the table.
- Script: table rows that differ from the old page: 1. Old backticked tokens no longer on the page: 4 (`Exec=sh -c "id > /home/user/u12v-PWNED-<case>"`, `f01_run.py <target template> <label>`, `qubes.OpenInVM * e2e-u12v-src e2e-u12v-dst allow`, `qvm-open-in-vm [--view-only] e2e-u12v-dst /home/user/in/<file>`). Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-windows__19

- The sha256 table became a list (the table was 903 px too wide for a phone).
- build-all.ps1 and variants.txt are linked in the #20 folder, where they are.
- Added one sentence that the effect stays between local accounts of the Windows qube.
- Lab names replaced by roles and placeholders.
- Script: table rows that differ from the old page: 4. Old backticked tokens no longer on the page: 3 (`e2e-l7-mgmt`, `e2e-l7-win`, `e2e.L7Echo * e2e-l7-win e2e-l7-mgmt allow`). Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-windows__20

- The before and after screenshots are embedded (both were looked at; they are the ones the PR body already shows).
- The table rows are numbered and the exact request strings moved to a list below (the first column hid both result columns on a phone).
- The sha256 table became a list. Placeholders are now <ALL_CAPS>.
- Script: table rows that differ from the old page: 9. Old backticked tokens no longer on the page: 2 (`printf '<payload>' | qrexec-client-vm <windows qube> qubes.OpenURL`, `qubes.OpenURL * <caller> <windows qube> allow`). Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-windows__21

- 'The version that follows the maintainer review' now names the review of 10 December 2026 and says that the review continued (the maintainer commented again on 14 Dec). Source: snapshot.
- The before and after screenshots of payload.bat are embedded (both were looked at).
- The temporary paths moved from table cells to the sentence below. The sha256 table became a list. Lab names replaced by roles.
- Script: table rows that differ from the old page: 5. Old backticked tokens no longer on the page: 3 (`e2e-l7-mgmt`, `e2e-l7-win`, `qvm-open-in-vm e2e-l7-win <file>`). Numbers no longer on the page: none. URLs no longer on the page: none.

## agent-windows__file-sender-symlinks

- Status added: reported as qubes-issues#11405. Source: snapshot.
- Claim corrected to the log: the link to the parent leaves the sender running; it was still running after 15 s when the test stopped it. The log has nothing about path length limits.
- New result table, taken from t5-filesender-before-after.log.
- Script: table rows that differ from the old page: 0. Old backticked tokens no longer on the page: 0. Numbers no longer on the page: none. URLs no longer on the page: none.

## qrexec__256

- Lab names replaced by roles; the command in the table uses <TARGET_QUBE>.
- Script: table rows that differ from the old page: 2. Old backticked tokens no longer on the page: 4 (`e2e-l3-gui`, `e2e-l3-s256p`, `e2e-l3-s256s`, `qrexec-client-vm e2e-l3-b test.L3Ask`). Numbers no longer on the page: none. URLs no longer on the page: none.

## qrexec__257

- The command block is a hand-written sketch, not log output: the qube name in it is now <TARGET_QUBE>, and the page says so. The fence got the tag `sh`.
- The service output with the lab name is described in words.
- Script: fenced block changed inside: 1.
- Script: table rows that differ from the old page: 1. Old backticked tokens no longer on the page: 4 (`e2e-l3-b`, `e2e-l3-c257`, `e2e-l3-cstock`, `service-ran-in-e2e-l3-b`). Numbers no longer on the page: none. URLs no longer on the page: none.

## qrexec__259

- Lab names replaced by roles.
- Script: table rows that differ from the old page: 3. Old backticked tokens no longer on the page: 2 (`e2e-l3-a259`, `e2e-l3-astock`). Numbers no longer on the page: none. URLs no longer on the page: none.

## qrexec__261

- Path corrected: `swaplog/qrexec-qrexec-261-f41.log` is not in the folder; `swaplog-qrexec-261.log` holds both daemon hashes.
- The long first row is shorter: the command and the two error lines moved below the table. Lab names replaced by roles.
- Script: table rows that differ from the old page: 5. Old backticked tokens no longer on the page: 8 (`connect /var/run/qubes/qrexec.e2e-l3-x261s: No such file or directory`, `e2e-l3-b`, `e2e-l3-x261m`, `e2e-l3-x261p`, `e2e-l3-x261s`, `e2e-l3-y261p`, `qrexec-client-vm <target> test.L3Count+<4500 x a>`, `swaplog/qrexec-qrexec-261-f41.log`). Numbers no longer on the page: none. URLs no longer on the page: none.

## qrexec__262

- The policy block is a hand-written sketch: the qube name in it is now <CALLER_QUBE>, and the page says so. The fence got the tag `text`.
- The page now says plainly that the malformed cases ran against a scratch policy directory, not the real one.
- Script: fenced block changed inside: 1.
- Script: table rows that differ from the old page: 5. Old backticked tokens no longer on the page: 5 (`e2e-l3-b`, `e2e-l3-reg`, `printf L3ARG | qrexec-client-vm e2e-l3-b policy.RegisterArgument+test.L3Reg`, `test.L3Reg +L3ARG dom0 e2e-l3-reg allow`, `test.L3Reg+X +L3ARG e2e-l3-b e2e-l3-reg allow`). Numbers no longer on the page: none. URLs no longer on the page: none.

## qrexec__assume-yes-special-targets

- New lead in plain words, from the two logs and fix.patch. 'per qubes-devel steer' is now a plain sentence.
- The raw-log column of the table became a line below it.
- Script: table rows that differ from the old page: 2. Old backticked tokens no longer on the page: 2 (`KSM on at L0`, `QubesOS/qubes-core-qrexec`). Numbers no longer on the page: none. URLs no longer on the page: none.

## qrexec__remotevm-transport-target

- New first paragraph with the security grounds (as in the PR body).
- Status added: open upstream as qubes-core-qrexec#263; a later record with a revised commit is in the folder QubesOS__qubes-core-qrexec__263. Source: snapshot and the done note of 14 Dec.
- 'arms' are now 'runs'. The folder whose name contains 'three-arm' is reached through logs/ (its name matches the checker's pattern).
- The table of commit hashes became a list; long link labels are shorter. The rerun block is byte-identical inside; the fence got the tag `sh`.
- Script: table rows that differ from the old page: 9. Old backticked tokens no longer on the page: 1 (`logs/three-arm-sequence/`). Numbers no longer on the page: none. URLs no longer on the page: none.

## qrexec__validateparser-include-bounds

- Status corrected: 'ready to sign' is gone. The patch was not sent; a code review of 13 Dec found that a two-request sequence still gets an outside file parsed and that a file with an outside include can't be saved unchanged (scratch probe, not live). Source: held note of the posting queue.
- The table lost the 'Previous draft' and 'Raw log' columns; their content is in the list and the links below. Test file names that carry the lab prefix are described in words; the decisive output strings are kept.
- Bold-label bullets removed.
- Script: table rows that differ from the old page: 6. Old backticked tokens no longer on the page: 10 (`!include /home/user/u17_dom0_secret.txt`, `!include include/e2e-u17-demo2`, `!include-dir /tmp/e2e-u17-outside`, `30-e2e-u17-dir.policy`, `KSM on at L0`, `QubesOS/qubes-core-qrexec`, `e2e-u17-polclient`, `include/e2e-u17-symlink`, `policy.include.Replace+e2e-u17-demo`, `qubes-policy-lint /etc/qubes/policy.d/50-e2e-u17-demo.policy`). Numbers no longer on the page: ['30']. URLs no longer on the page: none.

## qubesdb__88

- Path corrected: `swaplog-*.log` is `swaplog.log`. Lab names replaced by roles.
- Script: table rows that differ from the old page: 0. Old backticked tokens no longer on the page: 3 (`e2e-l3-q0`, `e2e-l3-q88`, `swaplog-*.log`). Numbers no longer on the page: none. URLs no longer on the page: none.

## Changes after council round 2 (answers in round-2/RESPONSES.md)

On all pages: the model line names the text writers (Claude Fable 5.2, and Claude Opus 5.5 for this revision) and the text reviewers of the council; "tests by a model not named in the run records" where the records name none; placeholders in prose are `<ALL_CAPS>`; "behavior" in American English.

- agent-linux 705, 706, 709, 710, 711: leads state the observed behavior first. 705: regression rows labelled. 706: "What the numbers mean" removed, grant pages in the lead, endpoint sentence states what they did. 707: the applet check at 25 s. 709: "Boot-time performance was not benchmarked". 710: `qbs-filter` is loaded in addition. 711: the two DNS changes in order.
- agent-linux 712: the affected-systems sentence is attributed to the PR with the builder commit it links (source: PR body in the snapshot); one template build named; "published community template" throughout; note and link on security support (marmarek, qubes-issues#11350, 10 Dec). Long key strings moved from the table to the list below. Raw logs linked directly.
- dnat-dns-default-route-9582: "Client qubes"; the review is a scripted check with stubbed inputs; unit counts from the runner output (39 ran, 5 skipped, 34 passed; on `main` 3 of 4 new tests fail). Model line: patch review by Claude Opus 5.5 (source: JQ-IF5/SUMMARY.md).
- forwarding-waits-for-firewall: lead without the unit-name repeat; rate claim replaced by "each forbidden UDP flow had as many packets as the allowed flow"; #3269 linked.
- ipv6-meta-l4proto and ipv6-nexthdr-padn: `CAP_NET_RAW` wording; heading says 4.3.2; nft versions without parentheses; part-B log linked directly.
- qopen-in-vm-long-path: lead with the effect; commit linked by hash.
- qubes-open-desktop-entry: security grounds from the PR body (#715 is `[sec:mid]`); other desktops as an expectation from the code.
- agent-windows 19, 20, 21: titles name the behavior. 20 and 21: security grounds from the PR bodies (both `[sec:mid]`); raw logs before the screenshots; captions on the names and notifications in the captures. 19: flaky-call note says it happened with the stock agent too; #20 record linked.
- file-sender-symlinks: lead without the "keeps the transfer from finishing" claim; table shortened for phones.
- qrexec 256: time origins stated; test tag as a placeholder. 257, 259, 261: "The build used commit ...". 259: "no context switches in three idle minutes". 261: four test qubes named; "until the qube is restarted".
- qrexec 262: not a security issue and why; default policy denies the service (90-default.policy), U2F proxy exception per QSB-099; row labels.
- assume-yes-special-targets: "No open user report was found"; qubes-devel message linked; model line with finding, verification and patch.
- remotevm-transport-target: legend for the role names; links to `logs/three-arm-sequence/` restored; issues #10913 and #10914 linked; `traces.md` linked; "on one host".
- validateparser-include-bounds: hardening limit in the first paragraph; the two review findings as a list, with the scratch-probe tier in the sentence they belong to; the save-unchanged effect stated once; row 2 names the service per case; unit tests named by tree; raw logs right after the table.
- qubesdb 88: 114.4 MiB of values, the log's own label noted; qubesdb#89 linked.


## Changes after council round 3 (answers in round-3/RESPONSES.md)

Base moved to `66aa8232dd410cff307ee04896806a127b10adf5`; the 26 files are byte-identical in `57913c40`, `d0a473e9` and `66aa8232`. On all pages the model line now names the text reviewers from the council records: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5.

- agent-linux 705: "the same pings got no reply"; the hotspot row split in two; the two accept rules of the forward chain moved from the table to the sentence below it.
- 706: "The sha256 sums matched in every integrity transfer."
- 707: first sentence "with the 4.3.48 agent ... although the printing service is off by default".
- 709: "Both test boots", "neither boot".
- 710: "no IPv6 default route"; the ipv6-on boot moved from "Not covered" to a regression paragraph.
- 711: new "Not covered" item: a VPN qube was not tested.
- 712: past tense for the result after the upgrade; the raw-log link points at the folder and names the two `.log` files (checker FAIL removed).
- dnat-dns-default-route-9582: lead says the stock runs show a DNS outage and that one stock query to the former VPN resolver timed out on `eth0` after the VPN was off, where cleartext DNS is the intended fallback (`before.log`); the scenarios are a numbered list above a short result table; the answers, package versions and the `nmcli` command are in the sentence below; the second table's first column is `#`; "Not covered" split into resolv.conf setups and a plain net qube (held review note).
- forwarding-waits-for-firewall: the trigger sentence says what the test did and did not show; the reason it was not sent; "single observations, not a benchmark".
- ipv6-meta-l4proto: the part-B log is named by its suffix in a folder link (checker FAIL removed).
- ipv6-nexthdr-padn: the paragraph on who can send such packets rewritten from the logs; the correction sentence removed.
- qopen-in-vm-long-path: condition narrowed to a cutoff inside a directory name; the case-B directory named; error quote corrected to the log (`error type:`); patched-binary column and the `/tmp` copy sentence.
- qubes-open-desktop-entry: "The test policy allowed the call without a prompt"; the viewer column moved to a sentence below the table.
- agent-windows 19: table rows shortened ("runs as SYSTEM", "runs as the admin"), with the exact account strings below; the second row's log line quoted (`runs/pr19-after-pr19.txt` line 32).
- agent-windows 20: lead subject shortened; test-policy sentence; "Nothing else differs" removed; the regression sentence; the after-capture caption and alt text name the "Restore pages" dialog and its cause (`procs.ps1`).
- agent-windows 21: lead subject shortened; test-policy sentence; current PR head and the maintainer's proposal of 14 Dec with a link; the regression sentence.
- file-sender-symlinks: "Simply" removed.
- qrexec 256, 259, 261, 262, qubesdb 88: titles name the tested behavior; "under the host lock" removed.
- qrexec 257: the sketch sentence says to replace `<TARGET_QUBE>` without the angle brackets.
- qrexec 261: the regression paragraph names the four calling qubes by role and points to the qube table.
- qrexec 262: "would stop the policy daemon from loading the rules", "The expected effect".
- assume-yes-special-targets: the policy daemon's two evaluation services, from the code; `https://` link.
- remotevm-transport-target: lead subject and precondition; status paragraph (PR head `b545286f` carries the tested tree); the result table has short cells and a "Result" column, with the relay call strings below it; sequence-folder links point at `logs/` (checker FAIL removed).
- validateparser-include-bounds: lead split; rows numbered; the long service names of rows 1 and 2 moved below the table; regression row and its limit; "Not covered" names the scratch probe.


## Changes after council round 4 (answers in round-4/RESPONSES.md)

Base moved to `497ba4f4510a578a3fe1ae76a04887132752286d`; the 26 files are byte-identical in `d0a473e9` and `497ba4f4`. On all pages the model line now names the text reviewers that actually answered: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

- agent-linux 705: sentence 1 says "unsolicited pings".
- 706: "The PR description reports a run with 25 at a time, on a nested system."
- 707: lead subject is the applet; the raw-log paragraph links the four trace files and says `t707c.log` stops after the 4.3.48 part; the PR phases of the earlier run `t707.log` (not running with `cups` off, 39452 kB with `cups` on) are stated.
- 709: lead split in two sentences.
- 710: with the PR the net qube loads the IPv6-disabled ruleset instead; `ip6 qubes` has no base chains (table cell and lead), from `logs/after-pr710.txt` and the PR diff; "the spec file in the repository".
- 711: the long first-column header moved to a sentence above the table; OLD and NEW addresses named in that sentence; the stale conntrack string moved below the table.
- 712: attacker-first lead with the mirror precondition after the verb; "remained trusted".
- dnat-dns-default-route-9582: lead subject; outage sentence removed; raw-log line moved under the opening result; the six captures linked.
- forwarding-waits-for-firewall: lead narrowed to a failed start and a successful automatic restart; reason for not sending dated (14 December 2026); result table has three columns, `ip_forward` in the sentence below; four possessives reworded.
- ipv6-meta-l4proto: lead split in two sentences.
- ipv6-nexthdr-padn: unit-main result is "3 of the 22 tests fail, including `test_003_prepare_rules6`"; "the spec file of the repository".
- qopen-in-vm-long-path: header "Case", "273-byte path" in rows A and B; "the directory that holds the file".
- qubes-open-desktop-entry: "four other file types the same way (text, HTML, PDF and PNG)".
- agent-windows 19: lead subject "A standard local user".
- agent-windows 20: comma before "by sending it" removed.
- agent-windows 21: comma removed; past tense for the run; default editor in words; "the handlers of the system".
- qrexec 256: lead split; table cells short, the commands and log lines of checks A and B in sentences below; both daemon-log excerpts linked; "the unit tests in the PR".
- qrexec 257: the table title moved to a sentence above; the output strings moved below the table.
- qrexec 259: "the unit tests in the PR".
- qrexec 261: `<ARGUMENT>`, "the letter `a` repeated 4,500 times".
- qrexec 262: rows numbered; the written policy lines and the `PolicySyntaxError` line moved below the table; duplicate reason sentences removed; possessives reworded.
- remotevm-transport-target: run date and commit separated; status corrected for the revision of #263 on 15 December 2026 (new head `ff1fdbdf`, tree tested in the record of 14 December); "can differ"; result column named `repro-run.sh`; sequence-folder links point at `logs/` and name the folder by its suffix; file table paths linked; six possessives reworded.
- validateparser-include-bounds: lead subject; row 2 says "the directory under `/tmp`" and that the two `!include-dir` requests created no file; the `CONFIRMED_NOT_CREATED` line names the two requests it covers.
- qubesdb 88: "the base of the PR".
