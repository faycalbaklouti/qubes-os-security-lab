import json, collections

meta = {r['pr']: r for r in json.load(open('prs-meta.json'))}
fp = json.load(open('forcepush.json'))
T = 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/traces/'
BM = 'bare-metal perf2bm (dom0 + fedora-44-xfce + default-dvm, Xorg :0, no uplink)'
NL = 'nested AWS lab (sys-net uplink, sys-firewall, sys-usb, sys-whonix, Whonix 18, Debian 13, Fedora 44)'

# lane ids
LANES = {
 'L1': 'qubesd / Admin API / dom0 tools (core-admin, core-admin-client, core-admin-linux, desktop-linux-common, notification, salt)',
 'L2': 'dom0 GUI, audio and widgets on bare-metal Xorg :0 (gui-daemon, gui-agent-linux/wayland, desktop-linux-manager, qubes-manager, video-companion)',
 'L3': 'qrexec / vchan / QubesDB / file copy / split-gpg2 C+Python daemons (RPM rebuild, dom0 + qube)',
 'L4': 'NetVM / firewall / VPN / USB on the nested lab with a real uplink (core-agent-linux, firewall parts of core-admin, usb-proxy, qusal, qubes-core-wg)',
 'L5': 'Whonix / Tor / Kicksecure on a real sys-whonix (nested lab)',
 'L6': 'Mirage unikernels booted under Xen as real ProxyVMs/service qubes',
 'L7': 'Windows qubes: QWT agents built and installed in a real Windows HVM',
 'L8': 'Builders, boot chain, Xen, templates and other-OS/community tooling (builderv2, builder-*, gentoo, AEM, vmm-xen, dracut, rust-vmm, quBSD, misc community)',
}

# pr: (cls, best_evidence, tier, lane, effort, env, install, scenario, regression, screenshots, blockers, notes)
P = {}
def add(pr, cls, ev, tier, lane, effort, env, install, scenario, regression, shots, blockers, notes=''):
    P[pr] = dict(cls=cls, best_evidence=ev, evidence_tier=tier, lane=lane, effort=effort,
                 plan=dict(environment=env, install=install, scenario=scenario, regression=regression,
                           screenshots=shots, blockers=blockers), notes=notes)

CA_RPM = 'build qubes-core-dom0 RPM from the PR head (qubes-builderv2 or rpmbuild in a fc41 container on AWS), install it in dom0 with `dnf reinstall ./qubes-core-dom0-*.rpm`, restart qubesd; restore stock RPM afterwards'
CC_RPM = 'build python3-qubesadmin/qubes-core-admin-client RPM from the PR head (backport onto release4.3 where the PR targets main), install in dom0, restore stock after'
AG_RPM = 'build qubes-core-agent(-networking) RPM for fc44 (and DEB for Debian 13 where relevant) from the PR head, install in a throwaway template clone `e2e-<lane>-tpl`, base throwaway qubes on it'

# ---------- L1 qubesd / admin ----------
add('QubesOS/qubes-core-admin#997','PARTIAL','Trace 52 part 01 (lab dom0, 2026-12-10, policy file of head 6a5c0d0a, qrexec-policy-exec --just-evaluate); gist 3385e872 = policy-evaluator harness','live lab (policy evaluation only)','L4','S',
    NL+' or '+BM,'install the patched 90-default.policy via the core-admin RPM; install #703 agent RPM in two throwaway qubes so qubes.ConnectUDP really exists',
    'with a late `@anyvm @anyvm allow` rule, run a real `qvm-connect-udp` from e2e client to e2e server: stock policy lets datagrams through, patched default denies; an explicit `+53` allow rule still passes real DNS datagrams',
    'qubes.ConnectTCP behaviour unchanged; `qrexec-policy-lint` clean','no','depends on #703 packages being built (same lane)')
add('QubesOS/qubes-core-admin#999','STALE','Traces 11, 28, 41 (lab, Dec 3-5, earlier variants; head changed 6 times, last 2026-12-11 19:43)','live lab, old head','L4','M',
    NL,CA_RPM,'qube with `qvm-firewall add accept ... expire=+60`; restart qubesd before expiry; after expiry the rule must disappear from QubesDB and sys-firewall nft (stock: stays); repeat with a disposable cloned from a template that has an expiring rule',
    'non-expiring rules, qvm-firewall list/reset, qube start/stop, preloaded disposables','no','none (nested lab firewall chain already exists)')
add('QubesOS/qubes-core-admin#1000','STALE','Traces 10, 28 (lab, Dec 3-4, pre-12-07 head)','live lab, old head','L4','S',
    NL,CA_RPM,'firewalled template for named + unnamed disposables; create disposable, restart qubesd: firewall.xml exists and rules still enforced in sys-firewall (tcpdump/curl to a blocked host)','unfirewalled default disposables get no firewall.xml; backup/restore of a named disposable','no','')
add('QubesOS/qubes-core-admin#1005','NONE','unit tests only (J-ci pylint); release4.3 backport','unit','L1','M',
    BM,CA_RPM+' (release4.3 build of the PR)','make an unnamed disposable fail to start (e.g. template with impossible memory/PCI, or kernel missing) and check it is removed (stock: halted leftover `dispNNNN`); named disposable failing start is kept',
    'normal disposable start/stop/cleanup; preloaded disposables; `qvm-run --dispvm`','no','')
add('QubesOS/qubes-core-admin#1006','STALE','perf-review bare-metal qmemman RESULTS (tested head 221dc04, code changed in 12-11 push to 8b194aea)','bare metal, old head','L1','M',
    BM,CA_RPM+' (qmemman lives in core-admin)','rerun the perf-review qmemman churn kit (3 cycling qubes, 240 s windows) with the 8b194aea qmemman; count rebalances and target writes vs stock',
    'grow a qube 3 GiB at 1 GiB/s without swap; start many qubes under memory pressure; shutdown reclaim','no','perf2bm is shared with other e2e lanes: needs exclusive LOCK for timing runs')
add('QubesOS/qubes-core-admin#1007','PROVEN_NOT_LINKED','PR body: qvm-backup + --verify-only on nested 4.3.2 lab with patched tarwriter (head code identical since 12-10 push); raw log not located in tracker','live lab (body claim, raw log not located)','L1','S',
    BM,CA_RPM,'qvm-backup of a qube with a sparse private volume with stock and patched module: identical tar stream sha256; restore --verify-only and real restore pass','backup of template root image; compressed + encrypted backups','no','locate/re-run raw log and publish it')
