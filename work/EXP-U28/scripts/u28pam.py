#!/usr/bin/python3
"""EXP-U28 PAM test client: runs pam_authenticate + pam_acct_mgmt for SERVICE/USER
through the real libpam stack, answering each prompt in order with the given answers.
Special answer tokens: TOTP / TOTP-1 / TOTP+1 = code for the current / previous / next
30 s step, computed from ~USER/.google_authenticator; WRONGTOTP = a code that is
never valid.  Usage: u28pam.py SERVICE USER ANSWER..."""
import ctypes, ctypes.util, sys, time, hmac, hashlib, struct, base64, pwd

libpam = ctypes.CDLL(ctypes.util.find_library("pam"))
libc = ctypes.CDLL(ctypes.util.find_library("c"))
libc.calloc.restype = ctypes.c_void_p
libc.calloc.argtypes = [ctypes.c_size_t, ctypes.c_size_t]
libc.strdup.restype = ctypes.c_void_p
libc.strdup.argtypes = [ctypes.c_char_p]

class PamMessage(ctypes.Structure):
    _fields_ = [("msg_style", ctypes.c_int), ("msg", ctypes.c_char_p)]

class PamResponse(ctypes.Structure):
    _fields_ = [("resp", ctypes.c_void_p), ("resp_retcode", ctypes.c_int)]

CONV = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_int,
                        ctypes.POINTER(ctypes.POINTER(PamMessage)),
                        ctypes.POINTER(ctypes.POINTER(PamResponse)), ctypes.c_void_p)

class PamConv(ctypes.Structure):
    _fields_ = [("conv", CONV), ("appdata_ptr", ctypes.c_void_p)]

libpam.pam_start.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.POINTER(PamConv), ctypes.POINTER(ctypes.c_void_p)]
libpam.pam_authenticate.argtypes = [ctypes.c_void_p, ctypes.c_int]
libpam.pam_acct_mgmt.argtypes = [ctypes.c_void_p, ctypes.c_int]
libpam.pam_end.argtypes = [ctypes.c_void_p, ctypes.c_int]
libpam.pam_strerror.argtypes = [ctypes.c_void_p, ctypes.c_int]
libpam.pam_strerror.restype = ctypes.c_char_p

def totp(user, step_offset=0):
    home = pwd.getpwnam(user).pw_dir
    secret = open(home + "/.google_authenticator").readline().strip()
    key = base64.b32decode(secret + "=" * (-len(secret) % 8))
    counter = int(time.time()) // 30 + step_offset
    mac = hmac.new(key, struct.pack(">Q", counter), hashlib.sha1).digest()
    o = mac[-1] & 0x0F
    return "%06d" % ((struct.unpack(">I", mac[o:o + 4])[0] & 0x7FFFFFFF) % 1000000)

service, user = sys.argv[1], sys.argv[2]
answers = []
for a in sys.argv[3:]:
    if a == "TOTP": a = totp(user)
    elif a == "TOTP-1": a = totp(user, -1)
    elif a == "TOTP+1": a = totp(user, +1)
    elif a == "WRONGTOTP":
        valid = {totp(user, d) for d in range(-4, 5)}
        a = next("%06d" % n for n in range(123456, 999999, 7919) if "%06d" % n not in valid)
    answers.append(a)
shown = []

def conv(n, msgs, resp, _):
    arr = libc.calloc(n, ctypes.sizeof(PamResponse))
    r = ctypes.cast(arr, ctypes.POINTER(PamResponse))
    for i in range(n):
        m = msgs[i].contents
        text = (m.msg or b"").decode(errors="replace")
        if m.msg_style in (1, 2):
            ans = answers.pop(0) if answers else ""
            shown.append("prompt %r -> answered %s" % (text, "<password>" if m.msg_style == 1 and not ans.isdigit() else repr(ans)))
            r[i].resp = libc.strdup(ans.encode())
        else:
            shown.append("message %r" % text)
    resp[0] = r
    return 0

cb = CONV(conv)
conv_s = PamConv(cb, None)
h = ctypes.c_void_p()
rc = libpam.pam_start(service.encode(), user.encode(), ctypes.byref(conv_s), ctypes.byref(h))
assert rc == 0, rc
t0 = time.time()
rc_auth = libpam.pam_authenticate(h, 0)
rc_acct = libpam.pam_acct_mgmt(h, 0) if rc_auth == 0 else None
for s in shown:
    print("   " + s)
res = "SUCCESS" if rc_auth == 0 and rc_acct == 0 else "FAILED"
print("[%s] service=%s user=%s auth=%d (%s) acct=%s  %.1fs" % (res, service, user, rc_auth,
      libpam.pam_strerror(h, rc_auth).decode(), rc_acct, time.time() - t0))
libpam.pam_end(h, rc_auth)
