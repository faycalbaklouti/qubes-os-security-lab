"""Write CONTEXT.md for the council critics: the plan, the prose parts of traces.md and backport-equivalence.txt,
the previous round's answers and the log excerpts the README's facts rest on. usage: gen_context.py [responses.md]"""
import re
import subprocess
import sys

L = "/srv/lanes/REV-999-PROOF"
W = f"{L}/work/QubesOS__qubes-core-admin__999"
FENCE = "`" * 3


def read(path):
    return open(path, errors="replace").read()


def block(title, text, width=260):
    body = "\n".join(line[:width] for line in text.rstrip("\n").splitlines())
    return f"\n### {title}\n{FENCE}\n{body}\n{FENCE}\n"


def grep(pattern, path):
    rx = re.compile(pattern)
    return "\n".join(f"{n}:{l}" for n, l in enumerate(read(path).splitlines(), 1) if rx.search(l))


out = ["# Context for the critics: README.md of the proof folder for QubesOS/qubes-core-admin#999", "",
       "The README is a tracker page (faycalbaklouti/qubes-os-security-lab, proofs/QubesOS__qubes-core-admin__999/"
       "README.md) that the pull request links. It is not a PR body or an issue: headings and lists are allowed, the "
       "six issue-template headings do not apply.",
       "Hard constraints from the brief: every verbatim trace, log line, command, number, hash and version stays byte "
       "for byte; file names stay; no lab host names, IP addresses of lab hosts or internal lane names (10.137.x.x and "
       "10.138.x.x are addresses of test qubes inside Qubes OS and are part of the traces). Only prose may change.",
       "The user's standing rule: every issue, PR and tracker page carries one `Models used:` line with every step and "
       "every model, then `Written with AI assistance.`; the checker's S6 warning on that line is an accepted exception.",
       "Please check the prose (clarity for a maintainer, order, register, wrong or unsupported claims) and check facts "
       "against the log excerpts below.", "", "## The plan", read(f"{L}/PLAN.md")]
if len(sys.argv) > 1:
    out += ["", "## The author's answers to the previous round", read(sys.argv[1])]
out += ["", "## Prose parts of traces.md (the fenced log output is verbatim and is not shown)"]
inside = False
for line in read(f"{W}/traces.md").splitlines():
    if line.startswith(FENCE):
        inside = not inside
        continue
    if not inside and line.strip():
        out.append(line)
    elif inside and line.startswith("#") and not line.startswith("###"):
        out.append("    [comment line in fold] " + line)
    elif inside and line.startswith("#####"):
        out.append("    [heading line in fold] " + line)
out += ["", "## Prose lines of backport-equivalence.txt (git output follows them in the file)",
        "\n".join(read(f"{W}/backport-equivalence.txt").splitlines()[:16]),
        "", "## Log excerpts for fact checking (files of the folder)"]
for f in ("logs/build/SHA256SUMS.txt", "logs/build/compare-rpms.txt", "logs/build/repo-check.txt",
          "logs/live/package-swaps.txt", "logs/unit/patch-coverage.txt", "logs/unit/release43.txt",
          "logs/stack-1036.txt", "logs/unit/revert-check-summary.txt", "logs/lint/lint-branch.txt",
          "logs/unit/full-suite-failure-reasons.txt", "logs/probe-revision.txt", "logs/unit/release43.sh",
          "logs/live/journal-firewall-lines-2-after-patched.txt"):
    out.append(block(f, read(f"{W}/{f}")))
out.append(block("logs/live/1-before-stock.txt", read(f"{W}/logs/live/1-before-stock.txt"), 230))
out.append(block("logs/live/2-after-patched.txt", read(f"{W}/logs/live/2-after-patched.txt"), 230))
out.append(block("logs/live/3-stock-again.txt (key lines)",
                 grep(r"^### |STILL|last seen|PING|0000 =|lines;|qubes listed", f"{W}/logs/live/3-stock-again.txt"), 200))
out.append(block("logs/live/4-stock-10-minutes.txt (key lines)",
                 grep(r"^### |PING|0000 =|restarted", f"{W}/logs/live/4-stock-10-minutes.txt"), 200))
