# Télécharge yt-dlp, Deno et FFmpeg (versions et empreintes épinglées).
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Set-Location $PSScriptRoot
Remove-Item vendor -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory vendor/dl, vendor/tools/yt-dlp, vendor/tools/deno, vendor/tools/ffmpeg | Out-Null

function Get-Pinned($url, $name, $sha256) {
    Invoke-WebRequest $url -OutFile "vendor/dl/$name"
    $actual = (Get-FileHash "vendor/dl/$name" -Algorithm SHA256).Hash
    if ($actual -ne $sha256) { throw "Empreinte inattendue pour $name : $actual" }
}

Get-Pinned 'https://github.com/yt-dlp/yt-dlp/releases/download/2026.12.06/yt-dlp_win.zip' yt-dlp.zip `
    'f5b1b60670e58b85079603c2c86e4a55ca71f50247061322ed7eec193dd65ea5'
Get-Pinned 'https://github.com/denoland/deno/releases/download/v2.9.9/deno-x86_64-pc-windows-msvc.zip' deno.zip `
    'efdeb5d780faba02b4af2dddaaae6b360c188f97f0e43774df56e0240b7aeade'
Get-Pinned 'https://github.com/GyanD/codexffmpeg/releases/download/9.1/ffmpeg-9.1-essentials_build.zip' ffmpeg.zip `
    'b9bbbb3acece000cbeec994f856649354e52c773807841e78908374b24d658fd'

Expand-Archive vendor/dl/yt-dlp.zip vendor/tools/yt-dlp
Expand-Archive vendor/dl/deno.zip vendor/tools/deno
Expand-Archive vendor/dl/ffmpeg.zip vendor/dl/ffmpeg
$ffmpeg = (Get-ChildItem vendor/dl/ffmpeg -Directory)[0].FullName
Copy-Item "$ffmpeg/bin/ffmpeg.exe", "$ffmpeg/bin/ffprobe.exe", "$ffmpeg/LICENSE" vendor/tools/ffmpeg
