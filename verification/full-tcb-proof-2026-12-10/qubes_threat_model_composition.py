#!/usr/bin/env python3
"""Track 10: multi-capability compositional reachability over the audit's advisories.

Lane 27 tracked one primitive at a time and asked only about program-counter
control. This solver tracks a set of capabilities per attacker (a bitmask
over capability x address space), lets several capabilities combine, and
checks all four Qubes isolation properties:

  P1 cross-domain code execution / privilege escalation
  P2 cross-domain data disclosure (memory or file read)
  P3 network / firewall / Tor / VPN fail-closed isolation
  P4 trusted UI frame, qube identity and global clipboard integrity

Capabilities: INFO_LEAK, HEAP_OR_RING_CORRUPT, STALE_PAGE_RW,
FILE_STAGE_OR_TRAVERSAL, POLICY_OR_TAG_DRIFT, FIREWALL_BYPASS,
UI_OR_CLIPBOARD_SPOOF, CODE_EXEC. Each fact is (capability, space); a space is
"domain" or "domain:component" (one process / object inside a domain).

Edges come from the lane-27 hand-labelled catalogue of all 74 advisories
(vendored and hash-pinned), re-mapped to capabilities, plus a few Track-10
edges and composition rules that model multi-bug interactions. Hops are the
depth of the derivation (each edge or rule firing is one hop), bounded 1..8.

Three modes:
  evidence        a rule fires only if the audit showed that the primitive can
                  do it (no corruption primitive was shown to reach control flow)
  component-worst any memory corruption is assumed control-flow capable and any
                  staged file is assumed executable, within one process
  domain-worst    additionally ignores process isolation inside a domain (a
                  leak from any dom0 process helps corrupt any other)

Scope and honesty: this is a closure over the modelled advisory graph. It
does not discover new bugs in unmodelled code and is not a formal proof over
the 30M+ lines of Xen, Linux, QEMU or Windows. The worst-case modes produce
upper-bound hypotheses, not findings.
"""

from __future__ import annotations

import hashlib
import json
import os
import re
import sys
from dataclasses import dataclass, field
from itertools import combinations
from pathlib import Path

sys.dont_write_bytecode = True
os.environ.setdefault("PYTHONDONTWRITEBYTECODE", "1")
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / "vendor"))

import lane27_chain_graph_solver as lane27  # noqa: E402

TRACKER = Path(os.environ.get("QUBES_TRACKER_ROOT", "<lab>/tracker"))
LANE27_TRACKER_COPY = TRACKER / "reproducers/pc-control-proofs/lane-27-chain-graph-reachability-solver/tests/test_chain_graph_solver.py"
LANE27_PINNED_SHA256 = "98a99f7c5f488c325134b84f9cd82d78135cba285c4effe312916d0bfd4e7a5d"

CAPS = ("INFO_LEAK", "HEAP_OR_RING_CORRUPT", "STALE_PAGE_RW", "FILE_STAGE_OR_TRAVERSAL",
        "POLICY_OR_TAG_DRIFT", "FIREWALL_BYPASS", "UI_OR_CLIPBOARD_SPOOF", "CODE_EXEC")
PROPERTIES = ("P1", "P2", "P3", "P4")
MODES = ("evidence", "component-worst", "domain-worst")
MAX_HOPS = 8

PRIM_TO_CAP = {
    "INFO_LEAK_ONE_SHOT_STACK": "INFO_LEAK",
    "BOUNDED_COUNTER_UAF_NO_FPTR": "HEAP_OR_RING_CORRUPT",
    "STALE_FOREIGN_PAGE_RW": "STALE_PAGE_RW",
    "SYMLINK_FIXED_FILE_READ": "FILE_STAGE_OR_TRAVERSAL",
    "ARCHIVE_PLAINTEXT_SWAP": "FILE_STAGE_OR_TRAVERSAL",
    "BUILD_HOST_GIT_CONFIG_EXEC": "FILE_STAGE_OR_TRAVERSAL",
    "CONTROL_PLANE_POLICY_OR_RESOURCE_DRIFT": "POLICY_OR_TAG_DRIFT",
    "FIREWALL_PACKET_BYPASS": "FIREWALL_BYPASS",
    "UI_FRAME_SPOOF": "UI_OR_CLIPBOARD_SPOOF",
    "CLIPBOARD_INJECT": "UI_OR_CLIPBOARD_SPOOF",
    "TARGET_PC_CONTROL": "CODE_EXEC",
    "CROSS_DOMAIN_PROCESS_LAUNCH": "CODE_EXEC",
    "INTRA_DOMAIN_EXEC": "CODE_EXEC",
    "HOST_OR_NETVM_DOS_TRAP": None,          # availability: outside P1-P4
    "RETRACTED_INTENDED_BEHAVIOR": None,
}

