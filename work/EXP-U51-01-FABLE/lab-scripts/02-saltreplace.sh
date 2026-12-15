#!/bin/bash
python3 - <<'PY'
import inspect, salt.modules.file as mf
src = inspect.getsource(mf.replace)
i = src.find('    symlink = False')
if i < 0:
    i = src.find('if not os.path.exists(path)')
print(len(src), i)
print(src[i:])
print("=== _get_flags ===")
print(inspect.getsource(mf._get_flags))
PY
