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
Set-Alias v vim
Set-Alias n nano
Set-Alias edit nano
Set-Alias notepad nano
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

# --- ask: terminalde AI'ya sor (bedava modeller arasinda rotasyon) ---
$DotEnvFile = "$HOME\Desktop\Projects\CustomPowershell\.env"
$FreeCache   = "$HOME\.config\powershell\free-models.json"

function Import-DotEnv {
    if (-not (Test-Path $DotEnvFile)) { return }
    Get-Content $DotEnvFile | ForEach-Object {
        if ($_ -match "^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)\s*$") {
            Set-Item -Path ("Env:" + $Matches[1]) -Value $Matches[2] -ErrorAction SilentlyContinue
        }
    }
}
Import-DotEnv

function Get-FreeModels {
    param([switch]$Refresh)
    $ttl = 600
    if (-not $Refresh -and (Test-Path $FreeCache)) {
        $age = ((Get-Date) - (Get-Item $FreeCache).LastWriteTime).TotalSeconds
        if ($age -lt $ttl) {
            $cached = Get-Content $FreeCache -Raw | ConvertFrom-Json
            if ($cached) { return $cached }
        }
    }
    try {
        $r = Invoke-RestMethod "https://openrouter.ai/api/v1/models" -TimeoutSec 20
        $free = @($r.data | Where-Object { $_.id -like "*:free" } | Select-Object -ExpandProperty id)
        if ($free.Count -eq 0) { return @() }
        $free | ConvertTo-Json | Set-Content $FreeCache
        return $free
    } catch {
        Write-Host "model listesi alinamadi: $($_.Exception.Message)" -ForegroundColor Red
        return @()
    }
}

