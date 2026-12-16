Issue: QubesOS/qubes-issues#11330, open, tag [bug:low] (kept). Labels C: gui-virtualization, P: minor. Minor bug report template. Our PR QubesOS/qubes-gui-daemon#191 (open) carries the fix and its before/after runs on physical hardware, so the issue stays short and points to it.
Title (new, symptom, no component prefix): qubes-guid aborts when a -p cardinal list has an empty element or 1000 values [bug:low]
Kind: not a security issue. Only a dom0 user or script passes `-p`; the Qubes tools use it only for KDE, with string values.
Thread context: no comments. Old body mentions clipboard and window-flag problems covered elsewhere; drop that note (D3.8).

Qubes OS release: R4.3, qubes-gui-daemon-4.3.20-1.fc41 (current-testing/security-testing on 14 Dec; 4.3.18-1 in current fails the same assertion).
What the user sees: qubes-guid (the GUI daemon in dom0) started with `-p NAME=c:...` aborts with exit status 134, so that qube's windows never appear: with an empty element in the list, and with a list of 1000 values.
Cause: the parser allocates 4 bytes per value but stores each as an 8-byte long, and it counts commas while strtok() skips empty elements. Permalinks: https://github.com/QubesOS/qubes-gui-daemon/blob/0542143e1bafbab52230feb8bed8433d86672ff2/gui-daemon/xside.c#L4405 (allocation) and #L4421 (assertion).
Steps to reproduce (dom0, as the desktop user; 9999 is a domain ID no qube uses, -f keeps the daemon in the foreground):
1. /usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:1,,2"
2. /usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:$(seq -s, 1 1000)"
Expected: the daemon rejects the empty element with an error message, and reads the 1000 values (with c:1,2,3 it reads the list and then exits with "Failed to connect to gui-agent", because domain 9999 doesn't exist).
Actual (observation, stock 4.3.20):
1. qubes-guid: xside.c:4421: parse_cmdline_prop: Assertion `i == nelements' failed.   exit status: 134
2. Fatal glibc error: malloc.c:2599 (sysmalloc): assertion failed: ...   exit status: 134
Fix: QubesOS/qubes-gui-daemon#191 (with the PR: all 1000 values set, the empty element refused with "Invalid cardinal value in -p argument: ''", exit 1; shown on its proof page).
Proof page: PROOF_URL (this run, run.txt complete output). PR's own proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f9fa27d24f6b8d93aceab3694f6a41be06e14ad/proofs/QubesOS__qubes-gui-daemon__191/README.md
Disclosure sentence facts: the AI found the bug, ran the commands on Qubes OS 4.3.2 and wrote this text; a person did not re-run the steps by hand.

Decisions after council round 1 (follow these):
- Title: qubes-guid aborts on a -p cardinal list with an empty element or a long list [bug:low]
- Summary: lead with the abort (exit status 134); consequence: the daemon exits before it shows any window of the qube. Not-security sentence with its reason: only a dom0 user or script supplies these values.
- Qubes OS release: R4.3, qubes-gui-daemon-4.3.20-1.fc41 (4.3.18-1 fails the same assertion). Do not call 4.3.20 the stable package.
- Steps: as the desktop user in dom0; say 9999 is a domain ID no qube uses and -f keeps the daemon in the foreground.
- Expected, in the same order as the steps: the empty element is rejected with an error message; the 1000 values are read.
- Actual: both commands abort with exit status 134 (the assertion and a glibc malloc assertion).
- Cause, two sentences, one source range https://github.com/QubesOS/qubes-gui-daemon/blob/0542143e1bafbab52230feb8bed8433d86672ff2/gui-daemon/xside.c#L4398-L4421 : the parser counts commas, but strtok() skips empty elements, so the count check fails; and it allocates 4 bytes per value while storing each value as an 8-byte long.
- The glibc assertion shows the abort only; the PR carries the memory analysis.
- One plain fold (title: Stock qubes-gui-daemon 4.3.20 in dom0), exactly these lines:
$ /usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:1,,2"
work area 0 31 1280 769
qubes-guid: xside.c:4421: parse_cmdline_prop: Assertion `i == nelements' failed.
exit status: 134
$ /usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:$(seq -s, 1 1000)"
work area 0 31 1280 769
Fatal glibc error: malloc.c:2599 (sysmalloc): assertion failed: (old_top == initial_top (av) && old_size == 0) || ((unsigned long) (old_size) >= MINSIZE && prev_inuse (old_top) && ((unsigned long) old_end & (pagesize - 1)) == 0)
exit status: 134
  One sentence after it: full output, with a three-value control, on the proof page PROOF_URL (keep the token PROOF_URL literally; the publisher replaces it).
- With the PR (its own proof page): 1000 values are set and the empty element is refused with exit 1.
- End with the disclosure sentence.
