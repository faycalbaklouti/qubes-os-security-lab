# Council XEN-QI-2-issue, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-2-issue/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The precondition is a QEMU compromise first, which isn't demonstrated." WITH "The initial QEMU compromise wasn't demonstrated."
- REPLACE "Reuse of the freed page wasn't tried for this path." WITH "Page reuse wasn't tested on this path."
- REPLACE "It is the same freed but still mapped page as in #11325, where reading and writing another qube's memory was shown live on Qubes OS 4.3.2." WITH "In #11325, the same condition allowed reads and writes to another qube's memory on a live Qubes OS 4.3.2 system."
- DELETE "So once a qube compromises QEMU in its stub domain, it keeps read-write access to a freed page that Xen may give to another domain."
- REPLACE "The runs used upstream Xen staging at fd1959f8f6, in release and debug builds, and at e1b61f9f54 in a release build." WITH "Tests used upstream Xen staging at fd1959f8f6 (release and debug) and e1b61f9f54 (release)."
- REPLACE "The failed acquire call doesn't free a page that the guest still has mapped." WITH "The failed acquire call doesn't free a page still mapped in the guest."
- DELETE " in the guest"
- REPLACE "On R4.3 this is known from the source and from the disassembly of the 4.19.6 build, not from a run on Qubes OS." WITH "R4.3 evidence comes from source and disassembly of the 4.19.6 build, not a live Qubes OS run."
- REPLACE "There is no upstream fix and no XSA as of 21 December. The newest XSA is XSA-552 of 15 December." WITH "As of 21 December, there's no upstream fix or XSA for this bug. The latest is XSA-552 (15 December)."
- REPLACE "I reported the bug to the Xen security team on 16 December, without a patch and public from the start, and they acknowledged it the same day." WITH "I reported the bug publicly without a patch on 16 December. The Xen security team acknowledged receipt that day."
- REPLACE "So an XSA may not come, and Qubes OS can't count on getting the fix as an XSA patch." WITH "So Qubes OS can't count on an XSA for the fix."
- REPLACE "Issue #11325 reaches the same freed but still mapped page through a different ioreq path." WITH "Issue #11325 reaches the same condition through a different ioreq path."

### Reader

1. A compromised HVM device model can make Xen free a page that the guest can still read and write. If Xen reuses that page for another domain, the guest could access that domain’s memory. The report demonstrates the stale mapping, but not page reuse through this particular path.

2. Users running HVM qubes, including default installations with `sys-net` and `sys-usb`, are potentially affected. The attacker needs control of the device model first. Neither that compromise nor cross-domain access through this path was demonstrated.

3. Not stated. This is a bug report, not a proposed fix.

4. Not stated for a fix. The report explains why Qubes needs to track the bug separately: Xen treats this class of defect as an ordinary bug, so an XSA may never follow.

5. I’d ask whether the actual Qubes stub domain has the same permissions as the test domain, whether the failure reproduces on a shipped Qubes build, and whether the eventual fix for #11325 would cover both paths. I’d also want numbered reproduction steps rather than a list of scripts.

6. I would have skimmed these sentences:

   > Tests used upstream Xen staging at fd1959f8f6 (release and debug) and e1b61f9f54 (release).

   > The same code is in stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.

   > Neither qubes-vmm-xen branch carries an ioreq patch (release4.3 at 60777e8, main at 9b0525d).

   > The latest is XSA-552 (15 December).

   > Written with AI assistance: AI ran the tests and checked the R4.3 code, and Claude Opus 5.5 wrote this text, reviewed by GPT 6.3 Astra.

7. There’s no “Testing and verification” section in the rendered issue. I would open the proof pages to check what the test domain demonstrated and how closely its permissions match those of a real Qubes device model.
