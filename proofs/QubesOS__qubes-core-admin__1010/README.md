# QubesOS/qubes-core-admin#1010: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin/pull/1010 ("ext/admin: skip protected tags in tag-created-vm-with"),
head `a25d39c9fa886a070e5593074d79a9a38c4cb2cf`, base `main`. Tested 2026-12-12 09:27 UTC.

Evidence tier: live, bare metal. The PR uses `main`'s `PROTECTED_TAG_PREFIXES`, which release4.3 does not have, so
the whole `main` qubes-core-dom0 package was installed: before = `main` `d6f47cb4` (the PR's merge base), after =
PR head, both built as RPMs. `qubes.xml` round trip `main` -> 4.3.53 was checked offline first (identical saves).

Environment: Bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB), dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15; test qubes based on fedora-44-xfce.

## What was run

dom0 sets on the throwaway management qube `e2e-l1-mgmt`:
`tag-created-vm-with = "e2e-l1-normal created-by-dom0 guivm-e2e-l1-fake audiovm-e2e-l1-fake relayvm-e2e-l1-fake"`.
A temporary policy line allows `admin.vm.Create.AppVM * e2e-l1-mgmt dom0 allow target=dom0`. Inside
`e2e-l1-mgmt`: `printf 'name=e2e-l1-child label=red' | qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce`.

| tags of the qube created by `e2e-l1-mgmt` | main `d6f47cb4` | PR head `a25d39c9` |
|---|---|---|
| `e2e-l1-normal` (normal tag) | added | added |
| `created-by-dom0` | added (next to `created-by-e2e-l1-mgmt`) | not added, warning logged |
| `guivm-e2e-l1-fake`, `audiovm-e2e-l1-fake`, `relayvm-e2e-l1-fake` | added | not added, warning logged |

qubesd log with the PR: `WARNING vm.AppVM.e2e-l1-child: Not adding protected tag 'created-by-dom0' from
tag-created-vm-with of e2e-l1-mgmt` (one line per skipped tag).

Regression (both arms): with `tag-created-vm-with = "e2e-l1-normal relayvm-e2e-l1-fake"` set on dom0, a qube created
by `qvm-create` in dom0 gets both tags (dom0 is still allowed protected tags). dom0's feature was unset before and
after the run.

Restore: signed `qubes-core-dom0-4.3.53-1.fc41` reinstalled, `rpm -V` clean apart from the pre-existing
`/var/run/qubes` mode note; the policy file and the test qubes `e2e-l1-child*` were removed.

## Not covered

The management qube did not set `tag-created-vm-with` on itself (that needs an extra `admin.vm.feature.Set` policy
rule); dom0 set it. The PR checks who creates the qube, not who set the feature, so the result is the same.

Files: `raw/run-1010.log`, `traces.md`.

<!-- models: QubesOS/qubes-core-admin#1010 -->
## Models used for each step of QubesOS/qubes-core-admin#1010

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB) |
| code | none ships (the PR's patch: Claude Opus 5.5 per RESUBMIT-ATTRIB) |
| verification | Claude Opus 5.5 and Gemini 4 Carbon (L1-e2e-dom0 run and the 30 Nov review, per RESUBMIT-ATTRIB) |
| review | 14 Dec council (lane w2a): GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 (plan rounds 1-6), 16 Dec council (this lane): GPT 6.3 Astra (plan rounds 1-2, cut-only comment round 1) |
| text | Claude Opus 5.5 (prose_writer.py, clean context); disclosure by Claude Opus 5.5 (this lane); cut-only round GPT 6.3 Astra |
| kind judgement | bug:low kept below the security label of the closed QubesOS/qubes-issues#11317: no additional access demonstrated; withdrawal decided by Claude Fable 5.2 (lane w2a), confirmed by Claude Opus 5.5 (this lane) |
| decision facts item | Claude Opus 5.5 (this lane, 16 Dec) |
<!-- /models: QubesOS/qubes-core-admin#1010 -->
