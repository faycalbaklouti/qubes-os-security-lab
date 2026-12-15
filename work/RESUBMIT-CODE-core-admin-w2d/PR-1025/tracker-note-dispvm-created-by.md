# Disposables copy the `created-by-*` tag of their disposable template

Status: tracker only, nothing is sent. It is not a demonstrated bug, no user has reported it, and it may be
intended. A change for it was the second commit of QubesOS/qubes-core-admin#1025. The revision of that PR no
longer has it, because the reported `KeyError` can be fixed without changing this.

## What happens

A new disposable gets every tag of its disposable template. The copy is one line of the disposable class and has
been there since 2017 (`691a6f4d`). On `main` it is line 451 of `qubes/vm/dispvm.py`. The tags include
`created-by-<qube>`, which says who created the template. Two things follow.

- A policy rule with `@tag:created-by-X` matches every disposable of a template that X created, whoever started
  the disposable.
- Two features of X are applied to those disposables too: `tag-created-vm-with` and `set-created-guivm`.

The disposable also gets a tag of its own from the call that creates it, `created-by-<caller>`.

## How to see it

Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53, in dom0. The qube `mgmt` has two features set:
`tag-created-vm-with=propagated-tag` and `set-created-guivm=mgmt-gui`. `mgmt-dvm` is a disposable template.

```
$ qvm-tags mgmt-dvm add created-by-mgmt
$ qvm-create --class DispVM --template mgmt-dvm --label red mgmt-disp
$ qvm-tags mgmt-disp list
audiovm-dom0
created-by-dom0
created-by-mgmt
guivm-mgmt-gui
propagated-tag
$ qvm-prefs mgmt-disp guivm
mgmt-gui
```

dom0 created `mgmt-disp`. It still carries `created-by-mgmt`, and it got the tag and the GUI qube that `mgmt`
gives to qubes it creates. The full log is the "Keep 2" block of `live/02-stock.log` in the proof folder of the
#1025 revision. The output is the same with the fix installed.

## What points each way

For changing it: marmarek treats these tags as automatically managed in the client. A clone has skipped
`created-by-*` since 2017 (qubes-core-admin-client `68ed06a`). Since October 2026, restore and clone skip every
tag with one of the four prefixes that qubesd protects. That commit is "Skip restoring and cloning automatically
managed tags" (`5856be3`, and `c619222` in client 4.3.36).

For leaving it: copying everything from the template is the 2017 design, and `@tag:created-by-*` rules are in
real use, for example in `qubes/tests/integ/dom0_update.py`. A management qube may rely on reaching the
disposables of a template it created.

## The change that was dropped

```diff
--- a/qubes/vm/dispvm.py
+++ b/qubes/vm/dispvm.py
@@ -418,7 +418,11 @@ class DispVM(qubes.vm.qubesvm.QubesVM):
                     and key != "ephemeral-storage"
                 ]
             )
-            self.tags.update(template.tags)
+            self.tags.update(
+                tag
+                for tag in template.tags
+                if not tag.startswith("created-by-")
+            )
```

With it, a `@tag:created-by-X` rule no longer matches disposables of a template X created, unless X also creates
the disposable. The features of a creator that still exists stop applying to them. If the maintainers want this,
the consistent form skips all four prefixes of `PROTECTED_TAG_PREFIXES` in `qubes/ext/admin.py`, as the client
does.

The first version of the PR tested this change on 12 Dec, together with its other commit. The unit test
`test_010_create_direct_tags` failed without it and passed with it. In the live run on 4.3.53 the disposable no
longer had the `created-by-*` tag of its template. Those logs are in the first proof folder of the PR:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99754d23bb54601de8bbcb0bae9feb6b91ba94c/proofs/QubesOS__qubes-core-admin__created-by-removed-qube/README.md

Models used: analysis by Claude Fable 5.2, verification by Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
