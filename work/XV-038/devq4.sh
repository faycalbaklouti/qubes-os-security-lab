cd /srv/qubes-lab/repos/xen
git show f38e8cb85a --stat --format='%h %an %ad%n%s%n%n%b' --date=short | head -40
echo ----- diff
git show f38e8cb85a -- xen/common/sched/core.c | sed -n 1,60p
echo ----- devq free_cpu_rm_data
git show HEAD:xen/common/sched/core.c | grep -n -A8 '^void free_cpu_rm_data'
echo ----- devq cpupool cpu_callback DOWN_FAILED
git show HEAD:xen/common/sched/cpupool.c | grep -n -A10 'case CPU_DOWN_FAILED:'
echo ----- devq csched2_dump loop
git show HEAD:xen/common/sched/credit2.c | grep -n -A40 '^csched2_dump(const struct scheduler' | grep -n 'for_each_sched_unit\|read_lock\|unit_schedule_lock' 
echo ----- branches with fe13e27783
git cat-file -t fe13e27783 2>&1; git branch -a --contains f38e8cb85a 2>/dev/null | head; git tag --contains f38e8cb85a 2>/dev/null | head -3

