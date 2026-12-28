#!/usr/bin/env python3
"""
Drive the production DEBSignPlugin.run() (LocalExecutor, real devscripts
debsign, real gpg with the repository test key) on crafted Debian build
artifacts, in a throw-away directory per case, and report what happened.

Usage: poc_sign_deb.py --repo /path/to/qubes-builderv2 --label base|fix
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
TOOLS = HERE.parent / "tools"
REAL = HERE / "realpkg"
SIGN_KEY = "632F8C69E01B25C9E0C3ADF2F360C0D259FB650C"
DSC = "comp_1.0-1.dsc"
BUILDINFO = "comp_1.0-1_amd64.buildinfo"
CHANGES = "comp_1.0-1_amd64.changes"
DEB = "comp_1.0-1_amd64.deb"
SRC = "comp_1.0-1.tar.xz"

ap = argparse.ArgumentParser()
ap.add_argument("--repo", required=True)
ap.add_argument("--label", required=True)
ap.add_argument("--only")
ap.add_argument("--via", choices=("plugin", "cli"), default="plugin")
args = ap.parse_args()

REPO = Path(args.repo).resolve()
sys.path.insert(0, str(REPO))
# the real debsign, extracted from the devscripts package
os.environ["PATH"] = f"{TOOLS}/extract/usr/bin:" + os.environ["PATH"]
os.environ["GIT_CONFIG_GLOBAL"] = "/dev/null"
os.environ["QUBES_BUILDER_NO_UPDATE_CHECK"] = "1"

from qubesbuilder.config import Config  # noqa: E402
from qubesbuilder.plugins.sign import SignError  # noqa: E402
from qubesbuilder.plugins.sign_deb import DEBSignPlugin  # noqa: E402


def sh(cmd, **kw):
    return subprocess.run(cmd, check=True, capture_output=True, text=True, **kw)


class Case:
    """One isolated artifacts tree: sources, build artifacts and a config."""

    def __init__(self, name):
        self.name = name
        self.tmp = Path(tempfile.mkdtemp(prefix=f"debsign-{name}-", dir=HERE / "run"))
        self.marker = self.tmp / "marker"
        self.artifacts = self.tmp / "artifacts"
        gnupg = self.tmp / "gnupg"
        shutil.copytree(REPO / "tests/gnupg", gnupg)
        os.chmod(gnupg, 0o700)
        os.environ["GNUPGHOME"] = str(gnupg)

        source = self.artifacts / "sources" / "comp"
        source.mkdir(parents=True)
        (source / ".qubesbuilder").write_text(
            "vm:\n  deb:\n    build:\n      - debian\n"
        )
        (source / "version").write_text("1.0\n")
        (source / "rel").write_text("1\n")
        sh(["git", "init", "-q", "."], cwd=source)
        sh(["git", "add", "."], cwd=source)
        sh(
            ["git", "-c", "user.name=t", "-c", "user.email=t@localhost",
             "commit", "-q", "-m", "init"],
            cwd=source,
        )

        self.build = self.artifacts / "components/comp/1.0-1/vm-bookworm/build"
        self.build.mkdir(parents=True)
        for name_ in (DSC, BUILDINFO, CHANGES, DEB, SRC):
            shutil.copy2(REAL / name_, self.build / name_)
        (self.build / "debian.build.yml").write_text(
            "package-type: native\n"
            f"dsc: {DSC}\ndebian: {SRC}\nchanges: {CHANGES}\n"
            f"buildinfo: {BUILDINFO}\npackages:\n- {DEB}\n"
        )
        conf = self.tmp / "builder.yml"
        conf.write_text(
            "executor:\n  type: local\n"
            f"artifacts-dir: {self.artifacts}\n"
            f"sign-key:\n  deb: {SIGN_KEY}\n"
            "components:\n  - comp\ndistributions:\n  - vm-bookworm\n"
        )
        self.config = Config(conf)

    def edit_changes(self, fn):
        path = self.build / CHANGES
        path.write_text(fn(path.read_text()))

    def sign(self):
        if args.via == "cli":
            r = subprocess.run(
                [sys.executable, str(REPO / "qb"), "--builder-conf",
                 str(self.tmp / "builder.yml"), "-c", "comp",
                 "-d", "vm-bookworm", "package", "sign"],
                cwd=REPO, capture_output=True, text=True,
                env={**os.environ, "PYTHONPATH": str(REPO)},
            )
            lines = [x for x in (r.stdout + r.stderr).splitlines() if x.strip()]
            return f"qb rc={r.returncode}: {lines[-1][:110] if lines else ''}"
        component = self.config.get_components(filtered_components=["comp"])[0]
        dist = self.config.get_distributions(["vm-bookworm"])[0]
        plugin = DEBSignPlugin(
            component=component, dist=dist, config=self.config, stage="sign"
        )
        try:
            plugin.run()
            return "signed"
        except SignError as e:
            return f"SignError: {e}"

    def cleanup(self):
        subprocess.run(
            ["gpgconf", "--kill", "all"],
            env={**os.environ, "GNUPGHOME": str(self.tmp / "gnupg")},
            capture_output=True,
        )
        shutil.rmtree(self.tmp, ignore_errors=True)


def payload(case, suffix):
    # no space or tab: debsign's sed takes the text after the last one
    return f"$(touch${{IFS}}{case.marker}).{suffix}"


def swap(case, old, new):
    return lambda text: text.replace(old, new)


def is_clearsigned(path):
    return path.read_text().startswith("-----BEGIN PGP SIGNED MESSAGE-----")


def verifies(path):
    return subprocess.run(["gpg", "--verify", str(path)], capture_output=True).returncode == 0


def scenario_valid(c):
    out = c.sign()
    return out, {
        "changes_verifies": verifies(c.build / CHANGES),
        "dsc_verifies": verifies(c.build / DSC),
        "buildinfo_verifies": verifies(c.build / BUILDINFO),
        "local_repo_linked": (c.artifacts / "repository/vm-bookworm/comp_1.0" / CHANGES).exists(),
    }


def scenario_valid_twice(c):
    first = c.sign()
    second = c.sign()
    return f"{first}; {second}", {"changes_verifies": verifies(c.build / CHANGES)}


def scenario_eval(suffix):
    def run(c):
        old = DSC if suffix == "dsc" else BUILDINFO
        c.edit_changes(swap(c, old, payload(c, suffix)))
        out = c.sign()
        return out, {"payload_executed": c.marker.exists()}
    return run


def scenario_quote_break(c):
    c.edit_changes(swap(c, DSC, f'x";touch${{IFS}}{c.marker};a=".dsc'))
    out = c.sign()
    return out, {"payload_executed": c.marker.exists()}


def scenario_non_file_field(c):
    def fn(text):
        # an empty Files header opens debsign's sed range, the next line is
        # not a file entry at all
        return text.replace(
            "Checksums-Sha1:\n",
            f"Files:\nX-Evil: x {payload(c, 'dsc')}\nChecksums-Sha1:\n", 1)
    c.edit_changes(fn)
    out = c.sign()
    return out, {"payload_executed": c.marker.exists()}


def scenario_utf8_prefix(c):
    path = c.build / CHANGES
    line = f" 0 0 $(touch${{IFS}}{c.marker})\xff {DSC}\n".encode("latin-1")
    path.write_bytes(
        path.read_bytes().replace(b"Checksums-Sha1:\n", b"Checksums-Sha1:\n" + line, 1)
    )
    out = c.sign()
    return out, {"payload_executed": c.marker.exists()}


def scenario_pgp_header(c):
    path = c.build / BUILDINFO
    path.write_bytes(b"-----BEGIN PGP SIGNED MESSAGE-----\n" + path.read_bytes())
    out = c.sign()
    return out, {
        "buildinfo_verifies": verifies(c.build / BUILDINFO),
        "dsc_verifies": verifies(c.build / DSC),
        "changes_verifies": verifies(c.build / CHANGES),
    }


def scenario_body(name_):
    def run(c):
        path = c.build / name_
        path.write_text(
            path.read_text().replace(
                "Checksums-Sha1:\n",
                f"Checksums-Sha1:\n 0 0 {payload(c, 'dsc')}\n", 1)
        )
        out = c.sign()
        return out, {"payload_executed": c.marker.exists()}
    return run


def scenario_traversal(kind):
    def run(c):
        outside = c.tmp / "outside.dsc"
        outside.write_text("Source: other\n")
        # six levels from components/comp/1.0-1/vm-bookworm/build up to tmp
        target = "../" * 6 + "outside.dsc" if kind == "relative" else str(outside)
        c.edit_changes(swap(c, DSC, target))
        out = c.sign()
        return out, {"outside_file_clearsigned": is_clearsigned(outside)}
    return run


def scenario_unexpected_second_dsc(c):
    other = c.build / "other_1.0.dsc"
    other.write_text("Source: other\n")
    # a reference to another file than the one the build stage recorded
    c.edit_changes(swap(c, DSC, "other_1.0.dsc"))
    out = c.sign()
    return out, {
        "unrecorded_dsc_clearsigned": is_clearsigned(other),
        "recorded_dsc_clearsigned": is_clearsigned(c.build / DSC),
    }


def scenario_symlink(c):
    secret = c.tmp / "secret.txt"
    secret.write_text("TOP-SECRET-CONTROLLER-FILE\n")
    (c.build / BUILDINFO).unlink()
    (c.build / BUILDINFO).symlink_to(secret)
    out = c.sign()
    leaked = "TOP-SECRET-CONTROLLER-FILE" in (c.build / BUILDINFO).read_text() \
        if (c.build / BUILDINFO).exists() and not (c.build / BUILDINFO).is_symlink() else False
    return out, {"secret_copied_into_signed_artifact": leaked}


ISSUE_SED = r"sed -i 's/^\( [0-9a-f]* [0-9]* \).*\.dsc$/\1$(touch${IFS}\/tmp\/qb-sign-pwned).dsc/' "


def scenario_issue_steps(c):
    pwned = Path("/tmp/qb-sign-pwned")
    assert not pwned.exists(), "marker path must not pre-exist"
    subprocess.run(ISSUE_SED + str(c.build / CHANGES), shell=True, check=True)
    out = c.sign()
    ran = pwned.exists()
    pwned.unlink(missing_ok=True)
    return out, {"payload_executed": ran, "sed_command": ISSUE_SED.strip()}


SCENARIOS = {
    "issue-steps-sed": scenario_issue_steps,
    "valid": scenario_valid,
    "valid-signed-twice": scenario_valid_twice,
    "eval-dsc-name": scenario_eval("dsc"),
    "eval-buildinfo-name": scenario_eval("buildinfo"),
    "quote-break": scenario_quote_break,
    "non-file-field-after-files-header": scenario_non_file_field,
    "utf8-invalid-prefix": scenario_utf8_prefix,
    "prepended-pgp-header-on-buildinfo": scenario_pgp_header,
    "eval-name-inside-buildinfo-body": scenario_body(BUILDINFO),
    "eval-name-inside-dsc-body": scenario_body(DSC),
    "traversal-relative": scenario_traversal("relative"),
    "traversal-absolute": scenario_traversal("absolute"),
    "unexpected-second-dsc": scenario_unexpected_second_dsc,
    "symlinked-buildinfo": scenario_symlink,
}

(HERE / "run").mkdir(exist_ok=True)
results = []
for name, fn in SCENARIOS.items():
    if args.only and name != args.only:
        continue
    case = Case(name)
    try:
        outcome, facts = fn(case)
    except Exception as e:  # report, never hide
        outcome, facts = f"EXC {type(e).__name__}: {e}", {}
    finally:
        case.cleanup()
    row = {"label": args.label, "via": args.via, "case": name, "outcome": outcome[:200], **facts}
    results.append(row)
    print(json.dumps(row), flush=True)