add('QubesOS/qubes-core-admin#1010','STALE','Trace 31 part 11317a (lab, 2026-12-03, earlier fix variant)','live lab, old variant','L1','S',
    BM,CA_RPM,'management qube with admin.vm.feature.Set/tag rights sets `tag-created-vm-with=guivm-dom0 created-by-dom0 ...`, creates a qube: stock copies protected tags, patched skips them and logs a warning; dom0-set feature behaviour as documented',
    'normal tags from tag-created-vm-with still added; qvm-create from dom0','no','')
add('QubesOS/qubes-core-admin#1011','PROVEN_NOT_LINKED','Trace 55 (lab dom0 2026-12-10 19:05, run before the PR was opened at 19:28 with no later push; SHA not printed in trace)','live lab','L4','S',
    NL,CA_RPM,'already done in Trace 55; re-run once with the RPM install so the SHA is pinned, then link Trace 55 + new log','clone + start a normal qube; qvm-prefs ip changes','no','pin SHA; link trace')
add('QubesOS/qubes-core-admin#1014','NONE','unit tests (Fedora 45); bug context Trace 41','unit','L1','S',
    BM+'; GuiVM/AudioVM part needs a second GUI or audio qube (create throwaway `e2e-l1-audio` with audiovm role)',CA_RPM,'template with audiovm=e2e-l1-audio (non-default); start a disposable: stock disposable has `audiovm-dom0` tag, patched has `audiovm-e2e-l1-audio`; check audio routing / qvm-tags',
    'default disposables keep default guivm/audiovm tags','no','')
add('QubesOS/qubes-core-admin#1015','STALE','Traces 09, 41 (lab, 2026-12-05, older fix variant; bug observed live)','live lab, old variant','L4','M',
    NL,CA_RPM,'preload-dispvm-max=1; change template firewall / tags; stock preloaded disposable keeps old firewall (Trace 09), patched refreshes preload; verify with tcpdump in sys-firewall',
    'preload refill timing, normal disposables','no','')
add('QubesOS/qubes-core-admin#1016','STALE','Trace 66 part 4 (bare metal, head 09163b4f); current head d70e16bf adds the dom0-as-clockvm commit; P-fix-prs real-qubesadmin check of that commit (harness)','bare metal, old head','L1','S',
    BM,CA_RPM+' (or install qubes.GetDate + qvm-sync-clock from the RPM)','repeat Trace 66 part 4 (stalled clockvm, 6 concurrent callers, 2 qvm-sync-clock) on d70e16bf and add the `clockvm=dom0` case that crashed in Trace 66 (expect: works after)',
    'clockvm answering normally; resume-from-suspend burst (60 callers)','no','perf2bm currently has e2e-p-clock from lane P: coordinate')
add('QubesOS/qubes-core-admin#1017','NONE','pytest only','unit','L1','S',
    BM,CA_RPM,'via qubesd socket: `admin.vm.volume.CheckWithTemplate+bogus` (or the exact call in the PR) from a mgmt qube allowed by policy: stock accepts unknown option, patched returns error','`qvm-volume` normal operations; qubes-vm-update uses CheckWithTemplate','no','')
add('QubesOS/qubes-core-admin#1018','NONE','docutils parse only','docs build','L1','S',
    'AWS container (Fedora 41) running the repo Sphinx docs build','checkout PR head','`make -C doc html` (Sphinx, as Read the Docs): stock release4.3 warns on get_power_state table, PR builds the table; attach rendered HTML screenshot','none','yes (rendered docs table)','docstring-only change: real environment is the docs build, not dom0')
add('QubesOS/qubes-core-admin-addon-whonix#32','PROVEN_NOT_LINKED','Trace 54 part 1 (lab dom0 2026-12-10 17:21, before the PR was opened 18:02, no later push; SHA not printed)','live lab','L5','S',
    NL,'build qubes-core-admin-addon-whonix RPM from head, install in lab dom0, restart qubesd','re-run Trace 54 part 1 with the RPM: Whonix templates get anon-timezone=1, Whonix AppVM lacks /qubes-timezone, Fedora AppVM has it; plus `date` inside Whonix-WS shows UTC',
    'Kicksecure/Standalone cases; sys-whonix still boots and Tor connects','no','pin SHA; link trace')
add('QubesOS/qubes-core-admin-client#540','PROVEN_NOT_LINKED','PR body: nested lab dom0, tool changes cherry-picked on 4.3.36, installed debian-13-minimal (head unchanged since); raw log not located','live lab (body claim)','L1','M',
    NL+' (needs template repo access through sys-net uplink)',CC_RPM,'`qvm-template install debian-13-minimal` (and reinstall) with stock vs patched: same root.img sha256, `rpm2archive -n` used, template boots and runs `qvm-run`','qvm-template info/list/remove; Fedora template install','no','locate raw log or rerun')
add('QubesOS/qubes-core-admin-client#541','NONE','unit tests','unit','L1','S',
    BM,CC_RPM,'count Admin API calls (qubesd journal / strace of qvm-ls) for `qvm-ls` and qui-domains with stock vs patched: no admin.vm.CurrentState per qube after refresh; power state shown correctly while starting/stopping qubes',
    'qvm-ls output identical; qui-domains states update on start/stop','yes (qui-domains showing correct states)','')
add('QubesOS/qubes-core-admin-client#542','NONE','pylint/unittest skip matrix only','CI','L1','S',
    'GitHub CI / AWS container with pylint 4.2 (test-only change)','n/a','run upstream CI job (pylint + tests) on head vs main: invalid-envvar-default gone, same tests run/skip','same test counts','no','test-only change; a live Qubes run adds nothing; state that in the body')
add('QubesOS/qubes-core-admin-client#543','PROVEN_NOT_LINKED','Trace 52 part 02 (lab dom0 2026-12-10 14:25, head 8df821b6 unchanged since 11:10)','live lab','L1','S',
    NL,CC_RPM,'already done; link Trace 52 part 02 (optionally re-run from RPM)','normal restore without paranoid mode','no','link trace')
add('QubesOS/qubes-core-admin-client#544','NONE','pytest under Xvfb','unit','L2','S',
    BM,CC_RPM,'qube with audiovm=dom0 and guivm=dom0 HVM with stubdomain; trigger audio-only spawn (`qvm-start-daemon --watch`, start qube with only audio role change): stock spawns stubdom GUI (extra qubes-guid -Q), patched does not',
    'normal HVM start shows stubdom/qube windows; pacat still started','maybe (window list)','')
