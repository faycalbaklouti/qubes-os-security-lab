Form of the text (an edit of our own open issue on QubesOS/qubes-issues, filed with the Minor bug report (Markdown template); kind and priority bug:low):
- Exactly these six headings, in this order, and no others: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information.
- Expected and Actual are one line each (Actual may add the decisive lines in a code block).
- Additional information points (workaround, cause permalink, fix PR, proof link, the one limitation); it doesn't narrate. One <details><summary>...</summary> fold at its end with the decisive observed lines given below, verbatim. Full logs stay on the proof page.
- No model names in the body. No @mentions. No lab or host names.
- This is a bug, not a security claim: write no security-grounds paragraph.
- Our fix PR QubesOS/qubes-core-admin#1017 is open and carries the explanation, so the issue stays short and points to it.
- The last line of the body is exactly: Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 dom0 with qubes-core-dom0 built from main and wrote this text; no person re-ran the steps by hand.
- Make no claim about policy bypass or impact: it was not tested.

Facts:
- Release line: R4.4 development: qubes-core-dom0 4.4.1 built from qubes-core-admin main (d6f47cb4), tested on an R4.3.2 dom0. R4.3 isn't affected.
- Lead: A qube that asks for a feature value gets it even when it adds an unknown option.
- What the user sees: the Admin API calls admin.vm.feature.CheckWithTemplate and admin.vm.feature.CheckWithTemplateAndAdminVM accept any unknown option after the feature name and answer as if no option was given. +feature+bogus, +feature+deferred+x and +feature+ (trailing plus) all return the feature value. The only option these calls know is +deferred. The live test ran only CheckWithTemplate; CheckWithTemplateAndAdminVM uses the same parsing helper (code).
- Who hits it and when: callers of these two Admin API methods (management qubes and dom0 tools) on qubes-core-admin main, since commit c62902d2 added the +deferred option. A typo in an option is silently ignored instead of reported.
- Steps (dom0 running qubes-core-dom0 built from qubes-core-admin main):
  1. qvm-create -l red test-a && qvm-create -l red test-mgmt && qvm-features test-a test-feat on-vm
  2. echo 'admin.vm.feature.CheckWithTemplate * test-mgmt test-a allow target=dom0' > /etc/qubes/policy.d/30-test.policy
  3. In test-mgmt, the plain lookup for comparison: qrexec-client-vm test-a admin.vm.feature.CheckWithTemplate+test-feat
  4. In test-mgmt: qrexec-client-vm test-a admin.vm.feature.CheckWithTemplate+test-feat+bogus
  Cleanup (dom0): rm /etc/qubes/policy.d/30-test.policy
- Expected (observation to expect): the call in step 4 rejects the unknown option.
- Actual (observed): the call in step 4 returns the same value as the plain lookup in step 3 (0, then on-vm).
- Cause permalink (everything after the first + other than exactly "deferred" is dropped): https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/api/admin.py#L1425-L1433
- Workaround: none needed for shipped policies.
- Affected releases: only qubes-core-admin main (R4.4 development), since commit c62902d2 ("Query features from active and deferred template"). R4.3 is not affected: the release4.3 branch doesn't have this option parsing.
- Fix: QubesOS/qubes-core-admin#1017 (open): unknown options are rejected with ProtocolError("Invalid feature option").
- Proof page (bare-metal Qubes OS 4.3.2 dom0 with qubes-core-dom0 4.4.1 built from main d6f47cb4 before and from the PR after, 12 Dec 2026): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aaf9a9ed5c59e68d9af139408155b97bbd3bdddb/proofs/QubesOS__qubes-core-admin__1017/README.md
- Fold summary: Admin API answers with main, before the fix
- Decisive lines for the fold (verbatim from raw/run-1017.log lines 36 and 38, the [before] arm with main; the log joins the fields of the answer with |; qube and feature names of the test shown as test-mgmt, test-a and test-feat):
```
[before] test-mgmt -> test-a admin.vm.feature.CheckWithTemplate+test-feat => rc=0 out=0|on-vm err=
[before] test-mgmt -> test-a admin.vm.feature.CheckWithTemplate+test-feat+bogus => rc=0 out=0|on-vm err=
```
