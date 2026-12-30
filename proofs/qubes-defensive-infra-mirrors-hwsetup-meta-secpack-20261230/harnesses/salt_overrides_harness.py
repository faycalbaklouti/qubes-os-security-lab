#!/usr/bin/env python3
"""Checks of qubes-mgmt-salt-base-overrides on Python 3.

REPO_DIR is a checkout of qubes-mgmt-salt-base-overrides. Salt is not
needed: the few salt modules that the code imports are small stand-ins.
Exit status 0 only when every check passes.
"""
import importlib.util
import os
import pathlib
import re
import shutil
import sys
import tempfile
import types

import wrapt  # noqa: F401  (the patches register their wrappers with it)

REPO = pathlib.Path(os.environ["REPO_DIR"]).resolve()
FAILED = []


def check(name, ok, detail=""):
    print(("ok   " if ok else "FAIL ") + name + (" -- " + str(detail) if detail and not ok else ""))
    if not ok:
        FAILED.append(name)


def module(name, **attrs):
    mod = types.ModuleType(name)
    mod.__dict__.update(attrs)
    sys.modules[name] = mod
    parent, _, child = name.rpartition(".")
    if parent:
        setattr(sys.modules[parent], child, mod)
    return mod


def install_salt_stand_ins(version_info):
    class SaltConfigurationError(Exception):
        pass

    module("salt", __path__=[])
    module("salt.version", __saltstack_version__=types.SimpleNamespace(info=version_info))
    module("salt.utils", is_windows=lambda: False, warn_until=lambda *a, **k: None, sanitize_win_path_string=lambda p: p)
    module("salt.utils.decorators", which=lambda name: (lambda func: func))
    module("salt.utils.dictupdate", update=lambda dest, upd, *a: dest)
    module("salt.exceptions", SaltConfigurationError=SaltConfigurationError)
    module("salt.defaults", __path__=[])
    module("salt.defaults.exitcodes", EX_GENERIC=1)
    module("salt.ext", __path__=[])
    module("salt.ext.six", __path__=[])
    module("salt.ext.six.moves", __path__=[])
    module("salt.ext.six.moves.urllib", __path__=[])
    module("salt.ext.six.moves.urllib.parse", urlparse=None, urlunparse=None)

    def read_conf_file(path):
        raise SaltConfigurationError("broken " + path)

    module("salt.config", log=types.SimpleNamespace(debug=print, error=lambda *a: None, warning=lambda *a: None),
           _read_conf_file=read_conf_file, include_config=lambda *a, **k: {})
    return SaltConfigurationError


