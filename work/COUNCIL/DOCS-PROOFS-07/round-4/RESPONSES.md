# DOCS-PROOFS-07, round 4 (prose): responses

Round 4 is incomplete. GPT 6.3 Astra answered with 7 blocking points; Gemini 4 Neon and Gemini 4 Carbon both timed out at the 900 s limit of `council.py` without an answer (`SUMMARY.md` of this round). An incomplete round doesn't count, so the next round runs again on the revised patch, with lighter context (an interdiff of the changes since round 3 and two screenshots instead of four) so that the Gemini critics can finish in time. GPT 6.3 Astra's points are all answered here, and the revisions were written by Claude Opus 5.5.

After the changes, every page was checked again with the preservation script, `render_md.py --check` and `style-check --kind issue`: 0 guard problems, 0 render errors or warnings, no WARN, and FAIL only in the three exempt cases. Diff against the base, before this round: `26 files changed, 1772 insertions(+), 662 deletions(-)`; after: `26 files changed, 1771 insertions(+), 662 deletions(-)`.

## GPT 6.3 Astra

Blocking:

1. 196, "would have killed the GUI daemons of other qubes". Accepted. The base had this framing ("To keep the stock exit from killing other qubes' GUI daemons"), but the trigger is the shared root-window properties, which every GUI daemon on `:0` reads; page 11356 paused the other daemons for that reason. Step 2 now says "On the shared `:0`, the GUI daemons of the other qubes would have seen the invalid properties too."
2. 200, "6,444, no growth". Accepted. `t198b.log` line 153 gives only the RSS at start and the highest sample: "pacat RSS at start 6444 kB, peak while the qube was connected 6444 kB (growth 0 kB)". The row is now "RSS in kB, at start -> highest sample" with "6,444 -> 6,444", and the text under the table says "RSS was sampled every 0.2 s while the qube was connected, and the PR build consumed the flood in 0.17 s, less than one sampling interval."
3. trayicon-bounded-pixmap, "`2.1 MiB` mask alloc". Accepted. The code allocates `data_sz = (w / 8 + 1) * h` (`patch.diff` lines 10-12 for the old code, line 37 for the new), which gives 513 x 4096 = 2,101,248 B for the 4096x4096 case: 2.0 MiB, or 2.1 MB. The same formula gives the page's 96 B for 24x24. The cell is now "2,101,248 B (2.0 MiB) mask alloc", the note under the tables names the formula and the file, and the unit correction is in the exception list.
4. 11350, "In the template:". Accepted. `run11350.sh` line 22 runs `qvm-shutdown --wait $T; qvm-start $T` in dom0, and the other steps run through `qvm-run` in the template. The list is now "The test sequence, run from dom0 by the driver:", with each step labelled "In the template:" or "In dom0:".
5. 11354, "with a small test program as dom0". Accepted: "Each hypervisor ran in a throwaway QEMU/KVM guest, where a minimal Linux dom0 ran a small test program". This matches steps 2 and 3 of "How the test was run".
6. 11369, "the runs no longer detected either channel". Accepted. Turning off HDC alone kept the clock channel at 64/64. The lead now says "With eager FPU on, the runs detected no FPU channel. With `EPP=0` or a fixed `desired` target they detected no clock channel, but turning off HDC alone left it intact."
7. 11375-11376, "answers unsolicited IPv6 packets ... they are dropped". Accepted. `netns-packet-test.log` reports two ping6 checks: from the uplink (ANSWERED on `main`, DROPPED with the fix) and from a tunnel peer (`rc=0` on `main`, `rc=1` with the fix). The lead now says "the main branch answered unsolicited ping6 from the uplink and from a tunnel peer. With the fix for QubesOS/qubes-issues#11375 neither got a reply." The DNS sentences moved to the past tense to match.

Non-blocking:

