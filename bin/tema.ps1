# ============================================================
#  tema - gerencia os TEMAS do terminal
#         (paleta + logo + fundo + transparencia + omp + icone)
#
#  Uso:
#    tema                     menu
#    tema listar
#    tema <numero|nome>       aplica (aceita parte do nome)
#    tema salvar [nome]
#    tema ativo
#    tema icone <arquivo>     troca o icone da aba do PowerShell
#    tema icone none
#    tema padding <n>         desce o logo n linhas
#    tema restaurar
#    tema pasta
# ============================================================
param(
    [Parameter(Position = 0)][string]$Cmd,
    [Parameter(Position = 1)][string]$Arg
)

$ErrorActionPreference = 'Stop'

$root      = Join-Path $env:USERPROFILE 'Documents\my\Terminal Windows'
$themesDir = Join-Path $root 'Themes'
$applyPs1  = Join-Path $themesDir '_aplicar.ps1'
$activeTxt = Join-Path $themesDir 'active.txt'
$logoDir   = Join-Path $root 'logos'
$bgDir     = Join-Path $root 'backgrounds'
$wtPath    = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'

function Get-Temas {
    return @(Get-ChildItem $themesDir -Directory -ErrorAction SilentlyContinue |
        Where-Object {
            $_.Name -notlike '_*' -and $_.Name -ne 'posh' -and $_.Name -ne 'prompts' -and
            (Test-Path (Join-Path $_.FullName 'theme.json'))
        } | Sort-Object Name | ForEach-Object {
            $j = Join-Path $_.FullName 'theme.json'
            $nome = $_.Name
            try { $nome = (Get-Content $j -Raw | ConvertFrom-Json).nome } catch { }
            [pscustomobject]@{ Pasta = $_.Name; Nome = $nome; Dir = $_.FullName }
        })
}

function Get-Ativo {
    if (Test-Path $activeTxt) {
        try { return ([System.IO.File]::ReadAllText($activeTxt)).Trim() } catch { return '' }
    }
    return ''
}

function Resolve-Tema {
    param([string]$Name)
    $itens = Get-Temas
    if ($Name -match '^\d+$') {
        $i = [int]$Name - 1
        if ($i -ge 0 -and $i -lt $itens.Count) { return $itens[$i].Pasta }
        return $null
    }
    $hit = $itens | Where-Object { $_.Pasta -eq $Name -or $_.Nome -eq $Name } | Select-Object -First 1
    if (-not $hit) { $hit = $itens | Where-Object { $_.Pasta -like "*$Name*" -or $_.Nome -like "*$Name*" } | Select-Object -First 1 }
    if ($hit) { return $hit.Pasta }
    return $null
}

function Show-Ativo {
    $slug = Get-Ativo
    Write-Host ''
    Write-Host ' TEMA ATIVO' -ForegroundColor Cyan
    Write-Host ' ---------------------------------------------'
    Write-Host " tema     : $(if ($slug) { $slug } else { '(nenhum)' })"

    $json = Join-Path $themesDir "$slug\theme.json"
    if ($slug -and (Test-Path $json)) {
        try {
            $t = Get-Content $json -Raw | ConvertFrom-Json
            Write-Host " paleta   : $(if ($t.esquema) { "$($t.esquema.nome)  $($t.esquema.background)" } else { '(padrao)' })"
            Write-Host " logo     : $(if ($t.logo) { Split-Path $t.logo -Leaf } else { '(mantido)' })"
            Write-Host " fundo    : $(if ($t.fundo) { Split-Path $t.fundo -Leaf } else { '(sem imagem)' })"
            Write-Host " opacidade: $(if ($t.opacidade) { "$($t.opacidade)%" } else { '(padrao)' })"
            Write-Host " omp      : $(if ($t.omp) { $t.omp } else { '(padrao)' })"
            Write-Host " icone    : $(if ($t.icone) { Split-Path $t.icone -Leaf } else { '(padrao)' })"
        }
        catch { }
    }
    Write-Host ''
}

function Show-Lista {
    $ativo = Get-Ativo
    $itens = Get-Temas
    Write-Host ''
    Write-Host ' TEMAS' -ForegroundColor Cyan
    Write-Host ' ---------------------------------------------'
    if ($itens.Count -eq 0) { Write-Host '  (nenhum)'; return }
    $i = 1
    foreach ($it in $itens) {
        $mark = if ($it.Pasta -eq $ativo) { '*' } else { ' ' }
        ' {0} {1,2}. {2,-24} {3}' -f $mark, $i, $it.Pasta, $it.Nome
        $i++
    }
    Write-Host ''
}

function Set-TemaCampo {
    param([string]$Slug, [string]$Campo, $Valor)
    $json = Join-Path $themesDir "$Slug\theme.json"
    if (-not (Test-Path $json)) { return }
    try {
        $t = Get-Content $json -Raw | ConvertFrom-Json
        $t | Add-Member -NotePropertyName $Campo -NotePropertyValue $Valor -Force
        $utf8 = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($json, ($t | ConvertTo-Json -Depth 10), $utf8)
    }
    catch { }
}

