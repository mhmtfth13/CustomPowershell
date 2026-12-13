# dotfiles kurulum: profile.ps1'i $PROFILE olarak baglar
# Kullanim: powershell -ExecutionPolicy Bypass -File install.ps1

$ErrorActionPreference = "Stop"
$src = Join-Path $PSScriptRoot "powershell\profile.ps1"

if (-not (Test-Path $src)) { throw "kaynak profil bulunamadi: $src" }

$profilePath = $PROFILE
$profileDir = Split-Path $profilePath -Parent
if (-not (Test-Path $profileDir)) {
    New-Item -ItemType Directory -Force -Path $profileDir | Out-Null
    Write-Host "olusturuldu: $profileDir"
}

if (Test-Path $profilePath) {
    Copy-Item $profilePath "$profilePath.pre-dotfiles.bak" -Force
    Write-Host "eski profil yedeklendi: $profilePath.pre-dotfiles.bak"
}

# Symlink dene, olmazsa kopyala
try {
    if (Test-Path $profilePath) { Remove-Item $profilePath -Force }
    New-Item -ItemType SymbolicLink -Path $profilePath -Target $src -Force -ErrorAction Stop | Out-Null
    Write-Host "symlink baglandi: $profilePath -> $src"
} catch {
    Copy-Item $src $profilePath -Force
    Write-Host "kopyalandi: $src -> $profilePath"
}

# History klasoru
$hist = "$HOME\.config\powershell"
if (-not (Test-Path $hist)) { New-Item -ItemType Directory -Force -Path $hist | Out-Null }

# Opsiyonel araclar (winget ile, hata olursa atla)
$tools = @(
    @{ id = "Starship.Starship";   exe = "starship" },
    @{ id = "junegunn.fzf";        exe = "fzf" },
    @{ id = "ajeetdsouza.zoxide";  exe = "zoxide" }
)
foreach ($t in $tools) {
    if (-not (Get-Command $t.exe -ErrorAction SilentlyContinue)) {
        try {
            $null = winget install --id $t.id -e --accept-source-agreements --accept-package-agreements
            if ($LASTEXITCODE -ne 0) { throw "winget exit code: $LASTEXITCODE" }
            Write-Host "kuruldu: $($t.exe)"
        } catch {
            Write-Host "atlandi ($($t.exe)): $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }
}

Write-Host "`nBitti. ASK_API_KEY icin dotfiles\.env.example'a bak. Terminali yeniden ac."
