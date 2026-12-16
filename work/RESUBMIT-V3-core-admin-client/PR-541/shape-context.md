# Shape review input: QubesOS/qubes-core-admin-client#541

Base: main e0746d6fe3540e4f0e8d62556d931290aa7f1511. Branch head 39e87cb717eb894c1bffce2001fcd422ffd32804, tree c92aa706dd6e84cd215114b7b726b371d6523960. Three commits: a test that passes on the base, the fix, a test that needs the fix (the repository's 15 Dec rule: tests in their own commits).

Symptom: after connection-established, qvm-start-daemon and the domains widget (qui-domains) make one admin.vm.CurrentState call per qube they handle, although the admin.vm.List reply they fetch first carries state= for every qube.

`git diff --shortstat origin/main`:  2 files changed, 40 insertions(+)

The posted PR head 873d64a (on 9bd168a) had a second loop over the objects; this revision replaces it.