# Process / object inside the destination domain, where the advisory text
# says which one is affected. Facts in different components do not combine
# except in domain-worst mode.
COMPONENT = {
    "E-02-18-1": "qubesdb-write-oneshot-client",
    "E-02-35-1": "notification-proxy-or-pipewire",
    "E-02-26-1": "xenstored",
    "E-02-27-1": "qubes-guid-local-cli",
    "E-02-31-1": "pacat-vchan-qrexec-daemon",
    "E-01-01-1": "xen-blkback",
    "E-02-28-1": "xen-devices-gntdev-privcmd",
    "E-01-03-1": "qubesd-vm-tags-and-ips",
    "E-02-02-1": "qubesd-restore-settings",
    "E-02-21-1": "appicons-dir",
    "E-02-55-1": "wyng-archive",
    "E-02-55-2": "notes-txt-copy",
    "E-01-02-1": "gui-daemon-override-redirect-border",
    "E-01-08-1": "gui-daemon-title-and-three-sides",
    "E-02-23-1": "gui-daemon-frame-extents",
    "E-02-43-1": "window-manager",
    "E-02-36-1": "qubes-manager",
    "E-02-04-1": "gui-daemon-global-clipboard",
}

# Edges whose produced capability differs from the lane-27 primitive label
# because Track 10 tracks more capability kinds.
CAP_OVERRIDE = {
    "E-02-21-1": "FILE_STAGE_OR_TRAVERSAL",   # appicons path traversal writes PNG files
}

# P2: whose data the produced fact discloses.
EXFIL_FROM = {
    "E-02-18-1": "dom0_userspace",
    "E-02-35-1": "dom0_userspace",
    "E-02-55-2": "dom0_userspace",
    "E-02-56-1": "disp_converter",
}

# Firewall / UI mechanisms by advisory (taken from the advisory titles).
MECHANISM = {
    "E-01-04-1": "QUBESD_RESTART (named disposable loses inherited firewall)",
    "E-01-05-1": "RULE_EXPIRE across qubesd restart",
    "E-01-06-1": "UPLINK iifgroup 1 forwarding into a ProxyVM tunnel",
    "E-01-07-1": "CONNTRACK survives runtime firewall tightening",
    "E-02-01-1": "PRELOADED DISPVM firewall refresh lag",
    "E-02-05-1": "NETVM / qubes-firewall stop-restart window",
    "E-02-15-1": "WHONIX wrong NetVM / UpdateVM safety rails",
    "E-02-24-1": "IPV6 nexthdr PadN extension header (opt-in IPv6)",
    "E-02-41-1": "IPV6 RDNSS filter (opt-in)",
    "E-02-44-1": "WHONIX workstation IPv6 firewall",
    "E-02-49-1": "PRELOADED DISPVM drift, DNS conntrack flush, whonix-firewall",
    "E-02-54-1": "COMMUNITY VPN scripts (opt-in)",
    "E-02-57-1": "MIRAGE specialtarget=dns + proto bypass (opt-in)",
    "E-03-01-1": "FORUM VPN guide tunnel-down leak (opt-in)",
    "E-03-02-1": "FORUM sys-dns / OpenVPN GUI DNS and ICMP leak (opt-in)",
    "E-03-03-1": "USER-CREATED VPN ProxyVM upstream forwarding (#11320)",
    "E-01-02-1": "OVERRIDE_REDIRECT + 1x1 SHM before map: zero border pixels (QSB-128)",
    "E-01-08-1": "OVERRIDE_REDIRECT window covers [qube-name] title and three frame sides",
    "E-02-04-1": "STALE CLIPBOARD reply accepted as global clipboard (QSB-127)",
    "E-02-23-1": "_NET_FRAME_EXTENTS / MapNotify frame handling",
    "E-02-43-1": "dom0 window manager / qui markup",
    "E-02-36-1": "qubes-manager RichText escaping",
    "T10-11317C-1": "DUPLICATE_IP overwrites /qubes-firewall/<ip>/ in sys-firewall",
}

