1. The README documents 31 test suites that check whether known Qubes OS flaws could let an attacker control execution across a security boundary. All 31 report no program counter control after patching. The evidence comes from models and static analysis, with no new live Qubes VM tests.

2. Before patching, three advisories affecting users or VMs involved retaining write access to memory across a boundary or launching a program in another qube. A fourth affected the build host. The text doesn't establish that all four demonstrated direct program counter control or say which installations remain affected today.

3. The README presents the results, explains how to rerun the tests and links each suite to its evidence. What changed in the underlying tests or patches is not stated.

4. The suites let reviewers reproduce the checks on an ordinary Linux host without installing Qubes, obtaining root privileges or accessing the original lab. Why these models are sufficient to assess each finding is not stated in the visible text.

5. I'd check three things before merging:
   - Why does the introduction say all 76 advisories when Proof 27 covers 83? The last row explains the seven additions, but the introduction leaves their coverage unclear.
   - Which of the four exceptions demonstrated program counter control, and which demonstrated only a prerequisite? I'd also check how the retracted rating affects the count.
   - Does `PC_CONTROLLED = 0` consistently mean the test ruled out control within its stated scope, and are inconclusive results reported separately?

6. I would have skipped these sentences:
   - “The architecture determines the register name: `PC`, `RIP` or `EIP`.”
   - “They also cover **12 obscure indirect `PC`-control mechanisms (`M1` to `M12`)**.”
   - “Substitute the lane’s directory name or expand the commands for all 31 lanes below the table.”
   - “Four shared tools in `common/` look for `PC` control at run time, in disassembly and in Python source.”

   I also skimmed the individual calibration values and most of the 31-row reference table.

7. There is no “Testing and verification” section here. I'd open “Pre-fix findings, lanes and proofs” and “Checks and limits by tool” to see what the four exceptions actually established and how much confidence to place in the negative results.
