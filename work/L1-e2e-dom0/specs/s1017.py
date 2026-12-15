from common import *
R = "/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/raw/logs/"
readme = f"""# QubesOS/qubes-core-admin#1017: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin/pull/1017 ("api/admin: reject unknown +options on CheckWithTemplate"),
head `fc22566c79dda2d4b018a840ba1472f38733bf3f`, base `main`. Tested 2026-12-12 09:21-09:22 UTC.

Evidence tier: live, bare metal. The `+deferred` option exists only on `main` (4.4), so the test runs the whole
`main` qubes-core-dom0 package on a Qubes OS 4.3.2 dom0: before = `main` at `d6f47cb4` (the PR's merge base),
after = the PR head, both built as RPMs. Before installing `main`, `qubes.xml` from this dom0 was loaded and saved
by `main` and then by 4.3.53 offline; both saves were identical, so switching back to 4.3.53 is safe.

Environment: {ENV}

## What was run

A throwaway management qube `e2e-l1-mgmt` calls `admin.vm.feature.CheckWithTemplate` on another throwaway qube
through qrexec, allowed by a temporary policy line
`admin.vm.feature.CheckWithTemplate * e2e-l1-mgmt e2e-l1-a allow target=dom0`
(file `/etc/qubes/policy.d/30-e2e-l1.policy`, removed after each arm). The target has feature `e2e-l1-feat=on-vm`.
Command in the management qube: `qrexec-client-vm e2e-l1-a admin.vm.feature.CheckWithTemplate+<arg>`.

| argument | main `d6f47cb4` | PR head `fc22566c` |
|---|---|---|
| `e2e-l1-feat` | `0` + `on-vm` | `0` + `on-vm` |
| `e2e-l1-feat+deferred` | `0` + `on-vm` | `0` + `on-vm` |
| `e2e-l1-feat+bogus` | `0` + `on-vm` (unknown option ignored) | `2` `ProtocolError` "Invalid feature option" |
| `e2e-l1-feat+deferred+x` | `0` + `on-vm` | `2` `ProtocolError` |
| `e2e-l1-feat+` | `0` + `on-vm` | `2` `ProtocolError` |

qubesd logs the rejected calls as `failed call ... due to ProtocolError('Invalid feature option')`.

Regression (both arms): `qvm-features` from dom0 reads the feature, `qvm-ls` works, `e2e-l1-a` starts, runs a
command and shuts down.

Restore: the signed `qubes-core-dom0-4.3.53-1.fc41` was reinstalled, qubesd restarted, `rpm -V qubes-core-dom0`
reports only the `/var/run/qubes` mode difference that was there before the run.

## Not covered

The real caller of `+deferred` (`main`'s client code paths that ask for deferred template features) was not run;
the test calls the Admin API method directly from a qube, which is the path the PR changes.

Files: `raw/run-1017.log` (complete log), `traces.md` (the same, split per run, ready for the PR body).
"""
tested = """Tested end to end on a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6) with the whole `main` qubes-core-dom0 built as an RPM: `d6f47cb4` (merge base) before, this PR's head `fc22566c` after. A qube allowed by policy to call `admin.vm.feature.CheckWithTemplate` got the feature value back for `+bogus`, `+deferred+x` and a trailing `+` before; with this PR those calls return `ProtocolError` ("Invalid feature option"), while the plain name and `+deferred` still return the value. Starting, running and stopping a qube and `qvm-features` from dom0 work as before. Raw log and traces: <PROOF_URL>"""
write("s1017", dict(dir="QubesOS__qubes-core-admin__1017", logs=[R + "run-1017.log"], readme=readme, tested=tested,
      build=core_build("main d6f47cb426bfe65aff8cc444d37cde7e147d5c3d (PR merge base)", "qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm",
                       "5259699fa245face3a98fab56293ab6a3e8e12e87cc2e8d0c3bc5dcc01c3ee5e",
                       "PR head fc22566c79dda2d4b018a840ba1472f38733bf3f", "qubes-core-dom0-4.4.1-1.l1pr1017.fc41.noarch.rpm",
                       "fa1c8f6cbe47c8a66c374e4346e70b68e13f087899f7f79d09ce0619eba6042d",
                       "# main-branch package on a 4.3.2 dom0: qubes.xml round trip main -> 4.3.53 checked offline first (identical saves).")))
