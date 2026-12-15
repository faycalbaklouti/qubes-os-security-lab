# robur-coop/qubes-miragevpn#24 (open, no comments, nothing quoted)

Claim check: clause 1 "breaks legitimate fragmented replies" confirmed live (tracker 64c3423,
proofs/robur-coop__qubes-miragevpn__25): main 0/3 + 0/3 intact, #25 3/3 + 3/3. Clause 2 "forwards standalone
non-first fragments (off > 0) without reassembly" is not supported: no fragment reached the client on main, and no
lone non-first fragment was sent. Verbatim result lines re-checked in raw/out/{base,head}/run.txt.

Judgement: user asked for a visible retraction, so strike clause 2 through with a short "(not shown; removed 12 Dec)"
reason. Add the live result (one sentence of setup, 4 verbatim lines, record permalink) above the existing shim-harness
line, which stays as is. No fold needed. Disclosure stays last.

# robur-coop/qubes-miragevpn#25 (PR)
Body only claims the reassembled packet is now passed to NAT plus shim result. Does not repeat clause 2. Left as is.
