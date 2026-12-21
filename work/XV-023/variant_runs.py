#!/usr/bin/env python3
"""Run the XV-023 variant searches through xenidx.py's own Index and Encoder.

One process loads the embedding model once and runs, for each lead, one
`similar` on the lead's function and two `query` runs that describe the
code pattern, with k=10, printing the same TSV as `xenidx.py`.
"""
import contextlib
import io
import sys

sys.path.insert(0, "/srv/lanes/xenwave")
import numpy as np  # noqa: E402
import xenidx  # noqa: E402

LC = "r44:tools/libs/light/libxl_create.c:"
LDV = "r44:tools/libs/light/libxl_device.c:"
LDK = "r44:tools/libs/light/libxl_disk.c:"
LDM = "r44:tools/libs/light/libxl_dm.c:"

RUNS = [
    ("X44-0216-01", LC + "do_domain_soft_reset", [
        "state struct allocated zero-filled and never initialised, then an error path calls its dispose function which closes a file descriptor field",
        "dispose closes descriptor when field is greater or equal to zero although the init function that sets it to -1 was not called"]),
    ("X44-0216-02", LC + "soft_reset_dm_suspended", [
        "asynchronous completion callback receives an error code and ignores it, continuing with a destructive operation",
        "device model suspend done callback does not check rc before destroying the domain"]),
    ("X44-0216-03", LC + "do_domain_create", [
        "deep copy of the domain configuration is not disposed when the initiator returns AO_CREATE_FAIL on an error",
        "heap copy allocated without gc leaked on early error exit of an asynchronous operation initiator"]),
    ("X44-0216-04", LC + "libxl_domain_soft_reset", [
        "address of a local stack variable stored in asynchronous operation state that outlives the function",
        "AO_INPROGRESS returned while gc-allocated state keeps a pointer to the initiator's stack frame"]),
    ("X44-0216-05", LC + "domcreate_launch_dm", [
        "error path completes the operation after starting an asynchronous child spawn whose callback is still pending",
        "goto error_out calls the completion function although an asynchronous sub-operation was already started"]),
    ("X44-0218-01", LDV + "backend_watch_callback", [
        "nested ao created for every xenstore watch event and not freed on some branches",
        "per-event allocation leaked in a long-running watch callback of a daemon"]),
    ("X44-0218-02", LDV + "remove_device", [
        "gc used after the ao that owns it was freed by a synchronous completion callback",
        "function keeps using its allocation context after starting an operation that may complete synchronously and free it"]),
    ("X44-0218-03", LDV + "add_device", [
        "reference count incremented without dispatching asynchronous work while the return value says work was dispatched",
        "function returns 0 meaning an ao was dispatched when nothing was dispatched, so the caller never frees it"]),
    ("X44-0218-04", LDV + "remove_device", [
        "reference counter decremented before a fallible destroy call and not restored when it fails",
        "refcount underflow when the same removal is retried after an error path"]),
    ("X44-0218-05", LDV + "libxl_device_events_handler", [
        "stack allocated structure registered as a xenstore watch before returning AO_INPROGRESS",
        "local variable holding a libxl__ev_xswatch used by callbacks after the function returns"]),
    ("X44-0218-06", LDV + "libxl__device_add_async", [
        "return value of libxl__device_generic_add ignored inside a xenstore transaction that is then committed",
        "xenstore transaction committed after an unchecked error from a helper that writes nodes and permissions"]),
    ("X44-0219-01", LDK + "libxl_evenable_disk_eject", [
        "reads the backend pointer from the guest-writable frontend directory instead of the libxl directory",
        "toolstack trusts a frontend xenstore node to locate the backend of a device"]),
    ("X44-0219-02", LDK + "disk_eject_xswatch_callback", [
        "sscanf return value not checked so the output buffer stays uninitialised before strcmp",
        "event allocated before validation and leaked on an early return"]),
    ("X44-0219-03", LDK + "cdrom_insert_stubdom_ejected", [
        "timeout completes the ao while an embedded ao_device remove or add still has watches and timers registered",
        "operation state freed while a nested device add or remove started from it is still in progress"]),
    ("X44-0219-04", LDK + "libxl__evdisable_disk_eject", [
        "structure cleared with memset instead of libxl__ev_xswatch_init so slot 0 looks registered",
        "watch deregistered on an error path although it was never registered"]),
    ("X44-0220-01", LDK + "cdrom_insert_done", [
        "QMP connection error callback reached while a device operation is pending completes the ao",
        "libxl__ev_qmp left connected with a stale callback during a later asynchronous phase"]),
    ("X44-0220-02", LDK + "libxl__device_disk_find_local_path", [
        "checks the backend domain name instead of the backend domain id to decide whether a disk is in a driver domain",
        "reads physical-device-path from a driver domain backend directory and uses it as a local path"]),
    ("X44-0223-01", LDM + "spawn_qmp_proxy", [
        "kill a process by a pid read from xenstore at teardown after the process may have exited",
        "pid of a helper process stored and signalled later without checking it is still the same process"]),
    ("X44-0223-02", LDM + "qmp_proxy_spawn_outcome", [
        "xenstore node written by a helper process is never removed when the domain is destroyed",
        "device-model xenstore directory of a stub domain not cleaned up on destruction"]),
    ("V-023-01", LDV + "libxl__live_device_backend_path", [
        "function returns NULL on a xenstore read failure and the caller formats the NULL into a xenstore path",
        "reads the dom0-only /libxl path from a driver domain where the read is refused"]),
]


def hits_text(hits):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        xenidx.print_hits(hits)
    return buf.getvalue()


def main():
    idx = xenidx.Index(xenidx.INDEX)
    enc = idx.encoder()
    for lead, spec, queries in RUNS:
        hits = idx.find(spec)
        vec = np.asarray(idx.vectors[[int(r["vector"]) for r in hits]], dtype=np.float32).mean(0)
        vec /= np.linalg.norm(vec) or 1.0
        print(f"### {lead} similar {spec} -k 10")
        print(hits_text(idx.rank(vec, hits[0]["tree"], 10)), end="")
        for q in queries:
            qv = enc.encode([q], query=True)[0]
            print(f"### {lead} query --tree r44 {q!r} -k 10")
            print(hits_text(idx.rank(qv, "r44", 10)), end="")


if __name__ == "__main__":
    main()
