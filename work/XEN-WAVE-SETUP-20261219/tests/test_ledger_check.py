import os
import sys

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import ledger_check  # noqa: E402

CHUNK = "X44-9999"
CHUNK_TSV = """path\tfunction\tstart\tend\tkind\tbuilt\tqubes_patches
xen/common/a.c\tfoo\t10\t20\tfunction\tyes\t-
xen/common/a.c\tbar\t25\t40\tfunction\tno\t-
xen/common/b.c\tfoo\t50\t60\tfunction\tyes\t1015
xen/common/b.c\tbaz\t62\t90\tfunction\tyes\t-
"""
CLOSE_CHUNK = "X44-9998"
CLOSE_TSV = """path\tfunction\tstart\tend\tkind\tbuilt\tqubes_patches
xen/common/c.c\tdup\t60\t60\tfunction\tyes\t-
xen/common/c.c\tdup\t62\t62\tfunction\tyes\t-
xen/common/c.c\tshort\t70\t72\tfunction\tyes\t-
"""
HEADER = ["function", "start", "end", "callers", "untrusted inputs", "checks", "verdict", "reason"]
GOOD = [
    ["foo", "10", "20", "do_grant_table_op", "guest nr", "nr < max at 12", "clean", "count bounded before use"],
    ["bar", "26", "41", "none", "none", "none", "not-built", "CONFIG_FOO is off in the Qubes config"],
    ["xen/common/b.c:foo", "52", "60", "hypercall table", "none", "takes no guest data", "clean",
     "reads only Xen-owned state"],
    ["baz", "62", "90", "foo", "guest frame", "get_page_from_gfn result checked", "lead", "see LEAD X44-9999-01"],
]
CLOSE_GOOD = [
    ["dup", "60", "60", "foo", "none", "no guest data", "clean", "Xen-owned state only"],
    ["dup", "62", "62", "foo", "none", "no guest data", "clean", "Xen-owned state only"],
    ["short", "70", "72", "foo", "none", "no guest data", "clean", "Xen-owned state only"],
]


@pytest.fixture
def base(tmp_path):
    os.makedirs(tmp_path / "chunks")
    (tmp_path / "chunks" / f"{CHUNK}.tsv").write_text(CHUNK_TSV)
    (tmp_path / "chunks" / f"{CLOSE_CHUNK}.tsv").write_text(CLOSE_TSV)
    return tmp_path


def write_ledger(path, rows, header=True):
    lines = (["\t".join(HEADER)] if header else []) + ["\t".join(r) for r in rows]
    path.write_text("\n".join(lines) + "\n")
    return str(path)


def run(base, rows, capsys, header=True, chunk=CHUNK):
    ledger = write_ledger(base / "LEDGER.tsv", rows, header)
    rc = ledger_check.main([chunk, ledger, "--base", str(base)])
    return rc, capsys.readouterr().out


def replace(rows, index, column, value):
    rows = [list(r) for r in rows]
    rows[index][column] = value
    return rows


def test_good_ledger_passes(base, capsys):
    rc, out = run(base, GOOD, capsys)
    assert rc == 0
    assert out.strip() == f"OK {CHUNK} rows=4"


def test_header_and_comments_are_optional(base, capsys):
    rows = [["# finder notes"]] + GOOD
    rc, out = run(base, rows, capsys, header=False)
    assert rc == 0, out


UNREACHABLE_FOO = replace(replace(replace(GOOD, 0, 6, "unreachable"), 0, 3, "none"), 0, 5, "none")


def test_none_accepted_in_callers_and_checks_on_unreachable(base, capsys):
    rc, out = run(base, UNREACHABLE_FOO, capsys)
    assert rc == 0, out


FAILURES = {
    "missing function": (GOOD[:1] + GOOD[2:], "MISSING xen/common/a.c:bar 25-40"),
    "unknown function": (GOOD + [["qux", "1", "5", "x", "none", "y", "clean", "z"]], "EXTRA line 6: qux 1-5"),
    "second row": (GOOD + [GOOD[1]], "EXTRA line 6: bar 26-41: second row"),
    "lines too far": (replace(GOOD, 0, 2, "24"), "lines 10-24, chunk has 10-20"),
    "bad verdict": (replace(GOOD, 0, 6, "ok"), "verdict 'ok'"),
    "empty callers": (replace(GOOD, 0, 3, ""), "callers empty"),
    "placeholder callers": (replace(GOOD, 0, 3, "none"), "callers empty or placeholder"),
    "placeholder callers on not-built": (replace(GOOD, 1, 3, "todo"), "callers empty or placeholder"),
    "placeholder checks on unreachable": (replace(UNREACHABLE_FOO, 0, 5, "?"), "checks empty or placeholder"),
    "empty inputs": (replace(GOOD, 0, 4, ""), "untrusted inputs empty"),
    "placeholder inputs": (replace(GOOD, 0, 4, "?"), "untrusted inputs empty"),
    "empty checks": (replace(GOOD, 0, 5, ""), "checks empty"),
    "empty reason": (replace(GOOD, 0, 7, ""), "reason empty"),
    "not-built on a built function": (replace(GOOD, 0, 6, "not-built"), "build compiled this function"),
    "column count": (GOOD[:3] + [GOOD[3][:7]], "7 columns, expected 8"),
    "non-integer lines": (replace(GOOD, 0, 1, "ten"), "start/end not integers"),
}


@pytest.mark.parametrize("name", sorted(FAILURES))
def test_each_failure_kind_fails(base, capsys, name):
    rows, expected = FAILURES[name]
    rc, out = run(base, rows, capsys)
    assert rc == 1
    assert expected in out
    assert out.strip().splitlines()[-1].startswith(f"FAIL {CHUNK} ")


def test_close_same_name_functions_pass_with_one_row_each(base, capsys):
    rc, out = run(base, CLOSE_GOOD, capsys, chunk=CLOSE_CHUNK)
    assert rc == 0, out
    assert out.strip() == f"OK {CLOSE_CHUNK} rows=3"


CLOSE_FAILURES = {
    "row repeated for a close same-name function": (
        [CLOSE_GOOD[0], CLOSE_GOOD[0], CLOSE_GOOD[2]],
        ["MISSING xen/common/c.c:dup 62-62", "EXTRA line 3: dup 60-60: second row for xen/common/c.c:dup 60-60"]),
    "start after end within the slack": (
        replace(replace(CLOSE_GOOD, 2, 1, "72"), 2, 2, "70"), ["lines 72-70, chunk has 70-72"]),
}


@pytest.mark.parametrize("name", sorted(CLOSE_FAILURES))
def test_close_function_failures(base, capsys, name):
    rows, expected = CLOSE_FAILURES[name]
    rc, out = run(base, rows, capsys, chunk=CLOSE_CHUNK)
    assert rc == 1
    for line in expected:
        assert line in out
    assert out.strip().splitlines()[-1].startswith(f"FAIL {CLOSE_CHUNK} ")


def test_counts_in_fail_line(base, capsys):
    rows = replace(GOOD[:3], 0, 6, "ok") + [["qux", "1", "5", "x", "none", "y", "clean", "z"]]
    rc, out = run(base, rows, capsys)
    assert rc == 1
    assert out.strip().splitlines()[-1] == f"FAIL {CHUNK} missing=1 extra=1 bad=1"


def test_missing_chunk_file_fails(base, capsys):
    ledger = write_ledger(base / "LEDGER.tsv", GOOD)
    rc = ledger_check.main(["X44-0000", ledger, "--base", str(base)])
    assert rc == 1
    assert "FAIL X44-0000 cannot read" in capsys.readouterr().out
