import asyncio
import sys

sys.path.insert(0, sys.argv[1])
import qubes.utils


async def main():
    log = []
    release = asyncio.Event()
    first_started = asyncio.Event()

    async def first():
        log.append("first: start")
        first_started.set()
        await release.wait()
        log.append("first: end")

    async def second():
        log.append("second: start")
        log.append("second: end")

    async def caller():
        await qubes.utils.async_shield(first())
        await qubes.utils.async_shield(second())
        log.append("caller: end")

    task = asyncio.create_task(caller())
    await asyncio.wait_for(first_started.wait(), 5)
    task.cancel()
    log.append("caller: cancelled while first() runs")
    await asyncio.wait_for(task, 5)
    log.append("caller: done, first() still running: %s" % (not release.is_set()))
    release.set()
    others = asyncio.all_tasks() - {asyncio.current_task()}
    await asyncio.wait_for(asyncio.gather(*others), 5)
    print("\n".join(log))


asyncio.run(main())
