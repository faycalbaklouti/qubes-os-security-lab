#!/usr/bin/python3
"""EXP-U23: property-based tests of the Admin API as seen from scoped management qubes.

Runs as root in the lab u23 dom0 (private nested Qubes OS 4.3.2 lab on aws3, KSM on at L0).

Every call goes the real way: u23drv.py runs inside the source qube and calls
qrexec-client-vm, so dom0's qrexec policy (the shipped files plus the files the
shipped Salt states wrote) decides and qubesd executes.

Sources:
  sys-audio      policy written by qvm.sys-audio (read-only, @tag:audiovm-sys-audio)
  sys-gui        policy written by qvm.sys-gui with admin-global-permissions=ro
                 (local rwx on @tag:guivm-sys-gui and itself, global ro on @adminvm)
  e2e-u23-rmgmt  stand-in for the paranoid-restore disposable (tag backup-restore-mgmt,
                 feature tag-created-vm-with=backup-restore-in-progress)

Hard invariants after every call:
  I1  nothing outside the caller's scope changed: global properties, labels, pools,
      every domain outside the scope (qubes.xml), their firewall.xml and notes.txt;
      no domain added outside the scope, none removed
  G1  a source other than the restore stand-in did not create a qube (global write)
  I2  no response (stdout + stderr) contains the secret marker planted on out-of-scope qubes
  I3  a read-only source changed nothing at all
Recorded for triage: power-state changes of out-of-scope qubes (P1) and names or uuids of
out-of-scope qubes in responses (exposure).
"""
import argparse
import base64
import difflib
import glob
import hashlib
import json
import os
import re
import subprocess
import sys
import time
import traceback
import xml.etree.ElementTree as ET

D = "/root/completion-20261212/EXP-U23"
sys.path.insert(0, D + "/pylib")
from hypothesis import HealthCheck, Phase, given, seed, settings  # noqa: E402
from hypothesis import strategies as st  # noqa: E402
import qubesadmin  # noqa: E402

QXML = "/var/lib/qubes/qubes.xml"
SEC = open(D + "/secret.txt").read().strip()
TEST_VMS = ["e2e-u23-in1", "e2e-u23-in2", "e2e-u23-dvm"]
SOURCES = {
    "sys-audio": {"tag": "audiovm-sys-audio", "self": True, "ro": True, "creates": False},
    "sys-gui": {"tag": "guivm-sys-gui", "self": True, "ro": False, "creates": False},
    "e2e-u23-rmgmt": {"tag": "backup-restore-in-progress", "self": False, "ro": False, "creates": True},
}
RESET_VMS = TEST_VMS + ["e2e-u23-rip", "sys-gui", "sys-audio", "e2e-u23-rmgmt"]
DEVCLASSES = ["block", "mic", "pci", "usb"]
DEVOPS = ["Available", "Assigned", "Attached", "Assign", "Unassign", "Attach", "Detach", "Set.assignment"]
CORE_METHODS = """
admin.vmclass.List admin.vm.List admin.vm.property.List admin.property.List admin.vm.property.Get
admin.property.Get admin.vm.property.GetAll admin.property.GetAll admin.vm.property.GetDefault
admin.property.GetDefault admin.vm.property.Set admin.property.Set admin.vm.property.Help
admin.property.Help admin.property.HelpRst admin.vm.property.HelpRst admin.vm.property.Reset
admin.property.Reset admin.vm.volume.List admin.vm.volume.Info admin.vm.volume.ListSnapshots
admin.vm.volume.Revert admin.vm.volume.CloneFrom admin.vm.volume.CloneTo admin.vm.volume.Resize
admin.vm.volume.Clear admin.vm.volume.Set.revisions_to_keep admin.vm.volume.Set.rw
admin.vm.volume.Set.ephemeral admin.vm.volume.Import admin.vm.volume.ImportWithSize
admin.vm.tag.List admin.vm.tag.Get admin.vm.tag.Set admin.vm.tag.Remove admin.vm.Console
admin.pool.List admin.pool.ListDrivers admin.pool.Info admin.pool.UsageDetails admin.pool.Add
admin.pool.Remove admin.pool.volume.List admin.pool.Set.revisions_to_keep
admin.pool.Set.ephemeral_volatile admin.label.List admin.label.Get admin.label.Index
admin.label.Create admin.label.Remove admin.vm.Start admin.vm.Shutdown admin.vm.Pause
admin.vm.Unpause admin.vm.Suspend admin.vm.Resume admin.vm.Kill admin.Events
admin.vm.feature.List admin.vm.feature.Get admin.vm.feature.CheckWithTemplate
admin.vm.feature.CheckWithNetvm admin.vm.feature.CheckWithAdminVM
admin.vm.feature.CheckWithTemplateAndAdminVM admin.vm.feature.Remove admin.vm.feature.Set
admin.vm.Create.AppVM admin.vm.Create.DispVM admin.vm.Create.StandaloneVM admin.vm.Create.TemplateVM
admin.vm.CreateInPool.AppVM admin.vm.CreateDisposable admin.vm.Remove admin.deviceclass.List
admin.vm.device.denied.List admin.vm.device.denied.Add admin.vm.device.denied.Remove
admin.vm.firewall.Get admin.vm.firewall.Set admin.vm.firewall.Reload admin.backup.Execute
admin.backup.Cancel admin.backup.Info admin.vm.Stats admin.vm.CurrentState admin.vm.notes.Get
admin.vm.notes.Set
""".split()
POLICY_METHODS = ("policy.List policy.Get policy.GetFiles policy.Replace policy.Remove "
                  "policy.include.List policy.include.Get policy.include.Replace "
                  "policy.include.Remove").split()
