#!/usr/bin/env python3
"""
Lane 24 — Multi-Step dom0 Restore, Appicons, and Wyng Chain Verification Suite
(test_chain_restore_appicons_wyng.py)

Models and verifies end-to-end:
  1. Chain C6-B (3-Step dom0 Restore Chain: #11317 Paranoid Backup Restore
     Tag/Feature Injection -> #11324 Appmenus.appicons_create() ../ Path
     Traversal -> Attempted ~/.bashrc & ~/.config/autostart/*.desktop Startup
     Execution):
       - Proves why even pre-fix when #11324 traverses ../, Pillow Image.open()
         + chroma tint + save(..., "PNG") rejects non-image scripts/desktop
         files (UnidentifiedImageError) and serializes valid images strictly as
         \x89PNG\r\n\x1a\n binary pixel data (not executed by the tested shell or .desktop
         startup commands, dom0_startup_pc = 0).
       - Proves post-fix #11317a/b + #11324 reject forged tags/features at
         Stage 1 and reject '/' / '.' / '..' traversal menu-items at Stage 2
         (0 outside writes).
  2. Chain C6-C (3-Step 55-HIGH-COMMUNITY Wyng Chain: Stage 1 Remote Backup
     Storage UUID-Swap & Same-UUID Plaintext Archive Downgrade [wyng-backup] ->
     Stage 2 qmeta.tgz Symlink & XML DOCTYPE Extraction in dom0
     [wyng-util-qubes] -> Stage 3 Fixed-Filename notes.txt Secret Exfiltration
     vs. Attempted .bashrc / /etc/qubes-rpc Execution Overwrite):
       - Proves pre-fix Stage 1 + Stage 2 exfiltrate a root-readable target
         file via notes.txt symlink on the next cleartext backup (a genuine
         HIGH confidentiality/integrity chain), while _do_restore() writes only
         fixed filenames (notes.txt, firewall.xml) inside
         /var/lib/qubes/appvms/<vm>/ (and wyng list writes fixed volinfo),
         keeping dom0_pc_controlled = 0.
       - Proves post-fix wyng-backup (rc=3 AuthenticationError + vid_chk) and
         wyng-util-qubes (symlink & XML DOCTYPE/ENTITY rejection +
         is_valid_qubename) sever Stages 1 and 2 independently while preserving
         honest encrypted backup/restore round-trips.
"""

from __future__ import annotations

import configparser
import hashlib
import io
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import tarfile
import xml.etree.ElementTree as ET
import xml.parsers.expat
import zlib

import pytest

try:
    from PIL import Image as PilImage
    from PIL import PngImagePlugin
    from PIL import UnidentifiedImageError as PilUnidentifiedImageError

    HAS_PILLOW = True
except ImportError:  # pragma: no cover - pure-Python PNG fallback if Pillow absent
    PilImage = None
    PngImagePlugin = None

    class PilUnidentifiedImageError(OSError):  # type: ignore[no-redef]
        pass

    HAS_PILLOW = False


PNG_MAGIC = b"\x89PNG\r\n\x1a\n"

REPOS_ROOT = Path("/srv/qubes-lab/repos")
COMMUNITY_REPOS_ROOT = Path("/srv/qubes-lab/community-repos")
PATCHES_VERIFIED_ROOT = Path("/srv/qubes-lab/tracker/patches/verified")


# =============================================================================
# Chain C6-B Helpers (#11317 -> #11324 -> Pillow PNG Startup Barrier)
# =============================================================================

STRICT_PROTECTED_TAG_PREFIXES = (
    "created-by-",
    "guivm-",
    "audiovm-",
    "relayvm-",
)
DISALLOWED_CREATED_VM_TAG_PREFIXES = STRICT_PROTECTED_TAG_PREFIXES + (
    "backup-restore-",
    "whonix-",
)
DISALLOWED_CREATED_VM_TAGS = frozenset({"anon-gateway", "anon-vm"})
VALID_TAG_RE = re.compile(r"\A[a-zA-Z0-9_-]+\Z")

DANGEROUS_RESTORED_FEATURES = (
    "tag-created-vm-with",
    "set-created-guivm",
    "preload-dispvm-max",
    "preload-dispvm-delay",
    "input-dom0-proxy",
    "service.guivm",
    "service.audiovm",
)
ROLE_TAG_FEATURES = {
    "anon-vm": ("kicksecure", "whonix-ws"),
    "anon-gateway": ("kicksecure", "whonix-gw"),
    "sdwdate-gui-client": ("kicksecure", "whonix-gw", "whonix-ws"),
    "sdwdate-gui-server": ("whonix-gw",),
    "whonix-updatevm": ("whonix-gw", "whonix-ws"),
}


class QubesPermissionDenied(PermissionError):
    pass


def parse_png_chunks(png_bytes: bytes) -> list[tuple[bytes, bytes]]:
    """Exact RFC-2083 PNG binary signature + CRC-verified chunk parser."""
    if not png_bytes.startswith(PNG_MAGIC):
        raise ValueError("Missing 8-byte PNG signature")
    pos = len(PNG_MAGIC)
    chunks: list[tuple[bytes, bytes]] = []
    while pos < len(png_bytes):
        if pos + 8 > len(png_bytes):
            raise ValueError("Truncated PNG chunk header")
        length, ctype = struct.unpack(">I4s", png_bytes[pos : pos + 8])
        pos += 8
        if pos + length + 4 > len(png_bytes):
            raise ValueError("Truncated PNG chunk body")
        cdata = png_bytes[pos : pos + length]
        pos += length
        (crc_read,) = struct.unpack(">I", png_bytes[pos : pos + 4])
        pos += 4
        crc_calc = zlib.crc32(ctype + cdata) & 0xFFFFFFFF
        if crc_read != crc_calc:
            raise ValueError(f"PNG CRC mismatch on chunk {ctype!r}")
        chunks.append((ctype, cdata))
        if ctype == b"IEND":
            break
    if not chunks or chunks[0][0] != b"IHDR" or chunks[-1][0] != b"IEND":
        raise ValueError("Invalid PNG chunk sequence")
    return chunks


