# Council RESUBMIT-V3-antievilmaid-PR-49-body, round 1 (prose, QubesOS/qubes-antievilmaid), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 39 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 29 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-antievilmaid-PR-49-body/round-1/cut-body.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When I boot with a stick labelled `aem/../../../lib`, the seal service writes" WITH "At boot, a stick labelled `aem/../../../lib` makes seal write"
- REPLACE "Seal also follows a symlinked `aem` directory on the stick, so it deletes and rewrites the `tpms` directory at the symlink's target." WITH "Seal also follows a symlinked `aem` on the stick and deletes and rewrites `tpms` at the target."
- REPLACE "AEM doesn't protect against whoever changes the AEM media, so I filed this as a bug and not as a security issue." WITH "This is a bug rather than a security issue because AEM doesn't protect against someone changing its media."
- REPLACE "This PR applies one label rule wherever the label becomes a path. It is the rule the installer already enforces for `-s`." WITH "Apply the installer's existing `-s` check wherever a label becomes part of a path."
- REPLACE "The first commit moves that check into anti-evil-maid-lib as `validlabel()`, with no change in behaviour." WITH "Move the check into anti-evil-maid-lib as `validlabel()`."
- REPLACE "It also drops the SC2102 disable line, because shellcheck 0.11.0 (the version CI uses) no longer reports it." WITH "Drop the SC2102 suppression because CI's shellcheck 0.11.0 no longer reports it."
- REPLACE "The second commit makes unseal, seal and the install rename refuse any label that fails `validlabel()`." WITH "Unseal, seal and the install rename now reject labels that fail `validlabel()`."
- REPLACE "Seal needs its own check because it takes the label from the suffix cached at boot. Media installed earlier still boot their own older initramfs, and that unseal has no check." WITH "Seal must check the suffix cached at boot because previously installed media boot an older initramfs whose unseal lacks this check."
- REPLACE "The third commit makes `synctpms()` refuse to sync when `<mount>/aem` is a symlink." WITH "`synctpms()` now refuses to sync if `<mount>/aem` is a symlink."
- REPLACE "A symlinked `aem/tpms` needs no check, because `rm -rf` removes the link itself and `mkdir` then creates a directory on the stick." WITH "A symlinked `aem/tpms` needs no check: `rm -rf` removes the link itself. `mkdir` then creates a directory on the stick."
- REPLACE "I ran the same steps on the signed stock anti-evil-maid-4.2.1 package and on an RPM built from this branch." WITH "I tested the signed stock anti-evil-maid-4.2.1 package and this branch's RPM with the same steps."
- REPLACE "Each failure above happened with stock and was refused with the branch, and CI's shellcheck commands pass on each commit." WITH "Stock reproduced all three failures. The branch refused all three. CI's shellcheck commands pass on each commit."
- REPLACE "Normal use behaved the same with both: `install -s 'a/b'` still prints usage, relabelling from aem.b to aem.c still moves the secrets, and a normal boot shows the secret and reseals." WITH "On both builds, `install -s 'a/b'` prints usage, relabelling from aem.b to aem.c moves the secrets, and a normal boot shows the secret and reseals."

### Reader

1. AEM uses filesystem labels from removable media to build paths in dom0 and the initramfs. Unexpected labels or a symlink on the stick can make AEM mount, move or overwrite files outside its own directories.

2. Users who enroll media prepared elsewhere or use media that someone has modified are affected. Installation can move `/var/lib/qubes`, boot can mount the stick over `/usr/lib`, and sealing can delete and rewrite `tpms` in an unintended directory.

3. The patch shares the installer's existing label check across install, seal and unseal. It also refuses to sync TPM data through a symlinked `aem` directory.

4. Reusing the existing check keeps the label rules consistent. Seal needs its own check because previously installed media may still boot an older initramfs. The `tpms` symlink itself needs no special handling because the existing removal step deletes the link without following it.

5. I'd check whether previously valid labels still work, whether rejection happens before any filesystem changes, and whether an older initramfs works with the updated seal script. I'd also check that normal installation, sealing and unsealing still succeed.

6. I would have skimmed these sentences:
   - “Drop the SC2102 suppression because CI's shellcheck 0.11.0 no longer reports it.”
   - “`mkdir` then creates a directory on the stick.”
   - “Written with AI assistance: AI models found the bug; Claude Opus 5.5 rewrote the patch and this text and ran the tests in the VM, and no step was checked by hand.”

7. Yes. The examples involve potentially destructive operations in dom0. I'd want to see which paths were exercised during a real boot, whether the unintended changes were prevented, and whether ordinary AEM use still works.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-antievilmaid-PR-49-body/round-1/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "could not have set" WITH "couldn't have set"

### Reader

1. This concerns which media labels Anti Evil Maid accepts. It proposes rejecting labels that the installer could never have assigned.

2. Not stated. The title implies that AEM currently accepts such labels, but gives no consequence or affected user.

3. Rejects AEM media labels that the installer couldn't have set.

4. Not stated.

5. What happens when AEM encounters such a label today? I'd check that the validation matches the installer's rules and still accepts media created by older supported installers.

6. None.

7. Yes. I'd want to see an example of a rejected label and confirmation that existing valid media still work. The supplied text contains only the title.
