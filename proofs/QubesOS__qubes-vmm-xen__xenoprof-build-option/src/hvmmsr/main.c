#include <xtf.h>

const char test_title[] = "HVM PMU event-select MSR read probe";

static const struct {
    uint32_t idx;
    const char *name;
} msrs[] = {
    { 0x186, "IA32_PERFEVTSEL0" },
    { 0x189, "IA32_PERFEVTSEL3" },
    { 0x18a, "IA32_PERFEVTSEL4" },
    { 0x18b, "IA32_PERFEVTSEL5" },
    { 0x18c, "IA32_PERFEVTSEL6" },
    { 0x18d, "IA32_PERFEVTSEL7" },
    { 0x18e, "IA32_PERFEVTSEL8" },
    { 0x0c1, "IA32_PMC0" },
    { 0x0c5, "IA32_PMC4" },
};

void test_main(void)
{
    unsigned int i;

    for ( i = 0; i < ARRAY_SIZE(msrs); i++ )
    {
        uint64_t val = 0;
        bool fault = rdmsr_safe(msrs[i].idx, &val);

        printk("MSR %#05x %-17s %s val=%#lx\n", msrs[i].idx, msrs[i].name,
               fault ? "#GP" : "read-ok", (unsigned long)val);
    }

    xtf_success(NULL);
}

/*
 * Local variables:
 * mode: C
 * c-file-style: "BSD"
 * c-basic-offset: 4
 * tab-width: 4
 * indent-tabs-mode: nil
 * End:
 */
