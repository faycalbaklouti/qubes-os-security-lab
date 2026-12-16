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
