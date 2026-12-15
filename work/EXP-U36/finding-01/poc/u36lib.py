# EXP-U36 lab helper: state snapshots of a qube through the Admin API, as dom0 sees it.
import json
import subprocess
import sys
import time

import qubesadmin
import qubesadmin.exc

app = qubesadmin.Qubes()
PROPS = (
    "template", "active_template", "default_dispvm", "netvm", "kernel", "kernelopts", "vcpus",
    "memory", "maxmem", "default_user", "qrexec_timeout", "shutdown_timeout", "virt_mode",
    "management_dispvm", "allowed_reboots", "template_for_dispvms", "auto_cleanup", "klass",
)


def now():
    return time.strftime("%H:%M:%S", time.gmtime())


def log(*a):
    print("[%s]" % now(), *a, flush=True)


def sh(cmd, timeout=300):
    p = subprocess.run(cmd, shell=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
    return p.returncode, p.stdout.decode(errors="replace").strip()


def run(cmd, timeout=300):
    rc, out = sh(cmd, timeout)
    log("$ %s\n   rc=%d %s" % (cmd, rc, out.replace("\n", "\n   ")))
    return rc, out


def call(dest, method, arg=None, payload=None):
    try:
        r = app.qubesd_call(dest, method, arg, payload)
        return "OK " + r.decode(errors="replace")
    except Exception as e:  # the exception text is the observation
        return "ERR %s: %s" % (type(e).__name__, e)


def state(name):
    app.domains.clear_cache()
    d = {}
    try:
        vm = app.domains[name]
    except KeyError:
        return {"missing": True}
    for p in PROPS:
        try:
            d[p] = str(getattr(vm, p))
            if vm.property_is_default(p):
                d[p] += " (D)"
        except qubesadmin.exc.QubesNoSuchPropertyError:
            continue
        except Exception as e:
            d[p] = "ERR %s" % type(e).__name__
    d["power"] = vm.get_power_state()
    d["tags"] = sorted(vm.tags)
    d["features_own"] = dict(vm.features.items())
    for feat in ("exp-probe", "whonix-ws", "whonix-gw", "os-distribution", "template-name"):
        a = call(name, "admin.vm.feature.CheckWithTemplate", feat)
        b = call(name, "admin.vm.feature.CheckWithTemplate", feat + "+deferred")
        if a.startswith("ERR") and b.startswith("ERR"):
            continue
        d["cwt:" + feat] = {"active": a, "deferred": b}
    try:
        d["root_source"] = str(vm.volumes["root"].source)
        d["root_vid"] = str(vm.volumes["root"].vid)
    except Exception as e:
        d["root_source"] = "ERR %s" % type(e).__name__
    return d


def show(label, name):
    log("STATE %s %s: %s" % (label, name, json.dumps(state(name), sort_keys=True)))


def invm(name, cmd, timeout=120, user="root"):
    rc, out = sh("timeout %d qvm-run --no-gui -p -u %s %s %s 2>&1" % (timeout, user, name, json.dumps(cmd)), timeout + 20)
    log("IN %s $ %s -> rc=%d %s" % (name, cmd, rc, out.replace("\n", " | ")))
    return rc, out


def journal(since, pattern=None, unit="qubesd"):
    cmd = "journalctl -u %s --since '%s' --no-pager -o short-iso 2>&1" % (unit, since)
    if pattern:
        cmd += " | grep -E '%s'" % pattern
    rc, out = sh(cmd + " | tail -60")
    log("JOURNAL %s since %s:\n   %s" % (unit, since, out.replace("\n", "\n   ")))
    return out


def header(title):
    rc, bid = sh("cat /proc/sys/kernel/random/boot_id")
    rc, pk = sh("rpm -q qubes-core-dom0 qubes-core-admin-addon-whonix | tr '\\n' ' '")
    log("==== %s | dom0 boot_id=%s | %s| nested lab, KSM on at L0" % (title, bid, pk))