function Set-Icone {
    param([string]$Path)
    if (-not $Path) { return }
    if ($Path -eq 'none') {
        & $applyPs1 -SemIcone
        $slug = Get-Ativo
        if ($slug) { Set-TemaCampo $slug 'icone' $null }
        return
    }
    if (-not (Test-Path $Path)) {
        $cand = Get-ChildItem $root -Recurse -File -Include *.png, *.ico -ErrorAction SilentlyContinue |
            Where-Object { $_.BaseName -eq $Path -or $_.Name -eq $Path } | Select-Object -First 1
        if ($cand) { $Path = $cand.FullName }
    }
    if (-not (Test-Path $Path)) {
        Write-Host "Nao achei a imagem/icone: $Path" -ForegroundColor Yellow
        return
    }
    $full = (Resolve-Path $Path).Path
    & $applyPs1 -Icone $full
    $slug = Get-Ativo
    if ($slug) { Set-TemaCampo $slug 'icone' $full }
}

function Set-Padding {
    param([string]$N)
    if ($N -notmatch '^\d+$') { Write-Host 'Use um numero. Ex: tema padding 2'; return }
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText((Join-Path $logoDir 'padding.txt'), $N, $utf8)
    $slug = Get-Ativo
    if ($slug) { Set-TemaCampo $slug 'logoPaddingTop' ([int]$N) }
    Write-Host "Logo desce $N linha(s) na proxima shell." -ForegroundColor Green
}

function Set-FundoPos {
    param([string]$Pos)
    $valid = @('center', 'left', 'right', 'top', 'bottom', 'topLeft', 'topRight', 'bottomLeft', 'bottomRight')
    if (-not $Pos -or $valid -notcontains $Pos) {
        Write-Host 'Use: tema fundo-pos center|top|bottom|left|right|topLeft|topRight|bottomLeft|bottomRight' -ForegroundColor Yellow
        return
    }
    $slug = Get-Ativo
    if (-not $slug) { Write-Host 'Nenhum tema ativo.' -ForegroundColor Yellow; return }
    Set-TemaCampo $slug 'fundoAlinhamento' $Pos
    & $applyPs1 -Tema $slug
}

function Show-Menu {
    while ($true) {
        $slug = Get-Ativo
        Write-Host ''
        Write-Host '==============================================' -ForegroundColor Cyan
        Write-Host ' TEMAS DO TERMINAL' -ForegroundColor Cyan
        Write-Host '==============================================' -ForegroundColor Cyan
        Write-Host " Ativo: $(if ($slug) { $slug } else { '(nenhum)' })"
        Show-Lista
        Write-Host ' [numero]  aplicar tema'
        Write-Host ' [s]       salvar estado atual como tema'
        Write-Host ' [i]       trocar icone da aba do PowerShell'
        Write-Host ' [p]       descer o logo (padding)'
        Write-Host ' [r]       restaurar original (_orig)'
        Write-Host ' [d]       abrir pasta Themes'
        Write-Host ' [0]       sair'
        Write-Host ''
        $op = Read-Host 'Escolha'

        switch ($op) {
            '0' { return }
            's' {
                $nome = Read-Host 'Nome do tema (Enter = cancelar)'
                if ($nome) { & $applyPs1 -Salvar $nome }
            }
            'i' {
                Write-Host ' Dica: use "none" pra voltar o padrao.'
                $p = Read-Host ' Caminho do .png/.ico'
                if ($p) { Set-Icone $p }
            }
            'p' {
                $n = Read-Host ' Quantas linhas descer o logo?'
                if ($n) { Set-Padding $n }
            }
            'r' {
                $ok = Read-Host 'Restaurar o estado original? (s/N)'
                if ($ok -eq 's') { & $applyPs1 -Restaurar }
            }
            'd' { Start-Process explorer.exe $themesDir }
            default {
                if ($op -match '^\d+$') {
                    $t = Resolve-Tema $op
                    if ($t) { & $applyPs1 -Tema $t } else { Write-Host 'Numero invalido.' -ForegroundColor Yellow }
                }
                else { Write-Host 'Opcao invalida.' -ForegroundColor Yellow }
            }
        }
    }
}

switch ($Cmd) {
    ''          { Show-Menu }
    'listar'    { Show-Lista }
    'ativo'     { Show-Ativo }
    'pasta'     { Start-Process explorer.exe $themesDir }
    'restaurar' { & $applyPs1 -Restaurar }
    'salvar'    { & $applyPs1 -Salvar $Arg }
    'icone'     { Set-Icone $Arg }
    'padding'   { Set-Padding $Arg }
    'fundo-pos' { Set-FundoPos $Arg }
    'help' {
        Write-Host ''
        Write-Host ' tema                    menu'
        Write-Host ' tema listar             lista os temas'
        Write-Host ' tema <numero|nome>      aplica um tema'
        Write-Host ' tema salvar [nome]      salva o estado atual como tema'
        Write-Host ' tema ativo              mostra a config atual'
        Write-Host ' tema icone <arquivo>    troca o icone da aba'
        Write-Host ' tema icone none'
        Write-Host ' tema padding <n>        desce o logo n linhas'
        Write-Host ' tema fundo-pos <pos>    posicao do fundo (center/top/bottom/...)'
        Write-Host ' tema restaurar          volta pro _orig'
        Write-Host ' tema pasta              abre a pasta Themes'
        Write-Host ''
    }
    default {
        $t = Resolve-Tema $Cmd
        if ($t) { & $applyPs1 -Tema $t } else { Write-Host "Tema nao encontrado: $Cmd" -ForegroundColor Yellow; Show-Lista }
    }
}