# Evidence tiers re-read by Track 10 from the advisory text. Other edges keep
# "per linked advisory" (not re-tiered here).
EVIDENCE_TIER = {
    "E-01-00a-1": "live pre-fix (Trace 23) and live post-fix (Trace 33)",
    "E-01-00a-2": "live but lab-assisted page placement (Trace 23)",
    "E-01-02-1": "live pre/post on dom0 :0 (Trace 29)",
    "E-01-03-1": "live but lab-assisted (QSB placement retracted; Trace 14/31)",
    "T10-11317C-1": "live but lab-assisted (dom0 removed the start-blocking tag)",
    "E-01-04-1": "live pre-fix leak (Trace 10) and post-fix (Trace 28)",
    "E-02-04-1": "test harness only (not live)",
    "E-02-18-1": "live one-shot qubesdb-write capture (Trace 15)",
}

# Patch groups that Track 10 resolves to exact files. Every other group is
# resolved through the advisories that cite it (>= 1 existing patch file or
# patch directory, or a fail-closed reference config for folder 03).
EXPLICIT_PATCH_FILES = {
    "PATCH_XEN_11325_IOREQ": ["patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch"],
    "PATCH_XEN_11327_01_XSA543": ["patches/verified/xen-qemu/11327-01-xen-419-hvm-grant-replace-p2m-type.patch"],
    "PATCH_LINUX_11315_BLKBACK": ["patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch"],
    "PATCH_GUI_11316_BORDER": ["patches/verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-r43.patch"],
    "PATCH_QUBESDB_11322_ZERO_HDR": ["patches/verified/userspace-c/11322-qubes-core-qubesdb-zero-hdr-r43.patch"],
    "PATCH_CORE_ADMIN_11317": [
        "patches/verified/core-python/11317a-qubes-core-admin-tag-created-vm-with-r43.patch",
        "patches/verified/core-python/11317b-qubes-core-admin-client-paranoid-restore-r43.patch",
        "patches/verified/core-python/11317d-qubes-core-admin-client-clone-skip-ip-r43.patch"],
    "PATCH_CORE_ADMIN_11317C_DUP_IP": [
        "patches/verified/core-python/11317c-qubes-core-admin-duplicate-ip-firewall-r43.patch",
        "patches/verified/core-python/11317c-qubes-core-admin-duplicate-ip-firewall-main.patch"],
    "PATCH_CORE_ADMIN_11318": ["patches/verified/core-python/11318-qubes-core-admin-dispvm-firewall-r43.patch"],
    "PATCH_CORE_ADMIN_11319": ["patches/verified/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch"],
    "PATCH_AGENT_LINUX_11320": ["patches/verified/core-python/11320-qubes-core-agent-linux-nft-uplink-forward-r43.patch"],
    "PATCH_AGENT_LINUX_11321": ["patches/verified/core-python/11321-qubes-core-agent-linux-conntrack-tightening-r43.patch"],
    "PATCH_APPICONS_11324": ["patches/verified/core-python/11324-qubes-desktop-linux-common-appicons-r43.patch"],
    "PATCH_IPV6_L4PROTO_H12_04": ["patches/verified/core-python/h12-04-qubes-core-agent-linux-ipv6-l4proto-r43.patch"],
    "PATCH_QREXEC_POLICY_H02": ["patches/verified/core-python/h02-qubes-core-qrexec-policy-r43.patch"],
    "PATCH_WYNG_ARCHIVE_UUID_CIPHER_BINDING": ["patches/verified/expansion/c1-top-community/tasket__wyng-backup.patch"],
    "PATCH_WYNG_UTIL_QMETA_SYMLINK_GUARD": ["patches/verified/expansion/c1-top-community/tasket__wyng-util-qubes.patch"],
    # Opt-in forum VPN guides: the fix is a fail-closed configuration that the
    # user applies, not a code patch.
    "PATCH_E5_FORUM_VPN_KILLSWITCH": ["advisories/03-community-vpn-guides-leaks/reference/50-vpn-fail-closed",
                                      "advisories/WORKAROUNDS.md"],
    "PATCH_E5_SYS_DNS_AND_VPN_REF": ["advisories/03-community-vpn-guides-leaks/reference/50-sys-dns-fail-closed",
                                     "advisories/03-community-vpn-guides-leaks/reference/50-vpn-fail-closed"],
}
CONFIG_NOT_CODE = {"PATCH_E5_FORUM_VPN_KILLSWITCH", "PATCH_E5_SYS_DNS_AND_VPN_REF"}


