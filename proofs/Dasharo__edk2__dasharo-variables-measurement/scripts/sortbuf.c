#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <wchar.h>

typedef size_t UINTN;
typedef intptr_t INTN;
typedef uint8_t UINT8;
typedef uint16_t CHAR16;
typedef void VOID;
typedef INTN (*BASE_SORT_COMPARE)(const VOID *, const VOID *);
#define CopyMem(d, s, n) memcpy((d), (s), (n))

static VOID QuickSort(VOID *BufferToSort, const UINTN Count, const UINTN ElementSize,
		      BASE_SORT_COMPARE CompareFunction, VOID *BufferOneElement)
{
	VOID *Pivot;
	UINTN LoopCount;
	UINTN NextSwapLocation;

	if (Count < 2)
		return;
	NextSwapLocation = 0;
	Pivot = ((UINT8 *)BufferToSort + ((Count - 1) * ElementSize));
	for (LoopCount = 0; LoopCount < Count - 1; LoopCount++) {
		if (CompareFunction((VOID *)((UINT8 *)BufferToSort + ((LoopCount)*ElementSize)), Pivot) <= 0) {
			CopyMem(BufferOneElement, (UINT8 *)BufferToSort + (NextSwapLocation * ElementSize), ElementSize);
			CopyMem((UINT8 *)BufferToSort + (NextSwapLocation * ElementSize), (UINT8 *)BufferToSort + ((LoopCount)*ElementSize), ElementSize);
			CopyMem((UINT8 *)BufferToSort + ((LoopCount)*ElementSize), BufferOneElement, ElementSize);
			NextSwapLocation++;
		}
	}
	CopyMem(BufferOneElement, Pivot, ElementSize);
	CopyMem(Pivot, (UINT8 *)BufferToSort + (NextSwapLocation * ElementSize), ElementSize);
	CopyMem((UINT8 *)BufferToSort + (NextSwapLocation * ElementSize), BufferOneElement, ElementSize);
	if (NextSwapLocation >= 2)
		QuickSort(BufferToSort, NextSwapLocation, ElementSize, CompareFunction, BufferOneElement);
	if ((Count - NextSwapLocation - 1) >= 2)
		QuickSort((UINT8 *)BufferToSort + (NextSwapLocation + 1) * ElementSize, Count - NextSwapLocation - 1,
			  ElementSize, CompareFunction, BufferOneElement);
}

static INTN StrCmp16(const CHAR16 *a, const CHAR16 *b)
{
	while (*a && *a == *b) {
		a++;
		b++;
	}
	return (INTN)*a - (INTN)*b;
}

static INTN CompareVariableNames(const VOID *Buffer1, const VOID *Buffer2)
{
	return StrCmp16(*(CHAR16 *const *)Buffer1, *(CHAR16 *const *)Buffer2);
}

static CHAR16 *to16(const char *s)
{
	static CHAR16 pool[16][32];
	static int n;
	CHAR16 *d = pool[n++];
	for (int i = 0; s[i]; i++)
		d[i] = (CHAR16)s[i];
	return d;
}

int main(void)
{
	const char *names[] = {"UsbMassStorage", "NetworkBoot", "Ps2Controller", "OptionRomPolicy",
			       "LockBios", "SmmBwp", "MeSwitch"};
	CHAR16 *Names[7];
	UINTN NameCount = 7;
#ifdef FIXED
	CHAR16 *SortBuf;
#else
	CHAR16 SortBuf;
#endif

	for (UINTN i = 0; i < NameCount; i++)
		Names[i] = to16(names[i]);
	printf("sizeof(SortBuf)=%zu ElementSize=sizeof(*Names)=%zu\n", sizeof(SortBuf), sizeof(*Names));
	fflush(stdout);
	QuickSort(Names, NameCount, sizeof(*Names), CompareVariableNames, &SortBuf);
	for (UINTN i = 0; i < NameCount; i++) {
		printf("%zu:", i);
		for (CHAR16 *c = Names[i]; *c; c++)
			putchar((char)*c);
		putchar('\n');
	}
	printf("SORT_DONE\n");
	return 0;
}
