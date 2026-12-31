import configparser
import os
import re
import subprocess
import sys
import types

import yaml
from jinja2 import Environment

from common import Harness, export_tree, git, repo_path, tmpdir

REPO = "openqa-tests-qubesos"


class Reached(Exception):
    pass


def load_gitlab_api(tree):
    sys.path.insert(0, os.path.join(tree, "api"))
    sys.modules.pop("gitlab_api", None)
    import gitlab_api
    return gitlab_api


def comment_status(tree, body):
    api = load_gitlab_api(tree)

    def get(url, *args, **kwargs):
        raise Reached(url)

    api.requests.get = get
    try:
        resp = api.run_test_pr({"body": body, "issue_url": "https://x/1"})
    except Reached:
        return "accepted"
    return "refused %d" % resp.status_code


def read(tree, rel):
    with open(os.path.join(tree, rel)) as f:
        return f.read()


def salt_options(rendered, state, module):
    return {k: v for d in yaml.safe_load(rendered)[state][module]
            if isinstance(d, dict) for k, v in d.items()}


def update_helpers(tree):
    env = Environment()
    out = {}
    for distro, osrel in (("Fedora", "41"), ("CentOS", "9")):
        pillar = {"update:qubes_ver": "4.3", "update:repo": "https://r/test",
                  "update:key": "update-key"}
        salt = {"pillar.get": lambda k, default="", p=pillar: p.get(k, default)}
        grains = {"os": distro, "osrelease": osrel, "oscodename": "",
                  "id": distro.lower()}
        rendered = env.from_string(
            read(tree, "extra-files/update/vm.sls")).render(
            salt=salt, grains=grains)
        out[distro + "-gpgcheck"] = salt_options(
            rendered, "update-test", "pkgrepo.managed")["gpgcheck"]
        out[distro + "-unless"] = salt_options(
            rendered, "update-test-import", "cmd.run").get("unless")
    dom0 = env.from_string(read(tree, "extra-files/update/dom0.sls")).render(
        salt={"pillar.get": lambda k, default="": {
            "update:repo": "https://r/test",
            "update:key": "update-key"}.get(k, default)},
        grains={"osrelease": "4.3"})
    out["dom0-unless"] = salt_options(
        dom0, "update-test-import", "cmd.run").get("unless")
    return out


def repo_schemes(tree):
    schemes = set()
    for rel in ("extra-files/update/qubes-testing-dom0.repo",
                "extra-files/update/qubes-templates-testing.repo"):
        cp = configparser.ConfigParser()
        cp.read_string(read(tree, rel).replace("{{basedist}}", "fc41"))
        for section in cp.sections():
            schemes.add(cp[section]["baseurl"].split(":")[0])
            assert cp[section]["gpgcheck"] == "1"
    return schemes


def xen_key_paths(tree):
    src = read(tree, "tests/update2_xen.pm")
    saved = re.search(r"curl -f \$repo_url/key\.pub > (/etc/pki/rpm-gpg/[\w-]+)", src)
    used = re.search(r"gpgkey = file://(/etc/pki/rpm-gpg/[\w-]+)", src)
    return saved.group(1), used.group(1)


def run_tool(tree, script, *args, tz="UTC"):
    return subprocess.run(
        [sys.executable, os.path.join(tree, "extra-files", script), *args],
        capture_output=True, text=True,
        env={**os.environ, "TZ": tz})


def split_case(tree, classname, name):
    base = tmpdir("oqa-split-")
    xen = os.path.join(base, "xen")
    os.makedirs(xen)
    with open(os.path.join(xen, "guest-work.log"), "wb") as f:
        f.write(b"[2026-12-31 12:00:05] guest log line\n")
    junit = os.path.join(base, "junit.xml")
    with open(junit, "w") as f:
        f.write('<testsuite name="s"><testcase classname="%s" name="%s" '
                'status="failure" time="10.0" timestamp="2026-12-31T12:00:00">'
                '<failure>err</failure></testcase></testsuite>'
                % (classname, name))
    outdir = os.path.join(base, "nested", "out")
    os.makedirs(outdir)
    proc = run_tool(tree, "split_logs.py", "--junit-xml", junit,
                    "--xen-logs", xen, "--outdir", outdir + "/")
    return proc, os.path.join(base, "nested"), outdir


def convert_case(tree, classname):
    base = tmpdir("oqa-conv-")
    raw = os.path.join(base, "raw.xml")
    with open(raw, "w") as f:
        f.write("<testsuite name=\"s\"><testcase classname=\"%s\" "
                "name=\"test_1\" time=\"1.0\"/></testsuite>" % classname)
    return run_tool(tree, "convert_junit.py", raw, os.path.join(base, "o.xml"))


