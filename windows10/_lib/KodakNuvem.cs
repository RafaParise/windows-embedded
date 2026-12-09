// Marcadores de arquivo de NUVEM sem conteúdo local (29/11/2026, 27_Kodak_Clone): a cópia de sombra (VSS) é só leitura e
// não consegue baixar o conteúdo; com o provedor desinstalado (o OneDrive saiu do PC), nem o C: normal lê. O wimlib
// parava com "status=c000cf0c" depois de 1 h de cópia. Este percurso acha esses arquivos para o 27 decidir antes.
//  - conta: arquivo com marca de nuvem (IO_REPARSE_TAG_CLOUD_*: 0x9000x01A) ou atributo RECALL_ON_DATA_ACCESS
//    (0x400000) / RECALL_ON_OPEN (0x40000);
//  - NÃO conta: a camada do Windows Sandbox (marca WCI 0x90001018, que o wimlib lê sem erro: conferido no log);
//  - entra em pasta de nuvem (reparse não-surrogate), nunca em junção/symlink (bit 0x20000000).
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

namespace WinOptKodak
{
    public static class Nuvem
    {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct D
        {
            public uint A; public uint c1, c2, a1, a2, w1, w2; public uint H, L, R0, R1;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string N;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 14)] public string S;
        }
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr FindFirstFileExW(string p, int n, out D d, int b, IntPtr f, int fl);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool FindNextFileW(IntPtr h, out D d);
        [DllImport("kernel32.dll")] static extern bool FindClose(IntPtr h);

        // raiz com o prefixo \\?\ ; devolve os caminhos SEM o prefixo
        public static List<string> SemConteudoLocal(string raiz)
        {
            var r = new List<string>();
            var p = new Stack<string>();
            p.Push(raiz.TrimEnd('\\'));
            while (p.Count > 0)
            {
                string d = p.Pop(); D x;
                IntPtr h = FindFirstFileExW(d + "\\*", 1, out x, 0, IntPtr.Zero, 2);
                if (h == new IntPtr(-1)) continue;
                try
                {
                    do
                    {
                        if (x.N == "." || x.N == "..") continue;
                        string c = d + "\\" + x.N;
                        bool pasta = (x.A & 0x10) != 0, rep = (x.A & 0x400) != 0;
                        if (pasta) { if (!(rep && (x.R0 & 0x20000000) != 0)) p.Push(c); continue; }
                        bool nuvem = rep && (x.R0 & 0xFFFF0FFF) == 0x9000001A;
                        bool wci = rep && x.R0 == 0x90001018;
                        if (!wci && (nuvem || (x.A & 0x400000) != 0 || (x.A & 0x40000) != 0)) r.Add(c.Substring(4));
                    } while (FindNextFileW(h, out x));
                }
                finally { FindClose(h); }
            }
            return r;
        }
    }
}
