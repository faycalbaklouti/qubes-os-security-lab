total profiled time: 7.884 s, 10,574,247 calls

## by cumulative time (pr1046)

| function | calls | own s | cumulative s | us per call (own) |
|---|---|---|---|---|
| ~:0(<built-in method builtins.exec>) | 222 | 0.001 | 7.888 | 3.78 |
| qubes/tools/qubesd.py:55(main) | 1 | 0.000 | 7.518 | 64.90 |
| qubes/tools/__init__.py:77(parse_args) | 1 | 0.000 | 4.146 | 11.69 |
| qubes/app.py:1363(__init__) | 1 | 0.000 | 4.146 | 48.19 |
| qubes/app.py:1464(load) | 1 | 0.012 | 4.091 | 11961.13 |
| asyncio/base_events.py:678(run_forever) | 4 | 0.000 | 3.370 | 7.78 |
| asyncio/base_events.py:1970(_run_once) | 28 | 0.002 | 3.370 | 76.46 |
| qubes/events.py:245(fire_event) | 5,675 | 0.004 | 3.313 | 0.71 |
| qubes/events.py:144(_get_sync_effects) | 5,675 | 0.005 | 3.249 | 0.89 |
| selectors.py:435(select) | 28 | 0.000 | 3.035 | 2.21 |
| ~:0(<method 'poll' of 'select.epoll' objects>) | 28 | 3.035 | 3.035 | 108396.58 |
| qubes/ext/block.py:336(on_domain_init_load) | 316 | 0.004 | 1.721 | 12.03 |
| qubes/ext/block.py:367(get_device_attachments) | 316 | 0.127 | 1.714 | 402.40 |
| qubes/vm/mix/net.py:288(on_domain_load_netvm_loop_check) | 315 | 0.001 | 1.437 | 2.82 |
| qubes/app.py:888(get_vms_connected_to) | 306 | 0.002 | 1.433 | 5.33 |
| qubes/__init__.py:204(__get__) | 1,681,951 | 0.627 | 1.227 | 0.37 |
| ~:0(<built-in method builtins.sorted>) | 1,286 | 0.060 | 1.100 | 46.78 |
| qubes/app.py:791(vms) | 1,242 | 0.001 | 1.100 | 1.00 |
| qubes/vm/qubesvm.py:1326(__lt__) | 391,545 | 0.217 | 1.039 | 0.55 |
| qubes/vm/mix/net.py:258(connected_vms) | 916 | 0.028 | 1.027 | 30.39 |
| qubes/vm/__init__.py:316(__lt__) | 390,302 | 0.229 | 0.761 | 0.59 |
| ~:0(<built-in method builtins.getattr>) | 2,242,825 | 0.377 | 0.727 | 0.17 |
| qubes/app.py:94(wrapper) | 1,895 | 0.002 | 0.686 | 1.06 |
| qubes/vm/qubesvm.py:3065(is_running) | 101,118 | 0.041 | 0.647 | 0.41 |
| libvirt.py:592(XMLDesc) | 1,580 | 0.001 | 0.605 | 0.62 |
| ~:0(<built-in method libvirtmod.virDomainGetXMLDesc>) | 1,580 | 0.491 | 0.604 | 310.48 |
| <frozen importlib._bootstrap>:1349(_find_and_load) | 279 | 0.001 | 0.539 | 4.74 |
| <frozen importlib._bootstrap>:1304(_find_and_load_unlocked) | 274 | 0.001 | 0.538 | 3.63 |
| <frozen importlib._bootstrap>:911(_load_unlocked) | 258 | 0.001 | 0.535 | 2.82 |
| <frozen importlib._bootstrap_external>:1021(exec_module) | 220 | 0.001 | 0.534 | 2.97 |
| <frozen importlib._bootstrap>:480(_call_with_frames_removed) | 615 | 0.003 | 0.532 | 4.10 |
| qubes/vm/qubesvm.py:1172(libvirt_domain) | 103,326 | 0.021 | 0.521 | 0.20 |
| qubes/app.py:837(__getitem__) | 7,580 | 0.054 | 0.480 | 7.17 |
| qubes/app.py:138(wrapper) | 1,603 | 0.003 | 0.476 | 1.93 |
| libvirt.py:5150(lookupByUUID) | 1,599 | 0.003 | 0.469 | 1.68 |
| ~:0(<built-in method libvirtmod.virDomainLookupByUUID>) | 1,599 | 0.355 | 0.463 | 221.99 |
| ~:0(<built-in method builtins.isinstance>) | 2,803,994 | 0.382 | 0.387 | 0.14 |
| importlib/metadata/__init__.py:999(entry_points) | 20 | 0.002 | 0.362 | 81.15 |
| importlib/metadata/__init__.py:1008(<genexpr>) | 2,720 | 0.002 | 0.352 | 0.71 |
| ~:0(<built-in method builtins.any>) | 22,954 | 0.028 | 0.332 | 1.23 |
| asyncio/events.py:87(_run) | 3,460 | 0.002 | 0.332 | 0.48 |
| ~:0(<method 'run' of '_contextvars.Context' objects>) | 3,460 | 0.003 | 0.330 | 0.73 |
| qubes/app.py:802(add) | 316 | 0.001 | 0.305 | 2.43 |
| qubes/app.py:871(__contains__) | 634 | 0.001 | 0.304 | 1.23 |
| qubes/app.py:872(<genexpr>) | 100,177 | 0.085 | 0.291 | 0.85 |

