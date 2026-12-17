# LHF-SWEEP-PY-20261217: Python Static-Analysis & Dependency Audit Summary

skills loaded: clear-human-communication, qubes-description-quality, qubes-code-quality 2026-12-17T00:43Z

Mechanical static-analysis and dependency-vulnerability sweep over all Python repositories in `/srv/qubes-lab/repos` (260 clones, including the 56 added on 17 Dec) and `/srv/qubes-lab/community-repos` (34 clones), excluding `/srv/qubes-lab/forks/linux-next`. Every boundary hit was read in source code and cross-checked against `/srv/qubes-lab/tracker/advisories/` (122 files) and existing lane leads.

Result: 3 unreported leads (1 Medium in Qubes CI/openQA infrastructure, 1 Low-Medium in third-party `maqp/tfc` runtime dependency pins, 1 Low availability/OOM bug in Whonix/Kicksecure `systemcheck`). Zero new high-severity Qubes OS dom0/guest boundary issues were found by these mechanical tools in the shipped core Qubes OS Python packages.

## 1. Environment & Tool Versions

- **Execution host:** `aws` lab host (`boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, 32 vCPU, Ubuntu Linux, Python `3.12.3`).
- **Tool installation directory:** `/srv/qubes-lab/tools/py-venv` (isolated venv, system Python untouched); Semgrep rulesets cached under `/srv/qubes-lab/tools/semgrep-rules/`.

| Tool | Version | Invocation / Ruleset | Raw Output Path |
|---|---|---|---|
| `semgrep` | `1.189.0` | `p/python` + `p/security-audit` (`--no-git-ignore --metrics=off` across all `.py` and Python shebang scripts) | `raw/semgrep/` |
| `bandit` | `1.9.4` | `-ll` (Medium & High severity; passed all `.py` and extensionless Python shebang files explicitly because `bandit -r` skips extensionless scripts) | `raw/bandit/` |
| `pip-audit` | `2.10.1` | `-r <manifest> --no-deps --disable-pip` across all 10 pinned `requirements*.txt` / `poetry.lock` files + 16 Qubes Python packaging repo pins | `raw/pip-audit/` |

Parse exceptions handled manually:
- `semgrep` emitted 1 `PartialParsing` warning on `repos/tor-control-panel/usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel_lib.py:632-659` (Python 3.12 multiline f-string). Lines `620-760` were inspected manually: the function formats validated `tor_conf_info` fields and writes to the privileged FIFO with no shell execution or injection surface.
- `bandit` reported 1 AST syntax error on `community/tasket__wyng-util-qubes/old/qubes-wyng-util_poc` (archived Python 2 prototype, not runtime `src/wyng-util-qubes`).

## 2. Hit Counts & Triage Breakdown

| Tool | Raw Hits | Test-Only Hits (skipped) | Triaged Rows (`triage.tsv`) | `false positive` | `not reachable from another qube` | `known` | `possible issue` |
|---|---:|---:|---:|---:|---:|---:|---:|
| `semgrep` (`p/python`, `p/security-audit`) | 138 | 66 | 72 | 21 | 38 | 11 | 2 |
| `bandit` (`-ll`) | 566 | 424 | 142 | 28 | 97 | 15 | 2 |
| `pip-audit` (pinned deps) | 225 raw (151 unique CVEs) | 0 | 40 (pkg-manifest pairs) | 0 | 35 | 0 | 5 |
| **Total** |; | 490 | **254** | **49** | **170** | **26** | **9** |

Additional targeted sanity checks across all 81 in-scope non-test Python trees (`tarfile.extractall`, `shutil.unpack_archive`, `yaml.load`, `pickle.load`, `verify=False`, `tempfile.mktemp`, and non-constant-time `hmac` `==`/`!=`) confirmed no other missed Python low-hanging fruits beyond items already covered by Advisories 34, 53, 55, 56, 57, and 75 or our 3 leads below.

Vendored/override Python directories found across all repos (`raw/pip-audit/vendored_python.json`): 6 `test-packages/` mock stub directories (unit-test only) plus `qubes-mgmt-salt/python-override/certifi/` (a tiny 20-line wrapper pointing `certifi.where()` at the system CA bundle `/etc/ssl/certs/ca-certificates.crt` or `/etc/pki/tls/certs/ca-bundle.crt`, clean). All 16 pinned Qubes Python packaging repositories (`qubes-salt` `3007.15`, `qubes-pykickstart` `3.72`, `qubes-linux-gbulb` `0.6.6`, `qubes-python-fido2` `1.2.0`, `qubes-python-u2flib-host` `3.0.3`, `qubes-python-qasync` `0.27.1`, `qubes-pytest` `9.1.1`, etc.) returned **0 CVEs** under `pip-audit`. All 32 vulnerable pinned packages in `securedrop-client` and `securedrop-workstation` `poetry.lock` files belong strictly to `[tool.poetry.group.dev.dependencies]` (primarily transitive dependencies of `semgrep`, `pytest`, and `pytest-httpbin`) and do not ship into SecureDrop Qubes VMs or dom0.

## 3. Leads Ranked by Plausible Severity

| Rank | Plausible Severity | Lead File | Target Component & Boundary | Summary |
|---:|---|---|---|---|
| 1 | **Medium** (CI/openQA infra, folder `02`) | `leads/openqa-tests-qubesos-gitlab-api-validation-bypass-and-injection.md` | `openqa-tests-qubesos` (`api/gitlab_api.py`) + `qubes-continuous-integration` (`scripts/start-openqa-repo`): GitHub PR comment -> GitLab `main` -> openQA API server & openQA worker | `re.match(r"[a-zA-Z0-9_,= -]*", comment_body)` at `api/gitlab_api.py:492` lacks an end anchor and matches every string unconditionally. With `PR_LABEL`, `schedule_pr_build()` forwards 13 unvalidated parameters to GitLab `main`, where `start-openqa-repo` interpolates them unescaped into JSON (`params.txt`) sent with `CI_JOB_TOKEN` to `POST /api/run_test`. That enables JSON key injection (overriding `REPO_JOB` -> SSRF at `api/gitlab_api.py:337` and unvalidated `VERSION`/`TEST_TEMPLATES` in `buildid`) and passes unvalidated variables (`WHONIX_REPO`, `TEST_TEMPLATES`, `DEFAULT_TEMPLATE`, `QUBES_TEST_MGMT_TPL`, `DISTUPGRADE_TEMPLATES`, `SELINUX_TEMPLATES`) via `openqa-cli` into shell `assert_script_run()` calls in openQA test modules (`tests/update.pm:70`, `tests/update2.pm:155`, `tests/system_tests.pm:52,57`). Distinct from Advisory 75 (`#70`). |
| 2 | **Low-Medium** (community Relay VM, folder `02`) | `leads/maqp-tfc-pinned-vulnerable-urllib3-and-cryptography.md` | `maqp/tfc` (`install/requirements-relay.txt`, `install/requirements.txt`): remote `.onion` contact server -> TFC Relay VM | Runtime hash-pinned `urllib3==2.6.3` carries three streaming-API DoS CVEs (`CVE-2026-97689`, `CVE-2026-97688`, `CVE-2026-44432`) reachable via `session.get(..., stream=True)` in `src/relay/client/get_files.py:51` and `get_messages.py:68`. Both runtime manifests also pin `cryptography==46.0.6` (`CVE-2026-39892`, `GHSA-537c-gmf6-5ccf`, `CVE-2026-69247..69249`), `certifi==2026.2.25` (`PYSEC-2026-4320`), and `idna==3.11` (`CVE-2026-45409`). Distinct from Advisory 55. |
| 3 | **Low** (`sys-whonix` gateway DoS/OOM, folder `02`) | `leads/systemcheck-canary-download-unbounded-response.md` | `Kicksecure/systemcheck` (`usr/libexec/systemcheck/canary-download:82-98`): remote canary `.onion` server -> `sys-whonix` gateway | `requests.get(url, proxies=proxies)` omits `stream=True`, `allow_redirects=False`, and `timeout=`, buffering and gunzipping the entire HTTP response in `sys-whonix` memory before checking `len(data.content) > 10000` at line 95. Exact sibling of Advisory 34 `SDW-01` (`sdwdate/usr/bin/url_to_unixtime:120`), still unfixed in `systemcheck`. |

## 4. Repository Scope Accounting

Total repositories inventoried: **294** (260 in `/srv/qubes-lab/repos` + 34 in `/srv/qubes-lab/community-repos`; `/srv/qubes-lab/forks/linux-next` skipped per brief). Complete per-repository table saved in `raw/repo_scope.tsv`.

- **In-scope Python repositories scanned (`semgrep` + `bandit -ll`):** **81** (64 in `repos/`, 17 in `community-repos/`, **1572** `.py` files and extensionless Python shebang scripts).
- **Python packaging repositories (version pins audited via `pip-audit`, 0 runtime `.py`):** **15** additional packaging-only repos (plus `qubes-python-cffi` listed in out-of-scope Python below; 16 total pinned versions, 0 CVEs).
- **Out-of-scope Python-containing repositories:** **22** (listed individually below with exclusion reasons).
- **Non-Python repositories (out of scope):** **160** in `repos/` and **16** in `community-repos/` (zero `.py` files and zero Python shebang scripts; C/Shell/Rust/OCaml/Salt/RPM/docs).

### 4.1 In-Scope Repositories Scanned (81)

| Group | Repository | Python Files/Scripts | Semgrep Hits | Bandit (`-ll`) Hits | Reason In Scope |
|---|---|---:|---:|---:|---|
| `community` | `CertainLach__nixos-qubes` | 1 | 0 | 0 | NixOS qube agent/tools |
| `community` | `Rudd-O__ansible-qubes` | 21 | 3 | 0 | dom0 Ansible connection plugin and qrun/qssh/bombshell |
| `community` | `Rudd-O__git-remote-qubes` | 6 | 0 | 0 | cross-qube git remote server/client/copier |
| `community` | `Rudd-O__qubes-network-server` | 7 | 0 | 0 | dom0/netvm routing manager |
| `community` | `Rudd-O__qubes-pass` | 1 | 0 | 0 | cross-qube password store qrexec helper |
| `community` | `Rudd-O__qubes-shared-folders` | 10 | 4 | 2 | dom0/qube shared folders qrexec RPCs and UI |
| `community` | `a-barinov__liteqube` | 1 | 0 | 0 | cross-qube mailer script |
| `community` | `ben-grande__qusal` | 1 | 0 | 0 | dom0 Salt sys-cacher admin tag script |
| `community` | `codewhitesec__qubes-keepass` | 1 | 1 | 1 | cross-qube KeePass qrexec helper |
| `community` | `freedomofpress__securedrop-client` | 51 | 2 | 37 | SecureDrop cross-qube proxy, export, keyring, log, client |
| `community` | `freedomofpress__securedrop-workstation` | 75 | 3 | 8 | dom0 SecureDrop Workstation Salt/qrexec tools and USB attach |
| `community` | `kushaldas__qubes_ansible` | 3 | 0 | 0 | dom0 Ansible module/connection plugin |
| `community` | `maqp__tfc` | 228 | 0 | 2 | cross-qube TFC transmitter/receiver/relay |
| `community` | `raffaeleflorio__qubes-url-redirector` | 1 | 0 | 0 | cross-qube URL redirector |
| `community` | `rustybird__qubes-split-dm-crypt` | 1 | 0 | 0 | cross-qube split-dm-crypt.SendKey+random RPC service |
| `community` | `tasket__wyng-backup` | 2 | 4 | 11 | dom0 backup tool parsing untrusted remote archives |
| `community` | `tasket__wyng-util-qubes` | 2 | 0 | 2 | dom0 wrapper for wyng-backup interacting with qubes |
| `repos` | `anon-gw-anonymizer-config` | 1 | 0 | 0 | Whonix gateway tor-wait-for-network helper |
| `repos` | `helper-scripts` | 104 | 7 | 10 | Whonix/Kicksecure shared Python CLI/library helpers |
| `repos` | `kloak` | 1 | 0 | 0 | Whonix/Kicksecure find_wl_compositor |
| `repos` | `msgcollector` | 5 | 0 | 0 | Whonix/Kicksecure GUI notification/message collector |
| `repos` | `onion-grater` | 2 | 0 | 0 | Whonix gateway (sys-whonix) Tor ControlPort filter |
| `repos` | `openqa-tests-qubesos` | 16 | 14 | 39 | openQA CI trigger/reporting/investigator scripts |
| `repos` | `privleap` | 14 | 2 | 4 | Kicksecure/Whonix privilege escalation broker (privleapd, leapctl, leaprun) |
| `repos` | `qubes-anaconda-addon` | 15 | 0 | 0 | dom0 initial setup / installer policy configuration |
| `repos` | `qubes-ansible` | 28 | 0 | 0 | dom0/mgmt-qube Ansible connection/strategy plugins and qrexec policy manager |
| `repos` | `qubes-app-linux-img-converter` | 4 | 0 | 0 | cross-qube/DispVM image converter client/scripts |
| `repos` | `qubes-app-linux-input-proxy` | 4 | 0 | 0 | dom0/sys-usb input proxy extension and qubes-input-trigger |
| `repos` | `qubes-app-linux-pdf-converter` | 17 | 1 | 20 | cross-qube/DispVM PDF converter client/server |
| `repos` | `qubes-app-linux-split-gpg2` | 12 | 3 | 3 | GPG vault backend parsing untrusted gpg-agent protocol over qrexec |
| `repos` | `qubes-app-linux-usb-proxy` | 6 | 0 | 0 | dom0/sys-usb USB passthrough extension and usb-reset |
| `repos` | `qubes-app-shutdown-idle` | 7 | 0 | 0 | qube/dom0 idle shutdown monitor |
| `repos` | `qubes-app-split-browser` | 2 | 0 | 0 | cross-qube split-browser command/X11 helper scripts |
| `repos` | `qubes-app-split-git` | 1 | 1 | 2 | cross-qube git-remote-qrexec helper |
| `repos` | `qubes-app-u2f` | 29 | 1 | 2 | sys-usb/client U2F and CTAP2.1 proxy |
| `repos` | `qubes-builder-github` | 7 | 1 | 13 | legacy GitHub webhook/upload helpers (check if any live surface remains) |
| `repos` | `qubes-builderv2` | 91 | 42 | 28 | build chain, executors (qubes/docker/podman/local), plugins, sig/artifact handling |
| `repos` | `qubes-builderv2-github` | 24 | 5 | 16 | GitHub webhook/command parser and BuildLog RPC service |
| `repos` | `qubes-continuous-integration` | 2 | 0 | 0 | CI build/install scripts (gitlab-installv2, gitlab-reprotestv2) |
| `repos` | `qubes-core-admin` | 153 | 13 | 180 | dom0 qubesd, ext/, storage, firewall, backup, qmemman, qrexec RPCs |
| `repos` | `qubes-core-admin-addon-bridge-device` | 2 | 0 | 2 | dom0 qubesd extension for bridge devices |
| `repos` | `qubes-core-admin-addon-kicksecure` | 6 | 0 | 0 | dom0 qubesd extension for Kicksecure qubes |
| `repos` | `qubes-core-admin-addon-whonix` | 7 | 0 | 0 | dom0 qubesd extension enforcing Whonix netvm/tag invariants |
| `repos` | `qubes-core-admin-client` | 107 | 9 | 143 | dom0/admin-qube CLI, Admin API client, backup/restore, qvm-template |
| `repos` | `qubes-core-admin-linux` | 52 | 4 | 8 | dom0 update tooling (vmupdate, qubes-receive-updates, qubes.repos.*, uki-generate) |
| `repos` | `qubes-core-agent-linux` | 28 | 2 | 2 | service qubes & AppVMs: qubesagent/firewall.py, qrexec services (StartApp, qrun-in-vm, xdg-icon, sync-clock) |
| `repos` | `qubes-core-qrexec` | 46 | 5 | 3 | dom0 qrexec policy daemon, parser, policy.RegisterArgument, ask prompt agent |
| `repos` | `qubes-desktop-linux-common` | 6 | 3 | 0 | dom0 qubesappmenus/receive.py parsing untrusted qube desktop entries/icons |
| `repos` | `qubes-desktop-linux-i3-settings-qubes` | 1 | 0 | 0 | dom0 i3 status script reading qube state |
| `repos` | `qubes-desktop-linux-kde` | 1 | 0 | 0 | dom0 KDE color palette generator |
| `repos` | `qubes-desktop-linux-manager` | 98 | 2 | 2 | dom0/sys-gui QUI tray, updater, global config, policy/USB GUI |
| `repos` | `qubes-desktop-linux-menu` | 26 | 0 | 1 | dom0/sys-gui application menu rendering qube metadata |
| `repos` | `qubes-disk-password-gui` | 5 | 0 | 0 | dom0 disk password management GUI |
| `repos` | `qubes-dist-upgrade` | 2 | 0 | 0 | dom0 release upgrade scripts |
| `repos` | `qubes-dummy-psu` | 1 | 0 | 0 | qrexec service qubes.PowerSupply |
| `repos` | `qubes-g2g-report` | 8 | 0 | 3 | build/component report builder |
| `repos` | `qubes-gui-agent-linux` | 1 | 0 | 0 | qube side GUI window icon sender (icon-sender) |
| `repos` | `qubes-gui-daemon` | 6 | 0 | 0 | dom0/sys-gui: mic.py and window-icon-updater/icon-receiver |
| `repos` | `qubes-infrastructure-mirrors` | 5 | 0 | 0 | mirror integrity checker parsing remote repodata |
| `repos` | `qubes-linux-utils` | 5 | 0 | 0 | dom0/qube imgconverter (qubesimgconverter) decoding untrusted images |
| `repos` | `qubes-manager` | 32 | 0 | 0 | dom0/sys-gui Qube Manager, backup/restore/template/firewall/clipboard GUI |
| `repos` | `qubes-mgmt-salt` | 8 | 1 | 2 | dom0 Salt orchestration (qubesctl, ssh-wrapper, yaml-dumper) |
| `repos` | `qubes-mgmt-salt-base` | 15 | 0 | 0 | dom0 Salt grains/modules reading qube/PCI/Whonix state |
| `repos` | `qubes-mgmt-salt-base-overrides` | 6 | 0 | 0 | dom0 Salt config/URL patch overrides |
| `repos` | `qubes-mgmt-salt-base-topd` | 6 | 0 | 0 | dom0 Salt topd modules |
| `repos` | `qubes-mgmt-salt-dom0-qvm` | 2 | 0 | 0 | dom0 Salt qvm states/modules |
| `repos` | `qubes-mgmt-salt-dom0-update` | 1 | 0 | 0 | dom0 Salt update module |
| `repos` | `qubes-remote-support` | 3 | 0 | 0 | dom0 remote support GUI configuring remote tunnels |
| `repos` | `qubes-video-companion` | 14 | 0 | 8 | cross-qube video/screen sharing extension and sender/receiver |
| `repos` | `qubes-whonix` | 1 | 0 | 0 | Qubes-Whonix gateway/workstation replace-ips helper |
| `repos` | `repository-dist` | 3 | 0 | 0 | Whonix/Kicksecure apt repository wizard |
| `repos` | `sdwdate` | 11 | 0 | 1 | Whonix gateway time synchronization fetching remote Tor endpoints |
| `repos` | `sdwdate-gui` | 8 | 0 | 0 | Whonix gateway/workstation sdwdate GUI server/client |
| `repos` | `security-misc` | 3 | 0 | 0 | Kicksecure/Whonix fm-shim-frontend |
| `repos` | `setup-wizard-dist` | 4 | 0 | 1 | Whonix/Kicksecure setup wizard |
| `repos` | `sysmaint-panel` | 3 | 0 | 0 | Kicksecure/Whonix sysmaint GUI panel |
| `repos` | `systemcheck` | 2 | 0 | 1 | Whonix/Kicksecure canary-download and JSON parser |
| `repos` | `tb-updater` | 1 | 0 | 2 | Whonix/Kicksecure Tor Browser remote version parser |
| `repos` | `tor-control-panel` | 9 | 0 | 0 | Whonix gateway Tor configuration & torrc validator |
| `repos` | `vm-config-dist` | 3 | 0 | 0 | Whonix/Kicksecure wlr-resize-watcher |
| `repos` | `xen` | 67 | 5 | 7 | Xen toolstack Python code (tools/pygrub parsing guest disks, tools/python) |

### 4.2 Out-of-Scope Python-Containing Repositories (22)

| Group | Repository | `.py` / Shebang | Reason Out of Scope |
|---|---|---:|---|
| `community` | `unman__shaker` | 1/0 | Only vendored upstream Poetry installer in docs (qubes-doc/install-poetry.py); shaker runtime formulas are Salt/shell |
| `repos` | `grub-upstream` | 3/0 | Build-time code generators only (gentpl.py, util/import_*.py); not runtime Python in dom0 or qubes |
| `repos` | `qubes-app-linux-split-gpg` | 5/0 | Python files are integration tests only (tests/); runtime split-gpg code is C/shell (covered by C/SH sweeps) |
| `repos` | `qubes-app-linux-split-ssh` | 3/0 | Python files are integration tests only (tests/); runtime split-ssh code is shell (covered by SH sweep) |
| `repos` | `qubes-artwork` | 1/0 | Build-time icon generator only (bin/mkpadlock.py); no runtime execution |
| `repos` | `qubes-builder` | 3/2 | Retired Qubes Builder v1 (replaced by qubes-builderv2; qubes-code-quality C0.6) |
| `repos` | `qubes-builder-debian` | 0/1 | Retired Qubes Builder v1 Debian helper script (scripts/debian-parser) |
| `repos` | `qubes-core-qubesdb` | 1/0 | Only python/setup.py build script for C extension; runtime QubesDB is C (covered by C sweep) |
| `repos` | `qubes-core-vchan-socket` | 3/0 | Python files are unit tests only (tests/); runtime libvchan-socket is C |
| `repos` | `qubes-doc` | 4/0 | Sphinx documentation build scripts (conf.py, _ext/) and docs requirements.txt only; never runs in dom0 or qubes (requirements.txt still audited by pip-audit) |
| `repos` | `qubes-gui-agent-xen-hvm-stubdom` | 0/1 | Build-time keycode table generator only (gui-agent-qemu/gen-keycode2scancode); runtime stubdom GUI agent is C |
| `repos` | `qubes-infrastructure` | 1/0 | Internal GitLab ISO build trigger script (build-infra/trigger-iso-build.py); not shipped in Qubes OS and parses no qube input |
| `repos` | `qubes-linux-kernel` | 1/0 | Maintainer kernel-version bump script only (kernel-updater.py); not shipped in dom0 or qubes |
| `repos` | `qubes-python-cffi` | 1/0 | Retired packaging repo (.qubesbuilder is {}) with debian packaging helper only; pinned version (cffi==1.9.1) checked via pip-audit |
| `repos` | `qubes-python-hid` | 1/0 | Retired packaging repo (.qubesbuilder is {}) with setup.py only; Cython/C runtime audited in Advisory 53 |
| `repos` | `qubes-rpm` | 1/0 | Retired packaging repo (no .qubesbuilder) with single test.py script |
| `repos` | `qubes-secpack` | 1/1 | Maintainer signing/proof-of-freshness utilities (utils/); not shipped in dom0 or qubes |
| `repos` | `qubes-vmm-xen-win-pvdrivers-xenbus` | 4/0 | Windows driver build helper scripts only (build.py, clean.py, get_xen_headers.py, kdfiles.py); runtime driver is C |
| `repos` | `qubes-vmm-xen-win-pvdrivers-xeniface` | 3/0 | Windows driver build helper scripts only (build.py, clean.py, kdfiles.py); runtime driver is C |
| `repos` | `securedrop-workstation-keyring` | 1/0 | CI/maintainer key-expiry check script only (scripts/check-signing-key-expiry.py); not runtime |
| `repos` | `tests-hw-setup` | 1/6 | Qubes openQA hardware lab Salt testbed control scripts (states/thor/*); not shipped in Qubes OS |
| `repos` | `usability-misc` | 0/1 | VirtualBox-only SysRq helper (usr/bin/virtualbox-send-sysrq); unused on Qubes OS / Xen |

### 4.3 Qubes Python Packaging Repositories Checked via `pip-audit` (16 pins, 0 CVEs)

| Repository | Packaging Status | Pinned Version | `pip-audit` Result |
|---|---|---|---|
| `qubes-linux-gbulb` | active (.qubesbuilder host+vm) | `gbulb==0.6.6` | 0 CVEs |
| `qubes-pykickstart` | active (.qubesbuilder host-fc41) | `pykickstart==3.72` | 0 CVEs |
| `qubes-pytest` | active (.qubesbuilder host) | `pytest==9.1.1` | 0 CVEs |
| `qubes-python-cffi` | retired (.qubesbuilder={}) | `cffi==1.9.1` | 0 CVEs |
| `qubes-python-daemon` | retired (no .qubesbuilder) | `python-daemon==2.2.3` | 0 CVEs |
| `qubes-python-fido2` | active (.qubesbuilder vm-bookworm) | `fido2==1.2.0` | 0 CVEs |
| `qubes-python-lockfile` | retired (no .qubesbuilder) | `lockfile==0.11.0` | 0 CVEs |
| `qubes-python-looseversion` | active (.qubesbuilder vm-bookworm) | `looseversion==1.3.0` | 0 CVEs |
| `qubes-python-objgraph` | active (.qubesbuilder host+vm) | `objgraph==3.6.2` | 0 CVEs |
| `qubes-python-panflute` | active (.qubesbuilder host+vm) | `panflute==1.12.5` | 0 CVEs |
| `qubes-python-pytest-asyncio` | active (.qubesbuilder host) | `pytest-asyncio==1.4.0` | 0 CVEs |
| `qubes-python-qasync` | active (.qubesbuilder host+vm) | `qasync==0.27.1` | 0 CVEs |
| `qubes-python-quamash` | retired (no .qubesbuilder) | `Quamash==0.6.1` | 0 CVEs |
| `qubes-python-u2flib-host` | active (.qubesbuilder host+vm) | `python-u2flib-host==3.0.3` | 0 CVEs |
| `qubes-python-xcffib` | retired (vm-buster only) | `xcffib==0.8.1` | 0 CVEs |
| `qubes-salt` | active (.qubesbuilder host-fc37/fc41) | `salt==3007.15` | 0 CVEs |

## 5. Deliverables & Constraints Check

- Lane directory on `aws`: `/srv/qubes-lab/runs/completion-20261212/LHF-SWEEP-PY-20261217/`
  - `SUMMARY.md` (this file)
  - `triage.tsv` (254 triaged rows across `semgrep`, `bandit`, and `pip-audit`)
  - `leads/` (3 defensive lead notes)
  - `raw/` (`semgrep/`, `bandit/`, `pip-audit/`, `repo_scope.tsv`, `full_python_inventory.json`, `scan_summary.json`, `all_semgrep_hits.json`, `all_bandit_hits.json`, `known_findings_index.json`)
  - `STATUS` (`done`)
- No subagents started; no GitHub, mail, or Matrix posts made; no VMs or nested labs booted; no submitted code or public user-facing prose written.

## 6. Model Record

- **Scoping & repository inventory:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- **Tool installation & scanning (`semgrep`, `bandit`, `pip-audit`):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- **Source triage, deduplication, lead notes, and `SUMMARY.md`:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- **Refusal fallbacks:** none.
## 7. Style Check Note

Ran `style-check --kind issue` on `SUMMARY.md` and the three `leads/*.md` files. All FAIL/WARN lines stem from public-post gates (missing public AI disclosure trailer, required model names, internal lane paths/IDs, bold-label metadata lines, and code-reference identifier density); these files are internal lane notes for the follow-up verifier lane, and any future public post will be rewritten by a Claude writer lane through the submission council.