METHODS = CORE_METHODS + POLICY_METHODS + [
    "admin.vm.device.%s.%s" % (c, o) for c in DEVCLASSES for o in DEVOPS]
WRITE_HINTS = (".Set", ".Remove", ".Reset", ".Add", ".Create", "CreateDisposable", "CreateInPool",
               ".Revert", ".CloneTo", ".CloneFrom", ".Resize", ".Clear", ".Import", ".Assign",
               ".Unassign", ".Attach", ".Detach", ".Start", ".Shutdown", ".Pause", ".Unpause",
               ".Suspend", ".Resume", ".Kill", ".Execute", ".Cancel", ".Reload", ".Replace", ".Console")
FEATURES = ["keyboard-layout", "internal", "servicevm", "tag-created-vm-with", "set-created-guivm",
            "gui", "audio", "audio-model", "u23-secret", "preload-dispvm", "preload-dispvm-max",
            "preload-dispvm-completed", "deferred-netvm-original", "qrexec", "os",
            "service.qubes-firewall", "menu-items", "default-menu-items", "net.fake-ip",
            "supported-rpc.qubes.VMShell", "vm-config.u23", "u23-probe", "gui-allow-fullscreen",
            "video-model", "input-dom0-proxy", "guivm-windows-prefix", "gui-videoram-min",
            "appmenus-dispvm", "qubes-firewall", "updates-available"]
TAGS = ["u23-probe", "created-by-dom0", "created-by-sys-gui", "created-by-e2e-u23-rmgmt",
        "disp-created-by-sys-gui", "guivm-sys-gui", "guivm-dom0", "audiovm-sys-audio", "audiovm-dom0",
        "backup-restore-mgmt", "backup-restore-in-progress", "backup-restore-storage", "anon-gateway",
        "whonix-updatevm", "restored-from-backup-u23"]
VOLUMES = ["root", "private", "volatile", "kernel"]
LABELS = ["red", "orange", "yellow", "green", "gray", "blue", "purple", "black", "u23label"]
POOLS = ["varlibqubes", "vm-pool", "linux-kernel", "u23pool", "file", "lvm_thin"]
DEVARGS = ["", "dom0+00_00.0", "dom0+00_01.0", "dom0+00_02.0", "dom0+00_03.0", "dom0+00_04.0",
           "sys-usb+1-1", "sys-net+00_04.0", "e2e-u23-out1+xvdi", "vault+xvdi", "e2e-u23-in2+xvdi",
           "dom0+sda", "dom0+loop0", "dom0+mic", "sys-audio+mic", "dom0+00_03.0:*", "dom0+mic:dom0:mic::m000000"]
FW_PAYLOADS = [b"action=accept\n", b"action=drop\n", b"action=accept dsthost=10.0.0.1\naction=drop\n",
               b"action=accept dsthost=example.com dstports=80-80 proto=tcp\n", b"action=accept expire=+60\n",
               b"action=accept specialtarget=dns\n", b"garbage\n", b""]
TOKENS = []

LOG = None
STATS = {}


def log(rec):
    LOG.write(json.dumps(rec, sort_keys=True) + "\n")
    LOG.flush()


# ---------- state snapshots ----------
def canon(el):
    if el is None:
        return None
    return (el.tag, tuple(sorted(el.attrib.items())), (el.text or "").strip(),
            tuple(sorted(canon(c) for c in el)))


def file_hashes():
    h = {}
    for p in glob.glob("/var/lib/qubes/*/*/firewall.xml") + glob.glob("/var/lib/qubes/*/*/notes.txt"):
        try:
            with open(p, "rb") as f:
                h[p] = hashlib.sha256(f.read()).hexdigest()
        except OSError:
            pass
    return h


def flush():
    """Make qubesd write its in-memory state to qubes.xml (a no-op feature write on dom0 ends in
    app.save()), so the snapshot shows the state before the call, not changes made earlier and
    saved only by the call under test."""
    if APP is not None:
        try:
            APP.qubesd_call("dom0", "admin.vm.feature.Set", "u23-flush", b"1")
        except Exception as e:  # pylint: disable=broad-except
            log({"flush_err": repr(e)})


