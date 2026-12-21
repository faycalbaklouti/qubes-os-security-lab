import argparse
import contextlib
import io
import sys

sys.path.insert(0, "/srv/lanes/xenwave")
import xenidx  # noqa: E402

LEADS = [
    ("X44-0255-01", "r44:tools/xenstored/talloc.c:talloc_unlink", "r44", [
        "reference-counted allocator unlink of the parent frees the object while a pin counter is held instead of detaching it",
        "pin an object with an extra reference while iterating a list, then a callback frees it through another path"]),
    ("X44-0256-01", "r44:tools/xenstored/watch.c:dump_state_watches", "r44", [
        "serialize a record with fwrite using the size of a different struct than the header length",
        "restore a state record by reading fields from a struct whose layout differs from the writer"]),
    ("X44-0256-02", "r44:tools/xenstored/domain.c:fire_special_watches", "r44", [
        "send event notifications about other domains to any domain that can read a world-readable node",
        "watch permission check on special node lets unprivileged domain learn other domain ids"]),
    ("X44-0256-03", "r44:tools/xenstored/transaction.c:finalize_transaction", "r44", [
        "commit transaction copy with new generation without revalidating permissions of dead domains",
        "permission entry of destroyed domain kept when node written without bumping generation"]),
    ("X44-0256-04", "r44:tools/xenstored/transaction.c:access_node", "r44", [
        "allocate per-request tracking record for a guest without charging it to the domain memory quota",
        "guest-controlled number of allocations bounded only by count, not by bytes"]),
    ("X44-0256-05", "r44:tools/xenstored/watch.c:do_watch", "r44", [
        "parse guest supplied decimal string with atoi without checking for trailing characters or overflow",
        "integer from guest message stored in a narrower field when saved"]),
    ("X44-0256-06", "r44:tools/xenstored/watch.c:is_child", "r44", [
        "path prefix match that treats a one-character parent as the root and skips the separator check",
        "string prefix comparison of paths without checking that the next character is a separator"]),
    ("X43-0001-01", "r43:xen/arch/x86/domain.c:arch_domain_soft_reset", "r43", [
        "take domain_lock while holding the p2m lock from get_gfn",
        "early return on missing mapping skips per-vcpu cleanup in reset path"]),
    ("X43-0001-02", "r43:xen/arch/x86/domain.c:arch_domain_soft_reset", "r43", [
        "page_get_owner_and_reference result checked only by ASSERT then put_page unconditionally",
        "drop a page reference that was never taken because get_page failed"]),
    ("X43-0002-01", "r43:xen/arch/x86/domain.c:arch_set_info_guest", "r43", [
        "reuse a page saved in old_guest_table as the new page table without checking the partial flag",
        "preemptible page type operation state reused after continuation with guest-changed arguments"]),
    ("X43-0002-02", "r43:xen/arch/x86/domain.c:arch_set_info_guest", "r43", [
        "error path after storing a page table reference in the vcpu leaves the reference behind",
        "assign new page table to vcpu field without releasing the previous one"]),
    ("X43-0003-01", "r43:xen/arch/x86/domain.c:vcpu_mark_events_pending", "r43", [
        "write to shared global placeholder vcpu_info used by all domains",
        "set pending bit in vcpu_info of a vcpu that has not registered its own vcpu_info"]),
    ("X43-0005-01", "r43:xen/arch/x86/oprofile/nmi_int.c:passive_domain_msr_op_checks", "r43", [
        "MSR intercept from any guest allocates profiling state without checking the domain is being profiled",
        "guest MSR read falls through to a default handler of an optional subsystem"]),
    ("X43-0005-02", "r43:xen/arch/x86/oprofile/nmi_int.c:passive_domain_do_rdmsr", "r43", [
        "MSR number minus base used as array index without array_index_nospec",
        "bounds check on guest-controlled index followed by array access with no speculation barrier"]),
    ("X43-0006-01", "r43:xen/arch/x86/oprofile/op_model_ppro.c:ppro_allocate_msr", "r43", [
        "overwrite vpmu context pointer and clear flags without freeing the previous context",
        "allocation replaces an existing per-vcpu context pointer, leaking the old one"]),
    ("X43-0006-02", "r43:xen/arch/x86/oprofile/op_model_ppro.c:ppro_load_msr", "r43", [
        "array indexed by signed int derived from MSR number in a save or load helper",
        "store guest supplied MSR value into array at index derived from the MSR number"]),
]


def run(fn, idx, ns):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        fn(idx, ns)
    return buf.getvalue()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("-k", type=int, default=10)
    args = ap.parse_args()
    idx = xenidx.Index(xenidx.INDEX)
    for lead, spec, tree, queries in LEADS:
        print(f"### {lead} similar {spec} -k {args.k}")
        print(run(xenidx.cmd_similar, idx, argparse.Namespace(function=spec, k=args.k)), end="")
        for text in queries:
            print(f"### {lead} query --tree {tree} {text!r} -k {args.k}")
            print(run(xenidx.cmd_query, idx, argparse.Namespace(text=text, tree=tree, k=args.k)), end="")


if __name__ == "__main__":
    main()
