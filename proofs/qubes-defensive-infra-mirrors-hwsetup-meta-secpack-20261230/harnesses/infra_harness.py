#!/usr/bin/env python3
"""Checks of the Salt states and helper scripts of qubes-infrastructure.

REPO_DIR is a checkout of qubes-infrastructure. The states are rendered with
Jinja2 and a small stand-in for Salt's `salt['pillar.get']`, which walks a
list of one-key mappings like Salt's traverse_dict_and_list. The file states
that matter for idempotence are applied to a scratch home directory.
Exit status 0 only when every check passes.
"""
import base64
import hashlib
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest.mock

import jinja2
import jinja2.ext
import yaml

REPO = os.path.abspath(os.environ["REPO_DIR"])
TMP = tempfile.mkdtemp(prefix="infra-harness")
FAILED = []

NEW_RSA_SHA256 = "uNiVztksCsDhcc0u9e8BujQXVUpKZIDTMczCvj3tD2s"
REVOKED_RSA_SHA256 = "nThbg6kXUpJWGl7E1IGOCspRomTxdCARLviKw6E5SY8"
# upstream qubes-builderv2-github, webhooks/webhooks.conf (a git submodule here)
WEBHOOKS_CONF = '{\n    "services": [\n        "trigger_build",\n        "process_comment"\n    ]\n}'


def check(name, ok, detail=""):
    detail = str(detail).replace(TMP, "<tmp>")
    print(("ok   " if ok else "FAIL ") + name + (" -- " + detail if detail and not ok else ""))
    if not ok:
        FAILED.append(name)


def traverse(data, key, default=None):
    """salt.utils.data.traverse_dict_and_list"""
    ptr = data
    for each in key.split(":"):
        if isinstance(ptr, list):
            try:
                ptr = ptr[int(each)]
            except ValueError:
                for embedded in (x for x in ptr if isinstance(x, dict)):
                    if each in embedded:
                        ptr = embedded[each]
                        break
                else:
                    return default
            except IndexError:
                return default
        elif isinstance(ptr, dict) and each in ptr:
            ptr = ptr[each]
        else:
            return default
    return ptr


class ImportJson(jinja2.ext.Extension):
    """{% import_json 'path' as name %}, read from the template search path"""

    tags = {"import_json"}

    def parse(self, parser):
        lineno = next(parser.stream).lineno
        path = parser.parse_expression()
        parser.stream.expect("name:as")
        target = parser.parse_assign_target(name_only=True)
        call = self.call_method("_load", [path], lineno=lineno)
        return jinja2.nodes.Assign(target, call, lineno=lineno)

    def _load(self, path):
        source = self.environment.loader.get_source(self.environment, path)[0]
        return json.loads(source)


class LoadYaml(jinja2.ext.Extension):
    """{% load_yaml as name %}...{% endload %}"""

    tags = {"load_yaml"}

    def parse(self, parser):
        lineno = next(parser.stream).lineno
        parser.stream.expect("name:as")
        target = parser.parse_assign_target(name_only=True)
        body = parser.parse_statements(("name:endload",), drop_needle=True)
        loader = jinja2.nodes.Filter(None, "_load_yaml", [], [], None, None)
        return jinja2.nodes.AssignBlock(target, loader, body, lineno=lineno)


def pillar_base():
    with open(os.path.join(REPO, "pillar/build-infra/init.sls")) as fd:
        return yaml.safe_load(fd)


def render(sls, pillar, grains_id="build-test", extra_roots=()):
    """Render build-infra/<sls> to the parsed YAML of the highstate data"""
    loader = jinja2.FileSystemLoader([*extra_roots, REPO])
    env = jinja2.Environment(
        loader=loader, extensions=["jinja2.ext.do", ImportJson, LoadYaml], keep_trailing_newline=True
    )
    env.filters["yaml_encode"] = lambda x: json.dumps(x)
    env.filters["json"] = json.dumps
    env.filters["_load_yaml"] = yaml.safe_load
    salt = {"pillar.get": lambda key, default="": traverse(pillar, key, default)}
    text = env.get_template(f"build-infra/{sls}.sls").render(
        salt=salt, grains={"id": grains_id}
    )
    return yaml.safe_load(text) or {}, text


