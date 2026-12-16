Title: When a disposable is killed an uncaught exception is raised

[How to file a helpful issue](https://www.qubes-os.org/doc/issue-tracking/)

### Qubes OS release
4.3




### Brief summary
When a disposable qube is killed the traceback for an uncaught QubesVMNotFoundError is displayed. This is seen in `qvm-run` and the qube




### Steps to reproduce
1. Run `qvm-run --dispvm -- sleep 1000`
2. Open qube manager
3. Select disposable created in step 1
4. Right click and select `Kill` from menu
5. Select Ok to kill
6. Look at output of `qvm-run`



### Expected behavior
No additional output.




### Actual behavior
A traceback is printed:
```
disp780: command failed with code: 255
Traceback (most recent call last):
  File "/usr/bin/qvm-run", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_run.py", line 466, in main
    dispvm.cleanup()
    ~~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 526, in cleanup
    self.kill()
    ~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 131, in kill
    self.qubesd_call(self._method_dest, "admin.vm.Kill")
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 96, in qubesd_call
    return self.app.qubesd_call(dest, method, arg, payload,
           ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload_stream)
        ^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 877, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.QubesVMNotFoundError: No such domain: 'disp780'


```

### Additional information






