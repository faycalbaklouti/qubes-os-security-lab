# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11378)

## qubes-core-qrexec at 205db68abd6d89dff1bc03bce8ce0c88749b7248: qubes-rpc-dom0/policy.RegisterArgument lines 125,150

```
   125	    argument = argument.decode('ascii', errors='strict')
   126	
   127	    logging.debug('%s %s → %s argument %s',
   128	            rpcname, frontend, backend, argument)
   129	
   130	    with _lock():
   131	        # check if the argument isn't registered already
   132	        policy = FilePolicy()
   133	        for rule in policy.rules:
   134	            if rule.service == rpcname and rule.argument == "+" + argument:
   135	                die('%s: %s → %s %s argument failed: argument already registered',
   136	                    rpcname, frontend, backend, argument)
   137	        with open(str(POLICY_FILE), 'a') as file:
   138	            rule = POLICY_RULE.format(
   139	                service=rpcname,
   140	                argument=argument,
   141	                frontend=frontend,
   142	                backend=backend)
   143	            logging.warning('%s: %s → %s %s argument allowed',
   144	                rpcname, frontend, backend, argument)
   145	            logging.debug('%s: %s → %s %s adding rule %r',
   146	                rpcname, frontend, backend, rule)
   147	            file.write(rule)
   148	
   149	
   150	if __name__ == '__main__':
```

## qubes-core-qrexec at 205db68abd6d89dff1bc03bce8ce0c88749b7248: daemon/qrexec-daemon.c lines 200,208

```
   200	        if (symlink(socket_address, link_to_socket_name)) {
   201	            PERROR("symlink(%s,%s)", socket_address, link_to_socket_name);
   202	        }
   203	        free(link_to_socket_name);
   204	    }
   205	    int fd = get_server_socket(socket_address);
   206	    umask(0077);
   207	    return fd;
   208	}
```

205db68a is tag v4.3.15.
