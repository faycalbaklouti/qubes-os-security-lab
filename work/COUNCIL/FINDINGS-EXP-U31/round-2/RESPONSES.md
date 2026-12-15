# Responses, round 2

All three critiques were valid (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon). All three chose option C, the
layout of PLAN.md, and none disputed a verdict. Every point is answered below. "Fixed" means the published page
text changed; where evidence was missing from EVIDENCE.md but present in the published logs, the evidence was added
and the claim kept with a citation. Size of the two pages: audit notes 219 -> 231 lines (125 insertions, 113
deletions), proof README 276 -> 303 lines (124 insertions, 97 deletions). The growth is citations and verbatim
blocks; no new claim was added.

## GPT 6.3 Astra

Blocking:
1. Boot window ("more than a minute", "next poll"). Fixed on both pages: polls at 19.7 and 25.2 s show the link
   up, the poll at 98.0 s shows it gone, "when it went away is unknown"; bare metal not timed.
2. "Passed the regression checks". Fixed in both leads: the network, audio and USB attach checks passed on both
   systems; the README lead adds that the USB detach and two other checks didn't complete.
3. Order of the A/B runs. Fixed: "with and without the parameter" (the with-parameter run was first, 15:38 vs
   15:39).
4. privcmd wording. Fixed: the lockdown exception is stated on both pages. The claim that the stubdomain command
   line is `CONFIG_CMDLINE` alone is now an observation of these runs (empty `Command line: `, line 88 of the
   no-param topology log). The `-append` statement is kept with its evidence (lines 78-79, now in EVIDENCE.md).
   Finding 3 says the 6.6.164 build needed the parameter and that 6.6.130 is the first release with the limit.
5. Submodules, hot-plug helper, policy. Fixed: "three of the four pinned submodules" (four gitlinks, now in
   clean-paths-check.log), the fourth (`qemu/gui-agent`) under Not assessed; the helper names the QEMU device
   after the major and minor numbers; the policy claim is removed and replaced by what rootfs/gen shows (services
   installed, qrexec agent only in the full flavor).
6. Fix-table conclusions and `-`. Fixed: the elimination is attributed to the first pass, CVE-2026-143522 and
   CVE-2024-43883 are named as not examined further, `-` is "no path from these three", and the page says the
   notes of the first pass don't cover the 99 (97) reached fixes without a CVE.
7. Verification scope and clean-path attribution. Fixed: the verification is described by what it checked
   (findings 1, 2, 4 in source at tags, the configuration behind finding 3, packages and binaries on bare metal).
   The user-space items are split into those confirmed by the later source check and those resting on the first
   pass only. Rejected in part: linking the first pass's review record. Those notes are internal lane notes written
   by a Gemini model, and the workspace rules don't allow publishing Gemini-written prose as user-facing pages; the
   page states the attribution instead.
8. Full-kernel selection, keyboard, 128 MiB. Fixed: the selection is cited (libvirt template lines 219-222 on
   release4.3, in clean-paths-check.log); the keyboard claim is replaced by "controls what the attached device
   presents" plus the documentation quote; 128 and 144 MiB are cited (bare-metal-run.log lines 29 and 167, added
   to EVIDENCE.md).
9. Provenance of setup details. Fixed: Fedora 44 template (run_bare_metal.sh 42-62), rtl8139 (no-param topology
   log line 80), 2.2 s (net_tester.py line 67), 2.5 s tone (gen_tone.py lines 8-11), symbols (`<usbip_pack_pdu>` vs
   none). The excerpt ranges are stated as what the folder keeps. The byte-identity sentence now lists exactly what
   was replaced and which three logs are excerpts; "otherwise as recorded" is backed by the build script's
   line-by-line comparison of every copied file with its source (only lines with replaced names differ; the fix
   table, configs and own checks are byte-identical).
10. Universal negatives. Fixed: "Searches of the Qubes issue tracker for the stubdomain kernel, usbip and the privcmd
    parameter found no user report"; "A lookup of that ID on kernel.org returned HTTP 404".
