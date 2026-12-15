"""What does SendWorker see when the reader of its output goes away?

SendWorker.run() treats only a tar exit code of 2 or more as a write error.
This probe runs the same tar command line against (1) a pipe whose read end
is closed, as when the target qube's qubes.Backup service has ended, and
(2) /dev/full, as when a local target is out of space, and prints the return
code asyncio reports for each.
"""

import asyncio
import os
import tempfile


async def tar_returncode(stdout, base_dir, name):
    proc = await asyncio.create_subprocess_exec(
        "tar", "-cO", "--posix", "-C", base_dir, name, stdout=stdout
    )
    return await proc.wait()


async def main():
    with tempfile.TemporaryDirectory() as base_dir:
        with open(os.path.join(base_dir, "chunk"), "wb") as chunk:
            chunk.write(b"\0" * (1024 * 1024))
        read_fd, write_fd = os.pipe()
        os.close(read_fd)
        closed_pipe = await tar_returncode(write_fd, base_dir, "chunk")
        os.close(write_fd)
        with open("/dev/full", "wb") as full:
            dev_full = await tar_returncode(full, base_dir, "chunk")
    print("pipe without a reader: tar return code", closed_pipe)
    print("/dev/full: tar return code", dev_full)
    for label, code in (("pipe", closed_pipe), ("/dev/full", dev_full)):
        print(
            "SendWorker on {}: {}".format(
                label,
                "raises (retcode >= 2)"
                if code >= 2
                else "goes on to the next queue item (retcode < 2)",
            )
        )


asyncio.run(main())
