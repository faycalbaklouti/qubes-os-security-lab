#!/usr/bin/env python3
import os
import subprocess
import jinja2
import yaml

LANE = "/srv/qubes-lab/runs/completion-20261212/C2-review-carbon"
REPO = "/srv/qubes-lab/repos/qubes-mgmt-salt-dom0-virtual-machines"


def git_show(ref, path):
    return subprocess.check_output(["git", "-C", REPO, "show", f"{ref}:{path}"], text=True)


def render_pillar(template_str, shadow_field, username="user"):
    def cmd_run(cmd):
        assert cmd == f"getent shadow {username}"
        return f"{username}:{shadow_field}:19700:0:99999:7:::"

    salt = {
        "group.info": lambda grp: {"members": [username]},
        "cmd.run": cmd_run,
    }
    env = jinja2.Environment()
    rendered = env.from_string(template_str).render(salt=salt)
    data = yaml.safe_load(rendered)
    return rendered, data


def render_vm_sls(template_str, pillar_dict):
    def pillar_get(key, default=None):
        cur = pillar_dict
        for part in key.split(":"):
            if not isinstance(cur, dict) or part not in cur:
                return default
            cur = cur[part]
        return cur

    salt = {"pillar.get": pillar_get}
    env = jinja2.Environment()
    rendered = env.from_string(template_str).render(salt=salt)
    return yaml.safe_load(rendered)


def main():
    cases = [
        ("yescrypt_normal", "$y$j9T$F5aB1.2/x$9Q8wE7rT6yU5iO4pA3sD2fG1hJ0kL"),
        ("sha512_normal", "$6$rounds=656000$saltsalt$hashhashhash"),
        ("locked_double_bang", "!!"),
        ("locked_single_bang", "!"),
        ("locked_existing_hash", "!$y$j9T$F5aB1.2/x$9Q8wE7rT6yU5iO4pA3sD2fG1hJ0kL"),
        ("disabled_star", "*"),
        ("empty_password", ""),
    ]

    for target, vm_key, vm_sls_path in [
        ("pillar/qvm/sys-gui-gpu.sls", "sys-gui-gpu-vm", "qvm/sys-gui-gpu-vm.sls"),
        ("pillar/qvm/sys-gui-vnc.sls", "sys-gui-vnc-vm", "qvm/sys-gui-vnc-vm.sls"),
    ]:
        print(f"=== Testing {target} -> {vm_sls_path} ===")
        base_tpl = git_show("refs/c2/base-101", target)
        pr_tpl = git_show("refs/c2/pr-101", target)
        vm_sls = git_show("refs/c2/pr-101", vm_sls_path)

        for name, shadow_val in cases:
            # Base behavior
            try:
                _, base_data = render_pillar(base_tpl, shadow_val)
                base_res = repr(base_data["qvm"][vm_key]["password-hash"])
            except Exception as e:
                base_res = f"CRASH({type(e).__name__})"

            # PR 101 behavior
            rendered_yaml, pr_data = render_pillar(pr_tpl, shadow_val)
            pr_val = pr_data["qvm"][vm_key]["password-hash"]
            expected = "!" if shadow_val == "" else shadow_val
            assert isinstance(pr_val, str) and pr_val == expected, f"Mismatch on {name}: {pr_val!r} != {expected!r}"

            # Render downstream vm.sls and syntax-check generated rc.local shell snippet
            vm_state = render_vm_sls(vm_sls, pr_data)
            rc_local_text = vm_state["/rw/config/rc.local"]["file.append"][0]["text"]
            subprocess.run(["sh", "-n", "-c", rc_local_text], check=True)
            # Execute mocked sudo usermod to verify exact argv[3] received by usermod -p
            r = subprocess.run(
                ["sh", "-c", 'sudo() { printf "%s" "$3"; }; ' + rc_local_text],
                capture_output=True, text=True, check=True,
            )
            assert r.stdout == expected, f"usermod -p got {r.stdout!r}, expected {expected!r}"
            print(f"  [{name:22s}] base={base_res:45s} -> pr={pr_val!r} (rc.local usermod -p verified)")

    print("ALL_PR101_TESTS_PASSED")


if __name__ == "__main__":
    main()
