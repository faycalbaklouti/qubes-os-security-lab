# Answers to FINDINGS-EXP-U31 round 3 (GPT 6.3 Astra and Gemini 4 Neon; Gemini 4 Carbon timed out)

The stranded lane wrote no RESPONSES.md for its round 3. This item answers every point here. "Fixed" means the
published page changed; evidence is quoted in EVIDENCE.md with file and line.

## GPT 6.3 Astra, blocking

1. "Stripped without a limit ... Confirmed live"; finding 2 "source and machine code". Fixed: finding 1 now says "The
   source has no limit. With 6.6.44, both systems answered frames with 9 and 12 tags, and the nested system did with
   6.18.62 too."; finding 2 says "in the 6.6.44 source and in a rebuild of the full kernel".
2. "An R4.3 update to 6.6.130 or later needs the parameter". Fixed: the row says "The R4.3 test build with Linux
   6.6.164 needed it"; finding 3 keeps 6.6.130 as the first source version with the restriction and gives the update
   advice with "should". New fact: the 6.18.62 build sets the parameter in CONFIG_CMDLINE (config line 374), so its
   empty console line doesn't show the parameter missing; both pages say this and leave the cause open.
3. "Among these" and the blanket elimination. Fixed: the seven CVE fixes the first pass judged reachable are named
   in one list, the two unexamined ones are named separately, and the elimination is replaced by "The first pass
   reported no further findings among the other CVE fixes. The fix table records whether each change is compiled and
   reached by the call graph, not the reasons for ruling a fix out." (All 123 reached CVE rows are built "yes", so
   "the code isn't built" could not have been the reason for them.)
4. Configurations and the bridge. Fixed and backed: both shipped configurations lack IPv6, netfilter, traffic
   control, 802.1Q and BPF system calls (grep in EVIDENCE.md); the two bridge ports are rootfs/init line 79 and
   rootfs/qemu-ifup line 6 (clean-paths-check.log), and live in bare-metal-run.log lines 71-79; no script turns on
   spanning tree, and br_dev_setup sets BR_NO_STP at 6.6.44 and 6.18.62 (kernel-recheck.log). CONFIG_STP=y is
   stated: spanning tree is built but off.
5. "Creates these qubes at lines 42-62". Fixed: a test-svc-hvm row (bare metal, lines 60-62) is added; the nested
   qubes are said to exist before the runs, with the template shown at line 123 of nested-topology-6.6.164-pv.log.
6. "26-byte marker", detach order, which shell. Fixed: "the guest reads the test marker"; run_regressions.sh lines
   117-118 (detach, then listing) are cited for log line 134; run_bare_metal.sh lines 185-199 show the command string
   sent to the guest, and the text says the shell in the guest reported the syntax error after the marker.
7. "No result here is a timing or memory measurement". Fixed: "The times in these logs describe single runs. They
   aren't performance measurements."
8. Provenance. Fixed: the audit notes say the release4.3 commit has the versions of the shipped package (no claim
   that it built the binary); BusyBox 1.36.1 is in Makefile.vars line 3 and bare-metal-run.log line 75; "only the
   HVM with the emulated card ran with it" (the only no-param logs are of test-hvm-emu); the excerpt ranges were
   recomputed against the recordings (lines 8-194; lines 1-57; lines 29-147 left out); the disassembly inputs are
   named at lines 3 and 120 of disasm-usbip-full.log.

## GPT 6.3 Astra, non-blocking

Lead now starts with the observation (fixed). Searches sentence shortened and linked (fixed); the repeated
explanation below the table is gone. "The test sent frames with up to 12 priority tags from the net qube" (fixed).
"The libvirt template in dom0 selects the full stubdomain kernel when the HVM enables audio or stubdomain qrexec" and
"routes the attachment to the stubdomain" (fixed). "The original request count", "The test didn't trigger the
write", "A stubdomain with the full kernel logs vhci_hcd lines" (fixed). "restricts privcmd in an unprivileged domU
to hypercalls against the domain it serves as device model" (fixed, from the commit message). Same detach wording on
both pages (fixed). "The first pass reported no security issue on these paths", "The later source check confirmed
these R4.3 settings", "The startup script starts the proxy" (fixed). README lead split (fixed). "The runner saw no
DHCP ACK within 160 seconds" and "remain unexplained" (fixed). Parentheses, "First 6.18.y with it" with "6.18.62 or
earlier" for the rows only checked at 6.18.62, hashes named as upstream and the table column as stable backports
(fixed). The no-param console log is in the file list (fixed). Correction table, first-pass attribution, untested
lists and verdicts kept, as the critic advised. Model line: one line, now without parentheses or semicolons; its S6
length warning is answered in SUMMARY.md.

## Gemini 4 Neon, blocking

1. Bridge two ports and no spanning tree: fixed and backed, as Astra 4.
2. "The USB detach and two other checks didn't complete": fixed. Both pages now say the detach was inconclusive on
   the nested system and that bare metal didn't reach the detach or the service-qube check.
3. run_bare_metal.sh lines 42-62 and the service-qube row: fixed, as Astra 5; the bare-metal cell is "Not run".

## Gemini 4 Neon, non-blocking

BusyBox line cited (fixed, as Astra 8). Heading "What the later checks changed" (fixed). bare-metal-run.log is
described by its two packages (fixed). "Parentheses" (fixed). Pronouns at the four places (fixed: "That kernel",
"without kernel samepage merging", "The test did show", the CVE list). Heavy subjects and the two 36-word sentences
(fixed). The scripts list has one grammatical form (fixed). "Makes that choice" (fixed). The folder is no longer the
subject of the replacement sentences (fixed). The sandbox claim cites the startup script in clean-paths-check.log and
the console line 104 (fixed).