@dataclass(frozen=True)
class Edge:
    edge_id: str
    advisory: str
    src: str
    produces: tuple[str, str]                      # (cap, space)
    requires_any: tuple[tuple[tuple[str, str], ...], ...]
    closed_by: frozenset[str]
    active: bool = True
    lab_assisted: bool = False
    xsa543: bool = False
    stage1_stubdom_model: bool = False
    opt_in: bool = False
    non_tcb_build_host: bool = False
    control_flow_capable: bool = False
    exec_sink: bool = False
    exfil_from: str | None = None
    rule: str | None = None                         # composition rule id, if any
    min_mode: str = "evidence"
    mechanism: str = ""
    evidence: str = "per linked advisory (not re-tiered by Track 10)"


def domain_of(space: str) -> str:
    return space.split(":", 1)[0]


def zone_of(space: str) -> str:
    return lane27.QUBE_TRUST_ZONE[domain_of(space)]


def _space(domain: str, comp: str | None) -> str:
    return f"{domain}:{comp}" if comp else domain


def build_edges() -> tuple[Edge, ...]:
    edges: list[Edge] = []
    exec_prims = {"ORIGIN_EXEC", "INTRA_DOMAIN_EXEC", "CROSS_DOMAIN_PROCESS_LAUNCH", "TARGET_PC_CONTROL"}
    for rec in lane27.ADVISORY_CATALOG:
        for e in rec.edges:
            cap = CAP_OVERRIDE.get(e.edge_id, PRIM_TO_CAP[e.produces_primitive])
            if cap is None:
                continue
            # Distinct advisories give distinct facts unless COMPONENT says they
            # hit the same process/object.
            comp = e.produces_tag or COMPONENT.get(e.edge_id) or f"via-{e.edge_id}"
            produced = (cap, e.dst if cap == "CODE_EXEC" else _space(e.dst, comp))
            # Same firing rule as lane27.edge_can_fire: the attacker holds one of
            # the required primitives; a tagged requirement must match the tag,
            # except that a raw origin may start inside fetch_cage.
            alts: list[tuple[tuple[str, str], ...]] = []
            exec_ok = bool(e.requires_primitives & exec_prims) and (
                not e.requires_tag or e.src == "fetch_cage")
            if exec_ok:
                alts.append((("CODE_EXEC", e.src),))
            for p in sorted(e.requires_primitives - exec_prims):
                alts.append(((PRIM_TO_CAP[p], _space(e.src, e.requires_tag or None)),))
            edges.append(Edge(
                edge_id=e.edge_id, advisory=e.advisory_relpath, src=e.src, produces=produced,
                requires_any=tuple(alts), closed_by=frozenset(e.closed_when_all_patches_present),
                active=e.active_pre_fix, lab_assisted=e.requires_lab_page_placement,
                xsa543=e.requires_xsa543, stage1_stubdom_model=e.requires_stage1_stubdom_precondition,
                opt_in=e.opt_in_scope, non_tcb_build_host=e.non_tcb_build_host,
                exfil_from=EXFIL_FROM.get(e.edge_id) or (e.dst if cap in ("INFO_LEAK", "STALE_PAGE_RW") else None),
                # No staged file was shown to be executed by a separate sink; the
                # builder git-config execution is its own explicit edge (E-02-53-2).
                exec_sink=False,
                mechanism=MECHANISM.get(e.edge_id, e.mechanism_note),
                evidence=EVIDENCE_TIER.get(e.edge_id, "per linked advisory (not re-tiered by Track 10)"),
            ))
    # Track-10 edge: duplicate IP (#11317c) turns the restore/clone tag+IP drift
    # into a firewall bypass in sys-firewall.
    adv03 = "advisories/01-in-qubes-threat-model-qsb/03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md"
    edges.append(Edge(
        edge_id="T10-11317C-1", advisory=adv03, src="dom0_userspace",
        produces=("FIREWALL_BYPASS", "sys_firewall:qubes-firewall-ip-tree"),
        requires_any=((("POLICY_OR_TAG_DRIFT", "dom0_userspace:qubesd-vm-tags-and-ips"),),),
        closed_by=frozenset({"PATCH_CORE_ADMIN_11317C_DUP_IP"}), lab_assisted=True,
        mechanism=MECHANISM["T10-11317C-1"], evidence=EVIDENCE_TIER["T10-11317C-1"],
        rule="R5-DRIFT-TO-FIREWALL"))
    return tuple(edges)


