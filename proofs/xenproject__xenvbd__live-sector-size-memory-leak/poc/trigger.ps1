param([int]$Disk, [string]$Dir = 'C:\sgtest', [string]$Phase = 'write')
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
public static class SgTrigger {
    [DllImport("kernel32.dll", SetLastError=true)] static extern IntPtr VirtualAlloc(IntPtr a, UIntPtr sz, uint t, uint p);
    [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern IntPtr CreateFile(string n, uint acc, uint share, IntPtr sa, uint disp, uint flags, IntPtr tmpl);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool WriteFile(IntPtr h, IntPtr buf, uint n, out uint w, IntPtr ov);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool ReadFile(IntPtr h, IntPtr buf, uint n, out uint r, IntPtr ov);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool SetFilePointerEx(IntPtr h, long d, out long np, uint m);
    static string log;
    static void L(string s) { File.AppendAllText(log, DateTime.UtcNow.ToString("o") + " " + s + "\n"); }
    static void Fill(IntPtr p, int len, string tag) {
        byte[] b = new byte[len];
        for (int i = 0; i < len; i += 64) {
            string s = string.Format("TEST-TRIGGER-{0}-{1:D8}-from-windows", tag, i).PadRight(63, '.').Substring(0, 63) + "\n";
            byte[] l = Encoding.ASCII.GetBytes(s);
            Array.Copy(l, 0, b, i, Math.Min(64, len - i));
        }
        Marshal.Copy(b, 0, p, len);
    }
    static void Write(IntPtr h, IntPtr buf, long lba, int len, string tag) {
        long np; uint w;
        Fill(buf, len, tag);
        SetFilePointerEx(h, lba * 512, out np, 0);
        bool ok = WriteFile(h, buf, (uint)len, out w, IntPtr.Zero);
        L(string.Format("WRITE tag={0} lba512={1} len={2} bufoff=0x{3:X} ok={4} written={5} err={6}", tag, lba, len, buf.ToInt64() & 0xFFF, ok, w, ok ? 0 : Marshal.GetLastWin32Error()));
    }
    static void Read(IntPtr h, IntPtr buf, long lba, int len, string tag) {
        long np; uint r;
        byte[] z = new byte[len]; Marshal.Copy(z, 0, buf, len);
        SetFilePointerEx(h, lba * 512, out np, 0);
        bool ok = ReadFile(h, buf, (uint)len, out r, IntPtr.Zero);
        byte[] got = new byte[Math.Min(len, 96)]; Marshal.Copy(buf, got, 0, got.Length);
        L(string.Format("READ tag={0} lba512={1} len={2} bufoff=0x{3:X} ok={4} read={5} err={6} head={7}", tag, lba, len, buf.ToInt64() & 0xFFF, ok, r, ok ? 0 : Marshal.GetLastWin32Error(), Encoding.ASCII.GetString(got).Replace("\n", "\\n").Replace("\0", "\\0")));
    }
    public static void Run(int disk, string dir, string phase) {
        log = Path.Combine(dir, "trigger-" + phase + ".log");
        IntPtr h = CreateFile(@"\\.\PhysicalDrive" + disk, 0xC0000000, 3, IntPtr.Zero, 3, 0x20000000 | 0x80000000, IntPtr.Zero);
        if (h == (IntPtr)(-1)) { L("OPEN_FAIL err=" + Marshal.GetLastWin32Error()); return; }
        IntPtr buf = VirtualAlloc(IntPtr.Zero, (UIntPtr)(1 << 20), 0x3000, 0x04);
        L("OPENED disk=" + disk + " phase=" + phase);
        if (phase == "write") Write(h, buf, 100, 512, "BASELINE");
        string go = Path.Combine(dir, "go-" + phase);
        L("WAITING_FOR " + go);
        while (!File.Exists(go)) Thread.Sleep(100);
        L("GO");
        if (phase == "write") {
            Write(h, buf, 2048, 4096, "W1PAGE");
            Write(h, buf + 0xE00, 1024, 512, "W2SECT_E00");
            Write(h, buf, 3072, 512, "W3SECT_000");
            Write(h, buf, 4096, 16384, "W4FOURPAGES");
        } else {
            Read(h, buf, 6144, 4096, "R1PAGE");
            Read(h, buf + 0xE00, 5120, 512, "R2SECT_E00");
        }
        L("DONE");
        File.WriteAllText(Path.Combine(dir, "trigger-" + phase + ".done"), "done");
    }
}
'@
[SgTrigger]::Run($Disk, $Dir, $Phase)
