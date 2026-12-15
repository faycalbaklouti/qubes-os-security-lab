#!/usr/bin/python3
import asyncio
import importlib.resources
import sys
import traceback
import types
from unittest.mock import Mock

import gi

gi.require_version("Gtk", "3.0")
from gi.repository import GLib, Gtk  # noqa: E402

import qubesadmin  # noqa: E402
import qui  # noqa: E402
from qui.updater.intro_page import UpdateRowWrapper  # noqa: E402
from qui.updater.progress_page import ProgressPage  # noqa: E402
from qui.updater.utils import ListWrapper  # noqa: E402


class Inert:
    def __getattr__(self, _name):
        return lambda *_a, **_k: None


def drain():
    ctx = GLib.MainContext.default()
    while ctx.iteration(False):
        pass


def main():
    variant, targets = sys.argv[1], sys.argv[2].split(",")
    print("qui:", qui.__file__)
    print("qubesadmin:", qubesadmin.__file__)
    builder = Gtk.Builder()
    builder.set_translation_domain("desktop-linux-manager")
    glade = importlib.resources.files("qui") / "updater.glade"
    with importlib.resources.as_file(glade) as path:
        builder.add_from_file(str(path))
    app = qubesadmin.Qubes()
    wrapped = ListWrapper(UpdateRowWrapper, builder.get_object("list_store"))
    for name in targets:
        wrapped.append_vm(app.domains[name])
    rows = {row.name: row for row in wrapped}
    page = ProgressPage(builder, Mock(), Inert(), Inert(), Inert(), Mock())
    settings = types.SimpleNamespace(max_concurrency=None)
    try:
        if variant == "main":
            asyncio.run(page.do_update_selected(rows, settings))
        else:
            page.do_update_templates(rows, settings)
        outcome = f"OK retcode={page.retcode}"
    except Exception as exc:  # pylint: disable=broad-except
        traceback.print_exc()
        outcome = f"EXCEPTION {type(exc).__name__}: {exc}"
    drain()
    print("RESULT:", outcome)
    for name, row in rows.items():
        text = row.buffer
        longest = max((len(line) for line in text.split("\n")), default=0)
        print(
            f"ROW {name}: status={row.status} progress={row.get_update_progress()} "
            f"text_chars={len(text)} longest_line={longest} "
            f"long_tail_seen={'_U62V_LONG_TAIL' in text} "
            f"after_long_seen={'U62V_AFTER_LONG' in text}"
        )


if __name__ == "__main__":
    main()
