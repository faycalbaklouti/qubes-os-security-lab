#!/usr/bin/env python3
import collections
import importlib.util
import pathlib

spec = importlib.util.spec_from_file_location("ap", "/srv/lanes/RESUBMIT-CODE-core-qrexec/notes/assemble_proof.py")
ap = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ap)

LABELS = [
    "screenshot path", "kit path", "test dir path", "lock or swap-log path", "lane name", "host name",
    "boot id", "service prefix", "qube prefix", "build dir path", "wording: another lane",
    "arm->run (ARM)", "arm->run (arm)", "arm->run (armN)",
]
assert len(LABELS) == len(ap.RULES)


def classify(pairs):
    classes = collections.Counter()
    examples = {}
    lines = 0
    for src, dst in pairs:
        a = pathlib.Path(src).read_text(errors="replace").splitlines()
        b = pathlib.Path(dst).read_text(errors="replace").splitlines()
        if len(a) != len(b):
            classes[f"LINE COUNT DIFFERS {dst}"] += 1
            continue
        for x, y in zip(a, b):
            if x == y:
                continue
            lines += 1
            cur = x
            for label, (pattern, replacement) in zip(LABELS, ap.RULES):
                new = pattern.sub(replacement, cur)
                if new != cur:
                    classes[label] += 1
                    examples.setdefault(label, (pathlib.Path(dst).name, x.strip()[:150], new.strip()[:150]))
                    cur = new
            if cur != y:
                classes["UNEXPLAINED"] += 1
                examples.setdefault("UNEXPLAINED", (str(dst), x[:150], y[:150]))
    return lines, classes, examples


def report(title, pairs):
    lines, classes, examples = classify(pairs)
    print(f"== {title}: {len(pairs)} files, {lines} changed lines")
    for label, count in classes.most_common():
        print(f"   {count:5d}  {label}")
        if label in examples:
            name, before, after = examples[label]
            print(f"            {name}")
            print(f"              - {before}")
            print(f"              + {after}")


live = []
for arm in ap.ARMS:
    for src in sorted((ap.RUN / arm).glob("*.txt")):
        if src.name != "progress.txt":
            live.append((src, ap.OUT / "logs/live" / arm / src.name))
    for name in ("regression-test.txt", "uuid-target.txt", "install.txt"):
        src = ap.RUN1 / arm / name
        if src.exists():
            live.append((src, ap.OUT / "logs/live-first-sequence" / arm / name))
live += [
    (ap.RUN / "setup.txt", ap.OUT / "logs/live/setup.txt"),
    (ap.RUN / "run-all.txt", ap.OUT / "logs/live/sequence.txt"),
    (ap.LANE / "e2e" / "cleanup.txt", ap.OUT / "logs/live/cleanup.txt"),
]
report("live logs", live)
report("unit, lint and build logs", [(ap.BUILD / s, ap.OUT / d) for s, d in ap.UNIT.items()])
kit = [
    (p, ap.OUT / "kit" / ("run.sh" if p.name == "arm.sh" else p.name))
    for p in sorted((ap.LANE / "e2e" / "kit").iterdir())
    if p.name not in ("abort-arm.sh", "close-orphan-prompt.sh")
]
kit += [(ap.BUILD / n, ap.OUT / "kit/containers" / n) for n in ap.CONTAINER_KIT]
kit += [(ap.BUILD / "r43-arms.sh", ap.OUT / "kit/containers/r43-runs.sh")]
kit += [(ap.BUILD / "ctx" / n, ap.OUT / "kit/containers" / n) for n in ("Containerfile.f41", "Containerfile.ci", "Containerfile.lint")]
kit += [(ap.BUILD / "rpmctx" / "Containerfile.rpm", ap.OUT / "kit/containers/Containerfile.rpm")]
report("kit scripts and container files", kit)
