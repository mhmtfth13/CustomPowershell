# ===== dotfiles PowerShell Profile =====

# --- PSReadLine: fish-benzeri yazarken oneri ---
if ((Get-Module PSReadLine) -or (Get-Module -ListAvailable PSReadLine)) {
    if ($PSVersionTable.PSVersion.Major -ge 6 -or (Get-Module PSReadLine -ListAvailable | Where-Object Version -ge 2.1.0)) {
        Set-PSReadLineOption -PredictionSource HistoryAndPlugin -ErrorAction SilentlyContinue
        Set-PSReadLineOption -PredictionViewStyle ListView -ErrorAction SilentlyContinue
        Set-PSReadLineOption -Colors @{ InlinePrediction = [ConsoleColor]::DarkGray } -ErrorAction SilentlyContinue
    }
    Set-PSReadLineOption -EditMode Windows
    Set-PSReadLineOption -HistorySearchCursorMovesToEnd
    Set-PSReadLineOption -BellStyle None
    Set-PSReadLineKeyHandler -Key Tab -Function Complete
    Set-PSReadLineKeyHandler -Key Ctrl+d -Function DeleteChar
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
}

# --- Gecmis: paylasilan buyuk history ---
$HistoryDir = "$HOME\.config\powershell"
if (-not (Test-Path $HistoryDir)) { New-Item -ItemType Directory -Force -Path $HistoryDir | Out-Null }
$HistoryFile = Join-Path $HistoryDir "history.ps1"
if (Test-Path $HistoryFile) { Import-Clixml $HistoryFile | Add-History -ErrorAction SilentlyContinue }
Register-EngineEvent -SourceIdentifier PowerShell.Exiting -SupportEvent -Action {
    Get-History -Count 4096 | Export-Clixml "$HOME\.config\powershell\history.ps1" -ErrorAction SilentlyContinue
} | Out-Null

# --- Prompt: iki satirli, yol + git + sure + hata kodu ---
function prompt {
    $exit = $?
    $esc  = [char]27
    $c    = @{ dim = "$esc[90m"; cyan = "$esc[96m"; mag = "$esc[95m"; red = "$esc[91m"; green = "$esc[92m"; yellow = "$esc[93m"; r = "$esc[0m" }
    $path = $PWD.Path
    $out = [System.Text.StringBuilder]::new()
    $time = Get-Date -Format "HH:mm"
    [void]$out.Append("$($c.dim)$time$($c.r) ")
    if ([Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        [void]$out.Append("$($c.red)admin$($c.r) ")
    }
    [void]$out.Append("$($c.cyan)$path$($c.r)")
    if ($env:VIRTUAL_ENV) { [void]$out.Append(" $($c.yellow)venv$($c.r)") }
    $git = & git rev-parse --is-inside-work-tree 2>$null
    if ($git -eq "true") {
        $branch = & git branch --show-current 2>$null
        $dirty  = (& git status --porcelain 2>$null | Measure-Object).Count
        $ahead  = & git rev-list --count '@{u}..HEAD' 2>$null
        $mark   = ""
        if ($dirty -gt 0) { $mark = "$($c.yellow)*$($c.r)" }
        if ($ahead -gt 0) { $mark = "$mark$($c.yellow)+$ahead$($c.r)" }
        [void]$out.Append(" $($c.mag)$branch$($c.r)$mark")
    }
    $arrow = "$($c.green)>$($c.r)"
    if (-not $exit) { $arrow = "$($c.red)x$($c.r)" }
    [void]$out.Append("`n$arrow ")
    $out.ToString()
}

# --- fzf: Ctrl+R ile fuzzy gecmis aramasi ---
if (Get-Command fzf -ErrorAction SilentlyContinue) {
    Set-PSReadLineKeyHandler -Chord Ctrl+r -ScriptBlock {
        $cmd = Get-Content (Get-PSReadLineOption).HistorySavePath |
            Sort-Object -Unique -Descending |
            ForEach-Object { $_ } | fzf --reverse --height 40%
        if ($cmd) { [Microsoft.PowerShell.PSConsoleReadLine]::Insert($cmd) }
    }
}

# --- zoxide: z ile akilli cd ---
if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    zoxide init powershell --no-aliases | Out-String | Invoke-Expression
}

