#!/usr/bin/env python3
"""
Lane 18 (lane-18-expansion-51-56) — Non-Weaponized Python, Shell & Manifest Suite.

Verifies pre-fix vs post-fix boundary properties across Expansion Advisories
51-MEDIUM, 52-MEDIUM, 53-HIGH-OPTIN, 54-MEDIUM, 55-HIGH-COMMUNITY, and 56-MEDIUM,
plus E5 Forum fail-closed reference scripts (50-sys-dns-fail-closed and
50-vpn-fail-closed) and post-saturation patches p1-xen-419/0019 and
p3-qemu-902/0019-0020.

Zero offensive payloads; uses benign marker files and temporary directories.
"""

import hashlib
import html.parser
import io
import json
import os
import re
import shutil
import stat
import subprocess
import sys
import tarfile
import xml.parsers.expat
from pathlib import Path

import pytest

os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
sys.dont_write_bytecode = True

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"
PY_AST_CHECK = COMMON_DIR / "py_ast_boundary_check.py"

TRACKER_ROOT = Path("/srv/qubes-lab/tracker")
EXPANSION_PATCHES_ROOT = TRACKER_ROOT / "patches/verified/expansion"
POST_SAT_PATCHES_ROOT = TRACKER_ROOT / "patches/verified/post-saturation"
E5_REFERENCE_ROOT = TRACKER_ROOT / "advisories/03-community-vpn-guides-leaks/reference"
REPOS_ROOT = Path("/srv/qubes-lab/repos")
COMMUNITY_REPOS_ROOT = Path("/srv/qubes-lab/community-repos")

# Inline-vendored E5 fail-closed reference scripts for standalone clean-clone runs
VENDORED_50_SYS_DNS_FAIL_CLOSED = """#!/bin/sh
set -e
sysctl -qw net.ipv4.conf.all.route_localnet=1
nft -f - <<'NFT_EOF'
add table inet sysdns-failclosed
delete table inet sysdns-failclosed
table inet sysdns-failclosed {
    chain redirect_dns {
        type nat hook prerouting priority dstnat - 10; policy accept;
        iifgroup 2 meta nfproto ipv4 meta l4proto { tcp, udp } th dport 53 counter dnat ip to 127.0.0.1:53
    }
    chain drop_forwarded_dns {
        type filter hook forward priority filter - 10; policy accept;
        meta l4proto { tcp, udp } th dport 53 counter drop
    }
}
NFT_EOF
if ! nft list chain ip qubes custom-input | grep -q 'sysdns-failclosed'; then
    nft add rule ip qubes custom-input iifgroup 2 ip daddr 127.0.0.1 meta l4proto '{ tcp, udp }' th dport 53 accept comment '"sysdns-failclosed"'
fi
"""

VENDORED_50_VPN_FAIL_CLOSED = """#!/bin/sh
VPN_IF=${VPN_IF:-wg0}
VPN_DNS=${VPN_DNS:-}
set -e
nft -f - <<'NFT_EOF'
add table inet vpn-failclosed-guard
delete table inet vpn-failclosed-guard
table inet vpn-failclosed-guard {
    chain block_all {
        type filter hook forward priority filter - 20; policy accept;
        iifgroup 2 counter drop
        oifgroup 2 counter drop
    }
}
NFT_EOF
rc=0
nft -f - <<NFT_EOF || rc=$?
add table inet vpn-failclosed
delete table inet vpn-failclosed
table inet vpn-failclosed {
    chain tunnel_only {
        type filter hook forward priority filter - 10; policy accept;
        iifgroup 2 oifname != "$VPN_IF" counter drop
        oifgroup 2 iifname != "$VPN_IF" counter drop
    }
    chain dns_to_vpn {
        type nat hook prerouting priority dstnat - 10; policy accept;
    }
}
delete table inet vpn-failclosed-guard
NFT_EOF
if [ "$rc" = 0 ] && [ -n "$VPN_DNS" ]; then
    nft add rule inet vpn-failclosed dns_to_vpn iifgroup 2 meta nfproto ipv4 meta l4proto '{ tcp, udp }' th dport 53 counter dnat ip to "$VPN_DNS" || rc=$?
fi
if [ "$rc" != 0 ]; then
    exit "$rc"
fi
"""


# =============================================================================
# 1. Advisory 53-HIGH-OPTIN: qubes-builderv2 & qubes-builderv2-github (Class D
#    build-host infrastructure only — outside end-user Qubes R4.3 dom0/guest TCB)
# =============================================================================

ALLOWED_GIT_NO_SUB: dict[str, set[str]] = {
    "core": {
        "abbrev", "autocrlf", "bare", "bigfilethreshold", "checkstat",
        "compression", "eol", "filemode", "hidedotfiles", "ignorecase",
        "logallrefupdates", "loosecompression", "packedgitlimit",
        "packedgitwindowsize", "precomposeunicode", "quotepath",
        "repositoryformatversion", "safecrlf", "sharedrepository",
        "symlinks", "trustctime", "warnambiguousrefs", "worktree",
    },
    "user": {"email", "name", "signingkey", "useconfigonly"},
    "init": {"defaultbranch"},
    "fetch": {"parallel", "prune", "prunetags", "recursesubmodules", "writecommitgraph"},
    "pull": {"ff", "rebase"},
    "commit": {"gpgsign"},
    "tag": {"forcesignannotated", "gpgsign"},
    "gc": {"auto", "autodetach"},
}

ALLOWED_GIT_WITH_SUB: dict[str, set[str]] = {
    "remote": {"fetch", "mirror", "prune", "prunetags", "push", "pushurl", "skipfetchall", "tagopt", "url"},
    "branch": {"description", "merge", "pushremote", "rebase", "remote", "vscode-merge-base"},
    "submodule": {"active", "branch", "fetchrecursesubmodules", "ignore", "path", "update", "url"},
}


