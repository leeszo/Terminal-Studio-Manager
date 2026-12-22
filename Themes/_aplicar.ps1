# ============================================================
#  TEMAS do terminal - aplica PALETA + LOGO + FUNDO + ICONE
#
#  Uso:
#    _aplicar.ps1 -Tema <nome>     aplica um tema (pasta com theme.json)
#    _aplicar.ps1 -Salvar [nome]   salva o estado atual como tema
#    _aplicar.ps1 -Icone <png>     troca o icone da aba
#    _aplicar.ps1 -SemIcone        volta o icone padrao
#    _aplicar.ps1 -BackupOrig      salva o estado atual em _orig\
#    _aplicar.ps1 -Restaurar       volta tudo pro _orig\
#    _aplicar.ps1                  lista os temas
#
#  Cada tema = Themes\<nome>\theme.json
# ============================================================
param(
    [string]$Tema,
    [string]$Salvar,
    [string]$Icone,
    [switch]$SemIcone,
    [switch]$BackupOrig,
    [switch]$Restaurar
)

$ErrorActionPreference = 'Stop'

$themesRoot = $PSScriptRoot
$root       = Split-Path $themesRoot -Parent
$logoDir    = Join-Path $root 'logos'
$bgDir      = Join-Path $root 'backgrounds'
$origDir    = Join-Path $themesRoot '_orig'
$backupDir  = Join-Path $themesRoot '_backup'
$activeFile = Join-Path $themesRoot 'active.txt'

$wtPath  = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
$wezPath = Join-Path $env:USERPROFILE '.wezterm.lua'
$ffDir   = Join-Path $env:APPDATA 'fastfetch'

$utf8 = New-Object System.Text.UTF8Encoding($false)

foreach ($d in @($logoDir, $bgDir, $backupDir)) {
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
}

$SchemeKeys = @(
    'background', 'foreground', 'cursorColor', 'selectionBackground',
    'black', 'red', 'green', 'yellow', 'blue', 'purple', 'cyan', 'white',
    'brightBlack', 'brightRed', 'brightGreen', 'brightYellow',
    'brightBlue', 'brightPurple', 'brightCyan', 'brightWhite'
)

# ------------------------------------------------------------
#  helpers
# ------------------------------------------------------------
function Get-TemaDirs {
    return @(Get-ChildItem $themesRoot -Directory -ErrorAction SilentlyContinue |
        Where-Object {
            $_.Name -notlike '_*' -and $_.Name -ne 'posh' -and $_.Name -ne 'prompts' -and
            (Test-Path (Join-Path $_.FullName 'theme.json'))
        } | Sort-Object Name)
}

function Resolve-Tema {
    param([string]$Name)
    $dirs = Get-TemaDirs
    if ($Name -match '^\d+$') {
        $i = [int]$Name - 1
        if ($i -ge 0 -and $i -lt $dirs.Count) { return $dirs[$i] }
        return $null
    }
    $hit = $dirs | Where-Object { $_.Name -eq $Name } | Select-Object -First 1
    if (-not $hit) { $hit = $dirs | Where-Object { $_.Name -like "*$Name*" } | Select-Object -First 1 }
    return $hit
}

function Resolve-Asset {
    param([string]$P, [string]$Base)
    if (-not $P) { return $null }
    if ([System.IO.Path]::IsPathRooted($P)) { return $P }
    return (Join-Path $Base $P)
}

function Link-Or-Copy {
    param([string]$Target, [string]$Dest)
    if ($Target -eq $Dest) { return }
    if (Test-Path $Dest) { Remove-Item $Dest -Force -ErrorAction SilentlyContinue }
    try { New-Item -ItemType HardLink -Path $Dest -Target $Target -ErrorAction Stop | Out-Null }
    catch { Copy-Item -LiteralPath $Target -Destination $Dest -Force }
}

function New-Slug {
    param([string]$Text)
    $s = $Text.ToLower() -replace '[^a-z0-9]+', '-'
    $s = $s.Trim('-')
    if (-not $s) { $s = 'tema-' + (Get-Date -Format 'yyyyMMdd-HHmmss') }
    return $s
}

