#!/usr/bin/env python3
import os
import subprocess
import unittest

REPOS = "./repos"
WORKDIR = "./w19-2-windows-qwt"


def read_lines(relpath):
    with open(os.path.join(REPOS, relpath), "r", errors="replace") as f:
        return f.readlines()


class TestW19_2_WindowsQWT(unittest.TestCase):
    def test_01_c_invariants_asan_ubsan(self):
        src = os.path.join(WORKDIR, "verify_invariants.c")
        exe = os.path.join(WORKDIR, "verify_invariants")
        comp = subprocess.run(
            ["gcc", "-Wall", "-Wextra", "-Werror", "-O1", "-g",
             "-fsanitize=address,undefined", src, "-o", exe],
            capture_output=True, text=True,
        )
        self.assertEqual(comp.returncode, 0, comp.stderr)
        run = subprocess.run([exe], capture_output=True, text=True)
        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertIn("ALL_C_INVARIANTS_OK", run.stdout)

    def test_02_w19_2_01_log_format_string_and_filecopy_chain(self):
        log_lines = read_lines("qubes-windows-utils/src/log.c")
        self.assertIn("echoToStderr = level <= LOG_LEVEL_WARNING", log_lines[459])
        self.assertIn("fwprintf(stderr, prefixBuffer);", log_lines[524])
        self.assertIn("fwprintf(stderr, g_Buffer);", log_lines[526])
        self.assertIn('fwprintf(stderr, L"%s", g_Buffer);', log_lines[545])
        self.assertIn("g_BufferUtf8[bufferSize - 1]", log_lines[491])

        unpack_lines = read_lines(
            "qubes-core-agent-windows/src/qubes-rpc-services/file-receiver/unpack.c"
        )
        self.assertIn('LogError("link target is not relative', unpack_lines[224])
        self.assertIn("LogError(\"canonical path '%s' is not within incoming dir", unpack_lines[283])

        sender_lines = read_lines(
            "qubes-core-agent-windows/src/qubes-rpc-services/file-sender/file-sender.c"
        )
        self.assertIn("FcReportError(ERROR_ALREADY_EXISTS", sender_lines[116])
        self.assertIn("FcReportError(ERROR_INVALID_DATA", sender_lines[119])
        self.assertIn("FcReportError(ERROR_UNIDENTIFIED_ERROR", sender_lines[122])

        err_lines = read_lines(
            "qubes-core-agent-windows/src/qubes-rpc-services/common/filecopy-error.c"
        )
        self.assertIn('LogError("%s", buffer);', err_lines[93])

        wrap_lines = read_lines(
            "qubes-core-agent-windows/src/qrexec-wrapper/qrexec-wrapper.c"
        )
        self.assertIn("handle_child_output(child, PTYPE_STDERR)", wrap_lines[670])

    def test_03_w19_2_02_xenvbd_unchecked_granter_put(self):
        g_lines = read_lines("qubes-vmm-xen-windows-pvdrivers/xenvbd/src/xenvbd/granter.c")
        body = "".join(g_lines[346:369])
        self.assertIn("VOID\nGranterPut(", body)
        self.assertIn("RevokeForeignAccess", body)
        self.assertIn("ASSERT(NT_SUCCESS(status));", body)

        a_lines = read_lines("qubes-vmm-xen-windows-pvdrivers/xenvbd/src/xenvbd/assert.h")
        self.assertIn("__analysis_assume(_EXP);", a_lines[178])

        r_lines = read_lines("qubes-vmm-xen-windows-pvdrivers/xenvbd/src/xenvbd/ring.c")
        self.assertIn("GranterPut(Granter, Indirect->Grant);", r_lines[282])
        self.assertIn("GranterPut(Granter, Segment->Grant);", r_lines[319])
        self.assertIn("__BlkifRingCompleteSrb(BlkifRing, SrbExt);", r_lines[1206])
        self.assertIn("GranterPut(Granter, BlkifRing->Grants[Index]);", r_lines[2298])
        self.assertIn("__FreePages(BlkifRing->Mdl);", r_lines[2304])

    def test_04_w19_2_03_xenvbd_bounce_cache_subpage_and_req_id(self):
        ad_lines = read_lines("qubes-vmm-xen-windows-pvdrivers/xenvbd/src/xenvbd/adapter.c")
        put_fn = "".join(ad_lines[1133:1148])
        self.assertIn("AdapterPutBounce(", put_fn)
        self.assertNotIn("RtlZeroMemory", put_fn)
        self.assertIn('"vbd_bounce"', ad_lines[1389])

        r_lines = read_lines("qubes-vmm-xen-windows-pvdrivers/xenvbd/src/xenvbd/ring.c")
        prep = "".join(r_lines[646:725])
        self.assertIn("(Offset & (SectorSize - 1)) == 0", prep)
        self.assertIn("if (ReadOnly)", prep)
        self.assertNotIn("RtlZeroMemory(Bounce->BouncePtr", prep)
        self.assertIn("req_indirect->id = (ULONG64)(ULONG_PTR)Request;", r_lines[994])
        self.assertIn("req->id = (ULONG64)(ULONG_PTR)Request;", r_lines[1031])
        self.assertIn("req->id = (ULONG64)(ULONG_PTR)Request;", r_lines[1054])

    def test_05_non_qsb_hardening_anchors(self):
        wrap = read_lines("qubes-core-agent-windows/src/qrexec-wrapper/qrexec-wrapper.c")
        self.assertIn("buffer = malloc(MAX_DATA_CHUNK);", wrap[427])
        self.assertIn('LogInfo("STDERR from vchan: %S", buffer);', wrap[450])

        vchan_c = read_lines("qubes-windows-utils/src/vchan-common.c")
        self.assertIn("while (VchanGetWriteBufferSize(vchan) < size)", vchan_c[99])

        agent = read_lines("qubes-core-agent-windows/src/qrexec-agent/qrexec-agent.c")
        self.assertIn("SubdirExists(path, PRIVATE_VOLUME_ROOT, rpcSubdir)", agent[401])
        self.assertIn('SetEnvironmentVariableW(L"QREXEC_REMOTE_DOMAIN"', agent[909])

        ex = read_lines("qubes-windows-utils/src/exec.c")
        self.assertIn("CreateEnvironmentBlock(&environment, userToken, TRUE)", ex[219])

        cc = read_lines("qubes-core-agent-windows/src/qubes-rpc-services/clipboard-copy/clipboard-copy.c")
        self.assertIn("if (FAILED(ConvertUTF16ToUTF8Static(", cc[99])

        fe = read_lines("qubes-core-agent-windows/src/qubes-rpc-services/common/filecopy-error.c")
        self.assertIn("g_ErrorCallback(TRUE);", fe[103])

        img = read_lines("qubes-core-agent-windows/src/qubes-rpc-services/get-image-rgba/get-image-rgba.c")
        self.assertIn("valueName + strlen(INPUT_PREFIX)", img[95])
        self.assertIn("bm.bmBitsPixel / 8", img[182])
        self.assertIn("fwrite(buffer + offset", img[226])

        gui_vh = read_lines("qubes-gui-agent-windows/gui-agent/vchan-handlers.c")
        self.assertIn("if (!BitSet(remoteKeys, i)", gui_vh[140])

        gui_vc = read_lines("qubes-gui-agent-windows/gui-agent/vchan.c")
        self.assertIn("if (status < 0)", gui_vc[39])
        self.assertIn("if (status < 0)", gui_vc[43])

    def test_06_clean_surfaces_verified(self):
        b64 = read_lines("qubes-vmm-xen-windows-pvdrivers/xenvbd/src/xenvbd/base64.c")
        self.assertIn("if (StringLength % 4 != 0)", b64[130])

        r_lines = read_lines("qubes-vmm-xen-windows-pvdrivers/xenvbd/src/xenvbd/ring.c")
        self.assertIn("if ((ULONG64)(ULONG_PTR)Request != Id)", r_lines[1132])

        vc_init = read_lines("qubes-vmm-xen-windows-pvdrivers/src/libxenvchan/init.c")
        self.assertIn("ctrl->write.order > MAX_RING_SHIFT", vc_init[219])

        inst = read_lines("qubes-installer-qubes-os-windows-tools/src/install-helper/install-helper.c")
        self.assertIn("SE_CREATE_SYMBOLIC_LINK_NAME", inst[68])


if __name__ == "__main__":
    unittest.main(verbosity=2)
