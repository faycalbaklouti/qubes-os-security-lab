# Council RESUBMIT-V3-antievilmaid-PR-49-body, round 2 (prose, QubesOS/qubes-antievilmaid), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 22 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-antievilmaid-PR-49-body/round-2/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The AEM media's filesystem label becomes part of paths in the initramfs and in dom0" WITH "The initramfs and dom0 use the AEM filesystem label in paths"
- REPLACE "and media that someone has changed." WITH "and modified media."
- REPLACE "Apply the installer's existing `-s` check wherever a label becomes part of a path." WITH "Reuse the installer's `-s` check wherever labels enter paths."
- REPLACE "Seal must check the suffix cached at boot because previously installed media boot an older initramfs whose unseal lacks this check." WITH "Seal must check the cached suffix because older installations boot an initramfs that skips this check during unseal."
- REPLACE "A symlinked `aem/tpms` needs no check: `rm -rf` removes the link itself. `mkdir` then creates a directory on the stick." WITH "A symlinked `aem/tpms` needs no check. `rm -rf` removes the link and `mkdir` creates a directory on the stick."
- REPLACE "The signed stock anti-evil-maid-4.2.1 package and this branch's RPM went through the same steps. They ran in a throwaway Fedora 41 VM set up like a dom0 for AEM" WITH "Both the signed stock anti-evil-maid-4.2.1 package and this branch's RPM ran the same tests in a throwaway Fedora 41 VM configured like dom0 for AEM"
- REPLACE "Full logs are on the proof page: PROOF_URL" WITH "Full logs: PROOF_URL"

### Reader

1. AEM uses filesystem labels to build paths without consistently checking them. A specially labelled stick can make AEM write, move or mount things in the wrong place in dom0. A symlink on the stick can also redirect the deletion and replacement of `tpms`.

2. Users who enroll media prepared elsewhere or boot with modified AEM media can have files overwritten, `/var/lib/qubes` moved or `/usr/lib` hidden by a mount. The description classifies this as a bug because AEM assumes its media is trusted.

3. The patch shares the installer's existing label check across unseal, seal and the install rename. It also stops `synctpms()` from following a symlinked `aem` directory.

4. Reusing the existing check keeps the label rules consistent. Seal needs its own check because older initramfs images can still supply unchecked suffixes. The final `tpms` symlink needs no separate check because the existing removal step removes the link itself.

5. I'd check that existing valid labels still work, that seal rejects an invalid cached suffix from an older initramfs, and that a normal install, boot and reseal still succeed. I'd also check that refusing the sync leaves the symlink target untouched.

6. I would have skimmed these sentences:
   - “Drop the SC2102 suppression because CI's shellcheck 0.11.0 no longer reports it.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests in the VM, with no step checked by hand.”

7. Yes. The three trace headings cover the failure cases, but I'd open the testing section to see whether the normal boot and reseal paths worked and whether the older initramfs case was exercised.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-antievilmaid-PR-49-body/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes which media labels Anti Evil Maid accepts. It would reject labels that the installer couldn't have assigned.

2. Not stated. The title implies that AEM currently accepts such labels, but doesn't say what happens as a result or who is affected.

3. Rejects media labels that the installer couldn't have set.

4. Not stated.

5. What makes a label invalid? Could this reject legitimate media created by older installers? What happens when AEM rejects a label?

6. None. I read the entire title.

7. Yes. I'd look for evidence that invalid labels are rejected and existing valid media still work. No testing section was visible in the supplied text.