EDGES: tuple[Edge, ...] = build_edges()


def composition_rules(facts: dict[tuple[str, str], int], mode: str, edge_by_fact: dict) -> list[tuple[str, tuple[str, str], tuple[tuple[str, str], ...]]]:
    """Return (rule_id, produced fact, required facts) for rules enabled by `facts`."""
    out = []
    by_cap: dict[str, list[str]] = {c: [] for c in CAPS}
    for (cap, space) in facts:
        by_cap[cap].append(space)
    # R1: INFO_LEAK + HEAP_OR_RING_CORRUPT in the same space -> CODE_EXEC
    for cs in by_cap["HEAP_OR_RING_CORRUPT"]:
        cf = edge_by_fact.get(("HEAP_OR_RING_CORRUPT", cs))
        if mode == "evidence" and not (cf and cf.control_flow_capable):
            continue
        for ls in by_cap["INFO_LEAK"]:
            same = ls == cs if mode != "domain-worst" else (
                domain_of(ls) == domain_of(cs) or zone_of(ls) == zone_of(cs))
            if same:
                out.append(("R1-LEAK+CORRUPT->EXEC", ("CODE_EXEC", domain_of(cs)),
                            (("INFO_LEAK", ls), ("HEAP_OR_RING_CORRUPT", cs))))
    # R2: FILE_STAGE + exec sink -> CODE_EXEC in the staging domain
    for fs in by_cap["FILE_STAGE_OR_TRAVERSAL"]:
        src_edge = edge_by_fact.get(("FILE_STAGE_OR_TRAVERSAL", fs))
        if mode == "evidence" and not (src_edge and src_edge.exec_sink):
            continue
        if src_edge and src_edge.exfil_from:
            continue  # read primitives do not write anything that could run
        out.append(("R2-FILE_STAGE+EXEC_SINK->EXEC", ("CODE_EXEC", domain_of(fs)),
                    (("FILE_STAGE_OR_TRAVERSAL", fs),)))
    # R3: STALE_PAGE_RW on Xen-owned frames -> host memory read (P2) always;
    # -> CODE_EXEC in dom0 only in worst-case modes (evidence needs lab placement,
    # which lane-27 already models as an explicit, lab-assisted edge).
    for ss in by_cap["STALE_PAGE_RW"]:
        if mode != "evidence":
            out.append(("R3-STALE_PAGE->EXEC(worst)", ("CODE_EXEC", "dom0_kernel"), (("STALE_PAGE_RW", ss),)))
    return out


@dataclass
class Derivation:
    depth: int
    via: str
    requires: tuple[tuple[str, str], ...]
    edge: Edge | None = None


@dataclass
class Closure:
    origin: str
    mode: str
    applied: frozenset[str]
    max_hops: int
    facts: dict[tuple[str, str], Derivation] = field(default_factory=dict)
    bitmask: int = 0


FACT_INDEX: dict[tuple[str, str], int] = {}


def fact_bit(f: tuple[str, str]) -> int:
    if f not in FACT_INDEX:
        FACT_INDEX[f] = len(FACT_INDEX)
    return 1 << FACT_INDEX[f]


