#!/usr/bin/env python3
"""Builds hid.pyx of qubes-python-hid with Cython and gcc under AddressSanitizer
and UBSan, links it with hidapi_mock.c (and the repository's own hidapi.h),
and runs each case in a child Python with the sanitizer library preloaded.
A sanitizer report, a crash or a wrong result in a child fails its test.

REPO_DIR  checkout of qubes-python-hid
"""
import ctypes
import os
import shutil
import subprocess
import sys
import tempfile
import textwrap
import unittest

REPO = os.environ["REPO_DIR"]
HERE = os.path.dirname(os.path.abspath(__file__))


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


class Hid(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.work = tempfile.mkdtemp(prefix="hid")
        for name in ("hid.pyx", "chid.pxd"):
            shutil.copy(os.path.join(REPO, name), cls.work)
        r = run(["cython", "-3", "hid.pyx", "-o", "hid.c"], cwd=cls.work)
        assert r.returncode == 0, r.stderr
        includes = run(["python3-config", "--includes"]).stdout.split()
        r = run(["gcc", "-g", "-O1", "-Wall", "-Wextra", "-Wno-unused-function",
                 "-Wno-unused-variable", "-Wno-unused-parameter",
                 "-fsanitize=address,undefined", "-fno-omit-frame-pointer",
                 "-shared", "-fPIC"] + includes +
                ["-I" + os.path.join(REPO, "hidapi", "hidapi"), "hid.c",
                 os.path.join(HERE, "hidapi_mock.c"), "-o", "hid.so"],
                cwd=cls.work)
        assert r.returncode == 0, r.stderr
        libasan = run(["gcc", "-print-file-name=libasan.so"]).stdout.strip()
        cls.env = dict(os.environ, LD_PRELOAD=libasan,
                       PYTHONPATH=cls.work,
                       ASAN_OPTIONS="detect_leaks=0:allocator_may_return_null=1:"
                                    "abort_on_error=0",
                       UBSAN_OPTIONS="halt_on_error=1:print_stacktrace=1")

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.work, ignore_errors=True)

    def case(self, body, expected="OK"):
        code = ("import ctypes, hid\n"
                "d = hid.device()\n"
                "d.open(1, 1)\n" + textwrap.dedent(body) + "\nprint('OK')\n")
        r = run([sys.executable, "-c", code], env=self.env, cwd=self.work,
                timeout=120)
        out = (r.stdout + r.stderr).strip()
        summary = [line for line in out.splitlines()
                   if "ERROR: AddressSanitizer" in line or "runtime error" in line
                   or line.startswith("SUMMARY") or "Error" in line]
        self.assertTrue(r.returncode == 0 and r.stdout.strip().endswith(expected),
                        "exit %d: %s" % (r.returncode, " | ".join(summary[:3]) or out[-300:]))

    def test_read_and_report_sizes_keep_working(self):
        self.case("""
            assert d.read(0) == []
            assert d.read(16) == [0xaa] * 16
            assert d.read(20) == [0xaa] * 20
            assert d.read(100, 50) == [0xaa] * 64
            assert d.get_feature_report(7, 20) == [0xbb] * 20
            assert d.get_feature_report(7, 4) == [0xbb] * 4
            assert d.write([0, 1, 2]) == 3
            assert d.send_feature_report([0, 1, 2]) == 3
            assert d.get_product_string() == 'mock'
            assert d.get_manufacturer_string() == 'mock'
            assert d.get_serial_number_string() == '0001'
            assert d.error() == 'mock error'
            d.set_nonblocking(1)
            d.close()
        """)

    def test_read_that_the_device_reports_as_failed_raises(self):
        self.case("""
            d.close()
            d = hid.device()
            d.open_path(b'/dev/fail')
            for call in (lambda: d.read(10), lambda: d.read(10, 5),
                         lambda: d.read(100), lambda: d.get_feature_report(1, 10),
                         lambda: d.get_feature_report(1, 100)):
                try:
                    call()
                except IOError:
                    continue
                raise SystemExit('a failed transfer returned a list')
        """)

    def test_failed_allocation_raises_memory_error(self):
        self.case("""
            for call in (lambda: d.read(1 << 62), lambda: d.get_feature_report(1, 1 << 62)):
                try:
                    call()
                except MemoryError:
                    continue
                raise SystemExit('no MemoryError')
        """)

    def test_close_twice_is_harmless(self):
        self.case("""
            d.close()
            d.close()
        """)

    def test_use_after_close_raises(self):
        self.case("""
            d.close()
            for call in (lambda: d.read(10), lambda: d.read(100), lambda: d.write([0]),
                         lambda: d.get_feature_report(1, 10), lambda: d.send_feature_report([0]),
                         lambda: d.set_nonblocking(1), lambda: d.get_product_string(),
                         lambda: d.get_manufacturer_string(), lambda: d.get_serial_number_string(),
                         lambda: d.error()):
                try:
                    call()
                except IOError:
                    continue
                raise SystemExit('a closed device was used')
        """)

    def test_unopened_device_raises(self):
        self.case("""
            d = hid.device()
            try:
                d.read(10)
            except IOError:
                pass
            else:
                raise SystemExit('read on an unopened device returned')
            d.close()
        """)

    def test_lengths_reach_hidapi_as_size_t(self):
        self.case("""
            lib = ctypes.CDLL(hid.__file__)
            last = ctypes.c_size_t.in_dll(lib, 'mock_last_length')
            for n in (2**31 + 1, 2**32 + 5):
                d.read(n)
                assert last.value == n, (n, last.value)
                d.get_feature_report(1, n)
                assert last.value == n, (n, last.value)
        """)

    def test_feature_report_with_no_room_is_refused(self):
        self.case("""
            for report in (0, 7):
                try:
                    d.get_feature_report(report, 0)
                except ValueError:
                    continue
                raise SystemExit('max_length 0 was accepted')
            assert d.get_feature_report(0, 1) == [0]
            assert d.get_feature_report(0, 17) == [0] + [0xbb] * 16
            assert d.get_feature_report(0, 100) == [0] + [0xbb] * 64
        """)

    def test_objects_that_disagree_with_their_integer_value(self):
        self.case("""
            class Odd:
                def __init__(self, value, small):
                    self.value, self.small = value, small
                def __int__(self):
                    return self.value
                __index__ = __int__
                def __le__(self, other):
                    return self.small
                def __lt__(self, other):
                    return self.small
                def __gt__(self, other):
                    return not self.small
                def __ge__(self, other):
                    return not self.small

            lib = ctypes.CDLL(hid.__file__)
            timeout = ctypes.c_int.in_dll(lib, 'mock_last_timeout')
            assert d.read(Odd(100, True)) == [0xaa] * 64
            assert d.read(Odd(20, True)) == [0xaa] * 20
            assert d.get_feature_report(7, Odd(100, True)) == [0xbb] * 64
            assert d.get_feature_report(7, Odd(20, True)) == [0xbb] * 20
            assert d.read(Odd(5, False)) == [0xaa] * 5
            d.read(10, Odd(0, False))
            assert timeout.value == -1, timeout.value
            d.read(10, Odd(50, True))
            assert timeout.value == 50, timeout.value
        """)

    def test_opening_again_closes_the_previous_handle(self):
        self.case("""
            lib = ctypes.CDLL(hid.__file__)
            handles = ctypes.c_int.in_dll(lib, 'mock_open_handles')
            assert handles.value == 1, handles.value
            d.open(1, 1)
            d.open_path(b'/dev/ok')
            d.open(1, 1)
            d.open_path(b'/dev/ok')
            assert handles.value == 1, handles.value
            assert d.read(4) == [0xaa] * 4
            try:
                d.open(0xdead, 1)
            except IOError:
                pass
            else:
                raise SystemExit('open succeeded')
            assert handles.value == 0, handles.value
            try:
                d.read(4)
            except IOError:
                pass
            else:
                raise SystemExit('a failed open left a usable device')
            d.open(1, 1)
            d.close()
            assert handles.value == 0, handles.value
        """)

    def test_dropping_the_device_closes_it(self):
        self.case("""
            import gc
            lib = ctypes.CDLL(hid.__file__)
            handles = ctypes.c_int.in_dll(lib, 'mock_open_handles')
            other = hid.device()
            other.open(1, 1)
            other.open_path(b'/dev/ok')
            assert handles.value == 2, handles.value
            del other
            gc.collect()
            assert handles.value == 1, handles.value
        """)

    def test_python_2_mode_compiles_too(self):
        r = run(["cython", "-2", "hid.pyx", "-o", "hid2.c"], cwd=self.work)
        self.assertEqual(r.returncode, 0, r.stderr)

    def test_negative_length_is_refused_before_any_buffer_is_used(self):
        self.case("""
            for call in (lambda: d.read(-1), lambda: d.get_feature_report(0, -1)):
                try:
                    call()
                except OverflowError:
                    continue
                raise SystemExit('a negative length was accepted')
        """)


if __name__ == "__main__":
    unittest.main(verbosity=2)
