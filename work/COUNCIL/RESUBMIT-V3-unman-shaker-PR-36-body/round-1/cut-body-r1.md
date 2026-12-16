A compromised qube that dom0 policy allows to use one repository in sys-git can clone or push any other repository there, because it controls the repository name on stdin. On Qubes OS 4.3.2, a client allowed only `qubes.Git+public` read a file from `secret` and replaced its history with a force-push.

`git-qrexec` names the repository twice: in the qrexec call (`qubes.Git+REPO`), which policy checks and the dom0 prompt shows, and on stdin. `qubes.Git` serves the name from stdin and never reads the argument.  Under the default `ask` rule from `git/create.sls`, approving `qubes.Git+public` in the prompt served `secret`.

`qubes.Git` now exits when the name on stdin differs from `QREXEC_SERVICE_ARGUMENT`. The shipped `git-qrexec` already sends the same name in both places.  A call without an argument is now refused, but `git-qrexec` has sent one since f67aea1 (Nov 2022).

After upgrading, reapply `git.install` to update an existing sys-git. `git.spec` applies it only on first install.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with a sys-git qube and a client qube on debian-13-xfce, set up with the `git.install` and `git.install_client` states. The README's per-repository rule allowed the client only `qubes.Git+public`. On `main` and with the revert, the client read `key.txt` from `secret` and replaced its history with a force-push. With this commit both were refused, and with the default `ask` rule on bare metal, allowing the `qubes.Git+public` prompt no longer served `secret`. Clone, commit, push and pull of `public` still work, and so does the README's any-repository rule. I didn't test `git.create` or the package's `%post`. Proof: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

`evil-qrexec` is the shipped `git-qrexec` with `secret` on stdin and `qubes.Git+public` in the qrexec call.

```
# main
client$ git clone -q ext::evil-qrexec stolen; cat stolen/key.txt
TOKEN=only-for-trusted-qubes
client$ git push -q --force ext::evil-qrexec master:master
sys-git$ git -C ~/repos/secret log --oneline master
304d882 overwritten by client

# this commit
client$ git clone -q ext::evil-qrexec stolen; cat stolen/key.txt
cat: stolen/key.txt: No such file or directory
client$ git push -q --force ext::evil-qrexec master:master
sys-git$ git -C ~/repos/secret log --oneline master
02f14b8 secret initial
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 without any manual check.
