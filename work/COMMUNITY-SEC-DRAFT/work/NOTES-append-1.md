
## Evidence check on EXP-U54-BSD-GUESTS-ver (14 Dec, about 14:50 UTC)

Compared the verifier's SUMMARY.md and queued text with its own logs and transcript before reusing its helper claims.

- Saved log logs/02-binary-and-kernel-disas.log, section "ERRATUM 007": all five objdump count commands printed 0 with rc=1 (the tab pattern in grep -c did not match). The instruction counts in the summary (744/732, 531/527, 2882/2887) are in no saved log and in no file of its proof-for-publish folder.
- The counts are real: transcript /srv/lanes/EXP-U54-BSD-GUESTS-ver/out.jsonl, event 125 (tool_execution_end) shows the original comparison: inflate 2882 (image libz) / 2887 (syspatch 011) / 2882 (qubes-img-rgba); xpmParseData 744 (image libXpm) / 732 (syspatch 007) / 744 (qubes-img-rgba); XRenderQueryFormats 527 (syspatch 007) / 531 (qubes-set-monitor-layout), with no line for the image's own libXrender.
- So: 015 in both helpers is on a saved log (verbatim cmp lines). 011 in qubes-img-rgba is on a saved log as a branch difference (jb vs ja before inflate_fast) and an inflateSync length difference (+0x27f vs +0x2af), not as counts. 007 in qubes-img-rgba was observed but the saved log does not show it. 007 in qubes-set-monitor-layout was only observed as "differs from the patched library"; calling it unpatched has no baseline.
- An interim reading of mine ("no observation behind the numbers") was wrong and is withdrawn; the logs lack them, the session does not.
- The extracted binaries were deleted, so the section cannot be re-run without re-extracting the 650 MB template. Not done here.
- Effect on this lane: the report's helper example is the resolver bound only. No instruction count goes into any text. My proof page says what the saved log shows and names the part it does not show. The verdict (U54-01 confirmed, sec:mid) rests on the base system and is unaffected.
- Follow-up for a verification lane: regenerate the 007 section of that log and add the unpatched libXrender baseline before any public text says the helpers embed unpatched X code.
- Also noted: the verifier's proof README says libc after the update shows cmp $0x100; the live log says "no objdump in guest" and lists no libc hash after the update. Observed is only that syspatch -l lists 015_libcasr as installed, and that the syspatch archive's libc has cmp $0x100.
