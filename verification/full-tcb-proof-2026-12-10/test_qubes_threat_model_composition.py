"""Track 10 pytest: multi-capability compositional reachability (P1-P4).

pre-fix: enumerate the real single-hop and multi-hop violations of the four
Qubes isolation properties that the modelled advisory graph contains.
post-fix: with every verified patch group applied (including 11317c), the
closure has 0 violations for every origin, every mode, and every hop bound
1..8.

This is a closure over the modelled graph, not a proof over unmodelled code.
"""

from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

import pytest

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import qubes_threat_model_composition as tm  # noqa: E402

lane27 = tm.lane27


@pytest.fixture(scope="module")
def resolution() -> dict:
    return tm.resolve_patch_groups()


@pytest.fixture(scope="module")
def post(resolution) -> frozenset:
    return tm.applied_post_fix(resolution)


@pytest.fixture(scope="module")
def pre_ev() -> list:
    return tm.violations(frozenset(), "evidence")


def _find(vs, prop, origin, cap, space_prefix):
    return [v for v in vs if v["property"] == prop and v["origin"] == origin
            and v["fact"][0] == cap and v["fact"][1].startswith(space_prefix)]


def test_catalogue_is_the_pinned_lane27_catalogue():
    pin = tm.lane27_pin()
    assert pin["matches"], pin
    assert len(lane27.ADVISORY_CATALOG) == 74
    for rec in lane27.ADVISORY_CATALOG:
        assert (tm.TRACKER / rec.relpath).is_file(), rec.relpath


def test_every_edge_is_well_formed():
    ids = [e.edge_id for e in tm.EDGES]
    assert len(ids) == len(set(ids))
    for e in tm.EDGES:
        assert e.produces[0] in tm.CAPS
        assert tm.domain_of(e.produces[1]) in lane27.ALL_DOMAIN_STATES
        assert e.src in lane27.ALL_DOMAIN_STATES
        for alt in e.requires_any:
            for cap, space in alt:
                assert cap in tm.CAPS and tm.domain_of(space) in lane27.ALL_DOMAIN_STATES
    # every active edge is either closed by a patch group or only reachable
    # through an edge that is
    open_edges = [e for e in tm.EDGES if e.active and not e.closed_by]
    for e in open_edges:
        assert all(cap != "CODE_EXEC" for alt in e.requires_any for cap, _ in alt), e.edge_id


def test_every_patch_group_resolves_to_a_fix_on_disk(resolution):
    unresolved = [g for g, r in resolution.items() if not r["resolved"]]
    assert unresolved == []
    r = resolution["PATCH_CORE_ADMIN_11317C_DUP_IP"]
    assert r["how"] == "explicit file" and len(r["sha256"]) == 2
    for f, sha in r["sha256"].items():
        assert hashlib.sha256((tm.TRACKER / f).read_bytes()).hexdigest() == sha


def test_pre_fix_enumerates_real_violations_for_all_four_properties(pre_ev):
    s = tm.summarise(pre_ev)
    for p in tm.PROPERTIES:
        assert s[p] > 0, p
    # P4: #11316 / QSB-128 border bypass (live) and QSB-127 clipboard
    assert _find(pre_ev, "P4", "pvh_appvm", "UI_OR_CLIPBOARD_SPOOF", "dom0_userspace:gui-daemon-override-redirect-border")
    assert _find(pre_ev, "P4", "pvh_appvm", "UI_OR_CLIPBOARD_SPOOF", "dom0_userspace:gui-daemon-global-clipboard")
    # P3: #11318 named disposable firewall loss (live) and #11320 uplink forward
    assert _find(pre_ev, "P3", "pvh_appvm", "FIREWALL_BYPASS", "sys_firewall:via-E-01-04-1")
    assert _find(pre_ev, "P3", "sys_net", "FIREWALL_BYPASS", "sys_firewall:via-E-01-06-1")
    # P2: #11322 qubesdb dom0 stack leak (live, one-shot qubesdb-write)
    assert _find(pre_ev, "P2", "pvh_appvm", "INFO_LEAK", "dom0_userspace:qubesdb-write-oneshot-client")
    # P1: lab-assisted ioreq chain and XSA-543 chain into dom0
    assert _find(pre_ev, "P1", "qemu_stubdom", "CODE_EXEC", "dom0_userspace")
    assert _find(pre_ev, "P1", "pvh_appvm", "CODE_EXEC", "dom0_kernel")


