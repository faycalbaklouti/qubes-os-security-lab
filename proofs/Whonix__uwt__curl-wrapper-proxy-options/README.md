# uwt curl wrapper: a proxy given in an unrecognised form gets Whonix's stream isolation credentials (kept in this tracker, not sent upstream)

In Whonix, curl is a wrapper that adds Tor's SOCKS proxy and a random username and password, so that every curl call gets its own Tor circuit. When the caller passes a proxy of their own, the wrapper leaves both out, but it only
recognises `--proxy`, `-x`, `--proxy-user`, `-U`, `--config` and `-K` written as separate words. With `-xURL`,
`-sxURL` or a config file given as `-K/path`, curl still sends the wrapper's credentials to the caller's proxy in a `Proxy-Authorization` header. The proxy learns that the client is the Whonix curl wrapper.

Nothing leaves outside Tor: the connection to that proxy goes through the gateway like everything else, and the
random part of the credentials changes on every call. The impact is a small fingerprint towards a proxy the user
chose, and only with these spellings.

Upstream knows that the wrapper's option matching is simple. In a
[forum thread from October 2026](https://forums.whonix.org/t/23643) about other options the wrapper mishandles
(`--next`, `-q`), a developer wrote that covering every case would need a full option parser. The project lead advised against writing one. The proposed patch was such a parser (117
changed lines), so it was dropped. Nobody has reported this particular symptom, so it is recorded here and was not
sent to the maintainers.

## Result

A local listener on 127.0.0.1:18080 stands in for the caller's HTTP proxy and logs what it receives. The wrapper file is byte-identical in `uwt 3:10.2-1`, shipped in the Qubes OS 4.3.2 Whonix templates, and in `3:10.4-1` from the stable repository. Both gave the same results.

| `curl` arguments | What the caller's proxy received |
|---|---|
| `-x http://127.0.0.1:18080 URL`, `--proxy http://127.0.0.1:18080 URL` | the request, no `Proxy-Authorization` |
| `-K /path/to/config URL` | nothing: the wrapper refuses `-K` |
| `-xhttp://127.0.0.1:18080 URL` | the request with `Proxy-Authorization: Basic` = `<torS0X>0:curl-wrapper_` + 43 random characters |
| `-sxhttp://127.0.0.1:18080 URL` | the same |
| `-K/path/to/config URL` (the config sets `proxy = ...`) | the same; the wrapper's refusal of `-K` does not trigger |
| `--proxy1.0 http://127.0.0.1:18080 URL` | no credentials in this test: the argument contains a loopback address, and these versions switch stream isolation off for that |

Workstation, shipped `uwt 3:10.2-1` (`logs/03-shipped-uwt-workstation.log`):

```text
--- forms the wrapper does not recognise
$ curl -s -m 60 -o /dev/null -xhttp://127.0.0.1:18080 http://example.com/
    exit 0; wrapper said:
    the proxy on 127.0.0.1:18080 received: request='GET http://example.com/ HTTP/1.1' proxy-authorization='Basic -> <torS0X>0:curl-wrapper_<43 random characters>'
$ curl -s -m 60 -o /dev/null -sxhttp://127.0.0.1:18080 http://example.com/
    exit 0; wrapper said:
    the proxy on 127.0.0.1:18080 received: request='GET http://example.com/ HTTP/1.1' proxy-authorization='Basic -> <torS0X>0:curl-wrapper_<43 random characters>'
$ curl -s -m 60 -o /dev/null --proxy1.0 http://127.0.0.1:18080 http://example.com/
    exit 0; wrapper said: NOTE: Detected loopback address. Stream isolation will be disabled.
    the proxy on 127.0.0.1:18080 received: request='GET http://example.com/ HTTP/1.1' proxy-authorization='none'
$ curl -s -m 60 -o /dev/null -K/run/u15/out/u15.curlrc http://example.com/
    exit 0; wrapper said:
    the proxy on 127.0.0.1:18080 received: request='GET http://example.com/ HTTP/1.1' proxy-authorization='Basic -> <torS0X>0:curl-wrapper_<43 random characters>'
```

## A two-line alternative that needs no option parser

The wrapper passes the credentials as a separate `--proxy-user` option. curl keeps that option when a later option
replaces the proxy. If the credentials are part of the proxy URL instead, any later proxy option replaces them
together with the proxy, however it is spelled:

```text
-  '--proxy' "socks5h://${curl_proxy_addr}/"
-  '--proxy-user' "<torS0X>0:curl-wrapper_${random_socks_password}"
+  '--proxy' "socks5h://%3CtorS0X%3E0:curl-wrapper_${random_socks_password}@${curl_proxy_addr}/"
```

With that change installed over the wrapper in the same qubes (the "variant" sections of the logs in `logs/`):

| Check | As shipped | With the change |
|---|---|---|
| `Proxy-Authorization` at the caller's proxy for `-xURL`, `-sxURL`, `-K/path` | the wrapper's credentials | none |
| `-x URL`, `--proxy URL`, `-K path` | unchanged | unchanged |
| plain `curl https://check.torproject.org/api/ip`, twice | `IsTor: true`, two exit addresses | `IsTor: true`, two exit addresses |
| Tor circuits on the gateway with `SOCKS_USERNAME="<torS0X>0"` and a `curl-wrapper_` password | 4 more after the two fetches (12 in total) | 4 more after the two fetches (16 in total) |

```text
--- forms the wrapper does not recognise
$ curl -s -m 60 -o /dev/null -xhttp://127.0.0.1:18080 http://example.com/
    exit 0; wrapper said:
    the proxy on 127.0.0.1:18080 received: request='GET http://example.com/ HTTP/1.1' proxy-authorization='none'
$ curl -s -m 60 -o /dev/null -sxhttp://127.0.0.1:18080 http://example.com/
    exit 0; wrapper said:
    the proxy on 127.0.0.1:18080 received: request='GET http://example.com/ HTTP/1.1' proxy-authorization='none'
$ curl -s -m 60 -o /dev/null --proxy1.0 http://127.0.0.1:18080 http://example.com/
    exit 0; wrapper said: NOTE: Detected loopback address. Stream isolation will be disabled.
    the proxy on 127.0.0.1:18080 received: request='GET http://example.com/ HTTP/1.1' proxy-authorization='none'
$ curl -s -m 60 -o /dev/null -K/run/u15/out/u15.curlrc http://example.com/
    exit 0; wrapper said:
    the proxy on 127.0.0.1:18080 received: request='GET http://example.com/ HTTP/1.1' proxy-authorization='none'
--- normal use: two fetches through Tor with the wrapper (no proxy option)
$ curl -s -m 90 https://check.torproject.org/api/ip -> exit 0 {"IsTor":true,"IP":"185.220.101.96"}
$ curl -s -m 90 https://check.torproject.org/api/ip -> exit 0 {"IsTor":true,"IP":"152.53.157.69"}
circuits that carry curl wrapper credentials: 16 (of 33 circuits)
```

This is a candidate, not a submitted patch. It was tested as an edit of the installed file, not as a rebuilt
package. It does not help with `--next` or `-q` from the forum thread. The developers' idea there, passing the proxy
through the environment, would cover those as well.

## Environment

Evidence tier: live on real Whonix 18 qubes with the real wrapper and curl, the gateway connected to the real Tor
network. The "caller's proxy" is a local stand-in. The variant is a two-line edit of the installed wrapper file.

- `anon-whonix`: Whonix-Workstation 18 from the template as shipped with Qubes OS 4.3.2 (`uwt 3:10.2-1`,
  `curl 8.14.1-2+deb13u3`), behind `sys-whonix`.
- `sys-whonix`: Whonix-Gateway 18 from the template updated on 13 Dec 2026 from the stable repositories
  (`uwt 3:10.4-1`, `curl 8.14.1-2+deb13u7`). Same results (`logs/03-stable-uwt-gateway.log`).
- `/usr/bin/curl.anondist` sha256 `68aa00139a856498...` in both, and `7987c4b965dd7091...` with the change.
- Qubes OS 4.3.2 nested under KVM, dom0 boot_id `07079abe-d80c-4fdd-bd81-e60d4dc8d213`. KSM was on at the KVM
  host. Nothing here depends on timing or memory accounting.
- `logs/03-stable-uwt.log` is a first attempt in a qube without a working Tor port. The wrapper switched stream
  isolation off there and the test script could not write its log, so that file shows nothing. 

## Commands

```text
# dom0
qvm-run -p -u user anon-whonix 'bash /run/u15/t03.sh stock tor'
qvm-run -p -u root sys-whonix 'python3 /run/u15/circ.py'
qvm-run -p -u root anon-whonix 'bash /run/u15/t03-variant.sh install'
qvm-run -p -u user anon-whonix 'bash /run/u15/t03.sh variant tor'
qvm-run -p -u root sys-whonix 'python3 /run/u15/circ.py'
qvm-run -p -u root anon-whonix 'bash /run/u15/t03-variant.sh restore'
```

## Not covered

- Upstream master (`5f430370`, 10.5-1) was read, not run. It restructures the wrapper but keeps the same word-by-word
  matching and the same two injected options.
- `--proxy1.0`, `--socks5`, `--socks5-hostname`, `--socks4`, `--socks4a`, `--preproxy` and `-Uuser:pass` with a
  proxy that is not on a loopback address. A remote stand-in proxy was not set up.
- A real third-party proxy.
- Programs other than curl. wget and others use different wrappers.

Models used: text of this page revised on 18 Dec 2026 by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier text and steps by models this record does not name.

Written with AI assistance.
