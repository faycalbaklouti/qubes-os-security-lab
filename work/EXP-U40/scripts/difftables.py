import json
import os
import re
import sys

INV = "/srv/lanes/EXP-U40/tmp/inv"
ORDER = ["fedora-44-xfce", "debian-13-xfce", "debian-13", "debian-13-minimal", "fedora-44-gnome",
         "fedora-44-minimal", "debian-12-xfce"]


def rd(tag, tpl, f):
    p = f"{INV}/{tag}/{tpl}/u40inv/{f}"
    return open(p, encoding="utf-8", errors="replace").read() if os.path.exists(p) else None


def pkgs(tag, tpl):
    t = rd(tag, tpl, "packages-all.txt") or ""
    return dict(l.split(" ", 1) for l in t.splitlines() if " " in l)


def kv(text, key):
    m = re.search(rf"^{re.escape(key)}=(.*)$", text or "", re.M)
    return m.group(1).strip() if m else ""


def headline(tag, tpl):
    p = pkgs(tag, tpl)
    meta = rd(tag, tpl, "meta.txt") or ""
    lsm = rd(tag, tpl, "lsm.txt") or ""
    fw = rd(tag, tpl, "firewall-backend.txt") or ""
    priv = rd(tag, tpl, "privileges.txt") or ""
    fp = rd(tag, tpl, "flatpak-gs.txt") or ""
    repos = rd(tag, tpl, "repos.txt") or ""
    setuid = (rd(tag, tpl, "setuid.txt") or "").splitlines()
    listen = [l for l in (rd(tag, tpl, "listening.txt") or "").splitlines() if l.strip()]
    sysctl = rd(tag, tpl, "sysctl.txt") or ""
    if kv(lsm, "lsm").find("selinux") >= 0:
        lsm_s = "SELinux " + ("enforcing" if "Enforcing" in lsm else "not enforcing")
    elif "apparmor" in kv(lsm, "lsm"):
        m = re.search(r"aa: (\d+) profiles are in enforce mode", lsm)
        lsm_s = f"AppArmor, {m.group(1) if m else '0'} enforcing profiles" if m else "AppArmor, no profiles loaded"
    else:
        lsm_s = kv(lsm, "lsm") or "?"
    agent = p.get("qubes-core-agent", "-")
    nft = re.sub(r"nftables v([0-9.]+).*", r"\1", kv(fw, "nft"))
    ipt = "yes" if kv(fw, "iptables_path") not in ("", "NONE") else "no"
    resolved = "enabled" if "systemd-resolved enabled=enabled" in fw else "absent/disabled"
    nopasswd = "yes" if re.search(r"NOPASSWD", priv) else "no"
    polkit_all = "yes" if "=== /etc/polkit-1/rules.d/00-qubes-allow-all.rules" in priv else "no"
    flatpak = "yes" if "flatpak=Flatpak" in fp else "no"
    gs = "yes" if "gnome_software=GNOME Software" in fp or re.search(r"gnome_software=\S+ \d", fp) else "no"
    sectest = "on" if re.search(r"^deb .*securitytesting", repos, re.M) or re.search(
        r"\[qubes-vm-r4.3-security-testing\][^\[]*enabled ?= ?1", repos) else "off"
    third = sorted(set(re.findall(r"=== /etc/yum.repos.d/(rpmfusion[^ ]*|google-chrome[^ ]*)\.repo", repos)))
    return {
        "os": kv(meta, "pretty"), "agent": agent, "lsm": lsm_s, "nft": nft, "iptables": ipt,
        "resolved": resolved, "sudo NOPASSWD": nopasswd, "polkit allow-all": polkit_all,
        "flatpak": flatpak, "gnome-software": gs, "Qubes security-testing repo": sectest,
        "setuid/setgid files": str(len(setuid)), "listening sockets": str(len(listen)),
        "ptrace_scope": kv(sysctl, "kernel.yama.ptrace_scope"), "suid_dumpable": kv(sysctl, "fs.suid_dumpable"),
        "third-party repo files": ", ".join(third) or "-",
    }


def mime(tag, tpl):
    p = f"{INV}/{tag}/{tpl}.mime.tsv"
    if not os.path.exists(p):
        return {}
    out = {}
    for l in open(p, encoding="utf-8", errors="replace"):
        parts = l.rstrip("\n").split("\t")
        if len(parts) == 5 and parts[0] != "file":
            out[parts[0]] = (parts[1], parts[2], parts[4])
    return out


def uni(tag, tpl):
    p = f"{INV}/{tag}/{tpl}.uni.json"
    if not os.path.exists(p) or os.path.getsize(p) == 0:
        return None
    try:
        return json.load(open(p))
    except json.JSONDecodeError:
        return None


def table(rows, header):
    out = ["| " + " | ".join(header) + " |", "|" + "---|" * len(header)]
    out += ["| " + " | ".join(r) + " |" for r in rows]
    return "\n".join(out)


def main(tag):
    tpls = [t for t in ORDER if os.path.isdir(f"{INV}/{tag}/{t}")]
    hs = {t: headline(tag, t) for t in tpls}
    keys = list(next(iter(hs.values())).keys()) if hs else []
    print(f"## Headline ({tag})\n")
    print(table([[k] + [hs[t][k] for t in tpls] for k in keys], ["property"] + tpls))
    print(f"\n## MIME handlers ({tag}; GIO default, used by exo-open and gio open)\n")
    ms = {t: mime(tag, t) for t in tpls}
    files = sorted(set().union(*[set(m) for m in ms.values()])) if ms else []
    print(table([[f] + [ms[t].get(f, ("", "-", ""))[1] for t in tpls] for f in files], ["file"] + tpls))
    print(f"\n## Qubes packages installed ({tag})\n")
    qp = {}
    for t in tpls:
        qp[t] = sorted(n for n in pkgs(tag, t) if re.match(r"^(qubes|python3-qubes|libqubes|qubesdb|libvchan)", n)
                       and not n.endswith("-dbgsym"))
    allq = sorted(set().union(*qp.values())) if qp else []
    print(table([[n] + [("yes" if n in qp[t] else "-") for t in tpls] for n in allq], ["package"] + tpls))
    print(f"\n## libqubes-pure file name allow-list ({tag})\n")
    rows = []
    for t in tpls:
        u = uni(tag, t)
        if u:
            rows.append([t, u["pkg"], str(u["count"]), u["set_sha256"][:16],
                         ", ".join(f"{k}={'ok' if v == 0 else 'reject'}" for k, v in u["names"].items()
                                   if k in ("hangul_filler", "garay_letter_u16", "kirat_rai_u16", "rlo", "zwj"))])
    print(table(rows, ["template", "package", "code points", "set sha256", "probes"]))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "fresh")