def test_pre_fix_multi_hop_compositions(pre_ev):
    # 11317 tag/IP drift + duplicate IP (11317c) -> firewall bypass: 2 hops, lab-assisted
    dup = _find(pre_ev, "P3", "remote_backup_storage", "FIREWALL_BYPASS", "sys_firewall:qubes-firewall-ip-tree")
    assert len(dup) == 1 and dup[0]["hops"] == 2 and dup[0]["lab_assisted"]
    assert [s["via"] for s in dup[0]["steps"]] == ["E-01-03-1", "T10-11317C-1"]
    # Wyng archive downgrade + qmeta symlink read -> dom0 file exfiltration (P2)
    wy = _find(pre_ev, "P2", "remote_backup_storage", "FILE_STAGE_OR_TRAVERSAL", "remote_backup_storage:notes-txt-copy")
    assert len(wy) == 1 and wy[0]["hops"] == 2 and wy[0]["opt_in"]
    # cross-VM launch + local privesc (opt-in Windows tools)
    qwt = _find(pre_ev, "P1", "pvh_appvm", "CODE_EXEC", "win_qwt_system")
    assert qwt and qwt[0]["hops"] == 2 and qwt[0]["opt_in"]
    # stubdom (Stage-1 model) -> ioreq stale page -> lab-assisted dom0: 3 hops
    hv = _find(pre_ev, "P1", "hvm_guest", "CODE_EXEC", "dom0_userspace")
    assert hv and hv[0]["hops"] == 3 and hv[0]["lab_assisted"] and hv[0]["stage1_stubdom_model"]


def test_no_unassisted_default_config_guest_to_dom0_code_execution(pre_ev):
    dom0 = [v for v in pre_ev if v["property"] == "P1" and v["fact"][1] in ("dom0_userspace", "dom0_kernel")]
    assert dom0
    for v in dom0:
        assert v["lab_assisted"] or v["requires_xsa543"] or v["stage1_stubdom_model"], v
    # evidence mode never uses a model-only composition rule
    assert not any(v["uses_model_only_rule"] for v in pre_ev)


def test_worst_case_modes_are_supersets_and_only_add_model_rules(pre_ev):
    ev = {(v["origin"], tuple(v["fact"])) for v in pre_ev}
    for mode in ("component-worst", "domain-worst"):
        wc = tm.violations(frozenset(), mode)
        keys = {(v["origin"], tuple(v["fact"])) for v in wc}
        assert ev <= keys
        extra = [v for v in wc if (v["origin"], tuple(v["fact"])) not in ev]
        assert extra and all(v["uses_model_only_rule"] for v in extra)
    dw = tm.violations(frozenset(), "domain-worst")
    r1 = [v for v in dw if any(s["via"] == "R1-LEAK+CORRUPT->EXEC" for s in v["steps"])]
    assert r1, "domain-worst must show the leak+corrupt hypothesis that evidence mode rejects"


@pytest.mark.parametrize("mode", tm.MODES)
@pytest.mark.parametrize("hops", range(1, tm.MAX_HOPS + 1))
def test_post_fix_zero_violations_every_mode_every_hop_bound(post, mode, hops):
    vs = tm.violations(post, mode, max_hops=hops)
    assert vs == [], [(v["property"], v["origin"], v["fact"]) for v in vs]


def test_post_fix_requires_11317c(post):
    without = tm.violations(post - {"PATCH_CORE_ADMIN_11317C_DUP_IP"}, "evidence")
    # 11317a/b/d alone still cut the restore chain, so 11317c is a second,
    # independent cut for the duplicate-IP firewall bypass
    assert without == []
    both = tm.violations(post - {"PATCH_CORE_ADMIN_11317C_DUP_IP", "PATCH_CORE_ADMIN_11317"}, "evidence")
    assert [(v["property"], v["origin"], v["fact"][1]) for v in both] == [
        ("P3", "remote_backup_storage", "sys_firewall:qubes-firewall-ip-tree")]