add('QubesOS/qubes-core-admin-client#545','PARTIAL','Trace 66 part 6 (bare metal, hand-ported onto 4.3.36, not the exact main head)','bare metal, port','L1','M',
    BM,'build python3-qubesadmin from main + PR (main differs from 4.3.36) or prepare a faithful release4.3 backport branch and test that, stating which',
    'repeat Trace 66 part 6 (tampered backup missing private.img: verify-only exits 1) plus scrypt/xml bound cases with crafted backup headers','honest backup verify + full restore round trip','no','main-vs-4.3 API skew; may need a release4.3 backport PR')
add('QubesOS/qubes-core-admin-linux#250','NONE','unit tests in Fedora 45 container','unit','L2','S',
    BM,'build qubes-core-dom0-linux (vmupdate) RPM from head, install in dom0','throwaway template whose update agent prints `nan`/`inf`/`250` progress (patch agent script in template clone) and a reset bar; run `qubes-vm-update --targets e2e-l2-tpl` and the GUI updater: stock IndexError / runaway output, patched clean bars',
    'real update of fedora-44-xfce clone (needs uplink: do on nested lab or give perf2bm clone a fake repo)','yes (updater GUI)','perf2bm has no uplink: use a local repo or nested lab')
add('QubesOS/qubes-core-admin-linux#251','STALE','Trace 37 (lab dom0 2026-12-03, shipped dracut scripts on synthetic /sys, earlier patch); PR test = dracut images with fake /sys','live lab (synthetic), old','L8','M',
    'nested Qubes 4.3.2 in a throwaway KVM VM on AWS with two emulated PCI devices (e.g. e1000 + xhci) so rd.qubes.hide_pci can be given twice','build qubes-core-dom0-linux RPM from head, install, `dracut -f`','boot with `rd.qubes.hide_pci=<dev1> rd.qubes.hide_pci=<dev2>`: stock binds only dev2 to pciback, patched both (`lspci -k`)',
    'single comma list, no option, rd.qubes.dom0_usb','no','needs a second (throwaway) nested Qubes VM; never reboot the shared lab dom0 or perf2bm')
add('QubesOS/qubes-core-admin-linux#253','PARTIAL','Trace 66 part 5 (bare metal, files placed by hand) + R-pr-descriptions live253 (lab udev rule); no package install, no reboot','live, partial','L8','M',
    'throwaway nested Qubes VM on AWS (reboot allowed there)','build the RPM from head, `dnf install` (real %post), rebuild initramfs, reboot','after reboot `cat /sys/module/xen_gntalloc/parameters/limit` = 65536; run 40 concurrent dom0->qube qrexec calls / stalled GetDate pile-up (#11373) that fails at 1024 and passes after',
    'qrexec and qube starts normal; admin override 2048 kept','no','needs throwaway nested Qubes VM (reboot)')
add('QubesOS/qubes-desktop-linux-common#83','PROVEN_NOT_LINKED','PR body: dom0 journal on nested lab (disposable updates 2+1 -> 1 removal); head unchanged; raw log not located','live lab (body claim)','L1','S',
    BM,'build qubes-desktop-linux-common RPM from head, install in dom0, restart qubesd','start/stop disposable + preloaded disposable; count appmenus updates in journal before/after; Xfce menu still lists dispvm template apps','named disposable menus, template menu sync','yes (app menu)','')
add('QubesOS/qubes-desktop-linux-common#84','STALE','Trace 31 part 11324 (lab 2026-12-03, earlier fix)','live lab, old','L1','S',
    BM,'build RPM from head, install in dom0','dom0/mgmt sets `menu-items` with `../` icon entry; `qvm-appmenus --update`: stock overwrites other qube icon (Trace 31), patched refuses','normal menu-items and icons for a template','yes (menu icons)','')
add('QubesOS/qubes-notification-proxy#24','PARTIAL','Trace 38 (lab 2026-12-03) = live pre-fix panic only, linked; fix tested under dbus-run-session','live pre-fix only','L1','S',
    BM,'build qubes-notification-agent RPM (fc44) from head, install in throwaway template clone','in a qube on the clone send `notify-send --category=x-gnome.music` then a normal notification: stock agent panics and loses the second, patched returns Failed and the second appears in dom0',
    'normal notifications, actions/replies','yes (dom0 notification shown)','Rust build for fc44 in AWS container')
add('QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101','PARTIAL','lab dom0 Salt 3007.15 render (C1 logs), not applied','live render only','L2','M',
    BM+' (sys-gui-vnc throwaway) ','install formula files from head into /srv/salt in dom0','`qubesctl top.enable qvm.sys-gui-vnc` with locked (`!!`) and normal dom0 user hash: stock render fails / 123456 fallback, patched renders quoted hash and VNC login works with the dom0 password',
    'sys-gui-gpu render; revert top files; remove sys-gui qubes','yes (VNC login screen)','creates sys-gui qubes: needs orchestrator OK on perf2bm or use nested lab')
add('QubesOS/qvm-create-windows-qube#102','NONE','real git/gpg with mocked qvm-*','harness','L7','M',
    BM,'copy install.sh from head into a throwaway `windows-mgmt`-like flow per README','run install.sh as documented with a tampered HEAD (unsigned commit on top of signed root): stock accepts, patched refuses; Ctrl-C mid-install restores NetVM and removes temporary qubes.Filecopy allow rule',
    'clean install of the tool from the real signed repo','no','needs uplink for git clone (nested lab) or local mirror')

# ---------- L2 GUI ----------
GUI_RPM = 'build qubes-gui-daemon RPM (4.3.20 + PR, or PR on release4.3) in fc41 container, `dnf reinstall` in dom0, restart qubes-guid for the test qube; restore stock after'
add('QubesOS/qubes-gui-daemon#190','NONE','none live (no trace pins it)','source/unit','L2','S',
    BM,GUI_RPM,'copy a >9.5 MiB image (4K screenshot) in a qube and paste to another via Ctrl-Shift-C/V: stock qubes-guid exits, patched pastes the image','text clipboard, small image clipboard','yes (pasted image)','')