def states(data, module_func):
    """{state id: argument dict} of the states that use module_func"""
    out = {}
    for sid, body in data.items():
        if not isinstance(body, dict):
            continue
        for func, args in body.items():
            if func == module_func:
                merged = {}
                for item in args or []:
                    if isinstance(item, dict):
                        merged.update(item)
                out[sid] = merged
    return out


def fingerprint(blob):
    digest = hashlib.sha256(base64.b64decode(blob)).digest()
    return base64.b64encode(digest).decode().rstrip("=")


def env_pillar(builderv2, branch=None, remote_ports=True):
    pillar = pillar_base()
    pillar["build-infra"]["build-envs"] = {
        "test": {
            "builderv2": builderv2,
            "logs": "logs",
            "builders-list": {
                "/home/user/builder-r4.3": {
                    "release": 4.3,
                    "config": {
                        "file": "R4.3/qubes-os-r4.3.yml",
                        "repository": {"component": "release-configs"},
                    },
                }
            },
        }
    }
    if branch:
        pillar["build-infra"]["build-envs"]["test"]["builders-list"]["/home/user/builder-r4.3"][
            "config"
        ]["repository"]["branch"] = branch
    if not builderv2:
        del pillar["build-infra"]["build-envs"]["test"]["builderv2"]
    pillar["build-infra"]["remote-hosts"] = {
        "yum.example.org": {"ssh_user": "user", "ssh_host_enc": "ssh-ed25519", "ssh_host_key": "AAAA"},
        "alt.example.org": {
            "ssh_user": "pub",
            "ssh_port": 2222,
            "ssh_host_enc": "ssh-ed25519",
            "ssh_host_key": "AAAA",
        },
    }
    return pillar


def github_key_checks():
    print("# GitHub host key (build-vm, build2-vm, logs-vm)")
    for sls, gid in (("build-vm", "build-test"), ("build2-vm", "build-test"), ("logs-vm", "logs")):
        pillar = env_pillar(builderv2=(sls == "build2-vm"))
        data, _ = render(sls, pillar, gid)
        present = states(data, "ssh_known_hosts.present")["github.com"]
        fp = fingerprint(present["key"])
        check(f"{sls}: pins the current GitHub RSA key", fp == NEW_RSA_SHA256, fp)
        check(f"{sls}: no state pins the revoked key", all(
            fingerprint(a["key"]) != REVOKED_RSA_SHA256
            for a in states(data, "ssh_known_hosts.present").values()
            if a.get("enc") == "ssh-rsa" and a.get("key", "").startswith("AAAAB3")
        ))
    for sls, gid in (("build2-vm", "build-test"), ("logs-vm", "logs")):
        data, _ = render(sls, env_pillar(builderv2=(sls == "build2-vm")), gid)
        absent = states(data, "ssh_known_hosts.absent")
        removes = [a for a in absent.values() if a.get("name") == "github.com"]
        check(f"{sls}: removes the revoked key from known_hosts", len(removes) == 1)
        if removes:
            check(
                f"{sls}: removal runs only when the revoked key is there",
                "AAAAB3NzaC1yc2EAAAABIwAAAQEAq2A7" in removes[0].get("onlyif", ""),
            )
            present = data["github.com"]["ssh_known_hosts.present"]
            req = [r for r in present if isinstance(r, dict) and "require" in r]
            check(f"{sls}: the new key is added after the removal", bool(req) and
                  list(absent)[0] in str(req[0]["require"]))