def test_cut_sets_for_multi_hop_chains(pre_ev):
    dup = _find(pre_ev, "P3", "remote_backup_storage", "FIREWALL_BYPASS", "sys_firewall:qubes-firewall-ip-tree")[0]
    c = tm.cut_sets(dup, "evidence", dup["patch_groups"])
    assert sorted(map(tuple, c["single_patch_cuts"])) == [("PATCH_CORE_ADMIN_11317",), ("PATCH_CORE_ADMIN_11317C_DUP_IP",)]
    pv = _find(pre_ev, "P1", "sys_net", "CODE_EXEC", "win_qwt_system")[0]
    c = tm.cut_sets(pv, "evidence", pv["patch_groups"])
    assert c["single_patch_cuts"] == [] and c["coupled_pair_cuts"] == [["PATCH_WIN_PV_F2_XENBUS", "PATCH_WIN_PV_F2_XENVBD"]]


def test_report_is_deterministic():
    a = json.dumps(tm.build_report(), sort_keys=True)
    b = json.dumps(tm.build_report(), sort_keys=True)
    assert a == b
    on_disk = (HERE / "composition_report.json").read_text()
    assert json.loads(on_disk) == json.loads(a)


def test_unassisted_only_subgraph_has_zero_guest_to_dom0_p1(monkeypatch):
    unassisted = tuple(
        e for e in tm.EDGES
        if not (e.lab_assisted or e.xsa543 or e.stage1_stubdom_model)
    )
    monkeypatch.setattr(tm, "EDGES", unassisted)
    vs = tm.violations(frozenset(), "evidence")
    dom0_p1 = [v for v in vs if v["property"] == "P1" and v["fact"][1] in ("dom0_userspace", "dom0_kernel")]
    assert dom0_p1 == []


def test_negative_mutant_8_hop_chain_and_mixed_cut_sets(post, monkeypatch):
    hops_doms = (
        "pvh_appvm",
        "disp_converter",
        "split_gpg_vault",
        "sys_firewall",
        "sys_net",
        "sys_usb",
        "sys_whonix",
        "qemu_stubdom",
        "dom0_userspace",
    )
    extra = []
    for idx in range(len(hops_doms) - 1):
        closed = frozenset({"PATCH_GUI_11316_BORDER"}) if idx == 0 else (
            frozenset({"PATCH_WIN_PV_F2_XENBUS", "PATCH_WIN_PV_F2_XENVBD"}) if idx == 1 else frozenset()
        )
        extra.append(
            tm.Edge(
                edge_id=f"MUT-8HOP-{idx + 1}",
                advisory="mutant",
                src=hops_doms[idx],
                produces=("CODE_EXEC", hops_doms[idx + 1]),
                requires_any=((("CODE_EXEC", hops_doms[idx]),),),
                closed_by=closed,
            )
        )
    monkeypatch.setattr(tm, "EDGES", tm.EDGES + tuple(extra))
    # Hop-7 bound must not reach the 8th hop into dom0_userspace from pvh_appvm
    vs7 = tm.violations(frozenset(), "evidence", max_hops=7, origins=("pvh_appvm",))
    assert not _find(vs7, "P1", "pvh_appvm", "CODE_EXEC", "dom0_userspace")
    # Hop-8 bound must reach dom0_userspace at hops == 8
    vs8 = tm.violations(frozenset(), "evidence", max_hops=8, origins=("pvh_appvm",))
    hit = _find(vs8, "P1", "pvh_appvm", "CODE_EXEC", "dom0_userspace")
    assert len(hit) == 1 and hit[0]["hops"] == 8
    # Mixed cut-set check: both single-patch cut AND disjoint coupled-pair cut are found
    cuts = tm.cut_sets(hit[0], "evidence", hit[0]["patch_groups"])
    assert cuts["single_patch_cuts"] == [["PATCH_GUI_11316_BORDER"]]
    assert cuts["coupled_pair_cuts"] == [["PATCH_WIN_PV_F2_XENBUS", "PATCH_WIN_PV_F2_XENVBD"]]
    # Unpatched hop-3..8 subchain starting at split_gpg_vault fails post-fix closure
    vs_post = tm.violations(post, "evidence", max_hops=8, origins=("split_gpg_vault",))
    assert _find(vs_post, "P1", "split_gpg_vault", "CODE_EXEC", "dom0_userspace")