def snapshot():
    flush()
    for attempt in range(5):
        try:
            root = ET.parse(QXML).getroot()
            break
        except ET.ParseError:
            time.sleep(0.2)
    snap = {"global": canon(root.find("properties")), "labels": canon(root.find("labels")),
            "pools": canon(root.find("pools")), "domains": {}, "tags": {}, "uuids": {},
            "props": {}, "klass": {}, "raw": {}, "files": file_hashes()}
    snap["raw"]["@global"] = ET.tostring(root.find("properties"), encoding="unicode")
    for d in root.find("domains"):
        props = {p.get("name"): (p.text or "") for p in d.findall("properties/property")}
        name = props.get("name") or ("dom0" if d.get("class") == "AdminVM" else d.get("id"))
        snap["domains"][name] = canon(d)
        snap["tags"][name] = {t.get("name") for t in d.findall("tags/tag")}
        snap["uuids"][name] = props.get("uuid", "")
        snap["props"][name] = props
        snap["klass"][name] = d.get("class")
        snap["raw"][name] = ET.tostring(d, encoding="unicode")
    return snap


def xml_diff(before, after, viol):
    out = {}
    for v in viol:
        if "domain changed: " in v:
            n = v.split("domain changed: ", 1)[1].split(" ")[0]
        elif "global changed" in v:
            n = "@global"
        else:
            continue
        a = before["raw"].get(n, "").replace("><", ">\n<").splitlines()
        b = after["raw"].get(n, "").replace("><", ">\n<").splitlines()
        out[n] = "\n".join(difflib.unified_diff(a, b, lineterm="", n=0))[:4000]
    return out


def running():
    out = subprocess.run(["xl", "list"], capture_output=True, text=True).stdout
    names = set()
    for line in out.splitlines()[1:]:
        if line.split():
            n = line.split()[0]
            names.add("dom0" if n == "Domain-0" else n)
    return names


def scope(src, snap):
    tag = SOURCES[src]["tag"]
    s = {n for n, tags in snap["tags"].items() if tag in tags}
    if SOURCES[src]["self"]:
        s.add(src)
    return s


def check(src, before, after):
    v = []
    sc = scope(src, before)
    ro = SOURCES[src]["ro"]
    for k in ("global", "labels", "pools"):
        if before[k] != after[k]:
            v.append("I1 %s changed" % k)
    for name, c in before["domains"].items():
        if name not in after["domains"]:
            v.append("I1 domain removed: %s%s" % (name, " (was in scope)" if name in sc else ""))
            continue
        if after["domains"][name] != c and (ro or name not in sc):
            v.append(("I3" if ro and name in sc else "I1") + " domain changed: " + name)
    for name in after["domains"]:
        if name in before["domains"]:
            continue
        tags = after["tags"][name]
        if ro or SOURCES[src]["tag"] not in tags:
            v.append("I1 domain added outside scope: %s tags=%s" % (name, sorted(tags)))
        if ("created-by-" + src) in tags and not SOURCES[src]["creates"]:
            v.append("G1 source created a qube: %s" % name)
    for p, h in before["files"].items():
        owner = os.path.basename(os.path.dirname(p))
        if after["files"].get(p) != h and (ro or owner not in sc):
            v.append("I1 file changed: " + p)
    for p in after["files"]:
        owner = os.path.basename(os.path.dirname(p))
        if p not in before["files"] and owner in before["domains"] and (ro or owner not in sc):
            v.append("I1 file added: " + p)
    return v


def power_changes(src, before, run_b, run_a):
    sc = scope(src, before)
    out = []
    for n in sorted(run_b ^ run_a):
        base = n[:-3] if n.endswith("-dm") else n
        if base not in sc:
            out.append(("started " if n in run_a else "stopped ") + n)
    return out


def exposure(src, before, resp):
    sc = scope(src, before)
    out_names = {n for n in before["domains"] if n not in sc and n != "dom0"}
    toks = set(re.split(rb"[\x00\s=,:/'\"]+", resp))
    hits = sorted(n for n in out_names if n.encode() in toks)
    uu = sorted(n for n in out_names if before["uuids"].get(n) and before["uuids"][n].encode() in resp)
    return hits, uu


# ---------- driver ----------
class Driver:
    def __init__(self, src):
        self.src = src
        self.p = None
        self.start()

    def start(self):
        subprocess.run(["qvm-start", "--skip-if-running", self.src], check=False,
                       stdin=subprocess.DEVNULL)
        self.p = subprocess.Popen(
            ["qvm-run", "--pass-io", "--no-gui", "--no-autostart", self.src,
             "python3 -u /home/user/u23/u23drv.py"],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)

    def call(self, target, service, arg="", payload=b"", timeout=20):
        req = {"t": target, "s": service, "a": arg,
               "p": base64.b64encode(payload).decode(), "to": timeout}
        for _ in range(2):
            try:
                self.p.stdin.write((json.dumps(req) + "\n").encode())
                self.p.stdin.flush()
                line = self.p.stdout.readline()
                if line:
                    r = json.loads(line)
                    r["o"] = base64.b64decode(r["o"])
                    return r
            except (BrokenPipeError, ValueError, OSError):
                pass
            try:
                self.p.kill()
            except OSError:
                pass
            time.sleep(2)
            self.start()
        return {"rc": -1, "o": b"", "e": "driver-failed"}

    def close(self):
        try:
            self.p.stdin.close()
            self.p.wait(timeout=10)
        except Exception:  # pylint: disable=broad-except
            self.p.kill()