def pillar_checks():
    print("# pillar/build-infra/init.sls")
    envs = pillar_base()["build-infra"]["build-envs"]
    builders = {(env, path): b for env, e in envs.items() for path, b in e["builders-list"].items()}
    check("every builder of the example has a mapping as its config", all(isinstance(b["config"], dict) for b in builders.values()),
          {k: type(b["config"]).__name__ for k, b in builders.items()})
    check("and a mapping as the config repository", all(isinstance(b["config"].get("repository"), dict) for b in builders.values()
                                                       if isinstance(b["config"], dict)))
    base = {"build-infra": pillar_base()["build-infra"]}
    key = "build-infra:build-envs:fedora1:builders-list:/home/user/builder-r4.2:config:"
    check("the states find the maintainers of the contrib config", traverse(base, key + "repository:maintainers", []) ==
          ["9FA64B92F95E706BF28E2CA6484010B5CDC576E2"])
    check("and its config file", traverse(base, key + "file") == "R4.2/qubes-os-r4.2-host.conf")


def branch_checks():
    print("# release-configs branch (build2-vm)")
    for branch, want in ((None, "main"), ("devel", "devel")):
        data, text = render("build2-vm", env_pillar(True, branch))
        ctx = states(data, "file.managed")["/home/user/builder-r4.3/builder-config.yml"]["context"]
        check(
            f"branch {branch or 'unset'} gives {want}", ctx.get("config_branch") == want, str(ctx.get("config_branch"))
        )


def webhooks_checks():
    print("# webhooks")
    roots = os.path.join(TMP, "fileserver")
    conf = os.path.join(roots, "build-infra/qubes-builderv2-github/webhooks")
    os.makedirs(conf)
    with open(os.path.join(conf, "webhooks.conf"), "w") as fd:
        fd.write(WEBHOOKS_CONF)
    base = env_pillar(True)
    for secret in (None, 's3cr"et\\ \'x\''):
        pillar = env_pillar(True)
        if secret:
            pillar["build-infra"]["webhook_secret"] = secret
        data, _ = render("webhooks-builder", pillar, extra_roots=[roots])
        recurse = states(data, "file.recurse")["/home/user/webhooks"]
        serialized = states(data, "file.serialize").get("/home/user/webhooks/webhooks.conf")
        if secret:
            check("secret set: webhooks.conf is written with the secret", serialized is not None
                  and serialized["dataset"].get("webhook_secret") == secret)
            check("secret set: the services of the builder are kept",
                  serialized is not None and serialized["dataset"].get("services") == ["trigger_build", "process_comment"])
            check("secret set: webhooks.conf is private to the user",
                  serialized is not None and str(serialized.get("mode")) in ("0600", "384", "600"))
            check("secret set: the recursive copy leaves webhooks.conf alone",
                  recurse.get("exclude_pat") == "webhooks.conf")
        else:
            check("no secret: webhooks.conf still comes from the builder repository",
                  serialized is None and "exclude_pat" not in recurse)
    data, _ = render("webhooks-base", base)
    managed = states(data, "file.managed")
    unit = managed.get("/rw/config/webhooks.service")
    check("webhooks.service is kept in a root-owned file", unit is not None and unit.get("user") == "root"
          and "webhooks.service" in unit.get("source", ""))
    with open(os.path.join(REPO, "build-infra/webhooks.rc-local")) as fd:
        rc = fd.read()
    copies = [l for l in rc.splitlines() if l.startswith("cp ") and l.endswith("/etc/systemd/system/webhooks.service")]
    check("rc.local copies the unit from that file", copies == ["cp /rw/config/webhooks.service /etc/systemd/system/webhooks.service"],
          str(copies))
    check("rc.local does not use anything from /home/user", "/home/user" not in rc)


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


