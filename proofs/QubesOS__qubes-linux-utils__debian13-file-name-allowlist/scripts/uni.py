import ctypes
import ctypes.util
import hashlib
import json
import os
import subprocess

lib = ctypes.CDLL("libqubes-pure.so.0")
safe = lib.qubes_pure_code_point_safe_for_display
safe.argtypes = [ctypes.c_uint32]
safe.restype = ctypes.c_bool
validate = lib.qubes_pure_validate_file_name_v2
validate.argtypes = [ctypes.c_char_p, ctypes.c_uint32]
validate.restype = ctypes.c_int

allowed = [cp for cp in range(0x110000) if safe(cp)]
ranges = []
for cp in allowed:
    if ranges and ranges[-1][1] == cp - 1:
        ranges[-1][1] = cp
    else:
        ranges.append([cp, cp])

names = {
    "plain": "report.txt",
    "rlo": "a\u202eb.txt",
    "zwj": "a\u200db.txt",
    "combining": "e\u0301.txt",
    "nbsp": "a\u00a0b.txt",
    "newline": "a\nb.txt",
    "linesep": "a\u2028b.txt",
    "emoji": "a\U0001F600.txt",
    "hangul_filler": "a\u3164b.txt",
    "halfwidth_hangul_filler": "a\uffa0b.txt",
    "arabic": "\u0627.txt",
    "hebrew": "\u05d0.txt",
    "cyrillic_a": "\u0430pple.txt",
    "garay_letter_u16": "a\U00010D50.txt",
    "kirat_rai_u16": "a\U00016D43.txt",
    "fullwidth_solidus": "a\uff0fb.txt",
    "division_slash": "a\u2215b.txt",
    "dotdot": "..",
    "nested": "a/../b",
}
results = {k: validate(v.encode("utf-8", "surrogatepass"), 0) for k, v in names.items()}

libpath = ""
for line in open("/proc/self/maps"):
    if "libqubes-pure" in line:
        libpath = line.split()[-1]
        break
pkg = subprocess.run(
    ["sh", "-c", f"dpkg -S {libpath} 2>/dev/null || rpm -qf {libpath} 2>/dev/null"],
    capture_output=True, text=True).stdout.strip()
icu = subprocess.run(
    ["sh", "-c", f"ldd {libpath} | grep -i icu | head -2"],
    capture_output=True, text=True).stdout.strip()

print(json.dumps({
    "lib": libpath,
    "lib_sha256": hashlib.sha256(open(libpath, "rb").read()).hexdigest(),
    "pkg": pkg,
    "icu_linked": icu,
    "count": len(allowed),
    "set_sha256": hashlib.sha256(",".join(map(str, allowed)).encode()).hexdigest(),
    "ranges": ranges,
    "names": results,
}))
