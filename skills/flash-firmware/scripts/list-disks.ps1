# list-disks.ps1 - list whole disks that can be flashed. Partitions are not shown.
# Windows equivalent of list-disks.sh. Run in PowerShell; no elevation needed to list.
$ErrorActionPreference = 'Stop'

Write-Host 'Whole disks only. Writing to one of them erases every partition on it.'
Write-Host 'Match the disk in Etcher/Rufus by number, size and model.'
Write-Host ''

Get-Disk |
    Select-Object Number,
        FriendlyName,
        @{ Name = 'SizeGB'; Expression = { [math]::Round($_.Size / 1GB, 1) } },
        BusType,
        PartitionStyle,
        IsBoot,
        IsSystem |
    Format-Table -AutoSize
