import os
import sys

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import xenidx  # noqa: E402

SAME_NAME = "r44:tools/libs/light/libxl_json.c:libxl__object_to_json"


@pytest.fixture(scope="module")
def idx():
    return xenidx.Index()


@pytest.mark.parametrize("spec", [
    "r44:xen/common/grant_table.c:gnttab_copy_one",
    "r43:xen/arch/x86/irq.c:map_domain_pirq",
    "r44:xen/arch/x86/x86_emulate/x86_emulate.c:x86_emulate",
])
def test_similar_lists_the_named_function_first(spec, capsys):
    xenidx.main(["similar", spec, "-k", "3"])
    first = capsys.readouterr().out.splitlines()[1].split("\t")
    assert first[2:5] == spec.split(":")


@pytest.mark.parametrize("start", ["1455", "1489"])
def test_start_line_selects_one_of_two_same_name_functions(idx, start):
    hits = idx.find(f"{SAME_NAME}:{start}")
    assert {(r["path"], r["function"], r["start"]) for r in hits} == {
        ("tools/libs/light/libxl_json.c", "libxl__object_to_json", start)}


def test_same_name_without_start_lists_both_candidates(idx):
    with pytest.raises(SystemExit) as e:
        idx.find(SAME_NAME)
    assert f"{SAME_NAME}:1455" in str(e.value)
    assert f"{SAME_NAME}:1489" in str(e.value)


def test_unknown_tree_is_refused(capsys):
    with pytest.raises(SystemExit) as e:
        xenidx.main(["callers", "r42:map_domain_pirq"])
    assert "unknown tree 'r42'" in str(e.value)
