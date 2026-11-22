<#
.SYNOPSIS  JML Mover (AD): Finance Analyst -> IT Support Analyst. Old access removed BEFORE new access granted.
.EXAMPLE   .\03-Mover-AD.ps1 -RequestId RITM0010002
#>
param([Parameter(Mandatory)][string]$RequestId)
. "$PSScriptRoot\JML-AD-Common.ps1"
Assert-JMLTicket -RequestId $RequestId

Save-JMLADSnapshot -RequestId $RequestId -Stage Mover-Before

Remove-ADGroupMember -Identity $FinanceGroup -Members $Sam -Confirm:$false
Add-ADGroupMember    -Identity $ITGroup      -Members $Sam
Set-ADUser -Identity $Sam -Department 'IT' -Title 'IT Support Analyst'
Move-ADObject -Identity (Get-ADUser -Identity $Sam).DistinguishedName -TargetPath $ITOU

$Moved = Get-ADUser -Identity $Sam -Properties Department,Title
$G = @(Get-ADPrincipalGroupMembership $Sam | Select-Object -ExpandProperty Name)
[PSCustomObject]@{
    Employee      = $Moved.Name
    Department    = $Moved.Department
    JobTitle      = $Moved.Title
    FinanceAccess = ($FinanceGroup -in $G)                       # expected False
    ITAccess      = ($ITGroup -in $G)                            # expected True
    LocatedInITOU = ($Moved.DistinguishedName -like "*$ITOU")    # expected True
    AllGroups     = ($G -join '; ')
} | Format-List

Save-JMLADSnapshot -RequestId $RequestId -Stage Mover-After
