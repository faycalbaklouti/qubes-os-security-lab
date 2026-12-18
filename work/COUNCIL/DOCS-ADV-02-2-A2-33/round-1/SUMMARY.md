# Council DOCS-ADV-02-2-A2-33, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md: openai/gpt-6.3-astra | 30 cuts applied, 0 not found | - | - | 51 s |
| reader 33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-33/round-1/cut-33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md` (30 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The page also covers smaller bugs in the PDF converter, the image converter and Video Companion."
- REPLACE "A compromised client qube that policy lets use the agent can get signatures from the keys in the vault without the limits the user set. Those limits are confirmation for each use, a host restriction or a lifetime." WITH "A compromised client qube allowed to use the agent can sign with vault keys without the required confirmation, host restriction or lifetime limit."
- REPLACE "The page is in this folder because split-ssh is opt-in and not installed by default." WITH "This page is here because split-ssh is opt-in."
- REPLACE "The open agent protocol lets one client deny authentication to the others or inject a key, and it was shown with real OpenSSH in a harness, not on a live Qubes system." WITH "The shared-agent attacks were demonstrated with real OpenSSH in a harness, not on a live Qubes system."
- REPLACE "The converter bugs are defence in depth and correctness: a compromised PDF disposable already holds the PDF's password and plaintext." WITH "The converter bugs concern defence in depth and correctness."
- REPLACE "The Video Companion bugs let a broken or compromised webcam qube make dom0's webcam list fail, a denial of service only." WITH "A broken or compromised webcam qube can only disrupt dom0's webcam listing."
- REPLACE "Tag of this audit" WITH "Tags"
- REPLACE "OpenSSH 9.9 and later check PKCS#11 symbols before keeping a `dlopen` handle, so running an arbitrary non-PKCS#11 library is **not** claimed on OpenSSH 9.9 and later." WITH "OpenSSH 9.9 and later check PKCS#11 symbols before keeping a `dlopen` handle, so arbitrary non-PKCS#11 library execution is **not** claimed on those versions."
- REPLACE "The message filter alone already blocks smartcard requests from client qubes, so users who load hardware PKCS#11 keys inside the vault should omit `-P ""` from `start-agent`." WITH "The filter alone blocks client smartcard requests. If you load PKCS#11 hardware keys in the vault, omit `-P ""` from `start-agent`."
- REPLACE "Instead of failing, the script loads the key without its options, at every service start, including vault boot when the service starts automatically." WITH "The script loads the key without its options at every service start, including automatic starts at vault boot."
- REPLACE "After DemiMarie asked on 14 December 2026 to treat an unreadable option file as an error, the revision of 16 December stops the script before it loads such a key." WITH "At DemiMarie's request on 14 December 2026, the 16 December revision stops the script before loading a key with an unreadable option file."
- REPLACE "A hostile review confirmed that a compromised PDF disposable already holds the PDF's password and plaintext." WITH "A compromised PDF disposable already holds the PDF's password and plaintext."
- REPLACE "Three more bugs were found and posted on 12 December 2026 after end-to-end runs with the shipped and patched packages:" WITH "Three more bugs were reported on 12 December 2026 after end-to-end tests of the shipped and patched packages:"
- REPLACE "This was reproduced live, and only the title field was tested." WITH "Reproduced live; only the title field was tested."
- REPLACE "The dom0 extension of the opt-in `qubes-video-companion` raises exceptions on malformed webcam entries in QubesDB, and its auto-attach fails because of a misspelled method name." WITH "The opt-in `qubes-video-companion` dom0 extension raises exceptions on malformed QubesDB webcam entries. A method name typo breaks auto-attach."
- REPLACE "Files, functions and exact mechanisms of each finding" WITH "Files, functions and mechanisms"
- REPLACE "A draft cumulative raw-RGB cap was dropped after a hostile review showed that it aborted legitimate A4 PDFs of more than 411 pages." WITH "A proposed cumulative raw-RGB cap was dropped because it rejected valid A4 PDFs over 411 pages."
- REPLACE "A third finding, `IMG-03`, was refuted, because upstream `test_21` intentionally tests `png:path` output specifiers from trusted callers." WITH "`IMG-03` was refuted: upstream `test_21` explicitly allows `png:path` output specifiers from trusted callers."
- REPLACE "For split-ssh, until it is patched, use `ask`, not `allow`, for `qubes.SshAgent` in `/etc/qubes/policy.d/`." WITH "Until split-ssh is patched, use `ask` instead of `allow` for `qubes.SshAgent` in `/etc/qubes/policy.d/`."
- REPLACE "Give untrusted client security domains their own SSH vault qubes, so that one client can't lock or clear keys that another needs." WITH "Give each untrusted security domain its own SSH vault so clients can't lock or clear another domain's keys."
- REPLACE "A `./` doesn't help for names that contain `:`, because the converter splits on the first colon anywhere in the name. Rename such a file before you convert it." WITH "Rename files containing `:` before conversion. The converter splits on the first colon even with a `./` prefix."
- REPLACE "All 5 patch series passed deterministic suites that fail before the fix and pass after it, a first hostile patch review and a rebuild check in round 2" WITH "All 5 patch series passed deterministic tests that failed before the fix, a first hostile review and a second-round rebuild check"
- DELETE "The split-ssh filter was tested with real OpenSSH in a harness, not on a live Qubes system."
- REPLACE "A separate check asked whether untrusted input from another qube could take over the instruction pointer (`RIP`) of these programs, or reach hidden shell or delegate code execution. No tested case did, before or after the fix (`PC_CONTROLLED = 0`)." WITH "No tested input from another qube took control of the instruction pointer (`RIP`) or triggered hidden shell or delegate code execution before or after the fix (`PC_CONTROLLED = 0`)."
- REPLACE "What the check covered, the proof files and the command to re-run it" WITH "Scope, proof files and reproduction command"
- REPLACE "To re-run it from a clone of this repository:" WITH "To reproduce from a clone:"
- REPLACE "On 12 December 2026 the page got the status of the newer findings, which were posted after end-to-end runs." WITH "On 12 December 2026 the page added the status of the newer reports."
- REPLACE "On 18 December 2026 the image converter workaround was corrected. It said to prefix `./` for names that contain `:`, but the converter splits on the first colon anywhere in the name, so `./` only helps for names that start with `-` or `+`." WITH "Correction, 18 December 2026: `./` helps with leading `-` or `+`, not with `:` as previously stated. The image converter splits on the first colon anywhere in the name."
- REPLACE "On 18 December 2026 the Video Companion item was corrected. It said that the live impact on `qubesd` was not tested. The run of 16 December 2026 on Qubes OS 4.3.2 showed the listing failure live. The prefix-matched `port_id` lookup was still tested only in unit tests." WITH "Correction, 18 December 2026: contrary to the earlier note, the 16 December run on Qubes OS 4.3.2 showed the `qubesd` listing failure live. Only unit tests covered the prefix-matched `port_id` lookup."
- REPLACE "Finding IDs and the hostile reviews (links)" WITH "Finding IDs and hostile reviews"

### Reader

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