add('QubesOS/qubes-gui-daemon#191','STALE','Traces 24 (source), 29 part 11330a (lab 2026-12-03, pre-12-04 variant)','live lab, old','L2','S',
    BM,GUI_RPM,'qube start with `qvm-features <vm> gui-...` / guid conf producing `-p PROP=c:...` with many/invalid cardinals: stock overflow/abort, patched clean error; normal property passes','normal qube windows','no','find the real user path that feeds -p (qvm-start-daemon config)')
add('QubesOS/qubes-gui-daemon#193','PROVEN_NOT_LINKED','Trace 52 part 05 (lab dom0 :0 2026-12-10 15:57, installed 4.3.20 + PR) and Traces 39/42/43; head 63761e0a unchanged','live lab','L2','S',
    BM,GUI_RPM,'already done; re-run on bare-metal :0 with RPM and take before/after screenshots (title bar hidden vs visible), link Trace 52','normal managed/override-redirect windows','yes','link trace + screenshots')
add('QubesOS/qubes-gui-daemon#195','PARTIAL','Trace 52 part 06 (SELinux-enforcing Fedora 41 VM) + lab dom0 semodule; head unchanged; sys-gui not tested','live (VM + lab), partial','L2','M',
    BM+' and a throwaway sys-gui (Salt sys-gui on nested lab)',GUI_RPM+' (qubes-gui-daemon-selinux)','`dnf install` of the selinux subpackage in dom0 (stock %post fails, patched ok); in a real sys-gui (fedora, enforcing) GUI works and `sesearch` shows transitions','dom0 GUI unaffected','no','sys-gui setup on nested lab')
add('QubesOS/qubes-gui-daemon#196','STALE','Traces 39, 43 (lab, Dec 5/9, earlier variant)','live lab, old','L2','S',
    BM,GUI_RPM,'in dom0 xfwm4 set 4 workspaces, start qube windows, reduce to 1 workspace while current desktop is 3 (or set short _NET_WORKAREA with xprop -root): stock qubes-guid exits (windows vanish), patched keeps running','workspace switching, maximize respects panel','yes','')
add('QubesOS/qubes-gui-daemon#197','FULL','perf-review bare-metal guid RESULTS.md (73f5987b) linked in body; head aa2cd140 unchanged','bare metal','L2','S',
    '-','-','-','-','-','-','body links raw logs for the current head; consider adding install method line')
add('QubesOS/qubes-gui-daemon#198','PROVEN_NOT_LINKED','Trace 57 (bare metal, names head be749abed847)','bare metal','L2','S',
    BM,'done','link Trace 57 in the body','-','no','link trace')
add('QubesOS/qubes-gui-daemon#199','NONE','unit (shmoverride check)','unit','L2','M',
    BM+' (dom0 without privcmd access path) or sys-gui-gpu','GUI RPM','start a qube under a GUI domain where shmoverride runs without privcmd (sys-gui): stock falls back/breaks window contents, patched shows windows via grant refs','dom0 GUI normal','yes','needs sys-gui; may be untestable without GPU passthrough -> sys-gui-vnc')
add('QubesOS/qubes-gui-daemon#200','NONE','sanitizer containers','container','L2','S',
    BM,GUI_RPM+' (with #198)','qube floods pacat with cork/uncork commands and drains: stock pacat CPU/log flood or stuck cork, patched coalesces; audio playback in qube works','mic attach/detach, playback','no','')
add('QubesOS/qubes-gui-agent-linux#280','FULL','perf-review bare-metal gui RESULTS.md (cb8ca036) linked; head 595931b1 unchanged; window screenshots in results','bare metal','L2','S','-','-','-','-','-','-','')
add('QubesOS/qubes-gui-agent-wayland#1','NONE','ASan harness','harness','L2','M',
    BM,'build qubes-gui-agent-wayland for fc44 in container, install in a template clone, run a Wayland session qube','copy large/partial clipboard data in the Wayland qube and transfer to dom0 / another qube: stock corrupt/short data, patched exact bytes','normal clipboard','no','Wayland agent is new/experimental: confirm it runs on 4.3 fedora-44 first')
add('QubesOS/qubes-desktop-linux-manager#363','FULL','body links live dom0 before/after screenshots (head 931a8ba1, code identical since 12-09 push)','live lab dom0','L2','S','-','-','-','-','-','-','raw console log not linked; optional')
add('QubesOS/qubes-desktop-linux-manager#365','PROVEN_NOT_LINKED','Trace 54 part 2 (lab dom0 2026-12-10) + after-only screenshot linked; PR opened 18:02 with no later push, SHA not printed','live lab','L2','S',
    BM,'build RPM from head, install','link Trace 54 part 2; add a before screenshot (stale image pasted after dom0 text copy) from bare-metal :0','qui-clipboard normal copy','yes (before)','link trace')
add('QubesOS/qubes-desktop-linux-manager#366','PROVEN_NOT_LINKED','Trace 66 part 1 (bare metal, head cc17bfb8, screenshots in screenshots/qui-devices-366/); body shows screenshots from previous head 3d1fd715','bare metal','L2','S',
    BM,'done','swap body screenshots to the Trace 66 set and link Trace 66','-','yes (exists)','link trace')
add('QubesOS/qubes-manager#484','PROVEN_NOT_LINKED','Trace 52 part 03 (lab dom0 :0 after 14:44 on 2026-12-10; last push 13:57) + after screenshot linked','live lab','L2','S',
    BM,'build qubes-manager RPM','link Trace 52 part 03; add before screenshot (stale image pasted)','-','yes (before)','link trace')
add('QubesOS/qubes-video-companion#48','NONE','unit tests','unit','L2','M',
    BM+' + virtual webcam (v4l2loopback in a throwaway qube or usbip-emulated UVC)','build qubes-video-companion from head into template clone + dom0','`qubes-video-companion webcam` with an unsupported port ID: stock exits 0, patched non-zero with message; normal webcam share works','screen share','yes (receiving window)','no physical webcam: use v4l2loopback source qube')
add('QubesOS/qubes-video-companion#49','NONE','unit tests','unit','L2','S',
    BM,'same build','qube writes malformed parent/format into its QubesDB; dom0 core3ext handles it without traceback (patched) vs stock exception','normal screen share','no','')