def load_file(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def patches_checks():
    print("# src/qubessaltpatches")
    install_salt_stand_ins((2015, 5, 0, 0))
    sys.path.insert(0, str(REPO / "src"))
    try:
        import qubessaltpatches  # noqa: F401
        error = None
    except Exception as exc:  # pylint: disable=broad-except
        error = repr(exc)
        for name in [n for n in sys.modules if n.startswith("qubessaltpatches")]:
            del sys.modules[name]
    check("on a Salt before 2015.5.5 the package imports and sets up salt.utils.url", error is None, error)
    if error is None:
        check("salt.utils.url is the url module of the package", sys.modules["salt.utils.url"] is sys.modules["qubessaltpatches.url"])

    update = load_file("qsp_update", REPO / "src/qubessaltpatches/update.py")
    try:
        merged = update.update({"a": {"x": 1}, "l": [1]}, {"a": {"y": 2}, "l": [2]})
        error = None
    except Exception as exc:  # pylint: disable=broad-except
        merged, error = None, repr(exc)
    check("update() merges dictionaries and lists on Python 3.12", merged == {"a": {"x": 1, "y": 2}, "l": [1, 2]}, error or merged)
    try:
        update.update([], {})
        raised = False
    except TypeError:
        raised = True
    except Exception as exc:  # pylint: disable=broad-except
        raised = repr(exc)
    check("update() still refuses types that are not mappings", raised is True, raised)

    config = load_file("qsp_config", REPO / "src/qubessaltpatches/config.py")
    broken = pathlib.Path(tempfile.mkdtemp(prefix="salt-overrides-harness")) / "broken.conf"
    broken.write_text("x")
    try:
        config.include_config([str(broken)], "/etc/salt/minion", False, exit_on_config_errors=True)
        outcome = "no exit"
    except SystemExit as exc:
        outcome = exc.code
    except Exception as exc:  # pylint: disable=broad-except
        outcome = repr(exc)
    check("include_config() exits with the generic code for a broken file", outcome == 1, outcome)
    shutil.rmtree(broken.parent)


def locale_module():
    spec = importlib.util.spec_from_file_location("localemod", REPO / "_modules/localemod.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    mod.calls = []
    mod.__grains__ = {"os_family": "RedHat", "os": "Fedora"}
    return mod


def localemod_checks():
    print("# _modules/localemod.py")
    mod = locale_module()
    mod.__salt__ = {"cmd.run": lambda cmd: "no colon in this first line\n   System Locale: LANG=en_US.UTF-8\n                  LC_TIME=\"C\"\n       VC Keymap: us"}
    try:
        parsed, error = mod._parse_localectl(), None
    except Exception as exc:  # pylint: disable=broad-except
        parsed, error = None, repr(exc)
    check("a localectl output without a colon in its first line is parsed", parsed is not None and parsed.get("LANG") == "en_US.UTF-8", error or parsed)

    def run_set(locale, os_family="RedHat"):
        calls = []
        mod.__grains__["os_family"] = os_family
        mod.__salt__ = {
            "cmd.run": lambda cmd: "   System Locale: LANG=en_US.UTF-8\n                  LC_TIME=C",
            "cmd.retcode": lambda cmd, **kwargs: calls.append((cmd, kwargs)) or 0,
        }
        try:
            result = mod.set_locale(locale)
            return result, calls, None
        except Exception as exc:  # pylint: disable=broad-except
            return None, calls, repr(exc)

    result, calls, error = run_set("de_DE.UTF-8")
    expected = ["localectl", "set-locale", "LANG=de_DE.UTF-8", "LC_TIME=C"]
    check("set_locale() on RedHat gives localectl one argument per variable", result is True and [c[0] for c in calls] == [expected] and calls[0][1] == {"python_shell": False},
          error or calls)
    hostile = 'de_DE.UTF-8" --root=/x "foo'
    result, calls, error = run_set(hostile)
    got = calls[0][0] if calls else None
    check("a locale with quotes and spaces stays one argument", got is not None and got.count(f"LANG={hostile}") == 1 and len(got) == 4, error or got)
    result, calls, error = run_set("de_DE.UTF-8 --foo", "Gentoo")
    check("set_locale() on Gentoo gives eselect the locale as one argument", [c[0] for c in calls] == [["eselect", "--brief", "locale", "set", "de_DE.UTF-8 --foo"]], error or calls)

    supported = ["en_US.UTF-8 UTF-8", "aXb UTF-8"]

    def search(path, pattern):
        return any(re.search(pattern, line) for line in supported)

    replaced = []
    mod.__grains__ = {"os": "Debian", "os_family": "Debian"}
    mod.__salt__ = {
        "file.search": search,
        "file.replace": lambda path, pattern, repl, **kw: replaced.append(pattern),
        "cmd.retcode": lambda cmd, **kwargs: 0,
    }
    mod.gen_locale = getattr(mod.gen_locale, "__wrapped__", mod.gen_locale)
    check("gen_locale() accepts a locale that is listed", mod.gen_locale("en_US.UTF-8 UTF-8") == 0)
    check("gen_locale() does not take a pattern for a locale", mod.gen_locale("a.b UTF-8") is False)
    check("the regular expression for locale.gen is escaped", all(re.escape("en_US.UTF-8 UTF-8") in p for p in replaced), replaced)


def main():
    patches_checks()
    localemod_checks()
    print("%d check(s) failed" % len(FAILED) if FAILED else "all checks passed")
    sys.exit(1 if FAILED else 0)


if __name__ == "__main__":
    main()
