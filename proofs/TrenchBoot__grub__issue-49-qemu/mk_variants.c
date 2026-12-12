#include <elf.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static unsigned char *slurp(const char *path, size_t *sz) {
  FILE *f = fopen(path, "rb");
  if (!f) { perror(path); exit(1); }
  fseek(f, 0, SEEK_END);
  *sz = (size_t)ftell(f);
  fseek(f, 0, SEEK_SET);
  unsigned char *buf = malloc(*sz + 0x2000);
  if (fread(buf, 1, *sz, f) != *sz) exit(1);
  fclose(f);
  return buf;
}

static void spit(const char *path, const void *buf, size_t sz) {
  FILE *f = fopen(path, "wb");
  if (!f || fwrite(buf, 1, sz, f) != sz) { perror(path); exit(1); }
  fclose(f);
}

int main(int argc, char **argv) {
  if (argc != 4) return 1;
  size_t sz = 0;
  unsigned char *base = slurp(argv[1], &sz);

  /* Variant (b): p_filesz > p_memsz on PT_LOAD[1] (p_memsz=0x1000, p_filesz=0x2000).
   * Place PT_LOAD[1] file data at end of file (8 KiB: first 4 KiB normal, second 4 KiB marker 0x42 / "OVERFLOW_B_FILESZ_GT_MEMSZ!!____"). */
  {
    unsigned char *b = malloc(sz + 0x4000);
    memcpy(b, base, sz);
    Elf32_Ehdr *eh = (Elf32_Ehdr *)b;
    Elf32_Phdr *ph = (Elf32_Phdr *)(b + eh->e_phoff);
    size_t off = (sz + 0xfff) & ~(size_t)0xfff;
    memset(b + sz, 0, off - sz);
    const char *pat0 = "SEG1_IN_BOUNDS_DATA_111111111111";
    const char *pat1 = "OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB";
    for (size_t i = 0; i < 0x1000; i += 32) memcpy(b + off + i, pat0, 32);
    for (size_t i = 0; i < 0x1000; i += 32) memcpy(b + off + 0x1000 + i, pat1, 32);
    ph[1].p_offset = (Elf32_Off)off;
    ph[1].p_filesz = 0x2000;
    ph[1].p_memsz  = 0x1000;
    spit(argv[2], b, off + 0x2000);
    free(b);
  }

  /* Variant (c): wrapping 32-bit range on PT_LOAD[1]:
   * p_paddr = 0x04001000, p_memsz = 0xfc000000 (0x04001000 + 0xfc000000 == 0x00001000 < p_paddr in 32-bit),
   * p_filesz = 0x1000 (<= p_memsz). Fill PT_LOAD[1] file data with marker "OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC". */
  {
    unsigned char *c = malloc(sz + 0x1000);
    memcpy(c, base, sz);
    Elf32_Ehdr *eh = (Elf32_Ehdr *)c;
    Elf32_Phdr *ph = (Elf32_Phdr *)(c + eh->e_phoff);
    const char *patc = "OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC";
    for (size_t i = 0; i < 0x1000; i += 32) memcpy(c + ph[1].p_offset + i, patc, 32);
    ph[1].p_filesz = 0x1000;
    ph[1].p_memsz  = 0xfc000000u;
    spit(argv[3], c, sz);
    free(c);
  }
  free(base);
  return 0;
}
