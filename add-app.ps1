# Adds or updates an APK in the John Store catalog.
#   .\add-app.ps1 -Apk "D:\apks\app.apk" -Category players
#   .\add-app.ps1 -Apk app.apk -Name "اسم يظهر في المتجر" -Category tools -Notes "وصف قصير"
# Reads package/version from the APK, copies it to apks\<package>.apk, computes size + sha256,
# and writes the entry into apps.json. Then: git add -A; git commit -m "..."; git push
param(
    [Parameter(Mandatory = $true)][string]$Apk,
    [string]$Name = "",
    [string]$Category = "other",
    [string]$Notes = "",
    [string]$Icon = ""
)
$ErrorActionPreference = "Stop"
$repo = $PSScriptRoot
$catalogPath = Join-Path $repo "apps.json"

$aapt = Get-ChildItem "$env:LOCALAPPDATA\Android\Sdk\build-tools" -Recurse -Filter aapt.exe |
    Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
if (-not $aapt) { throw "aapt.exe not found in the Android SDK build-tools" }

$apkPath = (Resolve-Path $Apk).Path
$badging = & $aapt dump badging $apkPath 2>$null
$pkgLine = $badging | Where-Object { $_ -like "package:*" } | Select-Object -First 1
if (-not $pkgLine) { throw "Not a valid APK: $apkPath" }
$pkg = [regex]::Match($pkgLine, "name='([^']+)'").Groups[1].Value
$versionCode = [long][regex]::Match($pkgLine, "versionCode='(\d+)'").Groups[1].Value
$versionName = [regex]::Match($pkgLine, "versionName='([^']*)'").Groups[1].Value
if (-not $Name) {
    $labelLine = $badging | Where-Object { $_ -like "application-label:*" } | Select-Object -First 1
    $Name = if ($labelLine) { [regex]::Match($labelLine, "'(.*)'").Groups[1].Value } else { $pkg }
}

# raw.githubusercontent.com base, derived from the git remote
$remote = (& git -C $repo remote get-url origin 2>$null)
if (-not $remote) { throw "No git remote 'origin' yet. Add the GitHub repo first." }
$m = [regex]::Match($remote, "github\.com[:/]([^/]+)/([^/]+?)(\.git)?$")
if (-not $m.Success) { throw "Remote is not a GitHub URL: $remote" }
$branch = (& git -C $repo branch --show-current)
if (-not $branch) { $branch = "main" }
$base = "https://raw.githubusercontent.com/$($m.Groups[1].Value)/$($m.Groups[2].Value)/$branch"

$fileName = "$pkg.apk"
$dest = Join-Path $repo "apks\$fileName"
New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
if ($apkPath -ne $dest) { Copy-Item $apkPath $dest -Force }
$size = (Get-Item $dest).Length
if ($size -gt 100MB) { throw "GitHub rejects files over 100 MB ($([math]::Round($size / 1MB)) MB). Use a GitHub Release URL instead." }
$sha = (Get-FileHash $dest -Algorithm SHA256).Hash.ToLower()

$catalog = Get-Content $catalogPath -Raw -Encoding UTF8 | ConvertFrom-Json
$sections = [System.Collections.ArrayList]@($catalog.sections)
$items = [System.Collections.ArrayList]@($catalog.items)

if (-not ($sections | Where-Object { $_.id -eq $Category })) {
    [void]$sections.Add([pscustomobject]@{ id = $Category; name = $Category })
    Write-Host "New section '$Category' added. Rename it in apps.json if you want an Arabic name."
}

$entry = [ordered]@{
    kind        = "apk"
    category    = $Category
    name        = $Name
    package     = $pkg
    versionCode = $versionCode
    versionName = $versionName
    size        = $size
    url         = "$base/apks/$fileName"
    sha256      = $sha
    notes       = $Notes
}
if ($Icon) { $entry.icon = $Icon }
if ($pkg -eq "com.john.store") { $entry.self = $true }

$existing = $items | Where-Object { $_.package -eq $pkg } | Select-Object -First 1
if ($existing) {
    if (-not $PSBoundParameters.ContainsKey("Name")) { $entry.name = $existing.name }
    if (-not $PSBoundParameters.ContainsKey("Category")) { $entry.category = $existing.category }
    if (-not $PSBoundParameters.ContainsKey("Notes") -and $existing.notes) { $entry.notes = $existing.notes }
    if (-not $PSBoundParameters.ContainsKey("Icon") -and $existing.icon) { $entry.icon = $existing.icon }
    $items[$items.IndexOf($existing)] = [pscustomobject]$entry
    Write-Host "Updated $pkg -> $versionName ($versionCode)"
} else {
    [void]$items.Add([pscustomobject]$entry)
    Write-Host "Added $pkg $versionName ($versionCode)"
}

$out = [ordered]@{ schema = 2; sections = $sections.ToArray(); items = $items.ToArray() }
$json = ConvertTo-Json -InputObject $out -Depth 6
[IO.File]::WriteAllText($catalogPath, $json + "`n", [Text.UTF8Encoding]::new($false))
Write-Host "apps.json saved. Now run:  git add -A; git commit -m `"$Name $versionName`"; git push"
