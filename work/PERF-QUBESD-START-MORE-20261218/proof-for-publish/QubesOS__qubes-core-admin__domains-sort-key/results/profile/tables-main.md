total profiled time: 9.835 s, 20,626,287 calls

## by cumulative time (main)

| function | calls | own s | cumulative s | us per call (own) |
|---|---|---|---|---|
| ~:0(<built-in method builtins.exec>) | 222 | 0.001 | 9.839 | 3.52 |
| qubes/tools/qubesd.py:55(main) | 1 | 0.000 | 9.497 | 62.55 |
| qubes/tools/__init__.py:77(parse_args) | 1 | 0.000 | 6.105 | 12.47 |
| qubes/app.py:1360(__init__) | 1 | 0.000 | 6.105 | 46.30 |
| qubes/app.py:1461(load) | 1 | 0.011 | 6.046 | 10991.19 |
| qubes/events.py:245(fire_event) | 5,678 | 0.004 | 4.759 | 0.72 |
| qubes/events.py:144(_get_sync_effects) | 5,678 | 0.005 | 4.692 | 0.95 |
| qubes/app.py:791(vms) | 4,738 | 0.004 | 3.629 | 0.87 |
| ~:0(<built-in method builtins.sorted>) | 4,782 | 0.196 | 3.625 | 40.91 |
| qubes/__init__.py:204(__get__) | 3,684,080 | 1.210 | 3.449 | 0.33 |
| qubes/vm/qubesvm.py:1326(__lt__) | 1,392,615 | 0.750 | 3.428 | 0.54 |
| asyncio/base_events.py:678(run_forever) | 4 | 0.000 | 3.390 | 19.68 |
| asyncio/base_events.py:1970(_run_once) | 79 | 0.003 | 3.390 | 34.13 |
| qubes/app.py:837(__getitem__) | 8,222 | 0.055 | 2.803 | 6.68 |
| selectors.py:435(select) | 79 | 0.000 | 2.489 | 2.26 |
| ~:0(<method 'poll' of 'select.epoll' objects>) | 79 | 2.488 | 2.488 | 31499.42 |
| qubes/vm/__init__.py:316(__lt__) | 1,387,880 | 0.768 | 2.472 | 0.55 |
| qubes/__init__.py:221(get_default) | 205,882 | 0.054 | 2.305 | 0.26 |
| qubes/ext/block.py:336(on_domain_init_load) | 316 | 0.004 | 1.689 | 12.30 |
| qubes/ext/block.py:367(get_device_attachments) | 316 | 0.127 | 1.682 | 401.71 |
| ~:0(<built-in method builtins.getattr>) | 4,246,633 | 0.574 | 1.621 | 0.14 |
| qubes/app.py:1187(<lambda>) | 1,891 | 0.001 | 1.574 | 0.45 |
| qubes/vm/mix/net.py:288(on_domain_load_netvm_loop_check) | 315 | 0.001 | 1.342 | 2.52 |
| qubes/app.py:885(get_vms_connected_to) | 306 | 0.002 | 1.338 | 5.47 |
| qubes/vm/qubesvm.py:828(<lambda>) | 1,575 | 0.001 | 1.320 | 0.64 |
| qubes/vm/mix/net.py:258(connected_vms) | 916 | 0.027 | 0.971 | 29.03 |
| asyncio/events.py:87(_run) | 3,532 | 0.002 | 0.897 | 0.58 |
| ~:0(<built-in method builtins.isinstance>) | 6,807,381 | 0.891 | 0.896 | 0.13 |
| ~:0(<method 'run' of '_contextvars.Context' objects>) | 3,532 | 0.003 | 0.895 | 0.82 |
| qubes/ext/gui.py:95(on_domain_load_guivm_loop_check) | 316 | 0.001 | 0.787 | 2.08 |
| qubes/app.py:94(wrapper) | 1,895 | 0.002 | 0.675 | 1.05 |
| qubes/vm/qubesvm.py:3065(is_running) | 101,118 | 0.041 | 0.645 | 0.41 |
| libvirt.py:592(XMLDesc) | 1,580 | 0.001 | 0.593 | 0.65 |
| ~:0(<built-in method libvirtmod.virDomainGetXMLDesc>) | 1,580 | 0.478 | 0.592 | 302.84 |
| qubes/app.py:871(__contains__) | 634 | 0.001 | 0.540 | 1.19 |
| qubes/app.py:802(add) | 316 | 0.001 | 0.540 | 2.27 |
| <frozen importlib._bootstrap>:1349(_find_and_load) | 279 | 0.001 | 0.535 | 4.54 |
| <frozen importlib._bootstrap>:1304(_find_and_load_unlocked) | 274 | 0.001 | 0.535 | 3.15 |
| <frozen importlib._bootstrap>:911(_load_unlocked) | 258 | 0.001 | 0.531 | 2.78 |
| qubes/api/internal.py:180(getsysteminfo) | 3 | 0.000 | 0.531 | 8.49 |
| <frozen importlib._bootstrap_external>:1021(exec_module) | 220 | 0.001 | 0.530 | 2.90 |
| qubes/api/internal.py:110(get_system_info) | 3 | 0.002 | 0.530 | 762.10 |
| <frozen importlib._bootstrap>:480(_call_with_frames_removed) | 615 | 0.003 | 0.529 | 4.28 |
| qubes/vm/qubesvm.py:1172(libvirt_domain) | 103,641 | 0.020 | 0.519 | 0.19 |
| qubes/ext/audio.py:87(on_domain_init_load) | 316 | 0.001 | 0.518 | 1.83 |