## by number of calls (pr1046)

| function | calls | own s | cumulative s | us per call (own) |
|---|---|---|---|---|
| ~:0(<built-in method builtins.isinstance>) | 2,803,994 | 0.382 | 0.387 | 0.14 |
| ~:0(<built-in method builtins.getattr>) | 2,242,825 | 0.377 | 0.727 | 0.17 |
| qubes/__init__.py:204(__get__) | 1,681,951 | 0.627 | 1.227 | 0.37 |
| ~:0(<method 'startswith' of 'str' objects>) | 680,187 | 0.069 | 0.069 | 0.10 |
| qubes/vm/qubesvm.py:1326(__lt__) | 391,545 | 0.217 | 1.039 | 0.55 |
| qubes/vm/__init__.py:316(__lt__) | 390,302 | 0.229 | 0.761 | 0.59 |
| qubes/__init__.py:221(get_default) | 202,702 | 0.057 | 0.233 | 0.28 |
| qubes/vm/mix/net.py:151(<lambda>) | 187,270 | 0.049 | 0.159 | 0.26 |
| uuid.py:243(__eq__) | 148,350 | 0.033 | 0.049 | 0.23 |
| qubes/app.py:178(offline_mode) | 105,561 | 0.009 | 0.009 | 0.08 |
| qubes/vm/qubesvm.py:1172(libvirt_domain) | 103,326 | 0.021 | 0.521 | 0.20 |
| qubes/vm/qubesvm.py:3065(is_running) | 101,118 | 0.041 | 0.647 | 0.41 |
| qubes/app.py:872(<genexpr>) | 100,177 | 0.085 | 0.291 | 0.85 |
| qubes/events.py:227(<genexpr>) | 48,311 | 0.014 | 0.014 | 0.29 |
| ~:0(<method 'get' of 'dict' objects>) | 47,011 | 0.009 | 0.009 | 0.18 |
| ~:0(<built-in method builtins.setattr>) | 42,070 | 0.008 | 0.093 | 0.20 |
| ~:0(<method 'append' of 'list' objects>) | 38,843 | 0.005 | 0.005 | 0.13 |
| ~:0(<method 'values' of 'dict' objects>) | 30,582 | 0.007 | 0.007 | 0.24 |
| ~:0(<built-in method builtins.len>) | 29,460 | 0.004 | 0.005 | 0.15 |
| selectors.py:219(_fileobj_lookup) | 24,560 | 0.008 | 0.019 | 0.34 |
| selectors.py:21(_fileobj_to_fd) | 24,560 | 0.008 | 0.011 | 0.33 |
| ~:0(<built-in method builtins.any>) | 22,954 | 0.028 | 0.332 | 1.23 |
| ~:0(<built-in method __new__ of type object at 0x73a987b0eec0>) | 21,737 | 0.008 | 0.009 | 0.38 |
| ~:0(<built-in method posix.fspath>) | 20,038 | 0.003 | 0.003 | 0.15 |
| ~:0(<built-in method builtins.vars>) | 18,642 | 0.004 | 0.004 | 0.20 |
| ~:0(<built-in method builtins.id>) | 18,213 | 0.002 | 0.002 | 0.10 |
| ~:0(<built-in method sys.intern>) | 17,025 | 0.004 | 0.004 | 0.25 |
| qubes/__init__.py:718(<genexpr>) | 16,736 | 0.002 | 0.002 | 0.11 |
| copy.py:119(deepcopy) | 14,758 | 0.013 | 0.027 | 0.90 |
| ~:0(<method 'update' of 'dict' objects>) | 14,185 | 0.005 | 0.005 | 0.36 |

