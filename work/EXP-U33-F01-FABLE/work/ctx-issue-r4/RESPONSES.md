# Responses to council round 3 (issue), EXP-U33-F01-issue

Round 3 reviewed `inputs/issue-r3.md` (Claude Fable 5.2, revised by Claude Opus 5.5). Critics: GPT 6.3 Astra (2 blocking), Gemini 4 Neon (0 blocking, "ready after the non-blocking changes") and Gemini 4 Carbon (0 blocking, same verdict). Claude Opus 5.5 wrote these answers and the round-4 artifact `issue-r4.md` (sha256 `8b14c64b877f0b11a7ded34563ae6666526ba8279fda5c818b3ada10177999ae`; title in `issue-r4-title.txt`, unchanged).

Mechanical check on `issue-r4.md`: `style-check --kind issue --repo QubesOS/qubes-issues --title "Windows qube can leak memory to its block device provider [sec:mid]"`: 0 failures, 1 warning (S6 on the one-line `Models used:` disclosure). A first draft of the new summary failed the security-grounds check because it no longer said what the compromised qube controls or what was shown; the final summary states both ("It controls its own XenStore backend entry for the disk", "I reproduced this on Windows 11 with Qubes Windows Tools 4.3.0-1").

The proof page `README-main.md`, which PROOF_URL links, changed with this round (see GPT point 1 and the mail round 5 answers): the control run, the throwaway qubes, the marked read regions, who is affected, and "Devices Widget".

## GPT 6.3 Astra

Blocking

1. The proof page said a run with `no` "changes nothing", although it still recreates and attaches the image. Fixed on the proof page, from the logs: `01-control.log` (the `mutate=no` run) prints `IMAGE_READY /home/user/disk.img` and `BACKEND_LOOP=loop0` like the other runs. The page now says "Use throwaway qubes for every run: the script replaces the disk image in the storage qube, and after the sector size change the Windows qube sends parts of its memory to the storage qube" and "With `no` in place of `yes` it leaves the sector size alone and does everything else the same way." The ticket's own warning now says "the script in the proof folder recreates `disk.img` there".
2. "The leak affects only Windows qubes with Qubes Windows Tools" states an exclusion the tests don't establish. Fixed: the summary names the affected component instead of excluding setups: "In affected setups, a Windows qube runs xenvbd, the storage driver that Qubes Windows Tools installs, and uses a block device from another qube." The tested configuration is stated separately, as the critic proposed: "I reproduced this on Windows 11 with Qubes Windows Tools 4.3.0-1." The proof page's "who is affected" sentence changed the same way.

Non-blocking

- Sentence 1 repeats its subject. Fixed, in a form that keeps the attacker as subject (D4.1) without the ambiguity Neon flagged in round 2: "A compromised qube can receive unrelated memory of a Windows qube to which it provides a block device." I didn't take "a compromised storage qube ... writes to its disk": the providing qube can be `sys-usb`, and "its disk" can point at either qube.
- The summary repeats the 20,495 count. Fixed with the critic's idea: "One 4 KiB write reached the qube that provides the disk as 32 KiB, and one of the seven extra pages held data of another Windows process." The exact count stays in Actual.
- "It then takes page addresses from behind the end". Fixed: "For a request in the old block size, the driver reads page addresses past the end of its scatter-gather list."
- "a test build of that fix shape". Fixed: "a test build that reads the sector size only when the disk connects didn't leak in the same test". That is what the tested build does (the connection-time version in the upstream report).
- Expected, Actual, the redaction notice and the single fold. Kept.
- The `Models used:` line. Kept on one line.
- Headings, release details, title and template. Kept; the judge replaces and checks both links before filing.

## Gemini 4 Neon

Non-blocking (no blocking points)

