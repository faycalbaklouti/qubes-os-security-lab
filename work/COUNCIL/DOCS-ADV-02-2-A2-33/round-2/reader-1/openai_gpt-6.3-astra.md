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
