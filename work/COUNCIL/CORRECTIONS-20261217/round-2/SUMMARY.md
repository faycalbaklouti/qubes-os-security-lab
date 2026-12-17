# Council CORRECTIONS-20261217, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 48 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/CORRECTIONS-20261217/round-2/cut-docs.patch` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Its fix is the open pull request [Whonix/onion-grater#16](https://github.com/Whonix/onion-grater/pull/16). Unlike the patch above, that fix has no profile option." WITH "Open pull request [Whonix/onion-grater#16](https://github.com/Whonix/onion-grater/pull/16) fixes it without the profile option in the patch above."
- REPLACE "An earlier prototype also stopped the leak but isn't proposed, because its storage driver also stops retrying requests when it runs short of resources." WITH "An earlier prototype also stopped the leak but isn't proposed because it drops retries on resource shortages."
- REPLACE "Reject a read or write whose blocks need more bytes at the current sector size than its data buffer has, next to the existing extent check." WITH "Next to the existing extent check, reject reads or writes that exceed their data buffer at the current sector size."
- REPLACE "In the ranges it checks, the scan found only bytes the test had written." WITH "The scanned ranges contained only bytes the test had written."
- REPLACE "The test build would still take a new sector size on a reconnect, for example after suspend and resume." WITH "The test build would still accept a new sector size on reconnect, such as after suspend and resume."
- REPLACE "The earlier prototype isn't proposed as a fix, because its storage driver also turns resource shortages into failed requests instead of returning them to Windows for a retry." WITH "The earlier prototype isn't proposed because it fails requests on resource shortages instead of returning them to Windows for retry."
- REPLACE "The pull request is tagged `sec:low`, the Salt twin `sec:mid`." WITH "The pull request is `sec:low`, the Salt twin `sec:mid`."
- REPLACE "Two live runs on bare-metal Qubes OS 4.3.2, plus unit tests of each patch." WITH "Two live runs on bare-metal Qubes OS 4.3.2."
- REPLACE "The first patch passed the first run and its unit tests. The revised patch, submitted as [qubes-ansible#60][pr60], passed the second run and its unit tests." WITH "Each patch passed its live run and unit tests."
- REPLACE "In the first live run, the planted app qube carried its own `qubes.AnsibleVM` service in its private volume. That service ran when the play started and wrote a file in the target as `uid=0(root)`." WITH "In the first live run, the planted app qube's own `qubes.AnsibleVM` service ran from its private volume when the play started and wrote a file in the target as `uid=0(root)`."
- REPLACE "It also ran `id -u` in the target through the root shell service and got `0`." WITH "Through the root shell service, `id -u` returned `0` in the target."
- REPLACE "No run used an Ansible Vault password file." WITH "Neither run used an Ansible Vault password file."
- REPLACE "Any other class under such a name, or a disposable you didn't start, is the case this page is about." WITH "Look for any other class under these names or a disposable you didn't start."
- REPLACE "qubesd refuses a taken name, so a play for a target whose random name is already in use fails instead of running in the other qube, the scheme of [qubes-mgmt-salt#50][pr50]." WITH "qubesd rejects duplicate names, so a collision fails the play instead of running it in the other qube, as in [qubes-mgmt-salt#50][pr50]."
- REPLACE "On the dom0 path, the helper only sees the disposable the plugin just created, so the extra check guards nothing." WITH "The extra check is redundant in dom0 because the helper sees only the disposable the plugin just created."
- REPLACE "Rejecting restored names that start with `disp-mgmt-` in backup restore would cover both stacks, a decision for the maintainers on [qubes-issues#11412][i11412]." WITH "Rejecting names starting with `disp-mgmt-` during restore would cover both stacks, a decision for the maintainers on [qubes-issues#11412][i11412]."

### Reader

1. This updates three security advisories with upstream reports and new test results. It explains which Whonix findings the upstream fix covers, how the Windows storage driver reference change performed, and what a real backup restore demonstrated for qubes-ansible.

2. The existing advisories give readers outdated information about which problems have been reported and which fixes have been tested. The affected users are those enabling certain optional Whonix profiles, Windows qube users running the Xen PV storage driver, and qubes-ansible users who restore untrusted backups in paranoid mode and later run plays from dom0.

3. It adds upstream links, distinguishes the tested Windows driver change from the untested reconnect proposal, and documents the second qubes-ansible live test. It also corrects the Ansible priority and distinguishes the original patch from the submitted revision.

4. The separate accounts of each test let readers distinguish what was demonstrated from what was proposed. They also explain why the Windows prototype was rejected and why the revised Ansible patch drops the extra policy check.

5. I would check that the linked proofs support the new claims and that the upstream reports match the descriptions. Why does advisory 87 retain `MEDIUM` in its filename when the PR is `sec:low`? I would also check whether the Windows report proposes exactly the three tested changes or the stronger lifetime restriction, since the opening sentence of the Fix section suggests the former.

6. I would have skimmed these sentences:

   - “The Salt stack has the same flaw, reported as [qubes-issues#11412][i11412] with the fix [qubes-mgmt-salt#50][pr50].”
   - “The [Salt test][saltproof] showed a paranoid restore creating a hidden qube with that name on Qubes OS 4.3.2 with the same restore code.”
   - “In both runs the planted qube was an `AppVM` based on the test template.”
   - “Models used: finding and prototype fixes by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, reference change and its test runs by Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5.”
   - “Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, first patch by Claude Opus 5.5 with Gemini 4 Neon and Gemini 4 Carbon, revised patch and its live run by Claude Opus 5.5, text by Claude Fable 5.2, updated by Claude Opus 5.5.”

7. There is no visible “Testing and verification” section to open. I would open the linked Windows and Ansible proof pages because the new live results are the main reason to merge these corrections.
