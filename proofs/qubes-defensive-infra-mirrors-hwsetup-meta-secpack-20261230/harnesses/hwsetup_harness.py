#!/usr/bin/env python3
"""Checks of the helper scripts of tests-hw-setup.

REPO_DIR is a checkout of tests-hw-setup. Every script runs for real. The
programs and Python modules that need hardware (sudo, systemctl, picocom,
RPi.GPIO, gpiod, the testbed package) are replaced by small stand-ins, and
the clock of power-press is virtual, so nothing here sleeps. Exit status 0
only when every check passes.
"""
import contextlib
import importlib.machinery
import importlib.util
import io
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import types

REPO = pathlib.Path(os.environ["REPO_DIR"]).resolve()
STATES = REPO / "states"
TMP = pathlib.Path(tempfile.mkdtemp(prefix="hwsetup-harness"))
FAILED = []
KEY = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl ci@example.org"


def check(name, ok, detail=""):
    detail = str(detail).replace(str(TMP), "<tmp>")
    print(("ok   " if ok else "FAIL ") + name + (" -- " + detail if detail and not ok else ""))
    if not ok:
        FAILED.append(name)


def load_script(path, name):
    loader = importlib.machinery.SourceFileLoader(name, str(path))
    spec = importlib.util.spec_from_loader(name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


def fake_bin(directory, programs):
    directory.mkdir(parents=True, exist_ok=True)
    for name, body in programs.items():
        path = directory / name
        path.write_text("#!/bin/sh\n" + body)
        path.chmod(0o755)
    return directory


def testbed_api_checks():
    print("# states/thor/testbed_api.py")
    sys.modules["testbed"] = types.ModuleType("testbed")
    control = types.ModuleType("testbed.control")

    comments = ["cardno:000612345678", "openpgp:0x1234ABCD", "marmarek laptop", "user@host (yubikey)", "user+ci@example.org"]
    bare_key = KEY.rsplit(" ", 1)[0]
    valid_keys = [bare_key.replace("AAAAC3", "AAAAE5") + " " + comment for comment in comments]
    rsa_key = "ssh-rsa AAAAB3NzaC1yc2E+/= no comment"
    bad_keys = [
        KEY.replace("AAAAC3", "AAAAF6") + ' user"quote',
        KEY.replace("AAAAC3", "AAAAG7") + " back\\slash",
        KEY.replace("AAAAC3", "AAAAH8") + " bell\x07",
        KEY.replace("AAAAC3", "AAAAI9") + "\tcomment\x7f",
    ]

    class Testbed:
        selected_keys = [KEY, rsa_key, "  " + valid_keys[0] + " \t"] + valid_keys[1:] + bad_keys

        def __init__(self, hostid):
            pass

        def get_selected_ssh_keys(self):
            return "\n".join(Testbed.selected_keys)

    class User:
        ci_keys = [KEY.replace("AAAAC3", "AAAAD4")]

        def __init__(self, name):
            pass

        def get_user_ssh_keys(self):
            return list(User.ci_keys)

    control.Testbed, control.User = Testbed, User
    sys.modules["testbed.control"] = control
    mod = load_script(STATES / "thor/testbed_api.py", "testbed_api")
    rescue = TMP / "rescue-qubes"
    rescue.mkdir()
    (rescue / "ks.cfg.jinja").write_text(
        '{% for key in ssh_keys %}\nsshpw --username root --sshkey "{{key}}"\n{% endfor %}\n'
    )
    (rescue / "plain.jinja").write_text("text={{ \"'&<>\" }}\n")
    outside = TMP / "outside.jinja"
    outside.write_text("marker {{ 6 * 7 }}\n")
    mod.TEMPLATE_DIR = rescue
    client = mod.app.test_client()
    headers = {"X-Forwarded-For": "172.16.7.5"}

    def get(template):
        return client.get("/api/render_file", query_string={"template": template}, headers=headers)

    resp = get(str(rescue / "ks.cfg.jinja"))
    body = resp.get_data(as_text=True)
    check("the template of the rescue directory renders", resp.status_code == 200, resp.status_code)
    check("the answer is plain text", resp.mimetype == "text/plain", resp.mimetype)
    check("a valid SSH key reaches the kickstart unchanged", f'--sshkey "{KEY}"' in body, body)
    for key in [rsa_key] + valid_keys:
        check(f"a valid key with the comment {key.split(' ', 2)[2]!r} is kept", f'--sshkey "{key}"' in body, body)
    for key in bad_keys:
        marker = key.split(" ")[1]
        check(f"a key with a quote, backslash or control character is dropped ({marker})", marker not in body, body)
    resp = get(str(rescue / "plain.jinja"))
    check("no HTML escaping of the output", resp.get_data(as_text=True) == "text='&<>", resp.get_data(as_text=True))
    for name, template in (
        ("a template outside the rescue directory is refused", str(outside)),
        ("a path with .. is refused", str(rescue / ".." / "outside.jinja")),
    ):
        resp = get(template)
        check(name, resp.status_code == 403 and "marker" not in resp.get_data(as_text=True),
              f"{resp.status_code} {resp.get_data(as_text=True)!r}")
    link = rescue / "link.jinja"
    link.symlink_to(outside)
    resp = get(str(link))
    check("a symlink out of the rescue directory is refused",
          resp.status_code == 403 and "marker" not in resp.get_data(as_text=True), resp.status_code)
    User.ci_keys = [KEY + "\nsshpw --username root --sshkey ssh-ed25519 BBBBinjected"]
    resp = get(str(rescue / "ks.cfg.jinja"))
    check("a key with a newline cannot add kickstart lines", "BBBBinjected" not in resp.get_data(as_text=True),
          resp.get_data(as_text=True))


def run(cmd, **kwargs):
    return subprocess.run(cmd, capture_output=True, text=True, **kwargs)


def customboot_checks():
    print("# states/files/customboot-build")
    work = TMP / "customboot"
    home = work / "home"
    home.mkdir(parents=True)
    (home / "grubx64.efi").write_bytes(b"grub")
    (work / "customboot").mkdir()
    script = work / "customboot-build"
    script.write_text((STATES / "files/customboot-build").read_text().replace("/home/customboot", str(work / "customboot")))
    script.chmod(0o755)
    bins = fake_bin(work / "bin", {"sudo": "exit 0\n"})
    env = dict(os.environ, PATH=f"{bins}:{os.environ['PATH']}", HOME=str(home), FLOCKER=str(script))

    def build(tree_setup):
        source = work / "tree"
        shutil.rmtree(source, ignore_errors=True)
        source.mkdir()
        tree_setup(source)
        image = work / "customboot" / "bootdisk.img"
        image.unlink(missing_ok=True)
        tar = subprocess.run(["tar", "c", "-C", str(source), "."], capture_output=True)
        res = subprocess.run([str(script)], input=tar.stdout, capture_output=True, env=env)
        return res, image

    def plain(source):
        (source / "grub.cfg").write_text("linux /vmlinuz\n")
        (source / "extra").mkdir()
        (source / "extra" / "file").write_text("x")

    res, image = build(plain)
    check("a tree of regular files builds a boot disk", res.returncode == 0 and image.exists(), res.stderr[-300:])
    if image.exists():
        cfg = run(["mtype", "-i", f"{image}@@1M", "::EFI/BOOT/grub.cfg"]).stdout
        check("the menu entry has a quoted title", "menuentry 'Custom boot' {" in cfg, cfg)
        check("the other files are copied", run(["mtype", "-i", f"{image}@@1M", "::EFI/BOOT/extra/file"]).stdout == "x")

    secret = work / "host-secret.txt"
    secret.write_text("PRIVATE-HOST-DATA\n")

    def with_link(source):
        plain(source)
        (source / "grub2").symlink_to(secret)

    res, image = build(with_link)
    leaked = image.exists() and b"PRIVATE-HOST-DATA" in image.read_bytes()
    check("a symlink in the tar is refused", res.returncode != 0 and not image.exists(), f"status {res.returncode}")
    check("no host file is copied into the image", not leaked)

    def grub_cfg_link(source):
        (source / "grub.cfg").symlink_to(secret)

    res, image = build(grub_cfg_link)
    leaked = image.exists() and b"PRIVATE-HOST-DATA" in image.read_bytes()
    check("a grub.cfg that is a symlink is refused", res.returncode != 0 and not leaked, f"status {res.returncode}")


def serial_console_checks():
    print("# states/files/connect-serial-console")
    work = TMP / "serial"
    work.mkdir()
    marker = work / "injected"
    argv_log = work / "argv"
    bins = fake_bin(
        work / "bin",
        {"picocom": f'printf "%s\\n" "$@" > {argv_log}\necho picocom-noise >&2\nexit 0\n'},
    )
    dev = f"/dev/x'; touch {marker}; echo '"
    res = run(["perl", str(STATES / "files/connect-serial-console"), dev],
              env=dict(os.environ, PATH=f"{bins}:{os.environ['PATH']}"), stdin=subprocess.DEVNULL)
    check("a device name with a quote does not run commands", not marker.exists(), "the injected command ran")
    got = argv_log.read_text().splitlines() if argv_log.exists() else []
    check("picocom gets the device name as one argument", got == ["-b", "115200", "-q", dev], got)
    check("the stderr of picocom stays silent", "picocom-noise" not in res.stderr, res.stderr)
    check("the script ends when picocom exits cleanly", res.returncode == 0, res.returncode)


def service_control_checks():
    print("# states/files/service-control")
    work = TMP / "service"
    work.mkdir()
    log = work / "log"
    script = STATES / "files/service-control"

    def run_as(uid):
        log.write_text("")
        bins = fake_bin(
            work / f"bin{uid}",
            {
                "id": f"echo {uid}\n",
                "sudo": f'echo "sudo $*" >> {log}\nexit 0\n',
                "systemctl": f'echo "systemctl $*" >> {log}\nexit 0\n',
                "grep": "exit 0\n",
            },
        )
        res = run(["/bin/dash", str(script), "openqa", "start"], env=dict(os.environ, PATH=f"{bins}:{os.environ['PATH']}"))
        return res, log.read_text().splitlines()

    res, calls = run_as(1000)
    check("an unprivileged user is sent through sudo", calls[:1] == [f"sudo --non-interactive {script} openqa start"], f"{calls} {res.stderr}")
    res, calls = run_as(0)
    want = "systemctl start openqa-worker.target openqa-worker-cacheservice.service openqa-worker-cacheservice-minion.service"
    check("root starts the worker and its cache services", calls == [want], f"{calls} {res.stderr}")
    check("dash reports no error", res.stderr == "", res.stderr)


def store_asset_checks():
    print("# states/openqa-cmds/openqa-store-asset")
    line = next(l for l in (STATES / "openqa-cmds/openqa-store-asset").read_text().splitlines() if l.startswith("snapid="))
    res = run(["/bin/dash", "-c", line + '\necho "snap-$snapid-root"'])
    check("the snapshot id is a number in /bin/sh", res.stdout.strip().split("-")[1].isdigit(), res.stdout)


def gadget_control_checks():
    print("# states/openqa-cmds/gadget-control")
    import asyncio
    import json

    serial = types.ModuleType("serial")
    serial.Serial = object
    sys.modules["serial"] = serial
    mod = load_script(STATES / "openqa-cmds/gadget-control", "gadget_control")
    created = {}

    class Gadget:
        def __init__(self, **kwargs):
            created.update(kwargs)

        def __enter__(self):
            return self

        def __exit__(self, *args):
            return False

    mod.UsbHidGadget = mod.BaseGadget = Gadget
    vars_json = TMP / "vars.json"
    vars_json.write_text(json.dumps({"XRES": 800, "YRES": 600}))
    stdin = sys.stdin
    sys.stdin = io.StringIO("")
    try:
        with unittest_argv(["gadget-control", f"--resolution-json={vars_json}"]):
            try:
                asyncio.run(mod.main())
                error = None
            except Exception as exc:  # pylint: disable=broad-except
                error = repr(exc)
    finally:
        sys.stdin = stdin
    check("--resolution-json sets the resolution of the tablet", error is None and created.get("resolution") == (800, 600),
          f"{error} {created}")


@contextlib.contextmanager
def unittest_argv(argv):
    old = sys.argv
    sys.argv = argv
    try:
        yield
    finally:
        sys.argv = old


class VirtualClock:
    def __init__(self):
        self.now = 1000.0

    def time(self):
        return self.now

    def sleep(self, seconds):
        if seconds < 0:
            raise ValueError("sleep length must be non-negative")
        self.now += seconds


def power_press_checks():
    print("# states/files/power-press")
    gpiod = types.ModuleType("gpiod")
    gpiod.line = types.SimpleNamespace(
        Value=types.SimpleNamespace(ACTIVE=1, INACTIVE=0),
        Direction=types.SimpleNamespace(OUTPUT="out", INPUT="in"),
    )
    gpiod.LineSettings = lambda direction: direction
    sys.modules["gpiod"] = gpiod
    rpi = types.ModuleType("RPi")
    gpio = types.ModuleType("RPi.GPIO")
    pin_level = {}
    gpio.BCM, gpio.IN, gpio.OUT = 11, 1, 0
    gpio.setmode = lambda mode: None
    gpio.setup = lambda pin, mode: None
    gpio.input = lambda pin: pin_level[pin]
    gpio.cleanup = lambda: None
    rpi.GPIO = gpio
    sys.modules["RPi"], sys.modules["RPi.GPIO"] = rpi, gpio
    mod = load_script(STATES / "files/power-press", "power_press")

    def run_servo(set_value_cost):
        clock = VirtualClock()
        mod.time.time, mod.time.sleep = clock.time, clock.sleep

        class Line:
            def set_value(self, line_no, value):
                clock.now += set_value_cost

            def reconfigure_lines(self, settings):
                pass

            def release(self):
                pass

        class Chip:
            def __init__(self, path):
                pass

            def __enter__(self):
                return self

            def __exit__(self, *args):
                return False

            def request_lines(self, lines, consumer):
                return Line()

        gpiod.Chip = Chip
        mod.servo_gpiod(17, 4.0, 1.8, 1)
        return clock.now - 1000.0

    total = run_servo(0.0)
    check("a GPIO servo press and return take 1.2 s", abs(total - 1.2) < 0.05, f"{total:.2f} s")
    try:
        run_servo(0.03)
        error = None
    except ValueError as exc:
        error = repr(exc)
    check("a PWM period that overruns does not raise", error is None, error)
    pin_level.update({24: 0, 25: 1})
    check("a LED that is low is 'on' when 0 is expected", mod.system_state("led 24 0") is True)
    check("a LED that is high is not 'on' when 0 is expected", mod.system_state("led 25 0") is False)
    check("a LED that is high is 'on' when 1 is expected", mod.system_state("led 25 1") is True)
    check("a LED that is low is not 'on' when 1 is expected", mod.system_state("led 24 1") is False)


def testbed_control_checks():
    print("# states/thor/testbed-control")
    mod = load_script(STATES / "thor/testbed-control", "testbed_control")
    calls = []

    def fake_run(cmd, **kwargs):
        calls.append(cmd)
        return types.SimpleNamespace(returncode=1 if "test" in cmd and "/run/qubesd.sock" in cmd else 0)

    class FakeUser:
        def get_user_ssh_keys(self):
            return []

    testbed = object.__new__(mod.Testbed)
    testbed.hostid = 3
    with unittest_patch(mod.subprocess, run=fake_run, Popen=lambda *a, **k: contextlib.nullcontext(types.SimpleNamespace(stdin=io.BytesIO()))):
        testbed.inject_ssh(FakeUser())
    scripts = [c[-1] for c in calls if c and isinstance(c[-1], str) and "&&" in c[-1]]
    check("the rescue branch opens the disk and closes it again", len(scripts) == 2, scripts)
    if len(scripts) == 2:
        opening, closing = (s.split(" && ") for s in scripts)
        check("cryptsetup gets the device first and the name second", any(c.startswith("cryptsetup open $dev luks") for c in opening), opening)
        check("the disk is mounted where the keys are written", opening[-1] == "mount /dev/qubes_dom0/root /mnt/sysimage-ssh", opening[-1])
        check("the disk is closed with three separate commands",
              closing == ["umount /mnt/sysimage-ssh", "vgchange -an", "cryptsetup close luks"], closing)


@contextlib.contextmanager
def unittest_patch(obj, **attrs):
    old = {name: getattr(obj, name) for name in attrs}
    for name, value in attrs.items():
        setattr(obj, name, value)
    try:
        yield
    finally:
        for name, value in old.items():
            setattr(obj, name, value)


def main():
    try:
        testbed_api_checks()
        customboot_checks()
        serial_console_checks()
        service_control_checks()
        store_asset_checks()
        gadget_control_checks()
        power_press_checks()
        testbed_control_checks()
    finally:
        shutil.rmtree(TMP, ignore_errors=True)
    print("%d check(s) failed" % len(FAILED) if FAILED else "all checks passed")
    sys.exit(1 if FAILED else 0)


if __name__ == "__main__":
    main()