## cheap but called at least 10,000 times, by own time (pr1046)

| function | calls | own s | cumulative s | us per call (own) |
|---|---|---|---|---|
| qubes/__init__.py:204(__get__) | 1,681,951 | 0.627 | 1.227 | 0.37 |
| ~:0(<built-in method builtins.isinstance>) | 2,803,994 | 0.382 | 0.387 | 0.14 |
| ~:0(<built-in method builtins.getattr>) | 2,242,825 | 0.377 | 0.727 | 0.17 |
| qubes/vm/__init__.py:316(__lt__) | 390,302 | 0.229 | 0.761 | 0.59 |
| qubes/vm/qubesvm.py:1326(__lt__) | 391,545 | 0.217 | 1.039 | 0.55 |
| qubes/app.py:872(<genexpr>) | 100,177 | 0.085 | 0.291 | 0.85 |
| ~:0(<method 'startswith' of 'str' objects>) | 680,187 | 0.069 | 0.069 | 0.10 |
| qubes/__init__.py:221(get_default) | 202,702 | 0.057 | 0.233 | 0.28 |
| qubes/vm/mix/net.py:151(<lambda>) | 187,270 | 0.049 | 0.159 | 0.26 |
| qubes/vm/qubesvm.py:3065(is_running) | 101,118 | 0.041 | 0.647 | 0.41 |
| uuid.py:243(__eq__) | 148,350 | 0.033 | 0.049 | 0.23 |
| ~:0(<built-in method builtins.any>) | 22,954 | 0.028 | 0.332 | 1.23 |
| qubes/vm/qubesvm.py:1172(libvirt_domain) | 103,326 | 0.021 | 0.521 | 0.20 |
| qubes/events.py:227(<genexpr>) | 48,311 | 0.014 | 0.014 | 0.29 |
| copy.py:119(deepcopy) | 14,758 | 0.013 | 0.027 | 0.90 |
| weakref.py:194(get) | 14,019 | 0.011 | 0.011 | 0.81 |
| asyncio/selector_events.py:260(_ensure_fd_no_transport) | 14,019 | 0.010 | 0.023 | 0.71 |
| selectors.py:69(get) | 14,030 | 0.009 | 0.024 | 0.65 |
| qubes/app.py:178(offline_mode) | 105,561 | 0.009 | 0.009 | 0.08 |
| ~:0(<method 'get' of 'dict' objects>) | 47,011 | 0.009 | 0.009 | 0.18 |
| ~:0(<built-in method builtins.setattr>) | 42,070 | 0.008 | 0.093 | 0.20 |
| selectors.py:219(_fileobj_lookup) | 24,560 | 0.008 | 0.019 | 0.34 |
| ~:0(<built-in method __new__ of type object at 0x73a987b0eec0>) | 21,737 | 0.008 | 0.009 | 0.38 |
| selectors.py:21(_fileobj_to_fd) | 24,560 | 0.008 | 0.011 | 0.33 |
| ~:0(<method 'values' of 'dict' objects>) | 30,582 | 0.007 | 0.007 | 0.24 |
| ~:0(<method 'append' of 'list' objects>) | 38,843 | 0.005 | 0.005 | 0.13 |
| ~:0(<method 'update' of 'dict' objects>) | 14,185 | 0.005 | 0.005 | 0.36 |
| libvirtaio.py:131(<genexpr>) | 14,010 | 0.005 | 0.005 | 0.35 |
| ~:0(<built-in method builtins.len>) | 29,460 | 0.004 | 0.005 | 0.15 |
| ~:0(<built-in method sys.intern>) | 17,025 | 0.004 | 0.004 | 0.25 |

## callers of metadata/__init__.py:\d+\(entry_points\) (pr1046)

   Ordered by: cumulative time
   List reduced from 2880 to 2 due to restriction <'metadata/__init__.py:\\d+\\(entry_points\\)'>

Function                                                                was called by...
                                                                            ncalls  tottime  cumtime
