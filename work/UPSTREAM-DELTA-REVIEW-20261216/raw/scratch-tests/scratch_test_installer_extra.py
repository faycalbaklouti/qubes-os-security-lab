# Scratch tests for the UPSTREAM-DELTA-REVIEW-20261216 lane. Not for upstream.
#
# They run the cases that our proofs for QubesOS/qubes-builderv2#273 and
# qubes-issues#11391 showed, against the merged main (a2cc57b, #275), through
# the same harness as upstream's tests/test_installer.py (run_installer), with
# three differences: the kickstart is a parameter, a third key stands for the
# Fedora key, and the container client is podman.

import logging
import os
import shutil
import subprocess
from pathlib import Path

import pytest

from qubesbuilder.common import PROJECT_PATH
from qubesbuilder.executors import ExecutorError
from qubesbuilder.executors.container import ContainerExecutor

TEMPLATE = "qubes-template-titi"
TEMPLATE_RPM = f"{TEMPLATE}-4.3.0-1.noarch.rpm"
IMAGE = "qubes-builder-fedora-root:latest"

# Same repository names as qubes-qubes-release release4.3 conf/qubes-kickstart.cfg
# (fedora, fedora-updates, installer, qubes-host), the Fedora repos pointing at
# an empty local repository and carrying the "fedora" test key, as the real
# kickstart carries RPM-GPG-KEY-fedora-41-primary.
KS_R43_NAMES = """
repo --name=fedora --gpgkey=file:///tmp/qubes-installer/qubes-release/RPM-GPG-KEY-fedora-test --baseurl=file:///builder/fedora-repo/ --ignoregroups=true
repo --name=fedora-updates --gpgkey=file:///tmp/qubes-installer/qubes-release/RPM-GPG-KEY-fedora-test --baseurl=file:///builder/fedora-repo/ --ignoregroups=true
repo --name=installer --baseurl=file:///tmp/qubes-installer/yum/installer/
repo --name=qubes-host --baseurl=file:///tmp/qubes-installer/yum/qubes-host/
repo --name=qubes-templates --gpgkey=file:///tmp/qubes-installer/qubes-release/RPM-GPG-KEY-qubes-templates-titi --baseurl=file:///builder/templates-repo/ --ignoregroups=true

%packages
qubes-template-titi
%end
"""

# A kickstart that names its Fedora updates repository "updates" instead of
# "fedora-updates" (the remark kept in our tracker for #273 and #275).
KS_UPDATES_NAME = KS_R43_NAMES.replace(
    "repo --name=fedora-updates", "repo --name=updates"
)

# A kickstart with the real Qubes 4.3 release key for the templates repository,
# as conf/iso-online.ks has for qubes-r4.3-templates-itl.
KS_REAL = """
repo --name=fedora --gpgkey=file:///tmp/qubes-installer/qubes-release/RPM-GPG-KEY-fedora-test --baseurl=file:///builder/fedora-repo/ --ignoregroups=true
repo --name=fedora-updates --gpgkey=file:///tmp/qubes-installer/qubes-release/RPM-GPG-KEY-fedora-test --baseurl=file:///builder/fedora-repo/ --ignoregroups=true
repo --name=installer --baseurl=file:///tmp/qubes-installer/yum/installer/
repo --name=qubes-host --baseurl=file:///tmp/qubes-installer/yum/qubes-host/
repo --name=qubes-r4.3-templates-itl --gpgkey=file:///tmp/qubes-installer/qubes-release/RPM-GPG-KEY-qubes-4.3-primary --baseurl=file:///builder/templates-repo/ --ignoregroups=true

%packages
{template}
%end
"""

COMPS = """<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE comps PUBLIC "-//Red Hat, Inc.//DTD Comps info//EN" "comps.dtd">
<comps>
</comps>
"""

SPEC = """
Name: {name}
Version: 4.3.0
Release: 1
Summary: Titi template
License: GPLv2
BuildArch: noarch
%description
Titi template
%files
"""

TARGETS = {
    "init-cache": [
        "iso-parse-kickstart",
        "iso-templates-cache",
        "iso-templates-verify",
    ],
    "prep": [
        "iso-prepare",
        "iso-parse-kickstart",
        "iso-templates-verify",
        "iso-packages-anaconda",
    ],
}

REAL_TEMPLATE_RPM = os.environ.get("REAL_TEMPLATE_RPM")
REAL_KEY = os.environ.get("REAL_TEMPLATE_KEY")


