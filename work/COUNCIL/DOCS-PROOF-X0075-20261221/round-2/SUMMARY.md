# Council DOCS-PROOF-X0075-20261221, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-readme.patch: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 48 s |
| reader docs-readme.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-readme.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-X0075-20261221/round-2/cut-docs-readme.patch` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The kernel of a 64-bit PV guest can stop the whole host. It only has to write to one of its own page tables with an x87 store instruction, and it needs no device, option or privilege for that." WITH "The guest kernel needs no special device, option or privilege to crash the host."
- REPLACE "In a default Qubes OS install, the PV domains are" WITH "By default, Qubes OS runs these domains in PV mode:"
- REPLACE "A qube that the user switched to PV mode, which isn't the default, could do it from its own kernel." WITH "A qube switched to non-default PV mode could do it from its own kernel."
- REPLACE "Both follow from the Qubes configuration and weren't reproduced on Qubes OS." WITH "Both scenarios are inferred from the configuration, not reproduced on Qubes OS."
- REPLACE "The logs of each boot are named after the build, the instruction and the run, for example `xen44-release-fsts-run2.serial.log` for the second `fsts` boot on Xen 4.22.0." WITH "Log names identify the build, instruction and run, e.g. `xen44-release-fsts-run2.serial.log`."
- REPLACE "The serial log is the Xen console, and the run log has the versions, the KSM state and the normal-use checks. The serial logs are the original files." WITH "The original serial logs capture the Xen console. The run logs give versions, KSM state and normal-use checks."
- REPLACE "In the run logs, I replaced the lab host name, our internal run and finding names and the name of our lab tool, and removed the disassembly of the test program. Nothing else changed." WITH "The only run-log edits were replacing the lab host, run, finding and tool names and removing the test program's disassembly."
- REPLACE "The test ran on 21 December 2026, on a Debian host with Xen, nested in KVM." WITH "The test ran on 21 December 2026 on a Debian Xen host nested in KVM."
- REPLACE "Checked on 21 December 2026, by reading the code at each revision or by the lab test." WITH "Checked on 21 December 2026."
- DELETE "The code came with Xen 4.11.0."
- REPLACE "No XSA covers it: the public list up to XSA-552 has nothing on this path." WITH "No public XSA through XSA-552 covers this path."
- DELETE "Fallback models took over after refusals or errors where the table says so."

### Reader

1. This documents a Xen host crash caused by a 64-bit PV guest kernel writing to its own page table with an x87 instruction. All eight lab runs crashed across two Xen versions built from Qubes sources. The demonstrated impact is denial of service, not privilege escalation.

2. A guest kernel can bring down the host and every guest running on it. On Qubes OS, the relevant cases are a compromised stub domain kernel or a qube explicitly configured to use PV. Neither scenario was reproduced on Qubes OS itself.

3. The change adds a proof README and checksums for 16 logs. It explains the cause, identifies affected versions, describes a proposed fix and distinguishes observed results from untested scenarios. It doesn't fix Xen.

4. The proposed fix records FPU use only after acquisition succeeds. That keeps cleanup consistent across emulator implementations and avoids an assertion failure that a NULL check at the call site alone wouldn't prevent.

5. I'd check that all 16 logs are present and match the checksums. I'd also ask whether the affected-versions table should say explicitly that the crashes occurred on locally built Xen binaries, not the shipped Qubes packages. The distinction is clear elsewhere but easy to miss when scanning the table.

6. I would have skimmed these sentences:

   > Log names identify the build, instruction and run, e.g. `xen44-release-fsts-run2.serial.log`.

   > The original serial logs capture the Xen console.

   > The run logs give versions, KSM state and normal-use checks.

   > Written with AI assistance: AI models did every step in the table above, Claude Opus 5.5 wrote this page and OpenAI GPT 6.3 Astra reviewed it, and no person checked it by hand.

7. There is no “Testing and verification” section to open. I'd open “Decisive console lines” to check that both builds show the same failure and that the normal-use checks passed before the crash.
