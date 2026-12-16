A compromised qube that dom0 policy allows to use one repository in sys-git can clone or push any other repository there, because it controls the repository name it writes to `qubes.Git` on stdin. I showed this on Qubes OS 4.3.2: a client allowed only `qubes.Git+public` read a file from another repository, `secret`, and replaced the history of `secret` with a force-push.

`git-qrexec` names the repository twice: in the qrexec call (`qubes.Git+REPO`), which policy checks and the dom0 prompt shows, and on stdin. `qubes.Git` serves the name from stdin and never reads the argument. So the README's per-repository rules don't limit a qube to one repository. Under the default `ask` rule from `git/create.sls`, the prompt read `qubes.Git+public`, and allowing it served `secret`.

With this change, `qubes.Git` exits when the name on stdin differs from `QREXEC_SERVICE_ARGUMENT`. The shipped `git-qrexec` already sends the same name in both places, so clients don't change. Normal clones and pushes work as before. A call without an argument is now refused, but `git-qrexec` has sent one since f67aea1 (Nov 2022).

An existing sys-git keeps the old service after a package update until `git.install` is applied again, because `git.spec` applies it only on first install.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with a sys-git qube and a client qube on debian-13-xfce, set up with the `git.install` and `git.install_client` states. I ran it from `main`, from this commit, and with this commit reverted, and the client was allowed only `qubes.Git+public` by the README's per-repository rule. On `main` and with the revert, the client read `key.txt` from `secret` and its force-push replaced the history of `secret`. With this commit both were refused, and with the default `ask` rule on bare metal, allowing the `qubes.Git+public` prompt no longer served `secret`. Clone, commit, push and pull of `public` still work, and so does the README's any-repository rule. I didn't test `git.create` itself or the package's `%post`. Proof: PROOF_URL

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
