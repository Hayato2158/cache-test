param(
  [string]$AppJs = "app.js",
  [string]$IndexHtml = "index.html",
  [string]$AssetsDir = "assets",
  [string]$Placeholder = "__APP_JS__",
  [int]$HashLen = 8,
  [switch]$CleanupOld
)

$ErrorActionPreference = "Stop"

# scripts の親フォルダ = サイトルート
$root = Split-Path -Parent $PSScriptRoot

$srcJs   = Join-Path $root $AppJs
$srcHtml = Join-Path $root $IndexHtml
$assets  = Join-Path $root $AssetsDir

if (!(Test-Path $srcJs))   { throw "見つかりません: $srcJs" }
if (!(Test-Path $srcHtml)) { throw "見つかりません: $srcHtml" }
if (!(Test-Path $assets))  { New-Item -ItemType Directory -Path $assets | Out-Null }

# 1) app.js のSHA256 → 先頭 HashLen 桁
$hashFull = (Get-FileHash -Algorithm SHA256 -Path $srcJs).Hash.ToLower()
$hash = $hashFull.Substring(0, $HashLen)

# 2) 指紋付きファイル名
$outName = "$hash.js"
$outPath = Join-Path $assets $outName
Copy-Item -Force $srcJs $outPath

# 3) index.html 内のプレースホルダを置換
$html = Get-Content -Raw -Encoding UTF8 $srcHtml

if ($html -notmatch [regex]::Escape($Placeholder)) {
  throw "index.html にプレースホルダ '$Placeholder' がありません。"
}

$updated = $html -replace [regex]::Escape($Placeholder), $outName
Set-Content -Path $srcHtml -Value $updated -Encoding UTF8

# 4) 古い fingerprint JS を削除（任意）
if ($CleanupOld) {
  Get-ChildItem -Path $assets -Filter 'app.*.js' |
    Where-Object { $_.Name -ne $outName } |
    Remove-Item -Force
}

Write-Host "OK"
Write-Host ("Generated: {0}/{1}" -f $AssetsDir, $outName)
Write-Host ("Updated:   {0} (src -> {1}/{2})" -f $IndexHtml, $AssetsDir, $outName)