# ---------- L3 qrexec/vchan/qubesdb ----------
QX_RPM = 'build qubes-core-qrexec RPMs (dom0 fc41 + VM fc44) from head, install in dom0 and a template clone'
add('QubesOS/qubes-core-qrexec#256','STALE','Trace 30 (lab 2026-12-03, pre-12-10 variant)','live lab, old','L3','M',
    BM,QX_RPM,'fill 256 pending policy slots from a qube (slow ask/policy), send unmatched MSG_SERVICE_CONNECT; kill a policy child with SIGKILL: stock logs OOB/hangs slot, patched refuses and frees slot','normal qvm-run/qrexec calls, ask prompts','no','')
add('QubesOS/qubes-core-qrexec#257','FULL','gist 837c684c (nested lab before/after at gntalloc limit 1024, linked); head 3f4e0451 unchanged','live lab','L3','S','-','-','-','-','-','-','')
add('QubesOS/qubes-core-qrexec#259','PROVEN_NOT_LINKED','PR body: Fedora 44 qube on nested lab with patched agent (0 vs 60 wakeups/60 s); head unchanged; raw log not located','live lab (body claim)','L3','S',
    BM,QX_RPM,'idle qube: count agent context switches (pidstat) stock vs patched; 200 qvm-run calls; SIGTERM shutdown','qube shutdown time','no','locate raw log or re-run')
add('QubesOS/qubes-core-qrexec#261','NONE','ASan harness + fuzz','harness','L3','M',
    BM,QX_RPM,'service call with >4 KiB control payload (long service argument / source info) between dom0 and qube: stock rejects/truncates, patched delivers; interop with stock peer','normal calls, mixed patched/stock ends','no','')
add('QubesOS/qubes-core-qrexec#262','NONE','unit tests','unit','L3','S',
    BM,QX_RPM,'from a qube call policy.RegisterArgument with invalid tokens: stock writes bad policy file, patched refuses; file mode 0664','split-gpg/other users of RegisterArgument','no','')
add('QubesOS/qubes-core-qubesdb#88','STALE','Trace 44 (lab 2026-12-09, s6 pass-2 variant), Trace 26','live lab, old','L3','M',
    BM,'build qubes-db RPM from head, install in dom0, restart qubesdb-daemon for a throwaway qube only','from root in a throwaway qube write 20k entries / 20 MiB values / never read replies: stock dom0 daemon grows unbounded, patched enforces quota; qube still boots and networking/QubesDB-based features work','normal qube start, qvm-features/QubesDB writes','no','')
add('QubesOS/qubes-core-qubesdb#89','NONE','ASan harness','harness','L3','S',
    BM,'same qubes-db RPM','hygiene fix: run a qube lifecycle (start, many writes/deletes/watches, reconnect after qubesdb restart) under the patched daemon; no regressions, valgrind/ASan build in dom0 optional','qube start/stop','no','no user-visible effect: state plainly that the e2e run is a regression check')
add('QubesOS/qubes-core-vchan-xen#49','STALE','Trace 53 (nested Xen 4.19.6, 2026-12-10, before 12-11 head)','nested Xen, old','L3','M',
    BM,'build qubes-libvchan-xen for fc44 from head (and kernel with IOCTL_EVTCHN_STATUS support), install in template clone','qubes with patched libvchan and /dev/xen/privcmd made root-only: qrexec, GUI and QubesDB connect and detect peer death (shutdown peer) correctly','stock kernels without the ioctl fall back','no','needs a VM kernel with the new ioctl: build kernel-qubes-vm with the patch on AWS')
add('QubesOS/qubes-vmm-xen#224','PARTIAL','gist 837c684c (Fedora 44 qube with Fedora xen-libs; code identical since 12-10 push); not in dom0 package','live lab qube, partial','L3','M',
    BM,'build xen-libs RPM from qubes-vmm-xen release4.3 + PR on AWS, install only xen-libs in dom0 (keep hypervisor)','in dom0 hold gntalloc at 1024 and open a 1 MiB qrexec call, start a second: stock qrexec-client crashes under MALLOC_PERTURB_, patched fails cleanly/falls back (#257)','all qrexec, qube start','no','dom0 xen-libs swap: restore stock after')
add('QubesOS/qubes-linux-utils#156','NONE','process benchmark on cloud VM','harness','L3','S',
    BM,'build qubes-utils RPMs (dom0 + fc44) from head','qvm-copy of 512 MiB file between two throwaway qubes (patched/stock both ends, mixed): checksum ok, time/CPU measured','qvm-copy of directories, qvm-move, interrupted copy error','no','')
add('QubesOS/qubes-app-linux-split-gpg2#43','STALE','Trace 56 (lab cross-VM 2026-12-10 19:27, tested 58cda62; pushed e1983c03 at 20:08, code not proven identical)','live lab, old','L3','S',
    NL,'build split-gpg2 RPM from head, install in throwaway client + backend template clones','repeat Trace 56: SETKEY <S> -> PKDECRYPT signing trick works on stock, refused on head; normal sign with approval and decrypt still work','--throw-keyids decrypt; expired subkey','no','pin SHA')

# ---------- L4 network ----------
add('QubesOS/qubes-core-agent-linux#703','PROVEN_NOT_LINKED','PR body: 10 live nested checks + real-hardware runs on current version; PR comments with numbers; raw logs not linked (gist 3385e872 is from 12-03)','live lab + bare metal (body claim)','L4','M',
    NL,AG_RPM,'real DNS over `qvm-connect-udp` and a WireGuard tunnel through it (claimed untested): works with policy allow, denied otherwise','qvm-connect-tcp unaffected','no','publish raw logs for current head 47c7d183')
add('QubesOS/qubes-core-agent-linux#704','STALE','Traces 12, 28 (lab, Dec 3-4)','live lab, old','L4','S',
    NL,AG_RPM,'open long TCP connection to port 18080 and ICMP ping from client, then tighten firewall to 2000-20000 deny / drop icmp: stock keeps flows (conntrack), patched drops them (tcpdump in sys-firewall)','normal firewall rule add/remove','no','')
add('QubesOS/qubes-core-agent-linux#705','STALE','Traces 13, 28 (lab, before PR creation 12-05)','live lab, old','L4','M',
    NL,AG_RPM+' for sys-net/sys-firewall clones','inject unsolicited packets from the uplink side toward a VPN/container interface in a throwaway NetVM: stock forwards, patched drops; downstream qubes, NM hotspot and docker bridge still work','sys-net uplink, NM hotspot (needs Wi-Fi? use veth shared mode)','no','hotspot needs a shared-mode NM connection: emulate with veth')
