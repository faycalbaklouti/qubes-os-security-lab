# mirage/shared-memory-ring#45 (open, no comments, nothing quoted)

Claim check: item 1 says the unbounded loop is "freezing" qubes-mirage-firewall. The live bare-metal run (tracker 879db18,
proofs/mirage__shared-memory-ring__46) shows a crash, not a hang: `Fatal error: allocation failure during minor GC`,
`Solo5: solo5_abort() called`, the domain vanishes from xl, the innocent client gets 100% packet loss. With #46 it logs
`impossible req_prod 1 (req_cons 3, 256 slots)` and the client keeps 0% loss. Verbatim lines re-checked in raw/out/back-{base,head}/run.txt.

Judgement: replace "freezing" with "crashing" in place (wording is the defect, no maintainer quoted it, so a plain
correction is clearer than strikethrough here; a short "(corrected 12 Dec)" marker keeps it visible). Add one short
live-result paragraph + 4-6 verbatim lines in a visible code block + record permalink, and the untested 32-bit
wraparound note. No fold needed. Rest of body unchanged; disclosure stays last.

# mirage/shared-memory-ring#46 (PR)
Body: "Fixes the unbounded loop ..." - consistent with the live run. Does not repeat "freezing". Left as is.
