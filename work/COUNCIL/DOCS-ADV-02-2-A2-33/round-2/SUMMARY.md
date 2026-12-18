# Council DOCS-ADV-02-2-A2-33, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 36 s |
| reader 33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-33/round-2/cut-33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In the opt-in split-ssh tool, a compromised client qube can lock or wipe the SSH agent of the vault for every other client, or add a key to it." WITH "With opt-in split-ssh, a compromised client qube can lock or wipe the vault's SSH agent for every other client, or add a key."
- DELETE "The vault exposes the whole agent protocol to its clients."
- REPLACE "This audit reports the Fedora vault bug upstream as a security issue:" WITH "The Fedora vault bug is a security issue:"
- REPLACE "This page is here because split-ssh is opt-in. The other findings are not shown to be security vulnerabilities under the Qubes threat model." WITH "Split-ssh is opt-in. The other findings have no demonstrated security impact under the Qubes threat model."
- DELETE "| Workaround | `ask` rules for `qubes.SshAgent`, and a separate vault per security domain |"
- REPLACE "A compromised client in a shared vault can remove all identities or lock the agent, which denies SSH authentication to every other client of that vault." WITH "A compromised client can remove all identities or lock the shared agent, denying SSH authentication to every other client."
- REPLACE "The script loads the key without its options at every service start, including automatic starts at vault boot." WITH "The script loads the key without its options on every service start, including at vault boot."
- REPLACE "`qvm-convert-pdf --password=...` skips re-encrypting the output if a compromised disposable replies with a `VIDEO ` header, and saves an unencrypted video file next to the encrypted PDF." WITH "If a compromised disposable replies with a `VIDEO ` header, `qvm-convert-pdf --password=...` skips re-encryption and saves an unencrypted video next to the encrypted PDF."
- REPLACE "Three more bugs were reported on 12 December 2026 after end-to-end tests of the shipped and patched packages:" WITH "Three more bugs were reported on 12 December 2026 after testing the shipped and patched packages end to end:"
- REPLACE "This was reproduced live, and only the title field was tested." WITH "Reproduced live; only the title field was tested."
- REPLACE "That lookup fix was unit-tested, not tested against a live `qubesd`." WITH "Only unit tests covered that lookup fix."
- REPLACE "The last command shows your `qubes.SshAgent` rules: an `allow` rule lets a client use the vault's agent without a prompt." WITH "An `allow` rule lets a client use the vault's agent without a prompt."
- REPLACE "The check covered split-ssh and the PDF and image converters among other components, with standalone harnesses and static analysis." WITH "The check used standalone harnesses and static analysis."
- REPLACE "On 12 December 2026 the page added the status of the newer reports." WITH "12 December 2026: Added the newer reports' status."
- REPLACE "The first patch review was the round-1 `gemini-4-carbon` review, and `05-gemini` verified the GStreamer odd-dimension check." WITH "`gemini-4-carbon` reviewed the initial patches, and `05-gemini` verified the GStreamer odd-dimension check."

### Reader

1. This advisory covers two problems with opt-in split-ssh and several bugs in the PDF converter, image converter and Video Companion. The most serious finding is that Fedora vaults can silently ignore restrictions on SSH keys, which the audit demonstrated on a live Qubes OS system.

2. A compromised client with access to a shared SSH agent can disrupt authentication for other clients or add its own keys. On Fedora vaults with SELinux enforcing, clients can also use keys without their configured confirmation, destination or lifetime restrictions. PDF users can get unencrypted output or failed conversions, image conversion mishandles certain filenames, and malformed webcam entries can break device listing in dom0.

3. The split-ssh filter restricts which agent operations clients can request. A separate fix reads key options directly and stops before loading a key whose options are unreadable. The converter patches address re-encryption, conversion failures and filename handling. The precise Video Companion changes are not stated in the visible text.

4. Clients need to list keys and request signatures without gaining control of the shared agent. The filter also preserves destination restrictions. Refusing to load a key with unreadable options prevents silent loss of its restrictions. The image converter checks for an existing file first because a colon can be part of a legitimate filename.

5. I'd check which split-ssh patch the download link contains. The description recommends a version that disables smartcards in the vault, while the upstream table says that version was withheld. I'd also check whether the revised option-file fix was tested live with both readable and unreadable files, and whether the package name in the installation check matches the shipped package.

6. I would have skimmed these sentences:

   - “Split-ssh is opt-in.”
   - “The converter bugs concern defence in depth and correctness.”
   - “Three more bugs were reported on 12 December 2026 after testing the shipped and patched packages end to end:”
   - “`pylint` scored 10/10.”
   - “The closest official Qubes bulletins concern similar split tools: QSB-084, where a Split GPG client could make the vault's agent generate or delete keys, QSB-124, a split-gpg2 command-filter bypass, and QSB-120, where the CTAP proxy did not enforce request types.”
   - “No bulletin matches the converter or Video Companion items.”
   - “12 December 2026: Added the newer reports' status.”

7. Yes. I'd want to see the results for the revised Fedora fix and the smartcard compatibility checks. There is no collapsed “Testing and verification” section in this rendering. The visible “Fix and how it was tested” section gives test totals, but doesn't establish which revision passed those specific checks.
