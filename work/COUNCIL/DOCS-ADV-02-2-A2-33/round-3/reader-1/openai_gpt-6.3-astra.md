1. This advisory covers two split-ssh problems and several bugs in the PDF converter, image converter and Video Companion. The most serious finding is that Fedora SSH vaults can silently ignore restrictions on key use, which the audit demonstrated on a live Qubes OS 4.3.2 system.

2. A compromised client with access to a shared SSH agent can lock it, remove other clients' keys or add its own. On Fedora vaults with SELinux enforcing, clients can also sign without the configured confirmation, destination or lifetime restrictions. PDF users can end up with unencrypted output or failed conversions, image conversion mishandles certain filenames, and malformed webcam entries can break device listing in dom0. Video Companion also has an auto-attach bug and accepts unsupported webcam ports.

3. The split-ssh fixes restrict which agent requests clients can make and stop the vault from loading keys when their option files are unreadable. The converter patches address password handling, conversion failures and filename parsing. The precise Video Companion changes are not stated in the visible text. The advisory also corrects earlier claims about the image workaround and live webcam testing.

4. The SSH filter lets clients list keys and request signatures without giving them control over the agent. It retains session binding for destination restrictions. The upstream proposal omits `-P ""` because that would also prevent legitimate smartcard use inside the vault. Refusing to load a key with unreadable options prevents silently dropping its restrictions.

5. I'd check whether the linked split-ssh patch contains the older smartcard-breaking change or the filter actually proposed upstream. I'd also ask whether the revised Fedora fix was tested with an expired key, since the visible post-fix results omit that case. The workaround should make clear that approving an `ask` prompt for an agent connection doesn't restore per-key restrictions. Finally, I'd ask what the Video Companion patches change and which PDF fixes users can actually install.

6. I would have skimmed or skipped these sentences:

   - “The start script also creates a directory as root inside the user's home.”
   - “The pull request reports live results on Qubes OS 4.3.2 for this revision.”
   - “All 5 patch series passed deterministic tests that failed before the fix, a first hostile review and a second-round rebuild check ([build summary](../../verification/verified-patches/frontiers/build-converters-pw-SUMMARY.md)).”
   - “`pylint` scored 10/10.”
   - “The closest Qubes bulletins cover similar split tools: QSB-084, where a Split GPG client could make the vault's agent generate or delete keys, QSB-124, a split-gpg2 command-filter bypass, and QSB-120, where the CTAP proxy did not enforce request types.”
   - “No bulletin matches the converter or Video Companion items.”
   - “12 December 2026: Added the newer reports' status.”

7. There is no collapsed “Testing and verification” section in the rendered text. I would open “Scope, proof files and reproduction command” to check which patch revisions the evidence covers and whether the live tests establish that all three SSH key restrictions work after the fix.