def edge_enabled(e: Edge, applied: frozenset[str]) -> bool:
    if not e.active:
        return False
    if e.closed_by and e.closed_by <= applied:
        return False
    return True


def compute_closure(origin: str, mode: str, applied: frozenset[str], max_hops: int = MAX_HOPS) -> Closure:
    cl = Closure(origin, mode, applied, max_hops)
    start = ("CODE_EXEC", origin)
    cl.facts[start] = Derivation(0, "origin", ())
    cl.bitmask = fact_bit(start)
    enabled = [e for e in EDGES if edge_enabled(e, applied)]
    changed = True
    while changed:
        changed = False
        edge_by_fact = {f: d.edge for f, d in cl.facts.items() if d.edge is not None}
        candidates: list[tuple[str, tuple[str, str], tuple[tuple[str, str], ...], Edge | None]] = []
        for e in enabled:
            for alt in e.requires_any:
                candidates.append((e.edge_id, e.produces, alt, e))
        for rid, prod, req in composition_rules({f: 0 for f in cl.facts}, mode, edge_by_fact):
            candidates.append((rid, prod, req, None))
        for via, prod, req, e in candidates:
            need = 0
            for r in req:
                need |= fact_bit(r)
            if cl.bitmask & need != need:
                continue
            depth = 1 + max(cl.facts[r].depth for r in req)
            if depth > max_hops:
                continue
            cur = cl.facts.get(prod)
            if cur is None or depth < cur.depth:
                cl.facts[prod] = Derivation(depth, via, req, e)
                cl.bitmask |= fact_bit(prod)
                changed = True
    return cl


def derivation_steps(cl: Closure, fact: tuple[str, str]) -> list[dict]:
    """Topologically ordered steps that derive `fact`."""
    steps: list[dict] = []
    seen: set[tuple[str, str]] = set()

    def visit(f: tuple[str, str]) -> None:
        if f in seen:
            return
        seen.add(f)
        d = cl.facts[f]
        for r in d.requires:
            visit(r)
        if d.via != "origin":
            e = d.edge
            steps.append({"via": d.via, "produces": list(f), "requires": [list(r) for r in d.requires],
                          "advisory": e.advisory if e else None,
                          "closed_by": sorted(e.closed_by) if e else [],
                          "lab_assisted": bool(e and e.lab_assisted), "xsa543": bool(e and e.xsa543),
                          "stage1_stubdom_model": bool(e and e.stage1_stubdom_model),
                          "opt_in": bool(e and e.opt_in), "non_tcb_build_host": bool(e and e.non_tcb_build_host),
                          "mechanism": e.mechanism if e else "",
                          "evidence": e.evidence if e else "model-only composition rule"})
    visit(fact)
    return steps


def classify(cl: Closure, fact: tuple[str, str]) -> str | None:
    cap, space = fact
    origin_zone = lane27.QUBE_TRUST_ZONE[cl.origin]
    e = cl.facts[fact].edge
    if cap in ("INFO_LEAK", "STALE_PAGE_RW", "FILE_STAGE_OR_TRAVERSAL") and e and e.exfil_from:
        # P2 is about whose data reaches the attacker, wherever the copy lands.
        return "P2" if zone_of(e.exfil_from) != origin_zone else None
    if zone_of(space) == origin_zone:
        return None
    if cap == "CODE_EXEC":
        return "P1"
    if cap in ("INFO_LEAK", "STALE_PAGE_RW"):
        return "P2"
    if cap == "FILE_STAGE_OR_TRAVERSAL":
        return None
    if cap == "FIREWALL_BYPASS":
        return "P3"
    if cap == "UI_OR_CLIPBOARD_SPOOF":
        return "P4"
    return None  # HEAP_OR_RING_CORRUPT, POLICY_OR_TAG_DRIFT: precursors only


