# PowerShell Dotfiles — Kullanim Kilavuzu

## Dosyalar
- `powershell/profile.ps1` — tek buyuk ayar dosyasi. Alias, fonksiyon, prompt, keyhandler hepsi burada.
- `install.ps1` — yeni bilgisayarda profil kurar (`powershell -ExecutionPolicy Bypass -File install.ps1`)
- `.env.example` — AI `ask` fonksiyonu icin key sablonu. `.env` yapip doldur; repoya koyma!

## Duzenleme
- Alias/fonksiyon eklemek icin: `~\dotfiles\powershell\profile.ps1` ac,
  "Aliases / kisayollar" bolumune ekle, sonra PowerShell'de `reload` yaz.
- Yaptigin degisiklik hemen aktif olur (symlink/kopya profil dotfiles'i okur).
- Fonksiyonlari incelemek icin: `Get-Command <ad> | Select-Object -ExpandProperty Definition`

## Gunluk kullanim

| Girdi | Ne yapar |
|---|---|
| `ll` | detayli liste (mode, tarih, boyut, isim) |
| `grep <metin> <dosya>` | dosyada/icerik arama (Select-String) |
| `which <komut>` | komut nerede tanimli |
| `z <klasor-parcasi>` | akilli cd: gecmisinden tahmin eder (`z proj` -> Projects) |
| `mkcd <ad>` | klasor olustur + icine gir |
| `touch <dosya>` | bos dosya olustur / timestamp guncelle |
| `Extract <zip>` | zip'i yanina acar |
| `backup <dosya>` | `dosya.yyyymmdd-HHmmss.bak` yedegi |
| `open <dosya>` | varsayilan uygulamayla ac |
| `ask <soru>` | terminalde AI'ya sor — **bedava modeller arasinda otomatik doner** |
| `/connect` | baglanacak modeli sec (bos birakirsan otomatik rotasyon) |
| `v \[dosya\]` / `vim` | vim (yoksa) |
| `n \[dosya\]` / `nano` / `edit` | nano editör |
| `vim-ders` | vim kisayol karti |
| `nano-ders` | nano kisayol karti |
| `reload` | profili yeniden yukle |
| `Ctrl+R` | fuzzy gecmis aramasi (fzf) |
| `↑/↓` | yazdiginin basina uyan gecmis komutlari listeler |
| `..` | ust klasore in |

## Prompt gosterdikleri
- `HH:mm` saat, `admin` (yuksek yetki), tam yol
- git dalinda: `main` + `*` (kaydedilmemis degisiklik) + `+3` (push edilmemis commit)
- ikinci satir: `>` (oncesi basarili) veya `x` (onceki komut hatali)

## ask kurulumu (bir kere)
1. https://openrouter.ai -> kayit -> Keys -> key olustur
2. `dotfiles\.env.example` -> `dotfiles\.env` kopyala, key'i yaz
3. `reload` -> `ask "rust'ta String ve str farki"`
