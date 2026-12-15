# tools

`style_check.py` is the mechanical check from SKILL.md D6 (and `qubes-code-quality` C8): run it on every final text, title and commit message, and with `--kind shape` on every final branch, before anything is posted. `python3 style_check.py --help` lists the options.

| File | What it is |
|---|---|
| `style_check.py` | The checker. FAIL = objective rule broken (exit 1); WARN = needs one sentence in the lane note; INFO = reference data. Length never fails. |
| `test_style_check.py` | Tests (pytest); each one fails when the rule it names is broken. `TEST-OUTPUT.txt` has the last run, including a mutation check. |
| `repo_style.json` | Per-repository reference data: PR sizes (median, p75, p90, reference typical/long) and commit-subject conventions, from the PR study of 14 Dec 2026. |
| `dupdetect.py` | Line-based clone detector from the root-cause study of qubes-core-admin#999; `--kind shape` uses it for `prod-copy`, `test-copy` and `same-stmt`. |
| `detectors/` | Linguistic detectors for the D0 checks (W, S, T codes); they only warn. They need spaCy: `pip install 'spacy>=3.7,<3.9' && python -m spacy download en_core_web_sm`. Without it the objective rules still run and one INFO line says the detectors were skipped. |

Private strings that must never appear in a post (lab IP addresses, host names) go in a file named by `STYLE_CHECK_DENYLIST`, one per line; a match fails without printing the entry. Keep that file out of every repository.

Tests: `python3 -m pytest test_style_check.py` here, and `python3 -m pytest detectors/tests` with spaCy installed.
