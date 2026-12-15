#!/bin/bash
set -euo pipefail
SCRIPT_PATH="$1"
TEST_LABEL="${2:-run}"

echo "=== [$TEST_LABEL] Testing pam_only_if_su: $SCRIPT_PATH ==="
echo "Host /etc/pam.d/su-l:"
cat /etc/pam.d/su-l

unshare -m bash -s "$SCRIPT_PATH" <<'INNER'
set -euo pipefail
SCRIPT_PATH="$1"
TMPD=$(mktemp -d /tmp/pam-su-l-test.XXXXXX)
trap 'umount /etc/pam.d 2>/dev/null || true; rm -rf "$TMPD"' EXIT

cp -a /etc/pam.d "$TMPD/pam.d"
cp "$SCRIPT_PATH" "$TMPD/pam_only_if_su"
chmod 0755 "$TMPD/pam_only_if_su"

cat <<PAM > "$TMPD/pam.d/su"
#%PAM-1.0
auth [success=1 default=ignore] pam_exec.so seteuid quiet quiet_log $TMPD/pam_only_if_su
auth requisite pam_wheel.so group=sudo debug
auth sufficient pam_permit.so
PAM

cat <<PAM > "$TMPD/pam.d/su-l"
#%PAM-1.0
auth include su
PAM

cat <<PAM > "$TMPD/pam.d/other-svc"
#%PAM-1.0
auth [success=1 default=ignore] pam_exec.so seteuid quiet quiet_log $TMPD/pam_only_if_su
auth requisite pam_wheel.so group=sudo debug
auth sufficient pam_permit.so
PAM

mount --bind "$TMPD/pam.d" /etc/pam.d

python3 - <<'PY'
import ctypes, os, pwd, grp, sys

libpam = ctypes.CDLL("libpam.so.0")

class PamMessage(ctypes.Structure):
    _fields_ = [("msg_style", ctypes.c_int), ("msg", ctypes.c_char_p)]

class PamResponse(ctypes.Structure):
    _fields_ = [("resp", ctypes.c_char_p), ("resp_retcode", ctypes.c_int)]

CONV_FUNC = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_int,
    ctypes.POINTER(ctypes.POINTER(PamMessage)),
    ctypes.POINTER(ctypes.POINTER(PamResponse)),
    ctypes.c_void_p)

class PamConv(ctypes.Structure):
    _fields_ = [("conv", CONV_FUNC), ("appdata_ptr", ctypes.c_void_p)]

def noop_conv(n_msg, msg, resp, appdata):
    return 0

conv = PamConv(CONV_FUNC(noop_conv), None)
libpam.pam_start.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.POINTER(PamConv), ctypes.POINTER(ctypes.c_void_p)]
libpam.pam_authenticate.argtypes = [ctypes.c_void_p, ctypes.c_int]
libpam.pam_end.argtypes = [ctypes.c_void_p, ctypes.c_int]
libpam.pam_strerror.argtypes = [ctypes.c_void_p, ctypes.c_int]
libpam.pam_strerror.restype = ctypes.c_char_p

def test_pam(service: str, caller_user: str, target_user: str = "root"):
    pw = pwd.getpwnam(caller_user)
    sys.stdout.flush()
    pid = os.fork()
    if pid == 0:
        os.setregid(pw.pw_gid, 0)
        os.setreuid(pw.pw_uid, 0)
        handle = ctypes.c_void_p()
        rc = libpam.pam_start(service.encode(), target_user.encode(), ctypes.byref(conv), ctypes.byref(handle))
        assert rc == 0, f"pam_start failed: {rc}"
        arc = libpam.pam_authenticate(handle, 0)
        msg = libpam.pam_strerror(handle, arc).decode()
        libpam.pam_end(handle, arc)
        print(f"  caller={caller_user:<6}(ruid={os.getuid()},euid={os.geteuid()}) service={service:<9} -> rc={arc} ({msg})", flush=True)
        os._exit(0 if arc == 0 else 1)
    _, status = os.waitpid(pid, 0)
    return os.waitstatus_to_exitcode(status)

sudo_members = grp.getgrnam("sudo").gr_mem
sudo_user = sudo_members[0]
print(f"group sudo members: {sudo_members} (nobody in sudo: {'nobody' in sudo_members}, {sudo_user} in sudo: True)", flush=True)

rc_su_nobody = test_pam("su", "nobody")
rc_sul_nobody = test_pam("su-l", "nobody")
rc_su_sudo = test_pam("su", sudo_user)
rc_sul_sudo = test_pam("su-l", sudo_user)
rc_other_nobody = test_pam("other-svc", "nobody")

if rc_su_nobody != 0 and rc_sul_nobody == 0:
    print("RESULT: FAIL - non-sudo user blocked on su, BYPASSED pam_wheel on su-l!")
    raise SystemExit(1)
elif rc_su_nobody != 0 and rc_sul_nobody != 0 and rc_su_sudo == 0 and rc_sul_sudo == 0 and rc_other_nobody == 0:
    print("RESULT: PASS - non-sudo user blocked on BOTH su and su-l; sudo member and non-su services unaffected.")
    raise SystemExit(0)
else:
    print(f"RESULT: UNEXPECTED ({rc_su_nobody}, {rc_sul_nobody}, {rc_su_sudo}, {rc_sul_sudo}, {rc_other_nobody})")
    raise SystemExit(2)
PY
INNER
