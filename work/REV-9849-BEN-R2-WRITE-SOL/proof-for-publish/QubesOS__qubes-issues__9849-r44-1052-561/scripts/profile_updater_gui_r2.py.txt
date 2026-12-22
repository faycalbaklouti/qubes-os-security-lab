#!/usr/bin/env python3
import argparse
import asyncio
import collections
import json
import os
import sys
import time

import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib

import qubesadmin
import qubesadmin.app
import qubesadmin.events
import qubesadmin.vm
from qui.updater import updater as updater_mod
from qui.updater.summary_page import SummaryPage, RestartRowWrapper
from qui.updater.utils import UpdateStatus


class Profiler:
    def __init__(self):
        self.phase = "init"
        self.t_start = time.monotonic()
        self.rpcs = []
        self.events = []
        self.subphases = collections.defaultdict(float)
        self.subphase_counts = collections.defaultdict(int)
        self.heartbeat_gaps_ms = []
        self._last_hb = None
        self._hb_source = None
        self.cache_before_conn = None
        self.cache_after_conn = None
        self.conn_established_event = asyncio.Event()
        self.next_calls = []
        self.restart_phase_calls = []
        self.cancel_calls = []
        self.mid_eval_next_sensitive = []
        self.mid_eval_toplevels = []
        self.app_ref = None

    def now_ms(self):
        return (time.monotonic() - self.t_start) * 1000.0

    def start_heartbeat(self):
        self._last_hb = time.monotonic()
        self.heartbeat_gaps_ms = []

        def _tick():
            now = time.monotonic()
            gap_ms = (now - self._last_hb) * 1000.0
            self.heartbeat_gaps_ms.append(round(gap_ms, 2))
            self._last_hb = now
            return True

        self._hb_source = GLib.timeout_add(10, _tick)

    def stop_heartbeat(self):
        if self._hb_source is not None:
            GLib.source_remove(self._hb_source)
            self._hb_source = None

    def snapshot_cache(self, qapp):
        vms = list(qapp.domains._vms.values())
        return {
            "cache_enabled": qapp.cache_enabled,
            "domains_initialized": qapp.domains._initialized,
            "known_names_count": len(qapp.domains._known_names),
            "vms_obj_count": len(vms),
            "with_props_cache": sum(1 for v in vms if bool(v._properties_cache)),
            "with_power_cache": sum(1 for v in vms if v._power_state_cache is not None),
            "with_features_cache": sum(
                1 for v in vms
                if bool(v.features._values_cache) or bool(v.features._missing_cache)
            ),
        }

    def summarize_rpcs(self, phase_name):
        subset = [r for r in self.rpcs if r["phase"] == phase_name]
        by_method = {}
        for r in subset:
            m = r["method"]
            if m not in by_method:
                by_method[m] = {"count": 0, "total_ms": 0.0, "durs": [], "bytes": 0, "errors": 0}
            by_method[m]["count"] += 1
            by_method[m]["total_ms"] += r["dur_ms"]
            by_method[m]["durs"].append(r["dur_ms"])
            by_method[m]["bytes"] += r["resp_bytes"]
            if r["err"]:
                by_method[m]["errors"] += 1
        out = {}
        for m, st in sorted(by_method.items(), key=lambda kv: -kv[1]["total_ms"]):
            durs = sorted(st["durs"])
            n = len(durs)
            out[m] = {
                "count": n,
                "total_ms": round(st["total_ms"], 2),
                "mean_ms": round(st["total_ms"] / n, 3),
                "p50_ms": round(durs[n // 2], 3),
                "p95_ms": round(durs[int(n * 0.95)], 3),
                "max_ms": round(durs[-1], 3),
                "resp_bytes": st["bytes"],
                "errors": st["errors"],
            }
        return {
            "total_calls": len(subset),
            "total_rpc_ms": round(sum(r["dur_ms"] for r in subset), 2),
            "by_method": out,
        }


def install_hooks(prof, qapp_ref, intercept_restart=True, skip_conn_invalidate=False, deny_getalldata=None, prefetch_next=False):
    orig_call = qubesadmin.app.QubesLocal.qubesd_call

    def wrapped_call(self, dest, method, arg=None, payload=None, payload_stream=None):
        t0 = time.monotonic()
        err = None
        resp_len = 0
        try:
            if deny_getalldata and method == "admin.vm.GetAllData":
                if deny_getalldata == "PermissionDenied":
                    raise qubesadmin.exc.PermissionDenied("admin.vm.GetAllData denied by policy (simulated non-dom0 interface qube)")
                elif deny_getalldata == "QubesDaemonAccessError":
                    raise qubesadmin.exc.QubesDaemonAccessError("Service call error: Request refused (simulated qrexec policy deny)")
                else:
                    raise ValueError(f"Unknown deny_getalldata mode: {deny_getalldata}")
            res = orig_call(self, dest, method, arg, payload, payload_stream)
            if isinstance(res, (bytes, bytearray)):
                resp_len = len(res)
            return res
        except Exception as exc:
            err = type(exc).__name__
            raise
        finally:
            dur_ms = (time.monotonic() - t0) * 1000.0
            prof.rpcs.append({
                "phase": prof.phase,
                "t_ms": round((t0 - prof.t_start) * 1000.0, 2),
                "dur_ms": round(dur_ms, 3),
                "dest": dest,
                "method": method,
                "arg": arg,
                "resp_bytes": resp_len,
                "err": err,
            })

    qubesadmin.app.QubesLocal.qubesd_call = wrapped_call

    orig_handle = qubesadmin.events.EventsDispatcher.handle

    def wrapped_handle(self, subject_name, event, **kwargs):
        if event == "connection-established":
            prof.cache_before_conn = prof.snapshot_cache(self.app)
            if skip_conn_invalidate:
                prof.events.append({
                    "t_ms": round(prof.now_ms(), 2),
                    "event": "connection-established-skipped-invalidate",
                })
                prof.cache_after_conn = prof.snapshot_cache(self.app)
                prof.conn_established_event.set()
                return
        res = orig_handle(self, subject_name, event, **kwargs)
        if event == "connection-established":
            prof.cache_after_conn = prof.snapshot_cache(self.app)
            prof.events.append({
                "t_ms": round(prof.now_ms(), 2),
                "event": "connection-established",
            })
            prof.conn_established_event.set()
        return res

    qubesadmin.events.EventsDispatcher.handle = wrapped_handle

    orig_derived = qubesadmin.vm.QubesVM._get_derived_vms

    @staticmethod
    def wrapped_derived(vm):
        if prof.phase == "next_clicked" and prof.app_ref is not None:
            prof.mid_eval_next_sensitive.append(prof.app_ref.next_button.get_sensitive())
            prof.mid_eval_toplevels.append([
                w.get_title() for w in Gtk.Window.list_toplevels() if w.get_visible()
            ])
        t0 = time.monotonic()
        try:
            return orig_derived(vm)
        finally:
            if prof.phase == "next_clicked":
                prof.subphases["derived_vms_ms"] += (time.monotonic() - t0) * 1000.0
                prof.subphase_counts["derived_vms_calls"] += 1

    qubesadmin.vm.QubesVM._get_derived_vms = wrapped_derived

    orig_is_running = qubesadmin.vm.QubesVM.is_running

    def wrapped_is_running(self):
        t0 = time.monotonic()
        try:
            return orig_is_running(self)
        finally:
            if prof.phase == "next_clicked":
                prof.subphases["is_running_ms"] += (time.monotonic() - t0) * 1000.0
                prof.subphase_counts["is_running_calls"] += 1

    qubesadmin.vm.QubesVM.is_running = wrapped_is_running

    orig_row_init = RestartRowWrapper.__init__

    def wrapped_row_init(self, *a, **kw):
        t0 = time.monotonic()
        try:
            return orig_row_init(self, *a, **kw)
        finally:
            if prof.phase == "next_clicked":
                prof.subphases["restart_row_init_ms"] += (time.monotonic() - t0) * 1000.0
                prof.subphase_counts["restart_row_init_calls"] += 1

    RestartRowWrapper.__init__ = wrapped_row_init

    orig_select_rows = SummaryPage.select_rows

    def wrapped_select_rows(self):
        t0 = time.monotonic()
        try:
            return orig_select_rows(self)
        finally:
            if prof.phase == "next_clicked":
                prof.subphases["select_rows_ms"] += (time.monotonic() - t0) * 1000.0

    SummaryPage.select_rows = wrapped_select_rows

    orig_populate = SummaryPage.populate_restart_list

    def wrapped_populate(self, *a, **kw):
        if prefetch_next and hasattr(qapp_ref.domains, "prefetch_properties"):
            t_pf0 = time.monotonic()
            qapp_ref.domains.prefetch_properties()
            if prof.phase == "next_clicked":
                prof.subphases["prefetch_properties_ms"] += (time.monotonic() - t_pf0) * 1000.0
                prof.subphase_counts["prefetch_properties_calls"] += 1
        return orig_populate(self, *a, **kw)

    SummaryPage.populate_restart_list = wrapped_populate

    orig_show = SummaryPage.show

    def wrapped_show(self, *a, **kw):
        t0 = time.monotonic()
        try:
            return orig_show(self, *a, **kw)
        finally:
            if prof.phase == "next_clicked":
                prof.subphases["summary_show_ms"] += (time.monotonic() - t0) * 1000.0

    SummaryPage.show = wrapped_show

    orig_next = updater_mod.QubesUpdater.next_clicked

    def wrapped_next(self, emitter, skip_intro=False):
        t0 = time.monotonic()
        page_before = (
            "intro" if self.intro_page.is_visible
            else "progress" if self.progress_page.is_visible
            else "summary" if self.summary_page.is_visible
            else "other"
        )
        sens_before = self.next_button.get_sensitive()
        label_before = self.next_button.get_label()
        res = orig_next(self, emitter, skip_intro=skip_intro)
        t1 = time.monotonic()
        page_after = (
            "intro" if self.intro_page.is_visible
            else "progress" if self.progress_page.is_visible
            else "summary" if self.summary_page.is_visible
            else "other"
        )
        prof.next_calls.append({
            "t0_ms": round((t0 - prof.t_start) * 1000.0, 2),
            "t1_ms": round((t1 - prof.t_start) * 1000.0, 2),
            "dur_ms": round((t1 - t0) * 1000.0, 2),
            "page_before": page_before,
            "page_after": page_after,
            "next_sensitive_before": sens_before,
            "next_sensitive_after": self.next_button.get_sensitive(),
            "next_label_before": label_before,
            "next_label_after": self.next_button.get_label(),
            "summary_rows": len(self.summary_page.list_store) if self.summary_page.list_store is not None else None,
        })
        return res

    updater_mod.QubesUpdater.next_clicked = wrapped_next

    orig_cancel = updater_mod.QubesUpdater.cancel_clicked

    def wrapped_cancel(self, emitter):
        page_before = (
            "intro" if self.intro_page.is_visible
            else "progress" if self.progress_page.is_visible
            else "summary" if self.summary_page.is_visible
            else "other"
        )
        t0 = time.monotonic()
        res = orig_cancel(self, emitter)
        page_after = (
            "intro" if self.intro_page.is_visible
            else "progress" if self.progress_page.is_visible
            else "summary" if self.summary_page.is_visible
            else "other"
        )
        prof.cancel_calls.append({
            "t_ms": round((t0 - prof.t_start) * 1000.0, 2),
            "page_before": page_before,
            "page_after": page_after,
        })
        return res

    updater_mod.QubesUpdater.cancel_clicked = wrapped_cancel

    if intercept_restart:
        async def intercepted_restart(self, show_only_error=True, show_success=False):
            selected = [r.name for r in self.summary_page.list_store if r.selected]
            prof.restart_phase_calls.append({
                "t_ms": round(prof.now_ms(), 2),
                "selected_vms": selected,
                "selected_count": len(selected),
            })
            self.main_window.hide()

        updater_mod.QubesUpdater._restart_phase = intercepted_restart


def get_widget_screen_center(widget, main_window):
    win = main_window.get_window()
    alloc = widget.get_allocation()
    _, ox, oy = win.get_origin()
    tx, ty = widget.translate_coordinates(main_window, alloc.width // 2, alloc.height // 2)
    return {
        "x": int(ox + tx),
        "y": int(oy + ty),
        "alloc": [alloc.x, alloc.y, alloc.width, alloc.height],
        "origin": [ox, oy],
        "translated": [int(tx), int(ty)],
    }


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--templates", default="fedora-44-xfce",
                   help="Comma-separated updated TemplateVM names")
    p.add_argument("--mode", choices=["click", "wait-x11-click"], default="click")
    p.add_argument("--ready-file", default=None,
                   help="In wait-x11-click mode, write button_next screen coords JSON here")
    p.add_argument("--wait-after-ms", type=int, default=1500)
    p.add_argument("--max-wait-s", type=float, default=60.0)
    p.add_argument("--no-intercept-restart", action="store_true",
                   help="Let real _restart_phase execute (e.g. for real double-click test)")
    p.add_argument("--skip-conn-invalidate", action="store_true")
    p.add_argument("--fix-events-loop", action="store_true")
    p.add_argument("--disable-cache", action="store_true")
    p.add_argument("--prefetch-next", action="store_true", help="Call qapp.domains.prefetch_properties() at start of populate_restart_list()")
    p.add_argument("--prefetch-startup", action="store_true", help="Call qapp.domains.prefetch_properties() before QubesUpdater startup")
    p.add_argument("--deny-getalldata", choices=["PermissionDenied", "QubesDaemonAccessError"], default=None, help="Simulate policy denial of admin.vm.GetAllData")
    p.add_argument("--out", required=True)
    args = p.parse_args()

    prof = Profiler()
    qapp = qubesadmin.Qubes()
    install_hooks(
        prof,
        qapp,
        intercept_restart=not args.no_intercept_restart,
        skip_conn_invalidate=args.skip_conn_invalidate,
        deny_getalldata=args.deny_getalldata,
        prefetch_next=args.prefetch_next,
    )

    prof.phase = "parse_args"
    cliargs = updater_mod.parse_args(["--log", "INFO"], qapp)
    loop = asyncio.get_event_loop()

    prof.phase = "startup"
    t_startup0 = time.monotonic()
    app = updater_mod.QubesUpdater(qapp, cliargs, loop)
    prof.app_ref = app
    if args.disable_cache:
        qapp.cache_enabled = False
    if args.prefetch_startup and not args.disable_cache and hasattr(qapp.domains, "prefetch_properties"):
        qapp.domains.prefetch_properties()
    app.run()
    startup_ms = (time.monotonic() - t_startup0) * 1000.0
    cache_after_startup = prof.snapshot_cache(qapp)
    orig_listen_task_exc = None
    if app.listen_events_task.done() and not app.listen_events_task.cancelled():
        exc = app.listen_events_task.exception()
        if exc is not None:
            orig_listen_task_exc = f"{type(exc).__name__}: {exc}"

    tmpl_names = [t.strip() for t in args.templates.split(",") if t.strip()]

    async def driver():
        prof.phase = "wait_conn_established"
        if args.fix_events_loop and not args.disable_cache:
            if app.listen_events_task.done():
                app.listen_events_task = loop.create_task(
                    app.dispatcher.listen_for_events()
                )
            try:
                await asyncio.wait_for(prof.conn_established_event.wait(), timeout=10.0)
            except asyncio.TimeoutError:
                prof.events.append({"t_ms": round(prof.now_ms(), 2), "event": "conn-timeout"})
        else:
            await asyncio.sleep(0.3)

        prof.phase = "prep_progress_page"
        for row in app.intro_page.list_store:
            row.selected = row.name in tmpl_names
        vms_to_update = app.intro_page.get_vms_to_update()
        app.intro_page.active = False
        app.progress_page.vms_to_update = vms_to_update
        app.progress_page.settings = app.settings
        app.progress_page.progress_list.set_model(vms_to_update.list_store_raw)
        app.progress_page.show()
        for row in vms_to_update:
            row.set_update_progress(100)
            row.set_status(UpdateStatus.Success)
            row.append_text_view(f"Updating {row.name}\nUpdated successfully.\n")
        app.progress_page.set_total_progress(100)
        app.header_label.set_text("Update finished")
        app.cancel_button.set_visible(False)
        app.next_button.set_sensitive(True)
        app.main_window.present()

        await asyncio.sleep(0.5)
        cache_before_next = prof.snapshot_cache(qapp)
        btn_coords = get_widget_screen_center(app.next_button, app.main_window)

        prof.phase = "next_clicked"
        prof.start_heartbeat()
        await asyncio.sleep(0.15)

        if args.mode == "click":
            t_click0 = time.monotonic()
            app.next_button.clicked()
            t_click1 = time.monotonic()
            await asyncio.sleep(0.2)
            prof.stop_heartbeat()
        else:
            if args.ready_file:
                with open(args.ready_file, "w") as f:
                    json.dump({"button_next": btn_coords, "pid": os.getpid()}, f)
            deadline = time.monotonic() + args.max_wait_s
            while not prof.next_calls and time.monotonic() < deadline and not app.exit_future.done():
                await asyncio.sleep(0.05)
            await asyncio.sleep(args.wait_after_ms / 1000.0)
            prof.stop_heartbeat()

        cache_after_next = prof.snapshot_cache(qapp)

        toplevels = [w.get_title() for w in Gtk.Window.list_toplevels() if w.get_visible()]

        max_hb_gap = max(prof.heartbeat_gaps_ms) if prof.heartbeat_gaps_ms else 0.0
        gaps_over_50 = [g for g in prof.heartbeat_gaps_ms if g >= 50.0]

        result = {
            "templates": tmpl_names,
            "mode": args.mode,
            "skip_conn_invalidate": args.skip_conn_invalidate,
            "fix_events_loop": args.fix_events_loop,
            "disable_cache": args.disable_cache,
            "prefetch_next": args.prefetch_next,
            "prefetch_startup": args.prefetch_startup,
            "deny_getalldata": args.deny_getalldata,
            "orig_listen_task_exc": orig_listen_task_exc,
            "domain_count": len(qapp.domains._known_names) or len(qapp.domains._vms),
            "startup_ms": round(startup_ms, 2),
            "cache_after_startup": cache_after_startup,
            "cache_before_conn": prof.cache_before_conn,
            "cache_after_conn": prof.cache_after_conn,
            "cache_before_next": cache_before_next,
            "cache_after_next": cache_after_next,
            "button_next_coords": btn_coords,
            "events": prof.events,
            "next_calls": prof.next_calls,
            "restart_phase_calls": prof.restart_phase_calls,
            "cancel_calls": prof.cancel_calls,
            "gtk_heartbeat": {
                "ticks": len(prof.heartbeat_gaps_ms),
                "max_gap_ms": round(max_hb_gap, 2),
                "gaps_over_50ms": gaps_over_50,
            },
            "subphases": {k: round(v, 2) for k, v in prof.subphases.items()},
            "subphase_counts": dict(prof.subphase_counts),
            "rpcs_startup": prof.summarize_rpcs("startup"),
            "rpcs_next_clicked": prof.summarize_rpcs("next_clicked"),
            "visible_toplevels_after": toplevels,
            "mid_eval_next_sensitive": prof.mid_eval_next_sensitive,
            "mid_eval_toplevels": prof.mid_eval_toplevels,
        }
        with open(args.out, "w") as f:
            json.dump(result, f, indent=2)
        print(json.dumps({
            "domain_count": result["domain_count"],
            "startup_ms": result["startup_ms"],
            "next_calls": result["next_calls"],
            "restart_phase_calls": result["restart_phase_calls"],
            "gtk_max_gap_ms": result["gtk_heartbeat"]["max_gap_ms"],
            "subphases": result["subphases"],
            "rpcs_startup_total": result["rpcs_startup"]["total_calls"],
            "rpcs_next_total": result["rpcs_next_clicked"]["total_calls"],
            "rpcs_next_ms": result["rpcs_next_clicked"]["total_rpc_ms"],
            "rpcs_next_methods": {
                k: (v["count"], v["total_ms"])
                for k, v in result["rpcs_next_clicked"]["by_method"].items()
            },
        }, indent=2), flush=True)
        app.exit_updater()

    loop.create_task(driver())
    if not app.exit_future.done():
        loop.run_until_complete(app.exit_future)


if __name__ == "__main__":
    main()
