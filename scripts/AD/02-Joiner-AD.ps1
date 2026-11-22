<#
.SYNOPSIS  JML Joiner (AD): creates the Finance Analyst account with Finance-only access.
.EXAMPLE   .\02-Joiner-AD.ps1 -RequestId RITM0010001
#>
param([Parameter(Mandatory)][string]$RequestId)
. "$PSScriptRoot\JML-AD-Common.ps1"
Assert-JMLTicket -RequestId $RequestId

if (Get-ADUser -Filter "SamAccountName -eq '$Sam'") { throw 'User already exists. STOP.' }

$ADPassword = Read-Host 'Unique temporary AD password' -AsSecureString
New-ADUser -Name 'Jordan Ellis' -GivenName 'Jordan' -Surname 'Ellis' -DisplayName 'Jordan Ellis' `
    -SamAccountName $Sam -UserPrincipalName $ADUPN `
    -Department 'Finance' -Title 'Finance Analyst' `
    -Path $FinanceOU -AccountPassword $ADPassword `
    -ChangePasswordAtLogon $true -Enabled $true -Description 'JML-LAB-TEST-ACCOUNT'
Remove-Variable ADPassword

Add-ADGroupMember -Identity $FinanceGroup -Members $Sam

$G = @(Get-ADPrincipalGroupMembership $Sam | Select-Object -ExpandProperty Name)
[PSCustomObject]@{
    Employee      = 'Jordan Ellis'
    Department    = (Get-ADUser $Sam -Properties Department).Department
    FinanceAccess = ($FinanceGroup -in $G)   # expected True
    ITAccess      = ($ITGroup -in $G)        # expected False
    AllGroups     = ($G -join '; ')
} | Format-List

Save-JMLADSnapshot -RequestId $RequestId -Stage Joiner