def cleanup_checks():
    print("# builder-cleanup")
    script = open(os.path.join(REPO, "build-infra/builder-cleanup")).read()
    home = os.path.join(TMP, "cleanup-home")
    os.makedirs(home)
    path = os.path.join(TMP, "builder-cleanup")
    with open(path, "w") as fd:
        fd.write(script.replace("/home/user", home))
    # a builderv2 host that has not built anything yet: no lock file, no log directory
    for d in ("qubes-builderv2", "builder-r4.3/distfiles/linux-kernel-x", "builder-r4.3/qubes-src/installer-qubes-os/build", "builder-r4.3/iso"):
        os.makedirs(os.path.join(home, d))
    for f in ("builder-r4.3/distfiles/linux-kernel-x/linux.tar", "builder-r4.3/qubes-src/installer-qubes-os/build/keep", "builder-r4.3/iso/x-pre-1.iso"):
        open(os.path.join(home, f), "w").close()
    fakebin = os.path.join(TMP, "fakebin")
    os.makedirs(fakebin)
    for tool in ("sudo", "repomanage"):
        with open(os.path.join(fakebin, tool), "w") as fd:
            fd.write("#!/bin/sh\nexit 0\n")
        os.chmod(os.path.join(fakebin, tool), 0o755)
    env = dict(os.environ, PATH=fakebin + ":" + os.environ["PATH"])
    res = run(["dash", path], env=env)
    check("a host with qubes-builderv2 and without lock or log directory: exit status 0", res.returncode == 0,
          f"status {res.returncode}: {res.stderr.strip()}")
    left = lambda f: os.path.exists(os.path.join(home, f))
    check("builderv2 cleanup ran: kernel tarball removed", not left("builder-r4.3/distfiles/linux-kernel-x/linux.tar"))
    check("builderv2 cleanup ran: pre-release ISO removed", not left("builder-r4.3/iso/x-pre-1.iso"))
    check("builderv1 cleanup did not run", left("builder-r4.3/qubes-src/installer-qubes-os/build/keep"))
    check("the log directory and the lock file exist", left("builder-github-logs") and left("qubes-builderv2/builder.lock"))