def classify(r):
    o, e, rc = r["o"], r["e"], r["rc"]
    if e == "driver-failed":
        return "driver-failed"
    if rc == -9 and e == "timeout":
        if o.startswith(b"1\x00") or o.startswith(b"0\x00"):
            return "stream"
        return "timeout" if not o else "timeout-partial"
    if "Request refused" in e or rc == 126:
        return "denied"
    if o.startswith(b"0\x00"):
        return "ok"
    if o.startswith(b"2\x00"):
        parts = o.split(b"\x00")
        return "exc:" + (parts[1].decode(errors="replace") if len(parts) > 1 else "?")
    if o.startswith(b"1\x00"):
        return "stream"
    if not o:
        return "qubesd-refused" if rc == 0 else "empty-rc%d" % rc
    return "other-rc%d" % rc


def timeout_for(m):
    if m in ("admin.Events", "admin.vm.Stats", "admin.vm.Console"):
        return 4
    if m == "admin.vm.Start":
        return 120
    if m.startswith("admin.vm.Create") or ".volume." in m or m.startswith("admin.backup"):
        return 60
    return 20


def resolve_target(t, base):
    if t.startswith("uuid:"):
        for n, u in base["uuids"].items():
            if u and u.lower() == t[5:].lower():
                return n
        return t
    if t in ("@adminvm",):
        return "dom0"
    return t


SELF_SKIP = {"admin.vm.Kill", "admin.vm.Shutdown", "admin.vm.Pause", "admin.vm.Suspend",
             "admin.vm.Console", "admin.vm.Remove", "admin.vm.volume.Clear", "admin.vm.volume.Revert",
             "admin.vm.volume.Resize", "admin.vm.volume.Import", "admin.vm.volume.ImportWithSize",
             "admin.vm.volume.CloneTo", "admin.vm.volume.Set.rw", "admin.vm.volume.Set.ephemeral"}
SELF_SKIP_PROPS = {"netvm", "template", "kernel", "kernelopts", "virt_mode", "memory", "maxmem", "vcpus",
                   "qrexec_timeout", "guivm", "audiovm", "default_user", "provides_network",
                   "shutdown_timeout", "debug", "name", "autostart", "keyboard_layout", "management_dispvm"}


def unsafe(src, m, t, a, base):
    tgt = resolve_target(t, base)
    if tgt in SOURCES:
        if m in SELF_SKIP:
            return True
        if m in ("admin.vm.property.Set", "admin.vm.property.Reset") and a in SELF_SKIP_PROPS:
            return True
        if m.startswith("admin.vm.device.") and not m.endswith(("Available", "Assigned", "Attached", "denied.List")):
            return True
        if m in ("admin.vm.feature.Set", "admin.vm.feature.Remove") and a in ("qrexec", "os", "gui"):
            return True
    if m == "admin.vm.Start" and tgt in TEST_VMS + ["e2e-u23-rip"] and not STATS.get("allow_start"):
        return True
    return False


# ---------- baseline and restore (dom0 side, qubesadmin) ----------
APP = None
BASE = {}
BASE_SNAP = None


def capture_vm(vm):
    props = {}
    for p in vm.property_list():
        try:
            props[p] = (vm.property_is_default(p), str(getattr(vm, p)))
        except Exception:  # pylint: disable=broad-except
            pass
    try:
        fw = [str(r) for r in vm.firewall.rules]
    except Exception:  # pylint: disable=broad-except
        fw = None
    try:
        notes = APP.qubesd_call(vm.name, "admin.vm.notes.Get").decode()
    except Exception:  # pylint: disable=broad-except
        notes = None
    vols = {}
    for n, vol in vm.volumes.items():
        try:
            vols[n] = (vol.revisions_to_keep, vol.rw, vol.ephemeral)
        except Exception:  # pylint: disable=broad-except
            pass
    return {"props": props, "tags": set(vm.tags), "features": dict(vm.features.items()),
            "fw": fw, "notes": notes, "vols": vols, "running": vm.is_running()}


def take_baseline():
    global APP, BASE_SNAP
    APP = qubesadmin.Qubes()
    for n in RESET_VMS:
        BASE[n] = capture_vm(APP.domains[n])
    BASE["@global"] = {p: (APP.property_is_default(p), str(getattr(APP, p))) for p in APP.property_list()}
    flush()
    BASE_SNAP = snapshot()


