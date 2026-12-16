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
