# img-to-iso.ps1 - copy a ZeroWrt .img/.img.gz to a .iso for balenaEtcher or Rufus.
# The bytes are unchanged: both tools write .iso sector by sector, so this is a raw copy
# with an .iso name, not an ISO9660 filesystem.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Image,
    [string]$Out,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Image -PathType Leaf)) {
    throw "no such image: $Image"
}

$Image = (Resolve-Path -LiteralPath $Image).Path
$name = Split-Path -LiteralPath $Image -Leaf

if ($name -like '*.img') {
    $base = $Image.Substring(0, $Image.Length - 4)
}
elseif ($name -like '*.img.gz') {
    $base = $Image.Substring(0, $Image.Length - 3) -replace '\.img$', ''
}
else {
    throw "expected a .img or .img.gz file, got: $name"
}

if (-not $Out) {
    $Out = "$base.iso"
}
elseif (-not [System.IO.Path]::IsPathRooted($Out)) {
    $Out = Join-Path (Split-Path -LiteralPath $Image) $Out
}

if ((Test-Path -LiteralPath $Out) -and -not $Force) {
    throw "$Out already exists; pass -Force to overwrite"
}

# Verify the download against sha256sums.txt when it sits next to the image.
$sums = Join-Path (Split-Path -LiteralPath $Image) 'sha256sums.txt'
if (Test-Path -LiteralPath $sums) {
    $line = Select-String -LiteralPath $sums -SimpleMatch $name | Select-Object -First 1
    if ($line) {
        $want = ($line.Line -split '\s+')[0]
        $got = (Get-FileHash -LiteralPath $Image -Algorithm SHA256).Hash
        if ($want -ne $got) {
            throw "sha256 mismatch for $name`n  expected: $want`n  actual  : $got"
        }
        Write-Host "sha256 verified: $name"
    }
    else {
        Write-Warning "$name is not listed in $sums; checksum not verified"
    }
}
else {
    Write-Warning "sha256sums.txt not found next to the image; checksum not verified"
}

$tmp = "$Out.part"
if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }

try {
    if ($name -like '*.gz') {
        $input = [System.IO.File]::OpenRead($Image)
        try {
            $gzip = New-Object System.IO.Compression.GZipStream($input, [System.IO.Compression.CompressionMode]::Decompress)
            try {
                $output = [System.IO.File]::Create($tmp)
                try { $gzip.CopyTo($output) } finally { $output.Dispose() }
            }
            finally { $gzip.Dispose() }
        }
        finally { $input.Dispose() }
    }
    else {
        Copy-Item -LiteralPath $Image -Destination $tmp -Force
    }

    $bytes = (Get-Item -LiteralPath $tmp).Length
    if ($bytes -lt 20971520) {
        throw "$bytes bytes is not a firmware image"
    }
    Move-Item -LiteralPath $tmp -Destination $Out -Force
}
finally {
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
}

$hash = (Get-FileHash -LiteralPath $Out -Algorithm SHA256).Hash.ToLower()
Write-Host ''
Write-Host "iso     : $Out ($([math]::Round($bytes / 1MB, 0)) MB)"
Write-Host "sha256  : $hash"
Write-Host "source  : $Image"
Write-Host ''
Write-Host 'This is a raw disk image with an .iso name, not an ISO9660 filesystem.'
Write-Host 'Pick the target disk in Etcher/Rufus and write in DD/raw mode.'
Write-Host 'Everything on that disk will be erased.'
