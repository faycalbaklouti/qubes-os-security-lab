The API documentation of the 4.3 branch shows four of the nine power states of a qube as plain text, without their table and the "See also" box. Sphinx reports "Unexpected indentation" and "Malformed table. No bottom table border found." for the `get_power_state()` docstring.

The `release4.3` cherry-pick of #1008 dropped the table header and five rows. On `main` the same commit leaves this docstring intact, so the fix is for `release4.3` only. The nine lines are back as they were before the cherry-pick.

I built the documentation of `release4.3` at 4.3.55 with Sphinx 9.2.0, without the PR, with it merged and with the merge undone ([test record](PROOF_URL)). Without the PR, the build reports both errors and the entry has no table. With the PR, it reports nothing for this docstring, and the entry has a table of ten rows, the header and nine states. The [Read the Docs build](https://app.readthedocs.org/projects/qubes-core-admin/builds/36592482/) of this PR prints nothing for this docstring either. It still fails on a warning that `release4.3` has without the PR. The index there lists a `qubes-api` page, which exists only on `main`.

<details><summary>Sphinx 9.2.0 on release4.3 at 4.3.55: without the PR, merged, merge undone</summary>

```text
# Sphinx HTML build of doc/ on release4.3: without the PR, merged, merge undone. 2026-12-14T15:55:09Z
# container: Fedora 41, Sphinx 9.2.0 docutils 0.23.1; no graphviz dot in the container, so the graph is not drawn in any arm
# $ python3 -m sphinx -b html -q -d <doctrees> doc <html>

--- arm 1: release4.3 d092db8b (before)
sphinx exit=0
messages total: 7
messages for get_power_state:
4:/w/r43/qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:8: ERROR: Unexpected indentation. [docutils]
5:/w/r43/qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:9: WARNING: Block quote ends without a blank line; unexpected unindent. [docutils]
6:/w/r43/qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:11: WARNING: Definition list ends without a blank line; unexpected unindent. [docutils]
7:/w/r43/qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:11: ERROR: Malformed table.
8-No bottom table border found.
9-
(end)
rendered entry: tables 0 rows 0 graph False seealso False
--- arm 2: d092db8b merged with PR head ac008e38 (after)
Automatic merge went well; stopped before committing as requested
 qubes/vm/qubesvm.py | 9 +++++++++
 1 file changed, 9 insertions(+)
sphinx exit=0
messages total: 3
messages for get_power_state:
(end)
rendered entry: tables 1 rows 10 graph False seealso True
--- arm 3: merge undone (reverted)
status lines: 0 head d092db8b
sphinx exit=0
messages total: 7
messages for get_power_state:
4:/w/r43/qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:8: ERROR: Unexpected indentation. [docutils]
5:/w/r43/qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:9: WARNING: Block quote ends without a blank line; unexpected unindent. [docutils]
6:/w/r43/qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:11: WARNING: Definition list ends without a blank line; unexpected unindent. [docutils]
7:/w/r43/qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:11: ERROR: Malformed table.
8-No bottom table border found.
9-
(end)
rendered entry: tables 0 rows 0 graph False seealso False
--- all messages left in arm 2 (the same three are in arm 1 and arm 3):
/w/r43/doc/index.rst:13: WARNING: toctree contains reference to nonexisting document 'qubes-api' [toc.not_readable]
/w/r43/doc/index.rst:31: WARNING: toctree contains reference to nonexisting document 'autoxml' [toc.not_readable]
WARNING: dot command 'dot' cannot be run (needed for graphviz output), check the graphviz_dot setting
```

</details>

<details><summary>docutils on the docstring alone, and the merge check</summary>

```text
# PR 1018: docutils on the docstring alone, and the merge check. 2026-12-14T15:46:56Z, Fedora 41 container (python 3.13.9, docutils 0.23.1)
$ git diff --stat 16d5a733 pr/1018 -- qubes/vm/qubesvm.py   (empty = the file at the PR head is byte-identical to the file before the cherry-pick)
exit=0 lines=0
$ git diff --numstat a1bc31ab^ a1bc31ab -- qubes/vm/qubesvm.py
0	9	qubes/vm/qubesvm.py
$ git diff --numstat a1bc31ab pr/1018
9	0	qubes/vm/qubesvm.py
$ git rev-parse pr/1018 pr/1018^{tree} origin/release4.3
ac008e381e6dec59fb3755924b2dbf393bcafd9c
26666fb75658a31a8c70ff140c6c430d47ffd158
d092db8bd99f77b08eefa6e63e39b3313c26db34
$ git merge-tree --write-tree origin/release4.3 pr/1018
93bc0a2889b3cc8112093a4265c8e12aa897f848
merge-tree exit=0
--- arm 1: release4.3 tip d092db8b (before)
tables: 0 rows: 0
docutils messages about the table: ['<string>:8: (ERROR/3) Unexpected indentation.', '<string>:11: (ERROR/3) Malformed table.', 'No bottom table border found.']
--- arm 2: release4.3 tip merged with the PR head ac008e38 (after)
Auto-merging qubes/vm/qubesvm.py
Automatic merge went well; stopped before committing as requested
M  qubes/vm/qubesvm.py
 qubes/vm/qubesvm.py | 9 +++++++++
 1 file changed, 9 insertions(+)
tables: 1 rows: 10
docutils messages about the table: []
module parses
module imports; docstring lines: 98
--- arm 3: merge aborted, release4.3 tip again (reverted)
status lines after abort: 0
d092db8b
tables: 0 rows: 0
docutils messages about the table: ['<string>:8: (ERROR/3) Unexpected indentation.', '<string>:11: (ERROR/3) Malformed table.', 'No bottom table border found.']
```

</details>

<details><summary>Read the Docs build 36592482 of the PR head</summary>

```text
# Read the Docs build 36592482 (PR 1018 head ac008e38), last command
$ python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . $READTHEDOCS_OUTPUT/html
exit 1

Running Sphinx v9.0.4
loading translations [en]... done
making output directory... done
Converting `source_suffix = '.rst'` to `source_suffix = {'.rst': 'restructuredtext'}`.
[autosummary] generating autosummary for: autoxml.rst, index.rst, libvirt.rst, manpages/index.rst, manpages/qubes-create.rst, manpages/qubesd-query.rst, qubes-backup.rst, qubes-devices.rst, qubes-dochelpers.rst, qubes-events.rst, ..., qubes-tools/index.rst, qubes-tools/qmemmand.rst, qubes-vm/adminvm.rst, qubes-vm/appvm.rst, qubes-vm/dispvm.rst, qubes-vm/index.rst, qubes-vm/qubesvm.rst, qubes-vm/remotevm.rst, qubes-vm/templatevm.rst, qubes.rst
loading intersphinx inventory 'python' from http://docs.python.org/objects.inv ...
loading intersphinx inventory 'qubes-doc' from https://doc.qubes-os.org/en/latest/objects.inv ...
loading intersphinx inventory 'core-admin-client' from https://dev.qubes-os.org/projects/core-admin-client/en/latest/objects.inv ...
loading intersphinx inventory 'core-qrexec' from https://dev.qubes-os.org/projects/qubes-core-qrexec/en/stable/objects.inv ...
intersphinx inventory has moved: http://docs.python.org/objects.inv -> https://docs.python.org/3/objects.inv
intersphinx inventory has moved: https://dev.qubes-os.org/projects/qubes-core-qrexec/en/stable/objects.inv -> https://doc.qubes-os.org/projects/core-qrexec/en/stable/objects.inv
intersphinx inventory has moved: https://dev.qubes-os.org/projects/core-admin-client/en/latest/objects.inv -> https://doc.qubes-os.org/projects/core-admin-client/en/latest/objects.inv
building [mo]: targets for 0 po files that are out of date
writing output... 
building [html]: targets for 26 source files that are out of date
updating environment: [new config] 26 added, 0 changed, 0 removed
reading sources... [  4%] autoxml
reading sources... [  8%] index
reading sources... [ 12%] libvirt
reading sources... [ 15%] manpages/index
reading sources... [ 19%] manpages/qubes-create
reading sources... [ 23%] manpages/qubesd-query
reading sources... [ 27%] qubes
reading sources... [ 31%] qubes-backup
reading sources... [ 35%] qubes-devices
reading sources... [ 38%] qubes-dochelpers
reading sources... [ 42%] qubes-events
reading sources... [ 46%] qubes-exc
reading sources... [ 50%] qubes-ext
reading sources... [ 54%] qubes-features
reading sources... [ 58%] qubes-log
reading sources... [ 62%] qubes-storage
reading sources... [ 65%] qubes-tests
reading sources... [ 69%] qubes-tools/index
reading sources... [ 73%] qubes-tools/qmemmand
reading sources... [ 77%] qubes-vm/adminvm
reading sources... [ 81%] qubes-vm/appvm
reading sources... [ 85%] qubes-vm/dispvm
reading sources... [ 88%] qubes-vm/index
reading sources... [ 92%] qubes-vm/qubesvm
reading sources... [ 96%] qubes-vm/remotevm
reading sources... [100%] qubes-vm/templatevm

/home/docs/checkouts/qubes-core-admin/checkouts/1018/doc/index.rst:13: WARNING: toctree contains reference to nonexisting document 'qubes-api' [toc.not_readable]
looking for now-outdated files... none found
pickling environment... done
checking consistency... done
preparing documents... done
copying assets... 
copying static files... 
Writing evaluated template result to /home/docs/checkouts/qubes-core-admin/checkouts/1018/_readthedocs/html/_static/language_data.js
Writing evaluated template result to /home/docs/checkouts/qubes-core-admin/checkouts/1018/_readthedocs/html/_static/basic.css
Writing evaluated template result to /home/docs/checkouts/qubes-core-admin/checkouts/1018/_readthedocs/html/_static/documentation_options.js
Writing evaluated template result to /home/docs/checkouts/qubes-core-admin/checkouts/1018/_readthedocs/html/_static/nature.css
copying static files: done
copying extra files... 
copying extra files: done
copying assets: done
writing output... [  4%] autoxml
writing output... [  8%] index
writing output... [ 12%] libvirt
writing output... [ 15%] manpages/index
writing output... [ 19%] manpages/qubes-create
Checking arguments for 'qubes-create'
writing output... [ 23%] manpages/qubesd-query
Checking arguments for 'qubesd-query'
writing output... [ 27%] qubes
writing output... [ 31%] qubes-backup
writing output... [ 35%] qubes-devices
writing output... [ 38%] qubes-dochelpers
writing output... [ 42%] qubes-events
writing output... [ 46%] qubes-exc
writing output... [ 50%] qubes-ext
writing output... [ 54%] qubes-features
writing output... [ 58%] qubes-log
writing output... [ 62%] qubes-storage
writing output... [ 65%] qubes-tests
writing output... [ 69%] qubes-tools/index
writing output... [ 73%] qubes-tools/qmemmand
writing output... [ 77%] qubes-vm/adminvm
writing output... [ 81%] qubes-vm/appvm
writing output... [ 85%] qubes-vm/dispvm
writing output... [ 88%] qubes-vm/index
writing output... [ 92%] qubes-vm/qubesvm
writing output... [ 96%] qubes-vm/remotevm
writing output... [100%] qubes-vm/templatevm

generating indices... genindex py-modindex done
highlighting module code... [  3%] qubes
highlighting module code... [  6%] qubes.app
highlighting module code... [  9%] qubes.backup
highlighting module code... [ 12%] qubes.devices
highlighting module code... [ 16%] qubes.dochelpers
highlighting module code... [ 19%] qubes.events
highlighting module code... [ 22%] qubes.exc
highlighting module code... [ 25%] qubes.ext
highlighting module code... [ 28%] qubes.ext.admin
highlighting module code... [ 31%] qubes.ext.block
highlighting module code... [ 34%] qubes.ext.core_features
highlighting module code... [ 38%] qubes.ext.custom_persist
highlighting module code... [ 41%] qubes.ext.gui
highlighting module code... [ 44%] qubes.ext.pci
highlighting module code... [ 47%] qubes.ext.r3compatibility
highlighting module code... [ 50%] qubes.ext.services
highlighting module code... [ 53%] qubes.ext.vm_config
highlighting module code... [ 56%] qubes.features
highlighting module code... [ 59%] qubes.log
highlighting module code... [ 62%] qubes.storage
highlighting module code... [ 66%] qubes.tests
highlighting module code... [ 69%] qubes.tools
highlighting module code... [ 72%] qubes.tools.qmemmand
highlighting module code... [ 75%] qubes.vm
highlighting module code... [ 78%] qubes.vm.adminvm
highlighting module code... [ 81%] qubes.vm.appvm
highlighting module code... [ 84%] qubes.vm.dispvm
highlighting module code... [ 88%] qubes.vm.mix.dvmtemplate
highlighting module code... [ 91%] qubes.vm.mix.net
highlighting module code... [ 94%] qubes.vm.qubesvm
highlighting module code... [ 97%] qubes.vm.remotevm
highlighting module code... [100%] qubes.vm.templatevm

writing additional pages... search done
copying images... [100%] loading.svg

dumping search index in English (code: en)... done
dumping object inventory... done
build finished with problems, 1 warning (with warnings treated as errors).
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5.

Written with AI assistance.