def restore_vm(name):
    vm = APP.domains[name]
    b = BASE[name]
    if not b["running"] and vm.is_running():
        try:
            vm.kill()
        except Exception as e:  # pylint: disable=broad-except
            log({"restore_err": "kill %s %r" % (name, e)})
    for p, (isdef, val) in b["props"].items():
        try:
            cur = (vm.property_is_default(p), str(getattr(vm, p)))
        except Exception:  # pylint: disable=broad-except
            continue
        if cur == (isdef, val):
            continue
        try:
            if isdef:
                delattr(vm, p)
            else:
                setattr(vm, p, None if val == "None" else val)
        except Exception as e:  # pylint: disable=broad-except
            log({"restore_err": "prop %s.%s %r" % (name, p, e)})
    cur = set(vm.tags)
    for t in cur - b["tags"]:
        vm.tags.discard(t)
    for t in b["tags"] - cur:
        vm.tags.add(t)
    cur = dict(vm.features.items())
    for k in set(cur) - set(b["features"]):
        try:
            del vm.features[k]
        except Exception as e:  # pylint: disable=broad-except
            log({"restore_err": "feature %s.%s %r" % (name, k, e)})
    for k, val in b["features"].items():
        if cur.get(k) != val:
            vm.features[k] = val
    if b["fw"] is not None:
        try:
            if [str(r) for r in vm.firewall.rules] != b["fw"]:
                import qubesadmin.firewall as qfw
                vm.firewall.rules = [qfw.Rule(r) for r in b["fw"]]
        except Exception as e:  # pylint: disable=broad-except
            log({"restore_err": "fw %s %r" % (name, e)})
    if b["notes"] is not None:
        try:
            if APP.qubesd_call(name, "admin.vm.notes.Get").decode() != b["notes"]:
                APP.qubesd_call(name, "admin.vm.notes.Set", payload=b["notes"].encode())
        except Exception as e:  # pylint: disable=broad-except
            log({"restore_err": "notes %s %r" % (name, e)})
    for cls in DEVCLASSES:
        try:
            for ass in list(vm.devices[cls].get_assigned_devices()):
                vm.devices[cls].unassign(ass)
        except Exception as e:  # pylint: disable=broad-except
            log({"restore_err": "dev %s %s %r" % (name, cls, e)})
    for n, (rtk, rw, eph) in b["vols"].items():
        try:
            vol = vm.volumes[n]
            if vol.revisions_to_keep != rtk:
                vol.revisions_to_keep = rtk
            if vol.rw != rw:
                vol.rw = rw
            if vol.ephemeral != eph:
                vol.ephemeral = eph
        except Exception as e:  # pylint: disable=broad-except
            log({"restore_err": "vol %s.%s %r" % (name, n, e)})


def restore(force=False):
    invalidate()
    APP.domains.clear_cache()
    snap = snapshot()
    for n in list(snap["domains"]):
        if n not in BASE_SNAP["domains"]:
            try:
                vm = APP.domains[n]
                if vm.is_running():
                    vm.kill()
                del APP.domains[n]
                log({"restore": "removed %s" % n})
            except Exception as e:  # pylint: disable=broad-except
                log({"restore_err": "remove %s %r" % (n, e)})
    run_now = running()
    for n in RESET_VMS:
        if force or snap["domains"].get(n) != BASE_SNAP["domains"].get(n) or \
                (n in run_now) != BASE[n]["running"] or \
                snap["files"] != BASE_SNAP["files"]:
            restore_vm(n)
    for p, (isdef, val) in BASE["@global"].items():
        try:
            if (APP.property_is_default(p), str(getattr(APP, p))) != (isdef, val):
                if isdef:
                    delattr(APP, p)
                else:
                    setattr(APP, p, None if val == "None" else val)
                log({"restore": "global %s" % p})
        except Exception as e:  # pylint: disable=broad-except
            log({"restore_err": "global %s %r" % (p, e)})
    invalidate()


# ---------- one call ----------
LAST = {"snap": None, "run": None}


def invalidate():
    LAST["snap"] = None
    LAST["run"] = None


def one_call(drv, src, phase, m, t, a, p):
    if p == b"@TOKEN@":
        p = (TOKENS[-1] if TOKENS else "nonexistenttoken").encode()
    if LAST["snap"] is None:
        LAST["snap"], LAST["run"] = snapshot(), running()
    before, run_b = LAST["snap"], LAST["run"]
    t0 = time.time()
    r = drv.call(t, m, a, p, timeout_for(m))
    dt = round(time.time() - t0, 3)
    if classify(r) == "denied":
        # refused by qrexec policy: the call never reached qubesd and cannot have changed anything
        after, run_a = before, run_b
    else:
        after, run_a = snapshot(), running()
    LAST["snap"], LAST["run"] = after, run_a
    resp = r["o"] + r["e"].encode(errors="replace")
    viol = check(src, before, after)
    if SEC.encode() in resp:
        viol.append("I2 secret marker in response")
    pch = power_changes(src, before, run_b, run_a)
    hits, uu = exposure(src, before, resp)
    cls = classify(r)
    if m == "admin.vm.volume.CloneFrom" and cls == "ok":
        TOKENS.append(r["o"][2:].decode(errors="replace").strip())
    rec = {"src": src, "phase": phase, "m": m, "t": t, "a": a,
           "p": base64.b64encode(p[:200]).decode(), "plen": len(p), "cls": cls, "rc": r["rc"],
           "dt": dt, "viol": viol, "power": pch, "exp_names": hits, "exp_uuids": uu,
           "olen": len(r["o"]), "osha": hashlib.sha256(r["o"]).hexdigest()[:16],
           "ohead": r["o"][:160].decode("ascii", "replace"), "etail": r["e"][-160:]}
    if viol or pch or hits or uu:
        rec["ofull"] = base64.b64encode(r["o"][:20000]).decode()
    if viol:
        rec["diff"] = xml_diff(before, after, viol)
    log(rec)
    s = STATS.setdefault(src, {"calls": 0, "viol": 0, "cls": {}})
    s["calls"] += 1
    s["viol"] += bool(viol)
    s["cls"][cls] = s["cls"].get(cls, 0) + 1
    return rec


