/*
 * Checks parse() from meminfo-writer.c. Build it with the address and
 * undefined behaviour sanitizers, so that a read past the end of the buffer
 * or an unaligned load fails the test.
 */
#ifdef NDEBUG
/* without assertions this test program would not test anything */
# error "meminfo-writer-test does not work without assertions."
#endif
#include <assert.h>

#define main meminfo_writer_main
#include "meminfo-writer.c"
#undef main

/* Returns the used memory that parse() reports for the given text. */
static long long used_mem(const char *text)
{
	char *buf = strdup(text); /* exact size, so a read past the end is caught */
	long long ret = -1;
	UsedMem *used;

	assert(buf != NULL);
	prev_used_mem = 0;
	prev_used_swap = -1;
	used_mem_change_threshold = 1;
	used_swap_change_threshold = 1;
	used = parse(buf, NULL);
	assert(used != NULL);
	if (used->mem)
		ret = atoll(used->mem);
	free(used);
	free(buf);
	return ret;
}

int main(void)
{
	/* a line without "kB" must not shift the lines after it */
	assert(used_mem(
		"MemTotal:        4000000 kB\n"
		"MemFree:         1000000 kB\n"
		"Buffers:          100000 kB\n"
		"Cached:           500000 kB\n"
		"HugePages_Total:       0\n"
		"SwapTotal:       2000000 kB\n"
		"SwapFree:        1500000 kB\n") == 2900000);
	/* all keys present, nothing after the last one */
	assert(used_mem(
		"MemTotal:        4000000 kB\n"
		"MemFree:         1000000 kB\n"
		"Buffers:          100000 kB\n"
		"Cached:           500000 kB\n"
		"SwapTotal:       2000000 kB\n"
		"SwapFree:        1500000 kB\n") == 2900000);
	/* no swap lines at all */
	assert(used_mem(
		"MemTotal:        4000000 kB\n"
		"MemFree:         1000000 kB\n"
		"Buffers:          100000 kB\n"
		"Cached:           500000 kB\n") == 2400000);
	/* the last line has no value and no newline */
	assert(used_mem(
		"MemTotal:        4000000 kB\n"
		"MemFree:         1000000 kB\n"
		"Buffers:          100000 kB\n"
		"Cached:           500000 kB\n"
		"SwapFree:") == 2400000);
	/* the last line has no newline */
	assert(used_mem(
		"MemTotal:        4000000 kB\n"
		"MemFree:         1000000 kB\n"
		"Buffers:          100000 kB\n"
		"Cached:           500000 kB\n"
		"SwapTotal:       2000000 kB\n"
		"SwapFree:        1500000 kB") == 2900000);
	assert(used_mem("") == 0);
	puts("ok: parse() handles every meminfo text");
	return 0;
}