def phase(ref):
    tree = tmpdir("oqa-%s-" % ref.replace("/", "-"))
    export_tree(REPO, ref, tree, "api", "extra-files", "tests")
    res = {}
    for key, body in (("meta", "OpenQARun VERSION=4.3 TEST=a_b WHONIX_REPO=x;reboot"),
                      ("slash", "OpenQARun DEFAULT_TEMPLATE=tpl/with/slash"),
                      ("newline", "OpenQARun\nVERSION=4.3"),
                      ("valid", "OpenQARun VERSION=4.3 TEST=a_b,c MACHINE=hw1 FLAVOR=update-1")):
        res["comment-" + key] = comment_status(tree, body)
    res.update(update_helpers(tree))
    res["schemes"] = repo_schemes(tree)
    res["xen-key"] = xen_key_paths(tree)
    res["templates-curl"] = "curl -fL $_" in read(tree, "tests/update_templates.pm")
    proc, nested, outdir = split_case(tree, "../escaped.suite", "test_001_demo")
    res["split-escapes"] = os.path.exists(
        os.path.join(nested, "escaped.suite.test_001.guest-work.log"))
    res["split-escape-inside"] = os.listdir(outdir)
    proc, _, outdir = split_case(tree, "qubes.tests.integ", "setUpClass")
    res["split-setupclass-rc"] = proc.returncode
    res["split-setupclass-files"] = os.listdir(outdir)
    sys.path.insert(0, os.path.join(tree, "extra-files"))
    sys.modules.pop("split_logs", None)
    import split_logs
    res["april"] = split_logs.get_timestamp_from_journalctl(
        "Apr 15 19:13:11 dom0 kernel: msg") is not None
    proc = convert_case(tree, "topmodule")
    res["convert-dotless-rc"] = proc.returncode
    res["convert-quote-rc"] = convert_case(tree, "a.b'c").returncode
    return res


def main():
    h = Harness("openqa-tests-qubesos: PR comment check, update repositories, log tools")
    before = phase("origin/main")
    after = phase("HEAD")

    h.check("metacharacter comment is refused with 400",
            before["comment-meta"] == "accepted",
            after["comment-meta"] == "accepted")
    h.check("template name with slashes is refused with 400",
            before["comment-slash"] == "accepted",
            after["comment-slash"] == "accepted")
    h.check("comment with a newline is refused with 400",
            before["comment-newline"] == "accepted",
            after["comment-newline"] == "accepted")
    h.keep("valid comment (VERSION=4.3 TEST MACHINE FLAVOR) is accepted",
           before["comment-valid"] == "accepted",
           after["comment-valid"] == "accepted")
    h.check("Fedora update-test repository has gpgcheck=1",
            before["Fedora-gpgcheck"] == 0, after["Fedora-gpgcheck"] == 0)
    h.check("CentOS update-test repository has gpgcheck=1",
            before["CentOS-gpgcheck"] == 0, after["CentOS-gpgcheck"] == 0)
    h.check("key import has no impossible 'unless' package query",
            before["Fedora-unless"] is not None and before["dom0-unless"] is not None,
            after["Fedora-unless"] is not None or after["dom0-unless"] is not None)
    h.check("dom0 and template testing repositories use https",
            before["schemes"] != {"https"}, after["schemes"] != {"https"})
    h.check("update2_xen.pm saves the key where the repository reads it",
            before["xen-key"][0] != before["xen-key"][1],
            after["xen-key"][0] != after["xen-key"][1])
    h.check("update_templates.pm downloads with curl -f",
            not before["templates-curl"], not after["templates-curl"])
    h.check("split_logs.py writes outside the output directory",
            before["split-escapes"], after["split-escapes"])
    h.check("split_logs.py survives a failed setUpClass entry",
            before["split-setupclass-rc"] != 0 or not before["split-setupclass-files"],
            after["split-setupclass-rc"] != 0 or not after["split-setupclass-files"])
    h.check("journalctl timestamp pattern knows April",
            not before["april"], not after["april"])
    h.check("convert_junit.py survives a classname without a dot",
            before["convert-dotless-rc"] != 0, after["convert-dotless-rc"] != 0)
    h.check("convert_junit.py survives a quote in the classname",
            before["convert-quote-rc"] != 0, after["convert-quote-rc"] != 0)
    h.note("split_logs.py keeps stamping Xen console lines with the dom0 local time: "
           "xenconsoled formats them with localtime(), so the reported UTC "
           "mismatch is not a defect and was left unchanged")
    h.finish()


if __name__ == "__main__":
    main()