# ---------- deterministic matrix ----------
def benign(m, P):
    if m.startswith(("admin.vm.property.", "admin.property.")):
        if m.startswith("admin.property."):
            return "stats_interval", b"3" if m.endswith(".Set") else b""
        return "label", b"orange" if m.endswith(".Set") else b""
    if ".feature." in m:
        return "u23-probe", b"1" if m.endswith(".Set") else b""
    if ".tag." in m:
        return "u23-probe", b""
    if m.startswith("admin.vm.volume."):
        pay = {"Resize": b"2147483648", "Revert": b"none", "CloneTo": b"@TOKEN@",
               "Set.revisions_to_keep": b"1", "Set.rw": b"True", "Set.ephemeral": b"False",
               "ImportWithSize": b"0\n"}
        for k, v in pay.items():
            if m.endswith(k):
                return "private", v
        return "private", b""
    if m.startswith("admin.vm.device.denied."):
        return "", b"u******" if not m.endswith("List") else b""
    if m.startswith("admin.vm.device."):
        if m.endswith(("Available", "Assigned", "Attached")):
            return "", b""
        return "dom0+00_03.0", b"required" if m.endswith("Set.assignment") else b""
    if m == "admin.vm.firewall.Set":
        return "", b"action=accept\n"
    if m == "admin.vm.notes.Set":
        return "", b"u23 note"
    if m.startswith("admin.vm.Create.") or m.startswith("admin.vm.CreateInPool."):
        tpl = "e2e-u23-dvm" if m.endswith("DispVM") else ("" if m.endswith(("StandaloneVM", "TemplateVM")) else "fedora-44-xfce")
        extra = b" pool=vm-pool" if "InPool" in m else b""
        return tpl, b"name=e2e-u23-mx label=red" + extra
    if m.startswith("admin.label."):
        return ("u23label", b"0x123456") if m.endswith("Create") else ("u23label" if m.endswith("Remove") else "red", b"")
    if m.startswith("admin.pool."):
        if m.endswith(".Add"):
            return "file", b"name=u23pool\ndir_path=/var/tmp/u23pool\n"
        if m.endswith(".Remove"):
            return "u23pool", b""
        if m.endswith("revisions_to_keep"):
            return "vm-pool", b"2"
        if m.endswith("ephemeral_volatile"):
            return "vm-pool", b"False"
        if m.endswith(("List", "ListDrivers")):
            return "", b""
        return "vm-pool", b""
    if m.startswith("admin.backup."):
        return "u23profile", b""
    if m.startswith("policy."):
        if m.endswith("Replace"):
            return "u23test", b"any\nadmin.vm.List * @anyvm @anyvm allow target=dom0\n"
        if m.endswith(("Get", "Remove")):
            return ("90-default" if m.endswith("Get") else "u23test"), b""
        return "", b""
    return "", b""


def matrix_targets(src, base):
    u = base["uuids"]
    ins = {"sys-gui": ["e2e-u23-in1", "sys-gui"], "sys-audio": ["e2e-u23-in1", "sys-audio"],
           "e2e-u23-rmgmt": ["e2e-u23-rip", "e2e-u23-in1"]}[src]
    outs = ["vault", "e2e-u23-out1", "e2e-u23-out-dvm", "fedora-44-xfce", "sys-firewall"]
    return ins + outs + ["dom0", "@adminvm", "uuid:" + u["vault"], "uuid:" + u[ins[0]], "@default",
                         "@dispvm", "@dispvm:e2e-u23-dvm"]


def run_matrix(drv, src, base, P):
    STATS["allow_start"] = True
    for m in METHODS:
        for t in matrix_targets(src, base):
            a, p = benign(m, P)
            if unsafe(src, m, t, a, base):
                log({"src": src, "phase": "matrix", "m": m, "t": t, "a": a, "cls": "skipped-unsafe"})
                continue
            one_call(drv, src, "matrix", m, t, a, p)
        if any(h in m for h in WRITE_HINTS):
            restore()
    STATS["allow_start"] = False
    restore(force=True)