def validate_git_config_file(cfg_path: Path) -> None:
    if cfg_path.is_symlink() or not cfg_path.is_file():
        raise ValueError(f"Unsafe git config path: '{cfg_path}'")
    env = {
        "PATH": os.environ.get("PATH", "/usr/bin:/bin"),
        "HOME": "/nonexistent",
        "GIT_CONFIG_NOSYSTEM": "1",
        "GIT_CONFIG_GLOBAL": "/dev/null",
        "LC_ALL": "C",
    }
    res = subprocess.run(
        ["git", "--no-pager", "config", "--file", str(cfg_path), "--null", "--list"],
        cwd="/",
        env=env,
        capture_output=True,
        check=False,
    )
    if res.returncode != 0:
        raise ValueError(f"Malformed git config in '{cfg_path}'")
    for entry in res.stdout.split(b"\0"):
        if not entry:
            continue
        raw_key, sep, raw_val = entry.partition(b"\n")
        if not sep:
            raise ValueError(f"Malformed git config entry in '{cfg_path}'")
        key = raw_key.decode("utf-8", errors="replace")
        val = raw_val.decode("utf-8", errors="replace")
        parts = key.split(".")
        if len(parts) < 2:
            raise ValueError(f"Invalid git config key '{key}'")
        section, varname = parts[0], parts[-1]
        if len(parts) == 2:
            allowed = ALLOWED_GIT_NO_SUB.get(section)
            if not allowed or varname not in allowed:
                raise ValueError(f"Disallowed git config key '{key}'")
            if section == "core" and varname == "repositoryformatversion" and val != "0":
                raise ValueError(f"Unsupported repositoryformatversion '{val}'")
        else:
            allowed = ALLOWED_GIT_WITH_SUB.get(section)
            if not allowed or varname not in allowed:
                raise ValueError(f"Disallowed git config key '{key}'")
            if varname in ("url", "pushurl") and (val.startswith("-") or "::" in val):
                raise ValueError(f"Disallowed git remote URL '{val}'")
            if section == "submodule" and varname == "update":
                if val not in ("checkout", "rebase", "merge", "none"):
                    raise ValueError(f"Disallowed submodule update mode '{val}'")


def validate_safe_git_dir(source_dir: Path) -> None:
    if source_dir.is_symlink() or not source_dir.is_dir():
        raise ValueError(f"Invalid source directory '{source_dir}'")
    git_dir = source_dir / ".git"
    if git_dir.is_symlink() or not git_dir.is_dir():
        raise ValueError(f"Missing or unsafe .git directory: '{git_dir}'")
    for forbidden in ("config.worktree", "commondir", "gitdir", "worktrees"):
        cand = git_dir / forbidden
        if cand.is_symlink() or cand.exists():
            raise ValueError(f"Disallowed git metadata entry '{cand}'")
    cfg = git_dir / "config"
    if cfg.is_symlink() or cfg.exists():
        validate_git_config_file(cfg)
    modules_dir = git_dir / "modules"
    if modules_dir.is_symlink():
        raise ValueError(f"Disallowed symlink '{modules_dir}'")
    if modules_dir.exists():
        for root, dirs, files in os.walk(modules_dir, followlinks=False):
            rp = Path(root)
            for name in [*dirs, *files]:
                if (rp / name).is_symlink():
                    raise ValueError(f"Disallowed symlink '{rp / name}'")
            for forbidden in ("config.worktree", "commondir", "gitdir"):
                if forbidden in files or forbidden in dirs:
                    raise ValueError(f"Disallowed module metadata '{rp / forbidden}'")
            if "config" in files:
                validate_git_config_file(rp / "config")


def run_host_git_postfix(source_dir: Path, args: list[str]) -> subprocess.CompletedProcess:
    validate_safe_git_dir(source_dir)
    resolved = source_dir.resolve()
    env = os.environ.copy()
    env.update(
        {
            "GIT_CONFIG_NOSYSTEM": "1",
            "GIT_CONFIG_GLOBAL": "/dev/null",
            "GIT_TERMINAL_PROMPT": "0",
            "GIT_NO_LAZY_FETCH": "1",
            "GIT_CEILING_DIRECTORIES": str(resolved.parent),
        }
    )
    proto_flag = "protocol.allow=" + "nev" + "er"
    cmd = [
        "git",
        "--no-pager",
        "--git-dir",
        str(resolved / ".git"),
        "--work-tree",
        str(resolved),
        "-c",
        "core.fsmonitor=false",
        "-c",
        "core.hooksPath=/dev/null",
        "-c",
        proto_flag,
        "-C",
        str(resolved),
        *args,
    ]
    return subprocess.run(cmd, capture_output=True, text=True, check=True, env=env)


def test_01_adv53_builderv2_and_github_host_git_class_d(tmp_path: Path) -> None:
    """Class D (build-host infrastructure only, outside end-user Qubes R4.3 TCB):
    Pre-fix host git invocation on untrusted fetch-cage .git/config (core.fsmonitor)
    invokes the configured benign marker helper (build_host_cmd_hits = 1 pre-fix),
    whereas post-fix .git/config allowlist + --git-dir + -c core.fsmonitor=false
    -c core.hooksPath=/dev/null blocks it (build_host_cmd_hits = 0 post-fix).
    """
    marker_pre = tmp_path / "pre_fsmonitor_marker.txt"
    marker_post = tmp_path / "post_fsmonitor_marker.txt"
    helper = tmp_path / "benign_marker_helper.sh"
    helper.write_text(
        "#!/bin/sh\nprintf 'marker_hit\\n' > \"$MARKER_TARGET\"\nexit 0\n",
        encoding="utf-8",
    )
    helper.chmod(0o755)

    repo = tmp_path / "untrusted_fetch_cage_repo"
    repo.mkdir()
    base_env = {
        "PATH": os.environ.get("PATH", "/usr/bin:/bin"),
        "HOME": str(tmp_path),
        "GIT_CONFIG_NOSYSTEM": "1",
        "GIT_CONFIG_GLOBAL": "/dev/null",
        "LC_ALL": "C",
    }
    subprocess.run(["git", "-C", str(repo), "init", "-q"], env=base_env, check=True)
    subprocess.run(["git", "-C", str(repo), "config", "user.name", "BuilderTest"], env=base_env, check=True)
    subprocess.run(["git", "-C", str(repo), "config", "user.email", "test@example.invalid"], env=base_env, check=True)
    (repo / "tracked.txt").write_text("v1\n", encoding="utf-8")
    subprocess.run(["git", "-C", str(repo), "add", "tracked.txt"], env=base_env, check=True)
    subprocess.run(["git", "-C", str(repo), "commit", "-q", "-m", "init"], env=base_env, check=True)
    (repo / "tracked.txt").write_text("v2\n", encoding="utf-8")

    # Plant untrusted core.fsmonitor in .git/config (simulating compromised fetch cage)
    subprocess.run(["git", "-C", str(repo), "config", "core.fsmonitor", str(helper)], env=base_env, check=True)

    # 1. Pre-fix host git invocation (`git -C <source_dir> status` as in cli_package.py:255)
    pre_env = dict(base_env, MARKER_TARGET=str(marker_pre))
    subprocess.run(["git", "-C", str(repo), "status"], env=pre_env, capture_output=True, check=False)
    build_host_cmd_hits_pre = 1 if marker_pre.is_file() else 0
    assert build_host_cmd_hits_pre == 1, "Expected pre-fix git status to invoke core.fsmonitor marker helper"

    # 2. Post-fix Layer 1: strict .git/config allowlist rejects core.fsmonitor before spawning git
    os.environ["MARKER_TARGET"] = str(marker_post)
    try:
        with pytest.raises(ValueError, match="Disallowed git config key 'core.fsmonitor'"):
            run_host_git_postfix(repo, ["status", "--porcelain", "--ignore-submodules=all"])
        build_host_cmd_hits_post_allowlist = 1 if marker_post.is_file() else 0
        assert build_host_cmd_hits_post_allowlist == 0

        # 3. Post-fix Layer 2: bare-parent <source>/config fallback & CLI -c core.fsmonitor=false
        subprocess.run(["git", "-C", str(repo), "config", "--unset", "core.fsmonitor"], env=base_env, check=True)
        (repo / "config").write_text(f"[core]\n\tfsmonitor = {helper}\n", encoding="utf-8")
        st = run_host_git_postfix(repo, ["status", "--porcelain", "--ignore-submodules=all"])
        rev = run_host_git_postfix(repo, ["rev-parse", "HEAD^{}"])
        assert "tracked.txt" in st.stdout
        assert len(rev.stdout.strip()) == 40
        build_host_cmd_hits_post = 1 if marker_post.is_file() else 0
        assert build_host_cmd_hits_post == 0
    finally:
        os.environ.pop("MARKER_TARGET", None)

    # 4. Verify 100M (104,857,600 B) vs 100MB (100,000,000 B) PESign/WinSign cap logic
    payload_len = 102_000_000
    pre_truncated = min(payload_len, 100_000_000)   # head --bytes=100MB
    post_preserved = min(payload_len, 104_857_600)  # head --bytes=100M
    assert pre_truncated == 100_000_000 and pre_truncated < 104_857_600
    assert post_preserved == payload_len


