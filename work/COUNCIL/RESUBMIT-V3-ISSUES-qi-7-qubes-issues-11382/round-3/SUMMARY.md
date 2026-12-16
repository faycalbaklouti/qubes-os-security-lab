# Council RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: ai-gateway/gemini/gemini-4-neon | 4 cuts applied, 0 not found | - | - | 264 s |
| reader body.md: ai-gateway/gemini/gemini-4-neon | ok | 2 | not stated: 2, 3 | 97 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 3, so hold the item for the orchestrator with the reader's gaps.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382/round-3/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- DELETE ", outside the AEM directories"
- DELETE "The sealing service builds its mount and file paths from that suffix."
- DELETE "No workaround is needed beyond keeping the label the installer sets."
- DELETE "See `trace-stock.txt` for the stock boot."

### Reader

1. `anti-evil-maid-unseal` only checks that an AEM USB partition label begins with `aem` and saves the rest of the label for the sealing service without validating it. With a crafted ext4 label like `aem/../../../lib`, unsealing fails with no secret displayed, and after the disk is unlocked the sealing service mounts the USB stick over `/usr/lib` (via `/mnt/anti-evil-maid/aem/../../../lib`) and writes the freshness token to `/var/lib/secret.fre`. The report frames this as a non-security bug, points to `QubesOS/qubes-antievilmaid#49` for the fix, and notes that it was reproduced in a Fedora 41 VM with an emulated TPM 2.0 rather than on Qubes OS.

2. Today, when an AEM USB stick's ext4 partition has a path-traversal label starting with `aem` (such as `aem/../../../lib`), `anti-evil-maid-unseal` accepts it instead of rejecting it as a wrong label, fails to unseal (`Freshness token unsealing failed!`), and still passes the suffix to the sealing service; once the disk is unlocked, the sealing service mounts the stick at `/mnt/anti-evil-maid/aem/../../../lib` (over `/usr/lib`) and writes `/var/lib/secret.fre`. This affects Qubes OS R4.3 users running `anti-evil-maid` 4.2.1-1 (and upstream `main`) whose AEM USB stick label has been modified (requiring write access to the stick) and who proceed to unlock the disk despite AEM showing no secret. Whether any user hits this accidentally with a benign custom label, or what breaks in dom0 once `/usr/lib` is mounted over, is not stated.

3. This is an issue report rather than a PR, so the change is only summarized in one line: `QubesOS/qubes-antievilmaid#49` fixes the bug by checking the label in `seal`, `unseal`, and `install`. The validation rule, which label suffixes remain allowed, and how `seal` and `install` behave on an invalid label are not stated.

4. Not stated. The text does not explain why the fix checks the label in `seal`, `unseal`, and `install` rather than another design (such as avoiding path concatenation from the label or not saving the label before unsealing succeeds).

5. Since this is an issue report on `QubesOS/qubes-issues`, there is nothing to merge here directly; before merging `QubesOS/qubes-antievilmaid#49`, I would check:
   - What label formats AEM intentionally supports (for example, whether suffixed labels like `aem-something` are valid in multi-stick setups) so stricter validation does not break existing installations.
   - Every place `anti-evil-maid-seal` uses the saved label suffix, including how the same label results in both mounting over `/usr/lib` and writing `/var/lib/secret.fre`, and whether the stick stays mounted over `/usr/lib` or gets unmounted cleanly.
   - Whether `anti-evil-maid-unseal` should avoid saving the label suffix before unsealing succeeds, and whether `seal` validates the suffix independently as defense in depth.
   - Whether the "bug, not a security issue" framing actually matches the AEM threat model, rather than taking the reporter's assessment at face value when a tampered stick can mount over `/usr/lib` in dom0.
   - Real Qubes OS R4.3 testing, because this was only tested in a Fedora 41 VM with an emulated TPM 2.0 (no Qubes OS, Xen, DRTM, or hardware TPM) and nobody checked the report or test by hand.

6. - `On a test system, install AEM on a USB stick with the default label \`aem\`.` (skimmed as standard AEM setup on the way to the `e2label` step)
   - `Boot once in AEM mode to seal the secrets.` and `Remove the stick when AEM asks.` (same: routine AEM setup)
   - `Xen, a DRTM launch and a hardware TPM were not tested.` (redundant once the brief summary already said it was reproduced in a Fedora 41 VM with an emulated TPM 2.0 without booting Qubes OS)
   - `The scripts, per-boot logs and full serial consoles are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/188922135a5ae3c132b8f35b8982ab7b86999a52/proofs/QubesOS__qubes-antievilmaid__49/README.md).` (skimmed; for an obvious shell path-traversal bug with direct code links, I would check the upstream code and PR #49 instead of external scripts and logs)

7. There is no "Testing and verification" section in this text; the only collapsed section is `Decisive lines from the stock boot (host name replaced by vm)`. I probably would not open it on a first pass, because reading the linked lines in `anti-evil-maid-unseal` and the sealing service is faster and more direct than inspecting boot log excerpts from a non-Qubes Fedora 41 VM. The only reason I might expand it is to see how the sealing service behaved after mounting over `/usr/lib` and how `/var/lib/secret.fre` ended up written, since the visible text does not explain that part.
