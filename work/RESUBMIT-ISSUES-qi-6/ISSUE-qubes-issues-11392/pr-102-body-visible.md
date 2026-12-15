Title: install.sh: verify HEAD signature and clean up on exit/Ctrl-C [sec:mid]
State: OPEN

Security grounds: an attacker who controls the GitHub repository that the installer clones can put code into dom0 without any maintainer signing key. `install.sh` prints "Good signature" for the signed 2019 root commit, so checking the printed key doesn't help. Only users who install the tool with `install.sh` are affected. Shown: on Qubes OS 4.3.2, stock `install.sh` installed a tampered `qvm-create-windows-qube` from an unsigned commit into dom0. With the fix, it stopped at `git verify-commit HEAD`.

`install.sh` checks the GPG signature of the 2019 root commit only, then copies whatever `HEAD` the clone has into dom0. A clone with an unsigned commit on top of the signed history still prints "Good signature" and installs the modified `qvm-create-windows-qube` into dom0. This branch verifies `HEAD` itself. It also cleans up on errors and Ctrl-C: `install.sh` clears the resources qube's temporary NetVM, and `qvm-create-windows-qube` removes its temporary `qubes.Filecopy` allow rule.

Caveat: `git verify-commit HEAD` needs the current tip to be signed by a key in `maintainers.asc`. The current tip `3da35c5` passes with Marek's key; GitHub web-UI merges or keys outside `maintainers.asc` will fail. `install.sh` still imports `maintainers.asc` from the same clone, so I expect a commit signed with a key added there to pass the new check. I didn't test that case. With the fix, `install.sh` prints the key that signed `HEAD`, so a user who compares its fingerprint with the published one sees the foreign key. The NetVM cleanup trap is set only after `qvm-create` succeeds, so a re-run doesn't change an existing `windows-mgmt`.

### Tested

Tested end to end in dom0 of a bare-metal Qubes OS 4.3.2 system (Xen 4.19.6, QWT 4.3.0-1), running both scripts unchanged. That host has no internet access for qubes, so the clone came from local mirrors with the same signed commits: the genuine upstream history (tip `3da35c5`), and the same history plus one unsigned commit that adds a marker line to `qvm-create-windows-qube`. The redirect stands in for a compromised or spoofed repository.

| Run | `main` | This branch |
|---|---|---|
| `install.sh`, tip is an unsigned commit on top of the signed history | "Good signature" on the 2019 root commit; tampered `qvm-create-windows-qube` installed in dom0 `/usr/bin` | stops at `git verify-commit HEAD`, nothing copied to dom0 |
| `install.sh`, genuine tip `3da35c5` | | "Good signature" from Marek's key on `HEAD`, installs |
| `install.sh`, `git clone` fails, or Ctrl-C after the clone | resources qube keeps its NetVM | NetVM cleared |
| `qvm-create-windows-qube` (full Windows 11 + QWT install), the step after the temporary policy fails | `25-qvm-create-windows-qube-<pid>.policy` left in `/etc/qubes/policy.d` | removed |

What `main` installed into dom0 from the tampered clone:

```text
--- install.sh exit code: 0
--- after: /usr/bin/qvm-create-windows-qube sha256 f233e4e16ca3e8040b989026a8dd27eb216d00ddc5920b7d4199446e16e1432c, first 3 lines:
#!/bin/bash
# TEST-TAMPERED: this line was added by an unsigned commit on top of the signed history
```

This branch on the genuine tip:

```text
gpg: Good signature from "Marek Marczykowski-Górecki (Qubes OS signing key) <marmarek@invisiblethingslab.com>" [unknown]
--- install.sh exit code: 0
```

The error path was forced by renaming `post/` in the resources qube, so the `qvm-copy-to-vm` step right after the policy is written fails. Ctrl-C during the later post steps (`optimize`, `spyless`, `run.bat`) only skips that step in both versions, because those lines end in `|| true`; the policy is then removed by the normal path.

Not covered: real GitHub as the clone source (no internet on the test host; the same commits came from local mirrors), R4.0 policy paths, and `install.sh` run as the dom0 user instead of root.

Full traces of all runs (including clone failure, Ctrl-C and the genuine-tip install) and the scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88e9672ac7b988d1306fef172418ff465e69eab3/proofs/QubesOS__qvm-create-windows-qube__102/README.md