## by number of calls (main)

| function | calls | own s | cumulative s | us per call (own) |
|---|---|---|---|---|
| ~:0(<built-in method builtins.isinstance>) | 6,807,381 | 0.891 | 0.896 | 0.13 |
| ~:0(<built-in method builtins.getattr>) | 4,246,633 | 0.574 | 1.621 | 0.14 |
| qubes/__init__.py:204(__get__) | 3,684,080 | 1.210 | 3.449 | 0.33 |
| qubes/vm/qubesvm.py:1326(__lt__) | 1,392,615 | 0.750 | 3.428 | 0.54 |
| qubes/vm/__init__.py:316(__lt__) | 1,387,880 | 0.768 | 2.472 | 0.55 |
| ~:0(<method 'startswith' of 'str' objects>) | 680,187 | 0.070 | 0.070 | 0.10 |
| qubes/__init__.py:221(get_default) | 205,882 | 0.054 | 2.305 | 0.26 |
| qubes/vm/mix/net.py:151(<lambda>) | 187,270 | 0.046 | 0.152 | 0.25 |
| uuid.py:243(__eq__) | 148,350 | 0.031 | 0.046 | 0.21 |
| qubes/app.py:178(offline_mode) | 105,880 | 0.009 | 0.009 | 0.08 |
| qubes/vm/qubesvm.py:1172(libvirt_domain) | 103,641 | 0.020 | 0.519 | 0.19 |
| qubes/vm/qubesvm.py:3065(is_running) | 101,118 | 0.041 | 0.645 | 0.41 |
| qubes/app.py:872(<genexpr>) | 100,177 | 0.080 | 0.271 | 0.80 |
| qubes/events.py:227(<genexpr>) | 48,653 | 0.014 | 0.014 | 0.28 |
| ~:0(<method 'get' of 'dict' objects>) | 47,472 | 0.009 | 0.009 | 0.18 |
| ~:0(<built-in method builtins.setattr>) | 42,094 | 0.009 | 0.357 | 0.20 |
| ~:0(<method 'append' of 'list' objects>) | 40,820 | 0.005 | 0.005 | 0.13 |
| ~:0(<method 'values' of 'dict' objects>) | 31,250 | 0.008 | 0.008 | 0.25 |
| ~:0(<built-in method builtins.len>) | 29,979 | 0.005 | 0.005 | 0.15 |
| selectors.py:219(_fileobj_lookup) | 24,648 | 0.008 | 0.019 | 0.33 |
| selectors.py:21(_fileobj_to_fd) | 24,648 | 0.008 | 0.011 | 0.32 |
| ~:0(<built-in method builtins.any>) | 22,978 | 0.029 | 0.313 | 1.24 |
| ~:0(<built-in method __new__ of type object at 0x77621f90eec0>) | 21,759 | 0.008 | 0.009 | 0.36 |
| ~:0(<built-in method posix.fspath>) | 20,038 | 0.003 | 0.003 | 0.13 |
| ~:0(<built-in method builtins.vars>) | 18,642 | 0.004 | 0.004 | 0.19 |
| ~:0(<built-in method builtins.id>) | 18,213 | 0.002 | 0.002 | 0.10 |
| ~:0(<built-in method sys.intern>) | 17,025 | 0.004 | 0.004 | 0.21 |
| qubes/__init__.py:718(<genexpr>) | 16,736 | 0.002 | 0.002 | 0.10 |
| ~:0(<method 'add' of 'set' objects>) | 16,432 | 0.003 | 0.004 | 0.17 |
| copy.py:119(deepcopy) | 14,758 | 0.013 | 0.025 | 0.86 |