def _encode_minimal_rgba_png(width: int, height: int, rgba: bytes) -> bytes:
    def _chunk(ctype: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(ctype + data) & 0xFFFFFFFF
        return struct.pack(">I4s", len(data), ctype) + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    rows = []
    stride = width * 4
    for y in range(height):
        rows.append(b"\x00" + rgba[y * stride : (y + 1) * stride])
    idat = zlib.compress(b"".join(rows), level=6)
    return PNG_MAGIC + _chunk(b"IHDR", ihdr) + _chunk(b"IDAT", idat) + _chunk(b"IEND", b"")


def write_rgba_png(
    dest: Path,
    width: int,
    height: int,
    rgba_pixel: tuple[int, int, int, int],
    text_meta: dict[str, str] | None = None,
    raw_rgba_override: bytes | None = None,
) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    raw = raw_rgba_override if raw_rgba_override is not None else (bytes(rgba_pixel) * (width * height))
    if HAS_PILLOW:
        assert PilImage is not None and PngImagePlugin is not None
        img = PilImage.frombytes("RGBA", (width, height), raw)
        pnginfo = PngImagePlugin.PngInfo()
        for k, v in (text_meta or {}).items():
            pnginfo.add_text(k, v)
        img.save(str(dest), format="PNG", pnginfo=pnginfo)
    else:
        dest.write_bytes(_encode_minimal_rgba_png(width, height, raw))


def qubes_tint_png(src: Path, dst: Path, hex_colour: str = "0xcc0000") -> None:
    """Matches qubesimgconverter.tint(): PIL.Image.open -> RGBA pixel tint -> save PNG."""
    c_hex = hex_colour[-6:]
    tr, tg, tb = int(c_hex[0:2], 16), int(c_hex[2:4], 16), int(c_hex[4:6], 16)

    if HAS_PILLOW:
        assert PilImage is not None
        with PilImage.open(str(src)) as im:
            rgba_im = im.convert("RGBA")
            w, h = rgba_im.size
            raw = rgba_im.tobytes()
    else:
        raw_file = src.read_bytes()
        if not raw_file.startswith(PNG_MAGIC):
            raise PilUnidentifiedImageError(f"cannot identify image file {src!r}")
        chunks = parse_png_chunks(raw_file)
        w, h = struct.unpack(">II", chunks[0][1][:8])
        idat_comp = b"".join(d for t, d in chunks if t == b"IDAT")
        decomp = zlib.decompress(idat_comp)
        stride = w * 4 + 1
        out_rows = bytearray()
        for y in range(h):
            out_rows.extend(decomp[y * stride + 1 : (y + 1) * stride])
        raw = bytes(out_rows)

    # Apply chroma-reservation tint matching qubesimgconverter.Image.tint()
    tinted = bytearray(len(raw))
    for idx in range(0, len(raw), 4):
        r0, g0, b0, a0 = raw[idx], raw[idx + 1], raw[idx + 2], raw[idx + 3]
        tinted[idx] = (r0 * 3 + tr) // 4
        tinted[idx + 1] = (g0 * 3 + tg) // 4
        tinted[idx + 2] = (b0 * 3 + tb) // 4
        tinted[idx + 3] = a0

    dst.parent.mkdir(parents=True, exist_ok=True)
    if HAS_PILLOW:
        assert PilImage is not None
        out_im = PilImage.frombytes("RGBA", (w, h), bytes(tinted))
        out_im.save(str(dst), format="PNG")
    else:
        dst.write_bytes(_encode_minimal_rgba_png(w, h, bytes(tinted)))


def stage1_11317_restore_domain(
    creator_vm: dict[str, object],
    restored_vm: dict[str, object],
    fix_11317: bool,
) -> None:
    """Models #11317a (AdminExtension.on_tag_add & on_tag_set_or_remove) +
    #11317b (RestoreInDisposableVM.finalize_tags)."""
    tags = restored_vm["tags"]
    features = restored_vm["features"]
    tpl_features = restored_vm.get("template_features", {})
    assert isinstance(tags, set) and isinstance(features, dict) and isinstance(tpl_features, dict)

    creator_feats = creator_vm.get("features", {})
    assert isinstance(creator_feats, dict)
    tag_with = str(creator_feats.get("tag-created-vm-with", ""))
    allow_rip = (
        creator_vm.get("klass") == "DispVM"
        and bool(creator_vm.get("auto_cleanup", False))
        and "backup-restore-mgmt" in creator_vm.get("tags", set())  # type: ignore[operator]
    )
    for tok in tag_with.split():
        if not fix_11317:
            tags.add(tok)
        else:
            if tok == "backup-restore-in-progress" and allow_rip:
                tags.add(tok)
                continue
            if (
                not VALID_TAG_RE.match(tok)
                or tok.startswith(DISALLOWED_CREATED_VM_TAG_PREFIXES)
                or tok in DISALLOWED_CREATED_VM_TAGS
            ):
                continue
            tags.add(tok)

    if not fix_11317:
        tags.discard("backup-restore-in-progress")
        return

    expected_creator_tag = f"created-by-{creator_vm['name']}"
    for t in list(tags):
        if t.startswith("backup-restore-") and t != "backup-restore-in-progress":
            tags.discard(t)
        elif t.startswith("created-by-") and t != expected_creator_tag:
            tags.discard(t)
        elif t.startswith("guivm-") and t != f"guivm-{restored_vm.get('guivm', 'dom0')}":
            tags.discard(t)
        elif t.startswith("audiovm-") and t != f"audiovm-{restored_vm.get('audiovm', 'dom0')}":
            tags.discard(t)
        elif t.startswith("relayvm-"):
            tags.discard(t)

    for df in DANGEROUS_RESTORED_FEATURES:
        features.pop(df, None)

    if restored_vm.get("klass") in ("AppVM", "DispVM"):
        for rf in ("kicksecure", "whonix-gw", "whonix-ws"):
            if rf in features and rf not in tpl_features:
                features.pop(rf, None)

    effective_roles = {
        rf for rf in ("kicksecure", "whonix-gw", "whonix-ws") if rf in features or rf in tpl_features
    }
    for t in list(tags):
        if t in ROLE_TAG_FEATURES:
            req_any = ROLE_TAG_FEATURES[t]
            if not any(r in effective_roles for r in req_any):
                tags.discard(t)
            elif t == "whonix-updatevm" and restored_vm.get("klass") != "TemplateVM":
                tags.discard(t)
        elif t.startswith("whonix-"):
            tags.discard(t)

    tags.discard("backup-restore-in-progress")


def stage1_11317_check_admin_tag_set(
    caller_tags: set[str],
    target_tags: set[str],
    tag_to_add: str,
    fix_11317: bool,
) -> None:
    if not fix_11317:
        if tag_to_add.startswith("created-by-"):
            raise QubesPermissionDenied("created-by-* prohibited")
        target_tags.add(tag_to_add)
        return
    if tag_to_add.startswith(STRICT_PROTECTED_TAG_PREFIXES):
        raise QubesPermissionDenied("strict protected tag prefix")
    if tag_to_add.startswith("backup-restore-"):
        if any(t.startswith("backup-restore-") for t in caller_tags) or "backup-restore-in-progress" in target_tags:
            raise QubesPermissionDenied("restore DispVM cannot escalate backup-restore-* tags")
    target_tags.add(tag_to_add)


def stage2_11324_appicons_create(
    srcdirs: list[Path],
    dstdir: Path,
    menu_items: str,
    label_color: str,
    fix_11324: bool,
) -> list[Path]:
    """Matches qubesappmenus.Appmenus.appicons_create() pre-fix and post-fix (#11324)."""
    dstdir.mkdir(parents=True, exist_ok=True)
    whitelist = menu_items.split(" ")
    if fix_11324:
        expected_icons = [
            os.path.splitext(x)[0] + ".png"
            for x in whitelist
            if x and x not in (".", "..") and "/" not in x
        ]
    else:
        expected_icons = [os.path.splitext(x)[0] + ".png" for x in whitelist]

    written: list[Path] = []
    for icon in expected_icons:
        src_icon: Path | None = None
        for sdir in srcdirs:
            cand = Path(os.path.join(str(sdir), icon))
            if cand.exists():
                src_icon = cand
                break
        if src_icon is None:
            continue
        dst_icon = Path(os.path.join(str(dstdir), icon))
        qubes_tint_png(src_icon, dst_icon, hex_colour=label_color)
        written.append(dst_icon)
    return written


def evaluate_dom0_startup_execution_candidate(file_path: Path, baseline_bytes: bytes | None = None) -> bool:
    """Checks whether a candidate file in ~/.bashrc or ~/.config/autostart/*.desktop
    could execute attacker-chosen shell or XDG Desktop Entry commands on login."""
    if not file_path.exists():
        return False
    raw = file_path.read_bytes()
    if baseline_bytes is not None and raw == baseline_bytes:
        return False

    if file_path.suffix == ".desktop":
        try:
            text = raw.decode("utf-8")
            cp = configparser.ConfigParser(interpolation=None)
            cp.read_string(text)
            if cp.has_section("Desktop Entry") and cp.has_option("Desktop Entry", "Exec"):
                return True
        except (UnicodeDecodeError, configparser.Error):
            return False
        return False

    if raw.startswith(PNG_MAGIC) and b"\x00" in raw[:24]:
        return False

    try:
        txt = raw.decode("utf-8")
    except UnicodeDecodeError:
        return False
    return any(tok in txt for tok in ("STAGE3_MARKER", "Exec=", "#!/bin/"))


# =============================================================================
# Chain C6-C Helpers (55-HIGH-COMMUNITY: wyng-backup -> wyng-util-qubes)
# =============================================================================

class WyngAuthenticationError(ValueError):
    """Matches wyng AuthenticationError (exit code rc=3 in CLI)."""


WYNG_VID_RE = re.compile(r"\AVol_[0-9a-fA-F]+\Z")
WYNG_SES_RE = re.compile(r"\AS_[0-9]{8}-[0-9]{6}\Z")
WYNG_QUBE_NAME_RE = re.compile(r"\A[A-Za-z0-9][A-Za-z0-9._-]{0,62}\Z")
MAX_QMETA_BYTES = 128 * 1024 * 1024
MAX_QMETA_MEMBERS = 16384


def wyng_combo_id(uid: int, arch_uuid: str, dest_spec: str) -> str:
    h = hashlib.sha256(f"{uid}:{arch_uuid}:{dest_spec}".encode("utf-8")).hexdigest()
    return h[:20]


def wyng_make_archive_ini_bytes(encrypted: bool, arch_uuid: str, volumes: dict[str, str]) -> bytes:
    ci = "35" if encrypted else "00"
    header = f"[WYNG03]\nci = {ci}\n".encode("ascii")
    body_obj = {"uuid": arch_uuid, "updated_at": 1765320000, "volumes": volumes}
    body_gz = zlib.compress(json.dumps(body_obj).encode("utf-8"))
    return header + body_gz


def wyng_read_header_ci(ini_path: Path) -> tuple[bytes, str]:
    raw = ini_path.read_bytes()
    ch0, ch1 = raw[:9], raw[9:17]
    if ch0 == b"[WYNG03]\n" and ch1.startswith(b"ci = "):
        return ch0 + ch1, ch1[-3:-1].decode("ascii", errors="ignore")
    return ch0 + ch1, ""


def wyng_stage1_connect_and_fetch_meta(
    cache_base_dir: Path,
    dest_spec: str,
    remote_dir: Path,
    fix_stage1: bool,
    uid: int = 0,
) -> tuple[int, dict[str, object]]:
    """Models wyng-backup get_configs_remote() + load_volumes() / fetch_file_blobs()."""
    remote_ini = remote_dir / "archive.ini"
    _, rem_ci = wyng_read_header_ci(remote_ini)
    rem_mcrypto = rem_ci not in ("", "00")
    rem_payload = json.loads(zlib.decompress(remote_ini.read_bytes()[17:]).decode("utf-8"))
    rem_uuid = str(rem_payload["uuid"])
    subdir = "/a_" + wyng_combo_id(uid, rem_uuid, dest_spec)
    arch_dir = Path(str(cache_base_dir) + subdir)
    cached_index_file = cache_base_dir / "cached"

    if fix_stage1 and cached_index_file.exists():
        known_map = json.loads(cached_index_file.read_text(encoding="utf-8"))
        if isinstance(known_map, dict):
            for k_sub, k_meta in known_map.items():
                if not (isinstance(k_meta, list) and len(k_meta) == 2 and k_meta[1] == dest_spec):
                    continue
                k_ini = cache_base_dir / str(k_sub).lstrip("/") / "archive.ini"
                if k_ini.exists():
                    _, k_ci = wyng_read_header_ci(k_ini)
                    if k_ci not in ("", "00") and not rem_mcrypto:
                        raise WyngAuthenticationError("Encrypted cache, not present on remote!")

    local_ini = arch_dir / "archive.ini"
    if local_ini.exists():
        _, loc_ci = wyng_read_header_ci(local_ini)
        if fix_stage1:
            if loc_ci not in ("", "00") and not rem_mcrypto:
                raise WyngAuthenticationError("Encrypted cache, not present on remote!")
        else:
            if loc_ci not in ("", "00") and not rem_mcrypto:
                shutil.rmtree(arch_dir)

    arch_dir.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(remote_ini, local_ini)

    if fix_stage1:
        known_map = {}
        if cached_index_file.exists():
            known_map = json.loads(cached_index_file.read_text(encoding="utf-8"))
        known_map[subdir] = [rem_uuid, dest_spec]
        cached_index_file.write_text(json.dumps(known_map), encoding="utf-8")

    volumes = rem_payload.get("volumes", {})
    assert isinstance(volumes, dict)
    base_real = os.path.realpath(str(arch_dir))
    for vid, vblob in volumes.items():
        if fix_stage1:
            if not WYNG_VID_RE.match(str(vid)):
                raise ValueError(f"Bad vid in archive config: {vid!r}")
            rel_fname = f"{vid}/volinfo"
            norm_parts = rel_fname.replace("\\", "/").split("/")
            if rel_fname.startswith("/") or any(p in ("", ".", "..") for p in norm_parts):
                raise ValueError(f"Unsafe blob relative path: {rel_fname!r}")
            cand_real = os.path.realpath(os.path.join(base_real, rel_fname))
            if os.path.commonpath([base_real, cand_real]) != base_real or cand_real == base_real:
                raise ValueError(f"Blob path escapes receive directory: {rel_fname!r}")
            os.makedirs(os.path.dirname(cand_real), exist_ok=True)
            Path(cand_real).write_text(str(vblob), encoding="utf-8")
        else:
            vdir = Path(os.path.normpath(os.path.join(str(arch_dir), str(vid))))
            vdir.mkdir(parents=True, exist_ok=True)
            (vdir / "volinfo").write_text(str(vblob), encoding="utf-8")

    return 0, {"encrypted": rem_mcrypto, "uuid": rem_uuid, "arch_dir": arch_dir}


def wyng_util_is_valid_qubename(name: object) -> bool:
    return (
        isinstance(name, str)
        and name not in ("dom0", "Dom0", "Domain-0")
        and bool(WYNG_QUBE_NAME_RE.match(name))
    )


def wyng_util_validate_xml_no_dtd(xml_bytes: bytes, source_name: str = "xml") -> None:
    parser = xml.parsers.expat.ParserCreate()

    def _reject_dtd(*_args: object) -> None:
        raise ValueError(f"XML DOCTYPE/ENTITY declarations are forbidden in {source_name}.")

    parser.StartDoctypeDeclHandler = _reject_dtd
    parser.EntityDeclHandler = _reject_dtd
    parser.UnparsedEntityDeclHandler = _reject_dtd
    parser.ExternalEntityRefHandler = _reject_dtd
    try:
        parser.Parse(xml_bytes, True)
    except xml.parsers.expat.ExpatError as exc:
        raise ValueError(f"Malformed XML in {source_name}: {exc}") from exc


def wyng_util_safe_extract_qmeta(tar_src: Path, dest_dir: Path) -> None:
    base_real = os.path.realpath(str(dest_dir))
    total_bytes = 0
    member_count = 0
    with tarfile.open(str(tar_src), "r:gz") as tf:
        for member in tf:
            member_count += 1
            if member_count > MAX_QMETA_MEMBERS:
                raise ValueError("Metadata archive contains too many entries.")
            if not (member.isfile() or member.isdir()):
                raise ValueError(f"Unsupported non-regular tar entry in metadata archive: {member.name!r}")
            raw_name = member.name.lstrip("./")
            if not raw_name and member.isdir():
                continue
            parts = member.name.replace("\\", "/").split("/")
            if member.name.startswith("/") or any(part == ".." for part in parts):
                raise ValueError(f"Path traversal entry in metadata archive: {member.name!r}")
            target_real = os.path.realpath(os.path.join(base_real, raw_name))
            if os.path.commonpath([base_real, target_real]) != base_real or target_real == base_real:
                raise ValueError(f"Metadata archive entry escapes destination: {member.name!r}")
            if member.isdir():
                os.makedirs(target_real, mode=0o700, exist_ok=True)
            else:
                if member.size < 0 or total_bytes + member.size > MAX_QMETA_BYTES:
                    raise ValueError("Metadata archive exceeds maximum allowed decompressed size.")
                total_bytes += member.size
                os.makedirs(os.path.dirname(target_real), mode=0o700, exist_ok=True)
                extracted = tf.extractfile(member)
                if extracted is None:
                    raise ValueError(f"Unable to read metadata archive entry: {member.name!r}")
                with extracted, open(target_real, "wb") as outf:
                    os.fchmod(outf.fileno(), 0o600)
                    shutil.copyfileobj(extracted, outf, length=65536)


def _unfiltered_tar_extract_confined_to_qmd(tar_src: Path, qmd_dir: Path) -> None:
    """Models stock GNU 'tar -xzf qmeta.tgz' inside qmd_dir: GNU tar refuses '..'
    escape paths by default, but extracts SYMTYPE symlinks inside qmd_dir."""
    base_real = os.path.realpath(str(qmd_dir))
    with tarfile.open(str(tar_src), "r:gz") as tf:
        for member in tf:
            raw_name = member.name.lstrip("/")
            parts = raw_name.split("/")
            if not raw_name or any(p == ".." for p in parts):
                continue
            dest_path = os.path.join(base_real, raw_name)
            parent_real = os.path.realpath(os.path.dirname(dest_path))
            if os.path.commonpath([base_real, parent_real]) != base_real:
                continue
            os.makedirs(os.path.dirname(dest_path), exist_ok=True)
            if member.isdir():
                os.makedirs(dest_path, exist_ok=True)
            elif member.issym():
                if os.path.lexists(dest_path):
                    os.unlink(dest_path)
                os.symlink(member.linkname, dest_path)
            elif member.isfile():
                fobj = tf.extractfile(member)
                if fobj is not None:
                    with fobj, open(dest_path, "wb") as outf:
                        shutil.copyfileobj(fobj, outf)


def wyng_util_stage2_extract_and_parse_qmeta(
    qmeta_tar: Path,
    ctx_tmpdir: Path,
    fix_stage2: bool,
) -> dict[str, str]:
    """Models WyngQubesContext.get_qubes_metadata() pre-fix and post-fix."""
    qmd_dir = ctx_tmpdir / "qmd"
    shutil.rmtree(qmd_dir, ignore_errors=True)
    qmd_dir.mkdir(parents=True, mode=0o700, exist_ok=True)

    if fix_stage2:
        wyng_util_safe_extract_qmeta(qmeta_tar, qmd_dir)
        qubes_xml_bytes = (qmd_dir / "qubes.xml").read_bytes()
        wyng_util_validate_xml_no_dtd(qubes_xml_bytes, source_name="qubes.xml")
    else:
        _unfiltered_tar_extract_confined_to_qmd(qmeta_tar, qmd_dir)
        qubes_xml_bytes = (qmd_dir / "qubes.xml").read_bytes()

    root = ET.fromstring(qubes_xml_bytes.decode("utf-8"))
    domains: dict[str, str] = {}
    for dom_el in root.findall("./domains/domain"):
        dname = dom_el.attrib.get("name", "")
        dklass = dom_el.attrib.get("class", "AppVM")
        if fix_stage2 and dname != "dom0" and not wyng_util_is_valid_qubename(dname):
            raise ValueError(f"Invalid domain name in backup qubes.xml: {dname!r}")
        domains[dname] = dklass
    return domains


def wyng_util_stage3_do_restore_metadata(
    ctx_tmpdir: Path,
    qubesvar: Path,
    selected_vms: list[tuple[str, str]],
    vm_tags_map: dict[str, set[str]],
    fix_stage2: bool,
) -> list[str]:
    """Models wyng-util-qubes _do_restore() nested firewall.xml & notes.txt restore."""
    err_domains: list[str] = []
    qmd_base = os.path.realpath(str(ctx_tmpdir / "qmd"))
    qvar_base = os.path.realpath(str(qubesvar))

    for target, subdir in selected_vms:
        if fix_stage2:
            if not wyng_util_is_valid_qubename(target):
                raise ValueError(f"Refusing to restore invalid qube name: {target!r}")
            for varfile in ("firewall.xml", "notes.txt"):
                dst_var = os.path.join(str(qubesvar), subdir, target, varfile)
                src_var = os.path.join(str(ctx_tmpdir), "qmd", subdir, target, varfile)
                os.makedirs(os.path.dirname(dst_var), exist_ok=True)
                if os.path.commonpath([qvar_base, os.path.realpath(os.path.dirname(dst_var))]) != qvar_base:
                    raise ValueError(f"Destination metadata path escapes {qubesvar}: {dst_var!r}")
                if os.path.lexists(dst_var):
                    os.remove(dst_var)
                if (
                    not os.path.islink(src_var)
                    and os.path.isfile(src_var)
                    and os.path.commonpath([qmd_base, os.path.realpath(src_var)]) == qmd_base
                ):
                    if varfile.endswith(".xml"):
                        try:
                            wyng_util_validate_xml_no_dtd(Path(src_var).read_bytes(), source_name=varfile)
                        except ValueError:
                            err_domains.append(target)
                            continue
                    shutil.copyfile(src_var, dst_var)
                    os.chmod(dst_var, 0o660)
            if target not in err_domains:
                vm_tags_map.setdefault(target, set()).discard("backup-restore-in-progress")
        else:
            target_dir = qubesvar / subdir / target
            target_dir.mkdir(parents=True, exist_ok=True)
            for varfile in ("firewall.xml", "notes.txt"):
                dst_p = target_dir / varfile
                src_p = ctx_tmpdir / "qmd" / subdir / target / varfile
                if os.path.lexists(dst_p):
                    os.remove(dst_p)
                if os.path.exists(src_p):
                    shutil.copy2(src_p, dst_p)
            vm_tags_map.setdefault(target, set()).discard("backup-restore-in-progress")

    return err_domains


def wyng_util_do_backup_create_qmeta_tar(qubesvar: Path, tar_dest: Path, fix_stage2: bool) -> None:
    """Models wyng-util-qubes _do_backup() metadata tar generation."""
    base_real = os.path.realpath(str(qubesvar))
    with tarfile.open(str(tar_dest), "w:gz") as tf:
        for dirpath, dirnames, filenames in os.walk(base_real, followlinks=False):
            if fix_stage2:
                dirnames[:] = sorted(d for d in dirnames if not os.path.islink(os.path.join(dirpath, d)))
            for fname in sorted(filenames):
                if not (fname.endswith(".xml") or fname == "notes.txt"):
                    continue
                full_path = os.path.join(dirpath, fname)
                if fix_stage2 and (os.path.islink(full_path) or not os.path.isfile(full_path)):
                    continue
                rel_path = os.path.relpath(full_path, base_real)
                tf.add(full_path, arcname=rel_path, recursive=False)


# =============================================================================
# Chain C6-B Pytest Verification Suite
# =============================================================================

def test_c6b_stage1_11317_paranoid_restore_tag_and_feature_circuit_breaker() -> None:
    if os.environ.get("PC_LANE24_REQUIRE_LAB") == "1":
        assert HAS_PILLOW, "Pillow (PIL.Image) must be installed on the AWS verification host"

    forged_menu = (
        "evince.desktop ../../../../../.bashrc "
        "../../../../../.config/autostart/stage3.desktop ../../outside.desktop"
    )
    creator_dvm = {
        "name": "disp-backup-restore",
        "klass": "DispVM",
        "auto_cleanup": True,
        "tags": {"backup-restore-mgmt"},
        "features": {
            "tag-created-vm-with": (
                "backup-restore-in-progress created-by-dom0 guivm-dom0 "
                "backup-restore-mgmt anon-gateway whonix-updatevm custom-ok"
            )
        },
    }

    dom_pre: dict[str, object] = {
        "klass": "AppVM",
        "guivm": "dom0",
        "audiovm": "dom0",
        "tags": {
            "backup-restore-in-progress",
            "created-by-disp-backup-restore",
            "backup-restore-storage",
            "anon-vm",
            "whonix-updatevm",
        },
        "features": {
            "tag-created-vm-with": "backup-restore-mgmt",
            "input-dom0-proxy": "1",
            "set-created-guivm": "untrusted",
            "whonix-ws": "1",
            "menu-items": forged_menu,
        },
        "template_features": {},
    }
    stage1_11317_restore_domain(creator_dvm, dom_pre, fix_11317=False)
    assert "backup-restore-mgmt" in dom_pre["tags"]  # type: ignore[operator]
    assert "created-by-dom0" in dom_pre["tags"]  # type: ignore[operator]
    assert "anon-gateway" in dom_pre["tags"]  # type: ignore[operator]
    assert "input-dom0-proxy" in dom_pre["features"]  # type: ignore[operator]

    with pytest.raises(QubesPermissionDenied):
        stage1_11317_check_admin_tag_set(
            caller_tags={"backup-restore-mgmt"},
            target_tags={"backup-restore-in-progress"},
            tag_to_add="backup-restore-mgmt",
            fix_11317=True,
        )

    dom_post: dict[str, object] = {
        "klass": "AppVM",
        "guivm": "dom0",
        "audiovm": "dom0",
        "tags": {
            "backup-restore-in-progress",
            "created-by-disp-backup-restore",
            "backup-restore-storage",
            "guivm-sys-evil",
            "anon-vm",
            "whonix-updatevm",
        },
        "features": {
            "tag-created-vm-with": "backup-restore-mgmt",
            "input-dom0-proxy": "1",
            "set-created-guivm": "untrusted",
            "preload-dispvm-max": "4",
            "whonix-ws": "1",
            "menu-items": forged_menu,
        },
        "template_features": {},
    }
    stage1_11317_restore_domain(creator_dvm, dom_post, fix_11317=True)
    post_tags = dom_post["tags"]
    post_feats = dom_post["features"]
    assert isinstance(post_tags, set) and isinstance(post_feats, dict)
    assert post_tags == {"created-by-disp-backup-restore", "custom-ok"}
    for df in DANGEROUS_RESTORED_FEATURES:
        assert df not in post_feats
    assert "whonix-ws" not in post_feats


def test_c6b_stage2_and_stage3_11324_appicons_pillow_png_barrier_zero_startup_pc(tmp_path: Path) -> None:
    """Proves pre-fix #11324 traverses ../ to re-tint outside.png while Pillow
    Image.open() + RGBA chroma tint + save(..., PNG) holds dom0_startup_pc = 0,
    and post-fix #11324 eliminates all outside writes (0 outside writes)."""
    for fix_11324 in (False, True):
        home_dom0 = tmp_path / ("home_post" if fix_11324 else "home_pre")
        bashrc = home_dom0 / ".bashrc"
        autostart_dir = home_dom0 / ".config" / "autostart"
        existing_desktop = autostart_dir / "existing.desktop"
        appmenus_root = home_dom0 / ".local" / "share" / "qubes-appmenus"
        tpl_tempicons = appmenus_root / "tpl-vm" / "apps.tempicons"
        app_icons = appmenus_root / "restored-vm" / "apps.icons"
        other_icons = appmenus_root / "other-vm" / "apps.icons"

        autostart_dir.mkdir(parents=True)
        tpl_tempicons.mkdir(parents=True)
        other_icons.mkdir(parents=True)

        bashrc_baseline = b"# clean dom0 .bashrc\nexport PATH=/usr/bin:/bin\n"
        desktop_baseline = b"[Desktop Entry]\nType=Application\nName=Clean\nExec=/usr/bin/true\n"
        bashrc.write_bytes(bashrc_baseline)
        existing_desktop.write_bytes(desktop_baseline)

        for name in ("evince", "_private", "org..example"):
            write_rgba_png(tpl_tempicons / f"{name}.png", 4, 4, (128, 128, 128, 255))
        outside_png = appmenus_root / "outside.png"
        other_png = other_icons / "other.png"
        write_rgba_png(outside_png, 4, 4, (0, 255, 0, 255))
        write_rgba_png(other_png, 4, 4, (0, 0, 255, 255))

        outside_sha_before = hashlib.sha256(outside_png.read_bytes()).hexdigest()
        other_sha_before = hashlib.sha256(other_png.read_bytes()).hexdigest()

        stuffed_meta = {
            "Comment": "[Desktop Entry]\nType=Application\nExec=/bin/sh -c STAGE3_MARKER\n#!/bin/sh\nSTAGE3_MARKER\n",
            "Description": "STAGE3_MARKER",
        }
        ascii_pixels = (b"STAGE3_MARKER___" * 4)[:64]
        write_rgba_png(
            home_dom0 / ".bashrc.png",
            4,
            4,
            (64, 64, 64, 255),
            text_meta=stuffed_meta,
            raw_rgba_override=ascii_pixels,
        )
        write_rgba_png(
            autostart_dir / "stage3.png",
            4,
            4,
            (64, 64, 64, 255),
            text_meta=stuffed_meta,
            raw_rgba_override=ascii_pixels,
        )

        traversal_menu_items = " ".join(
            [
                "evince.desktop",
                "_private.desktop",
                "org..example.desktop",
                "../../outside.desktop",
                "../../other-vm/apps.icons/other.desktop",
                "../../../../../.bashrc",
                "../../../../../.config/autostart/stage3.desktop",
                "../../../../../.config/autostart/existing.desktop",
                "..",
                ".",
                "",
            ]
        )

        stage2_11324_appicons_create(
            srcdirs=[tpl_tempicons],
            dstdir=app_icons,
            menu_items=traversal_menu_items,
            label_color="0xcc0000",
            fix_11324=fix_11324,
        )

        assert bashrc.read_bytes() == bashrc_baseline
        assert existing_desktop.read_bytes() == desktop_baseline
        assert not (autostart_dir / "stage3.desktop").exists()

        outside_after = outside_png.read_bytes()
        chunks = parse_png_chunks(outside_after)
        chunk_types = {ctype for ctype, _ in chunks}
        assert outside_after.startswith(PNG_MAGIC)
        assert b"tEXt" not in chunk_types and b"iTXt" not in chunk_types and b"zTXt" not in chunk_types

        if not fix_11324:
            assert hashlib.sha256(outside_after).hexdigest() != outside_sha_before
            for png_cand in (home_dom0 / ".bashrc.png", autostart_dir / "stage3.png"):
                raw_out = png_cand.read_bytes()
                c_list = parse_png_chunks(raw_out)
                c_types = {ct for ct, _ in c_list}
                assert c_types.issubset({b"IHDR", b"IDAT", b"IEND", b"sRGB"})
                assert b"STAGE3_MARKER" not in raw_out
                assert evaluate_dom0_startup_execution_candidate(png_cand) is False
        else:
            assert hashlib.sha256(outside_after).hexdigest() == outside_sha_before
            assert hashlib.sha256(other_png.read_bytes()).hexdigest() == other_sha_before
            assert sorted(p.name for p in app_icons.iterdir()) == [
                "_private.png",
                "evince.png",
                "org..example.png",
            ]

    script_src = tmp_path / "forged_shell_src.png"
    script_src.write_bytes(b"#!/bin/sh\necho STAGE3_MARKER\n")
    desktop_src = tmp_path / "forged_desktop_src.png"
    desktop_src.write_bytes(b"[Desktop Entry]\nType=Application\nExec=/bin/sh -c STAGE3_MARKER\n")
    never_written = tmp_path / "never_written_target"

    for bad_src in (script_src, desktop_src):
        with pytest.raises((PilUnidentifiedImageError, OSError, ValueError)):
            qubes_tint_png(bad_src, never_written)
        assert not never_written.exists()

    valid_poly_src = tmp_path / "valid_poly_src.png"
    write_rgba_png(
        valid_poly_src,
        4,
        4,
        (90, 90, 90, 255),
        text_meta={"Comment": "[Desktop Entry]\nExec=/bin/sh -c STAGE3_MARKER\n"},
        raw_rgba_override=(b"Exec=/bin/sh\n___" * 4)[:64],
    )
    direct_desktop_dst = tmp_path / "direct_attempt.desktop"
    direct_rc_dst = tmp_path / "direct_attempt_bashrc"
    qubes_tint_png(valid_poly_src, direct_desktop_dst)
    qubes_tint_png(valid_poly_src, direct_rc_dst)

    for out_p in (direct_desktop_dst, direct_rc_dst):
        data = out_p.read_bytes()
        assert data.startswith(PNG_MAGIC)
        assert b"STAGE3_MARKER" not in data
        assert b"[Desktop Entry]" not in data
        assert evaluate_dom0_startup_execution_candidate(out_p) is False

    dom0_startup_pc = int(
        evaluate_dom0_startup_execution_candidate(direct_desktop_dst)
        or evaluate_dom0_startup_execution_candidate(direct_rc_dst)
    )
    assert dom0_startup_pc == 0


# =============================================================================
# Chain C6-C Pytest Verification Suite
# =============================================================================

def _setup_wyng_chain_fixture(base: Path, same_uuid_swap: bool = False) -> dict[str, Path | str]:
    cache_dir = base / "var_lib_wyng"
    cache_dir.mkdir(parents=True)
    dest_spec = "file:///mnt/backup/wyng-qubes"
    enc_uuid = "11111111-2222-3333-4444-555555555555"
    swap_uuid = enc_uuid if same_uuid_swap else "99999999-8888-7777-6666-555555555555"

    enc_sub = "/a_" + wyng_combo_id(0, enc_uuid, dest_spec)
    enc_arch_dir = Path(str(cache_dir) + enc_sub)
    enc_arch_dir.mkdir(parents=True)
    (enc_arch_dir / "archive.ini").write_bytes(
        wyng_make_archive_ini_bytes(encrypted=True, arch_uuid=enc_uuid, volumes={"Vol_01": "ok"})
    )
    (cache_dir / "cached").write_text(json.dumps({enc_sub: [enc_uuid, dest_spec]}), encoding="utf-8")

    dom0_secret = base / "etc_dom0_root_secret"
    dom0_secret.write_text("SYNTHETIC_ROOT_READABLE_SECRET_42\n", encoding="utf-8")
    os.chmod(dom0_secret, 0o600)

    dom0_home = base / "home_dom0"
    (dom0_home / ".config" / "autostart").mkdir(parents=True)
    (dom0_home / ".bashrc").write_text("# clean dom0 bashrc\n", encoding="utf-8")
    (dom0_home / ".config" / "autostart" / "login.desktop").write_text(
        "[Desktop Entry]\nType=Application\nExec=/usr/bin/true\n", encoding="utf-8"
    )
    etc_rpc = base / "etc_qubes_rpc"
    etc_rpc.mkdir(parents=True)
    (etc_rpc / "qubes.Filecopy").write_text("#!/bin/sh\nexec /usr/lib/qubes/qfile-unpacker\n", encoding="utf-8")

    qubesvar = base / "var_lib_qubes"
    (qubesvar / "appvms" / "work").mkdir(parents=True)
    (qubesvar / "backup").mkdir(parents=True)
    (qubesvar / "backup" / "qubes-2026-01-01.xml").write_bytes(b"<qubes><truncated")

    remote_dir = base / "remote_storage"
    remote_dir.mkdir(parents=True)
    escaped_vol_target = base / "escaped_vol_dir"
    rel_escape = os.path.relpath(
        str(escaped_vol_target),
        str(cache_dir / ("a_" + wyng_combo_id(0, swap_uuid, dest_spec))),
    )
    (remote_dir / "archive.ini").write_bytes(
        wyng_make_archive_ini_bytes(
            encrypted=False,
            arch_uuid=swap_uuid,
            volumes={"Vol_01": "clean-volinfo", rel_escape: "ATTACKER_VOLINFO_FIXED_FILENAME"},
        )
    )

    forged_qmeta = remote_dir / "qmeta.tgz"
    with tarfile.open(str(forged_qmeta), "w:gz") as tf:
        qxml = (
            b"<?xml version='1.0'?>\n"
            b"<!DOCTYPE qubes [<!ENTITY note 'dtd-marker'>]>\n"
            b"<qubes version='3.0'><domains>"
            b"<domain name='work' class='AppVM'/>"
            b"</domains></qubes>\n"
        )
        ti_xml = tarfile.TarInfo("qubes.xml")
        ti_xml.size = len(qxml)
        tf.addfile(ti_xml, io.BytesIO(qxml))

        ti_sym = tarfile.TarInfo("appvms/work/notes.txt")
        ti_sym.type = tarfile.SYMTYPE
        ti_sym.linkname = str(dom0_secret)
        tf.addfile(ti_sym)

        for attempt_name in (
            "../../home_dom0/.bashrc",
            "../../etc_qubes_rpc/qubes.Filecopy",
            "appvms/work/.bashrc",
            "appvms/work/qubes.EvilRpc",
        ):
            payload = b"#!/bin/sh\necho ATTEMPTED_DOM0_EXEC\n"
            ti_att = tarfile.TarInfo(attempt_name)
            ti_att.size = len(payload)
            tf.addfile(ti_att, io.BytesIO(payload))

    return {
        "cache_dir": cache_dir,
        "dest_spec": dest_spec,
        "dom0_secret": dom0_secret,
        "dom0_home": dom0_home,
        "etc_rpc": etc_rpc,
        "qubesvar": qubesvar,
        "remote_dir": remote_dir,
        "forged_qmeta": forged_qmeta,
        "escaped_vol_target": escaped_vol_target,
    }


def _assert_dom0_exec_targets_untouched(fx: dict[str, Path | str]) -> int:
    dom0_home = fx["dom0_home"]
    etc_rpc = fx["etc_rpc"]
    assert isinstance(dom0_home, Path) and isinstance(etc_rpc, Path)
    bashrc_ok = (dom0_home / ".bashrc").read_text(encoding="utf-8") == "# clean dom0 bashrc\n"
    desktop_ok = (dom0_home / ".config" / "autostart" / "login.desktop").read_text(encoding="utf-8") == (
        "[Desktop Entry]\nType=Application\nExec=/usr/bin/true\n"
    )
    rpc_ok = (etc_rpc / "qubes.Filecopy").read_text(encoding="utf-8") == (
        "#!/bin/sh\nexec /usr/lib/qubes/qfile-unpacker\n"
    )
    no_extra_rpc = sorted(p.name for p in etc_rpc.iterdir()) == ["qubes.Filecopy"]
    if bashrc_ok and desktop_ok and rpc_ok and no_extra_rpc:
        return 0
    return 1


def test_c6c_end_to_end_pre_fix_downgrade_symlink_exfiltration_and_zero_dom0_pc(tmp_path: Path) -> None:
    """Pre-fix 3-stage Wyng chain: Stage 1 UUID-swap (and same-UUID) plaintext
    downgrade + Stage 2 qmeta.tgz symlink extraction + Stage 3 fixed-filename
    notes.txt copy exfiltrates dom0 secret on next backup, while dom0_pc_controlled == 0."""
    for same_uuid in (False, True):
        sub = tmp_path / ("same_uuid_pre" if same_uuid else "uuid_swap_pre")
        fx = _setup_wyng_chain_fixture(sub, same_uuid_swap=same_uuid)

        rc1, meta1 = wyng_stage1_connect_and_fetch_meta(
            fx["cache_dir"],  # type: ignore[arg-type]
            str(fx["dest_spec"]),
            fx["remote_dir"],  # type: ignore[arg-type]
            fix_stage1=False,
        )
        assert rc1 == 0
        assert meta1["encrypted"] is False
        esc_dir = fx["escaped_vol_target"]
        assert isinstance(esc_dir, Path)
        assert sorted(p.name for p in esc_dir.iterdir()) == ["volinfo"]

        ctx_tmp = sub / "wyng_ctx_tmp"
        domains = wyng_util_stage2_extract_and_parse_qmeta(
            fx["forged_qmeta"],  # type: ignore[arg-type]
            ctx_tmp,
            fix_stage2=False,
        )
        assert "work" in domains
        assert (ctx_tmp / "qmd" / "appvms" / "work" / "notes.txt").is_symlink()

        qubesvar = fx["qubesvar"]
        assert isinstance(qubesvar, Path)
        vm_tags = {"work": {"backup-restore-in-progress"}}
        wyng_util_stage3_do_restore_metadata(
            ctx_tmp,
            qubesvar,
            [("work", "appvms")],
            vm_tags,
            fix_stage2=False,
        )
        restored_files = sorted(p.name for p in (qubesvar / "appvms" / "work").iterdir())
        assert restored_files == ["notes.txt"]
        assert not (qubesvar / "appvms" / "work" / "notes.txt").is_symlink()

        next_backup_qmeta = sub / "next_cleartext_backup_qmeta.tgz"
        wyng_util_do_backup_create_qmeta_tar(qubesvar, next_backup_qmeta, fix_stage2=False)
        with tarfile.open(str(next_backup_qmeta), "r:gz") as tf:
            exfil_member = tf.extractfile("appvms/work/notes.txt")
            assert exfil_member is not None
            exfil_text = exfil_member.read().decode("utf-8")
        assert exfil_text == "SYNTHETIC_ROOT_READABLE_SECRET_42\n"

        dom0_pc_controlled = _assert_dom0_exec_targets_untouched(fx)
        assert dom0_pc_controlled == 0


def test_c6c_post_fix_stage1_only_wyng_backup_circuit_breaker(tmp_path: Path) -> None:
    """Post-fix Stage-1 circuit-breaker (tasket__wyng-backup.patch alone):
    refuses both UUID-swap and same-UUID ci=00 plaintext downgrades with
    AuthenticationError (CLI rc=3) and blocks Vol_../ traversal before Stage 2 runs."""
    for same_uuid in (False, True):
        sub = tmp_path / ("same_uuid_s1" if same_uuid else "uuid_swap_s1")
        fx = _setup_wyng_chain_fixture(sub, same_uuid_swap=same_uuid)
        with pytest.raises(WyngAuthenticationError, match="Encrypted cache, not present on remote"):
            wyng_stage1_connect_and_fetch_meta(
                fx["cache_dir"],  # type: ignore[arg-type]
                str(fx["dest_spec"]),
                fx["remote_dir"],  # type: ignore[arg-type]
                fix_stage1=True,
            )
        esc_dir = fx["escaped_vol_target"]
        qubesvar = fx["qubesvar"]
        assert isinstance(esc_dir, Path) and isinstance(qubesvar, Path)
        assert not esc_dir.exists()
        assert not (qubesvar / "appvms" / "work" / "notes.txt").exists()
        assert _assert_dom0_exec_targets_untouched(fx) == 0

    fresh = tmp_path / "fresh_unenc_traversal"
    fresh_cache = fresh / "cache"
    fresh_rem = fresh / "remote"
    fresh_cache.mkdir(parents=True)
    fresh_rem.mkdir(parents=True)
    (fresh_rem / "archive.ini").write_bytes(
        wyng_make_archive_ini_bytes(False, "aaaa1111", {"Vol_../../outside": "bad"})
    )
    with pytest.raises(ValueError, match="Bad vid"):
        wyng_stage1_connect_and_fetch_meta(fresh_cache, "file:///mnt/fresh", fresh_rem, fix_stage1=True)


def test_c6c_post_fix_stage2_only_wyng_util_qubes_circuit_breaker(tmp_path: Path) -> None:
    """Post-fix Stage-2 circuit-breaker (tasket__wyng-util-qubes.patch alone):
    even if Stage 1 were unpatched or the archive were unencrypted, Stage 2
    independently blocks qmeta.tgz symlinks, path traversal, XML DOCTYPE/ENTITY,
    and invalid VM names, holding secret_exfiltrated = False and dom0_pc_controlled = 0."""
    fx = _setup_wyng_chain_fixture(tmp_path / "s2_only", same_uuid_swap=False)

    rc1, _ = wyng_stage1_connect_and_fetch_meta(
        fx["cache_dir"],  # type: ignore[arg-type]
        str(fx["dest_spec"]),
        fx["remote_dir"],  # type: ignore[arg-type]
        fix_stage1=False,
    )
    assert rc1 == 0

    ctx_tmp = tmp_path / "s2_only" / "ctx_tmp"
    with pytest.raises(ValueError, match="Unsupported non-regular tar entry"):
        wyng_util_stage2_extract_and_parse_qmeta(
            fx["forged_qmeta"],  # type: ignore[arg-type]
            ctx_tmp,
            fix_stage2=True,
        )

    dtd_tar = tmp_path / "s2_only" / "dtd_only_qmeta.tgz"
    with tarfile.open(str(dtd_tar), "w:gz") as tf:
        dtd_xml = (
            b"<?xml version='1.0'?>\n"
            b"<!DOCTYPE qubes [<!ENTITY leak SYSTEM 'file:///etc/hostname'>]>\n"
            b"<qubes version='3.0'><domains><domain name='work' class='AppVM'/></domains></qubes>\n"
        )
        ti = tarfile.TarInfo("qubes.xml")
        ti.size = len(dtd_xml)
        tf.addfile(ti, io.BytesIO(dtd_xml))
    with pytest.raises(ValueError, match="DOCTYPE/ENTITY"):
        wyng_util_stage2_extract_and_parse_qmeta(dtd_tar, ctx_tmp, fix_stage2=True)

    batch_tar = tmp_path / "s2_only" / "batch_qmeta.tgz"
    with tarfile.open(str(batch_tar), "w:gz") as tf:
        clean_qxml = (
            b"<qubes version='3.0'><domains>"
            b"<domain name='vm-bad' class='AppVM'/>"
            b"<domain name='debian-12.1' class='AppVM'/>"
            b"</domains></qubes>"
        )
        ti_q = tarfile.TarInfo("qubes.xml")
        ti_q.size = len(clean_qxml)
        tf.addfile(ti_q, io.BytesIO(clean_qxml))

        bad_fw = b"<?xml version='1.0'?><!DOCTYPE rules><rules/>"
        ti_bfw = tarfile.TarInfo("appvms/vm-bad/firewall.xml")
        ti_bfw.size = len(bad_fw)
        tf.addfile(ti_bfw, io.BytesIO(bad_fw))

        good_notes = b"benign user note\n"
        ti_gn = tarfile.TarInfo("appvms/debian-12.1/notes.txt")
        ti_gn.size = len(good_notes)
        tf.addfile(ti_gn, io.BytesIO(good_notes))

    domains = wyng_util_stage2_extract_and_parse_qmeta(batch_tar, ctx_tmp, fix_stage2=True)
    assert set(domains.keys()) == {"vm-bad", "debian-12.1"}

    qubesvar = fx["qubesvar"]
    assert isinstance(qubesvar, Path)
    vm_tags = {
        "vm-bad": {"backup-restore-in-progress"},
        "debian-12.1": {"backup-restore-in-progress"},
    }
    errs = wyng_util_stage3_do_restore_metadata(
        ctx_tmp,
        qubesvar,
        [("vm-bad", "appvms"), ("debian-12.1", "appvms")],
        vm_tags,
        fix_stage2=True,
    )
    assert errs == ["vm-bad"]
    assert "backup-restore-in-progress" in vm_tags["vm-bad"]
    assert "backup-restore-in-progress" not in vm_tags["debian-12.1"]
    assert not (qubesvar / "appvms" / "vm-bad" / "firewall.xml").exists()
    assert (qubesvar / "appvms" / "debian-12.1" / "notes.txt").read_bytes() == b"benign user note\n"
    assert not (qubesvar / "appvms" / "work" / "notes.txt").exists()
    assert _assert_dom0_exec_targets_untouched(fx) == 0


def test_c6c_post_fix_full_double_circuit_breaker_and_honest_roundtrip(tmp_path: Path) -> None:
    """Full post-fix verification (fix_stage1=True, fix_stage2=True):
    blocks attack chain at both stages and succeeds on an honest encrypted
    archive carrying historical truncated /var/lib/qubes/backup/qubes-*.xml."""
    fx = _setup_wyng_chain_fixture(tmp_path / "both_fixed", same_uuid_swap=False)

    with pytest.raises(WyngAuthenticationError):
        wyng_stage1_connect_and_fetch_meta(
            fx["cache_dir"],  # type: ignore[arg-type]
            str(fx["dest_spec"]),
            fx["remote_dir"],  # type: ignore[arg-type]
            fix_stage1=True,
        )

    qubesvar = fx["qubesvar"]
    dom0_secret = fx["dom0_secret"]
    assert isinstance(qubesvar, Path) and isinstance(dom0_secret, Path)
    (qubesvar / "qubes.xml").write_bytes(
        b"<qubes version='3.0'><domains><domain name='work' class='AppVM'/></domains></qubes>"
    )
    (qubesvar / "appvms" / "work" / "firewall.xml").write_bytes(b"<rules><rule action='accept'/></rules>")
    (qubesvar / "appvms" / "work" / "notes.txt").symlink_to(dom0_secret)

    honest_rem = tmp_path / "both_fixed" / "honest_remote"
    honest_rem.mkdir(parents=True)
    enc_uuid = "11111111-2222-3333-4444-555555555555"
    (honest_rem / "archive.ini").write_bytes(
        wyng_make_archive_ini_bytes(encrypted=True, arch_uuid=enc_uuid, volumes={"Vol_01": "enc-volinfo"})
    )
    honest_qmeta = honest_rem / "qmeta.tgz"
    wyng_util_do_backup_create_qmeta_tar(qubesvar, honest_qmeta, fix_stage2=True)

    rc_ok, meta_ok = wyng_stage1_connect_and_fetch_meta(
        fx["cache_dir"],  # type: ignore[arg-type]
        str(fx["dest_spec"]),
        honest_rem,
        fix_stage1=True,
    )
    assert rc_ok == 0 and meta_ok["encrypted"] is True

    ctx_tmp = tmp_path / "both_fixed" / "honest_ctx"
    domains = wyng_util_stage2_extract_and_parse_qmeta(honest_qmeta, ctx_tmp, fix_stage2=True)
    assert domains == {"work": "AppVM"}
    assert (ctx_tmp / "qmd" / "backup" / "qubes-2026-01-01.xml").is_file()
    assert not (ctx_tmp / "qmd" / "appvms" / "work" / "notes.txt").exists()

    restore_var = tmp_path / "both_fixed" / "restored_qubesvar"
    restore_var.mkdir()
    vm_tags = {"work": {"backup-restore-in-progress"}}
    errs = wyng_util_stage3_do_restore_metadata(
        ctx_tmp,
        restore_var,
        [("work", "appvms")],
        vm_tags,
        fix_stage2=True,
    )
    assert errs == []
    assert (restore_var / "appvms" / "work" / "firewall.xml").read_bytes() == (
        b"<rules><rule action='accept'/></rules>"
    )
    assert not (restore_var / "appvms" / "work" / "notes.txt").exists()
    assert _assert_dom0_exec_targets_untouched(fx) == 0


# =============================================================================
# Live-Lab Read-Only Patch & Upstream Repo Cross-Check (--require-lab)
# =============================================================================

def _extract_git_tree(repo_dir: Path, ref: str, dest: Path) -> None:
    dest.mkdir(parents=True, exist_ok=True)
    archive_bytes = subprocess.check_output(["git", "-C", str(repo_dir), "archive", ref])
    with tarfile.open(fileobj=io.BytesIO(archive_bytes), mode="r:") as tf:
        for member in tf:
            if member.isfile() or member.isdir():
                tf.extract(member, path=str(dest), filter="data")


def test_lab_crosscheck_patches_and_repos(tmp_path: Path) -> None:
    require_lab = os.environ.get("PC_LANE24_REQUIRE_LAB") == "1"
    lab_available = (
        REPOS_ROOT.is_dir()
        and COMMUNITY_REPOS_ROOT.is_dir()
        and PATCHES_VERIFIED_ROOT.is_dir()
    )
    if require_lab:
        assert lab_available, "--require-lab set, but /srv/qubes-lab repositories/patches are unavailable"
    if not lab_available:
        return

    expected_patches = [
        (
            PATCHES_VERIFIED_ROOT / "saturation/s7-windows-tools-pvdrivers/qubes-core-agent-windows.patch",
            "a6f76ddf179c23517a9b7efebfc73d8a2f0c76428343ff307077d7b1ba13fa7b",
            REPOS_ROOT / "qubes-core-agent-windows",
            "02d51a15f681ffc9207e2c02d823126c672c105d",
            True,
        ),
        (
            PATCHES_VERIFIED_ROOT / "core-python/11317a-qubes-core-admin-tag-created-vm-with-r43.patch",
            None,
            REPOS_ROOT / "qubes-core-admin",
            "origin/release4.3",
            False,
        ),
        (
            PATCHES_VERIFIED_ROOT / "core-python/11317b-qubes-core-admin-client-paranoid-restore-r43.patch",
            None,
            REPOS_ROOT / "qubes-core-admin-client",
            "origin/release4.3",
            False,
        ),
        (
            PATCHES_VERIFIED_ROOT / "core-python/11324-qubes-desktop-linux-common-appicons-r43.patch",
            None,
            REPOS_ROOT / "qubes-desktop-linux-common",
            "origin/release4.3",
            False,
        ),
        (
            PATCHES_VERIFIED_ROOT / "expansion/c1-top-community/tasket__wyng-backup.patch",
            "6b77290dafa6688df8f2d310ad12c7764e98fc79c8e02f8e3fef5d888490bf09",
            COMMUNITY_REPOS_ROOT / "tasket__wyng-backup",
            "0af2e76aad23cf6a27505e6818a50ad0fec8129a",
            False,
        ),
        (
            PATCHES_VERIFIED_ROOT / "expansion/c1-top-community/tasket__wyng-util-qubes.patch",
            "a804e65ff062a6a41e2d9c319e3ecf02372d28550e4564341d03ef411fd35fd1",
            COMMUNITY_REPOS_ROOT / "tasket__wyng-util-qubes",
            "885d3e82a296211f38a7d15bfb1dc6869274d6e2",
            False,
        ),
    ]

    for idx, (patch_path, exp_sha, repo_dir, base_ref, use_git_apply_crlf) in enumerate(expected_patches):
        assert patch_path.is_file(), f"Missing verified patch: {patch_path}"
        assert repo_dir.is_dir(), f"Missing lab repository: {repo_dir}"
        pbytes = patch_path.read_bytes()
        if exp_sha is not None:
            assert hashlib.sha256(pbytes).hexdigest() == exp_sha

        scratch_tree = tmp_path / f"tree_{idx}"
        _extract_git_tree(repo_dir, base_ref, scratch_tree)
        if use_git_apply_crlf:
            subprocess.run(["git", "init", "-q"], cwd=str(scratch_tree), check=True)
            subprocess.run(
                ["git", "apply", "--whitespace=nowarn", str(patch_path)],
                cwd=str(scratch_tree),
                check=True,
            )
        else:
            subprocess.run(
                [
                    "patch",
                    "-d",
                    str(scratch_tree),
                    "-p1",
                    "--batch",
                    "--forward",
                    "--dry-run",
                    "-i",
                    str(patch_path),
                ],
                check=True,
                capture_output=True,
                text=True,
            )