11. Syntax error quote and silent omissions. Fixed: the error line is now a verbatim fenced block; the excerpts are
    contiguous lines with their numbers (63-66, 140-143, 4-6). A script checked every fenced text block against
    the logs: all verbatim.

Non-blocking: lead now states the observation first and the source limit separately (fixed). "Tracker only" per
row kept: the column is "where it went", so each row needs a destination; the reason is said once below the table
(rejected). Role names replaced by "first pass" and "verification", defined in How; "strong hold" removed (fixed).
Heavy subjects split (fixed). "No security impact is claimed", "It was not checked further", "for this page"
(fixed). KSM sentence now "No result here is a timing or memory measurement." (fixed). Reproducer split by qube with
uppercase placeholders, the script copy and a before/after count (fixed). "Can't test short frames", "gone" (fixed:
"short frames weren't tested this way", "shows state -1"). Bracket and last-column wording (fixed). `U16_MAX / 2`
bytes, about 32 KiB (fixed). American spelling (fixed). Parallel Not tested list (fixed). Evidence placement and
mobile view: agreed; the phone render was checked, and the findings table was shortened for it. Model line: kept on
one line as the checker requires; retry wording shortened and the review models added; the S6 warning is answered
in SUMMARY.md.

## Gemini 4 Neon

Blocking: boot window (fixed, as Astra 1); leads (fixed, as Astra 2); submodules (fixed, as Astra 5); helper
mechanism (fixed); 128 MiB (kept with evidence: bare-metal-run.log line 29 shows `test-hvm-emu-dm` with 128, line
167 `test-hvm-pv-dm` with 144; both now in EVIDENCE.md); `-append` (kept with evidence: lines 78-79 of the no-param
topology log, now in EVIDENCE.md); "every other byte" (fixed, as Astra 9); verification scope, row 1, lead and the
"fixes exist upstream" sentence (fixed: scope narrowed; row 1 says 6.18.62 on the nested system; the lead states
9 and 12 tags; the sentence now covers findings 1, 2 and 4 and names the parameter of finding 3 separately).

Non-blocking: SetAudioVM and policy (fixed, as Astra 5); the no-param package row (fixed: "Only its standard
flavor ran"); setup details (fixed, as Astra 9; BusyBox 1.36.1 is in the console logs, `udhcpd: started, v1.36.1`,
for example bare-metal-run.log line 75); silent omissions (fixed); reproducer (fixed); W12 possessives (fixed for
the title, package, QEMU, test, URB and the double possessive); S11 (fixed: sentence split); W7 pronouns (fixed);
S2 heavy subjects (fixed); table semicolons (fixed: periods); S7 lists (fixed); "for this page" and light verbs
(fixed); "KVM VM" (fixed: "nested system", defined once); "is gone" (fixed: state -1); sys-usb in the standard
count (fixed: the full kernel adds sys-usb); spelling (fixed).

## Gemini 4 Carbon

Blocking: boot window (fixed); submodule count (fixed: "three of the four", `qemu/gui-agent` under Not assessed,
gitlinks in clean-paths-check.log); CVE elimination attribution, GRO claim, the two unexamined CVEs and the
non-CVE commits (fixed: attributed to the first pass; the GRO sentence is removed because no published source
check backs it; CVE-2026-143522 and CVE-2024-43883 named; the 99 (97) reached non-CVE fixes named as not covered;
the configuration items now cite the published configs); helper mechanism (fixed).

Non-blocking: roles defined at first mention (fixed); byte-identity sentence (fixed); silent omissions (fixed);
reproducer with MAC lookup and before/after count (fixed); `-` in the 6.18.y column (fixed: "already in 6.18.62",
earlier tags not checked); W12, W7, S2 (fixed); agentless passives and "for this page" (fixed; "should add" for
the update advice, "will print" for the reproducer); S6, S7, W3, W9, spelling (fixed; "KVM VM" replaced by "nested
system").
