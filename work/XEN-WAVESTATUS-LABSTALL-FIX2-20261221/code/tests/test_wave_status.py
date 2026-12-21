import hashlib
import os
import stat
import sys
import time

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import wave_status  # noqa: E402

CHUNK_TSV = """path\tfunction\tstart\tend\tkind\tbuilt\tqubes_patches\tdwarf_names
xen/common/a.c\tfoo\t10\t20\tfunction\tyes\t-\t-
xen/common/a.c\tbar\t25\t40\tfunction\tyes\t-\t-
"""
GOOD = ("function\tstart\tend\tcallers\tuntrusted inputs\tchecks\tverdict\treason\n"
        "foo\t10\t20\tdo_x\tguest nr\tnr bounded\tclean\tbounded before use\n"
        "bar\t25\t40\tfoo\tnone\tno guest data\tclean\tXen-owned state only\n")
MISSING_BAR = GOOD.rsplit("bar", 1)[0]
LEADS = ("# Findings\n\n## LEAD X44-0001-01 | xen/common/a.c:12 | count not bounded\ntext\n"
         "## LEAD X44-0001-02 | xen/common/a.c:30 | second\n")


def make_base(tmp_path, chunk_ids):
    base = tmp_path / "wave"
    (base / "chunks").mkdir(parents=True)
    rows = ["chunk id\ttree\tclass\tfiles and line ranges\tfunctions\tlines\tpriority"]
    for cid in chunk_ids:
        rows.append(f"{cid}\tr44\tG\txen/common/a.c:1-50\t2\t50\tG01 hypercall handlers")
        (base / "chunks" / f"{cid}.tsv").write_text(CHUNK_TSV)
    (base / "chunks.tsv").write_text("\n".join(rows) + "\n")
    return base


def make_lane(root, name, status="done", ledger=GOOD, findings=None, age=None):
    d = root / name
    d.mkdir(parents=True)
    if status is not None:
        (d / "STATUS").write_text(status + "\n")
    if ledger is not None:
        (d / "LEDGER.tsv").write_text(ledger)
    if findings is not None:
        (d / "FINDINGS.md").write_text(findings)
    if age is not None:
        old = time.time() - age
        for p in [d] + list(d.iterdir()):
            os.utime(p, (old, old))
    return d


@pytest.fixture
def env(tmp_path):
    root = tmp_path / "runs"
    root.mkdir()
    return {"base": make_base(tmp_path, ["X44-0001", "X44-0002"]), "root": root,
            "state": str(tmp_path / "state.json")}


def run(env, capsys, *extra):
    rc = wave_status.main(["--lanes-root", str(env["root"]), "--base", str(env["base"]),
                           "--state", env["state"], "--agent-lanes", str(env["root"].parent / "lanes")]
                          + list(extra))
    assert rc == 0
    return capsys.readouterr().out.splitlines()


def test_new_leads_reported_once(env, capsys):
    make_lane(env["root"], "XF44-0001", findings=LEADS)
    assert run(env, capsys) == ["XW-LEAD XF44-0001 X44-0001-01 xen/common/a.c:12",
                                "XW-LEAD XF44-0001 X44-0001-02 xen/common/a.c:30"]
    assert run(env, capsys) == []


def test_gate_failure_reported_once_and_again_on_change(env, capsys):
    lane = make_lane(env["root"], "XF44-0001", ledger=MISSING_BAR)
    assert run(env, capsys) == ["XW-GATE-FAIL XF44-0001 missing=1 bad=0 extra=0"]
    assert run(env, capsys) == []
    (lane / "LEDGER.tsv").write_text(MISSING_BAR + "qux\t1\t2\tx\tnone\ty\tclean\tz\n")
    assert run(env, capsys) == ["XW-GATE-FAIL XF44-0001 missing=1 bad=0 extra=1"]


def test_missing_ledger_fails_the_gate(env, capsys):
    make_lane(env["root"], "XF44-0001", ledger=None)
    assert run(env, capsys) == ["XW-GATE-FAIL XF44-0001 missing=2 bad=1 extra=0"]


def test_missing_ledger_fails_a_zero_function_chunk(tmp_path, capsys):
    env = {"base": make_base(tmp_path, ["X44-0001"]), "root": tmp_path / "runs", "state": str(tmp_path / "s.json")}
    env["root"].mkdir()
    (env["base"] / "chunks" / "X44-0001.tsv").write_text(CHUNK_TSV.splitlines()[0] + "\n")
    make_lane(env["root"], "XF44-0001", ledger=None)
    assert run(env, capsys) == ["XW-GATE-FAIL XF44-0001 missing=0 bad=1 extra=0",
                                "XW-PROGRESS finished=1/1 leads=0 gatefail=1"]


def test_lane_whose_chunk_is_not_in_chunks_tsv_is_ignored(env, capsys):
    make_lane(env["root"], "XF44-0001")
    make_lane(env["root"], "XF44-9999", ledger=None)
    assert run(env, capsys) == []
    make_lane(env["root"], "XF44-0002")
    assert run(env, capsys) == ["XW-PROGRESS finished=2/2 leads=0 gatefail=0"]


