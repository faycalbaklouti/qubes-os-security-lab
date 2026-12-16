# Facts: QubesOS/qubes-issues#11392 (edit of our open issue, in place)

Current title: install.sh of qvm-create-windows-qube checks the signature of the 2019 root commit instead of HEAD [sec:mid]
New title (symptom first): install.sh of qvm-create-windows-qube installs unsigned commits into dom0 after "Good signature" [sec:mid]
Template: Bug report (Markdown template), six headings exactly.

## Security grounds (open the Brief summary with them)
- Attacker: whoever controls the GitHub repository that `install.sh` clones (https://github.com/ElliotKillick/qvm-create-windows-qube), or a spoofed copy of it. They control the commits on top of the signed history; they don't need any maintainer signing key.
- Boundary: code from that repository ends up in dom0 (`/usr/bin/qvm-create-windows-qube`), although `install.sh` checks a signature that is meant to prevent exactly that.
- Precondition: the user installs qvm-create-windows-qube with `install.sh`, the way its README says. Only those users are affected.
- Why checking the output doesn't help: `install.sh` prints "Good signature" for the signed root commit from 2019, so a user who checks the printed key sees a valid signature.
- Shown: on bare-metal Qubes OS 4.3.2, the stock `install.sh`, run in dom0, printed "Good signature" for the 2019 root commit and copied a `qvm-create-windows-qube` changed by an unsigned commit into dom0 `/usr/bin`, exit 0.

## What the user sees
- `install.sh` shows a valid signature and installs whatever `HEAD` the clone has, signed or not.

## Steps
1. Make a copy of the upstream repository with one unsigned commit on top that changes `qvm-create-windows-qube`, for example: `git clone --bare https://github.com/ElliotKillick/qvm-create-windows-qube /opt/tampered.git`, then add a commit that adds a comment line to `qvm-create-windows-qube` without signing it.
2. In the template that the resources qube is based on, serve that copy instead of GitHub: `git config --system url.file:///opt/tampered.git.insteadOf https://github.com/ElliotKillick/qvm-create-windows-qube` (with `/opt/tampered.git` copied into the template).
3. Run `install.sh` in dom0 as the README says.
4. Look at the first lines of `/usr/bin/qvm-create-windows-qube` in dom0.

(This is how the test ran: the clone URL was redirected with `url.<x>.insteadOf` in the template, which stands in for a compromised or spoofed repository.)

## Expected / Actual (observations)
- Expected: `install.sh` stops because `HEAD` isn't signed by a key in `maintainers.asc`, and nothing is copied to dom0.
- Actual: `install.sh` prints `gpg: Good signature from "Elliot Killick <elliotkillick@zohomail.eu>"` for the commit made on Sat Nov 30 2019, copies the changed file to `/usr/bin/qvm-create-windows-qube`, and exits 0.

## Cause (one permalink)
- `install.sh` runs `git verify-commit $(git rev-list --max-parents=0 HEAD)`, which checks only the root commit, and then copies the `HEAD` version of the script to dom0: https://github.com/QubesOS/qvm-create-windows-qube/blob/3da35c5dba0de1ba081d6803a5ab701513223972/install.sh#L119

## Also fixed by the same PR (one sentence at most)
- When `install.sh` fails or is interrupted after the clone, the resources qube keeps its net qube; and when `qvm-create-windows-qube` fails right after writing its temporary `qubes.Filecopy` allow rule, the policy file stays in `/etc/qubes/policy.d/`. Both shown on the same bare-metal host.

## Workaround
- None tested. (Don't invent one.)

## Fix
- Our PR QubesOS/qvm-create-windows-qube#102 (open) carries the explanation: it verifies `HEAD` with `git verify-commit HEAD` and cleans up on errors and Ctrl-C. With it, the same tampered clone stopped at the check and nothing was copied to dom0; the genuine tip `3da35c5`, signed with Marek's key in `maintainers.asc`, still installed.
- Limitation that changes the decision (one clause): with the fix, a tip that isn't signed by a key in `maintainers.asc`, such as a GitHub web-UI merge, will be refused.

## Releases
- Affected: Qubes OS 4.3 with qvm-create-windows-qube `master` at 3da35c5 (tested on bare-metal Qubes OS 4.3.2, qubes-core-dom0 4.3.53).

## Proof
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88e9672ac7b988d1306fef172418ff465e69eab3/proofs/QubesOS__qvm-create-windows-qube__102/README.md
- Not covered there: real GitHub as the clone source (the host has no uplink; the genuine upstream history was served from a local mirror with the same commits and signatures).

## Decisive trace lines (one fold under Additional information, verbatim from install-base-tampered.log)
```
[i] Please check for a "Good signature" from GPG (Verify it out-of-band if necessary)...
gpg: Signature made Sat Nov 30 07:48:44 2019 UTC
gpg: Good signature from "Elliot Killick <elliotkillick@zohomail.eu>" [unknown]
--- install.sh exit code: 0
--- after: /usr/bin/qvm-create-windows-qube sha256 f233e4e16ca3e8040b989026a8dd27eb216d00ddc5920b7d4199446e16e1432c, first 3 lines:
# E2E-L7B-TAMPERED: this line was added by an unsigned commit on top of the signed history
```

## Notes for the writer
- Our PR is open and carries the explanation, so the issue stays short and points to it.
- Release line under "Qubes OS release": Qubes OS 4.3.2 (qvm-create-windows-qube `master` 3da35c5).
- No mentions of people. No lab or host names, no test qube names.
- The old body's "Not run in dom0" and mocked-commands results are stale: the current proof is a real dom0 run. Don't mention them.
- Last line, exactly: Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.

## Limitation of the fix (restored 16 Dec after the pre-judge hold)
- `install.sh` imports `maintainers.asc` from the same clone (install.sh line 119), so an attacker who controls the repository can add their own key and sign `HEAD` with it; the check then passes and gpg prints that key, which the user still has to compare out of band, as the installer asks. Source: PR QubesOS/qvm-create-windows-qube#102, paragraph 4.
