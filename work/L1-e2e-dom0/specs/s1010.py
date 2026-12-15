from common import *
R = "/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/raw/logs/"
readme = f"""# QubesOS/qubes-core-admin#1010: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin/pull/1010 ("ext/admin: skip protected tags in tag-created-vm-with"),
head `a25d39c9fa886a070e5593074d79a9a38c4cb2cf`, base `main`. Tested 2026-12-12 09:27 UTC.

Evidence tier: live, bare metal. The PR uses `main`'s `PROTECTED_TAG_PREFIXES`, which release4.3 does not have, so
the whole `main` qubes-core-dom0 package was installed: before = `main` `d6f47cb4` (the PR's merge base), after =
PR head, both built as RPMs. `qubes.xml` round trip `main` -> 4.3.53 was checked offline first (identical saves).

Environment: {ENV}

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
"""
tested = """Tested end to end on a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6) with the whole `main` qubes-core-dom0 built as an RPM: `d6f47cb4` (merge base) before, this PR's head `a25d39c9` after. A management qube with `tag-created-vm-with = "e2e-l1-normal created-by-dom0 guivm-… audiovm-… relayvm-…"` created a qube through `admin.vm.Create.AppVM`: before, the new qube got all five tags; with this PR it got only `e2e-l1-normal`, and qubesd logged one "Not adding protected tag" warning per skipped tag. A qube created by dom0 with the feature set on dom0 still gets the protected tag in both runs. Raw log and traces: <PROOF_URL>"""
write("s1010", dict(dir="QubesOS__qubes-core-admin__1010", logs=[R + "run-1010.log"], readme=readme, tested=tested,
      build=core_build("main d6f47cb426bfe65aff8cc444d37cde7e147d5c3d (PR merge base)", "qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm",
                       "5259699fa245face3a98fab56293ab6a3e8e12e87cc2e8d0c3bc5dcc01c3ee5e",
                       "PR head a25d39c9fa886a070e5593074d79a9a38c4cb2cf", "qubes-core-dom0-4.4.1-1.l1pr1010.fc41.noarch.rpm",
                       "b95880faae7b402feb4483d0c906b3c7e9cebf1c2973d29f2b02f92d53611bf9",
                       "# main-branch package on a 4.3.2 dom0: qubes.xml round trip main -> 4.3.53 checked offline first (identical saves).")))
