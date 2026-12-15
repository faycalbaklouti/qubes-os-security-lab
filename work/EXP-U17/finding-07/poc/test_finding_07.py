import re
import jinja2
import yaml

REPO = "/srv/qubes-lab/runs/completion-20261212/EXP-U17/src/qubes-mgmt-salt-dom0-virtual-machines"

def _render_sls(rel_path, members):
    groupmems_out = "".join(f"{m}  " for m in members).rstrip() + (" " if members else "")
    def cmd_shell(cmd):
        if "groupmems" in cmd:
            return groupmems_out
        if "default-template" in cmd:
            return "fedora-44-xfce"
        return ""
    def group_info(name):
        assert name == "qubes"
        return {"members": list(members)}
    def pillar_get(key, default=None):
        return default

    loader = jinja2.FileSystemLoader(REPO)
    env = jinja2.Environment(loader=loader, extensions=["jinja2.ext.do"])
    env.globals["salt"] = {"cmd.shell": cmd_shell, "group.info": group_info, "pillar.get": pillar_get}
    with open(f"{REPO}/{rel_path}") as f:
        raw = f.read()
    raw = re.sub(r"\{%[-]?\s*load_yaml\s+as\s+defaults\s*[-]?%\}.*?\{%[-]?\s*endload\s*[-]?%\}", "{% set defaults = {} %}", raw, flags=re.S)
    raw = re.sub(r"\{%[-]?\s*from\s+\"qvm/template\.jinja\"\s+import\s+load\s*[-]?%\}", "{% macro load(d) %}{% endmacro %}", raw)
    tpl = env.from_string(raw)
    rendered = tpl.render()
    return yaml.safe_load(rendered)

def test_multi_user_qubes_group_selects_single_valid_runas_username():
    for sls in ("qvm/default-dispvm.sls", "qvm/whonix-workstation-dvm.sls"):
        doc = _render_sls(sls, ["user", "admin2"])
        cmd_states = [v for k, v in doc.items() if isinstance(v, dict) and "cmd.run" in v]
        assert len(cmd_states) == 1
        runas = dict(pair for item in cmd_states[0]["cmd.run"] for pair in item.items())["runas"]
        assert runas == "user", f"{sls} produced invalid multi-user runas={runas!r}"

def test_empty_qubes_group_omits_root_runas_none_appmenus_call():
    for sls in ("qvm/default-dispvm.sls", "qvm/whonix-workstation-dvm.sls"):
        doc = _render_sls(sls, [])
        cmd_states = [v for k, v in doc.items() if isinstance(v, dict) and "cmd.run" in v]
        assert cmd_states == [], f"{sls} emitted cmd.run with runas=None when qubes group is empty: {cmd_states}"
