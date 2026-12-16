| Case | stock QWT 4.3.0 | `main` + windows-utils#11 | this commit | `main` again | stock again |
|---|---|---|---|---|---|
| the logged-on admin `user` asks for `user` | host\\user | host\\user | host\\user | host\\user | host\\user |
| the logged-on admin `user` asks for `(null)` | nt authority\\system | nt authority\\system | passed on `user`: host\\user | nt authority\\system | nt authority\\system |
| a SYSTEM client asks for `(null)` | nt authority\\system | nt authority\\system | nt authority\\system | nt authority\\system | nt authority\\system |
| a SYSTEM client asks for `user` | host\\user | host\\user | host\\user | host\\user | host\\user |
| standard user `e2euser` asks for `(null)` | nt authority\\system | nt authority\\system | passed on `e2euser`: did not run | nt authority\\system | nt authority\\system |
| standard user `e2euser` asks for `user` | host\\user | host\\user | passed on `e2euser`: did not run | host\\user | host\\user |
| standard user named `(null)` asks for `(null)` | nt authority\\system | nt authority\\system | refused (Access is denied) | nt authority\\system | nt authority\\system |

| Case | stock QWT 4.3.0 | `main` + windows-utils#11 | this commit | `main` again | stock again |
|---|---|---|---|---|---|
| `e2euser` asks for `(null)` with identification-level quality of service | nt authority\\system | nt authority\\system | passed on `e2euser`: did not run | nt authority\\system | nt authority\\system |
| `e2euser` holds SYSTEM's identification token from its own pipe and writes the request while impersonating it | client's write refused by Windows (error 1346), no request | client's write refused by Windows (error 1346), no request | client's write refused by Windows (error 1346), no request | client's write refused by Windows (error 1346), no request | client's write refused by Windows (error 1346), no request |

1-stock: qrexec-agent.exe bb07f808b4ec, windows-utils.dll e43b7e4d4094
2-upstream: qrexec-agent.exe 18826708eb3a, windows-utils.dll 47c83bb3befd
3-pr19c: qrexec-agent.exe 8d82be6edcba, windows-utils.dll 47c83bb3befd
4-upstream-again: qrexec-agent.exe 18826708eb3a, windows-utils.dll 47c83bb3befd
5-stock-again: qrexec-agent.exe bb07f808b4ec, windows-utils.dll e43b7e4d4094
