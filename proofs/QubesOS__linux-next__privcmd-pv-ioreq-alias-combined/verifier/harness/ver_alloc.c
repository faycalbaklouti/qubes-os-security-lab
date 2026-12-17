#include <fcntl.h>
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/mman.h>
#include <unistd.h>

#define CHUNK (64UL << 20)
#define PAGE 4096UL
#define STANDIN 0x5345435245544430ULL

int main(int argc, char **argv)
{
	if (argc < 3)
		return 2;
	uint64_t target = strtoull(argv[1], NULL, 0);
	unsigned long max = strtoul(argv[2], NULL, 0) << 20;
	int pm = open("/proc/self/pagemap", O_RDONLY);
	if (pm < 0) {
		perror("pagemap");
		return 1;
	}
	for (unsigned long done = 0; done < max; done += CHUNK) {
		unsigned char *c = mmap(NULL, CHUNK, PROT_READ | PROT_WRITE,
					MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
		if (c == MAP_FAILED) {
			perror("mmap");
			return 1;
		}
		for (unsigned long o = 0; o < CHUNK; o += PAGE)
			c[o + PAGE - 1] = 0x5a;
		for (unsigned long o = 0; o < CHUNK; o += PAGE) {
			uint64_t ent;
			off_t idx = ((uintptr_t)(c + o) / PAGE) * sizeof(ent);
			if (pread(pm, &ent, sizeof(ent), idx) != sizeof(ent))
				continue;
			if (!(ent & (1ULL << 63)) || (ent & ((1ULL << 55) - 1)) != target)
				continue;
			const uint64_t *w = (const uint64_t *)(c + o);
			unsigned long nz = 0, match = 0;
			for (unsigned long i = 0; i < (PAGE - 8) / 8; i++) {
				nz += w[i] != 0;
				match += w[i] == STANDIN;
			}
			printf("GOT_TARGET_PFN %#" PRIx64 " after %lu MiB w0=%016" PRIx64 " w1=%016" PRIx64 " nonzero=%lu/511 standin=%lu/511\n",
			       target, (done + o) >> 20, w[0], w[1], nz, match);
			fflush(stdout);
			return 0;
		}
	}
	printf("TARGET_PFN_NOT_REACHED after %lu MiB\n", max >> 20);
	return 3;
}