def violations(applied: frozenset[str], mode: str, max_hops: int = MAX_HOPS,
               origins: tuple[str, ...] = lane27.ALL_DOMAIN_STATES) -> list[dict]:
    out = []
    for o in origins:
        cl = compute_closure(o, mode, applied, max_hops)
        for f in sorted(cl.facts):
            prop = classify(cl, f)
            if not prop:
                continue
            steps = derivation_steps(cl, f)
            out.append({
                "property": prop, "origin": o, "fact": list(f), "hops": cl.facts[f].depth,
                "steps": steps, "edge_count": len(steps),
                "uses_model_only_rule": any(s["advisory"] is None for s in steps),
                "lab_assisted": any(s["lab_assisted"] for s in steps),
                "requires_xsa543": any(s["xsa543"] for s in steps),
                "stage1_stubdom_model": any(s["stage1_stubdom_model"] for s in steps),
                "opt_in": any(s["opt_in"] for s in steps),
                "non_tcb_build_host": any(s["non_tcb_build_host"] for s in steps),
                "advisories": sorted({s["advisory"] for s in steps if s["advisory"]}),
                "patch_groups": sorted({p for s in steps for p in s["closed_by"]}),
            })
    return out


# --------------------------------------------------------------------------
# patch resolution (fail closed)
# --------------------------------------------------------------------------

LINK_RE = re.compile(r"\]\(([^)\s#]+)(?:#[^)]*)?\)")


def _has_patches(d: Path) -> bool:
    return d.is_dir() and any(f.stat().st_size > 0 for pat in ("*.patch", "*.diff") for f in d.glob(pat))


def advisory_fix_artifacts(advisory_rel: str) -> list[str]:
    """Patch files / patch directories (or a patch directory's README) linked
    from the advisory, plus folder-03 fail-closed reference configs."""
    p = TRACKER / advisory_rel
    if not p.is_file():
        return []
    root = TRACKER.resolve()
    found = []
    for link in LINK_RE.findall(p.read_text(encoding="utf-8", errors="replace")):
        if "://" in link:
            continue
        tgt = (p.parent / link).resolve()
        try:
            rel = str(tgt.relative_to(root))
        except ValueError:
            continue
        if tgt.is_file() and tgt.suffix in (".patch", ".diff"):
            found.append(rel)
        elif _has_patches(tgt):
            found.append(rel + "/")
        elif tgt.is_file() and tgt.name == "README.md" and _has_patches(tgt.parent) and rel.startswith("patches/"):
            found.append(str(tgt.parent.relative_to(root)) + "/")
        elif rel.startswith("advisories/03-community-vpn-guides-leaks/reference/") and tgt.exists():
            found.append(rel)
    return sorted(set(found))


def resolve_patch_groups() -> dict[str, dict]:
    groups: dict[str, set[str]] = {}
    for e in EDGES:
        for g in e.closed_by:
            groups.setdefault(g, set()).add(e.advisory)
    out = {}
    for g, advs in sorted(groups.items()):
        if g in EXPLICIT_PATCH_FILES:
            files = EXPLICIT_PATCH_FILES[g]
            present = [f for f in files if (TRACKER / f).is_file() and (TRACKER / f).stat().st_size > 0]
            out[g] = {"how": "explicit file", "files": present,
                      "sha256": {f: hashlib.sha256((TRACKER / f).read_bytes()).hexdigest()
                                 for f in present if (TRACKER / f).is_file()},
                      "resolved": len(present) == len(files)}
        else:
            per_adv = {a: advisory_fix_artifacts(a) for a in sorted(advs)}
            out[g] = {"how": "advisory-linked fix artifact", "advisories": per_adv,
                      "resolved": all(per_adv.values())}
        out[g]["kind"] = "fail-closed configuration (user-applied)" if g in CONFIG_NOT_CODE else "code patch"
    return out


def applied_post_fix(resolution: dict[str, dict]) -> frozenset[str]:
    return frozenset(g for g, r in resolution.items() if r["resolved"])


# --------------------------------------------------------------------------
# cut sets
# --------------------------------------------------------------------------

def fact_reachable(origin: str, fact: tuple[str, str], mode: str, applied: frozenset[str]) -> bool:
    return tuple(fact) in compute_closure(origin, mode, applied).facts


