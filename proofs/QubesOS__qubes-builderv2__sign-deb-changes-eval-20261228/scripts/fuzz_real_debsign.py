#!/usr/bin/env python3
import os
import random
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = Path(sys.argv[1]).resolve()
COUNT = int(sys.argv[2])
SEED = int(sys.argv[3])
sys.path.insert(0, str(REPO))
os.environ["QUBES_BUILDER_NO_UPDATE_CHECK"] = "1"
TOOLS = HERE.parent / "tools"

src = (HERE / "fuzz_parser_equiv.py").read_text().replace("\nmain()\n", "\n")
fuzz = type(sys)("fuzz")
argv0 = sys.argv
sys.argv = [argv0[0], "0", "0"]
exec(compile(src, "fuzz_parser_equiv.py", "exec"), fuzz.__dict__)
sys.argv = argv0

fuzz.TOKENS += [
    b"$(touch${IFS}@M@)",
    b"`touch${IFS}@M@`",
    b'";touch${IFS}@M@;"',
    b"../../../../../../outside.dsc",
    b"../../../../../../outside.buildinfo",
    b"\xff$(touch${IFS}@M@)",
    b"$(touch${IFS}@M@)\xff",
]

from qubesbuilder.config import Config
from qubesbuilder.plugins.sign import SignError
from qubesbuilder.plugins.sign_deb import DEBSignPlugin

DSC = "comp_1.0-1.dsc"
BUILDINFO = "comp_1.0-1_amd64.buildinfo"
CHANGES = "comp_1.0-1_amd64.changes"

tmp = Path(tempfile.mkdtemp(prefix="fuzz-real-debsign-", dir=HERE / "run"))
artifacts = tmp / "artifacts"
source = artifacts / "sources" / "comp"
source.mkdir(parents=True)
(source / ".qubesbuilder").write_text("vm:\n  deb:\n    build:\n      - debian\n")
(source / "version").write_text("1.0\n")
(source / "rel").write_text("1\n")
subprocess.run(["git", "init", "-q", "."], cwd=source, check=True)
subprocess.run(["git", "add", "."], cwd=source, check=True)
subprocess.run(
    ["git", "-c", "user.name=t", "-c", "user.email=t@localhost", "commit", "-q", "-m", "i"],
    cwd=source,
    check=True,
)
build = artifacts / "components/comp/1.0-1/vm-bookworm/build"
build.mkdir(parents=True)
mock = tmp / "mockgpg"
mock.write_text(
    "#!/bin/sh\n"
    'if [ "$1" = "--version" ]; then echo "gpg (GnuPG) 2.4.4"; exit 0; fi\n'
    'out=""; prev=""; last=""\n'
    'for arg in "$@"; do\n'
    '  if [ "$prev" = "--output" ]; then out="$arg"; fi\n'
    '  prev="$arg"; last="$arg"\n'
    "done\n"
    '[ -n "$out" ] || exit 0\n'
    "{ echo '-----BEGIN PGP SIGNED MESSAGE-----'; echo 'Hash: SHA256'; echo; cat \"$last\"; "
    "echo '-----BEGIN PGP SIGNATURE-----'; echo MOCK; echo '-----END PGP SIGNATURE-----'; } > \"$out\"\n"
)
mock.chmod(0o755)
(build / "debian.build.yml").write_text(
    f"package-type: native\ndsc: {DSC}\ndebian: comp_1.0-1.tar.xz\nchanges: {CHANGES}\n"
    f"buildinfo: {BUILDINFO}\npackages:\n- comp_1.0-1_amd64.deb\n"
)
conf = tmp / "builder.yml"
conf.write_text(
    "executor:\n  type: local\n"
    f"artifacts-dir: {artifacts}\n"
    f"gpg-client: {mock}\n"
    "sign-key:\n  deb: 632F8C69E01B25C9E0C3ADF2F360C0D259FB650C\n"
    "components:\n  - comp\ndistributions:\n  - vm-bookworm\n"
)
config = Config(conf)
component = config.get_components(filtered_components=["comp"])[0]
dist = config.get_distributions(["vm-bookworm"])[0]
plugin = DEBSignPlugin(component=component, dist=dist, config=config, stage="sign")

