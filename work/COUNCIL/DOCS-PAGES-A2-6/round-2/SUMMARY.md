# Council DOCS-PAGES-A2-6, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reproducers__pc-control-proofs__README.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 43 s |
| reader reproducers__pc-control-proofs__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reproducers__pc-control-proofs__README.md

Cut text: `/srv/lanes/council/DOCS-PAGES-A2-6/round-2/cut-reproducers__pc-control-proofs__README.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The architecture determines the register name: `PC`, `RIP` or `EIP`." WITH "The register is `PC`, `RIP` or `EIP`, depending on the architecture."
- REPLACE "The suites cover the analyzed findings of every linked issue" WITH "The suites cover the analyzed findings from all linked issues"
- REPLACE "They also cover **12 obscure indirect `PC`-control mechanisms (`M1` to `M12`)**." WITH "They also test **12 obscure indirect `PC`-control mechanisms (`M1` to `M12`)**."
- REPLACE "The runs are in [Trace 46]" WITH "See [Trace 46]"
- REPLACE "The full ledger and SHA-256 manifests are in" WITH "For the full ledger and SHA-256 manifests, see"
- REPLACE "They cover 4 single- or multi-step VM paths, including the 2-step `PV-F2` grant-revoke page reuse in `40-MEDIUM-OPTIN`." WITH "They cover 4 single- or multi-step VM paths."
- REPLACE "It needs an x86-64 Linux host with" WITH "Use an x86-64 Linux host with"
- REPLACE "It needs no Qubes installation, root privileges or lab mount, as" WITH "No Qubes installation, root privileges or lab mount is needed, as"
- REPLACE "To run a single lane (for example `#11315` `dom0` `xen-blkback`):" WITH "Run one lane (here, `#11315` `dom0` `xen-blkback`):"
- REPLACE "Substitute the lane's directory name or expand the commands for all 31 lanes below the table." WITH "Substitute the lane directory or expand all 31 commands below the table."
- REPLACE "Four shared tools in `common/` look for `PC` control at run time, in disassembly and in Python source." WITH "Four tools check for `PC` control at run time, in disassembly and in Python source."
- REPLACE "11-case positive, negative, and `UNKNOWN` hardware calibration test run automatically under `gcc` and `clang` (native `-O2` and ASan+UBSan) before every suite execution." WITH "Automatically runs all 11 hardware calibration cases before each suite."

### Reader

1. This page documents 31 test suites that check whether an attacker could control the program counter across a Qubes OS security boundary. It reports no observed control after patching, based on standalone models and static analysis rather than new live VM tests.

2. Before patching, three advisories affecting Qubes users or VMs involved retaining write access to memory or launching a program across qubes. A fourth affected a build host. Whether these remain problems on currently shipped systems is not stated.

3. The README documents the results, provides commands to rerun the suites and links each suite to its evidence. What the individual patches change is not stated.

4. The standalone suites let reviewers reproduce the checks without a Qubes installation, root access or the original lab. Why these checks suffice to establish the claimed results is not stated in the visible text.

5. I'd ask how the 76 advisories in the results relate to the 83 in Proof 27, and how the retracted rating affects the count. I'd also check whether the four exceptional advisories demonstrated actual program counter control or only conditions that might permit it. Does `PC_CONTROLLED = 0` distinguish a negative result from insufficient evidence?

6. I would have skipped these sentences:

   > The register is `PC`, `RIP` or `EIP`, depending on the architecture.

   > See [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) and [Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt).

   > Substitute the lane directory or expand all 31 commands below the table.

   > Four tools check for `PC` control at run time, in disassembly and in Python source.

   I also skimmed the individual calibration case names and most of the 31-row proof index.

7. There is no “Testing and verification” section in the rendered page. I'd open “Pre-fix findings, lanes and proofs” and “Checks and limits by tool” to understand what the exceptional cases actually established and what a negative result rules out.