## cheap but called at least 10,000 times, by own time (main)

| function | calls | own s | cumulative s | us per call (own) |
|---|---|---|---|---|
| qubes/__init__.py:204(__get__) | 3,684,080 | 1.210 | 3.449 | 0.33 |
| ~:0(<built-in method builtins.isinstance>) | 6,807,381 | 0.891 | 0.896 | 0.13 |
| qubes/vm/__init__.py:316(__lt__) | 1,387,880 | 0.768 | 2.472 | 0.55 |
| qubes/vm/qubesvm.py:1326(__lt__) | 1,392,615 | 0.750 | 3.428 | 0.54 |
| ~:0(<built-in method builtins.getattr>) | 4,246,633 | 0.574 | 1.621 | 0.14 |
| qubes/app.py:872(<genexpr>) | 100,177 | 0.080 | 0.271 | 0.80 |
| ~:0(<method 'startswith' of 'str' objects>) | 680,187 | 0.070 | 0.070 | 0.10 |
| qubes/__init__.py:221(get_default) | 205,882 | 0.054 | 2.305 | 0.26 |
| qubes/vm/mix/net.py:151(<lambda>) | 187,270 | 0.046 | 0.152 | 0.25 |
| qubes/vm/qubesvm.py:3065(is_running) | 101,118 | 0.041 | 0.645 | 0.41 |
| uuid.py:243(__eq__) | 148,350 | 0.031 | 0.046 | 0.21 |
| ~:0(<built-in method builtins.any>) | 22,978 | 0.029 | 0.313 | 1.24 |
| qubes/vm/qubesvm.py:1172(libvirt_domain) | 103,641 | 0.020 | 0.519 | 0.19 |
| qubes/events.py:227(<genexpr>) | 48,653 | 0.014 | 0.014 | 0.28 |
| copy.py:119(deepcopy) | 14,758 | 0.013 | 0.025 | 0.86 |
| weakref.py:194(get) | 14,053 | 0.012 | 0.012 | 0.82 |
| asyncio/selector_events.py:260(_ensure_fd_no_transport) | 14,053 | 0.010 | 0.023 | 0.71 |
| selectors.py:69(get) | 14,082 | 0.009 | 0.024 | 0.65 |
| qubes/app.py:178(offline_mode) | 105,880 | 0.009 | 0.009 | 0.08 |
| ~:0(<method 'get' of 'dict' objects>) | 47,472 | 0.009 | 0.009 | 0.18 |
| ~:0(<built-in method builtins.setattr>) | 42,094 | 0.009 | 0.357 | 0.20 |
| selectors.py:219(_fileobj_lookup) | 24,648 | 0.008 | 0.019 | 0.33 |
| ~:0(<built-in method __new__ of type object at 0x77621f90eec0>) | 21,759 | 0.008 | 0.009 | 0.36 |
| selectors.py:21(_fileobj_to_fd) | 24,648 | 0.008 | 0.011 | 0.32 |
| ~:0(<method 'values' of 'dict' objects>) | 31,250 | 0.008 | 0.008 | 0.25 |
| ~:0(<method 'append' of 'list' objects>) | 40,820 | 0.005 | 0.005 | 0.13 |
| libvirtaio.py:131(<genexpr>) | 14,026 | 0.005 | 0.005 | 0.35 |
| ~:0(<built-in method builtins.len>) | 29,979 | 0.005 | 0.005 | 0.15 |
| ~:0(<method 'update' of 'dict' objects>) | 14,189 | 0.004 | 0.004 | 0.31 |
| ~:0(<method 'replace' of 'str' objects>) | 13,903 | 0.004 | 0.004 | 0.28 |

## callers of metadata/__init__.py:\d+\(entry_points\) (main)

   Ordered by: cumulative time
   List reduced from 2897 to 2 due to restriction <'metadata/__init__.py:\\d+\\(entry_points\\)'>

Function                                                                was called by...
                                                                            ncalls  tottime  cumtime
