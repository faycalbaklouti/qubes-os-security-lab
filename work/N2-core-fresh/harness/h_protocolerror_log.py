#!/usr/bin/env python3
"""N2 harness: how much qubesd logs for one failing qube-originated call, on the
pre (e27c86b6) and post (d6f47cb4) trees.

Drives the real qubes.api.QubesDaemonProtocol.respond() with the real
qubes.api.misc.QubesMiscAPI handler. The "qube" is a mock; only its QubesDB
answers are fake. Log output goes through qubes.log.Formatter-like plain
formatting (logging default formatter with traceback), as qubesd writes to
stderr/journal one line per text line.
"""
import asyncio
import io
import json
import logging
import sys
import unittest.mock

import qubes.api
import qubes.api.misc
import qubes.exc


def run(method, payload, qdb):
    stream = io.StringIO()
    handler = logging.StreamHandler(stream)
    handler.setFormatter(logging.Formatter("%(levelname)s: %(message)s"))
    log = logging.getLogger("n2.app")
    log.handlers[:] = [handler]
    log.propagate = False
    log.setLevel(logging.INFO)

    src = unittest.mock.NonCallableMagicMock()
    src.name = "untrusted-qube"
    src.untrusted_qdb.read.side_effect = qdb.get
    src.untrusted_qdb.list.side_effect = lambda prefix: [
        k for k in qdb if k.startswith(prefix)
    ]
    dom0 = unittest.mock.NonCallableMagicMock()
    dom0.name = "dom0"
    dom0.klass = "AdminVM"
    app = unittest.mock.NonCallableMagicMock()
    app.log = log
    domains = {"untrusted-qube": src, "dom0": dom0}
    app.domains.__getitem__.side_effect = domains.__getitem__
    app.domains.__contains__.side_effect = domains.__contains__

    proto = qubes.api.QubesDaemonProtocol(qubes.api.misc.QubesMiscAPI, app=app)
    transport = unittest.mock.Mock()
    proto.transport = transport
    sent = []
    proto.send_exception = lambda exc: sent.append(type(exc).__name__)

    async def go():
        await proto.respond(
            b"untrusted-qube", method, b"dom0", b"", untrusted_payload=payload
        )

    asyncio.run(go())
    text = stream.getvalue()
    return {
        "method": method.decode(),
        "log_lines": len(text.splitlines()),
        "log_bytes": len(text),
        "exception_sent_to_client": sent,
        "transport_aborted": transport.abort.called,
        "features_request_fired": src.fire_event_async.called,
        "app_saved": app.save.called,
        "log_text": text,
    }


cases = [
    run(b"qubes.NotifyUpdates", b"not-a-number", {}),
    run(
        b"qubes.NotifyTools",
        b"",
        {"/qubes-tools/qrexec": b"1", "/qubes-tools/gui": b"\xfe\x01"},
    ),
    run(b"qubes.FeaturesRequest", b"", {"/features-request/x": b"\xff"}),
]
json.dump(cases, sys.stdout, indent=1)
print()