@pytest.fixture(scope="module")
def rpms(tmp_path_factory):
    """
    Keys: titi (templates repo key), fedora (the excluded Fedora key),
    toto (unknown). RPMs: qubes-template-titi unsigned, signed by each key,
    signed by titi then tampered; package titi signed by fedora.
    """
    if not (shutil.which("rpmbuild") and shutil.which("rpmsign")):
        pytest.skip("rpmbuild and rpmsign are required")
    tmp = tmp_path_factory.mktemp("rpms")
    gnupg = tmp / "gnupg"
    gnupg.mkdir(mode=0o700)
    env = {**os.environ, "HOME": str(tmp), "GNUPGHOME": str(gnupg)}
    for key in ("titi", "fedora", "toto"):
        subprocess.run(
            ["gpg", "--batch", "--passphrase", "", "--quick-gen-key"]
            + [key, "ed25519", "sign", "never"],
            check=True,
            capture_output=True,
            env=env,
        )
    keys = {}
    for key, filename in (
        ("titi", "RPM-GPG-KEY-qubes-templates-titi"),
        ("fedora", "RPM-GPG-KEY-fedora-test"),
    ):
        with open(tmp / filename, "w") as f:
            subprocess.run(
                ["gpg", "--armor", "--export", key],
                check=True,
                stdout=f,
                env=env,
            )
        keys[key] = tmp / filename
    for name in (TEMPLATE, "titi"):
        spec = tmp / f"{name}.spec"
        spec.write_text(SPEC.format(name=name))
        subprocess.run(
            ["rpmbuild", "-bb", "-D", f"_topdir {tmp}/rpmbuild", spec],
            check=True,
            capture_output=True,
            env=env,
        )
    result = {"keys": keys}
    variants = {
        "unsigned": (TEMPLATE_RPM, None),
        "titi": (TEMPLATE_RPM, "titi"),
        "toto": (TEMPLATE_RPM, "toto"),
        "fedora": (TEMPLATE_RPM, "fedora"),
        "tampered": (TEMPLATE_RPM, "titi"),
        "not-template-fedora": ("titi-4.3.0-1.noarch.rpm", "fedora"),
    }
    for variant, (filename, signer) in variants.items():
        (tmp / variant).mkdir()
        rpm = tmp / variant / filename
        shutil.copy(tmp / "rpmbuild/RPMS/noarch" / filename, rpm)
        if signer:
            subprocess.run(
                ["rpmsign", "--addsign", "-D", f"_gpg_name {signer}"]
                + ["-D", f"_gpg_path {gnupg}", rpm],
                check=True,
                capture_output=True,
                env=env,
            )
        if variant == "tampered":
            # Flip the last payload byte after signing
            data = bytearray(rpm.read_bytes())
            data[-1] ^= 0xFF
            rpm.write_bytes(bytes(data))
        result[variant] = rpm
    if REAL_TEMPLATE_RPM and REAL_KEY:
        result["real"] = Path(REAL_TEMPLATE_RPM)
        result["real-key"] = Path(REAL_KEY)
    return result


def run_installer(tmp_path, rpms, stage, kickstart, cache=None, repo=None):
    """
    Run installer stage Makefile targets as the installer plugin does
    (same as upstream's tests/test_installer.py, kickstart as a parameter)
    """
    executor = ContainerExecutor("docker", IMAGE, user="root", group="root")

    release = tmp_path / "qubes-release"
    (release / "comps").mkdir(parents=True)
    (release / "comps/comps-dom0.xml").write_text(COMPS)
    (release / "version").write_text("4.3\n")
    # Placeholder copied by iso-prepare and never imported
    shutil.copy(rpms["keys"]["fedora"], release / "RPM-GPG-KEY-fedora-41-primary")
    for key in rpms["keys"].values():
        shutil.copy(key, release)
    if "real-key" in rpms:
        shutil.copy(rpms["real-key"], release / "RPM-GPG-KEY-qubes-4.3-primary")

    ks = tmp_path / "titi.ks"
    ks.write_text(kickstart)

    templates = tmp_path / "templates"
    templates_repo = tmp_path / "templates-repo"
    fedora_repo = tmp_path / "fedora-repo"
    templates.mkdir()
    templates_repo.mkdir()
    fedora_repo.mkdir()
    if cache:
        shutil.copy(rpms[cache], templates)
    if repo:
        shutil.copy(rpms[repo], templates_repo)

    out = tmp_path / "out"
    out.mkdir()

    template_packages = TEMPLATE
    if repo == "real" or cache == "real":
        template_packages = rpms["real"].name.rsplit("-4.3.0-", 1)[0]

    environment = {
        "DIST": "fc41",
        "INSTALLER_KICKSTART": f"{executor.get_builder_dir()}/titi.ks",
        "TEMPLATE_PACKAGES": template_packages,
    }
    copy_in = [
        (
            PROJECT_PATH / "qubesbuilder/plugins/installer",
            executor.get_plugins_dir(),
        ),
        (release, executor.get_sources_dir()),
        (ks, executor.get_builder_dir()),
        (templates, executor.get_repository_dir()),
        (templates_repo, executor.get_builder_dir()),
        (fedora_repo, executor.get_builder_dir()),
    ]
    if stage == "init-cache":
        copy_out = [(executor.get_repository_dir() / "templates", out)]
    else:
        copy_out = [(executor.get_plugins_dir() / "installer/work", out)]
    cmd = [
        f"createrepo_c -q {executor.get_builder_dir()}/templates-repo",
        f"createrepo_c -q {executor.get_builder_dir()}/fedora-repo",
        f"sudo --preserve-env={','.join(environment)} make -C "
        f"{executor.get_plugins_dir()}/installer {' '.join(TARGETS[stage])}",
    ]
    executor.run(cmd, copy_in, copy_out, environment=environment)
    return out


