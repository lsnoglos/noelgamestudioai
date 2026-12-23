using System;
using System.IO;
using System.Windows.Forms;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

class RetroPlayer : Form {
    readonly WebView2 web = new WebView2();
    readonly string folder = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "game");
    readonly bool test;
    RetroPlayer(bool check) {
        test = check;
        Width = 1100; Height = 740;
        Text = Path.GetFileNameWithoutExtension(Application.ExecutablePath);
        web.Dock = DockStyle.Fill;
        Controls.Add(web);
        Shown += Boot;
    }
    async void Boot(object sender, EventArgs evt) {
        try {
            string id = File.ReadAllText(Path.Combine(folder,"id.txt")).Trim();
            if (!System.Text.RegularExpressions.Regex.IsMatch(id, "^[0-9a-f]{64}$"))
                throw new InvalidDataException("Identificador incorrecto.");
            var data = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"NoelRetro",id);
            var env = await CoreWebView2Environment.CreateAsync(null, data);
            await web.EnsureCoreWebView2Async(env);
            var core = web.CoreWebView2;
            core.SetVirtualHostNameToFolderMapping("game.example",folder,CoreWebView2HostResourceAccessKind.DenyCors);
            core.NavigationStarting += (s,e) => { e.Cancel = e.Uri != "https://game.example/index.html"; };
            core.NewWindowRequested += (s,e) => { e.Handled=true; };
            if (test) {
                core.WebMessageReceived += (s,e) => {
                    File.AppendAllText(Path.Combine(folder,"browser.log"),e.WebMessageAsJson + Environment.NewLine);
                };
                await core.AddScriptToExecuteOnDocumentCreatedAsync(@"(function(){
                    const note = text => window.chrome.webview.postMessage(String(text).slice(0,350));
                    for(const kind of ['log','warn','error']) {
                        const old = console[kind];
                        console[kind]=(...args)=>{ note(args.join(' ')); old.apply(console,args); };
                    }
                    note('WebGL2: '+!!document.createElement('canvas').getContext('webgl2'));
                    addEventListener('error', e=>note(e.message+' '+e.error?.stack));
                    setTimeout(()=>note(document.body.innerText),12000);
                })()");
            }
            core.DocumentTitleChanged += async (s,e) => {
                if (test && core.DocumentTitle=="NOEL_RUNNING") {
                    await System.Threading.Tasks.Task.Delay(8500);
                    using(var image=File.Create(Path.Combine(folder,"screen.png"))) {
                        await core.CapturePreviewAsync(CoreWebView2CapturePreviewImageFormat.Png,image);
                    }
                    File.WriteAllText(Path.Combine(folder,"started.txt"), id);
                    Close();
                }
            };
            core.Navigate("https://game.example/index.html");
        } catch (Exception e) {
            if (!test) MessageBox.Show("Comprueba Microsoft Edge WebView2 Runtime. " + e.Message);
            else File.WriteAllText(Path.Combine(folder,"error.txt"),e.Message);
            Close();
        }
    }
    [STAThread] static void Main(string[] args) {
        Application.EnableVisualStyles();
        Application.Run(new RetroPlayer(args.Length==1 && args[0]=="--check"));
    }
}
