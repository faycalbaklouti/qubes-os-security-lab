#!/usr/bin/python3
"""Live driver for the Qubes Devices tray widget code (qui-devices), lane EXP-U14-VER-R2.

Creates the installed DevicesTray class in the user's XFCE session with a real
qubesadmin events connection to qubesd, exactly as qui-devices' main() does, under
a separate application id (the stock widget in the panel keeps running). The
scenario then runs ordinary CLI commands and prints what the widget object lists
as attach targets after the resulting qubesd events have arrived.

usage: t03.py <scenario>
"""
import asyncio
import functools
import hashlib
import subprocess
import sys
import traceback

import qui.devices.device_widget as dw
from qui.devices import backend

import qubesadmin
import qubesadmin.events

SCENARIO = sys.argv[1]
EVENTS = []


def say(*a):
    print(*a, flush=True)


async def sh(*cmd):
    """Run a CLI command in a worker thread while the widget keeps handling events."""
    loop = asyncio.get_running_loop()
    proc = await loop.run_in_executor(
        None,
        functools.partial(
            subprocess.run, cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT, check=False,
        ),
    )
    say(f"  $ {' '.join(cmd)}    [exit {proc.returncode}]")
    for line in proc.stdout.decode(errors="replace").strip().splitlines()[-4:]:
        say(f"      {line}")
    await asyncio.sleep(4)  # let the qubesd events reach the widget
    return proc.returncode


def state(tray, label, names):
    tmpl = sorted(v.name for v in tray.dispvm_templates)
    vms = sorted(v.name for v in tray.vms)
    say(f"  widget state {label}:")
    say(f"      'attach to new disposable' templates: {tmpl}")
    say(f"      running attach targets: {vms}")
    for n in names:
        say(
            f"      {n}: in templates={n in tmpl} in targets={n in vms}"
        )
    seen = [e for e in EVENTS if any(n in e for n in names)]
    say(f"      qubesd events received since last check: {seen}")
    EVENTS.clear()


def log_event(subject, event, **kwargs):
    if event.startswith(("domain-add", "domain-delete", "domain-pre-delete",
                         "property-set:template_for_dispvms",
                         "domain-feature-set:internal",
                         "domain-feature-delete:internal", "domain-unpaused",
                         "domain-shutdown")):
        extra = {k: str(v) for k, v in kwargs.items()}
        EVENTS.append(f"{event} subject={subject} {extra}")


async def sc_new_dvm(tray):
    """qubes-issues#10754 steps: create a qube, then make it a disposable template."""
    n = "e2e-u14-dvm1"
    state(tray, "at start", [n])
    await sh("qvm-create", "--class", "AppVM", "--template", "fedora-44-xfce",
             "--label", "gray", n)
    state(tray, "after qvm-create", [n])
    await sh("qvm-prefs", n, "template_for_dispvms", "True")
    state(tray, "after template_for_dispvms=True", [n])
    await sh("qvm-prefs", n, "template_for_dispvms", "False")
    state(tray, "after template_for_dispvms=False", [n])
    await sh("qvm-prefs", n, "template_for_dispvms", "True")
    state(tray, "after template_for_dispvms=True again", [n])


async def sc_issue_10754(tray):
    """qubes-issues#10754 with what a user does next: start the new template once,
    and remove a template."""
    n, m = "e2e-u14-dvm3", "e2e-u14-dvm4"
    create = ("qvm-create", "--class", "AppVM", "--template", "fedora-44-xfce",
              "--label", "gray", "--property", "netvm=", "--property", "memory=400",
              "--property", "maxmem=400", "--property", "qrexec_timeout=600")
    await sh(*create, n)
    await sh("qvm-prefs", n, "template_for_dispvms", "True")
    state(tray, "after creating the template (never started)", [n])
    await sh("qvm-start", n)
    await sh("qvm-shutdown", "--wait", n)
    state(tray, "after starting it once and shutting it down", [n])
    await sh(*create, m)
    await sh("qvm-prefs", m, "template_for_dispvms", "True")
    state(tray, "after creating a second template (never started)", [m])
    await sh("qvm-remove", "-f", m)
    state(tray, "after removing the second template", [m])
    await sh("qvm-remove", "-f", n)
    state(tray, "after removing the first template", [n])


async def sc_preload(tray):
    """Request a disposable while a preloaded one is waiting, and look for it among
    the attach targets while it is in use."""
    fresh = qubesadmin.Qubes()
    pre = sorted(
        vm.name for vm in fresh.domains
        if vm.klass == "DispVM" and vm.features.get("internal", None)
    )
    say(f"  disposables marked internal (preloaded) before the request: {pre}")
    state(tray, "at start", pre)
    cmd = ["qvm-run", "-p", "--dispvm=default-dvm", "sleep 40"]
    say(f"  $ {' '.join(cmd)} &")
    proc = subprocess.Popen(
        cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT
    )
    await asyncio.sleep(20)
    fresh = qubesadmin.Qubes()
    for name in pre:
        try:
            vm = fresh.domains[name]
            say(
                f"  {name} 20 s after the request: power state {vm.get_power_state()}, "
                f"internal={vm.features.get('internal', None)}"
            )
        except Exception as ex:  # pylint: disable=broad-except
            say(f"  {name}: {type(ex).__name__}: {ex}")
    state(tray, "20 s after the request (the disposable is in use)", pre)
    loop = asyncio.get_running_loop()
    await loop.run_in_executor(None, proc.wait)
    say(f"  qvm-run finished with exit {proc.returncode}")
    await asyncio.sleep(8)
    state(tray, "after the disposable was closed", pre)