# Our case: a tampered payload (signed by the right key, then modified)
@pytest.mark.parametrize("stage,where", [("init-cache", "repo"), ("prep", "cache")])
def test_tampered_template_rejected(tmp_path, rpms, stage, where, caplog):
    caplog.set_level(logging.DEBUG, logger="executor")
    kwargs = {where: "tampered"}
    with pytest.raises(ExecutorError):
        run_installer(tmp_path, rpms, stage, KS_R43_NAMES, **kwargs)
    assert "Invalid signature for" in caplog.text
    assert "NOT OK" in caplog.text


# Our case: a template signed with the kickstart's Fedora key (fedora and
# fedora-updates sections, as in the R4.3 kickstart). The first version of our
# patch accepted this; #275 must leave those keys out.
@pytest.mark.parametrize("stage,where", [("init-cache", "repo"), ("prep", "cache")])
def test_fedora_key_signed_template_rejected(tmp_path, rpms, stage, where, caplog):
    caplog.set_level(logging.DEBUG, logger="executor")
    kwargs = {where: "fedora"}
    with pytest.raises(ExecutorError):
        run_installer(tmp_path, rpms, stage, KS_R43_NAMES, **kwargs)
    assert "Invalid signature for" in caplog.text
    assert "SIGNATURES NOT OK" in caplog.text


# Our case: a Fedora-key-signed RPM that is not a template, put in the cache
# under the template file name. Rejected on the key and on the package name.
def test_fedora_key_signed_not_template_rejected(tmp_path, rpms, caplog):
    caplog.set_level(logging.DEBUG, logger="executor")
    with pytest.raises(ExecutorError):
        run_installer(tmp_path, rpms, "prep", KS_R43_NAMES, cache="not-template-fedora")
    assert "Invalid signature for" in caplog.text


# Tracker remark: a kickstart that names its Fedora updates repository
# "updates" is not excluded, so a template signed with that key passes.
# (Not the R4.3 kickstart; and no Fedora-signed package is named qubes-template-*.)
def test_updates_name_fedora_key_accepted(tmp_path, rpms, caplog):
    caplog.set_level(logging.DEBUG, logger="executor")
    out = run_installer(tmp_path, rpms, "init-cache", KS_UPDATES_NAME, repo="fedora")
    assert (out / "templates" / TEMPLATE_RPM).exists()
    assert f"{TEMPLATE_RPM}: digests signatures OK" in caplog.text


# Sanity: the right key still passes on both paths with the R4.3 repo names
def test_titi_signed_accepted_r43_names(tmp_path, rpms, caplog):
    caplog.set_level(logging.DEBUG, logger="executor")
    out = run_installer(tmp_path, rpms, "init-cache", KS_R43_NAMES, repo="titi")
    assert (out / "templates" / TEMPLATE_RPM).exists()
    assert f"{TEMPLATE_RPM}: digests signatures OK" in caplog.text


# Our case: a real signed Qubes 4.3 template, with the real release key
@pytest.mark.skipif(not (REAL_TEMPLATE_RPM and REAL_KEY), reason="REAL_TEMPLATE_RPM/REAL_TEMPLATE_KEY not set")
def test_real_signed_template_accepted(tmp_path, rpms, caplog):
    caplog.set_level(logging.DEBUG, logger="executor")
    out = run_installer(tmp_path, rpms, "init-cache", KS_REAL.format(template=rpms["real"].name.rsplit("-4.3.0-", 1)[0]), repo="real")
    assert (out / "templates" / rpms["real"].name).exists()
    assert f"{rpms['real'].name}: digests signatures OK" in caplog.text
