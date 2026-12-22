using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

// Terminal Studio - janela nativa hospedando a interface web bonita.
// O servidor e a interface vao embutidos no exe; o WebView2 mostra tudo
// dentro de uma janela de app (sem navegador visivel).
//
// A janela e sem borda: a barra branca do Windows nao aparece. A barra
// superior da propria interface faz o papel de barra de titulo (arrastar,
// duplo clique maximiza) e os botoes minimizar/maximizar/fechar ficam no
// canto direito dela, falando com o host por WebMessage.
class JanelaStudio : Form
{
    [DllImport("user32.dll")] static extern bool ReleaseCapture();
    [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);

    public const int WM_NCLBUTTONDOWN = 0xA1;
    public const int WM_NCHITTEST = 0x84;
    public const int HTCLIENT = 1, HTCAPTION = 2, HTLEFT = 10, HTRIGHT = 11, HTTOP = 12,
        HTTOPLEFT = 13, HTTOPRIGHT = 14, HTBOTTOM = 15, HTBOTTOMLEFT = 16, HTBOTTOMRIGHT = 17;
    const int BORDA = 5;

    public JanelaStudio()
    {
        FormBorderStyle = FormBorderStyle.None;
        BackColor = Color.FromArgb(5, 5, 4);
        Padding = new Padding(BORDA);
        DoubleBuffered = true;
    }

    // O padding de 5px ao redor do WebView2 e a area de redimensionar a janela.
    protected override void WndProc(ref Message m)
    {
        base.WndProc(ref m);
        if (m.Msg == WM_NCHITTEST && (int)m.Result == HTCLIENT && WindowState == FormWindowState.Normal && Padding.Left > 0)
        {
            long lp = m.LParam.ToInt64();
            int x = (short)(lp & 0xFFFF);
            int y = (short)((lp >> 16) & 0xFFFF);
            Point p = PointToClient(new Point(x, y));
            bool esq = p.X < BORDA, dir = p.X >= ClientSize.Width - BORDA;
            bool topo = p.Y < BORDA, base_ = p.Y >= ClientSize.Height - BORDA;
            if (esq && topo) m.Result = (IntPtr)HTTOPLEFT;
            else if (dir && topo) m.Result = (IntPtr)HTTOPRIGHT;
            else if (esq && base_) m.Result = (IntPtr)HTBOTTOMLEFT;
            else if (dir && base_) m.Result = (IntPtr)HTBOTTOMRIGHT;
            else if (esq) m.Result = (IntPtr)HTLEFT;
            else if (dir) m.Result = (IntPtr)HTRIGHT;
            else if (topo) m.Result = (IntPtr)HTTOP;
            else if (base_) m.Result = (IntPtr)HTBOTTOM;
        }
    }

    public void Maximizar()
    {
        MaximizedBounds = Screen.FromControl(this).WorkingArea;
        WindowState = FormWindowState.Maximized;
    }

    public void Arrastar()
    {
        if (WindowState == FormWindowState.Maximized)
        {
            Point cursor = Cursor.Position;
            double ratio = (double)(cursor.X - Left) / Math.Max(1, Width);
            WindowState = FormWindowState.Normal;
            int nx = cursor.X - (int)(Width * ratio);
            Location = new Point(nx, cursor.Y - 26);
        }
        ReleaseCapture();
        SendMessage(Handle, WM_NCLBUTTONDOWN, (IntPtr)HTCAPTION, IntPtr.Zero);
    }
}

class Host
{
    static readonly string[] Arquivos = { "server.ps1", "index.html", "style.css", "app.js", "janela.js", "layouts.js", "omp-list.js", "conversor.html", "conversor.js", "icone-app.jpg", "marin-bg.webp" };
    static Process servidor;
    static int porta = 8765;
    static string runDir;

