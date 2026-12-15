# Responses to council round 4 (issue), EXP-U33-F01-issue

Round 4 reviewed `inputs/issue-r4.md` (Claude Fable 5.2, revised by Claude Opus 5.5). Critics: GPT 6.3 Astra (2 blocking), Gemini 4 Neon (3 blocking) and Gemini 4 Carbon (0 blocking, "ready after the non-blocking changes"). Claude Opus 5.5 wrote these answers and the round-5 artifact `issue-r5.md` (sha256 `da9fa974029d5f65181ba27d6cd96257ed76feed45da461090fa10dbeca25bef`; title in `issue-r5-title.txt`, unchanged). `assemble_issue.py` now builds the fold as one code block with a bracketed line where the two left-out lines stood.

Mechanical check on `issue-r5.md`: `style-check --kind issue --repo QubesOS/qubes-issues --title "Windows qube can leak memory to its block device provider [sec:mid]"`: 0 failures, 1 warning (S6 on the one-line `Models used:` disclosure).

The proof page `README-main.md` changed with this round: the reads are described as a separate process, the throwaway warning names what the script does, and `run_attack.sh` is run as root (see Neon point 3). Its `Models used:` line, like the ticket's and the mail's, no longer lists "status checks by GPT 6.3 Astra": those were job-state checks that produced no part of the item, and GPT 6.3 Astra is still named for its reviews.

## GPT 6.3 Astra

Blocking

1. "no run showed a change to Windows memory" claims more than the check covered. Fixed with the narrower observation: "the process from step 4 found no change to its buffer in any run." The second process checks only its own buffer (`02-shipped-driver.log`, `corrupted_lines=0`), and the proof page says the same.
2. The proof page said the reads used the same handle as the writes. Fixed on the page: "Through the same handle it then writes 4 KiB at offset 1 MiB, followed by three more writes. A separate process then opens the disk for two reads." The log has a second `OPENED disk=3 phase=read` in a new command session after `PHASE read`.

Non-blocking

- Title and kind. Kept.
- Sentence 1 made the reader work out which qube provides the device. Fixed with the critic's shape: "A compromised qube that provides a block device to a Windows qube can receive unrelated data from the Windows qube's memory." I wrote "the Windows qube's memory" instead of "its memory", which could point at either qube. The subject is long, but it states the attacker in one place, as QSB impact statements do.
- "I reproduced this on Windows 11 with Qubes Windows Tools 4.3.0-1" repeats the release heading. Fixed: "I tested this on Windows 11: ..."
- The script's loop-device cleanup. Fixed: "The script in the proof folder also detaches every loop device in that qube and recreates the disk image there." I checked the script's setup line (`losetup -D; rm -f /home/user/disk.img`).
- Expected, Actual and the field explanations. Kept.
- The opening sentence of the cause paragraph repeated the summary, and versions were mixed with the cause. Fixed: the paragraph now starts with "xenvbd re-reads the sector size ..." (the permalink), and the shipped and inspected versions are a paragraph of their own.
- The tested build was described by one of its parts. Fixed: "The report describes a three-part fix. A test build with all three parts didn't leak in the same test. That build reads the sector size only when the disk connects."
- Workaround first, upstream report, one permalink. Kept.
- One fold and its notes. Kept; the fold is now one code block (see Carbon).
- The `Models used:` warning. Kept on one line.

## Gemini 4 Neon

Blocking

1. Step 8 wrote 4096 bytes of non-zero data "from the same buffer" that step 5 used for 512 bytes. Fixed: step 8 has its own buffer: "write 4096 bytes of non-zero data from a page-aligned buffer at offset 1 MiB through the same handle."
2. The example `\\.\PhysicalDrive1` is the Windows qube's own private volume. Fixed: "find the number of the new 128 MiB disk with `Get-Disk` (3 in my runs). Open `\\.\PhysicalDrive<number>` raw and unbuffered, ..." The script finds the disk the same way (`Get-Disk | Where-Object Size -eq 134217728`), and the log shows `Number : 3`, `FriendlyName : XENSRC PVDISK`, `PartitionStyle : RAW`.
3. The proof page didn't say that `run_attack.sh` needs root. Fixed: "run the script as root, because it calls `xl` and the XenStore tools:" with `sudo WIN_QUBE=<windows qube> STORAGE_QUBE=<app qube> bash run_attack.sh test yes write,read`. The script calls `xl info`, `xl domid`, `xenstore-list` and `xenstore-read` without `sudo`.

Non-blocking

- "It" in sentence 2. Fixed: "The compromised qube controls its own XenStore backend entry for the disk, ..."
- Several names for the providing qube and a second introduction of xenvbd. Fixed: the summary uses "a compromised qube that provides a block device" and then "the compromised qube"; "the qube that provides the disk" appears once, in the tested result, where the test qube wasn't compromised. The cause paragraph no longer reintroduces xenvbd, and the summary says "Windows qubes that run xenvbd" without an appositive; the release heading names the package and the driver version.
- Repetition between the summary and Actual. Fixed: the summary has one tested-result sentence without the package version, and Actual no longer repeats "one of the seven extra pages matched the marked buffer" under the scan line that shows it.
- "What the extra pages held". Fixed: "The contents of the extra pages varied between runs."
- Forward reference, placeholders and the running qube. Fixed: the warning says "the disk image" without naming `disk.img`; steps 6 and 7 both use `<win11 domain ID>`; step 3 starts with "Start `win11`."
- The overrun only follows an increase of the sector size. Fixed: "After an increase, the driver reads page addresses past the end of the scatter-gather list for any request that Windows still sizes in the old block size."
- The read-path claim and the fold. Fixed: the narrower observation (GPT point 1). The fold stays on the write phase; the read results the ticket mentions are on the proof page, which it links.
- The description of the tested build. Fixed, see GPT.
- The split fold. Fixed: the note is above one code block, and a bracketed line stands where the two driver lines were: "[two driver version lines left out, see above]".
- The `Models used:` line. Shortened by dropping "status checks", which produced nothing in the item; "test programs and test setup" stays because it names who wrote the programs in the proof folder.

Choice: as the critic chose. Kept.

## Gemini 4 Carbon

Non-blocking (no blocking points)

- Structure and placeholders. Kept; the judge fills and checks both links and runs the check again before `createIssue`.
- Repetition across the release heading, summary and Actual. Fixed, see Neon.
- "It" and the appositive in sentence 3. Fixed, see Neon.
- Both qubes must be running; step 4's helper writes unbuffered. Fixed in part: step 3 starts `win11` (step 2 already runs commands in `storage`). I didn't add how the helper writes: the step says what the process is for, and its program is in the proof folder.
- The tested build. Fixed, see GPT.
- The split fold. Fixed, see Neon.
- The `Models used:` line. Shortened, see Neon.
