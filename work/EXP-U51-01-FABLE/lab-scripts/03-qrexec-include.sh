#!/bin/bash
python3 - <<'PY'
import inspect, qrexec.policy.admin as a, qrexec.policy.parser as p
src = inspect.getsource(a)
i = src.find("def _common_list")
print(src[i:i+900])
j = src.find("def policy_include_list")
print(src[j:j+400])
src2 = inspect.getsource(p)
k = src2.find("def load_policy_dir")
print(src2[k:k+900])
k2 = src2.find("def handle_include(")
print(src2[k2:k2+1200])
PY
rpm -q --qf '%{NAME} %{VERSION}\n' qubes-core-qrexec-dom0
rpm -qc qubes-core-dom0 | xargs ls -la 2>/dev/null | grep policy
rpm -q --qf '[%{FILEFLAGS:fflags} %{FILENAMES}\n]' qubes-core-dom0 | grep "policy.d/include"
