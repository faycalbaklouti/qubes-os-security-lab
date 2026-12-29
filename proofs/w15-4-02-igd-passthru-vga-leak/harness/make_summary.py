#!/usr/bin/env python3
import hashlib
import json
import re
import subprocess

W = "<workdir>"
V = W + "/verification"
LOGS = V + "/logs"
LANE = "review-lane"
P1 = "1019-libxl-only-consider-0000-00-02.0-an-IGD.patch"
P2 = "1021-libxl-revoke-IGD-permissions-on-detach.patch"
P22 = "0022-hw-xen-only-consider-0000-00-02.0-an-IGD.patch"
UP_PATCH = W + "/upstream-xen/0001-RFC-libxl-pci-restrict-IGD-and-revoke-VGA-iomem.patch"

NEW_SCENARIOS = [
    "detect_nonintel_vga_at_igd_bdf", "detect_igd_device_ffff_not_igd",
    "grant_nonintel_vga_at_igd_bdf",
    "detach_virtio_at_igd_bdf_only_bars", "detach_rootport_at_igd_bdf_only_bars",
    "detach_intel_nic_at_igd_bdf_only_bars", "detach_nonintel_vga_at_igd_bdf_only_bars",
    "grant_asls_zero_skips_opregion", "grant_asls_allones_skips_opregion",
    "detach_asls_zero_skips_opregion", "detach_asls_allones_skips_opregion",
    "grant_seek_failure_error_fail",
]
VARIANTS = ["r43-before", "r43-p1", "r43-r1", "r43-after",
            "main-before", "main-p1", "main-r1", "main-after",
            "up-before", "up-r1", "up-after"]


def sh(*cmd, cwd=None):
    return subprocess.check_output(cmd, cwd=cwd, text=True).strip()


def git(repo, *args):
    return sh("git", "-C", repo, *args)


