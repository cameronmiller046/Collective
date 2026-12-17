<#
  A Crowned Perspective: make the lightweight versions of a magazine issue's pages, and (optionally) upload them.

  WHAT IT MAKES (for every page-NN.<webp|jpg|png> in -Source):
    thumb-NN.jpg   about 200 px wide   (the small preview strip under the reader; roughly 10-30 KB each)
    mid-NN.jpg     about 1280 px wide  (what a phone or laptop shows for the page; the full-size original is kept for Zoom)
  The ORIGINAL files are only ever read, never changed, moved or deleted. The new files go in -Out
  (default: an "optimized" folder next to the originals).

  USE
    # 1) just make the files and report their sizes (nothing is sent anywhere)
    powershell -ExecutionPolicy Bypass -File tools\magazine-optimize.ps1 -Source "C:\path\to\issue-pages"

    # 2) make them AND upload them to a running copy of the site (the originals are not re-sent unless -IncludeOriginals)
    $env:MAGAZINE_UPLOAD_TOKEN = "<the one-time upload token>"
    powershell -ExecutionPolicy Bypass -File tools\magazine-optimize.ps1 -Source "..." -Issue issue-3 -Upload -BaseUrl https://www.rootedandcrownedcollective.org

  The site picks the lightweight versions up automatically (and falls back to the originals for any page that has none),
  so every future issue gets the same fast phone experience. The upload step needs the site's one-time upload token to be set
  on the server (MAGAZINE_UPLOAD_TOKEN); the token is read from the environment and is never written to a file.
#>
param(
  [Parameter(Mandatory = $true)][string]$Source,
  [string]$Out,
  [int]$ThumbWidth = 200, [int]$ThumbQuality = 72,
  [int]$MidWidth = 1280,  [int]$MidQuality = 80,
  [string]$Issue, [string]$BaseUrl, [switch]$Upload, [switch]$IncludeOriginals
)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName PresentationCore

if (-not (Test-Path $Source -PathType Container)) { throw "Source folder not found: $Source" }
$Source = (Resolve-Path $Source).Path
if (-not $Out) { $Out = Join-Path $Source "optimized" }
if ((Resolve-Path -ErrorAction SilentlyContinue $Out) -and ((Resolve-Path $Out).Path -eq $Source)) { throw "-Out must be a different folder from -Source, so the originals can never be overwritten." }
New-Item -ItemType Directory -Force $Out | Out-Null

$jpegCodec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq "image/jpeg" }

# open any page image (WebP included) as a System.Drawing bitmap
function Open-Page([string]$file) {
  if ([IO.Path]::GetExtension($file).ToLower() -eq ".webp") {
    $stream = [IO.File]::OpenRead($file)
    try {
      $dec = [System.Windows.Media.Imaging.BitmapDecoder]::Create($stream, "PreservePixelFormat", "OnLoad")
      $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
      $enc.Frames.Add($dec.Frames[0])
      $ms = New-Object IO.MemoryStream
      $enc.Save($ms); $ms.Position = 0
      return [System.Drawing.Bitmap]::new($ms)
    } finally { $stream.Dispose() }
  }
  $bytes = [IO.File]::ReadAllBytes($file)          # read into memory so the original file is never locked or touched
  return [System.Drawing.Bitmap]::new((New-Object IO.MemoryStream (, $bytes)))
}

function Save-Resized($src, [int]$width, [int]$quality, [string]$dest) {
  $w = [Math]::Min($width, $src.Width)             # never enlarge
  $h = [int][Math]::Round($src.Height * $w / $src.Width)
  $bmp = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.Clear([System.Drawing.Color]::White)          # flatten any transparency onto the page colour
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.DrawImage($src, 0, 0, $w, $h); $g.Dispose()
  $ep = New-Object System.Drawing.Imaging.EncoderParameters 1
  $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), ([int64]$quality)
  $bmp.Save($dest, $jpegCodec, $ep); $bmp.Dispose()
}

$pages = Get-ChildItem $Source -File | Where-Object { $_.Name -match '^page-(\d\d)\.(webp|jpe?g|png)$' } | Sort-Object Name
if (-not $pages) { throw "No page-NN.webp / .jpg / .png files found in $Source" }

$rows = @(); $made = @()
foreach ($p in $pages) {
  $num = ([regex]::Match($p.Name, '^page-(\d\d)\.')).Groups[1].Value
  $src = Open-Page $p.FullName
  $t = Join-Path $Out "thumb-$num.jpg"; $m = Join-Path $Out "mid-$num.jpg"
  Save-Resized $src $ThumbWidth $ThumbQuality $t
  Save-Resized $src $MidWidth $MidQuality $m
  $src.Dispose()
  $made += $t, $m
  $rows += [pscustomobject]@{ Page = $p.Name; OriginalKB = [int]($p.Length / 1KB); MidKB = [int]((Get-Item $m).Length / 1KB); ThumbKB = [math]::Round((Get-Item $t).Length / 1KB, 1) }
}
$rows | Format-Table -AutoSize | Out-String | Write-Host
$o = ($rows | Measure-Object OriginalKB -Sum).Sum; $mm = ($rows | Measure-Object MidKB -Sum).Sum; $tt = ($rows | Measure-Object ThumbKB -Sum).Sum
Write-Host ("{0} pages. Originals {1:N1} MB | phone-size versions {2:N1} MB | thumbnails {3:N0} KB in total ({4:N1} KB each on average)." -f $rows.Count, ($o / 1024), ($mm / 1024), $tt, ($tt / $rows.Count))
Write-Host "Originals untouched. New files are in: $Out"

if ($Upload) {
  if (-not $Issue -or -not $BaseUrl) { throw "-Upload needs -Issue and -BaseUrl." }
  $token = $env:MAGAZINE_UPLOAD_TOKEN
  if (-not $token) { throw "Set the upload token first:  `$env:MAGAZINE_UPLOAD_TOKEN = '...'  (it is never saved to a file)." }
  $list = @($made)
  if ($IncludeOriginals) { $list += ($pages | ForEach-Object { $_.FullName }) }
  foreach ($f in $list) {
    $name = Split-Path $f -Leaf
    $r = Invoke-RestMethod -Method Put -Uri ("{0}/api/magazine-upload/{1}/{2}" -f $BaseUrl.TrimEnd("/"), $Issue, $name) -Headers @{ Authorization = "Bearer $token" } -InFile $f -ContentType "application/octet-stream"
    Write-Host ("uploaded {0} ({1} bytes)" -f $r.name, $r.bytes)
  }
}
