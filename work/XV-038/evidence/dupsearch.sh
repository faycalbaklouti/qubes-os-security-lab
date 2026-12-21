R=/srv/qubes-lab/runs/completion-20261212
TR=/srv/qubes-lab/tracker
excl='XF44-028[4-9]|XF44-029[1-5]|XV-038'
echo "#### X44-0284-01"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'x86_cpu_policy_lookup_deep_deps|deep_features' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'x86_cpu_policy_lookup_deep_deps|deep_features' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### PSR"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'psr_cos_ids|psr_alloc_cos|free_socket_resources|psr_free_cos|psr_cpu_fini' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'psr_cos_ids|psr_alloc_cos|free_socket_resources|psr_free_cos|psr_cpu_fini' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### X44-0289-01"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'vm_event_init_domain|EMULATE_EACH_REP|emulate_each_rep' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'vm_event_init_domain|EMULATE_EACH_REP|emulate_each_rep' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### X44-0289-02"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'vm_event_cleanup_domain|monitor_notification' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'vm_event_cleanup_domain|monitor_notification' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### X44-0289-03"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'emul\.read\.size|set_context_data|hvmemul_rep_outs_set_context|SET_EMUL_READ_DATA' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'emul\.read\.size|set_context_data|hvmemul_rep_outs_set_context|SET_EMUL_READ_DATA' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### X44-0291-01"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'notifier_call_chain|CPU_UP_CANCELED|pcursor' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'notifier_call_chain|CPU_UP_CANCELED|pcursor' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### X44-0292-01"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'get_next_variable_name|GetNextVariableName' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'get_next_variable_name|GetNextVariableName' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### X44-0293-01"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'hypfs-path-buffer|static char path\[|do_hypfs_op' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'hypfs-path-buffer|static char path\[|do_hypfs_op' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### X44-0293-02"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'dump_domains|vcpu_info_area' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'dump_domains|vcpu_info_area' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### X44-0294-01"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'cpupool_get_id' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'cpupool_get_id' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### X44-0294-02"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'cpupool_dir_getsize|hypfs_dynid_entry_size' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'cpupool_dir_getsize|hypfs_dynid_entry_size' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### X44-0294-03"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'OP_ADDCPU|cpupool_assign_cpu_locked|sched_get_opt_cpumask' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'OP_ADDCPU|cpupool_assign_cpu_locked|sched_get_opt_cpumask' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### X44-0294-04"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'cpupool_unassign_cpu_finish|cpu_disable_scheduler' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'cpupool_unassign_cpu_finish|cpu_disable_scheduler' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### X44-0294-05"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'free_cpu_rm_data|CPU_DOWN_FAILED|alloc_cpu_rm_data' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'free_cpu_rm_data|CPU_DOWN_FAILED|alloc_cpu_rm_data' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### X44-0295"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'unit_deassign|null_schedule|null_unit_insert|null_dump|null_dump_pcpu|pcpu_schedule_trylock' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'unit_deassign|null_schedule|null_unit_insert|null_dump|null_dump_pcpu|pcpu_schedule_trylock' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'
echo "#### CSCHED2DUMP"
echo "  tracker:"; grep -rIlE --exclude-dir=.git 'csched2_dump|rt_dump' $TR 2>/dev/null | head -25 | sed 's|^|    |'
echo "  lanes:"; grep -lE 'csched2_dump|rt_dump' $R/*/FINDINGS.md $R/*/VARIANTS.md $R/*/VERIFY.md 2>/dev/null | grep -vE "$excl" | head -25 | sed 's|^|    |'

