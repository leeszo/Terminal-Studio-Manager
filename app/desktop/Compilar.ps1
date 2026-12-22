# Compila o app desktop do Terminal Studio (app\desktop\Terminal Studio.exe).
# O executavel e autonomo: leva embutido o servidor (server.ps1) e a interface
# (HTML/CSS/JS/imagens), e abre a janela nativa com WebView2.
#
# Uso (na raiz do repositorio):
#   powershell -ExecutionPolicy Bypass -File app\desktop\Compilar.ps1
$ErrorActionPreference = 'Stop'
$desktop = $PSScriptRoot
$appDir = Split-Path $desktop -Parent
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path -LiteralPath $csc)) {
    throw "csc.exe nao encontrado (instale o .NET Framework 4.8)."
}

# Caminhos relativos a app\desktop (evita problemas com espacos no caminho do projeto).
$refs = @(
    '/r:System.dll', '/r:System.Core.dll', '/r:System.Windows.Forms.dll', '/r:System.Drawing.dll',
    '/r:Microsoft.Web.WebView2.Core.dll',
    '/r:Microsoft.Web.WebView2.WinForms.dll'
)
$recursos = @(
    'server.ps1', 'index.html', 'style.css', 'app.js', 'janela.js',
    'layouts.js', 'omp-list.js', 'conversor.html', 'conversor.js',
    'icone-app.jpg', 'marin-bg.webp'
)
$res = @()
foreach ($r in $recursos) {
    $caminho = Join-Path $appDir $r
    if (-not (Test-Path -LiteralPath $caminho)) { throw "Arquivo ausente: $caminho" }
    $res += ('/resource:..\' + $r + ',' + $r)
}

$argsCsc = @('/nologo', '/target:winexe', '/optimize+', '/out:Terminal Studio.exe', '/win32icon:..\icone.ico') + $refs + $res + @('host.cs')
Push-Location $desktop
try {
    & $csc @argsCsc
    $code = $LASTEXITCODE
} finally { Pop-Location }
if ($code -ne 0) { throw "Falha ao compilar (csc exit $code)." }

$exe = Join-Path $desktop 'Terminal Studio.exe'
$info = Get-Item -LiteralPath $exe
"OK: $($info.FullName) ($($info.Length) bytes)"
