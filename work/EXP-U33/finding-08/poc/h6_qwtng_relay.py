#!/usr/bin/env python3
from urllib.parse import urlsplit

ALLOW = [
    "windowsupdate.com", "update.microsoft.com", "download.microsoft.com",
    "catalog.update.microsoft.com", "microsoft.com", "windows.com",
    "msftncsi.com", "digicert.com", "verisign.com", "symcb.com",
]

def stock_target_of(req_line: str) -> str:
    parts = req_line.split(' ')
    if len(parts) < 2: return ""
    u = parts[1]
    if u.lower().startswith("http://"): u = u[7:]
    elif u.lower().startswith("https://"): u = u[8:]
    slash = u.find('/')
    if slash >= 0: u = u[:slash]
    return u

def stock_allowed(target: str) -> bool:
    if not target: return False
    colon = target.find(':')
    h = (target[:colon] if colon > 0 else target).strip().lower()
    return any(h == s or h.endswith("." + s) for s in ALLOW)

def fixed_allowed(req_line: str) -> bool:
    parts = req_line.split(' ')
    if len(parts) < 2: return False
    method, uri = parts[0].upper(), parts[1]
    if method == "CONNECT":
        if '@' in uri or '/' in uri or '?' in uri or '#' in uri: return False
        host = uri.split(':', 1)[0].lower()
    else:
        p = urlsplit(uri)
        if p.scheme.lower() not in ("http", "https") or p.username is not None or p.password is not None:
            return False
        host = (p.hostname or "").lower()
    return bool(host) and any(host == s or host.endswith("." + s) for s in ALLOW)

tests = [
    ("legit WU", "GET http://download.windowsupdate.com/msdownload/update.cab HTTP/1.1"),
    ("legit CONNECT", "CONNECT fe2cr.update.microsoft.com:443 HTTP/1.1"),
    ("BYPASS userinfo", "GET http://windowsupdate.com:80@evil.example/exfil HTTP/1.1"),
    ("BYPASS query-no-slash", "GET http://evil.example?.windowsupdate.com HTTP/1.1"),
    ("BYPASS frag-no-slash", "GET http://evil.example#.windowsupdate.com HTTP/1.1"),
    ("BYPASS evil CONNECT", "CONNECT evil.example:443 HTTP/1.1"),
]
for name, req in tests:
    t = stock_target_of(req)
    print(f"{name:22s} | stock_target={t!r:40s} | stock_allow={str(stock_allowed(t)):5s} | fixed_allow={str(fixed_allowed(req)):5s}")
