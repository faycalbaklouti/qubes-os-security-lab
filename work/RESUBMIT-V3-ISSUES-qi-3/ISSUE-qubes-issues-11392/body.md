### Qubes OS release

Qubes OS 4.3.2 (qvm-create-windows-qube `master` 3da35c5)

### Brief summary

An attacker controlling the GitHub repository the installer clones or a spoofed copy can get unsigned code into dom0 without a maintainer key. `install.sh` checks only the signed 2019 root commit but copies the script from `HEAD` to dom0. A user who checks the output sees "Good signature" either way. I reproduced this on bare-metal Qubes OS 4.3.2 with the stock `install.sh` in dom0, as the README says.

### Steps to reproduce

1. Make a bare copy of the upstream repository with one unsigned commit on top that changes `qvm-create-windows-qube`, and put it at `/opt/tampered.git` in the resources qube's template.
2. In that template, serve the copy instead of GitHub, then shut it down:
   ```
   sudo git config --system url.file:///opt/tampered.git.insteadOf https://github.com/ElliotKillick/qvm-create-windows-qube
   ```
3. Run `install.sh` in dom0 as the README says.
4. In dom0, run `head -n 3 /usr/bin/qvm-create-windows-qube`.

### Expected behavior

The installer checks the signature of `HEAD` and copies nothing to dom0 when that commit is unsigned.

### Actual behavior

`install.sh` prints "Good signature" for the 2019 root commit, copies the changed script to `/usr/bin/qvm-create-windows-qube` and exits 0.

### Additional information

The check is `git verify-commit $(git rev-list --max-parents=0 HEAD)`: https://github.com/QubesOS/qvm-create-windows-qube/blob/3da35c5dba0de1ba081d6803a5ab701513223972/install.sh#L119

QubesOS/qvm-create-windows-qube#102 fixes it by verifying `HEAD` instead. The fix rejected the same tampered copy but installed the signed upstream tip 3da35c5. The fixed installer rejects tips not signed by a key in `maintainers.asc`, including GitHub web UI merges. But it reads that file from the same clone, so an attacker controlling the repository can add their own key and sign `HEAD` with it. The user still has to check the key gpg prints out of band, as the installer asks.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4c3b8f40a74b86e591e74c98368af9da4e930ce2/proofs/QubesOS__qvm-create-windows-qube__102/README.md

<details><summary>Decisive lines from the dom0 run</summary>

```
[i] Please check for a "Good signature" from GPG (Verify it out-of-band if necessary)...
gpg: Signature made Sat Nov 30 07:48:44 2019 UTC
gpg: Good signature from "Elliot Killick <elliotkillick@zohomail.eu>" [unknown]
--- install.sh exit code: 0
--- after: /usr/bin/qvm-create-windows-qube sha256 f233e4e16ca3e8040b989026a8dd27eb216d00ddc5920b7d4199446e16e1432c, first 3 lines:
# E2E-L7B-TAMPERED: this line was added by an unsigned commit on top of the signed history
```

</details>

Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
