# ============================================================
#  ff - escolhe LOGO / FUNDO do terminal (menu simples)
#  Uso:
#    ff                 abre o menu
#    ff logo [nome|n]   troca o logo
#    ff fundo [nome|n]  troca a imagem de fundo
#    ff fundo none      tira a imagem de fundo
#    ff cor [preset|#hex] troca a cor do fundo
#    ff help
# ============================================================
param(
    [Parameter(Position = 0)][string]$Cmd,
    [Parameter(Position = 1)][string]$Arg
)

$root    = Join-Path $env:USERPROFILE 'Documents\my\Terminal Windows'
$logoDir = Join-Path $root 'logos'
$bgDir   = Join-Path $root 'backgrounds'
$wtPath  = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
$wezPath = Join-Path $env:USERPROFILE '.wezterm.lua'

$logoExts  = @('.png', '.jpg', '.jpeg', '.gif', '.webp', '.bmp', '.txt')
$imageExts = @('.png', '.jpg', '.jpeg', '.gif', '.webp', '.bmp')
$presets   = [ordered]@{
    '10' = '#00151B'; '15' = '#00222F'; '22' = '#002E3F'
    '30' = '#003F55'; 'arte' = '#007878'; 'mocha' = '#1E1E2E'
}

function Get-FastfetchPath {
    $cmd = Get-Command fastfetch -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $pkg = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Directory -Filter 'Fastfetch-cli.Fastfetch_*' -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($pkg) { return (Join-Path $pkg.FullName 'fastfetch.exe') }
    return $null
}

function Get-TerminalKind {
    if ($env:WEZTERM_EXECUTABLE -or $env:TERM_PROGRAM -eq 'WezTerm') { return 'WezTerm' }
    if ($env:WT_SESSION) { return 'WindowsTerminal' }
    return 'Console'
}

function Get-Logos {
    if (-not (Test-Path $logoDir)) { return @() }
    return @(Get-ChildItem $logoDir -Recurse -File |
        Where-Object { $_.Name -ne 'active.txt' -and $_.Name -ne 'frame.txt' -and $logoExts -contains $_.Extension.ToLower() } |
        Sort-Object FullName)
}

function Get-Bgs {
    if (-not (Test-Path $bgDir)) { return @() }
    return @(Get-ChildItem $bgDir -File |
        Where-Object { $imageExts -contains $_.Extension.ToLower() -and $_.Name -notlike 'background.*' } |
        Sort-Object Name)
}

function Get-CurrentLogo {
    $f = Join-Path $logoDir 'active.txt'
    if (Test-Path $f) { return (Get-Content $f -Raw).Trim() }
    return '(nenhum)'
}