- 191 and 193, "Normal use still works with the PR build." Accepted: both now state the check itself ("With the PR build, a normal start by `qvm-start-daemon` ... shows the qube's xterm with its frame"; "With the PR build and the qube's normal GUI agent, an xterm is managed normally").
- 195, "The command is `rpm -Uvh qubes-gui-daemon-selinux-*`". Accepted: "The command is `rpm -Uvh --oldpackage --replacepkgs` with the `qubes-gui-daemon-selinux` RPM of each build", as `t195.log` lines 8, 19 and 30 show. The shortened base form is in the exception list.
- 197 title. Accepted: "with the PR build, qubes-guid took no event-channel interrupts for pointer moves".
- 198, "It only has to stop reading". Accepted: "It only has to read its audio channel slowly or not at all", which covers both reader modes in the table.
- 199, "This is the situation of an interface qube". Accepted in part: the sentence stays, and the next one says "The test simulated it in dom0 ..., with dom0 standing in for the interface qube."
- mapnotify, "That looks like the low half of an address. This is a guess and was not verified." Accepted: "The matching low bits could come from an address, but the test did not establish where the value comes from."
- XFCE tray page, "In each capture the test icon is in the top panel". Accepted: "When it is shown, the test icon is in the top panel ...". The note on how `nm-applet` looks moved from Not covered to that paragraph.
- Both tray pages, "29,127x smaller". Accepted in part: the XFCE page now gives both sizes ("2,304 B against 67,108,864 B"); the first tray page already shows both sizes in the same table cell. The `29,127x` span stays, because it is a base value.
- Grant cap, "Using up that table is only calculated below." Accepted: "The section below only calculates how a qube could use up that table."
- Screen-lock page, "the row for the first commit only". Accepted: "the results of the 1st column".
- 10621 and 10936, "The tested commit is". Accepted: "The change is commit ...", because the next item names the cherry-pick that the test packages came from.
- 11050, "add 'Unlocking was not tested' right after the result". Rejected: the sentence that follows the result is already "This run did not test unlocking, which is the problem that the issue reports."
- 11348, "Details of each row:". Accepted: the label is gone, and the list follows the table.
- 11350, "It is signed with the key copied out of the RPM." Accepted: "The package is signed with the key copied out of the RPM."
- 11352, "dom0 shows the `drop` rule the whole time". Accepted: "In step B, dom0 still lists the `drop` rule", because step E1 switches the rule to `accept`.
- 11356 lead sentence. Accepted: "The daemon built from the pull request logs a warning and keeps its old work area, so the window stays."
- 11369, "It comes from HWP autonomous P-state scaling" and "shared-LLC lower bound". Accepted: "The runs point to HWP autonomous P-state scaling under the default `EPP=128` (`balance`) as its cause, not to HDC alone or to package turbo throttling", and the machine A item says "the shared-L3 measurement". The lower-bound reading stays marked as an inference where Item 1 discusses it.
- 11369, "42.98 / 85.76 (0.0%)". Accepted: "(+0.1% / 0.0%)", computed from the medians as the page says (42.98/42.95 = +0.07%, 85.76/85.78 = -0.02%).
- 11371-11372 and 11373 titles. Accepted: "the new tests for disposable tags and stale preloaded disposables fail without the fixes and pass with them" and "the new tests for the clock timeout and the dom0 grant-page limit fail without the fixes and pass with them".
- 11373, "The pull request as it stands". Accepted: "At its head `6b501059`, the pull request names the file `00-qubes-xen-gntalloc.conf`." The page still makes no claim about which revision produced `03v2-postfix.log`.
- 11374, the limitation stated twice. Accepted: the lead now says "Its log shows only the counts, so it doesn't show whether the new test was among the 22", and the Result keeps the exact output without repeating it.
- 11375-11376, "Both ran with the real network scripts". Accepted: "Both tests ran the real network scripts and nft rule sets of qubes-core-agent-linux, with real nft and conntrack, in Linux network namespaces instead of a qube."
- Cross-page points (order, tables, links, role names, recorded blocks, exceptions, KSM notes, trailers). Kept as the critique asks.
