#!/usr/bin/python3
# dom0: print the device-attach:usb and device-detach:usb events of one qube
import asyncio
import sys
import time

import qubesadmin
import qubesadmin.events

front = sys.argv[1]
app = qubesadmin.Qubes()
dispatcher = qubesadmin.events.EventsDispatcher(app)


def handler(subject, event, **kwargs):
    if str(subject) == front:
        where = kwargs.get("port", kwargs.get("device", ""))
        print("%.3f %s %s %s" % (time.time(), subject, event, where), flush=True)


dispatcher.add_handler("device-attach:usb", handler)
dispatcher.add_handler("device-detach:usb", handler)
asyncio.run(dispatcher.listen_for_events())
