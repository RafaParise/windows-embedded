// Percurso de pasta para o 27_Kodak_Clone (29/11/2026): caminho longo (> 260, prefixo \\?\) direto no kernel32,
// porque o .NET do Windows PowerShell 5.1 não aceita nem caminho longo nem o prefixo. NUNCA entra em link:
//  - pasta ou arquivo com ponto de nova análise "name surrogate" (bit 0x20000000 da marca: junção, symlink, ponto de
//    montagem) = link: tira SÓ o link (RemoveDirectoryW / DeleteFileW); o alvo fica intacto;
//  - arquivo com outro ponto de nova análise (nuvem, dedup...) também sai (como no código antigo);
//  - pasta com ponto de nova análise que NÃO é surrogate (pasta de nuvem do OneDrive) é pasta de verdade: entra.
// Pasta que nega listar: AcessoNegado com o caminho, para o PowerShell tomar posse e chamar de novo.
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;

namespace WinOptKodak
{
    public class AcessoNegado : Exception { public string Caminho; public AcessoNegado(string c) : base("acesso negado: " + c) { Caminho = c; } }

    public static class Arvore
    {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct DADOS
        {
            public uint Atributos;
            public uint C1, C2, A1, A2, W1, W2;
            public uint TamAlto, TamBaixo, Reservado0, Reservado1;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string Nome;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 14)] public string NomeCurto;
        }
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern IntPtr FindFirstFileExW(string p, int nivel, out DADOS d, int busca, IntPtr filtro, int flags);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool FindNextFileW(IntPtr h, out DADOS d);
        [DllImport("kernel32.dll")] static extern bool FindClose(IntPtr h);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool RemoveDirectoryW(string p);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool DeleteFileW(string p);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool SetFileAttributesW(string p, uint a);

        const uint PASTA = 0x10, NOVA_ANALISE = 0x400, SURROGATE = 0x20000000;

        static void Apagar(string p, bool pasta)
        {
            bool ok = pasta ? RemoveDirectoryW(p) : (SetFileAttributesW(p, 0x80) && DeleteFileW(p));
            if (!ok) throw new IOException("não tirei o link " + p + " (erro " + Marshal.GetLastWin32Error() + ")");
        }

        // raiz com o prefixo \\?\ ; devolve quantos links achou (e tirou, se soContar = false)
        public static int Varrer(string raiz, bool soContar)
        {
            if (!raiz.StartsWith(@"\\?\")) throw new ArgumentException("use o prefixo \\\\?\\");
            int links = 0;
            // revisão de 29/11: a própria RAIZ também passa pela regra (sem depender do fsutil do PowerShell). Raiz de
            // volume (\\?\F:\) não se consulta assim: FindFirstFileExW falha e segue (raiz de volume não é link).
            DADOS r0;
            IntPtr h0 = FindFirstFileExW(raiz.TrimEnd('\\'), 1, out r0, 0, IntPtr.Zero, 0);
            if (h0 != new IntPtr(-1))
            {
                FindClose(h0);
                if ((r0.Atributos & NOVA_ANALISE) != 0 && (r0.Reservado0 & SURROGATE) != 0)
                    throw new IOException("a raiz é um link (junção/symlink), não entro: " + raiz);
            }
            var pilha = new Stack<string>();
            pilha.Push(raiz.TrimEnd('\\'));
            while (pilha.Count > 0)
            {
                string dir = pilha.Pop();
                DADOS d;
                IntPtr h = FindFirstFileExW(dir + @"\*", 1, out d, 0, IntPtr.Zero, 2);
                if (h == new IntPtr(-1))
                {
                    int e = Marshal.GetLastWin32Error();
                    if (e == 2 || e == 18) continue;          // pasta vazia
                    if (e == 5) throw new AcessoNegado(dir);
                    throw new IOException("não listei " + dir + " (erro " + e + ")");
                }
                try
                {
                    do
                    {
                        if (d.Nome == "." || d.Nome == "..") continue;
                        string p = dir + @"\" + d.Nome;
                        bool ehPasta = (d.Atributos & PASTA) != 0;
                        bool ehNova = (d.Atributos & NOVA_ANALISE) != 0;
                        if (ehNova && ((d.Reservado0 & SURROGATE) != 0 || !ehPasta))
                        {
                            links++;
                            if (!soContar) Apagar(p, ehPasta);
                        }
                        else if (ehPasta) pilha.Push(p);
                    } while (FindNextFileW(h, out d));
                    int fim = Marshal.GetLastWin32Error();
                    if (fim != 18) throw new IOException("a listagem de " + dir + " parou no meio (erro " + fim + ")");
                }
                finally { FindClose(h); }
            }
            return links;
        }
    }
}