tb = read(f"{W}/logs/live/journal-traceback-2-after-patched.txt").splitlines()
out.append(block("logs/live/journal-traceback-2-after-patched.txt (first 4 and last 2 of %d lines)" % len(tb),
                 "\n".join(tb[:4] + ["..."] + tb[-2:]), 200))
for name in ("main", "branch"):
    t = read(f"{W}/logs/unit/full-suite-{name}.txt").splitlines()
    ids = sorted(re.sub(r" - .*", "", l) for l in t if l.startswith(("FAILED ", "ERROR ")))
    out.append(block(f"logs/unit/full-suite-{name}.txt (head, summary; the file also has {len(ids)} FAILED/ERROR lines)",
                     "\n".join([l for l in t if l.startswith("#") or " passed" in l] + ids[:3] + ["..."])))
same = subprocess.run(
    f"diff <(grep -E '^(FAILED|ERROR) ' {W}/logs/unit/full-suite-main.txt | sort) "
    f"<(grep -E '^(FAILED|ERROR) ' {W}/logs/unit/full-suite-branch.txt | sort) >/dev/null && echo identical || echo DIFFERENT",
    shell=True, executable="/bin/bash", capture_output=True, text=True).stdout.strip()
out.append(f"\nThe sorted FAILED/ERROR lines of the two published suite logs are {same} (checked with diff).")
out.append(block("logs/probe-semantics.txt (section heads)", grep(r"^====|^---", f"{W}/logs/probe-semantics.txt")))
out += ["", "### Facts checked outside the folder by the author",
        "- run-tests: on main it runs 'python -m coverage run ... -m pytest', at v4.3.53 '... -m qubes.tests.run' "
        "(unittest); .gitlab-ci.yml calls ./run-tests on both.",
        "- qubes-manager ui/settingsdlg.ui has the option label 'Allow full access for ' (minutes follow); "
        "firewall.py apply_rules() then adds an accept rule with expire=now+minutes*60.",
        "- stock qubes/firewall.py (v4.3.53): only save() calls loop.call_later(..., self._expire_rules); load() "
        "schedules nothing; qdb_entries() skips only rules that are already expired when it is called.",
        "- check 4 in run.sh: test-gone gets its own 25 s rule; test-gone2 is created from test-dvm while test-dvm "
        "has a 25 s rule.",
        "- main (54618967) has version 4.4.1; v4.3.55 was the head of release4.3 on 14 Dec 2026; at v4.3.53 "
        "(commit 16d5a733) rpm_spec/core-dom0.spec.in line 207 is '%systemd_postun_with_restart qubesd.service' and "
        "qubes/vm/dispvm.py line 397 is 'self.firewall.clone(template.firewall)' inside DispVM.__init__.",
        "- git cat-file -t: 47acef6a is a tag object (v4.3.53), 16d5a733 the commit it points to.",
        "- qubes-core-admin-client: qvm-firewall and Qube Settings (qubes-manager firewall.py, 'vm.firewall.rules = "
        "rules') both go through Firewall.save_rules(), which calls admin.vm.firewall.Set.",
        "- the sanitizer (re-run on the raw logs, output identical to the published files) changes: qube name prefix, "
        "host name, boot ID, test directory path, lock and swap-log paths, container names and work directory, the word "
        "arm -> run, one warning text; it drops no line.",
        "- the disposable's address in the three runs: 10.138.25.49, 10.138.27.208, 10.138.23.249.",
        "- model records (lane summary of the rework): tests, live run and patch by Claude Fable 5.2; patch written "
        "after reading a Claude Opus 5.5 draft; shape review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; the logs "
        "were packaged by a Gemini 4 Neon session that ran the unchanged scripts; the finding model is not recorded; "
        "this README was reviewed in round 1 by GPT 6.3 Astra, Gemini 4 Carbon and Claude Opus 5.5 and in round 2 by "
        "GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5."]
text = "\n".join(out) + "\n"
open(f"{L}/CONTEXT.md", "w").write(text)
bad = [w for w in ("perf3bm", "e2e-", "REV-999-DEDUP", "/srv/lanes") if w in text]
print(len(text), "bytes", "LEFTOVER " + str(bad) if bad else "clean")
