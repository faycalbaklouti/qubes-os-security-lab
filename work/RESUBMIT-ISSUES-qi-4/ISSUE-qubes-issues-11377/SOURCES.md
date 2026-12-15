# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11377)

## qubes-core-qrexec at 205db68abd6d89dff1bc03bce8ce0c88749b7248: daemon/qrexec-daemon.c lines 182,186

```
   182	static void handle_vchan_error(const char *op)
   183	{
   184	    LOG(ERROR, "Error while vchan %s, exiting", op);
   185	    exit(1);
   186	}
```

## qubes-core-qrexec at 205db68abd6d89dff1bc03bce8ce0c88749b7248: daemon/qrexec-daemon.c lines 1545,1556

```
  1545	        case MSG_TRIGGER_SERVICE4: {
  1546	            struct trigger_service_params4 *untrusted_params4, *params4;
  1547	
  1548	            untrusted_params4 = malloc(hdr.len);
  1549	            if (!untrusted_params4)
  1550	                handle_vchan_error("malloc(service_name)");
  1551	
  1552	            if (libvchan_recv(vchan, untrusted_params4, hdr.len) != (int)hdr.len) {
  1553	                free(untrusted_params4);
  1554	                handle_vchan_error("recv params4(service_name)");
  1555	            }
  1556	            size_t const service_name_len = hdr.len - sizeof(*untrusted_params4) - 1;
```

205db68a is tag v4.3.15 (qubes-core-qrexec 4.3.15).
