<details><summary>Before: release4.3 a1bc31ab, sphinx-build output</summary>

```
# Fedora 41 container: python3-sphinx 7.3.7, graphviz 12.1.0, qubes-core-dom0 build deps;
# PYTHONPATH = the tree + qrexec Python package from qubes-core-qrexec release4.3
$ git archive a1bc31ab89204764f3124dc09e092e6e95d0c1dc | tar x -C <dir>; cd <dir>
$ sphinx-build -b html -q doc doc/_build/html
doc/index.rst:13: WARNING: toctree contains reference to nonexisting document 'qubes-api'
doc/index.rst:31: WARNING: toctree contains reference to nonexisting document 'autoxml'
qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:8: ERROR: Unexpected indentation.
qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:9: WARNING: Block quote ends without a blank line; unexpected unindent.
qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:11: WARNING: Definition list ends without a blank line; unexpected unindent.
qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:11: ERROR: Malformed table.
No bottom table border found.

=============== ========================================================

FIXME: graph below may be incomplete and wrong. Click on method name to
see its documentation.

.. graphviz::

    digraph {
        node [fontname="sans-serif"];
        edge [fontname="mono"];


        Halted;
        NA;
        Dying;
        Crashed;
        Transient;
        Halting;
        Running;
        Paused [color=gray75 fontcolor=gray75];
        Suspended;

        NA -> Halted;
        Halted -> NA [constraint=false];

        Halted -> Transient
            [xlabel="start()" URL="#qubes.vm.qubesvm.QubesVM.start"];
        Transient -> Running;

        Running -> Halting
            [xlabel="shutdown()"
                URL="#qubes.vm.qubesvm.QubesVM.shutdown"
                constraint=false];
        Halting -> Dying -> Halted [constraint=false];

        /* cosmetic, invisible edges to put rank constraint */
        Dying -> Halting [style="invis"];
        Halting -> Transient [style="invis"];

        Running -> Halted
            [label="kill()"
                URL="#qubes.vm.qubesvm.QubesVM.kill"
                constraint=false];

        Running -> Crashed [constraint=false];
        Crashed -> Halted [constraint=false];

        Running -> Paused
            [label="pause()" URL="#qubes.vm.qubesvm.QubesVM.pause"
                color=gray75 fontcolor=gray75];
        Running -> Suspended
            [label="suspend()" URL="#qubes.vm.qubesvm.QubesVM.suspend"
                color=gray50 fontcolor=gray50];
        Paused -> Running
            [label="unpause()" URL="#qubes.vm.qubesvm.QubesVM.unpause"
                color=gray75 fontcolor=gray75];
        Suspended -> Running
            [label="resume()" URL="#qubes.vm.qubesvm.QubesVM.resume"
                color=gray50 fontcolor=gray50];

        Running -> Suspended
            [label="suspend()" URL="#qubes.vm.qubesvm.QubesVM.suspend"];
        Suspended -> Running
            [label="resume()" URL="#qubes.vm.qubesvm.QubesVM.resume"];


        { rank=source; Halted NA };
        { rank=same; Transient Halting };
        { rank=same; Crashed Dying };
        { rank=sink; Paused Suspended };
    }

.. seealso::

    http://wiki.libvirt.org/page/VM_lifecycle
        Description of VM life cycle from the point of view of libvirt.

    https://libvirt.org/html/libvirt-libvirt-domain.html#virDomainState
        Libvirt's enum describing precise state of a domain.
```

</details>

<details><summary>After: PR head ac008e38, sphinx-build output</summary>

```
# Fedora 41 container: python3-sphinx 7.3.7, graphviz 12.1.0, qubes-core-dom0 build deps;
# PYTHONPATH = the tree + qrexec Python package from qubes-core-qrexec release4.3
$ git archive ac008e381e6dec59fb3755924b2dbf393bcafd9c | tar x -C <dir>; cd <dir>
$ sphinx-build -b html -q doc doc/_build/html
doc/index.rst:13: WARNING: toctree contains reference to nonexisting document 'qubes-api'
doc/index.rst:31: WARNING: toctree contains reference to nonexisting document 'autoxml'
```

</details>

