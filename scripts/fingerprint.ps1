param(
  [string]$SourceDir = "js",      # 元のJS（サイトルート基準）
  [string]$AssetsDir = "assets",  # ハッシュJSの出力先（assets直下）
  [int]$HashLen = 8
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

$srcJs  = Join-Path $root $SourceDir
$assets = Join-Path $root $AssetsDir
$manifestPath = Join-Path $assets "manifest.json"

if (!(Test-Path $srcJs))  { throw "見つかりません: $srcJs" }
if (!(Test-Path $assets)) { New-Item -ItemType Directory -Path $assets | Out-Null }

# assets直下にある「古いハッシュJS」を事前に記録（例: 69c46db1.js）
$hashedBefore = Get-ChildItem -Path $assets -File |
  Where-Object { $_.Name -match '^[0-9a-f]{8,}\.js$' }

# js/ 配下の「元JS」を全部列挙
$sourceJsFiles = Get-ChildItem -Path $srcJs -File -Filter '*.js'
if ($sourceJsFiles.Count -eq 0) {
  throw "対象のJSが見つかりません: $srcJs"
}

# 今回生成したハッシュJS名を覚えておく（削除判定に使う）
$generatedNames = @()

foreach ($js in $sourceJsFiles) {
  $hashFull = (Get-FileHash -Algorithm SHA256 -Path $js.FullName).Hash.ToLower()
  $hash = $hashFull.Substring(0, $HashLen)

  # ハッシュだけのファイル名にする（現状踏襲）
  $outName = "$hash.js"
  $outPath = Join-Path $assets $outName

  Copy-Item -Force $js.FullName $outPath
  $generatedNames += $outName
}

# 旧ハッシュJSを削除（今回作ったもの以外）
foreach ($f in $hashedBefore) {
  if ($generatedNames -notcontains $f.Name) {
    Remove-Item -Force $f.FullName
  }
}

# assets をスキャンして manifest.json を毎回自動生成
# - 対象: assets/*.js
# - 除外: manifest.json（jsじゃないので不要）、必要ならここに固定JSを追加（例: loader.js を assets に置いた場合など）
$filesForManifest = Get-ChildItem -Path $assets -File -Filter "*.js" |
  Where-Object { $_.Name -ne "loader.js" } |
  Select-Object -ExpandProperty Name |
  Sort-Object

@{ files = $filesForManifest } | ConvertTo-Json -Depth 2 |
  Set-Content -Path $manifestPath -Encoding UTF8

Write-Host "OK"
Write-Host ("Generated: {0} file(s) into {1}/" -f $generatedNames.Count, $AssetsDir)
Write-Host ("Manifest:  {0}" -f $manifestPath)
Write-Host "Cleaned:   old hashed js in assets/"
