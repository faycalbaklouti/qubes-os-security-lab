# Council DOCS-ADV-02-2-A2-25, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 25-LOW-qvm-template-u2f-and-defense-in-depth.md: openai/gpt-6.3-astra | 28 cuts applied, 0 not found | - | - | 54 s |
| reader 25-LOW-qvm-template-u2f-and-defense-in-depth.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 25-LOW-qvm-template-u2f-and-defense-in-depth.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-25/round-2/cut-25-LOW-qvm-template-u2f-and-defense-in-depth.md` (28 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The dom0 tool that installs templates checks each package against the key of whatever repository the update qube names, including repositories you turned off." WITH "`qvm-template` in dom0 checks each package against the key of the repository the update qube names, even if you disabled it."
- REPLACE "The U2F PIN commands need a policy that allows `ctap.ClientPin`, which is denied by default, and then they can only lock everyone out of the security key." WITH "U2F PIN commands require `ctap.ClientPin`, denied by default, and can only lock everyone out of the security key."
- DELETE "These bugs are worth fixing because several silently override user choices."
- REPLACE "LOW. Two items are MEDIUM in their narrow contexts: the U2F PIN commands and the backup chunk race." WITH "LOW, except for the U2F PIN commands and backup chunk race (MEDIUM in their narrow contexts)."
- REPLACE "The untrusted update qube tells dom0 which repository each package comes from, and dom0 checks that name only for its format. dom0 then verifies the package against that repository's key." WITH "dom0 checks only the format of the repository name supplied by the untrusted update qube, then verifies the package against that repository's key."
- DELETE "The bug can override `enabled = 0` or `--disablerepo` with upstream-signed testing or community templates and spoof the GUI repository label."
- REPLACE "A mocked unit test verified this, not a live install. The scripts are" WITH "Verified by mocked unit tests, not a live install:"
- REPLACE "The patch makes dom0 determine which repositories are enabled, honouring `enabled=`, `$releasever`/`${releasever}` and the options `--repoid`, `--enablerepo` and `--disablerepo`." WITH "The patch makes dom0 select enabled repositories using `enabled=`, `$releasever`/`${releasever}` and the three options above."
- DELETE "It is rated MEDIUM in its narrow context."
- REPLACE "A qube that may use the service can set an unknown PIN or change the global one. That locks all other qubes out of the key until a destructive factory reset." WITH "An allowed qube can set an unknown PIN or change the global PIN, locking all other qubes out until a destructive factory reset."
- REPLACE "So key `0x06` still reaches the client qube, and unknown CBOR keys from the untrusted `sys-usb` pass through unstripped." WITH "The client qube still receives key `0x06` and unknown CBOR keys from the untrusted `sys-usb`."
- REPLACE "The restore doesn't track which chunk names it has seen, and it deletes `<chunk>.enc` after decrypting it." WITH "Restore doesn't track previously seen chunk names and deletes `<chunk>.enc` after decryption."
- REPLACE "The `scrypt` authentication of the duplicate fails, and dom0 then deletes the verified chunk that is still waiting in the extraction queue, while `qfile-dom0-unpacker` is still running." WITH "When `scrypt` rejects the duplicate, dom0 deletes the verified chunk waiting in the extraction queue while `qfile-dom0-unpacker` is still running."
- REPLACE "The error marker goes to the tail of the queue, so the extractor works through the queued entries first." WITH "The extractor processes queued entries before the error marker at the tail."
- REPLACE "The review rated it MEDIUM race hardening, not at the QSB bar (`qsb_worthy: false`)." WITH "The review rated it MEDIUM race hardening (`qsb_worthy: false`)."
- DELETE "The earlier attribution is RETRACTED."
- DELETE "An independent review downgraded the third-pass report to LOW and folded it into that item."
- REPLACE "Setting the Whonix workstation or gateway feature by hand doesn't apply the tags and features. A standalone qube flagged that way stays without `@tag:anon-vm` until qubesd restarts." WITH "Manually setting the Whonix workstation or gateway feature skips tag and feature application, leaving a standalone qube without `@tag:anon-vm` until qubesd restarts."
- REPLACE "The control vchan ring is 4096 bytes, which was verified live through `gntdev` maps in dom0." WITH "Live `gntdev` maps in dom0 confirmed a 4096-byte control vchan ring."
- REPLACE "This only denies service. It fails closed, with no policy or firewall bypass." WITH "This denial of service fails closed, with no policy or firewall bypass."
- REPLACE "After the agent in a qube restarts, the daemon clears its table of pending policy calls without killing the policy handlers that still run." WITH "When a qube's agent restarts, the daemon clears pending policy calls without killing their handlers."
- REPLACE "With all 256 slots full, UBSan confirmed a one-element read past the table at index `256`." WITH "With all 256 slots full, UBSan confirmed a one-element overread at index `256`."
- REPLACE "It only reads into dom0's log `/var/log/qubes/qrexec.<vm>.log`, and nothing is disclosed to any qube." WITH "Only dom0's `/var/log/qubes/qrexec.<vm>.log` receives the data. No qube sees it."
- DELETE "The hardening has no effect."
- REPLACE "It is an availability and hardening issue for a local user in the same qube. Another qube can't reach it, and the default Qubes user already has passwordless `sudo`." WITH "This availability and hardening issue affects only local users in the same qube. The default Qubes user already has passwordless `sudo`."
- REPLACE "The Salt module `qvm.prefs` silently ignores the documented hyphenated `pci-strictreset` while it reports fake `changes` with `retcode=0`." WITH "`qvm.prefs` silently ignores the documented `pci-strictreset` but reports false `changes` with `retcode=0`."
- REPLACE "A separate check asked whether untrusted input from another qube could take over the instruction pointer (`RIP`) of a program, or reach hidden shell or delegate code execution. No tested case did, before or after the fix (`PC_CONTROLLED = 0`)." WITH "No tested input from another qube took control of the instruction pointer (`RIP`) or triggered hidden shell or delegate code execution, before or after the fix (`PC_CONTROLLED = 0`)."
- REPLACE "The findings come from the third review pass of this audit, which searched Qubes OS in 12 parallel reviews. The PIN-command and denied-PIN items were new in that pass." WITH "The third audit pass ran 12 parallel reviews and first identified the PIN-command and denied-PIN items."

### Reader

1. This advisory collects mostly low-severity Qubes OS bugs that fall outside the project's security threat model. The main finding is that a compromised update qube can override the user's choice of template repository, although the package must still carry a valid Qubes signature.

2. Users who select stable templates can receive signed testing or community templates instead. Users who explicitly allow U2F PIN management risk losing access to their security key. Backup restores can lose a verified chunk, although the final restore outcome is unknown. A long qrexec argument can leave the calling qube unreachable over qrexec until it restarts. The remaining findings affect particular configurations or individual components.

3. The linked `qvm-template` patches make dom0 enforce repository selection and reject disabled or unknown repositories. Other patches address individual findings. The advisory also corrects which qube loses qrexec and retracts the claim that an earlier patch fixed the backup race. That race remains unfixed.

4. Dom0 knows which repositories the user enabled and can enforce that choice independently of the update qube. Signature verification alone cannot distinguish a package from the selected channel from one signed by another trusted key.

5. I'd check whether the template fix also prevents the GUI from switching between two enabled repositories after displaying the first one. I'd also ask which fixes the control-flow check covers, since several findings have no fix, and whether the blanket threat-model conclusion is justified for the backup race given its unknown outcome.

6. I would have skimmed these sentences:

   - “An independent review downgraded this to LOW, as defence in depth.”
   - “The review rated it MEDIUM race hardening (`qsb_worthy: false`).”
   - “Rated LOW and outside the Qubes threat model.”
   - “On 18 December 2026 the qrexec item was corrected.”
   - “Models used: findings and most reviews by models the records don't name, review of the Whonix items by Kimi K3, patch repair and verification by Claude Opus 5.5, patch review by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.”

7. There is no “Testing and verification” section in the rendered text. I'd open one if it distinguished the live results from the harness tests and identified which fixes were tested before and after. That's particularly relevant to the template fix, which was tested with mocks rather than a live installation.
