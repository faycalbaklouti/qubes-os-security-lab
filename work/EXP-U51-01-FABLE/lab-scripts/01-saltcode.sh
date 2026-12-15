#!/bin/bash
python3 - <<'PY'
import inspect, salt.modules.file as mf, salt.states.file as sf, salt.utils.atomicfile as af
src = inspect.getsource(mf.replace)
i = src.find("flags_num = _get_flags(flags)")
print("=== modules.file.replace (from flags_num) ===")
print(src[i:])
print("=== modules.file.line ===")
src = inspect.getsource(mf.line)
i = src.find("path = os.path.realpath")
print(src[i:])
print("=== modules.file._set_line (delete branch) ===")
s2 = inspect.getsource(mf._set_line)
j = s2.find('mode == "delete"')
print(s2[max(0, j-600): j+700])
print("=== modules.file._regex_to_static ===")
print(inspect.getsource(mf._regex_to_static))
print("=== states.file.line body ===")
s3 = inspect.getsource(sf.line)
k = s3.find("name = os.path.expanduser(name)")
print(s3[k:])
PY
which qubes-policy-lint qubes-policy qubes-policy-editor 2>&1