- "because the test replaces the disk image" is imprecise. Fixed: "Use two throwaway qubes, because the test sends parts of the Windows qube's memory to the other qube, and the script in the proof folder recreates `disk.img` there." Step 2 introduces `disk.img` right after.
- Several names for the providing qube in the summary. Fixed: sentence 1 introduces it as the qube that provides the block device, sentence 2 picks it up with "It", and the measured sentence calls it "the qube that provides the disk". "another qube" stays once, in the description of affected setups, where it means any qube other than the Windows qube. The Windows 11 sentence is now the one that states what was shown.
- Payload and read lengths in steps 8 and 9. Fixed: step 8 writes "4096 bytes of non-zero data from a page-aligned buffer", and step 9 reads "4 KiB of the image at offset 1 MiB and 32 KiB at offset 8 MiB". The log records `bufoff=0x0` for this write, and the scan lines show `len=4096` and `len=32768`.
- "It then takes page addresses from behind the end ...". Fixed, see GPT.
- The first mention of reads, "fix shape", "Qubes builds", "Devices widget". Fixed: "In the same test, reads returned data from 8 times the requested offset, but no run showed a change to Windows memory."; the test-build clause as in GPT's point; "Qubes OS builds the shipped driver ..."; "Devices Widget", the qubes-doc term (doc-style.md, from qubes-doc#1676, #1749 and #1752), also on the proof page.
- The split fold. Kept as the critic allows: `style-check` fails both `DRIVER` lines as "public IP address '<public-ip>'", so they stay out of the fold with their full content in the note. The false positive is listed as a follow-up for the checker's owners in SUMMARY.md; if it is fixed before filing, the judge can restore the two lines and drop the note and the "without two driver version lines" in the summary line.

Choice: as the critic chose. Kept.

## Gemini 4 Carbon

Non-blocking (no blocking points)

- Structural decisions and the placeholders. Kept; the judge fills both links with live, checked URLs, files only after the mail is in the archive, and runs `style-check` again before `createIssue`.
- The run counts in the summary. Fixed: the summary keeps one measured sentence ("One 4 KiB write reached the qube that provides the disk as 32 KiB, and one of the seven extra pages held data of another Windows process."); the 20,495 count and the page lines are only in Actual.
- Step 5 hides the raw-disk and alignment needs of unbuffered I/O. Fixed: "open the new disk raw and unbuffered (for example `\\.\PhysicalDrive1`), write 512 bytes from a page-aligned buffer at offset 51200"; step 8 writes "from the same buffer". The logs don't name the device path the test program used, so the path is an example. The programs for these steps are in the proof folder.
- The legend of the scan fields is long. Fixed in part: two sentences instead of three. One sentence with all three field names gave a W11 warning (three identifiers), so the third name has its own sentence.
- "Qubes builds" and the pinning repository. Fixed: "Qubes OS builds the shipped driver from xenvbd commit `db1af4dede92`, which `qubes-vmm-xen-windows-pvdrivers` pins." I checked the pin on that repository's current default branch (b3a10ee8, "version 4.2.1", 8 Dec 2026): the `xenvbd` submodule is `db1af4dede929dd990e1ba3d515f9fead526610b`. I didn't link QubesOS/qubes-vmm-xen-windows-pvdrivers#4, an open PR by someone else from 2025.
- "It then takes page addresses from behind the end". Fixed, see GPT.
- The repeated subject in Actual. Fixed: "Step 8 reports success, but the range at offset 1 MiB stays zero."
- The possessive in the fold note and its length. Fixed: "`win11` got the tools from the ISO in that package". The note keeps its four facts, each answering a question a reader of the fold has: the two left-out lines with their versions and hashes, why dom0 says the package isn't installed, what the script does beyond the steps, and the redaction marker. Neon and Carbon asked for the last three in round 2. "the Windows qube's memory" stays: the qube is a named thing, which W12 allows.
- Backticks. Fixed for `C:`. "xenvbd" stays plain as the project's name of the driver, as in the upstream report and on the proof page; file names such as `xenvbd.sys` are in backticks.
