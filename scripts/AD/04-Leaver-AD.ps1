<#
.SYNOPSIS  JML Leaver (AD): disable, scramble password, remove department groups, quarantine in Disabled-Users.
.EXAMPLE   .\04-Leaver-AD.ps1 -RequestId RITM0010003
#>
param([Parameter(Mandatory)][string]$RequestId)
. "$PSScriptRoot\JML-AD-Common.ps1"
Assert-JMLTicket -RequestId $RequestId

$ADTarget = Get-ADUser -Identity $Sam -Properties Description,Enabled
if ($ADTarget.Description -ne 'JML-LAB-TEST-ACCOUNT') { throw 'Account tag mismatch; inspect first. STOP.' }
if ($ADTarget.SamAccountName -ne 'jml.jellis')        { throw 'Wrong test user. STOP.' }

Disable-ADAccount -Identity $ADTarget

# Scramble the password so the old one cannot be reused if the account is ever re-enabled
$Chars  = [char[]](33..126)
$Random = -join (1..32 | ForEach-Object { $Chars | Get-Random })
Set-ADAccountPassword -Identity $ADTarget -Reset -NewPassword (ConvertTo-SecureString $Random -AsPlainText -Force)
Remove-Variable Random

foreach ($GroupName in $FinanceGroup, $ITGroup) {
    $Members = @(Get-ADGroupMember $GroupName | Select-Object -ExpandProperty DistinguishedName)
    if ($ADTarget.DistinguishedName -in $Members) {
        Remove-ADGroupMember -Identity $GroupName -Members $ADTarget -Confirm:$false
        "Removed from $GroupName"
    }
}

Move-ADObject -Identity (Get-ADUser -Identity $Sam).DistinguishedName -TargetPath $LeaverOU
Set-ADUser -Identity $Sam -Description 'JML-LAB-TEST-ACCOUNT; OFFBOARDED'

$Disabled = Get-ADUser -Identity $Sam -Properties Enabled,Description
$G = @(Get-ADPrincipalGroupMembership $Sam | Select-Object -ExpandProperty Name)
[PSCustomObject]@{
    Identity       = $Disabled.SamAccountName
    AccountEnabled = $Disabled.Enabled                                # expected False
    Description    = $Disabled.Description
    FinanceAccess  = ($FinanceGroup -in $G)                           # expected False
    ITAccess       = ($ITGroup -in $G)                                # expected False
    DisabledOU     = ($Disabled.DistinguishedName -like "*$LeaverOU") # expected True
    AllGroups      = ($G -join '; ')                                  # Domain Users only (primary group)
} | Format-List

Save-JMLADSnapshot -RequestId $RequestId -Stage Leaver