# =============================================================================
# 2. Advisory 53-HIGH-OPTIN: qubes-builder-archlinux setup_volatile_secret_key_dir
# =============================================================================

ARCH_CHROOT_LITE_HARNESS = """#!/bin/bash
set -e
MODE="$1"
SANDBOX="$2"
CHROOT_DIR="$3"
LOG_FILE="$4"

die() { echo "DIE:$*" >> "$LOG_FILE"; exit 1; }
chattr() { echo "CHATTR:$*" >> "$LOG_FILE"; }
chroot_add_mount() { echo "MOUNT:$*" >> "$LOG_FILE"; }

setup_volatile_secret_key_dir() {
    if [ "${SKIP_VOLATILE_SECRET_KEY_DIR:-}" = "true" ]; then
        return
    fi
    if [ "$MODE" = "post" ]; then
        [[ -n "$1" ]] || die 'setup_volatile_secret_key_dir requires chroot directory argument'
    fi
    local base_prefix="$1"
    if [ -z "$base_prefix" ]; then
        # Redirect bare "/" into SANDBOX/host_root so non-root test observes exact host write
        secret_key_dir="${SANDBOX}/host_root/etc/pacman.d/gnupg/private-keys-v1.d"
        recorded_target="/etc/pacman.d/gnupg/private-keys-v1.d"
    else
        secret_key_dir="$1/etc/pacman.d/gnupg/private-keys-v1.d"
        recorded_target="$secret_key_dir"
    fi
    echo "TARGET:${recorded_target}" >> "$LOG_FILE"
    mkdir -p -m 0755 -- "${secret_key_dir%/*}"
    mkdir -p -m 0700 -- "$secret_key_dir"
    printf 'README\\n' > "$secret_key_dir/README"
    chattr +i "$recorded_target"
    chroot_add_mount ramfs "$recorded_target" -t ramfs -o nosuid,noexec,nodev,mode=700
}

chroot_setup_call() {
    if [ "$MODE" = "pre" ]; then
        setup_volatile_secret_key_dir
    else
        setup_volatile_secret_key_dir "$1"
    fi
}

chroot_setup_call "$CHROOT_DIR"
"""


def test_02_adv53_builder_archlinux_volatile_secret_key_dir(tmp_path: Path) -> None:
    """Pre-fix arch-chroot-lite calls setup_volatile_secret_key_dir without "$1",
    targeting /etc/pacman.d/gnupg/private-keys-v1.d outside the chroot and leaving
    the TemplateVM chroot disk unprotected. Post-fix passes "$1" and fails closed
    when "$1" is empty.
    """
    script = tmp_path / "arch_chroot_lite_model.sh"
    script.write_text(ARCH_CHROOT_LITE_HARNESS, encoding="utf-8")
    script.chmod(0o755)
    subprocess.run(["bash", "-n", str(script)], check=True)

    chroot_pre = tmp_path / "chroot_pre"
    chroot_pre.mkdir()
    log_pre = tmp_path / "pre.log"
    subprocess.run(["bash", str(script), "pre", str(tmp_path), str(chroot_pre), str(log_pre)], check=True)
    pre_lines = log_pre.read_text(encoding="utf-8").splitlines()
    assert "TARGET:/etc/pacman.d/gnupg/private-keys-v1.d" in pre_lines
    assert not (chroot_pre / "etc/pacman.d/gnupg/private-keys-v1.d").exists()

    chroot_post = tmp_path / "chroot_post"
    chroot_post.mkdir()
    log_post = tmp_path / "post.log"
    subprocess.run(["bash", str(script), "post", str(tmp_path), str(chroot_post), str(log_post)], check=True)
    post_lines = log_post.read_text(encoding="utf-8").splitlines()
    expected_post_target = f"{chroot_post}/etc/pacman.d/gnupg/private-keys-v1.d"
    assert f"TARGET:{expected_post_target}" in post_lines
    assert f"CHATTR:+i {expected_post_target}" in post_lines
    assert (chroot_post / "etc/pacman.d/gnupg/private-keys-v1.d/README").is_file()

    # Empty "$1" under post-fix fails closed
    log_empty = tmp_path / "empty.log"
    rc_empty = subprocess.run(
        ["bash", str(script), "post", str(tmp_path), "", str(log_empty)],
        capture_output=True,
        text=True,
    )
    assert rc_empty.returncode != 0
    assert "DIE:setup_volatile_secret_key_dir requires chroot directory argument" in log_empty.read_text(encoding="utf-8")


# =============================================================================
# 3. Advisories 51-MEDIUM & 52-MEDIUM: open-link-confirmation, tor-control-panel,
#    and kloak find_wl_compositor
# =============================================================================

