# admin.Events listener using the installed qubesadmin EventsDispatcher (same code path as qvm-start-daemon and qui-*)
import asyncio, time, sys
import qubesadmin, qubesadmin.events
app = qubesadmin.Qubes()
d = qubesadmin.events.EventsDispatcher(app)
def h(subject, event, **kw):
    if event.startswith('domain-feature') or event in ('features-request', 'domain-start', 'domain-shutdown', 'domain-spawn', 'connection-established', 'domain-pre-start') :
        kw = {k: (v if len(v) < 60 else '<%d bytes>' % len(v)) for k, v in kw.items()}
        print(time.strftime('%H:%M:%S'), 'EVENT', subject, event, kw, flush=True)
d.add_handler('*', h)
try:
    asyncio.run(d.listen_for_events())
except BaseException as e:
    print(time.strftime('%H:%M:%S'), 'LISTENER DIED:', type(e).__name__, e, flush=True)
    raise