/usr/lib64/python3.13/importlib/metadata/__init__.py:999(entry_points)  <-      10    0.001    0.161  /usr/lib/python3.13/site-packages/qubes/api/admin.py:117(QubesAdminAPI)
                                                                                 1    0.000    0.016  /usr/lib/python3.13/site-packages/qubes/ext/__init__.py:67(get_extensions)
                                                                                 1    0.000    0.016  /usr/lib/python3.13/site-packages/qubes/ext/admin.py:56(AdminExtension)
                                                                                 8    0.001    0.130  /usr/lib/python3.13/site-packages/qubes/utils.py:162(get_entry_point_one)
/usr/lib64/python3.13/importlib/metadata/__init__.py:488(entry_points)  <-    2700    0.002    0.162  /usr/lib64/python3.13/importlib/metadata/__init__.py:1008(<genexpr>)



## callers of app.py:\d+\(vms\) (main)

   Ordered by: cumulative time
   List reduced from 2897 to 1 due to restriction <'app.py:\\d+\\(vms\\)'>

Function                                                 was called by...
                                                             ncalls  tottime  cumtime
/usr/lib/python3.13/site-packages/qubes/app.py:791(vms)  <-       1    0.000    0.001  /usr/lib/python3.13/site-packages/qubes/api/internal.py:103(register_events)
                                                                  1    0.000    0.001  /usr/lib/python3.13/site-packages/qubes/api/internal.py:110(get_system_info)
                                                               3166    0.003    2.609  /usr/lib/python3.13/site-packages/qubes/app.py:837(__getitem__)
                                                                634    0.001    0.257  /usr/lib/python3.13/site-packages/qubes/app.py:871(__contains__)
                                                                  2    0.000    0.002  /usr/lib/python3.13/site-packages/qubes/app.py:1428(_migrate_global_properties)
                                                                  2    0.000    0.002  /usr/lib/python3.13/site-packages/qubes/app.py:1461(load)
                                                                  1    0.000    0.001  /usr/lib/python3.13/site-packages/qubes/app.py:1530(__xml__)
                                                                  1    0.000    0.001  /usr/lib/python3.13/site-packages/qubes/app.py:1893(stop_storage)
                                                                316    0.000    0.258  /usr/lib/python3.13/site-packages/qubes/ext/block.py:367(get_device_attachments)
                                                                  2    0.000    0.002  /usr/lib/python3.13/site-packages/qubes/vm/mix/dvmtemplate.py:53(dispvms)
                                                                611    0.000    0.496  /usr/lib/python3.13/site-packages/qubes/vm/mix/net.py:258(connected_vms)
                                                                  1    0.000    0.001  {built-in method builtins.sorted}



## callers of qubes/__init__.py:\d+\(get_default\) (main)

   Ordered by: cumulative time
   List reduced from 2897 to 1 due to restriction <'qubes/__init__.py:\\d+\\(get_default\\)'>

Function                                                              was called by...
                                                                          ncalls  tottime  cumtime
/usr/lib/python3.13/site-packages/qubes/__init__.py:221(get_default)  <- 205882/200518    0.054    2.305  /usr/lib/python3.13/site-packages/qubes/__init__.py:204(__get__)



## callers of mix/net.py:\d+\(connected_vms\) (main)

   Ordered by: cumulative time
   List reduced from 2897 to 1 due to restriction <'mix/net.py:\\d+\\(connected_vms\\)'>

Function                                                                  was called by...
                                                                              ncalls  tottime  cumtime
/usr/lib/python3.13/site-packages/qubes/vm/mix/net.py:258(connected_vms)  <-     916    0.027    0.971  /usr/lib/python3.13/site-packages/qubes/app.py:885(get_vms_connected_to)



## callers of app.py:\d+\(get_vms_connected_to\) (main)

   Ordered by: cumulative time
   List reduced from 2897 to 1 due to restriction <'app.py:\\d+\\(get_vms_connected_to\\)'>

Function                                                                  was called by...
                                                                              ncalls  tottime  cumtime
/usr/lib/python3.13/site-packages/qubes/app.py:885(get_vms_connected_to)  <-     306    0.002    1.338  /usr/lib/python3.13/site-packages/qubes/vm/mix/net.py:288(on_domain_load_netvm_loop_check)



## callers of traceback.py:\d+\(extract_stack\) (main)

   Ordered by: cumulative time
   List reduced from 2897 to 1 due to restriction <'traceback.py:\\d+\\(extract_stack\\)'>

Function                                               was called by...
                                                           ncalls  tottime  cumtime
/usr/lib64/python3.13/traceback.py:249(extract_stack)  <-       1    0.000    0.005  /usr/lib/python3.13/site-packages/qubes/app.py:1360(__init__)