function Invoke-OpenRouter {
    param([string]$Key, [string]$Model, [string]$Question, [string]$Provider)
    $urls = @{
        openrouter = "https://openrouter.ai/api/v1/chat/completions"
        openai     = "https://api.openai.com/v1/chat/completions"
    }
    $headers = @{ Authorization = "Bearer $Key" }
    if ($Provider -eq "openrouter") {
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
    Invoke-RestMethod -Uri $urls[$Provider] -Method Post -Headers $headers `
        -ContentType "application/json" -Body $body -TimeoutSec 120
}

function ask {
    param(
        [Parameter(Mandatory, Position = 0)][string]$Question,
        [string]$Model
    )
    $key = $env:ASK_API_KEY
    if ([string]::IsNullOrWhiteSpace($key)) { Write-Host "ASK_API_KEY yok. .env icine key koy." -ForegroundColor Yellow; return }
    $provider = $env:ASK_PROVIDER
    if (-not $provider) { $provider = "openrouter" }
    $candidates = [System.Collections.Generic.List[string]]::new()
    if ($Model) { [void]$candidates.Add($Model) }
    elseif ($env:ASK_MODEL) { [void]$candidates.Add($env:ASK_MODEL) }
    if ($provider -eq "openrouter") {
        $free = Get-FreeModels
        if ($free.Count -gt 0) {
            $shuffled = $free | Sort-Object { Get-Random }
            foreach ($m in $shuffled) { if (-not $candidates.Contains($m)) { [void]$candidates.Add($m) } }
        }
    }
    if ($candidates.Count -eq 0) { Write-Host "kullanilabilir model yok. /connect dene." -ForegroundColor Red; return }
    $maxAttempts = [Math]::Min(4, $candidates.Count)
    $attempt = 0
    $ok = $false
    while (-not $ok -and $attempt -lt $maxAttempts) {
        $m = $candidates[$attempt]
        $attempt++
        try {
            $resp = Invoke-OpenRouter -Key $key -Model $m -Question $Question -Provider $provider
            Write-Host ""
            Write-Host "  $($resp.choices[0].message.content)" -ForegroundColor Cyan
            Write-Host "  [$m]" -ForegroundColor DarkGray
            Write-Host ""
            $ok = $true
        } catch {
            $status = $_.Exception.Response.StatusCode.value__
            Write-Host "  denendi: $m -> hata $status, donuluyor..." -ForegroundColor DarkYellow
        }
    }
    if (-not $ok) { Write-Host "tum denemeler basarisiz. /connect ile model sec." -ForegroundColor Red }
}

function /connect {
    $free = Get-FreeModels -Refresh
    if ($free.Count -eq 0) { Write-Host "bedava model listesi bos." -ForegroundColor Red; return }
    $i = 0
    foreach ($m in $free) { $i++; Write-Host ("  {0,2}) {1}" -f $i, $m) }
    $pick = Read-Host "numara (bos = otomatik rotasyon)"
    if ($pick -match "^\d+$" -and [int]$pick -ge 1 -and [int]$pick -le $free.Count) {
        $sel = $free[[int]$pick - 1]
        $content = Get-Content $DotEnvFile -ErrorAction SilentlyContinue
        if ($content -match "^ASK_MODEL=") { $content = $content -replace "^ASK_MODEL=.*", "ASK_MODEL=$sel" }
        else { $content = @($content) + "ASK_MODEL=$sel" }
        $content | Set-Content $DotEnvFile
        $env:ASK_MODEL = $sel
        Write-Host "baglandi: $sel" -ForegroundColor Green
    } else {
        $content = Get-Content $DotEnvFile -ErrorAction SilentlyContinue | Where-Object { $_ -notmatch "^ASK_MODEL=" }
        $content | Set-Content $DotEnvFile
        $env:ASK_MODEL = $null
        Write-Host "otomatik rotasyon acik" -ForegroundColor Green
    }
}
Set-Alias connect /connect

# --- Editör yardim kartlari ---
function vimhelp {
    Write-Host "`n  VIM HIZLI KART (normal mod)" -ForegroundColor Magenta
    @(
        "  i           ekleme moduna gir        Esc      normal moda don",
        "  :w          kaydet                   :q!      kaydetmeden cik",
        "  :wq / ZZ    kaydet ve cik            dd       satir sil",
        "  yy          satir kopyala            p        yapistir",
        "  u           geri al                  Ctrl+r   yinele",
        "  gg / G      basa / sona git          /kelime  ara",
        "  V           satir secimi             :%s/a/b  degistir",
        "  :set nu     satir numaralari         :help    yardim"
    ) | ForEach-Object { Write-Host $_ -ForegroundColor Gray }
    Write-Host "  (nano istersen: n / nano dosya)  vim-ders`n" -ForegroundColor DarkGray
}

function nanohelp {
    Write-Host "`n  NANO HIZLI KART" -ForegroundColor Magenta
    @(
        "  Ctrl+O      kaydet (Enter ile onay)  Ctrl+X   cik",
        "  Ctrl+K      satir kes                Ctrl+U   yapistir",
        "  Ctrl+W      ara                      Ctrl+\   degistir",
        "  Ctrl+G      yardim                   Ctrl+C   imleci goster",
        "  Alt+U       geri al                  Alt+E    yinele",
        "  Ctrl+_      satira git               M-\      girinti",
        "  ^X Enter    kaydet ve cik"
    ) | ForEach-Object { Write-Host $_ -ForegroundColor Gray }
    Write-Host "  (vim istersen: v / vim dosya)  nano-ders`n" -ForegroundColor DarkGray
}
Set-Alias vim-ders vimhelp
Set-Alias nano-ders nanohelp

# --- Kisa yollari ekrana bas (sadece etkilesimli oturum) ---
function Show-Cheatsheet {
    Write-Host "  ll  grep  which  z  mkcd  touch  Extract  backup  ask  vim-ders  nano-ders" -ForegroundColor DarkGray
    Write-Host "  vim/nano icin: v dosya / n dosya   |   AI: ask `"soru`"   |   model: /connect`n" -ForegroundColor DarkGray
}

# --- Yeniden yukleme kisa yolu ---
function reload { . $PROFILE }

if ([Environment]::UserInteractive -and $Host.Name -eq "ConsoleHost") { Show-Cheatsheet }