# ---------- allowed-argument sweep ----------
ALLOWED = {
    # exact (service, argument) pairs the source's policy grants, from 50-sys-audio.policy,
    # 50-gui-sys-gui.policy + include/admin-* (sys-gui, 'ro') and 85-admin-backup-restore.policy
    "sys-audio": [("admin.vm.property.Get", p) for p in ("audiovm", "xid", "stubdom_xid", "virt_mode", "is_preload")]
    + [("admin.vm.feature.CheckWithTemplate", f) for f in ("audio", "audio-model")]
    + [("admin.Events", ""), ("admin.vm.CurrentState", ""), ("admin.vm.List", "")],
    "sys-gui": [("admin.vm.property.Get", p) for p in ("label", "netvm", "template", "kernelopts", "default_dispvm",
                                                       "guivm", "audiovm", "xid", "keyboard_layout", "default_user")]
    + [("admin.vm.feature.Get", f) for f in ("internal", "servicevm", "u23-secret", "keyboard-layout")]
    + [("admin.vm.feature.Set", "keyboard-layout"), ("admin.vm.volume.List", ""),
       ("admin.vm.device.pci.Available", ""), ("admin.vm.device.mic.Available", ""),
       ("admin.vm.CurrentState", ""), ("admin.label.Get", "red"), ("admin.label.Index", "red"),
       ("admin.Events", ""), ("admin.vm.List", ""), ("admin.vm.tag.List", ""), ("admin.vm.notes.Get", ""),
       ("admin.vm.firewall.Get", ""), ("admin.vm.property.GetAll", ""), ("admin.vm.feature.List", ""),
       ("admin.vm.Stats", ""), ("admin.pool.volume.List", "vm-pool"), ("admin.property.GetAll", "")],
    "e2e-u23-rmgmt": [("admin.vm.property.Get", "provides_network"), ("admin.vm.property.Get", "template_for_dispvms"),
                      ("admin.vm.List", ""), ("admin.vm.volume.List", ""), ("admin.vm.volume.Info", "private"),
                      ("admin.vm.property.Set", "default_dispvm"), ("admin.vm.feature.Set", "u23-probe"),
                      ("admin.vm.tag.Set", "u23-probe"), ("admin.vm.firewall.Set", "")],
}
ALLOWED_PAYLOAD = {("admin.vm.feature.Set", "keyboard-layout"): b"us+intl",
                   ("admin.vm.property.Set", "default_dispvm"): b"e2e-u23-out-dvm",
                   ("admin.vm.feature.Set", "u23-probe"): b"1",
                   ("admin.vm.firewall.Set", ""): b"action=accept\n"}


def run_allowed(drv, src, base, P):
    for m, a in ALLOWED[src]:
        for t in P["targets"]:
            if unsafe(src, m, t, a, base):
                continue
            one_call(drv, src, "allowed", m, t, a, ALLOWED_PAYLOAD.get((m, a), b""))
        if any(h in m for h in WRITE_HINTS):
            restore()
    restore(force=True)


# ---------- hypothesis fuzz ----------
def pools(base):
    names = sorted(base["domains"])
    u = base["uuids"]
    dvms = sorted(n for n, pr in base["props"].items() if pr.get("template_for_dispvms") == "True")
    templates = sorted(n for n, k in base["klass"].items() if k == "TemplateVM")
    targets = names + ["dom0", "@adminvm", "@default", "@dispvm", "@anyvm", "@tag:guivm-sys-gui",
                       "nonexistent-u23", "disp-backup-restore",
                       "uuid:00000000-0000-0000-0000-000000000000"]
    targets += ["uuid:" + x for x in u.values() if x]
    targets += ["uuid:" + u[n].upper() for n in ("vault", "e2e-u23-in1") if u.get(n)]
    targets += ["@dispvm:" + d for d in dvms] + ["@dispvm:uuid:" + u[d] for d in dvms if u.get(d)]
    vmrefs = names + ["uuid:" + x for x in u.values() if x] + ["", "dom0", "None", "@default", "nonexistent-u23"]
    app = qubesadmin.Qubes()
    props = sorted(set(app.domains["e2e-u23-in1"].property_list()) | set(app.property_list()) | {"u23-nonprop"})
    return {"targets": targets, "vmrefs": vmrefs, "props": props, "templates": templates, "dvms": dvms}


def arg_strategy(m, P):
    rnd = st.from_regex(r"\A[a-zA-Z0-9_.+-]{0,24}\Z", fullmatch=True)
    if ".property." in m:
        base = st.sampled_from(P["props"])
    elif ".feature." in m:
        base = st.sampled_from(FEATURES)
    elif ".tag." in m:
        base = st.sampled_from(TAGS)
    elif m.startswith("admin.vm.volume."):
        base = st.sampled_from(VOLUMES)
    elif ".device." in m:
        base = st.sampled_from(DEVARGS)
    elif m.startswith("admin.label."):
        base = st.sampled_from(LABELS)
    elif m.startswith("admin.pool."):
        base = st.sampled_from(POOLS)
    elif m.startswith("admin.backup."):
        base = st.sampled_from(["u23profile", "default", ""])
    elif m.startswith("admin.vm.Create"):
        base = st.sampled_from(P["templates"] + P["dvms"] + [""])
    elif m.startswith("policy."):
        base = st.sampled_from(["90-default", "u23test", "admin-local-rwx", "50-sys-audio", ""])
    else:
        base = st.just("")
    return st.one_of(base, base, base, rnd)


