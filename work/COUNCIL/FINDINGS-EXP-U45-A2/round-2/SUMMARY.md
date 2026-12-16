# Council FINDINGS-EXP-U45-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-fable-5-2

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 56 cuts applied, 0 not found | - | - | 76 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U45-A2/round-2/cut-docs-prose.patch` (56 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The management disposable is the qube that holds the play, the target's merged variables and, when a play uses them, the Ansible Vault password files, and that runs commands in the target as root." WITH "The management disposable holds the play, the target's merged variables and any Ansible Vault password files the play uses. It runs commands in the target as root."
- REPLACE "The strategy plugin looks that name up and creates a disposable only when nothing has the name." WITH "The strategy plugin creates a disposable only if the name is free."
- REPLACE "It showed root in the target but no theft of variables or secrets." WITH "Root access was confirmed, but theft of variables or secrets wasn't."
- REPLACE "A restored qube carries `created-by-disp-backup-restore`, the tag of the disposable that did the restore, not the tag of your management qube, so by the source that path isn't affected. It wasn't tested." WITH "A restored qube carries `created-by-disp-backup-restore` instead of the management qube's tag. The source indicates this path is unaffected; it wasn't tested."
- REPLACE "With a fixed name those rules apply to any qube planted under it, which widens this finding a little." WITH "Any qube planted under that fixed name inherits the rules."
- REPLACE "Any other class under such a name, or a disposable you didn't start, is the case this page is about." WITH "Check any other class or disposable you didn't start."
- REPLACE "By the source of `qvm-ls`, hidden qubes (the `internal` feature, which a paranoid restore sets) are listed as well. The test didn't use a hidden qube." WITH "The `qvm-ls` source also lists hidden qubes (`internal`, set by paranoid restore). The test used a visible qube."
- REPLACE "Anything other than `None` in that line means an existing qube ran your play." WITH "Any other value means an existing qube ran your play."
- DELETE "The live result above is for the tested patch only."
- REPLACE "A general fix in backup restore, refusing restored names with the `disp-mgmt-` prefix, would cover both stacks and is a decision for the maintainers on [qubes-issues#11412][i11412]." WITH "Rejecting restored names starting with `disp-mgmt-` would cover both stacks. The maintainers can decide on [qubes-issues#11412][i11412]."
- DELETE "That was shown in the bare-metal run."
- REPLACE "The first rule is what the split GPG documentation recommends: the vault's own service still asks the user before it signs or decrypts." WITH "The split GPG documentation recommends the first rule because the vault asks before signing or decrypting."
- REPLACE "The split GPG documentation lists key import as a way for a client to attack the vault and describes a policy that asks." WITH "The documentation identifies key import as an attack path and describes a policy that prompts."
- REPLACE "With the fix, `work` still lists keys, signs and verifies through the vault, and `qubes.Gpg` still runs without a dom0 prompt." WITH "With the fix, `work` lists keys, signs and verifies through the vault without a dom0 prompt for `qubes.Gpg`."
- REPLACE "A line that ends in `allow target=<vault>` is the published rule. With the fix the line ends in `ask target=<vault>`." WITH "The published rule ends in `allow target=<vault>`; the fix uses `ask target=<vault>`."
- REPLACE "Reapply the edit after each playbook run until you install the fix, since each run rewrites the file." WITH "Until you install the fix, reapply the edit after each run because the playbook rewrites the file."
- REPLACE "The playbook rewrites the rule on every run, so the first run after installation applies the fix." WITH "The first playbook run after installation applies the fix."
- DELETE "The audit found two security issues."
- REPLACE "The audit also found five playbook bugs and four proxy strategy hardening gaps, all non-security findings." WITH "Five playbook bugs and four proxy strategy hardening gaps were non-security findings."
- REPLACE "The qubes-ansible fix is written and its submission is pending." WITH "The qubes-ansible fix awaits submission."
- REPLACE "A second run checked every claim against the source and logs, repeated the split GPG policy evaluation independently and corrected two claims." WITH "An independent check corrected two claims."
- REPLACE "confirmed by both runs for root in the target; the claim that the planted qube also obtained the target's variables and vault secrets was dropped, as the logs show no such file" WITH "both runs confirmed root in the target; the logs showed no files containing variables or vault secrets, so the theft claim was dropped"
- REPLACE "confirmed by both runs, with the framing corrected: Qubes OS 4.3 ships no rule for the import service, so the default is denial, not a prompt" WITH "both runs confirmed it; Qubes OS 4.3 ships no import rule, so the default is denial, not a prompt"
- DELETE "Verification dropped the original theft claim: the planted qube held none of the expected files for the play archive, variables or vault password."
- REPLACE "The second run read the source of both repositories at the audited commits and the first run's logs, and evaluated the split GPG policy on its own Qubes OS 4.3.2 system." WITH "The second run checked both audited commits and the first run's logs, then evaluated the split GPG policy on a separate Qubes OS 4.3.2 system."
- REPLACE "The audit checked all 14 open `C: Ansible` issues against qubes-ansible `main` and the live system, and took up none: each is fixed on 4.3.2 or `main`, has an open pull request, is a feature or design request, or is a non-security bug that no user reported as a practical problem." WITH "The audit checked all 14 open `C: Ansible` issues against qubes-ansible `main` and the live system. None needed new work from this audit."
- REPLACE "The Ansible collection for Qubes OS has five functional bugs in its playbooks, none of them a security issue." WITH "The collection has five functional playbook bugs, none a security issue."
- REPLACE "The policy daemon's log in the same file shows the cause:" WITH "The same log shows why:"
- REPLACE "Each playbook writes one file per vault named in the current run and never touches the files of other vaults." WITH "Each playbook updates only the files for vaults named in the current run, one per vault."
- REPLACE "the move playbook completed with rc 0, both files were present, and `work` asked the vault for its key list and got the keys of `vault-gpg-a`:" WITH "the move returned rc 0, both files remained, and `work` listed the keys of `vault-gpg-a`:"
- REPLACE "For split SSH the same design applies, but the move playbook didn't complete in the virtual machine: the first attempt lost both clients as unreachable, and the second failed in the dom0 package step because the update qube couldn't reach the repository" WITH "Split SSH uses the same design, but neither move completed in the virtual machine. Both clients were unreachable on the first attempt. On the second, the dom0 package step failed because the update qube couldn't reach the repository"
- REPLACE "so the split SSH half rests on the source and on that observation, not on a completed move." WITH "so only the source and the failed move support this finding."
- REPLACE "The package only requires `qubes-ansible` without a version, so the playbook installs and fails in its second play." WITH "The package requires no minimum `qubes-ansible` version, so installation succeeds but the second play fails."
- REPLACE "The same with the patched collection (`logs/u2f/baremetal-patched-collection.log`), since the missing parameter is in qubes-ansible, not in the collection." WITH "The patched collection failed the same way (`logs/u2f/baremetal-patched-collection.log`)."
- REPLACE "The full playbook added the standalone qube `st-client` as its own template. Its log (`logs/split-ssh/case4-standalone.log`) ends before the template play, with no result." WITH "The full playbook added `st-client` as its own template, but its log ends before the template play (`logs/split-ssh/case4-standalone.log`)."
- REPLACE "A later qsvc run in the virtual machine, and the one on bare metal, failed in the template with" WITH "Later qsvc runs in the virtual machine and on bare metal failed in the template with"
- REPLACE "The `*-matrix.txt` files come from a policy-evaluation helper. It asks the qrexec parser, for each service and each pair of qubes, what the installed policy decides, and prints only the pairs that aren't denied." WITH "The `*-matrix.txt` files list only the qube pairs the qrexec parser didn't deny when the helper checked each service and pair against the installed policy."
- REPLACE "This was the first run of the issue described [one level up](../README.md). The later runs there used the package built as shipped and tested both prompt choices by hand." WITH "The [later runs](../README.md) used the package built as shipped and tested both prompt choices by hand."
- REPLACE "The decisive lines of the session log, [`logs/baremetal-session.log`](../../QubesOS__qubes-ansible__unique-mgmt-dispvm/logs/baremetal-session.log) in the qubes-ansible proof folder:" WITH "From the [session log](../../QubesOS__qubes-ansible__unique-mgmt-dispvm/logs/baremetal-session.log):"
- REPLACE "gpg printed its warning in arm 1 as it does for any key without a trust path:" WITH "In arm 1, gpg warned that the key lacked a trust path:"
- REPLACE "The third row is why the fix uses `ask target=<vault>` and not `default_target`: with `@default` as the target, the parser has no list of qubes to offer, so `ask` needs `target=`." WITH "With `@default`, `default_target` gives the parser no qubes to offer. The fix therefore uses `ask target=<vault>`."
- REPLACE "The import in arm 2 ran without a display attached to the prompt, so nobody could answer it. The command timed out after the policy daemon asked (rc 124)." WITH "In arm 2, the prompt had no display, so the import timed out unanswered (rc 124)."
- REPLACE "The proxy strategy of qubes-ansible has four hardening gaps, none of them a security issue under the Qubes OS threat model:" WITH "None of the four hardening gaps is a security issue under the Qubes OS threat model:"
- REPLACE "The value comes from dom0's own inventory or from a task that ran in dom0, so what evaluates is what the administrator wrote, inside the qube that already manages the target." WITH "The management qube evaluates administrator-supplied values from dom0's inventory or a task run in dom0."
- REPLACE "The version in `patch/` passes the plain string to the emitter and ran in the virtual machine." WITH "The patch in `patch/` passed a plain string to the emitter in the virtual machine."
- REPLACE "Timing on the bare-metal system, where KSM was off, with the function called directly on buffers of the given sizes" WITH "Direct calls on bare metal with KSM off"
- REPLACE "The strategy adds seven allow rules for the management qube to `/run/qubes/policy.d/30-qubes-ansible.policy` and removes them in a `finally` block. A SIGKILL of `ansible-playbook` skips the block." WITH "The strategy adds seven allow rules for the management qube to `/run/qubes/policy.d/30-qubes-ansible.policy`. SIGKILL skips the `finally` block that removes them."
- REPLACE "A graceful case, the target running `poweroff -f` in the middle of a task, ran the `finally` block:" WITH "When the target ran `poweroff -f` mid-task, the `finally` block ran:"
- DELETE ", which is empty"
- REPLACE "qubes-ansible uses any existing `disp-mgmt-<target>` qube for the play. It creates a management disposable only if the name is free." WITH "qubes-ansible creates a management disposable only if `disp-mgmt-<target>` is free. Otherwise it uses the existing qube."
- DELETE "This folder contains the logs, unit tests and tested patch."
- REPLACE "In arm 2, `clean-target` had no planted qube. The same play ran through `disp-mgmt-clean-target-82a886c9` with rc 0, as the normal-use check." WITH "In arm 2, the same play passed on `clean-target` without a planted qube (`disp-mgmt-clean-target-82a886c9`, rc 0)."
- REPLACE "The run also tried to read four files that the planted qube was meant to collect (the play archive listing, the target's variables and the vault password file). All four were missing" WITH "All four expected files were missing: the play archive listing, the target's variables and the vault password file"
- REPLACE "It was created in dom0 with `qvm-create` for this run, so the attacker's step is stood in for." WITH "The test used `qvm-create` in dom0 to stand in for the attacker's step."
- REPLACE "`tests/test_proxy_dispvm_units.py` holds four unit tests for these rules. `tests/pytest-before-after-reverted.log` has the runs." WITH "The four tests in `tests/test_proxy_dispvm_units.py` ran as recorded in `tests/pytest-before-after-reverted.log`."
- REPLACE "Only the source was checked, not the live or unit tests." WITH "Checked in source only."

### Reader

1. This documents an audit of qubes-ansible and the `qubesos.setup` collection on Qubes OS 4.3.2. It reports two security issues, five playbook bugs and four hardening gaps, with separate advisories and test records for the security issues.

2. Users who restore an untrusted backup in paranoid mode and later run Ansible from dom0 can give a restored qube root access to an existing target qube. Users who configure a shared split GPG vault with the collection let one compromised client silently add public keys that other clients use for verification. GPG still warns that those keys aren't certified.

3. The change adds documentation, evidence and workarounds. The proposed Ansible fix creates a fresh management disposable for each play. The split GPG fix asks for approval before importing a key. The revised Ansible fix still needs end-to-end testing.

4. Creating a fresh disposable avoids trusting an existing qube solely because its name matches. Asking before importing a key preserves legitimate imports without changing ordinary signing and verification. The text also explains why `ask default_target=<vault>` failed and why the fix uses `ask target=<vault>` instead.

5. I'd ask for four clarifications before merging:

   - The audit table says “both runs confirmed root in the target,” but the corrections section says the second attempt ran out of memory. Which two runs does the table mean?
   - The advisory says dom0 grants the planted qube access, but the results table says the policy helper was “not called” on both affected runs. Does that column refer only to a separate direct test of the helper?
   - Can the workaround reliably identify hidden restored qubes? The advisory says the tag query wasn't tested. I'd also make clear that running a play to verify the result is safe only after checking for and removing conflicting qubes.
   - Does the split GPG advisory require two clients for the silent import itself, or only for the demonstrated effect on another client? The current “Am I affected?” section conflates those conditions.

6. I would have skimmed these sentences, mostly because the tables or preceding paragraphs already conveyed the point:

   - “The maintainers can decide on [qubes-issues#11412][i11412].”
   - “Three proof screenshots show the source qube, operation and sole target.”
   - “An independent check corrected two claims.”
   - “Where the two runs differ, the second stands.”
   - “The log headers record the boot ID of dom0, `7d2bc330-4258-4091-b649-89b69d795e9c`.”
   - “The log header records the boot ID of dom0, `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`.”
   - “KSM, which can change timing and memory measurements, was off, and this run makes none.”
   - “Those runs show nothing about this bug.”
   - “This confirms an earlier finding in the tracker.”
   - “Written with AI assistance.” (Repeated on every page.)

7. There is no collapsed “Testing and verification” section in the supplied text. I would open the linked proofs, particularly the Ansible one, to reconcile the contradictory run descriptions and distinguish the tested patch from the revision intended for submission.
