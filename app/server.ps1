# ============================================================
#  server.ps1 - servidor local do Customizador de Terminal
#
#  Uso:  powershell -ExecutionPolicy Bypass -File server.ps1 [-Port 8765] [-NoBrowser]
#
#  Ele serve a interface (index.html) e uma API em JSON que
#  lê/escreve os temas, aplica no Windows Terminal/WezTerm,
#  importa temas do Oh My Posh, salva backups e reverte.
#
#  Nada fica fixo no caminho: o projeto é achado a partir
#  da própria pasta do app (funciona se mover o projeto).
# ============================================================
param(
    [int]$Port = 8765,
    [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'

# ---------- caminhos ----------
$appDir      = $PSScriptRoot

# raiz dos dados: dados.txt (quando o app roda instalado) ou a pasta acima do app
$root = Split-Path $appDir -Parent
$dadosTxt = Join-Path $appDir 'dados.txt'
if (Test-Path $dadosTxt) {
    $raizDados = ''
    try { $raizDados = ([System.IO.File]::ReadAllText($dadosTxt)).Trim() } catch { }
    if ($raizDados -and (Test-Path $raizDados)) { $root = $raizDados }
}
$themesDir   = Join-Path $root 'Themes'
$poshDir     = Join-Path $themesDir 'posh'
$backupDir   = Join-Path $themesDir '_backup'
$origDir     = Join-Path $themesDir '_orig'
$logoDir     = Join-Path $root 'logos'
$bgDir       = Join-Path $root 'backgrounds'
$mediaDir    = Join-Path $root 'Media'
$applyPs1    = Join-Path $themesDir '_aplicar.ps1'
$activeFile  = Join-Path $themesDir 'active.txt'

$wtPath      = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
$wezPath     = Join-Path $env:USERPROFILE '.wezterm.lua'
$profilePath = Join-Path $env:USERPROFILE 'Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1'
if (-not (Test-Path $profilePath)) {
    $profilePath = Join-Path $env:USERPROFILE 'Documents\PowerShell\Microsoft.PowerShell_profile.ps1'
}

$utf8 = New-Object System.Text.UTF8Encoding($false)
# Windows PowerShell 5.1 lê scripts .ps1 sem BOM como ANSI: se o perfil tem "Padrão" no
# caminho, sem BOM o caminho vira mojibake e o tema/fastfetch param de carregar.
$utf8Bom = New-Object System.Text.UTF8Encoding($true)

New-Item -ItemType Directory -Force -Path $poshDir, $backupDir | Out-Null

# ---------- helpers ----------
function Read-Text([string]$p) {
    if (-not (Test-Path $p)) { return '' }
    return [System.IO.File]::ReadAllText($p)
}
function Write-Text([string]$p, [string]$t) {
    $dir = Split-Path $p -Parent
    if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    $enc = $utf8
    if ([System.IO.Path]::GetExtension($p).ToLowerInvariant() -eq '.ps1') { $enc = $utf8Bom }
    [System.IO.File]::WriteAllText($p, $t, $enc)
}
function Read-Json([string]$p) {
    $t = Read-Text $p
    if (-not $t.Trim()) { return $null }
    return ($t | ConvertFrom-Json)
}
function Write-Json([string]$p, $obj) {
    Write-Text $p ($obj | ConvertTo-Json -Depth 12)
}
function Get-ActiveTheme {
    $s = Read-Text $activeFile
    if ($s) { return $s.Trim() }
    return ''
}
function Set-ActiveTheme([string]$name) { Write-Text $activeFile $name }

function Get-TemaDirs {
    return @(Get-ChildItem $themesDir -Directory -ErrorAction SilentlyContinue |
        Where-Object {
            $_.Name -notlike '_*' -and $_.Name -ne 'posh' -and $_.Name -ne 'prompts' -and
            (Test-Path (Join-Path $_.FullName 'theme.json'))
        } | Sort-Object Name)
}

function Resolve-TemaAsset {
    param([string]$P, [string]$Base)
    if (-not $P) { return $null }
    try {
        if ([System.IO.Path]::IsPathRooted($P)) { return [System.IO.Path]::GetFullPath($P) }
        return [System.IO.Path]::GetFullPath((Join-Path $Base $P))
    } catch { return $null }
}

function Get-Themes {
    $ativo = Get-ActiveTheme
    $lista = @()
    foreach ($d in (Get-TemaDirs)) {
        $j = $null
        try { $j = Read-Json (Join-Path $d.FullName 'theme.json') } catch { }
        $nome = $d.Name
        if ($j -and $j.nome) { $nome = [string]$j.nome }
        $fundoOk = $false; $logoOk = $false; $logoTexto = $false; $ompOk = $false; $logoPreview = $null
        if ($j) {
            if ($j.fundo) {
                $fu = Resolve-TemaAsset ([string]$j.fundo) $d.FullName
                if ($fu -and (Test-Path -LiteralPath $fu -PathType Leaf)) { $fundoOk = $true }
            }
            if ($j.logo) {
                $lg = Resolve-TemaAsset ([string]$j.logo) $d.FullName
                if ($lg -and (Test-Path -LiteralPath $lg -PathType Leaf)) {
                    $logoOk = $true
                    $logoTexto = ($lg.ToLower().EndsWith('.txt'))
                    if ($logoTexto) {
                        try {
                            if ((Get-Item -LiteralPath $lg).Length -le 20000) {
                                $raw = Read-Text $lg
                                if ($raw.Length -gt 900) { $raw = $raw.Substring(0, 900) }
                                $logoPreview = $raw
                            }
                        } catch { $logoPreview = $null }
                    }
                }
            }
            if ($j.omp) {
                $ompOk = (Test-Path -LiteralPath (Join-Path $poshDir ([string]$j.omp)) -PathType Leaf)
            }
        }
        $lista += [pscustomobject]@{
            slug            = $d.Name
            nome            = $nome
            ativo           = ($d.Name -eq $ativo)
            omp             = $(if ($j) { $j.omp } else { $null })
            fundo           = $(if ($j) { $j.fundo } else { $null })
            logo            = $(if ($j) { $j.logo } else { $null })
            opacidade       = $(if ($j) { $j.opacidade } else { $null })
            imagemOpacidade = $(if ($j) { $j.imagemOpacidade } else { $null })
            fastfetch       = $(if ($j -and $null -ne $j.fastfetch) { $j.fastfetch } else { $true })
            esquema         = $(if ($j) { $j.esquema } else { $null })
            fundoOk         = $fundoOk
            logoOk          = $logoOk
            logoTexto       = $logoTexto
            logoPreview     = $logoPreview
            ompOk           = $ompOk
            completo        = ($fundoOk -and $logoOk -and $ompOk)
        }
    }
    return $lista
}

function Get-Backups {
    $lista = @()
    foreach ($d in (Get-ChildItem $backupDir -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)) {
        $meta = $null
        try { $meta = Read-Json (Join-Path $d.FullName 'META.json') } catch { }
        $lista += [pscustomobject]@{
            nome      = $d.Name
            criado    = $(if ($meta) { $meta.criado } else { $d.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') })
            tema      = $(if ($meta) { $meta.tema } else { '' })
            cor       = $(if ($meta) { $meta.cor } else { '' })
            temPerfil = (Test-Path (Join-Path $d.FullName 'profile.ps1'))
            temWT     = (Test-Path (Join-Path $d.FullName 'wt-settings.json'))
            temWez    = (Test-Path (Join-Path $d.FullName 'wezterm.lua'))
        }
    }
    return $lista
}

function Get-PathStatus {
    $prof = Read-Text $profilePath
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    $wt = Read-Text $wtPath
    $wez = Read-Text $wezPath

    if ($root.StartsWith($env:USERPROFILE, [StringComparison]::OrdinalIgnoreCase)) {
        $relPath = $root.Substring($env:USERPROFILE.Length).TrimStart('\')
    } else { $relPath = $root }

    # Windows Terminal: confere se o fundo aponta para a pasta atual do projeto
    $wtOk = $true
    try {
        if ($wt) {
            $jwt = $wt | ConvertFrom-Json
            if ($jwt.profiles -and $jwt.profiles.defaults -and $jwt.profiles.defaults.backgroundImage) {
                $wtBg = [string]$jwt.profiles.defaults.backgroundImage
                if ($wtBg.StartsWith((Join-Path $root 'backgrounds'), [StringComparison]::OrdinalIgnoreCase)) { $wtOk = $true }
                elseif ($wtBg -match '(?i)\\Terminal( Windows|-Studio(-Manager)?)\\backgrounds\\') { $wtOk = $false }
            }
        }
    } catch { }

    # WezTerm: confere o bg_dir contra a pasta atual do projeto
    $wezOk = $true
    if (Test-Path $wezPath) {
        $m = [regex]::Match($wez, "bg_dir\s*=\s*wezterm\.home_dir\s*\.\.\s*'([^']*)'")
        if ($m.Success) {
            $esperado = '/' + ($relPath -replace '\\', '/') + '/backgrounds'
            $atual = $m.Groups[1].Value
            if ($atual.TrimEnd('/') -ieq $esperado.TrimEnd('/')) { $wezOk = $true }
            elseif ($atual -match '(?i)Terminal( Windows|-Studio(-Manager)?)/backgrounds') { $wezOk = $false }
        }
    }

    $binAtual = (($userPath -split ';') | Where-Object { $_ -and ($_ -ieq (Join-Path $root 'bin') -or $_ -match '(?i)\\Terminal( Windows|-Studio(-Manager)?)\\bin$') } | Select-Object -First 1)

    [pscustomobject]@{
        raiz     = $root
        perfil   = [pscustomobject]@{ ok = ($prof.Contains($root) -or $prof.Contains($relPath)); arquivo = $profilePath }
        path     = [pscustomobject]@{ ok = (($userPath -split ';') -contains (Join-Path $root 'bin')); valor = $binAtual }
        wt       = [pscustomobject]@{ ok = $wtOk; arquivo = $wtPath }
        wezterm  = [pscustomobject]@{ ok = $wezOk; arquivo = $wezPath }
    }
}

function Get-Assets {    $fundos = @()
    foreach ($base in @($bgDir, (Join-Path $mediaDir 'Background'))) {
        if (Test-Path $base) {
            $fundos += @(Get-ChildItem $base -File -Recurse -ErrorAction SilentlyContinue |
                Where-Object { $_.Extension -in '.gif', '.png', '.jpg', '.jpeg', '.webp', '.bmp' } |
                ForEach-Object { $_.FullName })
        }
    }
    foreach ($d in (Get-TemaDirs)) {
        $fundos += @(Get-ChildItem $d.FullName -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Extension -in '.gif', '.png', '.jpg', '.jpeg', '.webp', '.bmp' } |
            ForEach-Object { $_.FullName })
    }
    $logos = @()
    foreach ($base in @($logoDir, (Join-Path $mediaDir 'Logo\Ascii'), (Join-Path $root 'logos\TxT'))) {
        if (Test-Path $base) {
            $logos += @(Get-ChildItem $base -File -Recurse -ErrorAction SilentlyContinue |
                Where-Object { $_.Extension -in '.txt' -and $_.Length -gt 0 } |
                ForEach-Object { $_.FullName })
        }
    }
    foreach ($d in (Get-TemaDirs)) {
        $logos += @(Get-ChildItem $d.FullName -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Extension -eq '.txt' -and $_.Length -gt 0 } |
            ForEach-Object { $_.FullName })
    }
    [pscustomobject]@{
        fundos = @($fundos | Sort-Object -Unique)
        logos  = @($logos | Sort-Object -Unique)
    }
}

function Get-WTState {
    if (-not (Test-Path $wtPath)) { return $null }
    $j = $null
    try { $j = Read-Json $wtPath } catch { }
    if (-not $j -or -not $j.profiles -or -not $j.profiles.defaults) { return $null }
    $d = $j.profiles.defaults
    $face = $null; $size = $null
    if ($d.font) { $face = $d.font.face; $size = $d.font.size }
    return [pscustomobject]@{
        fontFace       = $face
        fontSize       = $size
        cursorShape    = $d.cursorShape
        padding        = $d.padding
        useAcrylic     = $d.useAcrylic
        opacity        = $d.opacity
        scrollbarState = $d.scrollbarState
        colorScheme    = $d.colorScheme
        antialiasingMode = $d.antialiasingMode
        intenseTextStyle = $d.intenseTextStyle
        tabTitle         = $d.tabTitle
        showTabsInTitlebar = $j.showTabsInTitlebar
        alwaysShowTabs     = $j.alwaysShowTabs
    }
}

function Set-WTAppearance($patch) {
    if (-not (Test-Path $wtPath)) { throw 'settings.json do Windows Terminal nao encontrado.' }
    $j = $null
    try { $j = Read-Json $wtPath } catch { }
    if (-not $j -or -not $j.profiles) { throw 'Nao consegui ler o settings.json do Windows Terminal.' }
    if (-not $j.profiles.defaults) {
        $j.profiles | Add-Member -NotePropertyName defaults -NotePropertyValue ([pscustomobject]@{}) -Force
    }
    $d = $j.profiles.defaults
    $p = @($patch.PSObject.Properties.Name)

    if ($p -contains 'fontFace' -or $p -contains 'fontSize') {
        if (-not $d.font) { $d | Add-Member -NotePropertyName font -NotePropertyValue ([pscustomobject]@{}) -Force }
        if ($p -contains 'fontFace' -and $patch.fontFace) { $d.font | Add-Member -NotePropertyName face -NotePropertyValue ([string]$patch.fontFace) -Force }
        if ($p -contains 'fontSize' -and $patch.fontSize) { $d.font | Add-Member -NotePropertyName size -NotePropertyValue ([int]$patch.fontSize) -Force }
    }
    foreach ($k in @('cursorShape', 'padding', 'scrollbarState', 'antialiasingMode', 'intenseTextStyle', 'tabTitle')) {
        if ($p -contains $k -and $patch.$k) { $d | Add-Member -NotePropertyName $k -NotePropertyValue ([string]$patch.$k) -Force }
    }
    if ($p -contains 'useAcrylic') { $d | Add-Member -NotePropertyName useAcrylic -NotePropertyValue ([bool]$patch.useAcrylic) -Force }
    if ($p -contains 'opacity') { $d | Add-Member -NotePropertyName opacity -NotePropertyValue ([int]$patch.opacity) -Force }
    if ($p -contains 'showTabsInTitlebar') { $j | Add-Member -NotePropertyName showTabsInTitlebar -NotePropertyValue ([bool]$patch.showTabsInTitlebar) -Force }
    if ($p -contains 'alwaysShowTabs') { $j | Add-Member -NotePropertyName alwaysShowTabs -NotePropertyValue ([bool]$patch.alwaysShowTabs) -Force }

    $novo = $j | ConvertTo-Json -Depth 100
    $novo | ConvertFrom-Json | Out-Null
    [System.IO.File]::WriteAllText($wtPath, $novo, $utf8)
}

function New-PaletaFromImagem([string]$img) {
    $media = '#1ED760'
    try {
        Add-Type -AssemblyName System.Drawing
        $f = Get-Item -LiteralPath $img
        if ($f.Length -le 40MB) {
            $bmp = [System.Drawing.Bitmap]::FromFile($f.FullName)
            try {
                $r = 0; $g = 0; $b = 0; $n = 0
                $px = [Math]::Max(1, [int]($bmp.Width / 40))
                $py = [Math]::Max(1, [int]($bmp.Height / 40))
                for ($x = 0; $x -lt $bmp.Width; $x += $px) {
                    for ($y = 0; $y -lt $bmp.Height; $y += $py) {
                        $c = $bmp.GetPixel($x, $y)
                        $r += $c.R; $g += $c.G; $b += $c.B; $n++
                    }
                }
                if ($n -gt 0) { $media = '#{0:X2}{1:X2}{2:X2}' -f [int]($r / $n), [int]($g / $n), [int]($b / $n) }
            } finally { $bmp.Dispose() }
        }
    } catch { }
    $claro  = Mix-Cor $media '#FFFFFF' 0.68
    $escuro = Mix-Cor $media '#000000' 0.84
    $meio   = Mix-Cor $media '#000000' 0.40
    $fake = '{"a":"' + $media + '","b":"' + $claro + '","c":"' + $escuro + '","d":"' + $meio + '"}'
    $esq = New-PaletaFromOmp $fake
    $esq['nome'] = 'Auto ' + $media.TrimStart('#')
    return $esq
}

function Invoke-CriarTema($b) {
    $nome = ([string]$b.nome).Trim()
    if (-not $nome) { throw 'Informe um nome para o tema.' }
    $slug = $nome
    $n = 2
    while (Test-Path (Join-Path $themesDir $slug)) { $slug = "$nome ($n)"; $n++ }
    $dir = Join-Path $themesDir $slug
    New-Item -ItemType Directory -Force -Path $dir | Out-Null

    $esq = $b.esquema
    if (-not $esq) {
        if ($b.fundo) { $esq = New-PaletaFromImagem ([string]$b.fundo) }
        elseif (-not (Test-Path $activeFile)) { throw 'Sem fundo e sem tema ativo para tirar as cores.' }
        else {
            $at = Read-Json (Join-Path $themesDir "$(Get-ActiveTheme)\theme.json")
            $esq = $at.esquema
        }
    }
    $esq | Add-Member -NotePropertyName nome -NotePropertyValue $slug -Force

    $ompFile = $null
    if ($b.omp) {
        $ompFile = (($slug -replace '[^A-Za-z0-9\-_]', '-').ToLower()) + '.omp.json'
        Write-Json (Join-Path $poshDir $ompFile) $b.omp
    }

    $t = [ordered]@{
        nome            = $slug
        criado          = (Get-Date).ToString('yyyy-MM-dd')
        logo            = $(if ($b.logo) { [string]$b.logo } else { $null })
        logoPaddingTop  = 0
        fundo           = $(if ($b.fundo) { [string]$b.fundo } else { $null })
        imagemOpacidade = 0.45
        opacidade       = 90
        fastfetch       = $true
        icone           = $null
        esquema         = $esq
        omp             = $ompFile
    }
    Write-Json (Join-Path $dir 'theme.json') $t

    $cmd = "@echo off`r`nchcp 65001 >nul`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"%~dp0..\_aplicar.ps1`" -Tema `"$slug`"`r`necho.`r`npause`r`n"
    Write-Text (Join-Path $dir 'Aplicar.cmd') $cmd

    $saida = ''
    if ($b.aplicar) { $saida = Invoke-Aplicar $slug }
    return [pscustomobject]@{ slug = $slug; omp = $ompFile; saida = $saida }
}

# ---------- cores ----------
function Convert-HexToRgb([string]$hex) {
    $h = $hex.TrimStart('#')
    if ($h.Length -ne 6) { return @(0, 0, 0) }
    return @([Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16))
}
function Get-Lum([string]$hex) {
    $c = Convert-HexToRgb $hex
    return (0.2126 * $c[0] + 0.7152 * $c[1] + 0.0722 * $c[2]) / 255
}
function Mix-Cor([string]$a, [string]$b, [double]$t) {
    if ($t -lt 0) { $t = 0 }; if ($t -gt 1) { $t = 1 }
    $ca = Convert-HexToRgb $a; $cb = Convert-HexToRgb $b
    $r = [int][Math]::Round($ca[0] + ($cb[0] - $ca[0]) * $t)
    $g = [int][Math]::Round($ca[1] + ($cb[1] - $ca[1]) * $t)
    $bl = [int][Math]::Round($ca[2] + ($cb[2] - $ca[2]) * $t)
    return ('#{0:X2}{1:X2}{2:X2}' -f $r, $g, $bl)
}
function Get-Hsl([string]$hex) {
    $c = Convert-HexToRgb $hex
    $r = $c[0] / 255.0; $g = $c[1] / 255.0; $b = $c[2] / 255.0
    $max = [Math]::Max($r, [Math]::Max($g, $b)); $min = [Math]::Min($r, [Math]::Min($g, $b))
    $l = ($max + $min) / 2.0
    if ($max -eq $min) { return @(0.0, 0.0, $l) }
    $d = $max - $min
    if ($l -gt 0.5) { $s = $d / (2.0 - $max - $min) } else { $s = $d / ($max + $min) }
    $h = 0.0
    if ($max -eq $r) { $h = (($g - $b) / $d) + $(if ($g -lt $b) { 6 } else { 0 }) }
    elseif ($max -eq $g) { $h = (($b - $r) / $d) + 2 }
    else { $h = (($r - $g) / $d) + 4 }
    return @((($h / 6.0) * 360.0), $s, $l)
}
function Convert-HslToHex([double]$h, [double]$s, [double]$l) {
    $h = (($h % 360) + 360) % 360
    $c = (1 - [Math]::Abs(2 * $l - 1)) * $s
    $x = $c * (1 - [Math]::Abs((($h / 60.0) % 2) - 1))
    $m = $l - $c / 2
    $r = 0; $g = 0; $b = 0
    if ($h -lt 60) { $r = $c; $g = $x }
    elseif ($h -lt 120) { $r = $x; $g = $c }
    elseif ($h -lt 180) { $g = $c; $b = $x }
    elseif ($h -lt 240) { $g = $x; $b = $c }
    elseif ($h -lt 300) { $r = $x; $b = $c }
    else { $r = $c; $b = $x }
    $ri = [int][Math]::Round(($r + $m) * 255); $gi = [int][Math]::Round(($g + $m) * 255); $bi = [int][Math]::Round(($b + $m) * 255)
    $ri = [Math]::Max(0, [Math]::Min(255, $ri)); $gi = [Math]::Max(0, [Math]::Min(255, $gi)); $bi = [Math]::Max(0, [Math]::Min(255, $bi))
    return ('#{0:X2}{1:X2}{2:X2}' -f $ri, $gi, $bi)
}

function New-PaletaFromOmp([string]$ompText) {
    $cores = @([regex]::Matches($ompText, '#[0-9A-Fa-f]{6}') | ForEach-Object { $_.Value.ToUpper() } | Sort-Object -Unique)
    if ($cores.Count -eq 0) { $cores = @('#1ED760', '#5865F2', '#E9EDF4', '#080B11') }
    $bg = $cores | Sort-Object { Get-Lum $_ } | Select-Object -First 1
    $fg = $cores | Sort-Object { Get-Lum $_ } -Descending | Select-Object -First 1
    if ((Get-Lum $fg) - (Get-Lum $bg) -lt 0.45) { $fg = Mix-Cor $fg '#FFFFFF' 0.5 }
    if ((Get-Lum $fg) - (Get-Lum $bg) -lt 0.45) { $fg = '#EDEFF5' }
    $accent = $cores | Sort-Object { (Get-Hsl $_)[1] } -Descending | Select-Object -First 1
    $accHsl = Get-Hsl $accent
    if ($accHsl[1] -lt 0.25) { $accent = $fg; $accHsl = Get-Hsl $accent }

    $slots = [ordered]@{
        red = 0; yellow = 60; green = 130; cyan = 180; blue = 220; purple = 275
    }
    $escuro = ((Get-Lum $bg) -lt 0.5)
    $baseL = $(if ($escuro) { 0.66 } else { 0.40 })
    $baseS = [Math]::Max(0.45, [Math]::Min(0.85, $accHsl[1]))

    $esq = [ordered]@{
        nome                = 'Importado'
        background          = $bg
        foreground          = $fg
        cursorColor         = $accent
        selectionBackground = (Mix-Cor $bg $accent 0.30)
    }
    foreach ($k in $slots.Keys) {
        $h = $slots[$k]
        # mistura o matiz base com o matiz de destaque do tema
        $hue = ($h * 0.8) + ($accHsl[0] * 0.2)
        $esq[$k] = (Convert-HslToHex $hue $baseS $baseL)
        $esq["bright$($k.Substring(0,1).ToUpper()+$k.Substring(1))"] = (Convert-HslToHex $hue $baseS ([Math]::Min(0.92, $baseL + 0.14)))
    }
    $esq['black'] = (Mix-Cor $bg $fg 0.14)
    $esq['brightBlack'] = (Mix-Cor $bg $fg 0.38)
    $esq['white'] = $fg
    $esq['brightWhite'] = (Mix-Cor $fg '#FFFFFF' 0.45)
    $esq['nome'] = 'Importado ' + $accent.TrimStart('#')
    return $esq
}

# ---------- ações ----------
function Invoke-Aplicar([string]$nome) {
    $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $applyPs1 -Tema $nome 2>&1 | Out-String
    return $out.Trim()
}

function Invoke-ImportOmp([string]$nome) {
    $safe = ($nome -replace '[^A-Za-z0-9\-_ ]', '').Trim()
    if (-not $safe) { throw 'Nome inválido.' }
    $url = "https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/main/themes/$safe.omp.json"
    $texto = (Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 25).Content
    if (-not $texto.Trim().StartsWith('{')) { throw 'Resposta inesperada do GitHub.' }
    $textoOriginal = $texto

    # enxuga: deixa so os segmentos uteis de prompt (sem idiomas, memória, nuvem, etc.)
    $json = $texto | ConvertFrom-Json
    $permitidos = @('path', 'git', 'status', 'time', 'executiontime', 'os', 'shell', 'session', 'text')
    $removidos = 0
    if ($json.blocks) {
        foreach ($blk in @($json.blocks)) {
            $novos = @()
            foreach ($sg in @($blk.segments)) {
                if ($permitidos -contains $sg.type) { $novos += $sg } else { $removidos++ }
            }
            $blk | Add-Member -NotePropertyName segments -NotePropertyValue $novos -Force
        }
        $blocos = @($json.blocks | Where-Object { @($_.segments).Count -gt 0 })
        $json | Add-Member -NotePropertyName blocks -NotePropertyValue $blocos -Force
        $texto = $json | ConvertTo-Json -Depth 30
    }

    # pasta nova, nunca sobrescreve tema existente
    $slug = $safe
    $n = 2
    while (Test-Path (Join-Path $themesDir $slug)) { $slug = "$safe ($n)"; $n++ }

    $tema = Join-Path $themesDir $slug
    New-Item -ItemType Directory -Force -Path $tema | Out-Null
    $ompFile = ($slug -replace '[^A-Za-z0-9\-_]', '-').ToLower() + '.omp.json'
    Write-Text (Join-Path $poshDir $ompFile) $texto

    $esq = New-PaletaFromOmp $textoOriginal
    $esq['nome'] = "OMP $safe"
    $t = [ordered]@{
        nome             = $safe
        criado           = (Get-Date).ToString('yyyy-MM-dd')
        origem           = 'oh-my-posh'
        logo             = $null
        logoPaddingTop   = 0
        fundo            = $null
        imagemOpacidade  = 0.45
        opacidade        = 90
        fastfetch         = $true
        icone            = $null
        esquema          = $esq
        omp              = $ompFile
    }
    Write-Json (Join-Path $tema 'theme.json') $t

    $cmd = "@echo off`r`nchcp 65001 >nul`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"%~dp0..\_aplicar.ps1`" -Tema `"$slug`"`r`necho.`r`npause`r`n"
    Write-Text (Join-Path $tema 'Aplicar.cmd') $cmd
    return [pscustomobject]@{ slug = $slug; omp = $ompFile; esquema = $esq; removidos = $removidos }
}

function Invoke-FixPaths {
    $feitos = @()
    if ($root.StartsWith($env:USERPROFILE, [StringComparison]::OrdinalIgnoreCase)) {
        $rel = $root.Substring($env:USERPROFILE.Length).TrimStart('\')
    }
    else { $rel = $root }
    $relThemes = "$rel\Themes"
    $rootThemes = "$root\Themes"

    # perfil do PowerShell: troca qualquer caminho antigo do projeto pelo atual
    if (Test-Path $profilePath) {
        $t = Read-Text $profilePath
        $antes = $t
        # 1) caminho absoluto entre aspas (ex.: 'C:\Users\...\Terminal Windows\Themes')
        $t = [regex]::Replace($t, "'[A-Za-z]:\\[^'\r\n]*(?:Terminal Windows|Terminal-Studio(?:-Manager)?)(?:\\Themes)?'", {
            param($m)
            if ($m.Value -match '(?i)\\Themes''$') { "'$rootThemes'" } else { "'$root'" }
        })
        # 2) caminho relativo entre aspas (ex.: 'Documents\Projeto Padrão\Terminal-Studio')
        $t = [regex]::Replace($t, "'[^':\r\n]*(?:Terminal Windows|Terminal-Studio(?:-Manager)?)(?:\\Themes)?'", {
            param($m)
            if ($m.Value -match '(?i)\\Themes''$') { "'$relThemes'" } else { "'$rel'" }
        })
        # 3) caminho absoluto sem aspas
        $abs = [regex]::Escape($env:USERPROFILE) + '[^''"\r\n]*(?:Terminal Windows|Terminal-Studio(?:-Manager)?)(?:\\Themes)?'
        $t = [regex]::Replace($t, $abs, {
            param($m)
            if ($m.Value -match '(?i)\\Themes$') { $rootThemes } else { $root }
        })
        if ($t -ne $antes) { Write-Text $profilePath $t; $feitos += 'perfil do PowerShell atualizado' }
    }

    # PATH do usuário
    $up = [Environment]::GetEnvironmentVariable('Path', 'User')
    $segs = @($up -split ';')
    $mudouPath = $false
    $novos = @()
    $binNovo = Join-Path $root 'bin'
    foreach ($s in $segs) {
        if ($s -and $s -ne $binNovo -and $s -match '(?i)\\Terminal( Windows|-Studio(-Manager)?)\\bin$') { $novos += $binNovo; $mudouPath = $true }
        elseif ($s) { $novos += $s }
    }
    if ($mudouPath) {
        $novos = @($novos | Select-Object -Unique)
        [Environment]::SetEnvironmentVariable('Path', ($novos -join ';'), 'User')
        $feitos += 'PATH do usuário atualizado'
    }

    # Windows Terminal: reaponta o fundo do projeto
    if (Test-Path $wtPath) {
        $raw = Read-Text $wtPath
        $m = [regex]::Match($raw, '("backgroundImage"\s*:\s*")((?:[^"\\]|\\.)*?)(")')
        if ($m.Success) {
            $atual = $m.Groups[2].Value.Replace('\\', '\')
            $baseBg = Join-Path $root 'backgrounds'
            if (-not $atual.StartsWith($baseBg, [StringComparison]::OrdinalIgnoreCase) -and $atual -match '(?i)\\Terminal( Windows|-Studio(-Manager)?)\\backgrounds\\') {
                $arq = Split-Path $atual -Leaf
                if (-not $arq) { $arq = 'background.gif' }
                $novoEsc = ($baseBg + '\' + $arq).Replace('\', '\\')
                $raw2 = $raw.Substring(0, $m.Index) + $m.Groups[1].Value + $novoEsc + $m.Groups[3].Value + $raw.Substring($m.Index + $m.Length)
                try { $raw2 | ConvertFrom-Json | Out-Null; Write-Text $wtPath $raw2; $feitos += 'fundo do Windows Terminal reapontado' }
                catch { }
            }
        }
    }

    # WezTerm: reaponta o bg_dir do projeto
    if (Test-Path $wezPath) {
        $wez = Read-Text $wezPath
        $m = [regex]::Match($wez, "(bg_dir\s*=\s*wezterm\.home_dir\s*\.\.\s*')([^']*)'")
        if ($m.Success) {
            $novo = '/' + ($rel -replace '\\', '/') + '/backgrounds'
            $atual = $m.Groups[2].Value
            if ($atual.TrimEnd('/') -ine $novo.TrimEnd('/') -and $atual -match '(?i)Terminal( Windows|-Studio(-Manager)?)/backgrounds') {
                $wez2 = $wez.Substring(0, $m.Index) + $m.Groups[1].Value + $novo + "'" + $wez.Substring($m.Index + $m.Length)
                Write-Text $wezPath $wez2
                $feitos += 'fundo do WezTerm reapontado'
            }
        }
    }

    if ($feitos.Count -eq 0) { $feitos += 'nada a corrigir' }
    return $feitos
}

function Invoke-Restore([string]$snap, [switch]$ComPerfil) {
    $dir = Join-Path $backupDir $snap
    if (-not (Test-Path $dir)) { throw "Backup não encontrado: $snap" }
    $ok = @()
    $wt = Join-Path $dir 'wt-settings.json'
    if (Test-Path $wt) { Copy-Item $wt $wtPath -Force; $ok += 'Windows Terminal' }
    $wez = Join-Path $dir 'wezterm.lua'
    if (Test-Path $wez) { Copy-Item $wez $wezPath -Force; $ok += 'WezTerm' }
    $prof = Join-Path $dir 'profile.ps1'
    if ($ComPerfil -and (Test-Path $prof)) { Write-Text $profilePath (Read-Text $prof); $ok += 'perfil do PowerShell' }
    return $ok
}

function Invoke-Appearance([string]$slug, $patch) {
    $dir = Join-Path $themesDir $slug
    $j = Join-Path $dir 'theme.json'
    if (-not (Test-Path $j)) { throw "Tema não encontrado: $slug" }
    $t = Read-Json $j
    $permitidos = @('nome', 'fundo', 'logo', 'logoPaddingTop', 'imagemOpacidade', 'opacidade', 'fundoAlinhamento', 'fundoModo', 'fastfetch', 'omp', 'icone', 'esquema')
    foreach ($p in $patch.PSObject.Properties) {
        if ($permitidos -contains $p.Name) {
            if ($p.Name -eq 'esquema' -and $p.Value) {
                foreach ($q in $p.Value.PSObject.Properties) { $t.esquema | Add-Member -NotePropertyName $q.Name -NotePropertyValue $q.Value -Force }
            }
            else { $t | Add-Member -NotePropertyName $p.Name -NotePropertyValue $p.Value -Force }
        }
    }
    Write-Json $j $t
    if ($patch.aplicar) {
        return (Invoke-Aplicar $slug)
    }
    return 'salvo'
}

# ---------- HTTP ----------
function Send-Bytes($ctx, [byte[]]$bytes, [string]$tipo) {
    $ctx.Response.ContentType = $tipo
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $ctx.Response.OutputStream.Close()
}
function Send-Json($ctx, $obj, [int]$status = 200) {
    $ctx.Response.StatusCode = $status
    $json = $obj | ConvertTo-Json -Depth 12
    Send-Bytes $ctx ($utf8.GetBytes($json)) 'application/json; charset=utf-8'
}
function Send-File($ctx, [string]$p) {
    $ext = [System.IO.Path]::GetExtension($p).ToLower()
    try { $ctx.Response.Headers['Cache-Control'] = 'no-store, no-cache, must-revalidate' } catch { }
    $tipo = switch ($ext) {
        '.html' { 'text/html; charset=utf-8' }
        '.css' { 'text/css; charset=utf-8' }
        '.js' { 'application/javascript; charset=utf-8' }
        '.json' { 'application/json; charset=utf-8' }
        '.svg' { 'image/svg+xml' }
        '.png' { 'image/png' }
        '.gif' { 'image/gif' }
        '.jpg' { 'image/jpeg' }
        '.jpeg' { 'image/jpeg' }
        '.webp' { 'image/webp' }
        '.txt' { 'text/plain; charset=utf-8' }
        default { 'application/octet-stream' }
    }
    $bytes = [System.IO.File]::ReadAllBytes($p)
    Send-Bytes $ctx $bytes $tipo
}
function Read-Body($ctx) {
    $sr = New-Object System.IO.StreamReader($ctx.Request.InputStream, $utf8)
    $t = $sr.ReadToEnd(); $sr.Close()
    if (-not $t.Trim()) { return $null }
    return ($t | ConvertFrom-Json)
}

$listener = $null
for ($p = $Port; $p -lt $Port + 10; $p++) {
    $l = New-Object System.Net.HttpListener
    $l.Prefixes.Add("http://localhost:$p/")
    try { $l.Start(); $listener = $l; $Port = $p; break }
    catch { try { $l.Close() } catch { } }
}
if (-not $listener) { Write-Host "Nenhuma porta livre entre $($Port) e $($Port + 9)." -ForegroundColor Yellow; exit 1 }
[System.IO.File]::WriteAllText((Join-Path $appDir 'porta.txt'), [string]$Port, $utf8)

Write-Host ''
Write-Host '  CUSTOMIZADOR DE TERMINAL' -ForegroundColor Cyan
Write-Host "  http://localhost:$Port/" -ForegroundColor Green
Write-Host "  projeto: $root" -ForegroundColor DarkGray
Write-Host '  Ctrl+C encerra.' -ForegroundColor DarkGray
Write-Host ''

if (-not $NoBrowser) { Start-Process "http://localhost:$Port/" }

while ($listener.IsListening) {
    try {
        $ctx = $listener.GetContext()
        $path = $ctx.Request.Url.AbsolutePath
        $method = $ctx.Request.HttpMethod

        if ($path -eq '/' -or $path -eq '/index.html') {
            Send-File $ctx (Join-Path $appDir 'index.html')
        }
        elseif ($path -match '^/(style\.css|app\.js|janela\.js|omp-list\.js|layouts\.js|conversor\.js|conversor\.html|icone-app\.jpg|marin-bg\.webp)$') {
            Send-File $ctx (Join-Path $appDir $path.TrimStart('/'))
        }
        elseif ($path -eq '/api/asset' -and $method -eq 'GET') {
            $alvo = $null
            $qPath = $ctx.Request.QueryString['path']
            $qSlug = $ctx.Request.QueryString['slug']
            $qTipo = $ctx.Request.QueryString['tipo']
            if ($qPath) {
                $alvo = Resolve-TemaAsset ([string]$qPath) $root
            }
            elseif ($qSlug -and $qTipo) {
                $dir = Get-TemaDirs | Where-Object { $_.Name -eq $qSlug } | Select-Object -First 1
                if ($dir) {
                    $tj = $null
                    try { $tj = Read-Json (Join-Path $dir.FullName 'theme.json') } catch { }
                    if ($tj) {
                        $rel = $null
                        if ($qTipo -eq 'fundo') { $rel = $tj.fundo }
                        elseif ($qTipo -eq 'logo') { $rel = $tj.logo }
                        if ($rel) { $alvo = Resolve-TemaAsset ([string]$rel) $dir.FullName }
                    }
                }
            }
            $rootFull = [System.IO.Path]::GetFullPath($root).TrimEnd('\') + '\'
            if (-not $alvo -or -not (Test-Path -LiteralPath $alvo -PathType Leaf)) {
                Send-Json $ctx @{ erro = 'Asset nao encontrado.' } 404
            }
            elseif (-not ([System.IO.Path]::GetFullPath($alvo).StartsWith($rootFull, [System.StringComparison]::OrdinalIgnoreCase))) {
                Send-Json $ctx @{ erro = 'Asset fora do projeto.' } 403
            }
            elseif ([System.IO.Path]::GetExtension($alvo).ToLower() -notin @('.gif', '.png', '.jpg', '.jpeg', '.webp', '.bmp', '.txt', '.svg')) {
                Send-Json $ctx @{ erro = 'Tipo de asset nao permitido.' } 403
            }
            else {
                Send-File $ctx $alvo
            }
        }
        elseif ($path -eq '/api/state') {
            Send-Json $ctx ([pscustomobject]@{
                raiz     = $root
                ativo    = (Get-ActiveTheme)
                temas    = @(Get-Themes)
                backups  = @(Get-Backups)
                caminhos = (Get-PathStatus)
                assets   = (Get-Assets)
                wt       = (Get-WTState)
            })
        }
        elseif ($path -eq '/api/theme' -and $method -eq 'GET') {
            $slug = $ctx.Request.QueryString['slug']
            $dir = Get-TemaDirs | Where-Object { $_.Name -eq $slug } | Select-Object -First 1
            if (-not $dir) { Send-Json $ctx @{ erro = 'Tema não encontrado' } 404 }
            else { Send-Json $ctx ([pscustomobject]@{ slug = $dir.Name; theme = (Read-Json (Join-Path $dir.FullName 'theme.json')) }) }
        }
        elseif ($path -eq '/api/omp-gallery' -and $method -eq 'GET') {
            $lista = $null
            $cache = Join-Path $appDir 'cache\omp-list.json'
            if (Test-Path $cache) {
                try { $lista = @((Read-Json $cache).nomes) } catch { }
            }
            if (-not $lista) {
                try {
                    $r = Invoke-RestMethod -Uri 'https://api.github.com/repos/JanDeDobbeleer/oh-my-posh/contents/themes' -Headers @{ 'User-Agent' = 'terminal-customizer' } -TimeoutSec 20
                    $lista = @($r | Where-Object { $_.name -like '*.omp.json' } | ForEach-Object { $_.name -replace '\.omp\.json$', '' } | Sort-Object)
                    New-Item -ItemType Directory -Force -Path (Split-Path $cache -Parent) | Out-Null
                    Write-Json $cache ([pscustomobject]@{ nomes = $lista; atualizado = (Get-Date).ToString('s') })
                } catch { $lista = @() }
            }
            Send-Json $ctx ([pscustomobject]@{ nomes = @($lista); local = @(Get-ChildItem $poshDir -Filter '*.omp.json' -File -ErrorAction SilentlyContinue | ForEach-Object { $_.BaseName -replace '\.omp$', '' }) })
        }
        elseif ($path -eq '/api/omp' -and $method -eq 'GET') {
            $slug = $ctx.Request.QueryString['slug']
            $bak = $ctx.Request.QueryString['bak']
            $dir = Get-TemaDirs | Where-Object { $_.Name -eq $slug } | Select-Object -First 1
            if (-not $dir) { Send-Json $ctx @{ erro = 'Tema nao encontrado' } 404 }
            else {
                $t = Read-Json (Join-Path $dir.FullName 'theme.json')
                $arq = $null; $omp = $null; $temBak = $false
                if ($t.omp) {
                    $arq = Join-Path $poshDir $t.omp
                    if ($bak -and (Test-Path ($arq + '.bak'))) { $omp = Read-Json ($arq + '.bak'); $temBak = $true }
                    elseif (Test-Path $arq) { $omp = Read-Json $arq; $temBak = Test-Path ($arq + '.bak') }
                }
                Send-Json $ctx ([pscustomobject]@{ arquivo = $t.omp; omp = $omp; temBackup = $temBak; usandoBackup = [bool]$bak })
            }
        }
        elseif ($path -eq '/api/apply' -and $method -eq 'POST') {
            $b = Read-Body $ctx
            if (-not $b.name) { Send-Json $ctx @{ erro = 'Informe o tema.' } 400 }
            else {
                $saida = Invoke-Aplicar $b.name
                Send-Json $ctx @{ ok = $true; saida = $saida; ativo = (Get-ActiveTheme) }
            }
        }
        elseif ($path -eq '/api/import' -and $method -eq 'POST') {
            $b = Read-Body $ctx
            if (-not $b.name) { Send-Json $ctx @{ erro = 'Informe o tema do Oh My Posh.' } 400 }
            else {
                $res = Invoke-ImportOmp $b.name
                Send-Json $ctx @{ ok = $true; resultado = $res }
            }
        }
        elseif ($path -eq '/api/appearance' -and $method -eq 'POST') {
            $b = Read-Body $ctx
            if (-not $b.slug) { Send-Json $ctx @{ erro = 'Informe o tema.' } 400 }
            else {
                $saida = Invoke-Appearance $b.slug $b.patch
                Send-Json $ctx @{ ok = $true; saida = $saida }
            }
        }
        elseif ($path -eq '/api/wt' -and $method -eq 'POST') {
            $b = Read-Body $ctx
            Set-WTAppearance $b
            Send-Json $ctx @{ ok = $true; wt = (Get-WTState) }
        }
        elseif ($path -eq '/api/omp/save' -and $method -eq 'POST') {
            $b = Read-Body $ctx
            if (-not $b.slug -or -not $b.id -or -not $b.omp) { throw 'Dados incompletos para salvar o layout.' }
            $dir = Join-Path $themesDir $b.slug
            if (-not (Test-Path $dir)) { throw 'Tema nao encontrado.' }
            $arquivo = ((($b.slug + '-' + $b.id) -replace '[^A-Za-z0-9\-_]', '-').ToLower()) + '.omp.json'
            $destino = Join-Path $poshDir $arquivo
            if ((Test-Path $destino) -and -not (Test-Path ($destino + '.bak'))) { Copy-Item $destino ($destino + '.bak') -Force }
            Write-Json $destino $b.omp
            $tj = Join-Path $dir 'theme.json'
            $t = Read-Json $tj
            $t | Add-Member -NotePropertyName omp -NotePropertyValue $arquivo -Force
            Write-Json $tj $t
            $saida = ''
            if ($b.aplicar) { $saida = Invoke-Aplicar $b.slug }
            Send-Json $ctx @{ ok = $true; arquivo = $arquivo; saida = $saida }
        }
        elseif ($path -eq '/api/paleta' -and $method -eq 'POST') {
            $b = Read-Body $ctx
            if (-not $b.imagem) { Send-Json $ctx @{ erro = 'Informe a imagem.' } 400 }
            elseif (-not (Test-Path $b.imagem)) { Send-Json $ctx @{ erro = 'Imagem nao encontrada.' } 404 }
            else { Send-Json $ctx @{ ok = $true; esquema = (New-PaletaFromImagem ([string]$b.imagem)) } }
        }
        elseif ($path -eq '/api/criar' -and $method -eq 'POST') {
            $b = Read-Body $ctx
            $r = Invoke-CriarTema $b
            Send-Json $ctx @{ ok = $true; resultado = $r }
        }
        elseif ($path -eq '/api/fix-paths' -and $method -eq 'POST') {
            Send-Json $ctx @{ ok = $true; feitos = @(Invoke-FixPaths) }
        }
        elseif ($path -eq '/api/restore' -and $method -eq 'POST') {
            $b = Read-Body $ctx
            $ok = @(Invoke-Restore $b.snapshot -ComPerfil:([bool]$b.comPerfil))
            Send-Json $ctx @{ ok = $true; restaurado = $ok }
        }
        elseif ($path -eq '/api/restore-orig' -and $method -eq 'POST') {
            $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $applyPs1 -Restaurar 2>&1 | Out-String
            if (Test-Path $profilePath) { Write-Text $profilePath (Read-Text $profilePath) }
            Send-Json $ctx @{ ok = $true; saida = $out.Trim() }
        }
        else {
            Send-Json $ctx @{ erro = "Rota não encontrada: $path" } 404
        }
    }
    catch {
        try { Send-Json $ctx @{ erro = $_.Exception.Message } 500 } catch { }
    }
}
