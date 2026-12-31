#!/usr/bin/env python3
"""Run qubes-i3-xdg-autostart against desktop files and check what starts.

    i3_autostart_harness.py PATH_TO_i3_settings_qubes_CHECKOUT

The script is sourced by bash, which then waits for the background jobs it
started, so every application that is going to run has finished when the
result is read. Each application appends its own name to one log file. Exit
status 0 means that every scenario started exactly the expected set.
"""
import os
import subprocess
import sys
import tempfile


def desktop(path, *groups):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="ascii") as out:
        for header, keys in groups:
            out.write(f"[{header}]\n")
            for key, value in keys:
                out.write(f"{key}={value}\n")
            out.write("\n")


def run(script, env):
    subprocess.run(
        ["bash", "-c", '. "$1"; wait', "bash", script],
        env=env, check=True, stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
    try:
        with open(env["HARNESS_LOG"], encoding="ascii") as log:
            return sorted(log.read().split())
    except FileNotFoundError:
        return []


def main():
    script = os.path.join(sys.argv[1], "qubes-i3-xdg-autostart")
    failed = False

    def scenario(label, expected, build):
        nonlocal failed
        with tempfile.TemporaryDirectory(prefix="i3-autostart.") as tmp:
            log = os.path.join(tmp, "log")
            env = {"PATH": os.environ["PATH"], "LANG": "C.UTF-8",
                   "HOME": tmp, "HARNESS_LOG": log,
                   "XDG_CONFIG_HOME": os.path.join(tmp, "home")}
            build(tmp, env)
            actual = run(script, env)
        status = "OK  " if actual == expected else "FAIL"
        failed |= actual != expected
        print(f"{status} {label}: started {actual}, expected {expected}")

    def entry(name, log):
        return ("Desktop Entry", [
            ("Name", name), ("Exec", f"printf '%s\\n' {name} >> '{log}'")])

    def several_config_dirs(tmp, env):
        log = env["HARNESS_LOG"]
        first, second = os.path.join(tmp, "one"), os.path.join(tmp, "two")
        env["XDG_CONFIG_DIRS"] = f"{first}:{second}"
        desktop(os.path.join(first, "autostart", "a.desktop"),
                entry("first", log))
        desktop(os.path.join(second, "autostart", "b.desktop"),
                entry("second", log))
        desktop(os.path.join(tmp, "home", "autostart", "c.desktop"),
                entry("home", log))

    def one_config_dir(tmp, env):
        log = env["HARNESS_LOG"]
        only = os.path.join(tmp, "only")
        env["XDG_CONFIG_DIRS"] = only
        desktop(os.path.join(only, "autostart", "a.desktop"),
                entry("only", log))

    def desktop_action(tmp, env):
        log = env["HARNESS_LOG"]
        desktop(os.path.join(tmp, "home", "autostart", "app.desktop"),
                entry("application", log),
                ("Desktop Action Extra", [
                    ("Name", "extra"),
                    ("Exec", f"printf '%s\\n' action >> '{log}'")]))
        env["XDG_CONFIG_DIRS"] = os.path.join(tmp, "nothing")

    def exec_only_in_action(tmp, env):
        log = env["HARNESS_LOG"]
        desktop(os.path.join(tmp, "home", "autostart", "app.desktop"),
                ("Desktop Entry", [("Name", "application"),
                                   ("Exec", f"printf '%s\\n' application "
                                            f">> '{log}'")]),
                ("Desktop Action New", [
                    ("Exec", f"printf '%s\\n' action >> '{log}'")]))
        env["XDG_CONFIG_DIRS"] = os.path.join(tmp, "nothing")

    scenario("several XDG_CONFIG_DIRS entries and XDG_CONFIG_HOME",
             ["first", "home", "second"], several_config_dirs)
    scenario("one XDG_CONFIG_DIRS entry", ["only"], one_config_dir)
    scenario("Desktop Action with its own Name and Exec",
             ["application"], desktop_action)
    scenario("Desktop Action with an Exec only",
             ["application"], exec_only_in_action)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
