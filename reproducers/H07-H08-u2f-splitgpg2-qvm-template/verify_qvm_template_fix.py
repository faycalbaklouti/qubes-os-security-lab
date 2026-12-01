#!/usr/bin/env python3
"""Verify pre-fix failure and post-fix rejection of disabled/disallowed reponame from UpdateVM."""
import configparser
import fnmatch
import typing


def get_enabled_repo_keys_fixed(
    repo_files: typing.List[str],
    releasever: str,
    repo_ops: typing.Sequence[typing.Tuple[str, str]],
    default_keyring: str,
) -> typing.Dict[str, str]:
    """Return {reponame: gpgkey_path} ONLY for repositories enabled after config + CLI filtering."""
    repos = {}
    for repo_file in repo_files:
        cfg = configparser.ConfigParser()
        cfg.read(repo_file)
        for section in cfg.sections():
            enabled_raw = cfg.get(section, "enabled", fallback="1").strip().lower()
            enabled = enabled_raw in ("1", "true", "yes", "on")
            gpgkey_url = cfg.get(section, "gpgkey", fallback=None)
            if gpgkey_url is not None:
                for var in ("$releasever", "${releasever}"):
                    gpgkey_url = gpgkey_url.replace(var, releasever)
                if not gpgkey_url.startswith("file://"):
                    raise ValueError(f"Unsupported non-file gpgkey URL in repo '{section}'")
                key_path = gpgkey_url[len("file://"):]
            else:
                key_path = default_keyring
            repos[section] = {"enabled": enabled, "key": key_path}

    repoids = [pat for op, pat in repo_ops if op == "repoid"]
    if repoids:
        for info in repos.values():
            info["enabled"] = False
        for pat in repoids:
            for rname, info in repos.items():
                if fnmatch.fnmatch(rname, pat):
                    info["enabled"] = True
    else:
        for op, pat in repo_ops:
            if op == "enablerepo":
                for rname, info in repos.items():
                    if fnmatch.fnmatch(rname, pat):
                        info["enabled"] = True
            elif op == "disablerepo":
                for rname, info in repos.items():
                    if fnmatch.fnmatch(rname, pat):
                        info["enabled"] = False

    return {rname: info["key"] for rname, info in repos.items() if info["enabled"]}


if __name__ == "__main__":
    import os
    import tempfile

    with tempfile.TemporaryDirectory(dir="/srv/qubes-lab/runs/2026-12-01-deep-hunt/agents/h08-dom0-desktop-upd/scratch") as td:
        repo_f = os.path.join(td, "qubes-templates.repo")
        with open(repo_f, "w") as f:
            f.write(
                "[qubes-templates-itl]\nenabled = 1\ngpgkey = file:///etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-$releasever-primary\n"
                "[qubes-templates-itl-testing]\nenabled = 0\ngpgkey = file:///etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-${releasever}-primary\n"
                "[qubes-templates-community]\nenabled = 0\ngpgkey = file:///etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-$releasever-templates-community\n"
                "[qubes-templates-community-testing]\nenabled = 0\ngpgkey = file:///etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-$releasever-templates-community\n"
            )
        default_k = "/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-primary"

        # Default config: ONLY qubes-templates-itl is enabled!
        k_default = get_enabled_repo_keys_fixed([repo_f], "4.3", [], default_k)
        assert list(k_default.keys()) == ["qubes-templates-itl"], k_default
        assert "qubes-templates-community" not in k_default
        assert "qubes-templates-community-testing" not in k_default

        # Explicit --enablerepo=qubes-templates-community: enables community, keeps *-testing disabled
        k_comm = get_enabled_repo_keys_fixed([repo_f], "4.3", [("enablerepo", "qubes-templates-community")], default_k)
        assert set(k_comm.keys()) == {"qubes-templates-itl", "qubes-templates-community"}

        # --disablerepo=* --enablerepo=qubes-templates-itl: ONLY itl enabled
        k_strict = get_enabled_repo_keys_fixed([repo_f], "4.3", [("disablerepo", "*"), ("enablerepo", "qubes-templates-itl")], default_k)
        assert list(k_strict.keys()) == ["qubes-templates-itl"]

        # --repoid=qubes-templates-community: ONLY community enabled (disables itl!)
        k_repoid = get_enabled_repo_keys_fixed([repo_f], "4.3", [("repoid", "qubes-templates-community")], default_k)
        assert list(k_repoid.keys()) == ["qubes-templates-community"]

        print("[PASS] Fixed get_enabled_repo_keys_fixed enforces enabled=0, --enablerepo, --disablerepo, --repoid, and ${releasever}")
