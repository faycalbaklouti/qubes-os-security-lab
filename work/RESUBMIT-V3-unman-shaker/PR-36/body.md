A compromised qube that dom0 policy allows to use one repository in sys-git can clone or push any other repository there, because it controls the repository name on stdin. I showed this on Qubes OS 4.3.2: a client allowed only `qubes.Git+public` read a file from `secret` and replaced its history with a force-push.

Policy checks the call argument, which the dom0 prompt shows. `qubes.Git` serves the name from stdin without reading the argument. Under the default `ask` rule from `git/create.sls`, approving `qubes.Git+public` served `secret`.

`qubes.Git` now exits when the name on stdin differs from `QREXEC_SERVICE_ARGUMENT`. Calls without an argument now fail, but `git-qrexec` has sent matching names since f67aea1 (Nov 2022).

Reapply `git.install` after upgrading sys-git because `git.spec` applies it only on first install.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with sys-git and a client on debian-13-xfce, using `git.install` and `git.install_client`. On `main` and with the revert, the client read `key.txt` from `secret` and replaced its history with a force-push. With this commit both were refused, and with the default `ask` rule on bare metal, allowing the `qubes.Git+public` prompt no longer served `secret`. Clone, commit, push and pull of `public` still work, as does the README's any-repository rule. I didn't test `git.create` or the package's `%post`. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/868a61c2c078482f899c5e6df427bedfebdbd78e/proofs/unman__shaker__git-repo-argument-debian/README.md

</details>

<details><summary>Before: main (commands shortened)</summary>

`evil-qrexec` is the shipped `git-qrexec` with `secret` on stdin and `qubes.Git+public` in the qrexec call.

```
client$ git clone -q ext::evil-qrexec stolen; cat stolen/key.txt
TOKEN=only-for-trusted-qubes
client$ git push -q --force ext::evil-qrexec master:master
sys-git$ git -C ~/repos/secret log --oneline master
304d882 overwritten by client
```

</details>

<details><summary>After: this commit (same commands)</summary>

```
client$ git clone -q ext::evil-qrexec stolen; cat stolen/key.txt
cat: stolen/key.txt: No such file or directory
client$ git push -q --force ext::evil-qrexec master:master
sys-git$ git -C ~/repos/secret log --oneline master
02f14b8 secret initial
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 without any manual check.