async def sc_settings_dvm(tray):
    """qubes-issues#10754 as written: create a qube, then tick "Disposable template"
    in its Qube Settings window (t05.py drives the installed window in this session)."""
    n = "e2e-u14-dvm5"
    state(tray, "at start", [n])
    await sh("qvm-create", "--class", "AppVM", "--template", "fedora-44-xfce",
             "--label", "gray", "--property", "netvm=", n)
    state(tray, "after qvm-create", [n])
    await sh("python3", "/home/user/exp-u14-r2/t05.py", n)
    state(tray, "after 'Disposable template' was ticked in Qube Settings and OK pressed", [n])
    await sh("qvm-remove", "-f", n)
    state(tray, "after removing it", [n])


async def sc_clone_dvm(tray):
    """Clone an existing disposable template."""
    n = "e2e-u14-dvm2"
    state(tray, "at start", [n, "default-dvm"])
    await sh("qvm-clone", "default-dvm", n)
    state(tray, "after qvm-clone default-dvm", [n, "default-dvm"])


async def sc_refused_delete(tray):
    """Try to remove a disposable template that another qube still uses."""
    n = "e2e-u14-dvm1"
    await sh("qvm-prefs", "e2e-u14-a", "default_dispvm", n)
    state(tray, "before the removal attempt", [n])
    await sh("qvm-remove", "-f", n)
    await sh("qvm-check", n)
    state(tray, "after the refused removal", [n])
    await sh("qvm-prefs", "--default", "e2e-u14-a", "default_dispvm")
    await sh("qvm-remove", "-f", n)
    await sh("qvm-check", n)
    state(tray, "after the real removal", [n])


async def sc_internal_set(tray):
    """Mark a running, listed qube as internal, then clear the mark."""
    n = "e2e-u14-back"
    state(tray, "at start (qube running, not internal)", [n])
    await sh("qvm-features", n, "internal", "1")
    state(tray, "after internal=1", [n])
    await sh("qvm-features", "--unset", n, "internal")
    state(tray, "after internal unset", [n])


async def sc_internal_unset(tray):
    """The qube is internal when the widget starts; clear the mark."""
    n = "e2e-u14-back"
    state(tray, "at start (qube running, internal=1)", [n])
    await sh("qvm-features", "--unset", n, "internal")
    state(tray, "after internal unset", [n])
    await sh("qvm-features", n, "internal", "1")
    state(tray, "after internal=1", [n])
    await sh("qvm-features", n, "internal", "")
    state(tray, "after internal='' (empty value)", [n])
    await sh("qvm-features", "--unset", n, "internal")


async def sc_eq(tray):
    """Two block devices with the same description on different ports."""
    devs = sorted(tray.devices.values(), key=lambda d: d.id_string)
    for d in devs:
        say(f"      {d.id_string}  name={d.name!r}")
    for i, a in enumerate(devs):
        for b in devs[i + 1:]:
            if a.name == b.name:
                say(
                    f"  same name, different ids: {a.id_string} vs {b.id_string}: "
                    f"a == b is {a == b}; hash equal: {hash(a) == hash(b)}"
                )


SCENARIOS = {
    "new-dvm": sc_new_dvm,
    "clone-dvm": sc_clone_dvm,
    "settings-dvm": sc_settings_dvm,
    "preload": sc_preload,
    "issue-10754": sc_issue_10754,
    "refused-delete": sc_refused_delete,
    "internal-set": sc_internal_set,
    "internal-unset": sc_internal_unset,
    "eq": sc_eq,
}


async def run(tray):
    await asyncio.sleep(3)  # events connection up
    try:
        await SCENARIOS[SCENARIO](tray)
    except Exception:  # pylint: disable=broad-except
        say("  DRIVER EXCEPTION:")
        say(traceback.format_exc())


def main():
    for mod in (dw, backend):
        with open(mod.__file__, "rb") as fh:
            digest = hashlib.sha256(fh.read()).hexdigest()[:16]
        say(f"  code under test: {mod.__file__} sha256={digest}")
    qapp = qubesadmin.Qubes()
    dispatcher = qubesadmin.events.EventsDispatcher(qapp)
    tray = dw.DevicesTray("org.qubes.e2e.expu14ver.Devices", qapp, dispatcher)
    tray.widget_icon.set_visible(False)
    dispatcher.add_handler("*", log_event)
    loop = asyncio.new_event_loop()
    asyncio.set_event_loop(loop)
    listener = loop.create_task(dispatcher.listen_for_events())
    scenario = loop.create_task(run(tray))
    done, _pending = loop.run_until_complete(
        asyncio.wait([listener, scenario], return_when=asyncio.FIRST_COMPLETED)
    )
    if listener in done:
        say("  events listener stopped early:")
        try:
            listener.result()
        except Exception:  # pylint: disable=broad-except
            say(traceback.format_exc())
    say("  driver finished")


if __name__ == "__main__":
    main()
