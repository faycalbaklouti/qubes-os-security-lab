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
