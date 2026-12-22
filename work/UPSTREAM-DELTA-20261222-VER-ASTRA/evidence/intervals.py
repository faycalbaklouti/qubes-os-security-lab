from unittest.mock import patch

from probe import Request, add, api, app, clock, d0, dom0, new, qa, reset, state


async def sample() -> None:
    request = Request(dom0)
    task = api.asyncio.create_task(request.vm_stats())
    try:
        for _ in range(3):
            await api.asyncio.sleep(0)
            clock.now += 1
        events = [call.args[1] for call in request.send_event.call_args_list]
        print("actual scheduler", app.stats_interval, events)
        assert events == ["connection-established"] + ["vm-stats"] * 3
    finally:
        task.cancel()
        await task


with patch.object(qa, "time", clock):
    for delay in (3, 0, -1):
        reset()
        add(d0, b"Domain-0")
        app.stats_interval = delay
        try:
            app.host.get_vm_stats()
            app.host.get_vm_stats()
        except ZeroDivisionError:
            assert new and delay <= 0
            print("independent", delay, "ZeroDivisionError")
        else:
            assert not new or delay > 0
            print("independent", delay, "OK")
        reset()
        add(d0, b"Domain-0")
        try:
            print("frozen CurrentState", delay, state(dom0))
        except ZeroDivisionError:
            assert new and delay <= 0
            print("frozen CurrentState", delay, "ZeroDivisionError")
        if delay <= 0:
            reset()
            add(d0, b"Domain-0")
            api.asyncio.run(sample())
