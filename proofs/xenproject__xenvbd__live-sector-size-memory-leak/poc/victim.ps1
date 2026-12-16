param([int]$Minutes = 25, [string]$Dir = 'C:\sgtest')
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force $Dir | Out-Null
Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
public static class SgVictim {
    [DllImport("kernel32.dll", SetLastError=true)] static extern IntPtr VirtualAlloc(IntPtr a, UIntPtr sz, uint t, uint p);
    [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern IntPtr CreateFile(string n, uint acc, uint share, IntPtr sa, uint disp, uint flags, IntPtr tmpl);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool WriteFile(IntPtr h, IntPtr buf, uint n, out uint w, IntPtr ov);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool CloseHandle(IntPtr h);
    const int Line = 64;
    static IntPtr At(IntPtr b, long off) { return new IntPtr(b.ToInt64() + off); }
    static byte[] Expected(long i) {
        return Encoding.ASCII.GetBytes(string.Format("TEST-VICTIM-SECRET-{0:D12}-in-another-process-memory-01234\n", i));
    }
    public static void Run(int minutes, string dir) {
        long size = 256L << 20;
        IntPtr buf = VirtualAlloc(IntPtr.Zero, (UIntPtr)size, 0x3000, 0x04);
        if (buf == IntPtr.Zero) throw new Exception("VirtualAlloc " + Marshal.GetLastWin32Error());
        for (long i = 0; i < size / Line; i++) Marshal.Copy(Expected(i), 0, At(buf, i * Line), Line);
        string log = Path.Combine(dir, "victim.log");
        File.AppendAllText(log, DateTime.UtcNow.ToString("o") + " VICTIM_READY bytes=" + size + " pid=" + System.Diagnostics.Process.GetCurrentProcess().Id + "\n");
        DateTime end = DateTime.UtcNow.AddMinutes(minutes);
        string target = Path.Combine(dir, "victim.bin");
        int pass = 0;
        while (DateTime.UtcNow < end) {
            IntPtr h = CreateFile(target, 0x40000000, 0, IntPtr.Zero, 2, 0x20000000 | 0x80000000, IntPtr.Zero);
            if (h == (IntPtr)(-1)) throw new Exception("CreateFile " + Marshal.GetLastWin32Error());
            for (long off = 0; off < size; off += 1 << 20) {
                uint w;
                if (!WriteFile(h, At(buf, off), 1 << 20, out w, IntPtr.Zero)) throw new Exception("WriteFile " + Marshal.GetLastWin32Error());
            }
            CloseHandle(h);
            pass++;
            long bad = 0; long firstBad = -1; string sample = "";
            byte[] got = new byte[Line];
            for (long i = 0; i < size / Line; i++) {
                Marshal.Copy(At(buf, i * Line), got, 0, Line);
                byte[] exp = Expected(i);
                bool same = true;
                for (int k = 0; k < Line; k++) if (got[k] != exp[k]) { same = false; break; }
                if (!same) {
                    if (firstBad < 0) { firstBad = i * Line; sample = Encoding.ASCII.GetString(got).Replace("\n", "\\n").Replace("\0", "\\0"); }
                    bad++;
                }
            }
            File.AppendAllText(log, DateTime.UtcNow.ToString("o") + " VICTIM_PASS " + pass + " corrupted_lines=" + bad + (bad > 0 ? " first_offset=" + firstBad + " sample=" + sample : "") + "\n");
            Thread.Sleep(200);
        }
        File.AppendAllText(log, DateTime.UtcNow.ToString("o") + " VICTIM_EXIT passes=" + pass + "\n");
    }
}
'@
[SgVictim]::Run($Minutes, $Dir)