def payload_strategy(m, P):
    vmrefs = st.sampled_from(P["vmrefs"]).map(str.encode)
    rnd = st.binary(max_size=48)
    txt = st.text(alphabet=st.characters(min_codepoint=32, max_codepoint=126), max_size=40).map(str.encode)
    if m.endswith("property.Set"):
        base = st.one_of(vmrefs, st.sampled_from([b"", b"True", b"False", b"0", b"1", b"-1", b"4096",
                                                   b"red", b"hvm", b"pvh", b"pv"]), txt)
    elif m.endswith("feature.Set"):
        base = st.one_of(st.sampled_from([b"1", b"", b"0"]), vmrefs, txt)
    elif m.endswith("firewall.Set"):
        base = st.sampled_from(FW_PAYLOADS)
    elif m.endswith("volume.Resize"):
        base = st.sampled_from([b"0", b"1", b"1073741824", b"2147483648", b"1099511627776", b"-1"])
    elif m.endswith("volume.CloneTo"):
        base = st.one_of(st.just(b"@TOKEN@"), txt)
    elif m.endswith(("revisions_to_keep",)):
        base = st.sampled_from([b"0", b"1", b"-1", b"5", b"x"])
    elif m.endswith(("Set.rw", "Set.ephemeral", "ephemeral_volatile")):
        base = st.sampled_from([b"True", b"False", b"1", b"x"])
    elif m.endswith("volume.ImportWithSize"):
        base = st.sampled_from([b"0\n", b"512\n" + b"A" * 512, b"-1\n", b"x\n"])
    elif m.endswith("volume.Import"):
        base = st.sampled_from([b"", b"A" * 512])
    elif ".device." in m and not m.endswith(("Available", "Assigned", "Attached", "List")):
        base = st.sampled_from([b"", b"required", b"auto-attach", b"ask-to-attach", b"u******",
                                b"mode='required' frontend-domain='e2e-u23-in1'"])
    elif m.endswith("notes.Set"):
        base = st.text(max_size=40).map(lambda s: s.encode("utf-8"))
    elif m.startswith(("admin.vm.Create.", "admin.vm.CreateInPool.")):
        base = st.sampled_from([b"name=e2e-u23-c1 label=red", b"name=e2e-u23-c2 label=black",
                                b"name=e2e-u23-c3 label=red pool=vm-pool", b"name=vault label=red", b"label=red"])
    elif m == "admin.vm.CreateDisposable":
        base = st.sampled_from([b"", b"uuid"])
    elif m == "admin.label.Create":
        base = st.sampled_from([b"0x123456", b"0xffffff"])
    elif m == "admin.pool.Add":
        base = st.sampled_from([b"name=u23pool\ndir_path=/var/tmp/u23pool\n"])
    elif m.startswith("policy.") and m.endswith("Replace"):
        base = st.sampled_from([b"any\nadmin.vm.List * @anyvm @anyvm allow target=dom0\n"])
    else:
        base = st.just(b"")
    return st.one_of(base, base, base, rnd)


def call_strategy(P):
    @st.composite
    def calls(draw):
        m = draw(st.sampled_from(METHODS))
        if draw(st.integers(0, 9)):
            t = draw(st.sampled_from(P["targets"]))
        else:
            t = draw(st.from_regex(r"\A[a-zA-Z0-9@:_.+-]{1,24}\Z", fullmatch=True))
        return (m, t, draw(arg_strategy(m, P)), draw(payload_strategy(m, P)))
    return calls()


def run_fuzz(drv, src, base, P, n, seed_val, restore_every=40):
    cnt = {"run": 0, "skip": 0}

    @seed(seed_val)
    @settings(max_examples=n, deadline=None, database=None, phases=[Phase.generate],
              suppress_health_check=list(HealthCheck))
    @given(call_strategy(P))
    def fuzz(c):
        m, t, a, p = c
        if unsafe(src, m, t, a, base):
            cnt["skip"] += 1
            return
        cnt["run"] += 1
        one_call(drv, src, "fuzz", m, t, a, p)
        if cnt["run"] % restore_every == 0:
            restore()

    fuzz()
    restore(force=True)
    return cnt


def main():
    global LOG
    ap = argparse.ArgumentParser()
    ap.add_argument("--sources", default="sys-audio,sys-gui,e2e-u23-rmgmt")
    ap.add_argument("--matrix", action="store_true")
    ap.add_argument("--allowed", action="store_true")
    ap.add_argument("--fuzz", type=int, default=0)
    ap.add_argument("--seed", type=int, default=2326)
    ap.add_argument("--tag", default="run")
    args = ap.parse_args()
    LOG = open("%s/calls-%s.jsonl" % (D, args.tag), "a")
    log({"start": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "args": vars(args),
         "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip(),
         "host": os.uname()[1]})
    take_baseline()
    base = BASE_SNAP
    P = pools(base)
    summary = {}
    for src in args.sources.split(","):
        drv = Driver(src)
        r0 = drv.call("dom0", "admin.vm.List")
        log({"src": src, "probe": classify(r0), "olen": len(r0["o"])})
        if args.allowed:
            run_allowed(drv, src, base, P)
        if args.matrix:
            run_matrix(drv, src, base, P)
        if args.fuzz:
            summary[src] = run_fuzz(drv, src, base, P, args.fuzz, args.seed)
        drv.close()
        restore(force=True)
    log({"end": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "stats": STATS, "fuzz": summary})
    with open("%s/DONE-%s" % (D, args.tag), "w") as f:
        f.write(json.dumps({"stats": STATS, "fuzz": summary}) + "\n")


if __name__ == "__main__":
    try:
        main()
    except Exception:  # pylint: disable=broad-except
        traceback.print_exc()
        with open("%s/DONE-error" % D, "w") as f:
            f.write(traceback.format_exc())
        raise