def trigger_checks():
    print("# trigger-iso-build.py")
    spec = importlib.util.spec_from_file_location("trigger", os.path.join(REPO, "build-infra/trigger-iso-build.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    builder = os.path.join(TMP, "builder-r4.3")
    os.makedirs(builder)
    lst = os.path.join(TMP, "builders.list")
    with open(lst, "w") as fd:
        fd.write(f"\nr4.2\nr4.3={builder}=builder/builder.yml\n")
    mod.BUILDERS_LIST = type(mod.BUILDERS_LIST)(lst)
    calls = []
    with unittest.mock.patch.object(mod.subprocess, "Popen", lambda cmd, **kw: calls.append(cmd)), \
            unittest.mock.patch.object(mod.sys, "argv", ["trigger-iso-build.py", "4.3"]):
        try:
            mod.main()
            err = None
        except ValueError as exc:
            err = exc
    check("blank and short lines do not stop the script", err is None, repr(err))
    check("the builder of the release is still started", len(calls) == 1 and builder in calls[0], str(calls))


def apply_file_states(data, home, counts):
    """Apply file.managed (contents) and file.append like Salt, count the changes"""
    mapped = lambda p: p.replace("/home/user", home)
    for sid, body in data.items():
        if not isinstance(body, dict):
            continue
        for func, args in body.items():
            a = {}
            for item in args or []:
                if isinstance(item, dict):
                    a.update(item)
            name = mapped(a.get("name", sid))
            if func == "file.managed" and "contents" in a:
                contents = a["contents"]
                if isinstance(contents, list):
                    contents = "\n".join(contents) + "\n"
                os.makedirs(os.path.dirname(name), exist_ok=True)
                old = open(name).read() if os.path.exists(name) else None
                mode = a.get("mode", 0o644)
                mode = mode if isinstance(mode, int) else int(mode, 8)
                if old != contents:
                    open(name, "w").write(contents)
                    counts.append(name)
                if os.stat(name).st_mode & 0o777 != mode:
                    os.chmod(name, mode)
                    counts.append(name + " mode")
            elif func == "file.append":
                onlyif = a.get("onlyif")
                if onlyif and subprocess.run(mapped(onlyif), shell=True).returncode != 0:
                    continue
                text = a["text"]
                os.makedirs(os.path.dirname(name), exist_ok=True)
                old = open(name).read() if os.path.exists(name) else ""
                if text not in old:
                    open(name, "a").write(text + "\n")
                    counts.append(name)


def ssh_checks():
    print("# ~/.ssh/config of the build qubes")
    for sls, builderv2 in (("build-vm", False), ("build2-vm", True)):
        pillar = env_pillar(builderv2)
        main, _ = render(sls, pillar)
        proxy, _ = render("build-vm-ssh-proxy", pillar)
        home = os.path.join(TMP, "ssh-home-" + sls)
        os.makedirs(home)
        runs = []
        for _ in range(2):
            counts = []
            apply_file_states({k: v for k, v in main.items() if k == "/home/user/.ssh/config"}, home, counts)
            apply_file_states(proxy, home, counts)
            runs.append(counts)
        check(f"{sls}: the second run changes no file of the ssh setup", not runs[1], str(runs[1]))
        config = os.path.join(home, ".ssh/config")
        check(f"{sls}: the config is private to the user", os.stat(config).st_mode & 0o777 == 0o600,
              oct(os.stat(config).st_mode & 0o777))
        res = run(["ssh", "-G", "-F", config, "alt.example.org"], env=dict(os.environ, HOME=home))
        got = dict(l.split(" ", 1) for l in res.stdout.splitlines() if " " in l)
        check(f"{sls}: ssh sees the proxy command for a remote host",
              "local.ConnectSSH+%h+%p" in got.get("proxycommand", ""), got.get("proxycommand", res.stderr))
        check(f"{sls}: ssh uses the user and port of the host", got.get("user") == "pub" and got.get("port") == "2222",
              f"user={got.get('user')} port={got.get('port')}")


def autoaccept_checks():
    print("# QUBES_GPG_AUTOACCEPT in keys-vm.sls")
    pillar = env_pillar(True)
    data, _ = render("keys-vm", pillar, "keys-test")
    for name, skel in (("with .bash_profile", True), ("without .bash_profile", False)):
        home = os.path.join(TMP, "keys-" + name.replace(" ", "-"))
        os.makedirs(home)
        open(os.path.join(home, ".profile"), "w").write("# profile\n")
        if skel:
            open(os.path.join(home, ".bash_profile"), "w").write("[ -f ~/.bashrc ] && . ~/.bashrc\n")
        apply_file_states(data, home, [])
        env = {"HOME": home, "PATH": os.environ["PATH"]}
        res = run(["bash", "-l", "-c", 'echo "${QUBES_GPG_AUTOACCEPT:-unset}"'], env=env)
        check(f"login shell {name}: QUBES_GPG_AUTOACCEPT is set", res.stdout.strip() == "31536000", res.stdout.strip())
        if not skel:
            check("no .bash_profile is created, it would hide .profile",
                  not os.path.exists(os.path.join(home, ".bash_profile")))
    data, _ = render("keys-vm", env_pillar(False), "keys-test")
    check("a builderv1 keys qube gets no automatic acceptance", "/home/user/.profile" not in data)


def yaml_checks():
    print("# the states still render")
    for sls, gid, v2 in (("build-vm", "build-test", False), ("build2-vm", "build-test", True), ("logs-vm", "logs", True),
                        ("keys-vm", "keys-test", True), ("build-vm-ssh-proxy", "build-test", True)):
        try:
            render(sls, env_pillar(v2), gid)
            check(f"{sls}.sls renders to YAML", True)
        except Exception as exc:  # pylint: disable=broad-except
            check(f"{sls}.sls renders to YAML", False, repr(exc))


def main():
    try:
        yaml_checks()
        github_key_checks()
        pillar_checks()
        branch_checks()
        webhooks_checks()
        cleanup_checks()
        trigger_checks()
        ssh_checks()
        autoaccept_checks()
    finally:
        shutil.rmtree(TMP, ignore_errors=True)
    print("%d check(s) failed" % len(FAILED) if FAILED else "all checks passed")
    sys.exit(1 if FAILED else 0)


if __name__ == "__main__":
    main()
