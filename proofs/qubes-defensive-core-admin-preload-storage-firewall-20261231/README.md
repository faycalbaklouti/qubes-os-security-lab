# Six fixes for qubesd and qubes-firewall, each with a before and after check

Each fix below fails its check on the current upstream code and passes once its patches are applied. The patches are plain `git am` patches, and every fix has its unit tests in a commit of its own.

| Repository | What was wrong | Fix |
|---|---|---|
| qubes-core-admin | A qube that halted or crashed while it suspended left `suspend()` waiting for an event that never came. `internal.SuspendPre`, which waits for all qubes to suspend, waited with it. | A stopped qube fails the pending waits for suspend, pause, resume and start with `QubesVMNotRunningError`. |
| qubes-core-admin | Refreshing outdated preloaded disposables, which runs when the disposable template shuts down or changes, cleaned up a disposable that was already requested and on its way to the caller. | Skip requested disposables. |
| qubes-core-admin | When a requested preloaded disposable failed to start, the caller waited for the whole preload timeout (72 seconds by default) before it got a normal disposable. | A removed disposable releases the waiting caller, which falls back at once. |
| qubes-core-admin | Two qubes started together with a netvm that was not running yet: the second one did not wait for the netvm and failed in `domain-pre-spawn`, because the netvm had no QubesDB yet. | Check the power state of the netvm, so that `start()` waits for the one that is starting. |
| qubes-core-admin | Removing a snapshot volume, like the root and private volumes of a disposable, left it in the cache of the LVM pool until `qubesd` restarted. | Drop the volume from the cache before the early return. |
| qubes-core-agent-linux | A failing `nft` call ended `qubes-firewall`: when rules could not be parsed and the fallback that blocks all traffic failed too, and when the connected IPs could not be loaded. | Log the error and keep running. |

## Scope

Three repositories were reviewed, each at its `main` branch. Two got the patches above. The third, qubes-core-admin-linux, needed none and has 0 commits here. `trees.json` records its base commit and tree, so `verify.sh` checks the hashes of all three.

The suspend fix applies to `main` only. The code of the other fixes is also in `release4.3`, but I ran no check there.

## Commits

The commits come out the same on every machine, so `verify.sh` compares them with these hashes and with `trees.json`.

| Repository | Base commit | Patch and test commits | `HEAD^{tree}` |
|---|---|---|---|
| qubes-core-admin | `8e45f31d198d5e70a991e77ab38395ea60424ada` | `551e7ee6de033a608153938b5b319c261f155dee`<br>`22da2c317d1cd8afd3cb61ac2e261a415fed2ec7`<br>`0ff696880992e1e40ea13f50848cee03f7cfbc4f`<br>`11a482d37cfb61cbeb76b61741d6f7413af42366`<br>`93ba71d16a7a118a3d195a3aa3ab7a3bea9a6d6c`<br>`6c54e0d2480987fae02309dc9576503d1619389e`<br>`d49549bcc9ea67d4a898e5d3fac5e5f7e0373107`<br>`366f45a16d684c8f34893d72e14b387c2184f5f0`<br>`59e26542cb1a72d1ec9fb5258a1211027f7fbc48`<br>`c97d78902ba75bd9a13baeaabb1a053aa75801a4`<br>`e5a6bf14b65075e0f2a5e03bf020bb59250b61f0` | `2b20583d213ac76ec82e3ea6bb951caa1a276803` |
| qubes-core-agent-linux | `b7b82087aaf33042bae818978a7606c12079c11d` | `de347e27207aaf7b9ec85c20c1e183a2e5970eb9`<br>`1f85454b22c25e4797f602680ed16cd10748c627` | `e232b66d21f5d2763c0e226487184371bf57fe8c` |
| qubes-core-admin-linux | `3cddca7df6b8223894f446ce1b2b159c8a1eddfd` | none | `30687a817a1f86c7a6807047872200461c9228e0` |

## Run it

```
REPOS_DIR=/path/to/clones ./verify.sh
```

`REPOS_DIR` holds one clone per repository, named as in the table, with the base commits in their history. It needs a qubes-core-qrexec clone too, which the core-admin tests import. For each repository with patches the script does four things:

1. It clones the base commit, runs the unit tests of the touched modules, which must pass, and runs the check from `harnesses/`, which must fail.
2. It applies the patches with `git am --committer-date-is-author-date`.
3. It compares every commit and tree hash with `trees.json`.
4. It runs the unit tests and the check again, and both must pass.

A passing run ends `verification.log` with `ALL CHECKS PASSED`. The log in this folder comes from one such run. Before the patches the 166 unit tests of the `qubes-core-admin` modules pass, and after them 171 pass, the five new ones. The firewall tests go from 30 to 32. I also checked that each new unit test fails when only its fix is reverted.

## Not tested

The checks run the real modules with the libvirt, QubesDB, LVM and `nft` calls replaced by stand-ins. None of them ran in the dom0 of a Qubes OS system, in a real qube or against a real netvm, so the suspend, preload and startup fixes are not shown on a live system. In the core-admin test suite 105 tests fail and 24 error on this host, both before and after the patches. They depend on loop devices, libqubes-pure and other parts of a dom0 that this host lacks.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Finding the issues | Gemini 4 Neon |
| Patches, unit tests, checks, `verify.sh` and this page | Claude Sonnet 5.5 |
| Independent review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon found the issues and reviewed the patches, and Claude Sonnet 5.5 wrote the patches, tests, checks and this page, without hand checks.