    [STAThread]
    static void Main(string[] args)
    {
        Application.EnableVisualStyles();

        bool criado;
        Mutex mtx = new Mutex(true, "TerminalStudio_WebHost", out criado);

        runDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Terminal Studio\run");
        Directory.CreateDirectory(runDir);
        string portFile = Path.Combine(runDir, "porta.txt");

        if (!criado)
        {
            int atual = 8766;
            try { if (File.Exists(portFile)) int.TryParse(File.ReadAllText(portFile).Trim(), out atual); } catch { }
            try { Process.Start("http://localhost:" + atual + "/"); } catch { }
            return;
        }

        ExtrairTudo(runDir);

        string exeDir = AppDomain.CurrentDomain.BaseDirectory;
        string dadosExe = Path.Combine(exeDir, "dados.txt");
        if (File.Exists(dadosExe)) { try { File.Copy(dadosExe, Path.Combine(runDir, "dados.txt"), true); } catch { } }

        int inicio = 8765;
        if (args.Length > 0) int.TryParse(args[0], out inicio);
        int livre = PortaLivre(inicio);
        if (livre < 0)
        {
            MessageBox.Show("Nenhuma porta livre entre " + inicio + " e " + (inicio + 19) + ".", "Terminal Studio", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return;
        }
        porta = livre;
        try { File.Delete(portFile); } catch { }

        var psi = new ProcessStartInfo("powershell.exe",
            "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + Path.Combine(runDir, "server.ps1") + "\" -Port " + porta + " -NoBrowser")
        { UseShellExecute = false, CreateNoWindow = true, WorkingDirectory = runDir };
        servidor = Process.Start(psi);

        for (int i = 0; i < 40; i++)
        {
            Thread.Sleep(200);
            try
            {
                if (File.Exists(portFile))
                {
                    int lida;
                    if (int.TryParse(File.ReadAllText(portFile).Trim(), out lida) && lida > 0) { porta = lida; break; }
                }
            }
            catch { }
        }

        var form = new JanelaStudio
        {
            Text = "Terminal Studio",
            Width = 1200,
            Height = 800,
            MinimumSize = new Size(900, 600),
            StartPosition = FormStartPosition.CenterScreen,
            BackColor = Color.FromArgb(5, 5, 4)
        };
        try { form.Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }

        var web = new WebView2 { Dock = DockStyle.Fill };
        try { web.DefaultBackgroundColor = Color.FromArgb(5, 5, 4); } catch { }
        form.Controls.Add(web);
        form.FormClosed += delegate { Parar(); };

        form.Resize += delegate
        {
            bool max = form.WindowState == FormWindowState.Maximized;
            var alvo = max ? new Padding(0) : new Padding(5);
            if (form.Padding != alvo) form.Padding = alvo;
            AvisarEstado(web, form);
        };

        form.Shown += async delegate
        {
            try
            {
                var props = new CoreWebView2CreationProperties { UserDataFolder = Path.Combine(runDir, "webview2") };
                web.CreationProperties = props;
                await web.EnsureCoreWebView2Async(null);
                web.CoreWebView2.Settings.AreDevToolsEnabled = false;
                web.CoreWebView2.Settings.IsStatusBarEnabled = false;
                web.CoreWebView2.Settings.AreBrowserAcceleratorKeysEnabled = false;
                web.CoreWebView2.WebMessageReceived += delegate (object s, CoreWebView2WebMessageReceivedEventArgs e)
                {
                    string msg = null;
                    try { msg = e.TryGetWebMessageAsString(); } catch { }
                    if (string.IsNullOrEmpty(msg)) return;
                    if (msg == "janela:minimizar") { form.WindowState = FormWindowState.Minimized; }
                    else if (msg == "janela:maximizar")
                    {
                        if (form.WindowState == FormWindowState.Maximized) form.WindowState = FormWindowState.Normal;
                        else { form.Maximizar(); }
                    }
                    else if (msg == "janela:fechar") { form.Close(); }
                    else if (msg == "janela:arrastar") { form.Arrastar(); }
                };
                web.Source = new Uri("http://localhost:" + porta + "/");
            }
            catch (Exception ex)
            {
                MessageBox.Show("Nao consegui iniciar a interface (WebView2).\r\n\r\n" + ex.Message +
                    "\r\n\r\nInstale o Microsoft Edge WebView2 Runtime e tente de novo.", "Terminal Studio", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        };

        Application.Run(form);
        GC.KeepAlive(mtx);
    }

    static void AvisarEstado(WebView2 web, Form form)
    {
        try
        {
            if (web.CoreWebView2 == null) return;
            string estado = form.WindowState == FormWindowState.Maximized ? "maximizada" : "normal";
            web.CoreWebView2.PostWebMessageAsJson("{\"janela\":\"" + estado + "\"}");
        }
        catch { }
    }

    static void ExtrairTudo(string destino)
    {
        var asm = System.Reflection.Assembly.GetExecutingAssembly();
        foreach (var nome in Arquivos)
        {
            using (var s = asm.GetManifestResourceStream(nome))
            {
                if (s == null) continue;
                string alvo = Path.Combine(destino, nome);
                string tmp = alvo + ".tmp";
                using (var f = File.Create(tmp)) { s.CopyTo(f); }
                for (int i = 0; i < 10; i++)
                {
                    try { File.Copy(tmp, alvo, true); break; }
                    catch { Thread.Sleep(150); }
                }
                try { File.Delete(tmp); } catch { }
            }
        }
    }

    static void Parar()
    {
        try { if (servidor != null && !servidor.HasExited) servidor.Kill(); } catch { }
    }

    static int PortaLivre(int inicio)
    {
        for (int p = inicio; p < inicio + 20; p++)
        {
            try
            {
                var l = new TcpListener(IPAddress.Loopback, p);
                l.Start();
                l.Stop();
                return p;
            }
            catch { }
        }
        return -1;
    }
}
