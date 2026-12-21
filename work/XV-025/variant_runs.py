#!/usr/bin/env python3
"""XV-025 variant searches through xenidx.py's own Index and Encoder.

One process loads the embedding model once and, for each lead that was not
refuted, runs one `similar` on the lead's function and two `query` runs that
describe the code pattern, with k=10, printing the same TSV as `xenidx.py`.
"""
import contextlib
import io
import sys

sys.path.insert(0, "/srv/lanes/xenwave")
import numpy as np  # noqa: E402
import xenidx  # noqa: E402

J = "r44:tools/libs/light/libxl_json.c:"
N = "r44:tools/libs/light/libxl_nic.c:"
P = "r44:tools/libs/light/libxl_pci.c:"
Q = "r44:tools/libs/light/libxl_qmp.c:"

RUNS = [
    ("X44-0236-01", J + "libxl__json_parse", [
        "parse untrusted JSON from a socket peer allocating every node on a long-lived garbage collector with a linear scan per allocation",
        "messages from an untrusted peer parsed and kept in memory until the whole asynchronous operation completes"]),
    ("X44-0236-02", J + "libxl__json_object_to_yajl_gen", [
        "pretty print an untrusted JSON tree into an unbounded string for an error log message",
        "log message formats data received from an untrusted peer without a length limit"]),
    ("X44-0236-03", J + "json_callback_number", [
        "strtoll or strtod result checked with errno ERANGE without clearing errno first",
        "number parser treats exponent notation as an integer by looking only for a decimal point"]),
    ("X44-0237-01", J + "libxl__json_object_to_json", [
        "serialize a reply from the device model to text for logging with beautify enabled",
        "output size grows with attacker controlled nesting depth and element count"]),
    ("X44-0239-01", N + "libxl__device_nic_add", [
        "device hot-remove for an HVM guest does not remove the matching device of its stub domain",
        "device added to the guest at runtime is not mirrored to the device model stub domain"]),
    ("X44-0240-01", P + "pci_add_qmp_device_add_cb", [
        "QMP callback registers a retry timer while the QMP connection stays open",
        "timer registered again without checking whether it is already registered"]),
    ("X44-0240-02", P + "pci_add_dm_done", [
        "grant iomem ioport and irq permissions to a domain and do not revoke them when a later step fails",
        "failed device attach leaves hypervisor access permissions granted to the stub domain"]),
    ("X44-0240-03", P + "libxl__device_pci_remove_xenstore", [
        "toolstack waits for the backend state to be connected as proof that the frontend released a device",
        "device removal error return value ignored by the caller which then reports success"]),
    ("X44-0241-02", P + "pci_remove_done", [
        "remove callback ignores the error code of a nested removal and reports success",
        "ownership marker in xenstore cleared although the device detach failed"]),
    ("X44-0241-03", P + "pci_remove_detached", [
        "device reset and IOMMU deassign done before the stub domain stops using the device",
        "xc_deassign_device failure logged and then overwritten with success"]),
    ("X44-0241-04", P + "libxl__grant_igd_opregion_permission", [
        "fread return value compared with less than zero so a short read leaves the buffer uninitialized",
        "value read from PCI config space used as a machine frame number for an iomem permission"]),
    ("X44-0241-05", P + "libxl__device_pci_remove_common", [
        "error path disposes a structure before its init function was called",
        "zero-filled event structure treated as registered because descriptor 0 is valid"]),
    ("X44-0241-06", P + "libxl__is_insecure_pv_passthrough_enabled", [
        "fopen before a cached static early return leaks the file",
        "strtok used in library code called from multiple threads"]),
    ("X44-0241-07", P + "libxl__grant_legacy_vga_permissions", [
        "stub domain id zero used without a check so permissions are granted to domain 0",
        "libxl_get_stubdom_id result passed to a domctl without checking for no stub domain"]),
    ("X44-0241-08", P + "libxl__device_pci_from_xs_be", [
        "xenstore read result passed to sscanf without a NULL check",
        "strtok_r result dereferenced without checking for NULL while parsing an options string"]),
    ("X44-0241-09", P + "device_pci_add_done", [
        "error handler removes an ownership node in xenstore that this call never wrote",
        "failed attach clears the record that a device belongs to another domain"]),
    ("X44-0242-01", Q + "qmp_ev_fd_callback", [
        "connection stays watched for input after the reply so a later error calls the user callback again",
        "callback invoked a second time after the operation already completed"]),
    ("X44-0242-02", Q + "qmp_ev_lock_aquired", [
        "immediate callback queued on the event context cannot be cancelled by dispose",
        "dispose resets the saved error code so a queued callback reports success"]),
    ("X44-0242-03", Q + "qmp_next", [
        "strndup and strncat on socket data with embedded NUL bytes desynchronise the length",
        "FD_SET on a descriptor without checking FD_SETSIZE"]),
    ("X44-0242-04", Q + "qmp_synchronous_send", [
        "synchronous wait loop with a timeout that restarts on every received byte",
        "receive buffer grows without limit until the peer sends a terminator"]),
    ("X44-0242-05", Q + "qmp_handle_response", [
        "protocol greeting accepted repeatedly, each one allocating a new pending command",
        "handler allocates list entries for every message of a given type without a state check"]),
    ("X44-0243-01", Q + "qmp_ev_handle_message", [
        "reply accepted for a command that has not been written to the socket yet",
        "predictable message id lets the peer answer before the request is sent"]),
    ("X44-0243-02", Q + "qmp_ev_callback_readable", [
        "read loop drains a socket until EAGAIN while holding a global lock with no iteration limit",
        "event handler never returns while the untrusted peer keeps sending data"]),
    ("X44-0243-03", Q + "qmp_ev_get_next_msg", [
        "each received message parsed into the operation gc and never freed",
        "memmove of the remaining buffer after every parsed message"]),
    ("X44-0243-04", Q + "libxl__ev_qmp_dispose", [
        "dispose does not remove a pending immediate event pointing into the structure",
        "use after free when a queued callback runs on a structure freed in the same event context"]),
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
        try:
            hits = idx.find(spec)
        except SystemExit as e:
            print(f"### {lead} similar {spec} -k 10\n# ERROR {e}")
        else:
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
