# qubes-core-admin#1010: tag-created-vm-with copies protected tags onto new qubes (withdrawn)

A management qube that may create qubes can have protected dom0 tags copied onto the qubes it creates. It does that through its `tag-created-vm-with` feature, with tags such as `created-by-dom0` or `guivm-...`. In this run on bare-metal Qubes OS 4.3.2, dom0 set that feature on a management qube, which then created a qube. With `main` the new qube got all five tags of the feature. With the pull request it got only the normal tag, and qubesd logged a warning for each of the four protected tags it skipped. A qube that dom0 creates still gets protected tags. The run was on 12 December 2026 at 09:27 UTC, and its log is [`raw/run-1010.log`](raw/run-1010.log).

The pull request is [QubesOS/qubes-core-admin#1010](https://github.com/QubesOS/qubes-core-admin/pull/1010), "ext/admin: skip protected tags in tag-created-vm-with", related to [QubesOS/qubes-issues#11317](https://github.com/QubesOS/qubes-issues/issues/11317), which was closed as not planned. This record tested its head `a25d39c9fa886a070e5593074d79a9a38c4cb2cf` against the base `main`. On 16 December 2026 the audit [closed the pull request without merging it](https://github.com/QubesOS/qubes-core-admin/pull/1010#issuecomment-7767313801). The filter checks the creator of the qube, not who set the feature. So when the creator isn't dom0, it also drops protected tags that dom0 set in the feature of the creator. In this test dom0 had set the four protected tags, and the filter dropped all four. For the original report, the audit confirmed that qubesd copied the protected tags, but it didn't demonstrate any additional access.

## Result

dom0 set `tag-created-vm-with` on the throwaway management qube, with one normal tag, `created-by-dom0`, and fake `guivm-`, `audiovm-` and `relayvm-` tags. A temporary policy line allowed the management qube to call `admin.vm.Create.AppVM` on dom0. Inside the management qube, `printf 'name=<child> label=red' | qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce` then created the child qube. The log lines with `main` show the setup, lines 35 to 38 of [`raw/run-1010.log`](raw/run-1010.log):

```text
[09:27:10] policy file /etc/qubes/policy.d/30-e2e-l1.policy: admin.vm.Create.AppVM * e2e-l1-mgmt dom0 allow target=dom0
[09:27:10] [before] e2e-l1-mgmt tag-created-vm-with = 'e2e-l1-normal created-by-dom0 guivm-e2e-l1-fake audiovm-e2e-l1-fake relayvm-e2e-l1-fake'
[09:27:12] [before] e2e-l1-mgmt: admin.vm.Create.AppVM+fedora-44-xfce name=e2e-l1-child => rc=0 out=0| err=
[09:27:12] [before] qvm-tags e2e-l1-child: audiovm-dom0 audiovm-e2e-l1-fake created-by-dom0 created-by-e2e-l1-mgmt e2e-l1-normal guivm-dom0 guivm-e2e-l1-fake relayvm-e2e-l1-fake 
```

| Tags of the child qube | `main` `d6f47cb4` | PR head `a25d39c9` |
|---|---|---|
| the normal tag | added | added |
| `created-by-dom0` | added | not added, warning |
| the fake `guivm-`, `audiovm-` and `relayvm-` tags | added | not added, warning |

With `main` the child has `created-by-dom0` next to `created-by-<management qube>`. With the PR, lines 68 to 76:

```text
[09:27:22] policy file /etc/qubes/policy.d/30-e2e-l1.policy: admin.vm.Create.AppVM * e2e-l1-mgmt dom0 allow target=dom0
[09:27:22] [after] e2e-l1-mgmt tag-created-vm-with = 'e2e-l1-normal created-by-dom0 guivm-e2e-l1-fake audiovm-e2e-l1-fake relayvm-e2e-l1-fake'
[09:27:23] [after] e2e-l1-mgmt: admin.vm.Create.AppVM+fedora-44-xfce name=e2e-l1-child => rc=0 out=0| err=
[09:27:24] [after] qvm-tags e2e-l1-child: audiovm-dom0 created-by-e2e-l1-mgmt e2e-l1-normal guivm-dom0 
[09:27:24] [after] qubesd journal:
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'created-by-dom0' from tag-created-vm-with of e2e-l1-mgmt
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'guivm-e2e-l1-fake' from tag-created-vm-with of e2e-l1-mgmt
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'audiovm-e2e-l1-fake' from tag-created-vm-with of e2e-l1-mgmt
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'relayvm-e2e-l1-fake' from tag-created-vm-with of e2e-l1-mgmt
```

## Normal use

dom0 set `tag-created-vm-with` on itself to the normal tag and a fake `relayvm-` tag, and created a qube with `qvm-create`. In both arms that qube got both tags, because dom0 is still allowed protected tags. dom0's feature was unset before and after the run.

<details><summary>The qube that dom0 created gets the protected tag with both packages</summary>

Lines 44 to 47 and 81 to 84 of [`raw/run-1010.log`](raw/run-1010.log):

```text
[09:27:14] [before] regression: dom0 creates a qube while dom0 has tag-created-vm-with set
[09:27:14] dom0 tag-created-vm-with before: ''
[09:27:15] [before] qvm-tags e2e-l1-child2 (created by dom0): audiovm-dom0 created-by-dom0 e2e-l1-normal guivm-dom0 relayvm-e2e-l1-fake 
[09:27:18] dom0 tag-created-vm-with after: ''
[...]
[09:27:26] [after] regression: dom0 creates a qube while dom0 has tag-created-vm-with set
[09:27:26] dom0 tag-created-vm-with before: ''
[09:27:27] [after] qvm-tags e2e-l1-child2 (created by dom0): audiovm-dom0 created-by-dom0 e2e-l1-normal guivm-dom0 relayvm-e2e-l1-fake 
[09:27:30] dom0 tag-created-vm-with after: ''
```

</details>

## How it was tested

The PR uses `PROTECTED_TAG_PREFIXES` of `main`, which `release4.3` does not have, so the whole `main` qubes-core-dom0 package was installed. Before is `main` `d6f47cb4`, the merge base of the PR, and after is the PR head, both built as RPMs. The `qubes.xml` round trip from `main` to 4.3.53 was checked offline first, with identical saves. The log doesn't record whether KSM was on, and this functional test doesn't depend on timing or memory.

At the end the signed `qubes-core-dom0-4.3.53-1.fc41` was reinstalled, and `rpm -V` was clean apart from the pre-existing `/var/run/qubes` mode note. The log shows the removal of the policy file and of the child qube in each arm. The original record says all test qubes were removed.

| Item | Version |
|---|---|
| Machine | bare-metal Qubes OS 4.3.2 test machine, 32 GiB |
| Xen | 4.19.6 |
| dom0 kernel | 6.18.64-1.qubes.fc41 |
| `qubes-core-dom0`, outside the test | 4.3.53-1.fc41, stock |
| `python3-qubesadmin`, `qubes-core-admin-client` | 4.3.36 |
| `qubes-core-qrexec-dom0` | 4.3.15 |
| Test qubes | based on fedora-44-xfce |

In the log the test qubes and the fake tags carry a lab prefix.

## Not covered

dom0 set `tag-created-vm-with` because the management qube would need an extra `admin.vm.feature.Set` policy rule to set it itself. The PR checks who creates the qube, not who set the feature, so the result is the same.

## Files

| File | What it holds |
|---|---|
| [raw/run-1010.log](raw/run-1010.log) | the run |
| [traces.md](traces.md), [traces/](traces/) | the run as folds, and the same steps as separate text files |
| [tested-paragraph.md](tested-paragraph.md) | the test summary written for the PR description |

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

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