add('QubesOS/qubes-core-agent-linux#706','PARTIAL','gist 837c684c (real hardware via socat + qrexec-client-vm, nested lab limit checks; code identical since 12-07); not qubes.ConnectTCP end to end','bare metal + lab, partial','L4','S',
    BM,AG_RPM,'real `qvm-connect-tcp` iperf3/scp between two throwaway qubes stock vs patched: throughput and integrity','gntalloc 1024 fallback','no','')
add('QubesOS/qubes-core-agent-linux#707','NONE','unit + Debian container under Xvfb','container','L2','S',
    BM,AG_RPM,'qube session without cups enabled: printer applet absent (ps), with `qvm-service --enable cups` present after restart','tray icons','yes (tray)','')
add('QubesOS/qubes-core-agent-linux#709','PROVEN_NOT_LINKED','PR body: Debian 13 + Fedora 44 test qubes on Qubes 4.3 boot comparison; raw log not located','live (body claim)','L4','S',
    NL,AG_RPM,'boot qubes stock vs patched: no daemon-reload from qubes-mount-dirs, same unit states, custom-persist mounts','-','no','locate raw log')
add('QubesOS/qubes-core-agent-linux#710','PROVEN_NOT_LINKED','Trace 66 part 2 (bare metal, head a70960a7)','bare metal','L4','S','-','done','link Trace 66','-','no','link trace')
add('QubesOS/qubes-core-agent-linux#711','PROVEN_NOT_LINKED','Trace 66 part 3 (bare metal, head 672cdac4)','bare metal','L4','S','-','done','link Trace 66; optional TCP/53 run','-','no','link trace')
add('QubesOS/qubes-core-agent-linux#712','NONE','Arch containers','container','L8','L',
    NL+' with an Arch template built by qubes-builderv2 from the vulnerable builder (needs #83 for the clean variant)','build qubes-core-agent Arch package from head, add to a local pacman repo','install archlinux template with leaked key, `pacman -Syu` to patched agent: master key removed, pacman still verifies, AppVMs ok','custom keys preserved','no','needs Arch template build (L, ~1-2 h on AWS)')
add('QubesOS/qubes-app-linux-usb-proxy#65','NONE','unit tests','unit','L4','S',
    NL+' (sys-usb) or BM with a usbip-emulated device','build qubes-usb-proxy dom0 RPM from head','attach USB device from sys-usb to a qube, restart qubesd/widget, `qvm-usb detach`: stock fails, patched detaches; descriptors from backend','qvm-usb attach/list','no','no physical USB on lab: use usbip/dummy_hcd gadget in sys-usb')
add('ben-grande/qusal#148','PARTIAL','I-qusal148 live dom0 admin.Events (policy part only, current head 5d329b7a)','live lab, partial','L4','M',
    NL,'install qusal formulas from head via its documented salt path in lab dom0','real sys-wireguard with a WireGuard server reached over sys-net: `qvm-wireguard` adds a single-host rule; malicious `Endpoint = 0.0.0.0/0:1-65535` rejected; missing DNS= only drops client DNS; sys-audio receives pre-set events when a qube leaves it','normal wireguard config','no','needs a WireGuard peer: run wg server on AWS host or another lab qube')
add('James333666999/qubes-core-wg#2','STALE','Traces 60, 63 (bare metal 2026-12-11, v1/v2 images, before PR head a4e4b884)','bare metal, variant','L4','M',
    BM,'build the gateway image from the PR head','repeat Trace 60 PRE/POST-2/3 and Trace 63 on the image built from a4e4b884','tunnel up, DNS, ipv6 off','no','pin image to head')

# ---------- L5 Whonix/Kicksecure ----------
WX = NL+' (sys-whonix + whonix-workstation-18 clones)'
add('Whonix/onion-grater#16','PARTIAL','D2 lane: real Tor in container (S1-S4) for HS_DESC follow-up commit (not pushed); no run in a real Whonix-Gateway','container + real Tor','L5','M',
    WX,'build onion-grater DEB from head, install in a whonix-gateway-18 clone `e2e-l5-gw`','from a workstation behind the clone: profile regex bypass with top-level `|` (stock allowed, patched refused); OnionShare/Bisq opt-in profiles restricted; merger keeps 30_autogenerated.yml','Tor Browser new identity, onionshare normal','no','')
add('Whonix/anon-gw-anonymizer-config#11','NONE','none','none','L5','S',WX,'build DEB, install in gw clone','torrc profile defaults applied; disallowed control commands refused from workstation','Tor bootstraps','no','')
add('Whonix/whonix-firewall#22','NONE','container/netns 95 checks','container','L5','S',WX,'build DEB, install in workstation clone','IPv6 non-TCP packets from workstation (scapy UDP/ICMPv6) dropped after, accepted before (tcpdump on gateway vif)','Tor traffic, apt over Tor','no','')
add('Whonix/qubes-whonix#11','NONE','edge-case tests','harness','L5','S',WX,'build DEB, install in workstation clone','replace-ips at boot with /home/user config symlinked to /etc/shadow or FIFO: stock follows, patched skips with log','normal replace-ips','no','')
add('Whonix/kloak#60','NONE','injection tests','harness','L5','M',WX+' (Wayland session needed)','build kloak DEB','Kicksecure/Whonix Wayland session with hostile WAYLAND_DISPLAY: data file not written; kloak still anonymizes keystrokes','kloak running','no','Wayland compositor (labwc) in a qube')
add('Whonix/onion-grater#16#placeholder','NONE','','','L5','S','','','','','','')
del P['Whonix/onion-grater#16#placeholder']
add('Kicksecure/tor-control-panel#7','NONE','harness','harness','L5','S',WX,'build DEB, install in gw clone','set invalid torrc via panel: exits/refuses; valid obfs4/snowflake configs connect','bridges','yes (panel)','needs bridges reachable over AWS uplink')
add('Kicksecure/systemcheck#8','NONE','Debian container visudo','container','L5','S',WX,'build DEB','`sudo -n -l` as user in workstation clone: legacy rules gone; systemcheck still runs via privleap','systemcheck full run','no','')
add('Kicksecure/privleap#12','NONE','unit test','unit','L5','S',WX,'build DEB','config with two actions where only first has StreamStdin: second does not get stdin; duplicate key rejected','privleap actions used by systemcheck','no','')
add('Kicksecure/open-link-confirmation#6','NONE','real browsers outside Qubes','harness','L5','S',WX,'build DEB','qvm-open-in-vm with `--foo` style URL into Whonix-WS: rejected; normal URL opens in Tor Browser','normal open','yes','')
add('freedomofpress/securedrop-workstation#2071','NONE','stub qube','harness','L8','L',
    NL+' with SecureDrop Workstation dev install','build dom0 RPM from head','export pubkey to a USB (usbip-emulated in sys-usb) with label containing spaces/quotes','normal export','yes','SDW dev install is heavy')

