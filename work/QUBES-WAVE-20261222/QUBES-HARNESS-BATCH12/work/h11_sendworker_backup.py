#!/usr/bin/env python3
import asyncio
import os
import signal
import sys
import tempfile

TREES = "<lanes>/qubeswave/trees"


def pid_alive(pid: int) -> bool:
    try:
        os.kill(pid, 0)
        with open(f"/proc/{pid}/stat") as f:
            state = f.read().split(") ")[1].split()[0]
        return state != "Z"
    except OSError:
        return False


async def run_for_tree(rel: str):
    tree = f"{TREES}/{rel}/qubes-core-admin"
    print(f"\n================ TREE: {rel} ({tree}) ================")
    for m in list(sys.modules):
        if m == "qubes" or m.startswith("qubes."):
            del sys.modules[m]
    sys.path.insert(0, tree)
    try:
        import qubes.backup as qb

        with tempfile.TemporaryDirectory(prefix=f"h11_{rel}_") as td:
            chunk1 = os.path.join(td, "chunk1.bin")
            with open(chunk1, "wb") as f:
                f.write(b"A" * (512 * 1024))

            r_fd, w_fd = os.pipe()
            os.close(r_fd)
            q = asyncio.Queue()
            await q.put("chunk1.bin")
            await q.put(qb.QUEUE_FINISHED)
            worker = qb.SendWorker(q, td, w_fd)
            raised = None
            try:
                await worker.run()
            except Exception as e:
                raised = f"{type(e).__name__}: {e}"
            os.close(w_fd)
            chunk1_deleted = not os.path.exists(chunk1)
            print(f"[11A-SIGPIPE] raised={raised} chunk1_deleted_as_success={chunk1_deleted}")

            chunk2 = os.path.join(td, "chunk2.bin")
            with open(chunk2, "wb") as f:
                f.write(b"B" * (4 * 1024 * 1024))
            r2, w2 = os.pipe()
            q2 = asyncio.Queue()
            await q2.put("chunk2.bin")
            await q2.put(qb.QUEUE_FINISHED)

            spawned_procs = []
            orig_cse = asyncio.create_subprocess_exec

            async def track_cse(*args, **kwargs):
                p = await orig_cse(*args, **kwargs)
                spawned_procs.append(p)
                return p

            asyncio.create_subprocess_exec = track_cse
            try:
                worker2 = qb.SendWorker(q2, td, w2)
                task = asyncio.create_task(worker2.run())
                while not spawned_procs:
                    await asyncio.sleep(0.01)
                await asyncio.sleep(0.05)
                tar_proc = spawned_procs[0]
                alive_before = pid_alive(tar_proc.pid)
                task.cancel()
                cancelled = False
                try:
                    await task
                except asyncio.CancelledError:
                    cancelled = True
                await asyncio.sleep(0.05)
                alive_after_cancel = pid_alive(tar_proc.pid)
                print(
                    f"[11B-CANCEL-LEAK] tar_pid={tar_proc.pid} cancelled={cancelled} "
                    f"alive_before={alive_before} alive_after_cancel={alive_after_cancel}"
                )
                try:
                    tar_proc.kill()
                    await tar_proc.wait()
                except ProcessLookupError:
                    pass
            finally:
                asyncio.create_subprocess_exec = orig_cse
                os.close(r2)
                os.close(w2)
    finally:
        sys.path.remove(tree)


async def main():
    await run_for_tree("r44")
    await run_for_tree("r43")


if __name__ == "__main__":
    asyncio.run(main())