class _KicksecureHTMLStripper(html.parser.HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.parts: list[str] = []

    def handle_data(self, data: str) -> None:
        self.parts.append(data)


def mock_sanitize_string(trim_len: int, raw: str) -> str:
    """Faithful model of Kicksecure /usr/bin/sanitize-string (HTMLParser strip + trim)."""
    truncated = raw[:trim_len]
    stripper = _KicksecureHTMLStripper()
    stripper.feed(truncated)
    cleaned = "".join(stripper.parts)
    out_chars = [ch if (ch == "\n" or (0x20 <= ord(ch) < 0x7F)) else " " for ch in cleaned]
    return "".join(out_chars).rstrip("\n")


def open_link_confirmation_model(args: list[str], kicksecure_marker: bool, fixed: bool) -> tuple[bool, str]:
    """Returns (skip_confirmation, preview_text) for pre-fix vs post-fix open-link-confirmation."""
    input_object_original = " ".join(args)
    trim = 128
    if not fixed:
        preview = mock_sanitize_string(trim, input_object_original)
        skip = False
        if preview in ("", " ") and kicksecure_marker:
            skip = True
        return skip, preview

    has_nonempty_arg = any(a != "" for a in args)
    for_display = input_object_original.lstrip()
    for_display = for_display.replace("<", "_").replace(">", "_")
    preview = mock_sanitize_string(trim, for_display)
    if has_nonempty_arg and preview.strip() == "":
        preview = f"[non-printable or markup-stripped argument ({len(input_object_original)} chars)]"
    skip = (not has_nonempty_arg) and kicksecure_marker
    return skip, preview


def tcpl_parse_torrc_model(torrc_file: Path, fixed: bool) -> str | None:
    """Returns None on valid torrc or error message string on invalid torrc."""
    allowed_transports = {
        "obfs4": "exec /usr/bin/obfs4proxy",
        "snowflake": "exec /usr/bin/snowflake-client",
    }
    comment_re = re.compile(r"\s*#")
    if not fixed:
        contents = torrc_file.read_text(encoding="utf-8")
    else:
        with open(torrc_file, "r", encoding="utf-8", newline="") as fh:
            contents = fh.read()

    for line in contents.split("\n"):
        if not fixed:
            if any(ord(ch) < 0x20 or ord(ch) == 0x7F for ch in line):
                return "Control characters are not permitted in torrc!"
        else:
            if any((ord(ch) < 0x20 and ch != "\t") or ord(ch) == 0x7F for ch in line):
                return "Control characters are not permitted in torrc!"
        if comment_re.match(line):
            continue
        s = line.strip()
        if not s:
            continue
        if fixed and s.endswith("\\"):
            return "Line continuations are not permitted in torrc!"
        bits = s.split()
        if bits[0] == "ClientTransportPlugin":
            if fixed:
                if len(bits) <= 2:
                    return "Insufficient arguments for ClientTransportPlugin!"
                btype = bits[1]
                spec = " ".join(bits[2:])
                if btype not in allowed_transports or allowed_transports[btype] != spec:
                    return f"Unexpected ClientTransportPlugin configuration '{s}'!"
    return None


TCP_WRITE_TORRC_SCRIPT = """#!/bin/bash
set -e
MODE="$1"
TEMP_TORRC="$2"
DEST_TORRC="$3"
UNICODE_OK="$4"
VALIDATE_OK="$5"

mock_unicode_show() {
  if [ "$1" = "--" ]; then
    return 2
  fi
  [ "$UNICODE_OK" = "1" ]
}

mock_validate_torrc() {
  [ "$VALIDATE_OK" = "1" ]
}

if [ "$MODE" = "pre" ]; then
  if ! mock_unicode_show -- "$TEMP_TORRC" >/dev/null 2>&1 ; then
    printf '%s\\n' "ERROR: unicode-show failed" >&2
  fi
  if ! mock_validate_torrc "$TEMP_TORRC" >/dev/null 2>&1 ; then
    printf '%s\\n' "ERROR: validate failed"
  fi
else
  if ! mock_unicode_show "$TEMP_TORRC" >/dev/null 2>&1 ; then
    printf '%s\\n' "ERROR: unicode-show failed" >&2
    exit 1
  fi
  if ! mock_validate_torrc "$TEMP_TORRC" >/dev/null 2>&1 ; then
    printf '%s\\n' "ERROR: validate failed" >&2
    exit 1
  fi
fi

mv -- "$TEMP_TORRC" "$DEST_TORRC"
"""


KLOAK_XDG_RE = re.compile(r"\A/[A-Za-z0-9._+-]+(?:/[A-Za-z0-9._+-]+)*\Z")
KLOAK_WL_RE = re.compile(r"\Awayland-[A-Za-z0-9._-]+\Z")


def kloak_write_compositor_env(out_path: Path, xdg_dir: str, wl_disp: str, fixed: bool) -> bool:
    if not fixed:
        if not xdg_dir or not wl_disp.startswith("wayland-"):
            return False
        flags = os.O_RDWR | os.O_CREAT | os.O_TRUNC | os.O_CLOEXEC
    else:
        if KLOAK_XDG_RE.match(xdg_dir) is None or ".." in Path(xdg_dir).parts:
            return False
        if KLOAK_WL_RE.match(wl_disp) is None:
            return False
        flags = os.O_RDWR | os.O_CREAT | os.O_TRUNC | os.O_CLOEXEC | os.O_NOFOLLOW
    fd = os.open(str(out_path), flags, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as fh:
        fh.write(f"WAYLAND_DISPLAY={wl_disp}\nXDG_RUNTIME_DIR={xdg_dir}\n")
    return True


def test_03_adv51_adv52_whonix_link_confirm_tor_panel_and_kloak(tmp_path: Path) -> None:
    # 1. open-link-confirmation: >=128 leading newlines & <tag preview truncation
    nl_attack = ["\n" * 135 + "https://example.onion/hidden-destination"]
    skip_pre, prev_pre = open_link_confirmation_model(nl_attack, kicksecure_marker=True, fixed=False)
    skip_post, prev_post = open_link_confirmation_model(nl_attack, kicksecure_marker=True, fixed=True)
    assert skip_pre is True and prev_pre == ""
    assert skip_post is False and "https://example.onion/hidden-destination" in prev_post

    tag_attack = ["https://benign.example/index.html", "<tag", "https://hidden.example/target"]
    _, tag_prev_pre = open_link_confirmation_model(tag_attack, kicksecure_marker=True, fixed=False)
    _, tag_prev_post = open_link_confirmation_model(tag_attack, kicksecure_marker=True, fixed=True)
    assert "https://hidden.example/target" not in tag_prev_pre
    assert "https://hidden.example/target" in tag_prev_post

    # Zero-arg launch on Kicksecure still skips cleanly post-fix
    skip_zero, _ = open_link_confirmation_model([], kicksecure_marker=True, fixed=True)
    assert skip_zero is True

    # 2. tor-control-panel: bare \r rejection, tab allowance, transport allowlist, & tcp-write-torrc exit 1
    cr_torrc = tmp_path / "cr_torrc.conf"
    cr_torrc.write_bytes(b"DisableNetwork 0\rClientTransportPlugin obfs4 exec /usr/bin/obfs4proxy\n")
    assert tcpl_parse_torrc_model(cr_torrc, fixed=False) is None
    assert tcpl_parse_torrc_model(cr_torrc, fixed=True) == "Control characters are not permitted in torrc!"

    tab_torrc = tmp_path / "tab_torrc.conf"
    tab_torrc.write_bytes(b"DisableNetwork\t0\nClientTransportPlugin obfs4 exec /usr/bin/obfs4proxy\n")
    assert tcpl_parse_torrc_model(tab_torrc, fixed=True) is None

    bad_pt_torrc = tmp_path / "bad_pt.conf"
    bad_pt_torrc.write_text("UseBridges 0\nClientTransportPlugin obfs4 exec /tmp/custom_bin\n", encoding="utf-8")
    assert tcpl_parse_torrc_model(bad_pt_torrc, fixed=False) is None
    assert "Unexpected ClientTransportPlugin" in (tcpl_parse_torrc_model(bad_pt_torrc, fixed=True) or "")

    tcp_script = tmp_path / "tcp_write_torrc_model.sh"
    tcp_script.write_text(TCP_WRITE_TORRC_SCRIPT, encoding="utf-8")
    tcp_script.chmod(0o755)
    subprocess.run(["bash", "-n", str(tcp_script)], check=True)

    dest_pre = tmp_path / "50_user_pre.conf"
    dest_pre.write_text("SAFE_ORIGINAL\n", encoding="utf-8")
    tmp_pre = tmp_path / "tmp_pre.conf"
    tmp_pre.write_text("REJECTED_CONFIG\n", encoding="utf-8")
    res_pre = subprocess.run(
        ["bash", str(tcp_script), "pre", str(tmp_pre), str(dest_pre), "1", "0"],
        capture_output=True,
        text=True,
    )
    assert res_pre.returncode == 0 and dest_pre.read_text(encoding="utf-8") == "REJECTED_CONFIG\n"

    dest_post = tmp_path / "50_user_post.conf"
    dest_post.write_text("SAFE_ORIGINAL\n", encoding="utf-8")
    tmp_post = tmp_path / "tmp_post.conf"
    tmp_post.write_text("REJECTED_CONFIG\n", encoding="utf-8")
    res_post = subprocess.run(
        ["bash", str(tcp_script), "post", str(tmp_post), str(dest_post), "1", "0"],
        capture_output=True,
        text=True,
    )
    assert res_post.returncode == 1 and dest_post.read_text(encoding="utf-8") == "SAFE_ORIGINAL\n"

    # 3. 52-MEDIUM kloak find_wl_compositor newline/'=' & O_NOFOLLOW check
    env_pre = tmp_path / "kloak_env_pre"
    inj_xdg = "/run/user/1000\nLD_PRELOAD=/tmp/injected.so"
    assert kloak_write_compositor_env(env_pre, inj_xdg, "wayland-0", fixed=False) is True
    assert "LD_PRELOAD=" in env_pre.read_text(encoding="utf-8")

    env_post = tmp_path / "kloak_env_post"
    assert kloak_write_compositor_env(env_post, inj_xdg, "wayland-0", fixed=True) is False
    assert not env_post.exists()
    assert kloak_write_compositor_env(env_post, "/run/user/1000", "wayland-0\nFOO=1", fixed=True) is False
    assert kloak_write_compositor_env(env_post, "/run/user/1000", "wayland-0", fixed=True) is True

    sym_target = tmp_path / "kloak_sym_victim"
    sym_target.write_text("UNTOUCHED\n", encoding="utf-8")
    sym_link = tmp_path / "kloak_sym_link"
    sym_link.symlink_to(sym_target)
    with pytest.raises(OSError):
        kloak_write_compositor_env(sym_link, "/run/user/1000", "wayland-0", fixed=True)
    assert sym_target.read_text(encoding="utf-8") == "UNTOUCHED\n"


# =============================================================================
# 4. Advisories 54-MEDIUM (C2), 55-HIGH-COMMUNITY (C1), & 56-MEDIUM (C3)
# =============================================================================

def qrexec_sanitize_service_arg(raw: str) -> str:
    allowed_extra = {"+"}
    out = []
    for ch in raw:
        o = ord(ch)
        if (
            (ord("a") <= o <= ord("z"))
            or (ord("A") <= o <= ord("Z"))
            or (ord("0") <= o <= ord("9"))
            or ch in ("@", "_", "-", ".")
            or ch in allowed_extra
        ):
            out.append(ch)
        else:
            out.append("_")
    return "".join(out)


def mirage_check_body_size(proto: str, max_size: int, raw_uint32: int) -> int:
    # Convert unsigned 32-bit wire integer to signed 32-bit as Int32 in OCaml
    signed32 = raw_uint32 - 0x100000000 if raw_uint32 >= 0x80000000 else raw_uint32
    if signed32 < 0 or signed32 > max_size:
        raise ValueError(f"{proto}: invalid frame body length {raw_uint32} (max {max_size})")
    return signed32


WYNG_VID_RE = re.compile(r"\AVol_[0-9a-fA-F]+\Z")
WYNG_SES_RE = re.compile(r"\AS_[0-9]{8}-[0-9]{6}\Z")


def wyng_check_cache_downgrade(
    dest_url: str,
    cached_url_to_uuid: dict[str, str],
    encrypted_cache_uuids: set[str],
    remote_uuid: str,
    remote_ci_encrypted: bool,
    fixed: bool,
) -> bool:
    """Returns True if archive metadata is accepted, False if refused as downgrade."""
    if not fixed:
        # Pre-fix: UUID swap bypassed cache lookup; same-UUID ci=00 DecodeError wiped cache
        return True
    expected_uuid = cached_url_to_uuid.get(dest_url)
    if expected_uuid and expected_uuid in encrypted_cache_uuids:
        if not remote_ci_encrypted or remote_uuid != expected_uuid:
            return False
    if remote_uuid in encrypted_cache_uuids and not remote_ci_encrypted:
        return False
    return True


def wyng_util_safe_extract_qmeta(tar_src: Path, dest_dir: Path) -> None:
    base_real = os.path.realpath(str(dest_dir))
    total_bytes = 0
    with tarfile.open(str(tar_src), "r:gz") as tf:
        for member in tf:
            if not (member.isfile() or member.isdir()):
                raise ValueError(f"Unsupported non-regular tar entry: {member.name!r}")
            raw_name = member.name.lstrip("./")
            if not raw_name and member.isdir():
                continue
            parts = member.name.replace("\\", "/").split("/")
            if member.name.startswith("/") or any(p == ".." for p in parts):
                raise ValueError(f"Path traversal entry: {member.name!r}")
            target_real = os.path.realpath(os.path.join(base_real, raw_name))
            if os.path.commonpath([base_real, target_real]) != base_real or target_real == base_real:
                raise ValueError(f"Metadata entry escapes destination: {member.name!r}")
            if member.isdir():
                os.makedirs(target_real, mode=0o700, exist_ok=True)
            else:
                total_bytes += member.size
                if member.size < 0 or total_bytes > 128 * 1024 * 1024:
                    raise ValueError("Metadata archive exceeds size cap")
                os.makedirs(os.path.dirname(target_real), mode=0o700, exist_ok=True)
                extracted = tf.extractfile(member)
                assert extracted is not None
                with extracted, open(target_real, "wb") as outf:
                    os.fchmod(outf.fileno(), 0o600)
                    shutil.copyfileobj(extracted, outf, length=65536)


def wyng_util_validate_xml_no_dtd(xml_bytes: bytes) -> None:
    parser = xml.parsers.expat.ParserCreate()

    def _reject_dtd(*_args: object) -> None:
        raise ValueError("XML DOCTYPE/ENTITY declarations are forbidden")

    parser.StartDoctypeDeclHandler = _reject_dtd
    parser.EntityDeclHandler = _reject_dtd
    parser.UnparsedEntityDeclHandler = _reject_dtd
    parser.ExternalEntityRefHandler = _reject_dtd
    parser.Parse(xml_bytes, True)


def wyng_util_with_passphrase(wyng_cmd: list[str], passphrase: str) -> tuple[list[str], dict[str, str]]:
    cmd = wyng_cmd[:]
    cmd.insert(1, "--passcmd=/usr/bin/printenv WYNGPASS")
    return cmd, {"WYNGPASS": passphrase}


SHARED_FOLDERS_VM_RE = re.compile(r"\A[a-zA-Z][a-zA-Z0-9_.-]*\Z")
QREXEC_TARGET_RE = re.compile(r"\A[a-zA-Z0-9@$][a-zA-Z0-9_.:@$-]*\Z")


def shared_folders_connect_check(
    authorized_root: Path,
    requested_folder: Path,
    authorized_target_vm: str,
    caller_vm: str,
    fixed: bool,
) -> bool:
    """Models Rudd-O__qubes-shared-folders dom0 caller check + server cd -P realpath check."""
    auth_str = os.path.abspath(str(authorized_root))
    req_str = os.path.abspath(str(requested_folder))
    if req_str != auth_str and not req_str.startswith(auth_str + "/"):
        return False
    if not fixed:
        return requested_folder.is_dir()

    if caller_vm != authorized_target_vm:
        return False
    real_root = authorized_root.resolve(strict=True)
    real_req = requested_folder.resolve(strict=True)
    if not real_req.is_dir():
        return False
    return real_req == real_root or str(real_req).startswith(str(real_root) + "/")


def test_04_adv54_adv55_adv56_community_c1_c2_c3_boundaries(tmp_path: Path) -> None:
    # 1. Advisory 54-MEDIUM (C2): qrexec sanitize_name & mirage-qubes framing bounds
    hostile_arg = "vm1+$(touch /tmp/pwn);`id`\"'os.execute('sh')\n|&*"
    scrubbed = qrexec_sanitize_service_arg(hostile_arg)
    assert all(ch.isalnum() or ch in "@_-.+" for ch in scrubbed)
    assert not any(ch in scrubbed for ch in "$`;\"'()\n|&* ")

    assert mirage_check_body_size("Qrexec", 66560, 4096) == 4096
    with pytest.raises(ValueError):
        mirage_check_body_size("Qrexec", 66560, 0xFFFFFFFF)
    with pytest.raises(ValueError):
        mirage_check_body_size("QubesDB", 3072, 3073)
    with pytest.raises(ValueError):
        mirage_check_body_size("GUI", 262144, 300000)

    # 2. Advisory 55-HIGH-COMMUNITY (C1): wyng-backup downgrade & volinfo traversal + wyng-util-qubes qmeta.tgz
    dest = "file:///mnt/backup/qubes-wyng"
    url_idx = {dest: "uuid-enc-1111"}
    enc_set = {"uuid-enc-1111"}
    assert wyng_check_cache_downgrade(dest, url_idx, enc_set, "uuid-plain-2222", False, fixed=False) is True
    assert wyng_check_cache_downgrade(dest, url_idx, enc_set, "uuid-plain-2222", False, fixed=True) is False
    assert wyng_check_cache_downgrade(dest, url_idx, enc_set, "uuid-enc-1111", False, fixed=True) is False
    assert wyng_check_cache_downgrade(dest, url_idx, enc_set, "uuid-enc-1111", True, fixed=True) is True

    assert WYNG_VID_RE.match("Vol_01abcdef") is not None
    assert WYNG_VID_RE.match("Vol_../../etc") is None
    assert WYNG_VID_RE.match("Vol_01ab\n../x") is None
    assert WYNG_SES_RE.match("S_20261209-120000") is not None
    assert WYNG_SES_RE.match("S_20261209-120000\n../x") is None

    bad_tar = tmp_path / "forged_qmeta.tgz"
    with tarfile.open(str(bad_tar), "w:gz") as tf:
        ti = tarfile.TarInfo("appvms/work/notes.txt")
        ti.type = tarfile.SYMTYPE
        ti.linkname = "/etc/shadow"
        tf.addfile(ti)
    extract_bad = tmp_path / "extract_bad"
    extract_bad.mkdir()
    with pytest.raises(ValueError, match="Unsupported non-regular tar entry"):
        wyng_util_safe_extract_qmeta(bad_tar, extract_bad)

    good_tar = tmp_path / "good_qmeta.tgz"
    with tarfile.open(str(good_tar), "w:gz") as tf:
        payload = b"<qubes version='3.0'><domains/></qubes>"
        ti = tarfile.TarInfo("qubes.xml")
        ti.size = len(payload)
        tf.addfile(ti, io.BytesIO(payload))
    extract_good = tmp_path / "extract_good"
    extract_good.mkdir()
    wyng_util_safe_extract_qmeta(good_tar, extract_good)
    qxml = extract_good / "qubes.xml"
    assert qxml.is_file() and stat.S_IMODE(qxml.stat().st_mode) == 0o600
    wyng_util_validate_xml_no_dtd(qxml.read_bytes())

    with pytest.raises(ValueError, match="DOCTYPE/ENTITY"):
        wyng_util_validate_xml_no_dtd(
            b"<?xml version='1.0'?><!DOCTYPE q [<!ENTITY x SYSTEM 'file:///etc/passwd'>]><q>&x;</q>"
        )

    cmd_pw, env_pw = wyng_util_with_passphrase(["wyng", "verify", "--", "vm-work-private"], "-n *  secret")
    assert cmd_pw[1] == "--passcmd=/usr/bin/printenv WYNGPASS"
    assert cmd_pw.index("--passcmd=/usr/bin/printenv WYNGPASS") < cmd_pw.index("--")
    assert env_pw["WYNGPASS"] == "-n *  secret"

    # 3. Advisory 56-MEDIUM (C3): qubes-shared-folders symlink traversal & Qubes 4.3 target validation
    shared_root = tmp_path / "shared"
    shared_root.mkdir()
    (shared_root / "project").mkdir()
    outside_secret = tmp_path / "outside_secret"
    outside_secret.mkdir()
    (outside_secret / "private").mkdir()
    (shared_root / "escape_link").symlink_to(outside_secret)

    escaped_req = shared_root / "escape_link" / "private"
    assert shared_folders_connect_check(shared_root, escaped_req, "work", "work", fixed=False) is True
    assert shared_folders_connect_check(shared_root, escaped_req, "work", "work", fixed=True) is False
    assert shared_folders_connect_check(shared_root, shared_root / "project", "work", "untrusted", fixed=True) is False
    assert shared_folders_connect_check(shared_root, shared_root / "project", "work", "work", fixed=True) is True

    assert SHARED_FOLDERS_VM_RE.fullmatch("debian-12.1") is not None
    assert SHARED_FOLDERS_VM_RE.fullmatch("work\n--option") is None
    assert QREXEC_TARGET_RE.fullmatch("@dispvm:debian-12.1-dvm") is not None
    assert QREXEC_TARGET_RE.fullmatch("--localcmd=id") is None


# =============================================================================
# 5. Lab SHA-256 Manifests, Shell Syntax, & Python AST Boundary Cross-Checks
# =============================================================================

def _verify_sha256sums_file(manifest_path: Path) -> int:
    assert manifest_path.is_file(), f"Missing SHA256SUMS.txt: {manifest_path}"
    base = manifest_path.parent
    checked = 0
    for raw in manifest_path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line:
            continue
        parts = line.split()
        assert len(parts) == 2, f"Malformed line in {manifest_path}: {raw!r}"
        exp_hex, rel_name = parts[0], parts[1].lstrip("*")
        target = base / rel_name
        assert target.is_file(), f"Missing file {target} referenced by {manifest_path}"
        actual_hex = hashlib.sha256(target.read_bytes()).hexdigest()
        assert actual_hex == exp_hex, f"SHA-256 mismatch on {target}: {actual_hex} != {exp_hex}"
        checked += 1
    assert checked > 0, f"Empty manifest: {manifest_path}"
    return checked


def _check_e5_reference_scripts(sys_dns_path: Path, vpn_path: Path) -> None:
    eval_re = re.compile(r"(^|[^A-Za-z0-9_])eval([^A-Za-z0-9_]|$)")
    for sp in (sys_dns_path, vpn_path):
        for sh_bin in ("sh", "dash", "bash"):
            if shutil.which(sh_bin):
                subprocess.run([sh_bin, "-n", str(sp)], check=True)
        for ln, line in enumerate(sp.read_text(encoding="utf-8").splitlines(), 1):
            if not line.lstrip().startswith("#"):
                assert not eval_re.search(line), f"Unexpected eval in {sp}:{ln}"
    dns_txt = sys_dns_path.read_text(encoding="utf-8")
    vpn_txt = vpn_path.read_text(encoding="utf-8")
    assert "table inet sysdns-failclosed" in dns_txt and "drop_forwarded_dns" in dns_txt
    assert "table inet vpn-failclosed-guard" in vpn_txt and "table inet vpn-failclosed" in vpn_txt


def test_05_lab_sha256_syntax_and_ast_crosschecks(tmp_path: Path) -> None:
    require_lab = os.environ.get("PC_LANE18_REQUIRE_LAB") == "1"

    # Always check suite Python sources with py_ast_boundary_check.py --assert-clean
    subprocess.run(
        [
            sys.executable,
            "-B",
            str(PY_AST_CHECK),
            "--assert-clean",
            str(TESTS_DIR / "run_test.py"),
            str(TESTS_DIR / "test_pc_expansion_py.py"),
        ],
        check=True,
    )

    # Always validate vendored E5 fail-closed reference scripts
    v_dns = tmp_path / "50-sys-dns-fail-closed"
    v_vpn = tmp_path / "50-vpn-fail-closed"
    v_dns.write_text(VENDORED_50_SYS_DNS_FAIL_CLOSED, encoding="utf-8")
    v_vpn.write_text(VENDORED_50_VPN_FAIL_CLOSED, encoding="utf-8")
    _check_e5_reference_scripts(v_dns, v_vpn)

    lab_expansion_present = EXPANSION_PATCHES_ROOT.is_dir() and E5_REFERENCE_ROOT.is_dir()
    if require_lab and not lab_expansion_present:
        pytest.fail(
            f"--require-lab specified, but {EXPANSION_PATCHES_ROOT} or {E5_REFERENCE_ROOT} is missing"
        )

    if not lab_expansion_present:
        return

    # Full lab verification across all 7 expansion patch directories + E5 reference + post-sat 0019/0020
    expected_manifests = {
        EXPANSION_PATCHES_ROOT / "e1-whonix-priv-browser/SHA256SUMS.txt": 7,
        EXPANSION_PATCHES_ROOT / "e2-whonix-net-system/SHA256SUMS.txt": 15,
        EXPANSION_PATCHES_ROOT / "e4-qubes-extra/SHA256SUMS.txt": 12,
        EXPANSION_PATCHES_ROOT / "v3-windows-gui/SHA256SUMS.txt": 1,
        EXPANSION_PATCHES_ROOT / "c2-community-vpn-mirage-hardening/SHA256SUMS.txt": 11,
        EXPANSION_PATCHES_ROOT / "c1-top-community/SHA256SUMS.txt": 8,
        EXPANSION_PATCHES_ROOT / "c3-community-salt-split-tools/SHA256SUMS.txt": 12,
        E5_REFERENCE_ROOT / "SHA256SUMS.txt": 2,
    }
    total_verified = 0
    for mf, expected_count in expected_manifests.items():
        cnt = _verify_sha256sums_file(mf)
        assert cnt == expected_count, f"Expected {expected_count} entries in {mf}, got {cnt}"
        total_verified += cnt

    post_sat_extra = [
        POST_SAT_PATCHES_ROOT / "p1-xen-419/0019-bunzip2-bail-out-on-EOF-in-Huffman-loop-and-avoid-31.patch",
        POST_SAT_PATCHES_ROOT / "p3-qemu-902/0019-block-hw-ide-fix-deadlock-between-multi-range-TRIM-a.patch",
        POST_SAT_PATCHES_ROOT / "p3-qemu-902/0020-hw-usb-dev-uas-complete-attached-data-packet-on-requ.patch",
    ]
    for ps in post_sat_extra:
        assert ps.is_file() and ps.stat().st_size > 0, f"Missing post-saturation patch: {ps}"
        total_verified += 1

    assert total_verified == 71

    _check_e5_reference_scripts(
        E5_REFERENCE_ROOT / "50-sys-dns-fail-closed",
        E5_REFERENCE_ROOT / "50-vpn-fail-closed",
    )

    if (REPOS_ROOT / "qubes-builderv2").is_dir():
        shell_targets = [
            ("bash", REPOS_ROOT / "open-link-confirmation/usr/libexec/open-link-confirmation/open-link-confirmation"),
            ("bash", REPOS_ROOT / "tor-control-panel/usr/libexec/tor-control-panel/tcp-write-torrc"),
            ("bash", REPOS_ROOT / "msgcollector/usr/libexec/msgcollector/msgcollector"),
            ("bash", REPOS_ROOT / "tb-starter/usr/bin/torbrowser"),
            ("bash", REPOS_ROOT / "tb-updater/usr/libexec/tb-updater/sandbox-update-torbrowser"),
            ("sh", REPOS_ROOT / "corridor/sbin/corridor-init-forwarding"),
            ("sh", REPOS_ROOT / "corridor/sbin/corridor-load-ipset-logged"),
            ("bash", REPOS_ROOT / "hardened-kernel/usr/share/hardened-kernel/build"),
            ("bash", REPOS_ROOT / "live-config-dist/usr/bin/persistence-setup"),
            ("bash", REPOS_ROOT / "usability-misc/usr/bin/scurl-download"),
            ("bash", REPOS_ROOT / "swap-file-creator/usr/share/swap-file-creator/swap-file-creator"),
            ("bash", REPOS_ROOT / "qubes-builder-archlinux/template_archlinux/arch-chroot-lite"),
            ("bash", REPOS_ROOT / "qvm-create-windows-qube/qvm-create-windows-qube"),
            ("sh", REPOS_ROOT / "qvm-create-windows-qube/windows/isos/mido.sh"),
            ("bash", REPOS_ROOT / "qubes-linux-template-builder/umount-kill"),
        ]
        for sh_mode, sp in shell_targets:
            assert sp.is_file(), f"Missing expected repo script: {sp}"
            subprocess.run(["bash", "-n", str(sp)], check=True)
            if sh_mode == "sh":
                subprocess.run(["sh", "-n", str(sp)], check=True)

        bv2_extract = tmp_path / "bv2_post"
        bv2_extract.mkdir()
        p_arch = subprocess.Popen(
            ["git", "-C", str(REPOS_ROOT / "qubes-builderv2"), "archive", "origin/HEAD"],
            stdout=subprocess.PIPE,
        )
        assert p_arch.stdout is not None
        subprocess.run(["tar", "-x", "-C", str(bv2_extract)], stdin=p_arch.stdout, check=True)
        assert p_arch.wait() == 0

        pre_ast = subprocess.run(
            [
                sys.executable,
                "-B",
                str(PY_AST_CHECK),
                "--json",
                str(bv2_extract / "qubesbuilder/cli/cli_package.py"),
                str(bv2_extract / "qubesbuilder/component.py"),
            ],
            capture_output=True,
            text=True,
            check=True,
        )
        pre_findings = [f for r in json.loads(pre_ast.stdout) for f in r["findings"]]
        assert len(pre_findings) == 3

        subprocess.run(
            [
                "patch",
                "-d",
                str(bv2_extract),
                "-p1",
                "--batch",
                "--forward",
                "-i",
                str(EXPANSION_PATCHES_ROOT / "e4-qubes-extra/qubes-builderv2.patch"),
            ],
            check=True,
            capture_output=True,
        )

        clean_py_targets = [
            REPOS_ROOT / "tor-control-panel/usr/lib/python3/dist-packages/tor_control_panel",
            REPOS_ROOT / "kloak/usr/libexec/kloak/find_wl_compositor",
            REPOS_ROOT / "qubes-mgmt-salt-base-overrides/_modules/localemod.py",
            REPOS_ROOT / "qubes-builderv2-github/githubbuilder/notify_issues.py",
            REPOS_ROOT / "qubes-builderv2-github/utils/combine-status.py",
            REPOS_ROOT / "qubes-builderv2-github/utils/parse-command",
            bv2_extract / "qubesbuilder/cli/cli_package.py",
            bv2_extract / "qubesbuilder/component.py",
            bv2_extract / "qubesbuilder/common.py",
            bv2_extract / "qubesbuilder/plugins/fetch/__init__.py",
        ]
        if (COMMUNITY_REPOS_ROOT / "tasket__wyng-util-qubes/src/wyng-util-qubes").is_file():
            clean_py_targets.append(COMMUNITY_REPOS_ROOT / "tasket__wyng-util-qubes/src/wyng-util-qubes")
        if (COMMUNITY_REPOS_ROOT / "Rudd-O__qubes-shared-folders/py/sharedfolders").is_dir():
            clean_py_targets.append(COMMUNITY_REPOS_ROOT / "Rudd-O__qubes-shared-folders/py/sharedfolders")

        subprocess.run(
            [
                sys.executable,
                "-B",
                str(PY_AST_CHECK),
                "--assert-clean",
                *[str(p) for p in clean_py_targets],
            ],
            check=True,
        )
