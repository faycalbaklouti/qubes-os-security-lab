#!/usr/bin/python3
import pathlib
import subprocess
import sys
import time

D = pathlib.Path("/root/completion-20261212/EXP-U40/flatpak")
D.mkdir(parents=True, exist_ok=True)
ART = pathlib.Path("/root/completion-20261212/EXP-U40/artifacts")
LOG = None


def log(*a):
    print(" ".join(str(x) for x in a), file=LOG, flush=True)


def sh(cmd, timeout=1800):
    r = subprocess.run(cmd, shell=True, text=True, capture_output=True, timeout=timeout)
    log("+", cmd, f"rc={r.returncode}\n" + r.stdout.rstrip()[-5000:]
        + (("\nSTDERR: " + r.stderr.strip()[-1500:]) if r.stderr.strip() else ""))
    return r


def vm(name, cmd, user="root", timeout=1800, inp=None, binary=False):
    r = subprocess.run(["qvm-run", "--no-gui", "-p", "-u", user, name, cmd], capture_output=True,
                       timeout=timeout, input=inp, text=not binary)
    out = r.stdout if not binary else r.stdout.decode(errors="replace")
    err = r.stderr if not binary else r.stderr.decode(errors="replace")
    log(f"+ [{name}/{user}] {cmd[:400]} rc={r.returncode}\n{out.rstrip()[-6000:]}"
        + (f"\nSTDERR: {err.strip()[-1500:]}" if err.strip() else ""))
    return r


def wait_up(name, limit=1500):
    t0 = time.time()
    while time.time() - t0 < limit:
        sh(f"qvm-start --skip-if-running {name}", timeout=limit)
        if subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", name, "true"],
                          capture_output=True, timeout=300).returncode == 0:
            log(f"{name} up after {time.time() - t0:.0f}s")
            return True
        time.sleep(10)
    return False


def dom0_appmenus(clone, label):
    base = f"/var/lib/qubes/vm-templates/{clone}"
    sh(f"echo '### dom0 appmenus {label}'; ls -la {base}/apps.templates/ {base}/apps.tempicons/ 2>&1 | grep -i -E 'u40|total'; "
       f"for f in {base}/apps.templates/*u40*.desktop; do echo \"== $f\"; cat \"$f\"; done; "
       f"file {base}/apps.tempicons/*u40* 2>&1; "
       f"qvm-appmenus --get-available --i-understand-format-is-unstable {clone} 2>&1 | grep -i u40")


