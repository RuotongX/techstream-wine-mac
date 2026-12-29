/* Triggers WineHQ bug 60034: rewrite code that already ran, then make a system call.
   Under Rosetta with Wine's stock wow64cpu.dll this dies after the first few lines. */
#include <windows.h>
#include <stdio.h>
int main(void)
{
    unsigned char *page; int bad = 0;
    setvbuf(stdout, NULL, _IONBF, 0);
    page = VirtualAlloc(0, 4096, MEM_COMMIT, PAGE_EXECUTE_READWRITE);
    for (int i = 0; i < 20000; i++)
    {
        unsigned char *p = page + (i % 200) * 16;
        p[0] = 0xb8; *(DWORD *)(p + 1) = i; p[5] = 0xc3;
        FlushInstructionCache(GetCurrentProcess(), p, 6);
        if (((int (*)(void))p)() != i) bad++;
        Sleep(0);
        if (i < 3 || i % 5000 == 4999) printf("%d ok\n", i);
    }
    printf("done, wrong results %d\n", bad);
    return bad != 0;
}