# ---------- L6 Mirage ----------
MB = BM+' (or nested lab) with the unikernel built reproducibly on AWS from the PR head'
add('mirage/qubes-mirage-firewall#241','NONE','reproducible build hash only','build','L6','S',MB,'build qubes_firewall.xen from head, install as kernel of a throwaway mirage-fw StandaloneVM','boot as ProxyVM between sys-net/uplink and client; NAT port allocation uses seeded RNG (inspect source ports in tcpdump); client browsing/DNS works','normal firewall rules','no','perf2bm has no uplink: use nested lab or local upstream qube')
add('mirage/qubes-mirage-firewall#242','STALE','Traces 51, 61, 65 (booted unikernel, earlier larger variant); new head e76dc9a2 only harness-tested','booted Xen, old variant','L6','M',MB,'same','repeat Trace 51 (accept specialtarget=dns proto=udp + drop: non-DNS packets leak on stock 1c582c8, 0 on head) and unresolved dsthost drop rule','DNS works, accept rules','no','')
add('mirage/mirage-qubes#84','NONE','OCaml shim harness','harness','L6','M',MB,'build mirage-firewall against mirage-qubes head (pin in opam)','oversized qrexec/QubesDB/GUI frames from dom0-side tool or peer: unikernel survives; clipboard raw bytes','firewall normal operation','no','full opam build of the stack on AWS')
add('mirage/shared-memory-ring#46','NONE','OCaml tests','unit','L6','M',MB,'build mirage-firewall with patched shared-memory-ring','malicious netfront in a client qube setting prod > cons + nr_ents (patched Linux netfront module in throwaway client): stock firewall spins, patched rejects','normal traffic','no','needs a hostile frontend kernel module build')
add('palainp/qubes-mirage-dnshole#13','NONE','shim harness','harness','L6','M',MB,'build dnshole unikernel from head','client spoofing another client IP sends DNS: dropped after; blocked domain still NXDOMAIN','normal DNS','no','')
add('reynir/qubes-mirage-ssh-agent#20','NONE','shim harness','harness','L6','M',MB,'build ssh-agent unikernel from head','`qubes.SshAgent` from a Qubes 4.3 client with `+source` argument: works after, fails before; oversized frame dropped','ssh-add key load','no','')
add('robur-coop/qubes-miragevpn#25','NONE','shim harness','harness','L6','M',MB+' plus an OpenVPN server reachable over the uplink','build miragevpn unikernel from head','send fragmented IPv4 through the VPN (ping -s 3000): reassembled packet forwarded after, dropped/garbled before','normal VPN traffic','no','OpenVPN server on AWS/lab qube')

# ---------- L7 Windows ----------
WIN = 'Windows 10/11 evaluation HVM on perf2bm (VT-x, real Xen) installed with qvm-create-windows-qube, QWT built from source with the PR'
WINB = 'Windows evaluation ISO download (needs uplink: fetch on AWS, copy in); QWT build toolchain (qubes-builderv2 windows executor or mingw-w64 cross build of the components, signed test drivers / testsigning mode)'
for pr,sc in [('QubesOS/qubes-core-agent-windows#19','local Windows user calls qrexec-client-vm requesting `Administrator`/SYSTEM handler: stock runs as requested, patched as caller'),
              ('QubesOS/qubes-core-agent-windows#20','`qvm-open-in-vm <winqube> file:///C:/Windows/System32/calc.exe` and `C:\\...calc.exe`: stock starts calc, patched refuses; https URL opens browser'),
              ('QubesOS/qubes-core-agent-windows#21','`qvm-open-in-dvm`-style edit of payload.exe/.bat into Windows qube: stock executes, patched opens in editor and returns edits'),
              ('QubesOS/qubes-gui-agent-windows#15','shrink Windows desktop resolution while seamless/full-screen GUI is active: stock oversize grant read/crash, patched correct size'),
              ('QubesOS/qubes-gui-agent-windows#16','send out-of-range keycodes from a patched dom0 test client (xdotool key with high keycode via qubes-guid): stock crash, patched ignores'),
              ('QubesOS/qubes-windows-utils#11','two Windows users; qrexec pipe server identifies the real client account')]:
    add(pr,'NONE','mingw-w64 build + Wine 10 test (Trace 49)','Wine harness','L7','L',WIN,'install QWT built from release4.3 + PR into the Windows qube',sc,'qvm-copy, qvm-run, GUI, clipboard, network in Windows qube','yes (Windows desktop)',WINB)
add('arkenoi/qubes-win-idd-driver#11','NONE','real policy engine + Xvfb','harness','L7','M',WIN+' + project testbed kit','install the testbed per README from head','tag.Set policy limited to +win-idd-testbed; windowless testbed VM cannot capture dom0 windows','testbed screenshots of real windows still work','yes',WINB)
add('Whonix/Whonix-Installer#5','NONE','lazbuild cross builds + unit tests','build','L7','M','Windows evaluation VM under KVM on AWS (not Qubes) with VirtualBox','build installer exe from head','run installer: finds VBoxManage via registry/Program Files, no recursive C:\\ scan (procmon), quotes args with spaces','install Whonix OVA','yes','Windows ISO; nested VirtualBox inside KVM')

