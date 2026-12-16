# Council FINDINGS-EXP-U45-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-fable-5-2

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 48 cuts applied, 0 not found | - | - | 73 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U45-A2/round-1/cut-docs-prose.patch` (48 cuts applied, 0 not found in the text).

### Cuts

- DELETE "This page is the qubes-ansible twin."
- REPLACE "The restore side, a paranoid restore that really creates a hidden qube with such a name, was shown for the Salt report on a Qubes OS 4.3.2 system with the same restore code. For this run the qube was planted with `qvm-create`." WITH "The Salt test showed a paranoid restore creating a hidden qube with that name on Qubes OS 4.3.2 with the same restore code. This test used `qvm-create`."
- REPLACE "The patch in the proof folder, tested in the live run and in the unit tests. A revised patch for submission is written but not yet run end to end." WITH "The patch in the proof folder passed live and unit tests. The revised patch for submission awaits end-to-end testing."
- REPLACE "Afterwards the run tried to read the play archive, the variables of the target and the vault password file from the planted qube, and found none of them. So theft of variables or secrets is not shown, only root in the target." WITH "The test found no play archive, target variables or vault password file on the planted qube. It showed root in the target but no theft of variables or secrets."
- REPLACE "Each line should be a `DispVM` created by qubes-ansible during a play, and there should be none while no play is running. A qube of class `AppVM` or any other class under such a name, or a `DispVM` that you didn't start, is the case this page is about." WITH "Expect only `DispVM` entries created by qubes-ansible during a play, and none between plays. Check any other class or a disposable you didn't start."
- REPLACE "The tag query was not run in the test. The prefix check above was." WITH "The test covered the prefix check but not the tag query."
- REPLACE "Run a play for the target with `-vvv` and read the lines the strategy prints for it. On the shipped version they are:" WITH "Run a play for the target with `-vvv`. The shipped strategy prints:"
- REPLACE "A revised version for submission keeps the random name and the cleanup and leaves the policy helper as it is. Its end-to-end run is pending, so it is not published here." WITH "The revision for submission keeps the random name and cleanup but drops the policy helper change. It awaits end-to-end testing and is unpublished."
- REPLACE "The playbook rewrites the file on every run, so apply the edit again after each run until the fixed collection is installed." WITH "Reapply the edit after each playbook run until you install the fix, since each run rewrites the file."
- REPLACE "From a client, run the documented import of a public key file:" WITH "Import a public key from a client:"
- REPLACE "In the proof the prompt shows the source qube, the operation and the single target in three screenshots." WITH "Three proof screenshots show the source qube, operation and sole target."
- REPLACE "The playbook writes the rule on every run, so a setup gets the fix the first time the playbook runs after the fixed collection is installed." WITH "The playbook rewrites the rule on every run, so the first run after installation applies the fix."
- DELETE "The pull request is open."
- REPLACE "The whole `tests/test.yml` of the collection passed on neither tree on the test machine, because qubes didn't start within the qrexec timeout in its split SSH part." WITH "The full `tests/test.yml` failed on both trees on the test machine because qubes hit the qrexec startup timeout during split SSH."
- REPLACE "The audit found two security issues in the Ansible tooling for Qubes OS." WITH "The audit found two security issues."
- REPLACE "It also found five functional bugs in the collection's playbooks and four hardening gaps in the qubes-ansible proxy strategy, none of them security issues." WITH "The audit also found five playbook bugs and four proxy strategy hardening gaps, all non-security findings."
- REPLACE "The non-security findings stay in this tracker: no user has reported them, and non-security findings of this audit aren't submitted." WITH "The non-security findings stay in this tracker because no user has reported them."
- REPLACE "The tests ran on a bare-metal Qubes OS 4.3.2 system and on a Qubes OS 4.3.2 system in a KVM virtual machine, with the shipped qubes-ansible 1.4.3 and the collection built from `main`." WITH "Tests ran on Qubes OS 4.3.2 on bare metal and under KVM, with the shipped qubes-ansible 1.4.3 and the collection built from `main`."
- REPLACE "A second run checked every claim against the source and the logs, repeated the split GPG policy evaluation on its own system, and corrected two claims." WITH "A second run checked every claim against the source and logs, repeated the split GPG policy evaluation independently and corrected two claims."
- REPLACE "Why the two security issues are rated as they are" WITH "Why these ratings"
- REPLACE "The verification dropped the secret-theft part of the claim of the first run: the run tried to read the play archive, the variables and the vault password file from the planted qube and found none of them." WITH "Verification dropped the original theft claim: the planted qube held none of the expected files for the play archive, variables or vault password."
- REPLACE "It didn't repeat the live runs: its end-to-end attempt at the name reuse failed on the lab's memory, and that attempt isn't used as evidence." WITH "It didn't repeat the live runs. The name reuse attempt ran out of memory and provides no evidence."
- DELETE "This page also records what the logs don't support."
- REPLACE "All 14 open issues with the `C: Ansible` label were read against qubes-ansible `main` and the live system. None was taken up." WITH "The audit checked all 14 open `C: Ansible` issues against qubes-ansible `main` and the live system. It took up none."
- REPLACE "no qrexec policy file written; the baseline evaluation had `u2f.*` and `ctap.*` denied and the runs created no file" WITH "baseline denied `u2f.*` and `ctap.*`; the runs wrote no qrexec policy file"
- REPLACE "The Ansible collection for Qubes OS has five functional bugs in its playbooks, none of them a security issue. The collection is `qubesos.setup`, `main` at `71aa2456`, built as `qubes-ansible-setup` 0.2.0-1." WITH "The five playbook bugs are functional, not security issues. Tests used `qubesos.setup` at `71aa2456` on `main`, built as `qubes-ansible-setup` 0.2.0-1."
- REPLACE "They are recorded here and not reported upstream, because no user has reported them and non-security findings of this audit stay in this tracker." WITH "These non-security findings stay in this tracker because no user has reported them."
- REPLACE "An earlier block in `logs/lab-finish.log`, section 2, probed with `qubes.GetDate`, which was refused before the test as well (rc 126 in every arm). It shows the error lines of the daemon but not the before and after, which is why the run was repeated with `qubes.GetRandomizedTime`." WITH "In `logs/lab-finish.log`, section 2, `qubes.GetDate` returned 126 even at baseline. It shows the daemon error but no change between runs, so the test used `qubes.GetRandomizedTime` instead."
- REPLACE "The module in the shipped qubes-ansible 1.4.3 has no such parameter. It was added on `main` later." WITH "The parameter is missing in qubes-ansible 1.4.3 and was added later on `main`."
- REPLACE "The playbook writes no qrexec policy, so it leaves nothing behind." WITH "The playbook leaves no qrexec policy behind."
- REPLACE "The whole playbook was also started with a standalone qube `st-client`, which the discovery added as its own template, but the log of that attempt (`logs/split-ssh/case4-standalone.log`) ends before the template play and records no result." WITH "The full playbook added the standalone qube `st-client` as its own template. Its log (`logs/split-ssh/case4-standalone.log`) ends before the template play, with no result."
- REPLACE "The content of the written file was not captured in the logs, so the exact text that lands in `rc.local.d` rests on the source." WITH "The logs omit the file contents, so the exact `rc.local.d` text rests on the source."
- REPLACE "This was in the tracker before, from an earlier audit of the same repository." WITH "An earlier audit already recorded this in the tracker."
- REPLACE "This folder keeps the run that found the issue described [one level up](../README.md)." WITH "This is the first run of the [split GPG test](../README.md)."
- REPLACE "It also holds the policy evaluation of a second, independent run, and the collection's own test playbooks on the patched template." WITH "The folder also includes an independent policy evaluation and the collection's tests on the patched template."
- REPLACE "The runs one level up came later, with the package built as it ships and with the prompt accepted and cancelled by hand." WITH "The later runs used the package built as shipped and tested both prompt choices by hand."
- DELETE "The runs one level up answer the prompt both ways."
- REPLACE "The proxy strategy of qubes-ansible does four things it shouldn't. None of them is a security issue under the Qubes OS threat model:" WITH "None of the four proxy strategy findings is a security issue under the Qubes OS threat model:"
- REPLACE "The same bare-metal run shows the file-vault value printed inside the management qube of `clean-target` (the `FILE_VAULT=` part of the line above), with `qubes_proxy_pass_vault_secret` unset." WITH "The bare-metal run printed `FILE_VAULT=` inside the management qube of `clean-target` with `qubes_proxy_pass_vault_secret` unset."
- REPLACE "Only the filter timing is a timing measurement. It ran on the bare-metal host, where KSM was off." WITH "The only timing test measured the filter on bare metal with KSM off."
- REPLACE "This was in the tracker before, from an earlier audit of the repository, and is only confirmed here." WITH "This confirms an earlier finding in the tracker."
- REPLACE "qubes-ansible runs each play through a management disposable that it finds by name. A qube that already carries that name, `disp-mgmt-<target>`, is used as it is, and a disposable is created only when nothing has the name." WITH "qubes-ansible uses any existing `disp-mgmt-<target>` qube for the play. It creates a management disposable only if the name is free."
- REPLACE "This folder holds the logs of that run, the unit tests and the patch that ran." WITH "This folder contains the logs, unit tests and tested patch."
- REPLACE "In arm 2 a second target with no planted qube, `clean-target`, ran the same play through a new disposable `disp-mgmt-clean-target-82a886c9` with rc 0, as the normal-use check." WITH "In arm 2, `clean-target` had no planted qube. The same play ran through `disp-mgmt-clean-target-82a886c9` with rc 0."
- REPLACE "So the run shows root in the target, and nothing about stolen variables or secrets." WITH "The run showed root in the target but no evidence of secret or variable theft."
- REPLACE "A later revision of this fix, written for submission upstream, keeps the random name and the cleanup order and drops the policy-helper change. It has not run end to end yet and is not in this folder." WITH "The upstream revision keeps the random name and cleanup order but drops the policy helper change. It awaits end-to-end testing and is not included here."
- REPLACE "The driver script that planted the qube and ran the arms is not published. It contains the planting steps, and the result is checkable without them." WITH "The unpublished driver contains the planting steps. The logs suffice to check the result."
- REPLACE "Neither the live run nor the unit tests exercise it. What this page says about it comes from the source." WITH "Only the source was checked, not the live or unit tests."

### Reader

1. This documents two security issues in the optional Qubes Ansible tools, five playbook bugs and four hardening gaps. It includes advisories, workarounds, test results and an account of which findings were reported upstream.

2. Administrators who restore an untrusted backup in paranoid mode and later run Ansible from dom0 can inadvertently grant a restored qube root access to an existing target qube. Users who configure a shared split GPG vault through the collection also allow any configured client to import public keys without approval. The latter changes signature verification results without establishing trust in the imported key.

3. The change adds documentation and supporting evidence. It describes two fixes: creating a fresh management disposable for every play and requiring approval for GPG key imports. The revised Ansible fix still awaits end-to-end testing. The GPG fix has an open pull request.

4. Creating a fresh disposable avoids trusting an existing qube solely because its name matches. Requiring approval for imports closes the gap left by the vault service, which doesn't ask before importing keys. The text doesn't explain why the revised Ansible fix drops the policy helper check.

5. I'd check four things before merging:

   - The findings table says both runs confirmed root access, but the corrections section says the second attempt ran out of memory and provided no evidence. Which result was independently reproduced?
   - Does the affected-user check find hidden restored qubes? The Ansible test used an ordinary app qube, whereas the Salt restore produced a hidden one.
   - Does the revised Ansible patch have evidence separate from the tested patch? The two differ in a security-relevant check.
   - The playbook summary says the broken `qsvc` line was written, but the detailed account says the file contents weren't captured. Can the summary distinguish the source-based conclusion from the observed result?

6. I would have skimmed these sentences:

   - “That mode is `qvm-backup-restore --paranoid-mode`.”
   - “This is the scheme of [qubes-mgmt-salt#50][pr50].”
   - “The playbook is `split_gpg` in the collection `qubesos.setup`.”
   - “The second has no such backstop.”
   - “The audit found two security issues.”
   - “It took up none.”
   - “Where the two runs differ, the second stands.”
   - “The [audit notes](../../docs/audits/exp-u45-2026-12-14.md) give the verdicts.”
   - “This is the first run of the [split GPG test](../README.md).”
   - “Nothing else in the logs was changed.”
   - “The logs suffice to check the result.”
   - “Written with AI assistance.”

   I also skimmed the repeated model attribution lists and boot identifiers.

7. Yes, particularly to distinguish the tested Ansible patch from the proposed revision and check what the second run independently established. There is no “Testing and verification” fold in the supplied text, so I'd open the linked proof pages instead.
