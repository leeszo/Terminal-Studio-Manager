# ============================================================
#  PROMPT "colorfull" - linha unica, colorida e limpa
#  Carregado pelo profile quando o tema ativo tem "prompt": "colorfull"
# ============================================================

function prompt {
    $e   = [char]27
    $rst = "$e[0m"

    $azul   = "$e[38;2;137;180;249m"
    $verde  = "$e[38;2;166;227;161m"
    $rosa   = "$e[38;2;245;194;231m"
    $amarelo= "$e[38;2;249;226;175m"
    $cinza  = "$e[38;2;108;112;134m"
    $vermelho = "$e[38;2;243;139;168m"

    $falhou = ($global:LASTEXITCODE -ne $null -and $global:LASTEXITCODE -ne 0)
    $simbolo = [char]0x276F   # ❯

    $p = $ExecutionContext.SessionState.Path.CurrentLocation.Path
    if ($p.StartsWith($HOME, 'OrdinalIgnoreCase')) { $p = '~' + $p.Substring($HOME.Length) }

    $branch = ''
    if (Get-Command git -ErrorAction SilentlyContinue) {
        $b = & git -C $ExecutionContext.SessionState.Path.CurrentLocation.ProviderPath rev-parse --abbrev-ref HEAD 2>$null
        if ($LASTEXITCODE -eq 0 -and $b) { $branch = " $cinza($rosa$b$cinza)$rst" }
    }

    $hora = Get-Date -Format 'HH:mm'
    $cor = if ($falhou) { $vermelho } else { $verde }

    "$azul$env:USERNAME$rst $cinza@$rst $amarelo$env:COMPUTERNAME$rst  $azul$p$rst$branch  $cinza$hora$rst`n$cor$simbolo$rst "
}
