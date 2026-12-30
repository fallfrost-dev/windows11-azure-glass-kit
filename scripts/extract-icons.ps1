param(
  [Parameter(Mandatory=$true)][string]$OutDir,
  [Parameter(Mandatory=$true)][hashtable]$Apps,
  [int]$Size = 96
)

New-Item -ItemType Directory -Path $OutDir -Force | Out-Null

Add-Type -TypeDefinition @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class CrispIconExtractor {
  [ComImport, Guid("bcc18b79-ba16-442f-80c4-8a59c30c463b"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IShellItemImageFactory {
    void GetImage([In, MarshalAs(UnmanagedType.Struct)] SIZE size, int flags, out IntPtr phbm);
  }
  [StructLayout(LayoutKind.Sequential)] public struct SIZE { public int cx, cy; public SIZE(int w, int h) { cx = w; cy = h; } }
  [StructLayout(LayoutKind.Sequential)] struct BITMAP { public int t, w, h, wb; public ushort p, b; public IntPtr bits; }
  [StructLayout(LayoutKind.Sequential)] struct BITMAPINFOHEADER { public int s, w, h; public short p, bc; public int c, si, xp, yp, cu, ci; }
  [StructLayout(LayoutKind.Sequential)] struct BITMAPINFO { public BITMAPINFOHEADER h; public int col; }

  [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
  static extern void SHCreateItemFromParsingName([MarshalAs(UnmanagedType.LPWStr)] string p, IntPtr b, [MarshalAs(UnmanagedType.LPStruct)] Guid r, [MarshalAs(UnmanagedType.Interface)] out IShellItemImageFactory f);
  [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr h);
  [DllImport("gdi32.dll")] static extern int GetObject(IntPtr h, int c, out BITMAP bm);
  [DllImport("gdi32.dll")] static extern int GetDIBits(IntPtr hdc, IntPtr hbm, uint s, uint l, byte[] bits, ref BITMAPINFO bmi, uint u);
  [DllImport("user32.dll")] static extern IntPtr GetDC(IntPtr h);
  [DllImport("user32.dll")] static extern int ReleaseDC(IntPtr h, IntPtr dc);

  public static bool SavePng(string srcPath, string outPng, int size) {
    try {
      IShellItemImageFactory f;
      SHCreateItemFromParsingName(srcPath, IntPtr.Zero, new Guid("bcc18b79-ba16-442f-80c4-8a59c30c463b"), out f);
      IntPtr hbm;
      f.GetImage(new SIZE(size, size), 0x05, out hbm);
      if (hbm == IntPtr.Zero) return false;
      BITMAP bm;
      GetObject(hbm, Marshal.SizeOf(typeof(BITMAP)), out bm);
      var argb = new Bitmap(bm.w, bm.h, PixelFormat.Format32bppArgb);
      var data = argb.LockBits(new Rectangle(0, 0, bm.w, bm.h), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
      byte[] buf = new byte[Math.Abs(data.Stride) * bm.h];
      var bmi = new BITMAPINFO();
      bmi.h.s = Marshal.SizeOf(typeof(BITMAPINFOHEADER));
      bmi.h.w = bm.w;
      bmi.h.h = -bm.h;
      bmi.h.p = 1;
      bmi.h.bc = 32;
      IntPtr dc = GetDC(IntPtr.Zero);
      GetDIBits(dc, hbm, 0, (uint)bm.h, buf, ref bmi, 0);
      ReleaseDC(IntPtr.Zero, dc);
      Marshal.Copy(buf, 0, data.Scan0, buf.Length);
      argb.UnlockBits(data);
      argb.Save(outPng, ImageFormat.Png);
      argb.Dispose();
      DeleteObject(hbm);
      return true;
    } catch { return false; }
  }
}
"@ -ReferencedAssemblies System.Drawing

$ok = 0
foreach ($k in $Apps.Keys) {
  $src = $Apps[$k]
  $out = Join-Path $OutDir "$k.png"
  if ((Test-Path $src) -and [CrispIconExtractor]::SavePng($src, $out, $Size)) {
    Write-Host "OK: $k -> $out"; $ok++
  } else {
    Write-Warning "FAIL: $k ($src)"
  }
}
Write-Host "Extracted $ok / $($Apps.Count) icons."