def sha256(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


def commit_info(repo, rev):
    return {
        "commit": git(repo, "rev-parse", rev),
        "tree": git(repo, "rev-parse", rev + "^{tree}"),
        "subject": git(repo, "log", "-1", "--format=%s", rev),
        "author": git(repo, "log", "-1", "--format=%an <%ae>", rev),
        "committer": git(repo, "log", "-1", "--format=%cn <%ce>", rev),
    }


def numstat(repo, a, b):
    ins = dele = 0
    for line in git(repo, "diff", "--numstat", a, b).splitlines():
        i, d, _ = line.split("\t")
        ins += int(i)
        dele += int(d)
    return {"insertions": ins, "deletions": dele, "changed_lines": ins + dele}


def parse_apply(log):
    rows = [l.split() for l in open(log).read().splitlines() if re.match(r"^\d{4} ", l)]
    status = [r[2] for r in rows]
    return {
        "patches_applied": len(rows),
        "fail": sum(1 for s in status if s == "FAIL"),
        "clean_ok": sum(1 for s in status if s == "OK"),
        "with_offset_only": sum(1 for s in status if s.startswith("OFFSET")),
        "with_fuzz": sum(1 for s in status if s.startswith("FUZZ")),
        "new_patches": {r[0]: r[2] for r in rows if r[0] in ("1019", "1021")},
        "fuzz_used": "none (patch --fuzz=0)",
    }


def parse_qemu_apply(log):
    rows = [l.split() for l in open(log).read().splitlines() if re.match(r"^[0-9a-z_-]+.*\.patch (OK|OFFSET|FUZZ|FAIL)", l)]
    return {
        "patches_applied": len(rows),
        "fail": sum(1 for r in rows if r[1] == "FAIL"),
        "patches_needing_fuzz_before_and_after_ours": [r[0] for r in rows if r[1].startswith("FUZZ")],
        "0022": next((r[1] for r in rows if r[0].startswith("0022")), None),
    }


def results(path):
    return re.findall(r"^RESULT (\S+)\s+(PASS|FAIL)", open(path).read(), re.M)


def parse_harness(path):
    text = open(path).read()
    res = results(path)
    summary = re.search(r"^SUMMARY failures=(\d+)", text, re.M)
    return {
        "pass": sum(1 for _, s in res if s == "PASS"),
        "fail": sum(1 for _, s in res if s == "FAIL"),
        "failing": [n for n, s in res if s == "FAIL"],
        "summary_line": summary.group(0) if summary else "no SUMMARY line (the run ended early)",
        "sanitizer_reports": len(re.findall(r"AddressSanitizer|runtime error|LeakSanitizer", text)),
        "msan_reports": len(re.findall(r"WARNING: MemorySanitizer", text)),
    }


def rpm_count(log):
    return len(set(re.findall(r"SOURCES/(\d{4}-[^ ]+\.patch)", open(log).read())))


def rpm_bad_hunks(log):
    return len(re.findall(r"FAILED|reject|with fuzz", open(log).read(), re.I))


def build_clean(log):
    t = open(log).read()
    return {"warnings_or_errors": len(re.findall(r" warning:| error:", t)),
            "compile_lines_with_Werror": t.count("-Werror")}


def load_env(path):
    out = {}
    for line in open(path).read().splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            out[k] = v
    return out


def style_sections():
    sections = {}
    cur = None
    for line in open(LOGS + "/style-checks.log").read().splitlines():
        if line.startswith("### "):
            cur = line[4:]
            sections[cur] = {"result": None, "warnings": [], "failures": [], "tree": None, "size": None}
        elif cur:
            if line.startswith("result:"):
                sections[cur]["result"] = line[len("result: "):]
            elif line.startswith("WARN"):
                sections[cur]["warnings"].append(line)
            elif line.startswith("FAIL"):
                sections[cur]["failures"].append(line)
            elif line.startswith("INFO tree:"):
                sections[cur]["tree"] = line.split()[2]
            elif line.startswith("INFO size:"):
                sections[cur]["size"] = line[len("INFO size: "):]
    return sections


def lane_models():
    return {
        "writer": "ai-gateway-anthropic/claude-sonnet-5-5 wrote every code change, commit message, note, script and this file. The lane was dispatched as ai-gateway-anthropic/claude-sonnet-5-6, which only read the two review files in its first turn; the retry engine then moved it through anthropic/claude-sonnet-5-6 to ai-gateway-anthropic/claude-sonnet-5-5 before the first edit (lane record: /srv/lanes/review-lane/out.jsonl)",
        "reviewer_of_r1": "ai-gateway/gemini/gemini-4-neon (review-lane, verdict CHANGES_NEEDED on the first revision)",
        "cross_family_reviewer_of_r2": "none yet: a review by another model family is still required before submission",
    }


def main():
    r43 = load_env(W + "/work/commits-r43.env")
    mn = load_env(W + "/work/commits-main.env")
    up_repo = W + "/work/xen-staging"
    up_text = open(UP_PATCH).read()

    r1_up = commit_info(up_repo, "r1-fix-w15-4-02-staging")
    first_rev = {
        "upstream_xen_rfc": {"commit": r1_up["commit"], "tree": r1_up["tree"],
                             "diffstat": numstat(up_repo, "r1-fix-w15-4-02-staging~1", "r1-fix-w15-4-02-staging")},
        "qubes_vmm_xen_stack": {
            "release4.3": {"1019": git(W + "/work/xen-4.19-tree", "rev-parse", "r1-fix-w15-4-02-r43-1019"),
                           "1021": git(W + "/work/xen-4.19-tree", "rev-parse", "r1-fix-w15-4-02-r43-1021"),
                           "repo_commit": git(W + "/work/qubes-vmm-xen", "rev-parse", "r1-fix-w15-4-02-release4.3"),
                           "stack_diffstat": numstat(W + "/work/xen-4.19-tree", "stack-r43-below-1019", "r1-fix-w15-4-02-r43-1021")},
            "main": {"1019": git(W + "/work/xen-4.22-tree", "rev-parse", "r1-fix-w15-4-02-main-1019"),
                     "1021": git(W + "/work/xen-4.22-tree", "rev-parse", "r1-fix-w15-4-02-main-1021"),
                     "repo_commit": git(W + "/work/qubes-vmm-xen", "rev-parse", "r1-fix-w15-4-02-main"),
                     "stack_diffstat": numstat(W + "/work/xen-4.22-tree", "stack-main-below-1019", "r1-fix-w15-4-02-main-1021")},
        },
        "qubes_vmm_xen_stubdom_linux": {
            "release4.3": git(W + "/work/stubdom-r43", "rev-parse", "r1-fix-w15-4-02-release4.3"),
            "main": git(W + "/work/qubes-vmm-xen-stubdom-linux", "rev-parse", "r1-fix-w15-4-02-main"),
        },
        "patch_sha256": {
            "upstream": "7cdb4fd76edce63e84342eebaf74241da05809d238eb850c00fca60a0759f6f1",
            "1019_main": "77c88662744dbe8f1d519dfce711260a7fac7f55c7659a6b4561d69225a4b8d8",
            "1021_main": "1750c0d81fd4533fd396ee3be1b85cf863c6c7bb1efbff0f4783686581baab4c",
            "1019_release4.3": "758d0c2b67ecb56594804c86d9b867d39880c5ffdbffe03785b1edd4b9a6a045",
            "1021_release4.3": "616632634f65f5e606ab0ca4228a85528d6d9e5eaf91b97992879089108fed47",
            "0022": "9bf4b0c4e145657363da084d08f3612c51e35fabfbfc9ef80589607dc3e1ca43",
        },
    }

    upstream = {
        "repo": "https://xenbits.xen.org/git-http/xen.git",
        "branch_tip_when_written": {
            "staging": "3f7532382465341db50c4055f23b0012cf10ed5f",
            "stable-4.19": "f671f965a5177551a0e9de482346ac0d71e114c5",
            "RELEASE-4.19.6 (commit)": "54ee7c511ae7f5cac195cce271564a1a339ae99a",
        },
        "local_commit_on_staging": commit_info(up_repo, "HEAD"),
        "base_of_local_commit": git(up_repo, "rev-parse", "HEAD~1"),
        "patch": UP_PATCH,
        "patch_sha256": sha256(UP_PATCH),
        "diffstat": numstat(up_repo, "HEAD~1", "HEAD"),
        "signed_off_by_or_coauthor_trailers": len(re.findall(r"^(Signed-off-by|Co-authored-by):", up_text, re.M)),
        "format": "[RFC PATCH]; note below the --- line asks a maintainer to take it over; two Fixes: tags (detection: 5e6e39a1d66b, VGA grant: abfb006f1ff4)",
        "apply_checks": json.load(open(V + "/upstream-apply-checks.json")),
        "build_with_Werror": {
            "staging_libxl_pci_o_at_final_commit": build_clean(LOGS + "/staging-libxl_pci.o.log"),
            "staging_tools_libs_incremental": build_clean(LOGS + "/staging-make-libs.log"),
            "stable_4_19_tools_libs_with_patch": build_clean(LOGS + "/stable419-make-libs.log"),
            "stable_4_19_patch_apply": open(LOGS + "/stable419-patch-apply.log").read().strip().splitlines()[-1],
            "stable_4_19_base": open(LOGS + "/stable419-base.txt").read().strip(),
            "compiler": sh("gcc", "--version").splitlines()[0],
        },
        "scope": "libxl_pci.c only: pci_devs_have_igd() (the old libxl__is_igd_vga_passthru() loop, now also requiring 0000:00:02.0) with pci_is_igd() as its one-device form; libxl__is_igd_vga_passthru() and libxl__grant_vga_iomem_permission() use it; pci_remove_detached() revokes iomem 0xa0..0xbf for the IGD only (runs for the domain and again for its stubdomain)",
        "why_the_loop_body_is_untouched": "stable-4.19 and RELEASE-4.19.6 still test 'class == 0x030000' where staging tests 'class == 0x030000 || class == 0x038000'. Moving that line into a one-device helper made the patch fail to apply on stable-4.19, so the loop keeps its text and only gains the address test; the added and removed lines are identical on all three bases",
    }

    qx = {}
    for br, repo, stack_tree, stack_base, stack_p1, stack_p2, out, base_sha, apply_log, rpm_log, libs_log, xen_ver, r1ref in (
        ("release4.3", W + "/work/qubes-vmm-xen-r43", W + "/work/xen-4.19-tree", "stack-r43-below-1019", r43["R43_P1"], r43["R43_P2"],
         W + "/qubes-vmm-xen/release4.3", "bc267922e79e60d5e75827c02862807404a43011",
         "apply-after-r43.log", "rpmbp-r43.log", "xen-4.19-tree-libs.log", "RELEASE-4.19.6", "r1-fix-w15-4-02-release4.3"),
        ("main", W + "/work/qubes-vmm-xen", W + "/work/xen-4.22-tree", "stack-main-below-1019", mn["MAIN_P1"], mn["MAIN_P2"],
         W + "/qubes-vmm-xen/main", "2b5ce0da24613a60fce335a47cbf0f646e306769",
         "apply-after-main.log", "rpmbp-main.log", "xen-4.22-tree-libs.log", "RELEASE-4.22.1", "r1-fix-w15-4-02-main"),
    ):
        p1 = out + "/stack-patches/" + P1
        p2 = out + "/stack-patches/" + P2
        qx[br] = {
            "repo": "https://github.com/QubesOS/qubes-vmm-xen.git",
            "base_sha": base_sha,
            "local_branch": git(repo, "rev-parse", "--abbrev-ref", "HEAD"),
            "xen_source": xen_ver,
            "commits": [commit_info(repo, "HEAD~1"), commit_info(repo, "HEAD")],
            "repo_changes": "adds 1019 and 1021 plus one Patch line each in xen.spec.in; no version, rel, Epoch or changelog edit; no existing patch file modified",
            "why_new_patches_and_numbers": "stack history adds functional fixes as new patches and edits existing ones only for rebase or context; 1020 is the VM-only file (Arch PKGBUILD) not listed in xen.spec.in, so 1019 and 1021 avoid two files with one number",
            "stack_patches": [
                {"path": p1, "sha256": sha256(p1), "xen_tree_commit": git(stack_tree, "rev-parse", stack_p1),
                 "xen_tree_tree": git(stack_tree, "rev-parse", stack_p1 + "^{tree}"),
                 "diffstat": numstat(stack_tree, stack_base, stack_p1)},
                {"path": p2, "sha256": sha256(p2), "xen_tree_commit": git(stack_tree, "rev-parse", stack_p2),
                 "xen_tree_tree": git(stack_tree, "rev-parse", stack_p2 + "^{tree}"),
                 "diffstat": numstat(stack_tree, stack_p1, stack_p2)},
            ],
            "stack_diffstat_1019_plus_1021": numstat(stack_tree, stack_base, stack_p2),
            "stack_diffstat_first_revision": first_rev["qubes_vmm_xen_stack"][br]["stack_diffstat"],
            "strict_git_apply_check_whitespace_error": {
                "1019_on_stack_below_1019": "ok", "1021_on_stack_plus_1019": "ok",
                "log": LOGS + "/strict-checks.log"},
            "full_spec_stack_apply_baseline": parse_apply(LOGS + "/" + apply_log.replace("after", "before")),
            "full_spec_stack_apply_with_1019_1021": parse_apply(LOGS + "/" + apply_log),
            "rpmbuild_bp_autosetup": {
                "exit": 0, "patch_command": "patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f",
                "patches_processed": rpm_count(LOGS + "/" + rpm_log),
                "failed_or_fuzzed_hunks_in_log": rpm_bad_hunks(LOGS + "/" + rpm_log),
                "libxl_pci_c_identical_to_compiled_dev_tree": True,
                "source_tarball": "xen-" + xen_ver.replace("RELEASE-", "") + ".tar.gz from downloads.xenproject.org",
            },
            "compile_Werror": {
                "libxl_pci_o_at_1019_alone": build_clean(LOGS + "/" + libs_log.replace("-libs.log", "-p1-pci.o.log")),
                "libxl_pci_o_at_final_commit": build_clean(LOGS + "/" + libs_log.replace("-libs.log", "-final-pci.o.log")),
                "tools_libs_incremental_at_final_commit": build_clean(LOGS + "/" + libs_log),
            },
            "bundle": out + "/qubes-vmm-xen-fix-w15-4-02-" + br + ".bundle",
            "format_patch_of_repo_commits": out + "/repo-commits",
            "first_revision_repo_commit": git(repo, "rev-parse", r1ref),
        }

    sd = {}
    for br, repo, out, base_sha, apply_log, quilt_log, qver, r1ref in (
        ("release4.3", W + "/work/stubdom-r43", W + "/qubes-stubdom-linux/release4.3",
         "45b6b8687b080947b2643910c5897ad3d95ddc50", "qemu-after-r43.log", "quilt-release4.3-qemu9.0.2.log", "9.0.2", "r1-fix-w15-4-02-release4.3"),
        ("main", W + "/work/qubes-vmm-xen-stubdom-linux", W + "/qubes-stubdom-linux/main",
         "33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8", "qemu-after-main.log", "quilt-main-qemu11.1.3.log", "11.1.3", "r1-fix-w15-4-02-main"),
    ):
        quilt_exit = [l for l in open(LOGS + "/quilt-exit.txt").read().splitlines() if l.startswith(quilt_log.replace("quilt-", "").replace(".log", ""))][0]
        block = [l for l in open(LOGS + "/" + quilt_log).read().split("Applying patch ") if l.startswith(".patches/0022-")][0]
        sd[br] = {
            "repo": "https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux.git",
            "base_sha": base_sha,
            "local_branch": git(repo, "rev-parse", "--abbrev-ref", "HEAD"),
            "qemu_version": qver,
            "commit": commit_info(repo, "HEAD"),
            "series_change": "0022 inserted after 0021 in qemu/patches/series; no existing patch modified",
            "patch": W + "/qubes-stubdom-linux/" + P22,
            "patch_sha256": sha256(W + "/qubes-stubdom-linux/" + P22),
            "series_apply_zero_fuzz_for_0022": parse_qemu_apply(LOGS + "/" + apply_log),
            "real_quilt_push_a_exit": int(re.search(r"exit=(\d+)", quilt_exit).group(1)),
            "real_quilt_push_a_applied": int(re.search(r"applied=(\d+)", quilt_exit).group(1)),
            "quilt_0022_block_has_offset_or_fuzz": bool(re.search(r"offset|fuzz|FAILED", block)),
            "quilt_log": LOGS + "/" + quilt_log,
            "bundle": out + "/qubes-vmm-xen-stubdom-linux-fix-w15-4-02-" + br + ".bundle",
            "format_patch_of_repo_commit": out,
            "first_revision_commit": git(repo, "rev-parse", r1ref),
        }

    harness = {"asan_ubsan": {}, "msan": {}}
    for n in VARIANTS:
        harness["asan_ubsan"][n] = parse_harness(LOGS + "/" + n + "-asan.run.log")
        harness["msan"][n] = parse_harness(LOGS + "/" + n + "-msan.run.log")
    matrix = {}
    for s in NEW_SCENARIOS:
        matrix[s] = {}
        for n in VARIANTS:
            status = dict(results(LOGS + "/" + n + "-asan.run.log")).get(s)
            if status:
                matrix[s][n] = status
    variants_resolved = {}
    for line in open(LOGS + "/variants.asan.txt").read().splitlines():
        name, sha = line.split()
        variants_resolved[name] = sha
    qh = {}
    for n in ("qemu9.0.2-before", "qemu9.0.2-after", "qemu11.1.3-before", "qemu11.1.3-after"):
        qh[n] = parse_harness(LOGS + "/q-" + n + ".run.log")
    styles = style_sections()

    summary = {
        "lane": LANE,
        "revises_lane": "review-lane",
        "finding": "this-finding",
        "tag": "[sec:low]",
        "revision": "r2",
        "date_utc": sh("date", "-u", "+%Y-%m-%dT%H:%MZ"),
        "pushed_or_posted_anything": False,
        "models": lane_models(),
        "guide_read": [
            "guide read: qubes-vmm-xen 2026-12-29T04:26:58Z (before the first edit at 04:28:20Z)",
            "guide read: qubes-vmm-xen-stubdom-linux 2026-12-29T04:26:58Z (before the first edit at 04:28:20Z)",
            "qubes-code-quality SKILL.md read 2026-12-29T04:27:34Z",
        ],
        "review_answered": {
            "review_lane": "review-lane",
            "review_files": [W + "/code-review.json", W + "/code-review.md"],
            "verdict_on_first_revision": "CHANGES_NEEDED",
            "first_revision": first_rev,
            "findings": [
                {"id": "B1", "where": "upstream RFC, pci_remove_detached() and libxl__grant_vga_iomem_permission()",
                 "fix": "one test for the IGD (address 0000:00:02.0, Intel vendor, device != 0xffff, display class 0x030000 or 0x038000) in pci_devs_have_igd(), shared by libxl__is_igd_vga_passthru() (whole config) and pci_is_igd() (one device); pci_is_igd() now gates both the VGA grant and the detach revoke",
                 "triage": "(b) new code, the failure was reproduced",
                 "evidence": "up-r1 fails " + ", ".join(harness["asan_ubsan"]["up-r1"]["failing"]) + "; up-after passes all " + str(harness["asan_ubsan"]["up-after"]["pass"]) + " scenarios under ASan, UBSan and MSan"},
                {"id": "B2", "where": "qubes-vmm-xen 1021 on main and release4.3, pci_remove_detached()",
                 "fix": "libxl__revoke_igd_permissions() runs only when pci_is_igd(gc, pci); a device that is not the IGD gets its BARs revoked and nothing else, and its config space is never opened",
                 "triage": "(b) new code, the failure was reproduced",
                 "evidence": "r43-r1 and main-r1 fail detach_virtio_at_igd_bdf_only_bars (vendor 0x1af4, class 0x010000, 0x12345000 at offset 0xfc: r1 revoked mfn 0x12345), detach_rootport_at_igd_bdf_only_bars (0x1b36 PCIe root port, r1 revoked mfn 0x0), detach_intel_nic_at_igd_bdf_only_bars and detach_nonintel_vga_at_igd_bdf_only_bars; r43-after and main-after pass; the check also asserts config_opens == 0 (offset 0xfc is never read) and zero error logs"},
                {"id": "B3", "where": "qubes-vmm-xen 1021, OpRegion helper",
                 "fix": "libxl__igd_opregion_mfn() returns the page frame itself (asls >> XC_PAGE_SHIFT once), gives 0 for ASLS 0 and for all ones so grant and revoke skip the OpRegion without an error, and returns ERROR_FAIL when fseek() fails",
                 "triage": "(b) new code, the failure was reproduced",
                 "evidence": "r1 fails grant_asls_zero_skips_opregion (granted mfn 0x0 n=0x3), grant_asls_allones_skips_opregion (granted mfn 0xfffff n=0x3), detach_asls_zero_skips_opregion, detach_asls_allones_skips_opregion and grant_seek_failure_error_fail (returned -1, not ERROR_FAIL); after passes all of them with no iomem call of three pages and zero error logs"},
                {"id": "shape", "where": "qubes-vmm-xen 1021 style notes",
                 "fix": "the 86-column signature is wrapped and, with the other rewritten functions, uses the function brace on its own line; '// vga ram + vbios' is '/* VGA RAM, no VBIOS */'; every added line is at most 75 columns; the three same-stmt warnings are gone because the shift happens once",
                 "triage": "(a) fixed in the owner",
                 "evidence": "style_check --kind shape on the applied trees: size is the only warning left (see text_checks)"},
                {"id": "M1", "where": "VBIOS mapping of 1017",
                 "fix": "the comment on libxl__revoke_igd_permissions() now says the VBIOS mapping is not undone because Xen ignores it for the PV stubdomain libxl starts; verified in the trees: libxl_dm.c sets c_info.type = LIBXL_DOMAIN_TYPE_PV for the stubdomain (line 2067 of the patched 4.22.1 tree, line 2311 of the patched 4.19.6 tree) and XEN_DOMCTL_memory_mapping returns before mapping when !paging_mode_translate(d) (xen/common/domctl.c, line 442 and line 434 of the same trees)",
                 "triage": "(a) fixed in the owner"},
                {"id": "M2", "where": "scope of revoking permissions",
                 "fix": "the 1021 message says this only removes the permission to map and that QEMU still removes the existing mappings when it deletes the device. Checked: XEN_DOMCTL_iomem_permission only calls iomem_permit_access() or iomem_deny_access() (xen/common/domctl.c), so a revoke unmaps nothing; xen_pt_unregister_vga_regions() (called from xen_pt.c, 9.0.2 line 756, 11.1.3 line 757) removes the VGA port and memory mappings and the OpRegion mapping with DPCI_REMOVE_MAPPING. Not exercised: a forced detach of a stubdomain that never deletes the device, where nothing else removes the mappings (the review's M2 note says they stay until the domain is destroyed)",
                 "triage": "(a) fixed in the owner"},
                {"id": "0022", "where": "qubes-vmm-xen-stubdom-linux 0022",
                 "fix": "is_igd_vga_passthrough() also requires dev->vendor_id == PCI_VENDOR_ID_INTEL, as xen_igd_clear_slot() does; the macro is in scope in both QEMU versions through xen_igd.h -> xen-host-pci-device.h -> hw/pci/pci.h -> hw/pci/pci_ids.h",
                 "triage": "(a) fixed in the owner",
                 "evidence": "quilt push -a exit 0 on QEMU 9.0.2 and 11.1.3 with no offset or fuzz for 0022; header harness: before 4/10 and after 10/10 on both versions"},
                {"id": "harness", "where": "verification/harness/qemu_build_run.sh",
                 "fix": "the stub header with XenHostPCIDevice, the PCI class macros and PCI_VENDOR_ID_INTEL is generated from the tree quilt produced with the whole series, so 9.0.2 now has the local_* fields from 0002",
                 "triage": "(a) fixed in the owner"},
            ],
        },
        "owner_note": {
            "owner": "tools/libs/light/libxl_pci.c: the identity of the IGD belongs to one function, pci_devs_have_igd(); the OpRegion address belongs to libxl__igd_opregion_mfn(); the ranges that 1017 grants belong to the file-scope constants that grant and revoke share",
            "existing_helpers_reused": "sysfs_dev_get_vendor(), sysfs_dev_get_device(), sysfs_dev_get_class(), libxl__is_igd_vga_passthru(), libxl_get_stubdom_id(), the 1017 helpers; QEMU: PCI_VENDOR_ID_INTEL",
            "siblings": "libxl__detect_gfx_passthru_kind() and the QEMU callers xen_igd_clear_slot(), xen_pt_realize() and xen_pt_config_init() already test the address or the vendor",
            "places_changed": "libxl_pci.c (upstream RFC; 1019 and 1021 on both Qubes stacks), qemu/patches/0022 and its series line, xen.spec.in Patch lines",
        },
        "upstream_xen": upstream,
        "qubes_vmm_xen": qx,
        "qubes_vmm_xen_stubdom_linux": sd,
        "verification": {
            "tier": "source-bound pre/post sanitizer unit test: the real changed functions extracted from the committed libxl_pci.c, compiled against the real libxl_internal.h, with only libxc, stubdomain lookup, logging, allocation, fopen() accounting and sysfs mocked; plus compile with -Werror, apply checks, RPM %prep and quilt. Not a live Xen or hardware test.",
            "live_xen_or_hardware_verification": "not done; the triage requires it before filing on qubes-issues",
            "variants_resolved_commits": variants_resolved,
            "libxl_harness": harness,
            "libxl_harness_new_scenarios": {
                "scenarios": NEW_SCENARIOS,
                "status_asan_ubsan_by_variant": matrix,
                "guards_that_pass_on_every_variant": "detect_nonintel_vga_at_igd_bdf and detect_igd_device_ffff_not_igd: detection already rejected both devices before this round, they protect the test that moved into pci_devs_have_igd(); the four detach_*_at_igd_bdf_only_bars scenarios also pass on before and p1 only because those variants have no revoke at all",
                "how_they_prove_the_review_points": "detach of a device that is not the IGD sits at 0000:00:02.0 (virtio 0x1af4, QEMU PCIe root port 0x1b36, an Intel NIC, a VGA device of another vendor): after the patch only its BARs are revoked, no VGA memory, VGA port, or three-page OpRegion call is made, the config file is never opened (fopen wrapper counts it, so offset 0xfc is never read) and no error is logged; an IGD with ASLS 0 or all ones is granted and revoked without any three-page iomem call (so never mfn 0..2 or 0xfffff..0x100001) and without an error; a failing fseek() gives ERROR_FAIL",
            },
            "libxl_harness_notes": {
                "scenarios": "detection of an Arc-like GPU at 0000:03:00.0 (VGA and Display class), IGD VF at 0000:00:02.1, a device at 0001:00:02.0, other devices at 0000:00:02.0; automatic gfx_passthru kind; grants for each; short and unreadable OpRegion config; hot-detach of the IGD with and without a stubdomain, of the Arc, and failed or forced detach; never a revoke from dom0",
                "legitimate_igd_unchanged": "eight recorded legitimate scenarios per Qubes stack compare identical before and after (45 libxc calls); upstream seven scenarios (15 calls); " + " | ".join(open(LOGS + "/compare-legit.log").read().strip().splitlines()),
                "variants": "before = stack below 1019 (upstream staging base for up-), p1 = 1019 only, r1 = the first revision the review answered, after = this revision",
                "msan_note": "MemorySanitizer aborts at the first use of the uninitialized OpRegion address in the before and p1 variants (one report, no SUMMARY line); r1 and after finish with 0 reports",
                "up_before_vf_difference": "upstream has no VF skip, so detect_igd_vf_not_igd also flips from FAIL to PASS there",
            },
            "qemu_header_harness": qh,
            "qemu_header_harness_notes": "real is_igd_vga_passthru() from the tree quilt push -a produced (after) and the same header with 0022 reverted (before), compiled against that tree's real XenHostPCIDevice (with the local_* fields from 0002), PCI class macros and PCI_VENDOR_ID_INTEL. The full QEMU object build was not run.",
            "qemu_sources": {
                "qemu-9.0.2.tar.xz": "a8c3f596aece96da3b00cafb74baafa0d14515eafb8ed1ee3f7f5c2d0ebf02b6",
                "qemu-11.1.3.tar.xz": "5a8289c7940dc77d3873c81a6c29ba3afe1446fc9d36e77fa1658cdbecb84b22",
                "signature": "gpgv Good signature from Michael Roth with the pubkeys of keys/qemu in the stubdom repository",
            },
            "not_run": [
                "qubes-builderv2 package build and install on Qubes OS 4.3 (./qb -c vmm-xen ...), openQA GPU passthrough tests",
                "any run on a machine with an IGD or a discrete Intel GPU",
                "full QEMU build of the xen_pt objects",
            ],
        },
        "text_checks": {
            "commit_messages": {k: v for k, v in styles.items() if k.startswith("commit-msg")},
            "shape": {k: v for k, v in styles.items() if k.startswith("shape")},
            "notes": "the upstream Xen message trips only Qubes-specific rules (60-character subject, 'Fixes ' without a colon) that Xen's own format (docs/process/sending-patches.pandoc) contradicts. The only warning on the applied trees is size (C3.1); the three same-stmt warnings of the first revision are gone",
            "whitespace": "git diff --check clean on the applied C changes and on the spec lines",
            "added_line_width": "every added line of the C changes is at most 75 columns, the libxl limit",
        },
        "size_reasons": {
            "upstream_rfc": "48 changed lines (42 added, 6 removed; first revision 29): the full identity test (vendor and class, not only the address) has to guard detach and grant, so the old loop gains the address test and one-device and whole-config entry points; the loop body itself is unchanged",
            "1019": "59 changed lines (27 added, 32 removed; first revision 45): the loop of libxl__is_igd_vga_passthru() takes an array so that 1021 can ask the same question about one device, and the vga/igd search loop of libxl__grant_vga_iomem_permission() (23 lines removed, 5 added) is replaced by one call",
            "1021": "120 changed lines (99 added, 21 removed; first revision 88): the revoke must undo exactly the grants made by 1017 (VGA memory, two port ranges, OpRegion), the OpRegion address is read by grant and revoke through one helper that now also skips 0 and all ones and returns the page frame, and the shared ranges are hoisted instead of being copied; the growth over the first revision answers B2 and B3, each reproduced by a failing harness scenario",
        },
        "shortstat_before_after_this_round": {
            "upstream_rfc": {"first_revision": first_rev["upstream_xen_rfc"]["diffstat"], "this_revision": upstream["diffstat"]},
            "stack_1019_plus_1021": {"first_revision": {"release4.3": first_rev["qubes_vmm_xen_stack"]["release4.3"]["stack_diffstat"],
                                                       "main": first_rev["qubes_vmm_xen_stack"]["main"]["stack_diffstat"]},
                                     "this_revision": {"release4.3": qx["release4.3"]["stack_diffstat_1019_plus_1021"],
                                                       "main": qx["main"]["stack_diffstat_1019_plus_1021"]}},
        },
        "duplication_counts": {
            "igd identity test, places that decide what the IGD is (C3.7)": "upstream: 2 on base (libxl__is_igd_vga_passthru() vendor and class, libxl__grant_vga_iomem_permission() class only), 1 on head (pci_devs_have_igd()); Qubes stack: 2 on base (the same two, the second without segment or vendor), 1 on head",
            "igd_host_opregion >> XC_PAGE_SHIFT": "2 places on base (1017), 3 in the first revision, 1 on head",
            "0x8086": "1 place on base, 1 on head",
            "0x038000": "2 places on base (Qubes stack), 1 on head",
        },
        "deviations_from_instructions": [
            "pci_is_igd() takes a non-const libxl_device_pci * (the review's own B2 text writes it that way): sysfs_dev_get_vendor(), sysfs_dev_get_device() and sysfs_dev_get_class() take a non-const pointer, so a const parameter would need three unrelated signatures changed, which is beyond the bug",
            "pci_is_igd() is a one-line wrapper of pci_devs_have_igd(gc, pci, 1): keeping the loop body unchanged is what lets the upstream RFC apply to stable-4.19 and RELEASE-4.19.6, whose class test differs from staging; the first attempt, a one-device helper that took the class line with it, did not apply there (hunk 2 failed with --fuzz=0). In the Qubes stacks the wrapper lives in 1021, next to its only caller, so that 1019 builds alone without an unused static function",
            "libxl__igd_opregion_mfn() returns the page frame through its mfn_r argument (libxl's naming for a returned value) and a libxl error code as its value: returning only the frame would make a failed read and 'no OpRegion' both 0, and the grant must still fail when the register cannot be read",
            "libxl__is_igd_vga_passthru() calls pci_devs_have_igd() (the loop that pci_is_igd() wraps) instead of calling pci_is_igd() once per device, for the same reason; in the Qubes stacks libxl__grant_vga_iomem_permission() asks libxl__is_igd_vga_passthru() as 1019 already did",
            "the ASLS == 0 case is skipped, not an error: libxl__igd_opregion_mfn() gives page frame 0 and grant and revoke return without touching the OpRegion, so libxl still returns success for a host whose firmware left the OpRegion out and the domain still starts. What QEMU does when the guest maps an OpRegion that has no address was not tested",
        ],
        "pending_before_submission": [
            "cross-family review of each patch (shape review on the exact tree) and the Qubes submission council; the shape-check tree hashes of this revision are recorded in text_checks.shape",
            "live Xen/Qubes verification required by the triage gate (grants, g2m_ioport and p2m_mmio_direct mappings, retention after qvm-pci detach)",
            "issue trailer: no QubesOS/qubes-issues number exists yet; qubes-issues#10609 and #10613 (Arc A380 passthrough) may be related but this is untested",
            "Xen: possible security issue per Xen's AGENTS.md section 5; send to security@xenproject.org before any public list, the human sends it",
            "QEMU upstream: not sent, QEMU's AI policy excludes AI-written contributions; the same gap exists in upstream QEMU's xen_igd.h",
        ],
        "followups_not_done": [
            "the VGA iomem error message in 1017's libxl__grant_legacy_vga_permissions() adds a page frame number to a byte size, so the printed range is wrong; log-only, left alone",
            "upstream libxl__grant_vga_iomem_permission() still checks class 0x030000 only while detection also accepts 0x038000, and stable-4.19 detection accepts 0x030000 only; the RFC changes neither",
            "QEMU xen_pt_realize() refuses any device at host 0000:00:02.0 unless igd-passthru is on and the device is a display device (hw/xen/xen_pt.c, 'Need to enable igd-passthru'); that is older than 0022 and left alone",
        ],
        "tools": {
            "git": sh("git", "--version"), "patch": sh("patch", "--version").splitlines()[0],
            "quilt": sh("quilt", "--version"), "rpmbuild": sh("rpmbuild", "--version"),
            "gcc": sh("gcc", "--version").splitlines()[0], "clang": sh("clang", "--version").splitlines()[0],
            "python": sh("python3", "--version"),
        },
        "paths": {
            "upstream_patch": UP_PATCH,
            "qubes_vmm_xen": W + "/qubes-vmm-xen",
            "qubes_stubdom_linux": W + "/qubes-stubdom-linux",
            "verification": V,
            "rerun": "verification/harness/build_run.sh asan|msan needs the kept trees work/xen-4.19-tree, work/xen-4.22-tree and work/xen-staging and the r1-* branches of the Xen clone work/xen (paths are absolute to this lane workspace). The QEMU trees and the Xen release tarballs are removed to save disk: tools/fetch_qemu.sh, tools/quilt_checks.sh and harness/qemu_build_run.sh rebuild the QEMU side, tools/spec_checks.sh the RPM side (it needs xen-4.19.6.tar.gz and xen-4.22.1.tar.gz from downloads.xenproject.org in work/rpm)",
        },
    }
    out = W + "/summary.json"
    with open(out, "w") as f:
        json.dump(summary, f, indent=2)
        f.write("\n")
    print("wrote", out)


main()