def run(tpl):
    global LOG
    clone = f"e2e-exp-u40-fp-{'f44g' if tpl.startswith('fedora') else 'd13'}"
    LOG = open(D / f"{clone}.log", "a")
    log(f"===== {tpl} -> {clone} {time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())} dom0_boot_id="
        f"{pathlib.Path('/proc/sys/kernel/random/boot_id').read_text().strip()}")
    deb = tpl.startswith("debian")
    if sh(f"qvm-check -q {clone}").returncode != 0:
        sh(f"qvm-clone {tpl} {clone}")
    sh(f"qvm-prefs {clone} qrexec_timeout 900; qvm-prefs {clone} memory 1500; qvm-prefs {clone} maxmem 3000")
    wait_up(clone)
    vm(clone, "grep PRETTY /etc/os-release; cat /proc/sys/kernel/random/boot_id; ip route; ip -6 route; "
              "(dpkg-query -W flatpak gnome-software gnome-software-plugin-flatpak libostree-1-1 2>&1 || "
              "rpm -q flatpak gnome-software ostree-libs) | tr '\\n' ' '")

    log("### step 1: packages through the updates proxy")
    if deb:
        vm(clone, "DEBIAN_FRONTEND=noninteractive apt-get -q -y install flatpak gnome-software gnome-software-plugin-flatpak "
                  "2>&1 | tail -4; dpkg-query -W flatpak gnome-software gnome-software-plugin-flatpak")
        plugin = (ART / "qubes-gnome-software-plugin_1.0.0-1_all.deb").read_bytes()
        vm(clone, "cat > /var/tmp/qubes-gnome-software-plugin_1.0.0-1_all.deb && dpkg -i /var/tmp/qubes-gnome-software-plugin_1.0.0-1_all.deb "
                  "&& dpkg -L qubes-gnome-software-plugin | grep '\\.so'", inp=plugin, binary=True)
    else:
        vm(clone, "dnf -y -q install flatpak gnome-software 2>&1 | tail -3; rpm -q flatpak gnome-software")
        so = (ART / "libgs_plugin_qubes.so").read_bytes()
        vm(clone, "d=$(pkg-config --variable=plugindir gnome-software 2>/dev/null || ls -d /usr/lib64/gnome-software/plugins-* | tail -1); "
                  "echo plugindir=$d; cat > $d/libgs_plugin_qubes.so && chmod 755 $d/libgs_plugin_qubes.so && ls -l $d | head -40",
           inp=so, binary=True)
    vm(clone, "ls /usr/lib*/gnome-software/plugins-*/ /usr/lib/x86_64-linux-gnu/gnome-software/plugins-*/ 2>/dev/null | "
              "tr '\\n' ' '; echo; cat /etc/profile.d/flatpak.sh 2>/dev/null | head -20; bash -lc 'echo XDG_DATA_DIRS=$XDG_DATA_DIRS'")

    log("### step 2: Flathub over the updates proxy, and no route around it")
    vm(clone, "flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo; echo rc_without_proxy=$?")
    vm(clone, "env all_proxy=http://127.0.0.1:8082/ flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo; "
              "echo rc_with_proxy=$?; flatpak remotes -d; grep -A6 'remote \"flathub\"' /var/lib/flatpak/repo/config")
    vm(clone, "env all_proxy=http://127.0.0.1:8082/ timeout 600 flatpak remote-ls --system flathub --columns=application 2>&1 | head -3; "
              "echo rc_remote_ls_proxy=${PIPESTATUS[0]}; timeout 120 flatpak remote-ls --system flathub 2>&1 | tail -2")
    vm(clone, "timeout 20 curl -sS --noproxy '*' -o /dev/null -w 'direct_http=%{http_code}\\n' https://dl.flathub.org/repo/summary.idx 2>&1; "
              "ip route add default via 127.0.0.2 2>&1; ip route; "
              "timeout 20 curl -sS --noproxy '*' -o /dev/null -w 'direct_http_with_guide_route=%{http_code}\\n' https://dl.flathub.org/repo/summary.idx 2>&1; "
              "timeout 60 curl -sS -x http://127.0.0.1:8082/ -o /dev/null -w 'via_proxy_other_host=%{http_code}\\n' https://www.example.org/ 2>&1; "
              "ip route del default via 127.0.0.2 2>&1")

    log("### step 3: local signed repository, wrong key and unsigned")
    vm(clone, "rm -rf /var/tmp/u40fp && mkdir -p /var/tmp/u40fp && tar xzf - -C /var/tmp/u40fp && ls /var/tmp/u40fp",
       inp=(ART / "u40-flatpak-repos.tgz").read_bytes(), binary=True)
    vm(clone, "flatpak remote-add --if-not-exists --gpg-import=/var/tmp/u40fp/u40-good.gpg u40good file:///var/tmp/u40fp/repo-good && "
              "flatpak install -y --noninteractive --no-deps u40good org.u40.Probe1 org.u40.Probe2 2>&1 | tail -5; echo rc_good=$?")
    vm(clone, "flatpak remote-add --if-not-exists --gpg-import=/var/tmp/u40fp/u40-good.gpg u40badsig file:///var/tmp/u40fp/repo-badsig; "
              "flatpak install -y --noninteractive --no-deps --reinstall u40badsig org.u40.Probe1 2>&1 | tail -3")
    vm(clone, "flatpak remote-add --if-not-exists --gpg-import=/var/tmp/u40fp/u40-good.gpg u40unsigned file:///var/tmp/u40fp/repo-unsigned; "
              "flatpak install -y --noninteractive --no-deps --reinstall u40unsigned org.u40.Probe1 2>&1 | tail -3")
    vm(clone, "flatpak list --app --columns=application,origin,commit; ls -la /var/lib/flatpak/exports/share/applications/; "
              "cat /var/lib/flatpak/exports/share/applications/org.u40.Probe2.desktop; "
              "find /var/lib/flatpak/exports/share/icons -name '*u40*'")

    time.sleep(20)
    dom0_appmenus(clone, "right after flatpak install, before any sync")
    if deb:
        vm(clone, "DEBIAN_FRONTEND=noninteractive apt-get -q -y install htop 2>&1 | tail -2; ls /usr/share/applications/htop.desktop")
    else:
        vm(clone, "dnf -y -q install htop 2>&1 | tail -2; ls /usr/share/applications/htop.desktop")
    time.sleep(20)
    sh(f"ls -la /var/lib/qubes/vm-templates/{clone}/apps.templates/ | grep -i htop || echo 'htop not in dom0 menu templates'")

    log("### step 4: what qubes.GetAppmenus sends for Flatpak apps")
    vm(clone, "/etc/qubes-rpc/qubes.GetAppmenus 2>&1 | grep -i u40", user="user")

    log("### step 5: menu sync through qubes.PostInstall (stdin path) and qvm-sync-appmenus (pull path)")
    vm(clone, "/etc/qubes-rpc/qubes.PostInstall > /dev/null 2>&1; echo postinstall_rc=$?")
    time.sleep(5)
    dom0_appmenus(clone, "after qubes.PostInstall")
    sh(f"qvm-sync-appmenus {clone} 2>&1 | tail -20")
    dom0_appmenus(clone, "after qvm-sync-appmenus from dom0")

    log("### step 6: one desktop entry with invalid UTF-8, stdin path")
    sh(f"rm -f /var/lib/qubes/vm-templates/{clone}/apps.templates/org.u40.Probe1.desktop")
    vm(clone, "printf '[Desktop Entry]\\nType=Application\\nName=U40 Bad Bytes\\nComment=bad \\377\\376 bytes\\nExec=true\\n' "
              "> /usr/share/applications/u40-badbytes.desktop; od -c /usr/share/applications/u40-badbytes.desktop | head -4; "
              "/etc/qubes-rpc/qubes.PostInstall > /dev/null 2>&1; echo postinstall_rc=$?")
    time.sleep(5)
    dom0_appmenus(clone, "after PostInstall with invalid UTF-8 entry present (Probe1 template removed before)")
    sh("journalctl --since '-5 min' --no-pager 2>/dev/null | grep -i -E 'sync-appmenus|appmenus|Traceback|UnicodeDecode' | tail -20")
    sh(f"qvm-sync-appmenus {clone} 2>&1 | tail -10")
    dom0_appmenus(clone, "after dom0 pull with invalid UTF-8 entry present")
    vm(clone, "rm -f /usr/share/applications/u40-badbytes.desktop")

    log("### step 7: starting a Flatpak menu entry the way the dom0 menu does")
    app = clone + "-app"
    if sh(f"qvm-check -q {app}").returncode != 0:
        sh(f"qvm-create -t {clone} -l green --property netvm= --property memory=800 --property maxmem=0 "
           f"--property qrexec_timeout=900 {app}")
    sh(f"qvm-shutdown --wait --timeout 300 {clone}")
    wait_up(app)
    r = subprocess.run(["qvm-run", "--pass-io", "--service", app, "qubes.StartApp+org.u40.Probe1"],
                       text=True, capture_output=True, timeout=600)
    log(f"StartApp+org.u40.Probe1 rc={r.returncode} out={r.stdout.strip()[-500:]!r} err={r.stderr.strip()[-800:]!r}")
    vm(app, "journalctl -b --no-pager | grep -i -E 'StartApp|qubes-desktop-run|flatpak|u40' | tail -10")
    sh(f"qvm-kill {app}; qvm-remove -f {app}")

    log("### step 8: does GNOME Software load the Qubes plugin")
    wait_up(clone)
    domid = sh(f"xl domid {clone}").stdout.strip()
    sh(f"DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 /usr/bin/qubes-guid -d {domid} -N {clone} -c 0x00aa00 -l 3")
    subprocess.run(["qvm-run", "--pass-io", "--service", clone, "qubes.VMShell+WaitForSession"],
                   input="echo session-ok\n", text=True, capture_output=True, timeout=600)
    vm(clone, "cat > /tmp/closewin.py", user="user", inp=(ART.parent / "closewin.py").read_text())
    so = "$(ls /usr/lib*/gnome-software/plugins-*/libgs_plugin_qubes.so /usr/lib/x86_64-linux-gnu/gnome-software/plugins-*/libgs_plugin_qubes.so 2>/dev/null | head -1)"
    for label in ("with-plugin", "without-plugin"):
        if label == "without-plugin":
            vm(clone, f"f={so}; mv \"$f\" /var/tmp/libgs_plugin_qubes.so.aside && echo moved $f")
        vm(clone, "pkill -x gnome-software; sleep 2; rm -f /tmp/gs.log; "
                  "(G_MESSAGES_DEBUG=all setsid gnome-software --verbose > /tmp/gs.log 2>&1 &); "
                  "for i in $(seq 1 60); do sleep 5; python3 /tmp/closewin.py 2>/dev/null | grep -q 'windows closed: [1-9]' && break; done; "
                  "echo window_closed_after_s=$((i*5)); sleep 40; "
                  "pgrep -a -x gnome-software && echo GS_STILL_RUNNING || echo GS_EXITED; "
                  "grep -i -E 'GsPluginQubes|libgs_plugin_qubes|plugin qubes|Failed to find windows|Window closed' /tmp/gs.log | head -12; "
                  "grep -c . /tmp/gs.log; pkill -x gnome-software; true", user="user", timeout=1200)
        log(f"step 8 {label} done")
    sh(f"qvm-shutdown --wait --timeout 300 {clone}")


if __name__ == "__main__":
    for t in sys.argv[1:]:
        run(t)
