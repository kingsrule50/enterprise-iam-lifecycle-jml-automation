# JML Workflow: What Ran, Where, and In What Order

Two consoles were used, and I titled each one to avoid running a command in the wrong session:

| Window | Where | Shell | Purpose |
| --- | --- | --- | --- |
| `DC01 - AD` | Domain controller (Hyper-V VM) | Windows PowerShell 5.1 | AD changes + `AD-JML-Evidence.csv` |
| `5560 - GRAPH (cloud)` | Operator workstation (host) | PowerShell 7 | Graph changes + `Entra-JML-Evidence.csv` |

## Order of operations

| # | Stage | AD (DC01) | Entra (workstation) | ServiceNow |
| --- | --- | --- | --- | --- |
| 0 | Prep | `01-Prepare-ADLab.ps1` | `01-Prepare-EntraGroups.ps1` | Build catalog item |
| 1 | Joiner | `02-Joiner-AD.ps1 -RequestId RITM0010001` | `02-Joiner-Entra.ps1 -RequestId RITM0010001` → first sign-in test | Approve → fulfil → close |
| 2 | Mover | `03-Mover-AD.ps1 -RequestId RITM0010002` | `03-Mover-Entra.ps1 -RequestId RITM0010002` → `05-Inspect-ExtraGroups.ps1` | Approve → fulfil (+ findings) → close |
| 3 | Leaver | `04-Leaver-AD.ps1 -RequestId RITM0010003` | `04-Leaver-Entra.ps1 -RequestId RITM0010003` (run first) → blocked sign-in test | Approve → fulfil (+ T08, findings recheck) → close |

## Design rules I applied

- **Ticket before change:** every stage script refuses to run without a valid RITM.
- **Check the target before writing:** the tenant ID, the exact UPN, the cloud-only flag, the AD description tag and the group display name against its ID.
- **Remove before grant (mover):** the user never holds old and new access at the same time.
- **Disable before revoke (leaver):** disabling blocks new sign-ins, and revoking invalidates refresh tokens.
- **Evidence per stage:** a timestamped row for Joiner, Mover-Before, Mover-After and Leaver, in each directory.
- **Never touch what I don't own:** groups found outside the lab are investigated read-only and reported, not removed.
- **Secrets never persist:** passwords are prompted with `-AsSecureString`, and the cloud plain-text copy is cleared in a `finally` block.