ran = []


def fake_run(cmd, *args, **kwargs):
    if str(cmd[0]).startswith("debsign"):
        ran.append(
            subprocess.run(
                ["bash", "-c", cmd[0]],
                env=env,
                capture_output=True,
                cwd=tmp,
            )
        )


plugin.executor.run = fake_run
marker = tmp / "marker"
decoys = {tmp / "outside.dsc": b"Source: decoy\n", tmp / "outside.buildinfo": b"Format: 1.0\n"}
env_base = {
    "PATH": f"{TOOLS}/extract/usr/bin:{os.environ['PATH']}",
    "HOME": str(tmp),
    "TMPDIR": str(tmp),
}
locales = ["C", "C.UTF-8", "en_US.UTF-8"]
PAYLOADS = [
    b"$(touch${IFS}@M@)", b"`touch${IFS}@M@`", b'";touch${IFS}@M@;"',
    b"../../../../../../outside", b"\xff", b"$(touch${IFS}@M@)\xff", b"\xe2\x82",
    b"x", b"/", b"..", b"'", b"$IFS", b"${IFS}", b"\\",
]
SUFFIXES = [b".dsc", b".buildinfo", DSC.encode(), BUILDINFO.encode(), b".dsc ", b".dsc\t",
            b".dsc\r", b".DSC", b".buildinfo\x00"]
SEPS = [b" ", b"\t", b" \t", b"\x0b", b"\x0c", b"", b"\t\t"]


def make_structured(rng):
    parts = [b"Format: 1.8\nSource: comp\n"]
    if rng.random() < 0.3:
        parts.append(rng.choice(fuzz.TOKENS) + b"\n")
    parts.append(rng.choice([b"Checksums-Sha1:\n", b"Files:\n", b"Checksums-Sha256:\n", b"Checksum\n"]))
    for _ in range(rng.randint(1, 5)):
        pre = b"".join(rng.choice(PAYLOADS) for _ in range(rng.randint(0, 3)))
        parts.append(b" 0 0 " + rng.choice(SEPS) + pre + rng.choice(SUFFIXES) + b"\n")
    if rng.random() < 0.3:
        parts.append(rng.choice(fuzz.TOKENS))
    return b"".join(parts)


rng = random.Random(SEED)
stats = {"cases": 0, "accepted": 0, "debsign_ran": 0, "marker": 0, "decoy_changed": 0, "other_signed": 0}
bad = []
for i in range(COUNT):
    fuzz.ASCII_ONLY = i % 3 == 0
    raw = make_structured(rng) if i % 3 == 2 else fuzz.make_case(rng)
    data = raw.replace(b"@M@", str(marker).encode())
    for name in (DSC, BUILDINFO, "comp_1.0-1.tar.xz", "comp_1.0-1_amd64.deb"):
        (build / name).write_bytes(b"Format: 1.0\nChecksums-Sha1:\n 0 0 " + DSC.encode() + b"\n")
    (build / CHANGES).write_bytes(data)
    for path, content in decoys.items():
        path.write_bytes(content)
    marker.unlink(missing_ok=True)
    env = {**env_base, "LC_ALL": locales[i % 3]}
    ran.clear()
    stats["cases"] += 1
    try:
        plugin.run()
        accepted = True
    except SignError:
        accepted = False
    if not accepted:
        continue
    stats["accepted"] += 1
    stats["debsign_ran"] += len(ran)
    problems = []
    if marker.exists():
        stats["marker"] += 1
        problems.append("marker")
    for path, content in decoys.items():
        if path.read_bytes() != content:
            stats["decoy_changed"] += 1
            problems.append("decoy " + path.name)
    if problems:
        bad.append((env["LC_ALL"], problems, data[:300]))

shutil.rmtree(tmp, ignore_errors=True)
print(stats)
for item in bad[:5]:
    print("PROBLEM", item)
sys.exit(1 if bad else 0)
