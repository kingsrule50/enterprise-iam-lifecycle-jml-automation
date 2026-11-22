<#
.SYNOPSIS
    Shared variables and the evidence helper for the AD side of the JML lab.
.DESCRIPTION
    Dot-source this file at the start of every AD session on the domain controller
    (or a domain-joined RSAT workstation):   . .\JML-AD-Common.ps1
    Windows PowerShell 5.1 + ActiveDirectory module.
#>
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

$Domain       = Get-ADDomain
$BaseDN       = $Domain.DistinguishedName
$LabOU        = "OU=JML-Lab,$BaseDN"
$FinanceOU    = "OU=Finance,$LabOU"
$ITOU         = "OU=IT,$LabOU"
$LeaverOU     = "OU=Disabled-Users,$LabOU"
$Sam          = 'jml.jellis'
$FinanceGroup = 'SG-JML-LAB-Finance'
$ITGroup      = 'SG-JML-LAB-IT'
$ADUPN        = "$Sam@$($Domain.DNSRoot)"
$EvidenceDir  = 'C:\JML-Lab\Evidence'

function Assert-JMLTicket {
    param([Parameter(Mandatory)][string]$RequestId)
    if ($RequestId -notmatch '^RITM\d{7}$') { throw "No valid approved ticket ('$RequestId'). STOP." }
}

function Save-JMLADSnapshot {
    <# Appends one timestamped evidence row for the test user. OtherGroups must stay empty. #>
    param(
        [Parameter(Mandatory)][ValidatePattern('^RITM\d{7}$')][string]$RequestId,
        [Parameter(Mandatory)][ValidateSet('Joiner','Mover-Before','Mover-After','Leaver')][string]$Stage
    )
    New-Item -Path $EvidenceDir -ItemType Directory -Force | Out-Null
    $U = Get-ADUser -Identity $Sam -Properties Department,Title,Enabled
    $G = @(Get-ADPrincipalGroupMembership $Sam | Select-Object -ExpandProperty Name)
    $Row = [PSCustomObject]@{
        TimestampUTC   = (Get-Date).ToUniversalTime().ToString('o')
        RequestID      = $RequestId
        Stage          = $Stage
        Identity       = $U.SamAccountName
        Department     = $U.Department
        JobTitle       = $U.Title
        AccountEnabled = $U.Enabled
        FinanceAccess  = ($FinanceGroup -in $G)
        ITAccess       = ($ITGroup -in $G)
        OU             = ($U.DistinguishedName -split ',', 2)[1]
        OtherGroups    = (($G | Where-Object { $_ -notin @($FinanceGroup, $ITGroup, 'Domain Users') }) -join ';')
    }
    $Row | Export-Csv "$EvidenceDir\AD-JML-Evidence.csv" -NoTypeInformation -Append
    $Row | Format-List
}

Write-Host "JML AD session ready: $($Domain.DNSRoot) | test identity $ADUPN" -ForegroundColor Cyan
