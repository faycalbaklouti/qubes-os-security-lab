Title: install.sh of qvm-create-windows-qube installs unsigned commits into dom0 after "Good signature" [sec:mid]

[How to file a helpful issue](https://www.qubes-os.org/doc/issue-tracking/)

### Qubes OS release

Qubes OS 4.3.2 (qvm-create-windows-qube `master` 3da35c5)

### Brief summary

Anyone who controls the GitHub repository that `install.sh` clones, or a spoofed copy of it, can get unsigned code into dom0 without any maintainer key. `install.sh` checks only the signed root commit from 2019 and then copies the `HEAD` version of the script to dom0. A user who checks the output sees "Good signature" either way. I showed this on bare-metal Qubes OS 4.3.2 by running the stock `install.sh` in dom0, as the README says.

### Steps to reproduce

1. In the template that the resources qube is based on, make a copy of the repository with one unsigned commit on top:
   ```
   git clone https://github.com/ElliotKillick/qvm-create-windows-qube /tmp/work
   cd /tmp/work
   sed -i '1a # added by an unsigned commit' qvm-create-windows-qube
   git -c commit.gpgsign=false commit -am "unsigned change"
   sudo git clone --bare /tmp/work /opt/tampered.git
   ```
2. In the same template, serve that copy instead of GitHub, then shut the template down:
   ```
   sudo git config --system url.file:///opt/tampered.git.insteadOf https://github.com/ElliotKillick/qvm-create-windows-qube
   ```
3. Run `install.sh` in dom0 as the README says.
4. In dom0, run `head -n 3 /usr/bin/qvm-create-windows-qube`.

### Expected behavior

`install.sh` stops because `HEAD` isn't signed by a key in `maintainers.asc`, and it copies nothing to dom0.

### Actual behavior

`install.sh` prints "Good signature" for the 2019 root commit, copies the changed script to `/usr/bin/qvm-create-windows-qube` and exits 0.

### Additional information

The check is `git verify-commit $(git rev-list --max-parents=0 HEAD)`: https://github.com/QubesOS/qvm-create-windows-qube/blob/3da35c5dba0de1ba081d6803a5ab701513223972/install.sh#L119

QubesOS/qvm-create-windows-qube#102 fixes it by verifying `HEAD` instead. With it, the same tampered copy stopped at the check, and the genuine tip 3da35c5 still installed. A tip that isn't signed by a key in `maintainers.asc`, such as a GitHub web UI merge, will then be refused.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88e9672ac7b988d1306fef172418ff465e69eab3/proofs/QubesOS__qvm-create-windows-qube__102/README.md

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