# --- Aliases / kisayollar ---
Set-Alias ll Get-ChildItemLong
Set-Alias grep Select-String
Set-Alias which Get-Command
Set-Alias .. Set-ParentLocation
Set-Alias -Name open -Value Start-Process
function Set-ParentLocation { Set-Location .. }

function Get-ChildItemLong {
    Get-ChildItem @args | Format-Table Mode, LastWriteTime, Length, Name -AutoSize
}

function mkcd($dir) {
    if ([string]::IsNullOrWhiteSpace($dir)) { Write-Error "dizin adi gerekli"; return }
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    Set-Location $dir
}

function touch($file) {
    if ([string]::IsNullOrWhiteSpace($file)) { Write-Error "dosya adi gerekli"; return }
    if (Test-Path $file) { (Get-Item $file).LastWriteTime = Get-Date }
    else { New-Item -ItemType File -Path $file | Out-Null }
}

function Extract($zip) {
    if (-not (Test-Path $zip)) { Write-Error "dosya bulunamadi: $zip"; return }
    $dest = [IO.Path]::ChangeExtension((Resolve-Path $zip), "")
    Expand-Archive -Path $zip -DestinationPath $dest -Force
    Write-Host "cikarildi -> $dest"
}

function Get-Path {
    (Get-Content ".\*.*" -ErrorAction SilentlyContinue | Out-Null)
    Write-Host "PATH:"; $env:Path -split ";" | Where-Object { $_ }
}

function backup($file) {
    if (-not (Test-Path $file)) { Write-Error "dosya bulunamadi: $file"; return }
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    Copy-Item $file "$file.$stamp.bak"
    Write-Host "yedek: $file.$stamp.bak"
}

# --- ask: terminalde AI'ya sor (varsayilan: OpenRouter bedava model) ---
$DotEnvFile = "$HOME\Desktop\Projects\CustomPowershell\.env"
if (Test-Path $DotEnvFile) {
    Get-Content $DotEnvFile | ForEach-Object {
        if ($_ -match "^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)\s*$") {
            Set-Item -Path ("Env:" + $Matches[1]) -Value $Matches[2] -ErrorAction SilentlyContinue
        }
    }
}

function ask {
    param(
        [Parameter(Mandatory)][string]$Question,
        [string]$Model
    )
    $key = $env:ASK_API_KEY
    if ([string]::IsNullOrWhiteSpace($key)) {
        Write-Host "ASK_API_KEY tanimli degil. dotfiles\.env icine key koy." -ForegroundColor Yellow
        return
    }
    if (-not $Model) { $Model = $env:ASK_MODEL }
    if (-not $Model) { $Model = "meta-llama/llama-3.3-70b-instruct:free" }
    $provider = $env:ASK_PROVIDER
    if (-not $provider) { $provider = "openrouter" }
    $urls = @{
        openrouter = "https://openrouter.ai/api/v1/chat/completions"
        openai     = "https://api.openai.com/v1/chat/completions"
    }
    if (-not $urls.ContainsKey($provider)) { Write-Host "bilinmeyen provider: $provider" -ForegroundColor Red; return }
    $headers = @{ Authorization = "Bearer $key" }
    if ($provider -eq "openrouter") {
        $headers["HTTP-Referer"] = "https://localhost"
        $headers["X-Title"] = "powershell-ask"
    }
    $body = @{
        model    = $Model
        messages = @(
            @{ role = "system"; content = "Sen terminal komsusun. Kisa cevap ver; komut sorulursa tek satir komut ver, aciklamayi tek cumlede tut." },
            @{ role = "user"; content = $Question }
        )
    } | ConvertTo-Json -Depth 5
    try {
        $resp = Invoke-RestMethod -Uri $urls[$provider] -Method Post `
            -Headers $headers -ContentType "application/json" -Body $body
        Write-Host ""
        Write-Host "  $($resp.choices[0].message.content)" -ForegroundColor Cyan
        Write-Host ""
    } catch {
        Write-Host "AI hatasi: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# --- Yeniden yukleme kisa yolu ---
function reload { . $PROFILE }