# ---------- L8 builders/boot/misc ----------
add('QubesOS/qubes-builder-archlinux#83','PARTIAL','PR body: full R4.3 template builds on AWS (verification of image contents); not installed/booted in Qubes; latest push 12-11 22:32','build','L8','L',NL,'build archlinux template RPM with qubes-builderv2 from head, `qvm-template install` from local file in lab dom0','boot AppVM from template: no pacman master secret key, pacman -Syu verifies, Qubes repo key trusted','qvm-run, network, updates','no','~1-2 h build on AWS')
add('QubesOS/qubes-builder-gentoo#15','NONE','real Gentoo signatures in container','harness','L8','L','AWS container running qubes-builderv2 gentoo template build','builderv2 with PR head','full gentoo template build fetches stage3 over https and verifies; tampered .DIGESTS refused; template boots in lab','template boot','no','very long gentoo build; may be held as draft')
add('QubesOS/qubes-gentoo#41','NONE','container git tags','harness','L8','M','Gentoo template in lab (from L8 build) ','install updated eclass into template','emerge a qubes package with a rolled-back unsigned tag: refused; normal signed update works; netvm set','emerge @world','no','depends on gentoo template availability')
add('QubesOS/qubes-builder-rpm#161','NONE','Fedora 44 container dnf','container','L8','M',NL,'build fedora-44 template with 3rd-party software via builderv2 with PR head','template has google-chrome.repo https + repo_gpgcheck=1; `dnf install google-chrome-stable` in a qube via sys-net works','template boots','no','needs uplink (nested lab)')
add('QubesOS/qubes-builderv2#272','NONE','unit tests + harness','harness','L8','M','AWS builderv2 host with a local reprepro/rpm publish setup','builderv2 head','sign_rpm with crafted buildinfo filenames: refused; normal sign+publish works','publish flow','no','')
add('QubesOS/qubes-builderv2#273','NONE','Makefile/ksparser in containers','container','L8','L','AWS: builderv2 ISO build then install in KVM','builderv2 head','build ISO with templates; tampered template RPM refused at build; ISO installs and templates verify','ISO boots to firstboot','yes (installer)','full ISO build ~hours and ~20 GB disk: check /srv space')
add('QubesOS/qubes-antievilmaid#49','NONE','Fedora containers with swtpm (seal/unseal)','container','L8','L','throwaway nested Qubes 4.3.2 in KVM on AWS with swtpm TPM 2.0 (QEMU tpm-tis) and TrenchBoot/AEM boot path','install anti-evil-maid RPM built from head','anti-evil-maid-install with a label; seal, reboot, unseal secret shown; symlinked/odd label refused','AEM boot normal','yes (AEM unseal prompt)','swtpm + AEM needs DRTM (TXT/SKINIT) not emulated by QEMU: test TPM-only paths, mark DRTM untested -> draft')
add('QubesOS/qubes-vmm-xen#226','PARTIAL','nested Xen 4.19.6 (QEMU/KVM, minimal PV dom0) built with all release4.3 patches + probe','nested Xen (not Qubes)','L8','M','throwaway nested Qubes 4.3.2 VM on AWS (reboot allowed)','build xen-hypervisor RPM from qubes-vmm-xen release4.3 + PR, install, reboot','create a domain with explicit domid via `xl create` (domid=) or exhaust ids with a probe: stock hangs all domctls, patched returns error and Qubes keeps working','start/stop qubes, qvm-run','no','never reboot shared lab/perf2bm; use a throwaway nested Qubes')
add('QubesOS/rust-vmm#1','NONE','unit/Miri with mocked Xen ioctls','unit','L8','L','Xen host with vhost-user frontend: nested Xen on AWS with a virtio-on-Xen guest (grant mappings) and a vhost-user backend built from head','build vm-memory with xen feature, link a vhost-device (e.g. vsock/console) backend','run backend against a Xen guest using grant mappings; lazy pointer path exercised','device works','no','Qubes does not ship this yet; real-name DCO blocker noted earlier; likely draft')
add('BawdyAnarchist/quBSD#14','NONE','Linux harness (no FreeBSD)','harness','L8','M','FreeBSD 14.x VM under KVM on AWS with quBSD installed per README (jails + Xephyr)','install quBSD from head','repeat the S-qubsd race (jail .Xresources swapped to symlink) on real FreeBSD jails: no host file loaded; jail-to-host eval injection payload refused; xclip keys not stuck','normal qb-cmd -X app launch','yes (Xephyr window)','FreeBSD VM image download + quBSD setup')
add('Rudd-O/ansible-qubes#23','NONE','unit + byte-identical transfers (harness)','harness','L8','S',BM,'install ansible-qubes from head in a mgmt qube','ansible over qrexec (bombshell) to throwaway qubes: playbook with file copy 5 MiB, hostile stderr_len frame from target refused','normal playbook','no','')
add('Gizooyx/qubes-os-helper#2','NONE','pytest with mocked qvm-run','unit','L8','S',BM,'install tool from head in dom0 per README (throwaway)','run the helper formula/tar extraction against a crafted tar with ../ and bad salt name: refused; normal flow works','normal flow','no','')
add('arkenoi/qubes-dispvm-fetch#2','NONE','bypass checks + real curl/tar','harness','L8','S',NL,'install per README','fetch with --file/--sha256 where archive contains extra members: only requested member received','normal fetch','no','needs uplink')
add('QubesOS/qubes-core-agent-linux#712#x','NONE','','','L8','S','','','','','','')
del P['QubesOS/qubes-core-agent-linux#712#x']

missing = [k for k in meta if k not in P]
assert not missing, missing

inv = []
for k, r in meta.items():
    p = P[k]
    links = []
    import re
    links = sorted(set(re.findall(r'https://(?:gist\.github\.com|github\.com/faycalbaklouti|raw\.githubusercontent\.com/faycalbaklouti)[^\s)\]>"]+', r['body'])))
    body_e2e = p['cls'] == 'FULL'
    inv.append(dict(pr=k, url=r['url'], title=r['title'], draft=r['draft'], head_sha=r['head_sha'], head_date=r['head_date'],
                    commits=r['commits'], force_pushes=fp.get(k, []),
                    body_has_linked_e2e_of_current_head=body_e2e, body_public_proof_links=links,
                    classification=p['cls'], best_evidence=p['best_evidence'], evidence_tier=p['evidence_tier'],
                    lane=p['lane'], effort=p['effort'], e2e_plan=None if p['cls']=='FULL' else p['plan'], notes=p['notes']))
json.dump(dict(generated='2026-12-12', source='GitHub API read-only + tracker 72050c1 + runs/completion-20261212', lanes=LANES, prs=inv), open('inventory.json','w'), indent=1)

cnt = collections.Counter(x['classification'] for x in inv)
print(cnt, len(inv))
bylane = collections.defaultdict(list)
for x in inv: bylane[x['lane']].append(x)
for l in sorted(bylane): print(l, len(bylane[l]), collections.Counter(x['classification'] for x in bylane[l]))
