# Run from the repository root with PowerShell 7 and 7-Zip.
$ErrorActionPreference = 'Stop'
$cache = 'build-deps/downloads'
New-Item -ItemType Directory -Force $cache | Out-Null

function Expand-VerifiedArchive($Url, $Sha256, $Destination) {
    $file = Join-Path $cache (Split-Path -Leaf $Url)
    if (!(Test-Path -LiteralPath $file)) {
        curl.exe --fail --location --silent --show-error --retry 3 $Url -o $file
        if ($LASTEXITCODE) { throw "Download failed for $Url" }
    }
    if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $Sha256) {
        throw "Unexpected SHA-256 for $file"
    }
    7z x $file "-o$Destination" -y -bso0
    if ($LASTEXITCODE) { throw "Extraction failed for $file" }
}

# Same dependency bundle as appveyor.yml, pinned to its upstream revision.
Expand-VerifiedArchive `
    'https://raw.githubusercontent.com/novomesk/downloads/71a0d65118fb69e9bd46a363b921274f1d894144/nomacs/nomacs-dependencies-2026-12-01.7z' `
    'DE98B264517F07B3B0C9804F6E951CA708E7042C87495B0016FC8BADAB050BC3' `
    'build-deps/nomacs'

# The image plugins in the bundle require Qt 6.11. Use Qt's matching MSVC x64 packages.
$repo = 'https://download.qt.io/online/qtsdkrepository/windows_x86/desktop/qt6_6111/qt6_6111_msvc2022_64'
$packages = @{
    qtbase         = '7F97EDC3937FEC7383EB865E010ED5128155BF9C80A563ABCA450860F3E9BEF5'
    qtsvg          = '1D75CCF1F1A8FC78612C2C78BC2448F8F68949096D38FF9AFE21980E0CB3D9B5'
    qttools        = '748F455851E0D81CD0E65232F6110840EDA2BB980C4A4ABF7E58CE97C2FF0F71'
    qttranslations = '2DA76E41DE1ED46542B8648E5D92B18F916817FAC1D76121A209D72A0123093C'
    qt5compat      = '64A7726D4DCDFC688FA37B6795A9D47A2B75E9210C95EC69AFC241C7AAD87383'
    qtimageformats = '8BA70600A3343FA0F1101FD304BE32A58C3FE85FC6C6B316115E9D03A1BE560A'
}

foreach ($module in $packages.Keys) {
    $addon = if ($module -in 'qt5compat', 'qtimageformats') { "addons.$module." } else { '' }
    $package = "qt.qt6.6111.${addon}win64_msvc2022_64"
    $archive = "6.11.1-0-202605090529$module-Windows-Windows_11_24H2-MSVC2022-Windows-Windows_11_24H2-X86_64.7z"
    Expand-VerifiedArchive "$repo/$package/$archive" $packages[$module] 'build-deps/qt'
}

"[Paths]`nPrefix=.." | Set-Content -Encoding ascii build-deps/qt/bin/qt.conf
