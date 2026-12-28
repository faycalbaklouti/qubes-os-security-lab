#!/usr/bin/env python3
import importlib.util
import os
import random
import shutil
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = Path(sys.argv[1]).resolve()
COUNT = int(sys.argv[2])
SEED = int(sys.argv[3])
sys.path.insert(0, str(REPO))
os.environ["QUBES_BUILDER_NO_UPDATE_CHECK"] = "1"

spec = importlib.util.spec_from_file_location("fuzz", HERE / "fuzz_parser_equiv.py")
src = (HERE / "fuzz_parser_equiv.py").read_text().replace("\nmain()\n", "\n")
fuzz = type(sys)("fuzz")
sys.argv = [sys.argv[0], "0", "0"]
exec(compile(src, "fuzz_parser_equiv.py", "exec"), fuzz.__dict__)

from qubesbuilder.config import Config
from qubesbuilder.plugins.sign import SignError
from qubesbuilder.plugins.sign_deb import DEBSignPlugin

DSC = "comp_1.0-1.dsc"
BUILDINFO = "comp_1.0-1_amd64.buildinfo"
CHANGES = "comp_1.0-1_amd64.changes"

tmp = Path(tempfile.mkdtemp(prefix="decision-equiv-", dir=HERE / "run"))
artifacts = tmp / "artifacts"
source = artifacts / "sources" / "comp"
source.mkdir(parents=True)
(source / ".qubesbuilder").write_text("vm:\n  deb:\n    build:\n      - debian\n")
(source / "version").write_text("1.0\n")
(source / "rel").write_text("1\n")
import subprocess

subprocess.run(["git", "init", "-q", "."], cwd=source, check=True)
subprocess.run(["git", "add", "."], cwd=source, check=True)
subprocess.run(
    ["git", "-c", "user.name=t", "-c", "user.email=t@localhost", "commit", "-q", "-m", "i"],
    cwd=source,
    check=True,
)
build = artifacts / "components/comp/1.0-1/vm-bookworm/build"
build.mkdir(parents=True)
for name in (DSC, BUILDINFO, CHANGES, "comp_1.0-1_amd64.deb", "comp_1.0-1.tar.xz"):
    (build / name).write_bytes(b"x\n")
(build / "debian.build.yml").write_text(
    f"package-type: native\ndsc: {DSC}\ndebian: comp_1.0-1.tar.xz\nchanges: {CHANGES}\n"
    f"buildinfo: {BUILDINFO}\npackages:\n- comp_1.0-1_amd64.deb\n"
)
conf = tmp / "builder.yml"
conf.write_text(
    "executor:\n  type: local\n"
    f"artifacts-dir: {artifacts}\n"
    "sign-key:\n  deb: 632F8C69E01B25C9E0C3ADF2F360C0D259FB650C\n"
    "components:\n  - comp\ndistributions:\n  - vm-bookworm\n"
)
config = Config(conf)
component = config.get_components(filtered_components=["comp"])[0]
dist = config.get_distributions(["vm-bookworm"])[0]
plugin = DEBSignPlugin(component=component, dist=dist, config=config, stage="sign")

debsign_calls = []
plugin.executor.run = lambda cmd, *a, **k: debsign_calls.append(cmd) or None

rng = random.Random(SEED)
agree = disagree = accepted = rejected = 0
examples = []
for i in range(COUNT):
    ascii_only = i % 2 == 0
    fuzz.ASCII_ONLY = ascii_only
    data = fuzz.make_case(rng)
    (build / CHANGES).write_bytes(data)
    debsign_calls.clear()
    try:
        plugin.run()
        decision = any(str(c[0]).startswith("debsign") for c in debsign_calls)
    except SignError as e:
        decision = False
    rule = fuzz.accepts_b(data)
    if decision == rule:
        agree += 1
    else:
        disagree += 1
        examples.append((data[:200], decision, rule))
    accepted += decision
    rejected += not decision

shutil.rmtree(tmp, ignore_errors=True)
print(f"cases={COUNT} seed={SEED} agree={agree} disagree={disagree} accepted={accepted} rejected={rejected}")
for ex in examples[:5]:
    print("DISAGREE", ex)
sys.exit(1 if disagree else 0)
