<#
.SYNOPSIS  Produces publish-safe copies of the evidence CSVs.
.DESCRIPTION
    Replaces the shared tenant's org-wide group name with a neutral placeholder and writes
    *-redacted.csv files next to the originals. Originals are never modified.
.EXAMPLE   .\Redact-JMLEvidence.ps1 -Path C:\JML-Lab\Evidence -TenantGroupName 'Contoso DEV'
#>
param(
    [Parameter(Mandatory)][string]$Path,
    [Parameter(Mandatory)][string]$TenantGroupName,
    [string]$Placeholder = '<org-wide M365 group>'
)
Get-ChildItem -Path $Path -Filter '*-JML-Evidence.csv' | ForEach-Object {
    $Out = Join-Path $_.DirectoryName ($_.BaseName + '-redacted.csv')
    (Get-Content $_.FullName -Raw).Replace($TenantGroupName, $Placeholder) | Set-Content -Path $Out -NoNewline
    $Left = Select-String -Path $Out -SimpleMatch $TenantGroupName
    if ($Left) { throw "Redaction incomplete in $Out" }
    "Redacted copy written: $Out"
}
