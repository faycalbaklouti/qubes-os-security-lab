1. The advisory covers two problems with split-ssh: clients can change the shared agent’s state, and Fedora vaults can load SSH keys without their configured restrictions. It also covers several PDF and image conversion bugs and failures in Video Companion.

2. A compromised client can lock or clear the agent for everyone sharing its vault. On Fedora vaults with SELinux enforcing, users who set per-key restrictions can lose confirmation, destination and lifetime limits without knowing it. PDF users can get unencrypted output or failed conversions, image users can hit filename parsing errors, and one malformed webcam entry can prevent dom0 from listing webcams.

3. The proposed SSH fixes restrict which agent requests clients can send and stop the vault from loading keys whose option files it cannot read. The converter patches address encryption, conversion failures and filename handling. The precise Video Companion fixes are not stated in the visible text.

4. Filtering preserves signing and identity listing while preventing clients from modifying the shared agent. Reading option files directly avoids the SELinux check that caused restrictions to be silently discarded. The advisory explains why disabling smartcards globally would break existing users.

5. I’d check whether the linked split-ssh patch still disables smartcards, since the upstream table says that version was withheld. Does the revised option-file fix have live results showing that all three restrictions work again? Does `ask` protect individual signing operations or only access to the agent? I’d also ask which packages users can install today to get each fix, and why the image converter is missing from the upstream table.

6. I would have skipped these sentences:

   - “This page is here because split-ssh is opt-in.”
   - “Three more bugs were reported on 12 December 2026 after end-to-end tests of the shipped and patched packages:”
   - “`pylint` scored 10/10.”
   - “The closest official Qubes bulletins concern similar split tools: [QSB-084](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-084-2022.txt), where a Split GPG client could make the vault's agent generate or delete keys, [QSB-124](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-124-2026.txt), a split-gpg2 command-filter bypass, and [QSB-120](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-120-2026.txt), where the CTAP proxy did not enforce request types.”
   - “No bulletin matches the converter or Video Companion items.”
   - “No tested input from another qube took control of the instruction pointer (`RIP`) or triggered hidden shell or delegate code execution before or after the fix (`PC_CONTROLLED = 0`).”
   - “The check covered split-ssh and the PDF and image converters among other components, with standalone harnesses and static analysis.”
   - “On 12 December 2026 the page added the status of the newer reports.”

7. Yes. I’d want to distinguish the live Fedora results from the OpenSSH harness results and confirm which revision passed each test. There’s no collapsed “Testing and verification” section in this rendering. The visible “Fix and how it was tested” section gives test counts but doesn’t answer those questions.
