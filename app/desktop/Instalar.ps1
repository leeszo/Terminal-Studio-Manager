# Instala o Terminal Studio para o usuario atual:
#   - copia o executavel e as DLLs do WebView2 para %LOCALAPPDATA%\Programs\Terminal Studio
#   - grava dados.txt apontando para a pasta deste repositorio (Themes, bin, logos)
#   - cria atalhos na Area de Trabalho e no Menu Iniciar
#   - abre o app no final (use -SemIniciar para nao abrir)
#
# Uso:
#   Instalar.cmd                 (ou duplo-clique)
#   powershell -ExecutionPolicy Bypass -File app\desktop\Instalar.ps1 [-SemIniciar]
param([switch]$SemIniciar)
$ErrorActionPreference = 'Stop'

$desktop = $PSScriptRoot
$appDir = Split-Path $desktop -Parent
$root = Split-Path $appDir -Parent
$instDir = Join-Path $env:LOCALAPPDATA 'Programs\Terminal Studio'
$runDir = Join-Path $env:LOCALAPPDATA 'Terminal Studio\run'
$origemExe = Join-Path $desktop 'Terminal Studio.exe'
if (-not (Test-Path -LiteralPath $origemExe)) { throw "Executavel ausente: $origemExe (rode Compilar.ps1)." }

New-Item -ItemType Directory -Force -Path $instDir | Out-Null
# Fecha o app com calma (o FormClosed encerra o servidor local) e so entao forca, se precisar.
$rodando = Get-Process -Name 'Terminal Studio' -ErrorAction SilentlyContinue
if ($rodando) {
    $rodando | ForEach-Object { try { $_.CloseMainWindow() | Out-Null } catch { } }
    Start-Sleep -Milliseconds 1500
    Get-Process -Name 'Terminal Studio' -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch { } }
    Start-Sleep -Milliseconds 500
}
# Remove servidor local orfao da pasta extraida do app.
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue | Where-Object {
    $_.CommandLine -and $_.CommandLine -like '*Terminal Studio\run\server.ps1*'
} | ForEach-Object { try { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue } catch { } }
Start-Sleep -Milliseconds 300

$arquivos = @(
    'Terminal Studio.exe',
    'Microsoft.Web.WebView2.Core.dll',
    'Microsoft.Web.WebView2.WinForms.dll',
    'WebView2Loader.dll'
)
foreach ($a in $arquivos) {
    Copy-Item -LiteralPath (Join-Path $desktop $a) -Destination (Join-Path $instDir $a) -Force
}
Copy-Item -LiteralPath (Join-Path $appDir 'icone.ico') -Destination (Join-Path $instDir 'icone.ico') -Force
Copy-Item -LiteralPath (Join-Path $appDir 'LEIA-ME.txt') -Destination (Join-Path $instDir 'LEIA-ME.txt') -Force
[System.IO.File]::WriteAllText((Join-Path $instDir 'dados.txt'), $root, (New-Object System.Text.UTF8Encoding($false)))

# Remove os arquivos extraidos antigos para o exe novo extrair a versao atual.
if (Test-Path -LiteralPath $runDir) {
    foreach ($f in 'server.ps1', 'index.html', 'style.css', 'app.js', 'janela.js', 'layouts.js', 'omp-list.js', 'conversor.html', 'conversor.js', 'icone-app.jpg', 'marin-bg.webp') {
        try { Remove-Item -LiteralPath (Join-Path $runDir $f) -Force } catch { }
    }
}

$exe = Join-Path $instDir 'Terminal Studio.exe'
$sh = New-Object -ComObject WScript.Shell
$atalhos = @(
    (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Terminal Studio.lnk'),
    (Join-Path ([Environment]::GetFolderPath('Programs')) 'Terminal Studio.lnk')
)
foreach ($lnkPath in $atalhos) {
    $lnk = $sh.CreateShortcut($lnkPath)
    $lnk.TargetPath = $exe
    $lnk.WorkingDirectory = $instDir
    $lnk.Description = 'Terminal Studio - Marin Kitagawa'
    $lnk.IconLocation = "$exe,0"
    $lnk.Save()
}
"Instalado em: $instDir"
"Projeto: $root"
if (-not $SemIniciar) { Start-Process -FilePath $exe }