function Get-CurrentBg {
    if (Test-Path $wtPath) {
        $m = [regex]::Match([System.IO.File]::ReadAllText($wtPath), '"backgroundImage"\s*:\s*"([^"]+)"')
        if ($m.Success) { return [System.IO.Path]::GetFileName($m.Groups[1].Value.Replace('\\', '\')) }
    }
    $bg = Get-ChildItem $bgDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'background.*' } | Select-Object -First 1
    if ($bg) { return $bg.Name }
    return '(sem imagem)'
}

function Get-CurrentColor {
    if (Test-Path $wtPath) {
        $m = [regex]::Match([System.IO.File]::ReadAllText($wtPath), '"background"\s*:\s*"(#[0-9A-Fa-f]{6})"')
        if ($m.Success) { return $m.Groups[1].Value }
    }
    return '(?)'
}

function Get-LogoArgs {
    param([string]$Mode)
    $f = Join-Path $logoDir 'active.txt'
    if (-not (Test-Path $f)) { return @() }
    $name = (Get-Content $f -Raw).Trim()
    if (-not $name) { return @() }
    $path = Join-Path $logoDir $name
    if (-not (Test-Path $path)) { return @() }
    $ext = [System.IO.Path]::GetExtension($path).ToLower()
    if ($imageExts -contains $ext) {
        $a = @()
        switch ($Mode) {
            'kitty' { $a = @('--logo-type', 'kitty', '--logo', $path, '--logo-width', '30') }
            'sixel' { $a = @('--logo-type', 'sixel', '--logo', $path, '--logo-width', '30') }
            default { return @() }
        }
        $padFile = Join-Path $logoDir 'padding.txt'
        if (Test-Path $padFile) {
            $pad = (Get-Content $padFile -Raw).Trim()
            if ($pad -match '^\d+$' -and [int]$pad -gt 0) { $a += @('--logo-padding-top', $pad) }
        }
        return $a
    }
    return @('--logo-type', 'file', '--logo', $path)
}

function Invoke-Fastfetch {
    $exe = Get-FastfetchPath
    if (-not $exe) { return }
    $kind = Get-TerminalKind
    $a = @()
    if ($kind -eq 'WezTerm') {
        $a += @('--config', (Join-Path $env:APPDATA 'fastfetch\config-wezterm.jsonc'))
        $a += Get-LogoArgs 'kitty'
    }
    else {
        $a += @('--config', (Join-Path $env:APPDATA 'fastfetch\config.jsonc'))
        if ($kind -eq 'WindowsTerminal') { $a += Get-LogoArgs 'sixel' }
    }
    $cp = ((chcp) -join '') -replace '\D', ''
    chcp 65001 > $null
    try { & $exe @a } finally { if ($cp) { chcp $cp > $null } }
}

function Set-Logo {
    param($item)
    $rel = $item.FullName.Substring($logoDir.Length + 1)
    [System.IO.File]::WriteAllText((Join-Path $logoDir 'active.txt'), $rel, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "Logo: $rel" -ForegroundColor Green
    Invoke-Fastfetch
}

function Pick-FromList {
    param($items, [string]$title, [scriptblock]$label)
    if ($items.Count -eq 0) { Write-Host 'Lista vazia.' -ForegroundColor Yellow; return $null }
    Write-Host ''
    for ($i = 0; $i -lt $items.Count; $i++) {
        '{0,2}. {1}' -f ($i + 1), (& $label $items[$i])
    }
    $n = Read-Host 'Numero (Enter = cancelar)'
    if (-not ($n -match '^\d+$')) { return $null }
    $idx = [int]$n - 1
    if ($idx -lt 0 -or $idx -ge $items.Count) { return $null }
    return $items[$idx]
}

function Set-Background {
    param([string]$Name)
    if ($Name -eq 'none') {
        Get-ChildItem $bgDir -File | Where-Object { $_.Name -like 'background.*' } | Remove-Item -Force -ErrorAction SilentlyContinue
        [void](Set-WTBackgroundImage -Clear)
        if (Test-Path $wezPath) { (Get-Item $wezPath).LastWriteTime = Get-Date }
        Write-Host 'Fundo: sem imagem' -ForegroundColor Green
        return
    }
    $items = Get-Bgs
    $pick = $null
    if ($Name -match '^\d+$') {
        $i = [int]$Name - 1
        if ($i -ge 0 -and $i -lt $items.Count) { $pick = $items[$i] }
    }
    else {
        $pick = $items | Where-Object { $_.Name -eq $Name -or $_.BaseName -eq $Name } | Select-Object -First 1
    }
    if (-not $pick) { Write-Host "Nao achei '$Name'. Rode 'ff fundo' para listar." -ForegroundColor Yellow; return }
    if (-not (Test-Path $bgDir)) { New-Item -ItemType Directory -Path $bgDir | Out-Null }
    Get-ChildItem $bgDir -File | Where-Object { $_.Name -like 'background.*' } | Remove-Item -Force -ErrorAction SilentlyContinue
    Copy-Item $pick.FullName (Join-Path $bgDir ('background' + $pick.Extension)) -Force
    if (Test-Path $wezPath) { (Get-Item $wezPath).LastWriteTime = Get-Date }
    [void](Set-WTBackgroundImage -Path (Join-Path $bgDir ('background' + $pick.Extension)))
    Write-Host "Fundo: $($pick.Name)" -ForegroundColor Green
}

function Set-WTBackgroundImage {
    param([string]$Path, [switch]$Clear)
    if (-not (Test-Path $wtPath)) { return $false }
    $raw = [System.IO.File]::ReadAllText($wtPath)
    $clean = [regex]::Replace($raw, '\r?\n[ \t]*"backgroundImage[A-Za-z]*"\s*:\s*("[^"]*"|[^,}\r\n]+),?', '')
    if ($Clear) {
        if ($clean -ne $raw) { [System.IO.File]::WriteAllText($wtPath, $clean, (New-Object System.Text.UTF8Encoding($false))) }
        return $true
    }
    $escaped = $Path.Replace('\', '\\')
    $block = "`n" +
        '            "backgroundImage": "' + $escaped + '",' + "`n" +
        '            "backgroundImageOpacity": 0.35,' + "`n" +
        '            "backgroundImageAlignment": "center",' + "`n" +
        '            "backgroundImageStretchMode": "uniformToFill",'
    $m = [regex]::Match($clean, '"defaults"\s*:\s*\{')
    if (-not $m.Success) { return $false }
    $idx = $m.Index + $m.Length
    [System.IO.File]::WriteAllText($wtPath, $clean.Substring(0, $idx) + $block + $clean.Substring($idx), (New-Object System.Text.UTF8Encoding($false)))
    return $true
}

function Set-Color {
    param([string]$Hex)
    if ($presets.Contains($Hex.ToLower())) { $Hex = $presets[$Hex.ToLower()] }
    if ($Hex -notmatch '^#?[0-9A-Fa-f]{6}$') { Write-Host "Cor invalida: $Hex" -ForegroundColor Yellow; return }
    if ($Hex -notmatch '^#') { $Hex = "#$Hex" }
    $Hex = $Hex.ToUpper()
    if (Test-Path $wtPath) {
        $raw = [System.IO.File]::ReadAllText($wtPath)
        $new = [regex]::new('"background"\s*:\s*"#[0-9A-Fa-f]{6}"').Replace($raw, '"background": "' + $Hex + '"', 1)
        if ($new -ne $raw) { [System.IO.File]::WriteAllText($wtPath, $new, (New-Object System.Text.UTF8Encoding($false))) }
    }
    if (Test-Path $wezPath) {
        $raw = [System.IO.File]::ReadAllText($wezPath)
        $cur = ([regex]::Match($raw, "background\s*=\s*'(#[0-9A-Fa-f]{6})'")).Groups[1].Value
        if ($cur) { [System.IO.File]::WriteAllText($wezPath, $raw.Replace("background = '$cur'", "background = '$Hex'"), (New-Object System.Text.UTF8Encoding($false))) }
    }
    Write-Host "Cor de fundo: $Hex" -ForegroundColor Green
}

function Get-AsciiLogos { return @(Get-Logos | Where-Object { $_.Extension.ToLower() -eq '.txt' }) }
function Get-ImageLogos { return @(Get-Logos | Where-Object { $imageExts -contains $_.Extension.ToLower() }) }

function Show-LogoList {
    $items = Get-Logos
    $cur = Get-CurrentLogo
    Write-Host ' LOGOS SALVOS:' -ForegroundColor Cyan
    if ($items.Count -eq 0) { Write-Host '   (nenhum)' }
    $i = 1
    foreach ($it in $items) {
        $rel = $it.FullName.Substring($logoDir.Length + 1)
        $mark = if ($rel -eq $cur) { '*' } else { ' ' }
        ' {0} {1,2}. {2}' -f $mark, $i, $rel
        $i++
    }
    Write-Host ''
}

function Show-Menu {
    Write-Host ''
    Write-Host '==============================================' -ForegroundColor Cyan
    Write-Host ' TERMINAL - LOGO / FUNDO' -ForegroundColor Cyan
    Write-Host '==============================================' -ForegroundColor Cyan
    Write-Host " Logo atual : $(Get-CurrentLogo)"
    Write-Host " Fundo atual: $(Get-CurrentBg)"
    Write-Host " Cor atual  : $(Get-CurrentColor)"
    Write-Host ''
    Show-LogoList
    Write-Host ' [1] Usar ASCII art'
    Write-Host ' [2] Escolher outro logo (imagem/GIF)'
    Write-Host ' [3] Trocar fundo (imagem)'
    Write-Host ' [4] Tirar imagem de fundo'
    Write-Host ' [5] Trocar cor do fundo'
    Write-Host ' [6] Abrir pasta de logos'
    Write-Host ' [7] Abrir pasta de fundos'
    Write-Host ' [8] Temas (logo + fundo + cor + prompt + icone)'
    Write-Host ' [0] Sair'
    Write-Host ''
}

function Main-Menu {
    while ($true) {
        Show-Menu
        $op = Read-Host 'Escolha'
        switch ($op) {
            '1' {
                $ascii = Get-AsciiLogos
                if ($ascii.Count -eq 0) {
                    Write-Host "Nenhum .txt em $logoDir\ascii - abrindo a pasta..." -ForegroundColor Yellow
                    Start-Process explorer.exe $logoDir
                }
                elseif ($ascii.Count -eq 1) {
                    Set-Logo $ascii[0]
                }
                else {
                    $pick = Pick-FromList $ascii 'ascii' { param($x) $x.Name }
                    if ($pick) { Set-Logo $pick }
                }
            }
            '2' {
                $imgs = Get-ImageLogos
                if ($imgs.Count -eq 0) {
                    Write-Host "Coloque imagens/GIF em: $logoDir" -ForegroundColor Yellow
                    Start-Process explorer.exe $logoDir
                }
                else {
                    $pick = Pick-FromList $imgs 'logo' { param($x) $x.Name }
                    if ($pick) { Set-Logo $pick }
                }
            }
            '3' {
                $items = Get-Bgs
                if ($items.Count -eq 0) {
                    Write-Host "Coloque imagens em: $bgDir" -ForegroundColor Yellow
                    Start-Process explorer.exe $bgDir
                }
                else {
                    $pick = Pick-FromList $items 'fundo' { param($x) $x.Name }
                    if ($pick) { Set-Background $pick.Name }
                }
            }
            '4' { Set-Background 'none' }
            '5' {
                Write-Host ' Presets:'
                foreach ($k in $presets.Keys) { '   {0,-6} {1}' -f $k, $presets[$k] }
                $c = Read-Host ' Cor (preset ou #RRGGBB, Enter = cancelar)'
                if ($c) { Set-Color $c }
            }
            '6' { Start-Process explorer.exe $logoDir }
            '7' { Start-Process explorer.exe $bgDir }
            '8' { & (Join-Path $PSScriptRoot 'tema.ps1') }
            '0' { return }
            default { Write-Host 'Opcao invalida.' -ForegroundColor Yellow }
        }
        Write-Host ''
    }
}

switch ($Cmd) {
    'logo' {
        if ($Arg) {
            $items = Get-Logos
            $pick = $null
            if ($Arg -match '^\d+$') {
                $i = [int]$Arg - 1
                if ($i -ge 0 -and $i -lt $items.Count) { $pick = $items[$i] }
            }
            else {
                $pick = $items | Where-Object {
                    $rel = $_.FullName.Substring($logoDir.Length + 1).Replace('\', '/')
                    $_.BaseName -eq $Arg -or $rel -eq $Arg -or ([System.IO.Path]::GetDirectoryName($rel) -eq $Arg)
                } | Select-Object -First 1
            }
            if ($pick) { Set-Logo $pick } else { Write-Host "Nao achei '$Arg'." -ForegroundColor Yellow }
        }
        else {
            $pick = Pick-FromList (Get-Logos) 'logo' { param($x) $x.FullName.Substring($logoDir.Length + 1) }
            if ($pick) { Set-Logo $pick }
        }
    }
    'ascii' {
        $ascii = Get-AsciiLogos
        if ($ascii.Count -eq 0) { Write-Host "Nenhuma ASCII art em $logoDir\ascii" -ForegroundColor Yellow }
        else { Set-Logo $ascii[0] }
    }
    'fundo' { Set-Background $Arg }
    'cor'   {
        if ($Arg) { Set-Color $Arg }
        else {
            Write-Host ' Presets:'
            foreach ($k in $presets.Keys) { '   {0,-6} {1}' -f $k, $presets[$k] }
        }
    }
    'help' {
        Write-Host ''
        Write-Host ' ff                  menu completo'
        Write-Host ' ff ascii            volta pra ASCII art'
        Write-Host ' ff logo [nome|n]    troca o logo (imagem/GIF/ascii)'
        Write-Host ' ff fundo [nome|n]   troca a imagem de fundo'
        Write-Host ' ff fundo none       tira a imagem de fundo'
        Write-Host ' ff cor [preset|#hex] troca a cor do fundo'
        Write-Host ''
    }
    default { Main-Menu }
}