import pathlib
p = pathlib.Path('/srv/e2e/if1/build/cac/qubesadmin/tests/tools/qvm_device.py')
s = p.read_text()
start = s.index('<<<<<<< HEAD\n')
mid = s.index('=======\n', start)
end = s.index('>>>>>>> a266483', mid)
end_line = s.index('\n', end) + 1
theirs = s[mid + len('=======\n'):end]
t6 = theirs.index('    def test_006_fixed_device_class_parser(self):')
t7 = theirs.index('    def test_007_list_assignments_of_other_vms(self):')
theirs = theirs[:t6] + theirs[t7:]
s = s[:start] + theirs + s[end_line:]
p.write_text(s)
print('markers left:', s.count('<<<<<<<'), s.count('======='), s.count('>>>>>>>'))