def cut_sets(v: dict, mode: str, candidates: list[str]) -> dict:
    origin, fact = v["origin"], tuple(v["fact"])
    singles = [[g] for g in candidates if not fact_reachable(origin, fact, mode, frozenset({g}))]
    single_set = {s[0] for s in singles}
    rem = [g for g in candidates if g not in single_set]
    pairs = [[a, b] for a, b in combinations(rem, 2)
             if not fact_reachable(origin, fact, mode, frozenset({a, b}))]
    return {"single_patch_cuts": singles, "coupled_pair_cuts": pairs,
            "independent_cut_count": len(singles) + len(pairs)}


def lane27_pin() -> dict:
    vend = HERE / "vendor/lane27_chain_graph_solver.py"
    vsha = hashlib.sha256(vend.read_bytes()).hexdigest()
    tsha = hashlib.sha256(LANE27_TRACKER_COPY.read_bytes()).hexdigest() if LANE27_TRACKER_COPY.is_file() else None
    return {"vendored_sha256": vsha, "tracker_sha256": tsha, "pinned_sha256": LANE27_PINNED_SHA256,
            "matches": vsha == LANE27_PINNED_SHA256 and tsha in (None, LANE27_PINNED_SHA256)}


def summarise(vs: list[dict]) -> dict:
    out: dict = {p: 0 for p in PROPERTIES}
    for v in vs:
        out[v["property"]] += 1
    out["total"] = len(vs)
    out["max_hops"] = max((v["hops"] for v in vs), default=0)
    out["multi_hop"] = sum(1 for v in vs if v["hops"] >= 2)
    return out


def build_report() -> dict:
    resolution = resolve_patch_groups()
    post = applied_post_fix(resolution)
    report: dict = {
        "lane27_catalogue_pin": lane27_pin(),
        "advisory_count": len(lane27.ADVISORY_CATALOG),
        "edge_count": len(EDGES),
        "edges_dropped_as_availability_only": sum(
            1 for r in lane27.ADVISORY_CATALOG for e in r.edges if PRIM_TO_CAP[e.produces_primitive] is None),
        "patch_groups": resolution,
        "unresolved_patch_groups": sorted(g for g, r in resolution.items() if not r["resolved"]),
        "pre_fix": {}, "post_fix": {}, "post_fix_by_hops": {},
    }
    for mode in MODES:
        pre = violations(frozenset(), mode)
        report["pre_fix"][mode] = {"summary": summarise(pre), "violations": pre}
        pv = violations(post, mode)
        report["post_fix"][mode] = {"summary": summarise(pv), "violations": pv}
        report["post_fix_by_hops"][mode] = {h: summarise(violations(post, mode, max_hops=h))["total"]
                                            for h in range(1, MAX_HOPS + 1)}
    # Cut sets for evidence-mode multi-hop violations and all P1 ones.
    ev = report["pre_fix"]["evidence"]["violations"]
    cuts = []
    for v in ev:
        if v["hops"] >= 2 or v["property"] == "P1":
            cand = v["patch_groups"]
            cuts.append({"origin": v["origin"], "fact": v["fact"], "property": v["property"],
                         "hops": v["hops"], **cut_sets(v, "evidence", cand)})
    report["evidence_mode_cut_sets"] = cuts
    # Single patch group omitted from the full post-fix set.
    omit = {}
    for g in sorted(post):
        reopened = violations(post - {g}, "evidence")
        if reopened:
            omit[g] = sorted({f"{v['property']} {v['origin']} -> {v['fact'][0]}@{v['fact'][1]}" for v in reopened})
    report["single_patch_omission_reopens"] = omit
    report["scope_note"] = __doc__.split("Scope and honesty:", 1)[1].strip()
    return report


def main() -> int:
    out = HERE / "composition_report.json"
    rep = build_report()
    out.write_text(json.dumps(rep, indent=1, sort_keys=True) + "\n")
    brief = {
        "pin": rep["lane27_catalogue_pin"]["matches"],
        "unresolved_patch_groups": rep["unresolved_patch_groups"],
        "pre_fix": {m: rep["pre_fix"][m]["summary"] for m in MODES},
        "post_fix": {m: rep["post_fix"][m]["summary"] for m in MODES},
    }
    print(json.dumps(brief, indent=1))
    ok = all(rep["post_fix"][m]["summary"]["total"] == 0 for m in MODES) and not rep["unresolved_patch_groups"]
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