/usr/lib64/python3.13/importlib/metadata/__init__.py:999(entry_points)  <-      10    0.001    0.184  /usr/lib/python3.13/site-packages/qubes/api/admin.py:117(QubesAdminAPI)
                                                                                 1    0.000    0.018  /usr/lib/python3.13/site-packages/qubes/ext/__init__.py:67(get_extensions)
                                                                                 1    0.000    0.016  /usr/lib/python3.13/site-packages/qubes/ext/admin.py:56(AdminExtension)
                                                                                 8    0.001    0.144  /usr/lib/python3.13/site-packages/qubes/utils.py:162(get_entry_point_one)
/usr/lib64/python3.13/importlib/metadata/__init__.py:488(entry_points)  <-    2700    0.003    0.183  /usr/lib64/python3.13/importlib/metadata/__init__.py:1008(<genexpr>)



## callers of app.py:\d+\(vms\) (pr1046)

   Ordered by: cumulative time
   List reduced from 2880 to 1 due to restriction <'app.py:\\d+\\(vms\\)'>

Function                                                 was called by...
                                                             ncalls  tottime  cumtime
/usr/lib/python3.13/site-packages/qubes/app.py:791(vms)  <-     306    0.000    0.288  /usr/lib/python3.13/site-packages/qubes/app.py:837(__getitem__)
                                                                  2    0.000    0.002  /usr/lib/python3.13/site-packages/qubes/app.py:1431(_migrate_global_properties)
                                                                  2    0.000    0.002  /usr/lib/python3.13/site-packages/qubes/app.py:1464(load)
                                                                  1    0.000    0.001  /usr/lib/python3.13/site-packages/qubes/app.py:1533(__xml__)
                                                                  1    0.000    0.001  /usr/lib/python3.13/site-packages/qubes/app.py:1896(stop_storage)
                                                                316    0.000    0.275  /usr/lib/python3.13/site-packages/qubes/ext/block.py:367(get_device_attachments)
                                                                  2    0.000    0.002  /usr/lib/python3.13/site-packages/qubes/vm/mix/dvmtemplate.py:53(dispvms)
                                                                611    0.001    0.528  /usr/lib/python3.13/site-packages/qubes/vm/mix/net.py:258(connected_vms)
                                                                  1    0.000    0.001  {built-in method builtins.sorted}



## callers of qubes/__init__.py:\d+\(get_default\) (pr1046)

   Ordered by: cumulative time
   List reduced from 2880 to 1 due to restriction <'qubes/__init__.py:\\d+\\(get_default\\)'>

Function                                                              was called by...
                                                                          ncalls  tottime  cumtime
/usr/lib/python3.13/site-packages/qubes/__init__.py:221(get_default)  <- 202702/198609    0.057    0.233  /usr/lib/python3.13/site-packages/qubes/__init__.py:204(__get__)



## callers of mix/net.py:\d+\(connected_vms\) (pr1046)

   Ordered by: cumulative time
   List reduced from 2880 to 1 due to restriction <'mix/net.py:\\d+\\(connected_vms\\)'>

Function                                                                  was called by...
                                                                              ncalls  tottime  cumtime
/usr/lib/python3.13/site-packages/qubes/vm/mix/net.py:258(connected_vms)  <-     916    0.028    1.027  /usr/lib/python3.13/site-packages/qubes/app.py:888(get_vms_connected_to)



## callers of app.py:\d+\(get_vms_connected_to\) (pr1046)

   Ordered by: cumulative time
   List reduced from 2880 to 1 due to restriction <'app.py:\\d+\\(get_vms_connected_to\\)'>

Function                                                                  was called by...
                                                                              ncalls  tottime  cumtime
/usr/lib/python3.13/site-packages/qubes/app.py:888(get_vms_connected_to)  <-     306    0.002    1.433  /usr/lib/python3.13/site-packages/qubes/vm/mix/net.py:288(on_domain_load_netvm_loop_check)



## callers of traceback.py:\d+\(extract_stack\) (pr1046)

   Ordered by: cumulative time
   List reduced from 2880 to 1 due to restriction <'traceback.py:\\d+\\(extract_stack\\)'>

Function                                               was called by...
                                                           ncalls  tottime  cumtime
/usr/lib64/python3.13/traceback.py:249(extract_stack)  <-       1    0.000    0.001  /usr/lib/python3.13/site-packages/qubes/app.py:1363(__init__)