# ---- ascii art: colorida com a paleta do FUNDO do tema -------------
# A arte sai num tom puxado do fundo (nao igual, um pouco mais claro
# no tema escuro / mais escuro no claro) com um toque do acento.
function Convert-HexToRgb {
    param([string]$Hex)
    $h = $Hex.TrimStart('#')
    return @([Convert]::ToInt32($h.Substring(0,2),16), [Convert]::ToInt32($h.Substring(2,2),16), [Convert]::ToInt32($h.Substring(4,2),16))
}

function Mix-Cor {
    param([string]$A, [string]$B, [double]$T)
    $x = Convert-HexToRgb $A
    $y = Convert-HexToRgb $B
    $out = @()
    for ($k = 0; $k -lt 3; $k++) {
        $v = [int][Math]::Round($x[$k] + ($y[$k] - $x[$k]) * $T)
        if ($v -lt 0) { $v = 0 }
        if ($v -gt 255) { $v = 255 }
        $out += $v
    }
    return ('#{0:X2}{1:X2}{2:X2}' -f $out[0], $out[1], $out[2])
}

function Get-Lum {
    param([string]$Hex)
    $x = Convert-HexToRgb $Hex
    $f = @(0.2126, 0.7152, 0.0722)
    $l = 0.0
    for ($i = 0; $i -lt 3; $i++) {
        $v = $x[$i] / 255.0
        if ($v -le 0.03928) { $v = $v / 12.92 } else { $v = [Math]::Pow((($v + 0.055) / 1.055), 2.4) }
        $l += $f[$i] * $v
    }
    return $l
}

function Get-LogoCores {
    param([string]$Bg, [string]$Accent)
    if ((Get-Lum $Bg) -lt 0.5) {
        return @((Mix-Cor $Bg '#FFFFFF' 0.62), (Mix-Cor $Bg $Accent 0.80))
    }
    return @((Mix-Cor $Bg '#000000' 0.72), (Mix-Cor (Mix-Cor $Bg $Accent 0.75) '#000000' 0.30))
}

function Write-LogoColorida {
    param([string]$Src, [string]$Dest, [string]$C1, [string]$C2)
    $raw = [System.IO.File]::ReadAllText($Src, $utf8)
    $lines = $raw -split "`r?`n"
    while ($lines.Count -gt 1 -and $lines[$lines.Count-1].Trim().Length -eq 0) {
        $lines = $lines[0..($lines.Count-2)]
    }
    $n = $lines.Count
    $sb = New-Object System.Text.StringBuilder
    $esc = ([char]27).ToString()
    for ($i = 0; $i -lt $n; $i++) {
        $line = $lines[$i]
        if ($line.Trim().Length -gt 0) {
            $tt = 0.0
            if ($n -gt 1) { $tt = $i / ($n - 1) }
            $col = Mix-Cor $C1 $C2 $tt
            $rgb = Convert-HexToRgb $col
            [void]$sb.Append($esc + '[38;2;' + $rgb[0] + ';' + $rgb[1] + ';' + $rgb[2] + 'm')
            [void]$sb.Append($line)
            [void]$sb.Append($esc + '[0m')
        }
        if ($i -lt $n - 1) { [void]$sb.Append("`n") }
    }
    [System.IO.File]::WriteAllText($Dest, $sb.ToString(), $utf8)
}

function Get-ActiveTheme {
    if (Test-Path $activeFile) {
        try { return ([System.IO.File]::ReadAllText($activeFile)).Trim() } catch { return '' }
    }
    return ''
}

function Set-ActiveTheme {
    param([string]$Name)
    [System.IO.File]::WriteAllText($activeFile, $Name, $utf8)
}

function Get-CurrentColor {
    if (Test-Path $wtPath) {
        $m = [regex]::Match([System.IO.File]::ReadAllText($wtPath), '"background"\s*:\s*"(#[0-9A-Fa-f]{6})"')
        if ($m.Success) { return $m.Groups[1].Value }
    }
    return ''
}

function Get-CurrentBgFile {
    return (Get-ChildItem $bgDir -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like 'background.*' } | Select-Object -First 1)
}

