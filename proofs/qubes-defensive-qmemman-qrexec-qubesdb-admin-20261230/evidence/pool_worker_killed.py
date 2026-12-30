"""
Shows what multiprocessing.Pool does when a worker is killed by a signal
while it runs a task, as qubes-vm-update's worker processes can be by the
out-of-memory killer.

The task never completes, no callback runs and Pool.join() does not return.
A fix that only reacts to finished tasks, such as an error callback or a
check of AsyncResult.ready(), therefore does not help.

Exit status 0 means the behaviour described above was observed.
"""

import multiprocessing
import os
import signal
import threading

WAIT = 5


def killed():
    os.kill(os.getpid(), signal.SIGKILL)


def fine():
    return "done"


def main():
    callbacks = []
    pool = multiprocessing.Pool(1)
    lost = pool.apply_async(
        killed, error_callback=lambda exc: callbacks.append(exc)
    )
    later = pool.apply_async(fine)
    print("task of the killed worker finished:", lost.wait(WAIT) or lost.ready())
    print("a later task finished:", later.get(WAIT))
    print("error callback calls:", len(callbacks))
    pool.close()
    joiner = threading.Thread(target=pool.join, daemon=True)
    joiner.start()
    joiner.join(WAIT)
    print("Pool.join() returned:", not joiner.is_alive())
    observed = not lost.ready() and not callbacks and joiner.is_alive()
    os._exit(0 if observed else 1)


if __name__ == "__main__":
    main()
