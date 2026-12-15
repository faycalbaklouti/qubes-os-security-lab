# Tracker notes from the PR 274 revision (QubesOS/qubes-builderv2)

Two things noticed while revising https://github.com/QubesOS/qubes-builderv2/pull/274. Neither crosses a security boundary and no user has reported either, so they stay here and are not part of the PR. Code read at `main` `12fc331b832e7384ceeba902a2af6978464857cc`.

## 1. The container executor merges into an existing copy-out destination and keeps symlinks as they are

`ContainerExecutor.copy_out()` (`qubesbuilder/executors/container.py:140-157`) runs `docker cp` or `podman cp` with the destination directory. When `<dst>/<name>` already exists as a directory, the copy is merged into it, so files that the new copy no longer has stay behind (the Qubes executor removes the old copy first). Symlinks inside the copied tree are kept as they are, including absolute ones and ones that point outside the tree, and a later reader of that tree follows them on the builder host.

How to see it: copy out a directory twice from a container, the second time without one of its files; the file is still in the destination. The earlier PR head showed both with rootless podman 4.9.3 (`podman-container-e2e.log` in the published proof `proofs/QubesOS__qubes-builderv2__copy-out-isolation/`).

Why no PR: the containers run with `privileged=True` (`container.py:227-234`), so the container executor is no isolation boundary, and the stale-file case only matters for rebuilds that remove files. Non-security submissions are stopped (user, 14 Dec).

## 2. A filesystem error during copy-out leaves the disposable running

`LinuxQubesExecutor.run()` cleans up its disposable on `subprocess.CalledProcessError` and `ExecutorError` only (`qubesbuilder/executors/qubes.py:361-367`), and the CLI runs its cleanup callbacks only after an interrupt (`qubesbuilder/cli/cli_base.py:123-130`). An `OSError` raised on the builder side of a copy-out therefore leaves the disposable running until someone kills it. On `main` the removal of the older copy (`os.remove()` or `shutil.rmtree()` at `qubes.py:119-125`) can raise it, for example when the destination isn't writable.

A disposable can cause it itself: if it sends the requested directory with mode 0555, the first copy-out works, and the next copy-out of the same name fails in `shutil.rmtree()` with `PermissionError` and leaves that disposable running. Shown on Qubes OS 4.3.2 with stock `main` 12fc331 (lane RESUBMIT-CODE-builderv2, `run-regress-stock.log`, "read-only directory, copy-out 2"). The PR 274 revision doesn't add to it: its new staging steps turn their `OSError` into `ExecutorError`, and it leaves the older-copy removal as it is.

How to see it: run a copy-out through `LinuxQubesExecutor.run()` whose command creates the requested directory and runs `chmod 555` on it, twice with the same destination; the second call raises `PermissionError` and `qvm-ls` still lists its disposable as running.

A possible fix is to add `OSError` to the exceptions after which `run()` cleans up, or to remove the older copy with an error handler that restores write permission. Either changes behaviour outside PR 274, so it is its own change. No security boundary is crossed: the disposable that stays running is the one that was already compromised, and it keeps only what it had during its stage.
