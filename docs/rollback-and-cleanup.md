# Rollback and Cleanup

## Rollback (lab procedures, each needs a new authorisation)

| Scenario | AD | Entra | Note |
| --- | --- | --- | --- |
| Cancelled joiner | `Disable-ADAccount`; remove Finance membership | Disable the user; remove Finance membership | Keep the evidence |
| Mover rollback | Remove IT, add Finance, reset Department/Title, move to Finance OU | Remove IT, add Finance, reset Department/JobTitle | **Check current state first.** Never restore entitlements blindly. |
| Mistaken leaver | `Enable-ADAccount` | `Update-MgUser -AccountEnabled:$true` | Re-enabling restores **no** groups and **no** revoked tokens. Grant only newly approved access. Watch for dynamic groups that reattach automatically (Finding 2). |

## Cleanup (only after the repo, README and screenshots are final)

**Inventory first:**

```powershell
# AD session
Get-ADObject -Filter * -SearchBase $LabOU -SearchScope Subtree | Select-Object Name, ObjectClass, DistinguishedName
```

If the inventory shows lab objects only:

```powershell
# AD session
Get-ADOrganizationalUnit -Filter * -SearchBase $LabOU |
    Set-ADOrganizationalUnit -ProtectedFromAccidentalDeletion $false
Remove-ADOrganizationalUnit -Identity $LabOU -Recursive -Confirm:$false

# Graph session (after dot-sourcing JML-Entra-Common.ps1)
Remove-MgUser  -UserId  $CloudUser.Id
Remove-MgGroup -GroupId $CloudFinance.Id
Remove-MgGroup -GroupId $CloudIT.Id
```

- Deleted Entra users stay under **Deleted users** for 30 days. Delete the test user permanently there, so the UPN can be reused in the next redo.
- Deleting the user also removes the org-wide group membership (Finding 1).
- **Don't delete `LAB-Dynamic-IT-Users`.** It isn't a lab object. Report it to the tenant owner with the recommendations in `findings.md`.
- Remove the local evidence folders after the redacted copies are committed: `C:\JML-Lab\Evidence` on DC01 and on the workstation.
- ServiceNow: keep the three closed RITMs as the audit record. The catalog item can be set to inactive.