# ---- paleta no Windows Terminal ----------------------------------
function Set-WTScheme {
    param($S)
    if (-not $S) { return }
    if (-not (Test-Path $wtPath)) { return }

    $name = $S.nome
    if (-not $name) { $name = 'Tema' }

    $lines = @()
    $lines += '        {'
    $lines += '            "name": "' + $name + '",'
    foreach ($k in $SchemeKeys) {
        $v = $S.$k
        if ($v) { $lines += '            "' + $k + '": "' + $v + '",' }
    }
    $lines[$lines.Count - 1] = $lines[$lines.Count - 1].TrimEnd(',')
    $lines += '        }'
    $block = $lines -join "`r`n"

    $raw = [System.IO.File]::ReadAllText($wtPath)

    $arrM = [regex]::Match($raw, '"schemes"\s*:\s*\[')
    if ($arrM.Success) {
        $arrOpen = $arrM.Index + $arrM.Length - 1
        $depth = 0; $i = $arrOpen; $arrEnd = -1; $inStr = $false; $esc = $false
        while ($i -lt $raw.Length) {
            $ch = $raw[$i]
            if ($inStr) {
                if ($esc) { $esc = $false }
                elseif ($ch -eq '\') { $esc = $true }
                elseif ($ch -eq '"') { $inStr = $false }
            }
            else {
                if ($ch -eq '"') { $inStr = $true }
                elseif ($ch -eq '[') { $depth++ }
                elseif ($ch -eq ']') { $depth--; if ($depth -eq 0) { $arrEnd = $i; break } }
            }
            $i++
        }

        if ($arrEnd -gt $arrOpen) {
            $arr = $raw.Substring($arrOpen, $arrEnd - $arrOpen + 1)
            $nm = [regex]::Match($arr, '"name"\s*:\s*"' + [regex]::Escape($name) + '"')
            $objStart = -1
            if ($nm.Success) { $objStart = $arr.LastIndexOf('{', $nm.Index) }
            else { $objStart = $arr.IndexOf('{') }

            if ($objStart -ge 0) {
                $depth = 0; $i = $objStart; $objEnd = -1; $inStr = $false; $esc = $false
                while ($i -lt $arr.Length) {
                    $ch = $arr[$i]
                    if ($inStr) {
                        if ($esc) { $esc = $false }
                        elseif ($ch -eq '\') { $esc = $true }
                        elseif ($ch -eq '"') { $inStr = $false }
                    }
                    else {
                        if ($ch -eq '"') { $inStr = $true }
                        elseif ($ch -eq '{') { $depth++ }
                        elseif ($ch -eq '}') { $depth--; if ($depth -eq 0) { $objEnd = $i; break } }
                    }
                    $i++
                }
                if ($objEnd -gt $objStart) {
                    $arr = $arr.Substring(0, $objStart) + $block + $arr.Substring($objEnd + 1)
                }
            }
            else {
                $arr = $arr.Substring(0, 1) + "`r`n" + $block + "`r`n    " + $arr.Substring(1)
            }

            $raw = $raw.Substring(0, $arrOpen) + $arr + $raw.Substring($arrEnd + 1)
            [System.IO.File]::WriteAllText($wtPath, $raw, $utf8)
        }
    }

    # aponta o profile pro esquema
    $raw = [System.IO.File]::ReadAllText($wtPath)
    if ($raw -match '"colorScheme"\s*:\s*"[^"]*"') {
        $raw = [regex]::new('"colorScheme"\s*:\s*"[^"]*"').Replace($raw, '"colorScheme": "' + $name + '"', 1)
    }
    else {
        $raw = [regex]::new('("defaults"\s*:\s*\{)').Replace($raw, '${1}' + "`r`n            " + '"colorScheme": "' + $name + '",', 1)
    }
    [System.IO.File]::WriteAllText($wtPath, $raw, $utf8)
}

# ---- paleta no WezTerm -------------------------------------------
function Set-WezPalette {
    param($S)
    if (-not $S) { return }
    if (-not (Test-Path $wezPath)) { return }

    $raw = [System.IO.File]::ReadAllText($wezPath)
    $ansi   = @('black', 'red', 'green', 'yellow', 'blue', 'purple', 'cyan', 'white')
    $bright = @('brightBlack', 'brightRed', 'brightGreen', 'brightYellow', 'brightBlue', 'brightPurple', 'brightCyan', 'brightWhite')

    $a = ($ansi   | ForEach-Object { "    '" + $S.$_ + "'," }) -join "`r`n"
    $b = ($bright | ForEach-Object { "    '" + $S.$_ + "'," }) -join "`r`n"

    $raw = [regex]::new('(ansi\s*=\s*\{).*?(\},)', 'Singleline').Replace($raw, "`$1`r`n$a`r`n  `$2", 1)
    $raw = [regex]::new('(brights\s*=\s*\{).*?(\},)', 'Singleline').Replace($raw, "`$1`r`n$b`r`n  `$2", 1)

    if ($S.foreground) { $raw = [regex]::new("foreground\s*=\s*'#[0-9A-Fa-f]{6}'").Replace($raw, "foreground = '$($S.foreground)'", 1) }
    if ($S.background) { $raw = [regex]::new("background\s*=\s*'#[0-9A-Fa-f]{6}'").Replace($raw, "background = '$($S.background)'", 1) }
    if ($S.cursorColor) { $raw = [regex]::new("cursor_bg\s*=\s*'#[0-9A-Fa-f]{6}'").Replace($raw, "cursor_bg = '$($S.cursorColor)'", 1) }
    if ($S.selectionBackground) { $raw = [regex]::new("selection_bg\s*=\s*'#[0-9A-Fa-f]{6}'").Replace($raw, "selection_bg = '$($S.selectionBackground)'", 1) }

    [System.IO.File]::WriteAllText($wezPath, $raw, $utf8)
}

# ---- fundo / opacidade -------------------------------------------
function Set-Opacity {
    param([string]$Value)
    if (-not $Value -or $Value -notmatch '^\d+$') { return }
    if (-not (Test-Path $wtPath)) { return }
    $raw = [System.IO.File]::ReadAllText($wtPath)
    $new = [regex]::new('"opacity"\s*:\s*\d+').Replace($raw, '"opacity": ' + $Value, 1)
    if ($new -ne $raw) { [System.IO.File]::WriteAllText($wtPath, $new, $utf8) }
    Write-Host "  opacidade: $Value%" -ForegroundColor Green
}

function Set-WTBackgroundImage {
    param([string]$Path, [double]$Opacity = 0.35, [string]$Align = 'center', [string]$Stretch = 'uniformToFill', [switch]$Clear)
    if (-not (Test-Path $wtPath)) { return $false }
    $raw = [System.IO.File]::ReadAllText($wtPath)
    $clean = [regex]::Replace($raw, '\r?\n[ \t]*"backgroundImage[A-Za-z]*"\s*:\s*("[^"]*"|[^,}\r\n]+),?', '')

    if ($Clear) {
        if ($clean -ne $raw) { [System.IO.File]::WriteAllText($wtPath, $clean, $utf8) }
        return $true
    }

    if (-not $Align)   { $Align = 'center' }
    if (-not $Stretch) { $Stretch = 'uniformToFill' }

    $escaped = $Path.Replace('\', '\\')
    $op = $Opacity.ToString([System.Globalization.CultureInfo]::InvariantCulture)
    $block = "`r`n" +
        '            "backgroundImage": "' + $escaped + '",' + "`r`n" +
        '            "backgroundImageOpacity": ' + $op + ',' + "`r`n" +
        '            "backgroundImageAlignment": "' + $Align + '",' + "`r`n" +
        '            "backgroundImageStretchMode": "' + $Stretch + '",'

    $m = [regex]::Match($clean, '"defaults"\s*:\s*\{')
    if (-not $m.Success) { return $false }
    $idx = $m.Index + $m.Length
    [System.IO.File]::WriteAllText($wtPath, $clean.Substring(0, $idx) + $block + $clean.Substring($idx), $utf8)
    return $true
}

function Set-BgPath {
    param([string]$Path, [double]$Opacity = 0.35, [string]$Align = 'center', [string]$Stretch = 'uniformToFill')
    if (-not $Path) {
        Get-ChildItem $bgDir -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like 'background.*' } | Remove-Item -Force -ErrorAction SilentlyContinue
        [void](Set-WTBackgroundImage -Clear)
        Write-Host '  fundo    : sem imagem' -ForegroundColor DarkGray
        return
    }
    if (-not (Test-Path $Path)) { Write-Warning "  fundo nao encontrado: $Path"; return }

    $dest = Join-Path $bgDir ('background' + [System.IO.Path]::GetExtension($Path))
    $same = $false
    try { $same = ((Resolve-Path $Path).Path -eq (Resolve-Path $dest).Path) } catch { $same = $false }

    if (-not $same) {
        Get-ChildItem $bgDir -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like 'background.*' } | Remove-Item -Force -ErrorAction SilentlyContinue
        Link-Or-Copy $Path $dest
    }
    [void](Set-WTBackgroundImage -Path $dest -Opacity $Opacity -Align $Align -Stretch $Stretch)
    Write-Host "  fundo    : $(Split-Path $Path -Leaf)  (opacidade $Opacity, $Align/$Stretch)" -ForegroundColor Green
}

# ---- logo --------------------------------------------------------
function Set-LogoPath {
    param([string]$Path)
    if (-not $Path) { Write-Host '  logo     : (mantido)' -ForegroundColor DarkGray; return }
    if (-not (Test-Path $Path)) { Write-Warning "  logo nao encontrado: $Path"; return }
    $leaf = Split-Path $Path -Leaf
    $srcDir = (Resolve-Path (Split-Path $Path -Parent)).Path
    if ($srcDir -ne (Resolve-Path $logoDir).Path) { Link-Or-Copy $Path (Join-Path $logoDir $leaf) }
    [System.IO.File]::WriteAllText((Join-Path $logoDir 'active.txt'), $leaf, $utf8)
    Write-Host "  logo     : $leaf" -ForegroundColor Green
}

# ---- icone da aba ------------------------------------------------
function Set-WTIcon {
    param([string]$Path, [switch]$Clear)
    if (-not (Test-Path $wtPath)) { return }
    $raw = [System.IO.File]::ReadAllText($wtPath)
    $guid = '61c54bbd-c2c6-5271-96e7-009a87ff44bf'
    $m = [regex]::Match($raw, '"guid"\s*:\s*"\{' + $guid + '\}"')
    if (-not $m.Success) { Write-Warning 'Perfil do PowerShell nao encontrado no WT'; return }

    $start = $raw.LastIndexOf('{', $m.Index)
    if ($start -lt 0) { return }

    $depth = 0; $i = $start; $end = -1; $inStr = $false; $esc = $false
    while ($i -lt $raw.Length) {
        $ch = $raw[$i]
        if ($inStr) {
            if ($esc) { $esc = $false }
            elseif ($ch -eq '\') { $esc = $true }
            elseif ($ch -eq '"') { $inStr = $false }
        }
        else {
            if ($ch -eq '"') { $inStr = $true }
            elseif ($ch -eq '{') { $depth++ }
            elseif ($ch -eq '}') { $depth--; if ($depth -eq 0) { $end = $i; break } }
        }
        $i++
    }
    if ($end -lt 0) { return }

    $block = $raw.Substring($start, $end - $start + 1)
    $clean = [regex]::Replace($block, '\r?\n[ \t]*"icon"\s*:\s*"[^"]*",?', '')

    if (-not $Clear) {
        if (-not (Test-Path $Path)) { Write-Warning "Icone nao encontrado: $Path"; return }
        $escaped = $Path.Replace('\', '\\')
        $inner = $clean.Substring(1, $clean.Length - 2)
        $im = [regex]::Match($inner, '\r?\n([ \t]+)')
        $ind = if ($im.Success) { $im.Groups[1].Value } else { '                ' }
        $inner = "`r`n" + $ind + '"icon": "' + $escaped + '",' + $inner
        $clean = '{' + $inner + '}'
    }

    $new = $raw.Substring(0, $start) + $clean + $raw.Substring($end + 1)
    if ($new -ne $raw) { [System.IO.File]::WriteAllText($wtPath, $new, $utf8) }
}

# ---- snapshots ---------------------------------------------------
function Save-Snapshot {
    param([string]$Dest)
    New-Item -ItemType Directory -Force -Path $Dest | Out-Null

    if (Test-Path $wtPath)  { Copy-Item $wtPath  (Join-Path $Dest 'wt-settings.json') -Force }
    if (Test-Path $wezPath) { Copy-Item $wezPath (Join-Path $Dest 'wezterm.lua')      -Force }

    if (Test-Path $ffDir) {
        $d = Join-Path $Dest 'fastfetch'
        New-Item -ItemType Directory -Force -Path $d | Out-Null
        Get-ChildItem $ffDir -Filter *.jsonc -File | Copy-Item -Destination $d -Force
    }
    if (Test-Path $PROFILE) { Copy-Item $PROFILE (Join-Path $Dest 'profile.ps1') -Force }

    $active = Join-Path $logoDir 'active.txt'
    if (Test-Path $active) {
        New-Item -ItemType Directory -Force -Path (Join-Path $Dest 'logos') | Out-Null
        Copy-Item $active (Join-Path $Dest 'logos\active.txt') -Force
    }

    $meta = [ordered]@{
        criado  = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        cor     = Get-CurrentColor
        tema    = Get-ActiveTheme
        profile = $PROFILE
        wt      = $wtPath
        wezterm = $wezPath
    }
    [System.IO.File]::WriteAllText((Join-Path $Dest 'META.json'), ($meta | ConvertTo-Json), $utf8)
}

function Restore-Orig {
    if (-not (Test-Path $origDir)) { throw "Pasta _orig nao existe. Rode: _aplicar.ps1 -BackupOrig" }

    if (Test-Path (Join-Path $origDir 'wt-settings.json')) { Copy-Item (Join-Path $origDir 'wt-settings.json') $wtPath  -Force }
    if (Test-Path (Join-Path $origDir 'wezterm.lua'))      { Copy-Item (Join-Path $origDir 'wezterm.lua')      $wezPath -Force }
    if (Test-Path (Join-Path $origDir 'profile.ps1'))      { Copy-Item (Join-Path $origDir 'profile.ps1')      $PROFILE -Force }

    $ff = Join-Path $origDir 'fastfetch'
    if (Test-Path $ff) {
        if (-not (Test-Path $ffDir)) { New-Item -ItemType Directory -Force -Path $ffDir | Out-Null }
        Get-ChildItem $ff -Filter *.jsonc -File | Copy-Item -Destination $ffDir -Force
    }
    if (Test-Path (Join-Path $origDir 'logos\active.txt')) {
        Copy-Item (Join-Path $origDir 'logos\active.txt') (Join-Path $logoDir 'active.txt') -Force
    }

    Get-ChildItem $bgDir -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like 'background.*' } | Remove-Item -Force -ErrorAction SilentlyContinue

    Set-ActiveTheme '(original)'
    if (Test-Path $wezPath) { (Get-Item $wezPath).LastWriteTime = Get-Date }
    Write-Host ''
    Write-Host 'Restaurado o estado original (_orig).' -ForegroundColor Green
}

# ---- salvar tema atual -------------------------------------------
function Save-Theme {
    param([string]$Nome)
    if (-not $Nome) { $Nome = Read-Host 'Nome do tema' }
    if (-not $Nome) { return }

    $safe = ($Nome -replace '[\\/:*?"<>|]', '').Trim()
    if (-not $safe) { $safe = New-Slug $Nome }
    $dir = Join-Path $themesRoot $safe
    New-Item -ItemType Directory -Force -Path $dir | Out-Null

    $logoPath = $null
    $a = Join-Path $logoDir 'active.txt'
    if (Test-Path $a) {
        $leaf = ''
        try { $leaf = ([System.IO.File]::ReadAllText($a)).Trim() } catch { }
        if ($leaf) {
            $p = Join-Path $logoDir $leaf
            if (Test-Path $p) { $logoPath = (Resolve-Path $p).Path }
        }
    }

    $bg = Get-CurrentBgFile
    $bgPath = $null
    if ($bg) { $bgPath = $bg.FullName }

    $op = ''
    $imgOp = 0.35
    $icone = $null
    if (Test-Path $wtPath) {
        $raw = [System.IO.File]::ReadAllText($wtPath)
        $m = [regex]::Match($raw, '"opacity"\s*:\s*(\d+)')
        if ($m.Success) { $op = $m.Groups[1].Value }
        $m2 = [regex]::Match($raw, '"backgroundImageOpacity"\s*:\s*([\d.]+)')
        if ($m2.Success) { $imgOp = [double]$m2.Groups[1].Value }
        $m3 = [regex]::Match($raw, '"icon"\s*:\s*"([^"]+)"')
        if ($m3.Success) { $icone = $m3.Groups[1].Value.Replace('\\', '\') }
    }

    $omp = $null
    $cu = Get-ActiveTheme
    if ($cu) {
        $cj = Join-Path $themesRoot "$cu\theme.json"
        if (Test-Path $cj) { try { $omp = (Get-Content $cj -Raw | ConvertFrom-Json).omp } catch { } }
    }

    # esquema atual (pega do WT)
    $esquema = $null
    if (Test-Path $wtPath) {
        try {
            $j = Get-Content $wtPath -Raw | ConvertFrom-Json
            $nome = $j.profiles.defaults.colorScheme
            $s = $j.schemes | Where-Object { $_.name -eq $nome } | Select-Object -First 1
            if (-not $s) { $s = $j.schemes | Select-Object -First 1 }
            if ($s) { $esquema = $s }
        }
        catch { }
    }

    $obj = [ordered]@{
        nome            = $Nome
        criado          = (Get-Date).ToString('yyyy-MM-dd HH:mm')
        logo            = $logoPath
        fundo           = $bgPath
        imagemOpacidade = $imgOp
        omp             = $omp
        icone           = $icone
        esquema         = $esquema
    }
    if ($op) { $obj.opacidade = [int]$op }

    [System.IO.File]::WriteAllText((Join-Path $dir 'theme.json'), ($obj | ConvertTo-Json -Depth 6), $utf8)

    $cmd = "@echo off`r`n" +
           "chcp 65001 >nul`r`n" +
           "powershell -NoProfile -ExecutionPolicy Bypass -File `"%~dp0..\_aplicar.ps1`" -Tema `"$safe`"`r`n" +
           "echo.`r`npause`r`n"
    [System.IO.File]::WriteAllText((Join-Path $dir 'Aplicar.cmd'), $cmd, $utf8)

    Write-Host ''
    Write-Host "Tema salvo: $Nome" -ForegroundColor Green
    Write-Host "  pasta  : Themes\$safe" -ForegroundColor Green
}

function Show-Temas {
    $active = Get-ActiveTheme
    Write-Host ''
    Write-Host ' TEMAS' -ForegroundColor Cyan
    Write-Host ' ---------------------------------------------'
    $dirs = Get-TemaDirs
    if ($dirs.Count -eq 0) { Write-Host '  (nenhum)'; return }
    $i = 1
    foreach ($d in $dirs) {
        $nome = $d.Name
        try { $nome = (Get-Content (Join-Path $d.FullName 'theme.json') -Raw | ConvertFrom-Json).nome } catch { }
        $mark = if ($d.Name -eq $active) { '*' } else { ' ' }
        ' {0} {1,2}. {2,-24} {3}' -f $mark, $i, $d.Name, $nome
        $i++
    }
    Write-Host ''
}

# ------------------------------------------------------------
#  main
# ------------------------------------------------------------
if ($PSBoundParameters.ContainsKey('Icone') -or $SemIcone) {
    if ($SemIcone) { Set-WTIcon -Clear; Write-Host 'Icone da aba removido.' -ForegroundColor Green }
    else { Set-WTIcon $Icone; Write-Host "Icone da aba: $Icone" -ForegroundColor Green }
    return
}

if ($BackupOrig) { Save-Snapshot $origDir; Write-Host "Estado atual salvo em: $origDir" -ForegroundColor Green; return }
if ($Restaurar) { Restore-Orig; return }
if ($PSBoundParameters.ContainsKey('Salvar')) { Save-Theme $Salvar; return }
if (-not $Tema) { Show-Temas; return }

$dir = Resolve-Tema $Tema
if (-not $dir) {
    Write-Host "Tema nao encontrado: $Tema" -ForegroundColor Yellow
    Show-Temas
    exit 1
}

$t = Get-Content (Join-Path $dir.FullName 'theme.json') -Raw | ConvertFrom-Json
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
Save-Snapshot (Join-Path $backupDir "$stamp-$($dir.Name)")
$temaDir = $dir.FullName

Write-Host ''
Write-Host "Aplicando tema: $($t.nome)" -ForegroundColor Cyan
Write-Host ' ---------------------------------------------'

# 1. paleta
if ($t.esquema) {
    Set-WTScheme $t.esquema
    Set-WezPalette $t.esquema
    Write-Host "  paleta   : $($t.esquema.nome)  ($($t.esquema.background))" -ForegroundColor Green
}
elseif ($t.cor) {
    if (Test-Path $wtPath) {
        $raw = [System.IO.File]::ReadAllText($wtPath)
        $new = [regex]::new('"background"\s*:\s*"#[0-9A-Fa-f]{6}"').Replace($raw, '"background": "' + $t.cor + '"', 1)
        if ($new -ne $raw) { [System.IO.File]::WriteAllText($wtPath, $new, $utf8) }
    }
    Write-Host "  cor      : $($t.cor)" -ForegroundColor Green
}

# 2. logo / fundo / opacidade / icone
$op = 0.35
if ($null -ne $t.imagemOpacidade) { $op = [double]$t.imagemOpacidade }

$align = 'center'
$stretch = 'uniformToFill'
if ($t.fundoAlinhamento) { $align = [string]$t.fundoAlinhamento }
if ($t.fundoModo) { $stretch = [string]$t.fundoModo }

# ASCII art colorida: tom puxado do FUNDO do tema + toque do acento
$logoAsset = Resolve-Asset $t.logo $temaDir
if ($logoAsset -and (Test-Path $logoAsset) -and $logoAsset.ToLower().EndsWith('.txt') -and (Get-Item -LiteralPath $logoAsset).Length -gt 0) {
    $bgHex = '#000000'
    if ($t.esquema -and $t.esquema.background) { $bgHex = [string]$t.esquema.background }
    $acHex = '#FFFFFF'
    if ($t.esquema -and $t.esquema.cursorColor) { $acHex = [string]$t.esquema.cursorColor }
    $cores = Get-LogoCores $bgHex $acHex
    $leaf = 'logo-' + (New-Slug $dir.Name) + '.txt'
    Get-ChildItem $logoDir -File -Filter 'logo-*.txt' -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -ne $leaf } | Remove-Item -Force -ErrorAction SilentlyContinue
    $destLogo = Join-Path $logoDir $leaf
    Write-LogoColorida $logoAsset $destLogo $cores[0] $cores[1]
    $logoAsset = $destLogo
}
Set-LogoPath $logoAsset

# padding vertical do logo (fastfetch --logo-padding-top)
$pad = 0
if ($null -ne $t.logoPaddingTop) { $pad = [int]$t.logoPaddingTop }
[System.IO.File]::WriteAllText((Join-Path $logoDir 'padding.txt'), [string]$pad, $utf8)

Set-BgPath (Resolve-Asset $t.fundo $temaDir) $op $align $stretch
if ($t.opacidade) { Set-Opacity ([string]$t.opacidade) }
if ($t.PSObject.Properties.Name -contains 'icone') {
    if ($t.icone) { Set-WTIcon (Resolve-Asset $t.icone $temaDir) } else { Set-WTIcon -Clear }
}

Set-ActiveTheme $dir.Name
if (Test-Path $wezPath) { (Get-Item $wezPath).LastWriteTime = Get-Date }

Write-Host ' ---------------------------------------------'
Write-Host 'Pronto. O Windows Terminal recarrega na hora;' -ForegroundColor Green
Write-Host 'logo/prompt aparecem ao abrir uma aba nova.' -ForegroundColor Green
