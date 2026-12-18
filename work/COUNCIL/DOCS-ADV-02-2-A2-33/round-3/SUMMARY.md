# Council DOCS-ADV-02-2-A2-33, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 37 s |
| reader 33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-33/round-3/cut-33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md` (16 cuts applied, 0 not found in the text).

### Cuts

- DELETE "This page is here because split-ssh is opt-in."
- DELETE "They are still worth fixing."
- DELETE "One client qube can stop SSH for all the others, and the PDF converter can save an unencrypted file next to a PDF that the user asked to encrypt."
- REPLACE "Tag of this audit" WITH "Audit tag"
- DELETE "| Workaround | `ask` rules for `qubes.SshAgent`, and a separate vault per security domain |"
- DELETE "This patch changes one behaviour: "
- REPLACE "For that reason, only the filter was posted upstream, as [Upstream](#upstream) says." WITH "For that reason, only the filter went [upstream](#upstream)."
- REPLACE "SELinux denies the read check that `start-agent` makes on a key's option file." WITH "SELinux denies `start-agent`'s read check on a key's option file."
- REPLACE "The pull request reports a live test of the revision on Qubes OS 4.3.2." WITH "The pull request reports live results on Qubes OS 4.3.2 for this revision."
- REPLACE "Three more bugs were reported on 12 December 2026 after testing the shipped and patched packages end to end:" WITH "End-to-end tests of the shipped and patched packages led to three more reports on 12 December 2026:"
- REPLACE "A PDF whose title contains `Pages:` fails with `invalid literal for int()`. This was reproduced live, and only the title field was tested." WITH "A PDF with `Pages:` in its title fails with `invalid literal for int()`. Live testing reproduced this only in the title field."
- REPLACE "The last command shows your `qubes.SshAgent` rules: an `allow` rule lets a client use the vault's agent without a prompt." WITH "In the last command's output, `allow` lets a client use the vault's agent without a prompt."
- REPLACE "The closest official Qubes bulletins concern similar split tools:" WITH "The closest Qubes bulletins cover similar split tools:"
- REPLACE "The proof index files it as Class A1 / Class A2." WITH "The proof index lists Class A1 / Class A2."
- REPLACE "On 12 December 2026 the page added the status of the newer reports." WITH "12 December 2026: Added the newer reports' status."
- REPLACE "A build and test matrix verified the revised commits, with no second Gemini pass or Fable review." WITH "A build and test matrix verified the revised commits without a second Gemini pass."

### Reader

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