def test_repeated_lead_id_counts_once(tmp_path, capsys):
    env = {"base": make_base(tmp_path, ["X44-0001"]), "root": tmp_path / "runs", "state": str(tmp_path / "s.json")}
    env["root"].mkdir()
    make_lane(env["root"], "XF44-0001", findings=("## LEAD X44-0001-01 | xen/common/a.c:12 | first\n"
                                                  "## LEAD X44-0001-01 | xen/common/a.c:30 | same id again\n"))
    assert run(env, capsys) == ["XW-LEAD XF44-0001 X44-0001-01 xen/common/a.c:12",
                                "XW-PROGRESS finished=1/1 leads=1 gatefail=0"]


def test_broken_symlink_in_lane_dir_does_not_stop_the_run(env, capsys):
    lane = make_lane(env["root"], "XF44-0001", findings=LEADS)
    os.symlink(env["root"] / "no-such-file", lane / "dangling")
    assert run(env, capsys) == ["XW-LEAD XF44-0001 X44-0001-01 xen/common/a.c:12",
                                "XW-LEAD XF44-0001 X44-0001-02 xen/common/a.c:30"]


def test_old_file_in_a_new_lane_dir_is_not_reported(env, capsys):
    lane = make_lane(env["root"], "XF44-0001", status=None, ledger=None)
    copied = lane / "copied-with-its-mtime.md"
    copied.write_text("notes\n")
    old = time.time() - 5 * 3600
    os.utime(copied, (old, old))
    assert run(env, capsys) == []


def test_lane_without_status_reported_after_three_hours(env, capsys):
    make_lane(env["root"], "XF44-0001", status=None, age=2 * 3600)
    make_lane(env["root"], "XF44-0002", status=None, age=4 * 3600)
    assert run(env, capsys) == ["XW-NOSTATUS XF44-0002"]
    assert run(env, capsys) == []


def test_malformed_lead_line(env, capsys):
    make_lane(env["root"], "XF44-0001", findings="## LEAD X44-0001-01 missing separators\n")
    assert run(env, capsys) == ["XW-LEAD-MALFORMED XF44-0001 line=1"]
    assert run(env, capsys) == []


def test_progress_every_25_and_when_all_chunks_finished(tmp_path, capsys):
    ids = [f"X44-{i:04d}" for i in range(1, 27)]
    env = {"base": make_base(tmp_path, ids), "root": tmp_path / "runs", "state": str(tmp_path / "s.json")}
    env["root"].mkdir()
    for cid in ids[:25]:
        make_lane(env["root"], "XF" + cid[1:])
    assert run(env, capsys) == ["XW-PROGRESS finished=25/26 leads=0 gatefail=0"]
    assert run(env, capsys) == []
    make_lane(env["root"], "XF44-0026", ledger=MISSING_BAR)
    assert run(env, capsys) == ["XW-GATE-FAIL XF44-0026 missing=1 bad=0 extra=0",
                                "XW-PROGRESS finished=26/26 leads=0 gatefail=1"]
    assert run(env, capsys) == []


def test_calibration_lane_maps_to_calibration_chunk(tmp_path, capsys):
    env = {"base": make_base(tmp_path, ["C-0001"]), "root": tmp_path / "runs", "state": str(tmp_path / "s.json")}
    env["root"].mkdir()
    make_lane(env["root"], "XFC-0001", ledger=MISSING_BAR)
    assert run(env, capsys) == ["XW-GATE-FAIL XFC-0001 missing=1 bad=0 extra=0",
                                "XW-PROGRESS finished=1/1 leads=0 gatefail=1"]


def tree_digest(root):
    h = hashlib.sha256()
    for dirpath, dirnames, files in sorted(os.walk(root)):
        dirnames.sort()
        for f in sorted(files):
            p = os.path.join(dirpath, f)
            st = os.stat(p)
            h.update(p.encode() + open(p, "rb").read() + str(st.st_mtime_ns).encode())
        h.update(dirpath.encode() + str(sorted(dirnames + files)).encode())
    return h.hexdigest()


def test_lane_dirs_are_not_modified(env, capsys):
    make_lane(env["root"], "XF44-0001", findings=LEADS)
    make_lane(env["root"], "XF44-0002", status=None, age=5 * 3600)
    before = tree_digest(env["root"])
    run(env, capsys)
    run(env, capsys)
    assert tree_digest(env["root"]) == before


def test_remote_mode_uses_one_ssh_call(env, capsys, tmp_path, monkeypatch):
    calls = tmp_path / "calls"
    fake = tmp_path / "fake-ssh"
    fake.write_text("#!/bin/sh\necho call >> '%s'\nwhile [ \"$1\" != python3 ]; do shift; done\n"
                    "exec sh -c \"$*\"\n" % calls)
    fake.chmod(fake.stat().st_mode | stat.S_IXUSR)
    monkeypatch.setenv("XW_SSH", str(fake))
    make_lane(env["root"], "XF44-0001", findings=LEADS)
    out = run(env, capsys, "--remote", "lab")
    assert out[0] == "XW-LEAD XF44-0001 X44-0001-01 xen/common/a.c:12"
    assert calls.read_text().count("call") == 1
