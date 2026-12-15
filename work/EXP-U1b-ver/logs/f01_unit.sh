#!/bin/sh
# Unit tests: new test against main code (expect failure) and fixed code (expect pass), plus full qvm_template/postprocess suites
cd /home/user/u1bver
rm -rf trees/main-test && cp -a trees/main trees/main-test
cp trees/fixed/qubesadmin/tests/tools/qvm_template.py trees/main-test/qubesadmin/tests/tools/qvm_template.py
echo "### boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname)"
echo "### main 9bd168a + new test only: test_012_extract_rpm_symlink"
cd trees/main-test && runuser -u user -- env PYTHONPATH=. python3 -m unittest qubesadmin.tests.tools.qvm_template.TC_00_qvm_template.test_012_extract_rpm_symlink 2>&1 | tail -15; cd ../..
echo "### fixed: test_012_extract_rpm_symlink"
cd trees/fixed && runuser -u user -- env PYTHONPATH=. python3 -m unittest qubesadmin.tests.tools.qvm_template.TC_00_qvm_template.test_012_extract_rpm_symlink 2>&1 | tail -5
echo "### fixed: full qvm_template + qvm_template_postprocess suites"
runuser -u user -- env PYTHONPATH=. python3 -m unittest qubesadmin.tests.tools.qvm_template qubesadmin.tests.tools.qvm_template_postprocess 2>&1 | tail -5
cd ../..
rm -rf trees/main-test
