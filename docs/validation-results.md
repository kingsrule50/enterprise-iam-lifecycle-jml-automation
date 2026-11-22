# Validation Results

## Evidence timeline (UTC)

| Stage | Ticket | AD row | Entra row |
| --- | --- | --- | --- |
| Joiner | RITM0010001 | 2026-11-21 01:53 · Finance · enabled · Finance=True / IT=False · OtherGroups: none | 2026-11-21 02:09 · Finance · enabled · Finance=True / IT=False · OtherGroups: org-wide M365 group |
| Mover-Before | RITM0010002 | 2026-11-21 02:51 · Finance · Finance=True / IT=False | 2026-11-21 02:59 · Finance · Finance=True / IT=False |
| Mover-After | RITM0010002 | 2026-11-21 02:56 · IT · OU=IT · Finance=False / IT=True · OtherGroups: none | 2026-11-21 03:06 · IT · Finance=False / IT=True · OtherGroups: org-wide M365 group; **LAB-Dynamic-IT-Users** |
| Leaver | RITM0010003 | 2026-11-22 02:40 · disabled · OU=Disabled-Users · Finance=False / IT=False · OtherGroups: none | 2026-11-22 02:24 · disabled · Finance=False / IT=False · OtherGroups: org-wide M365 group; **LAB-Dynamic-IT-Users** |

Full rows: [`evidence/`](../evidence) (redacted copies).

## Test cases

| Test | Action | Expected | Result |
| --- | --- | --- | --- |
| T01 | Create an AD user that already exists | Stops without overwriting | **Check executed** before the create. Collision path not exercised (the user did not exist). |
| T02 | Create a cloud UPN that already exists | Stops | **Check executed** before the create. Collision path not exercised. |
| T03 | Wrong or empty tenant context | Stops before any write | **PASS (observed).** A pasted block left the tenant ID empty, the connection failed, and the tenant check threw `Tenant mismatch. STOP.` before any write. |
| T04 | Joiner membership | Finance True, IT False | **PASS** in AD and Entra |
| T05 | Mover membership | Finance False, IT True | **PASS** in AD and Entra (Finance removed first) |
| T06 | Leaver account state | AD and Entra disabled | **PASS** |
| T07 | Leaver lab memberships | Both departments removed | **PASS**. Lab groups removed. Non-lab memberships remained (see findings). |
| T08 | New cloud sign-in after block | Denied | **PASS.** Entra sign-in log: error **50057**, "The user account is disabled." |
| T09 | Insufficient IAM permission | Error, not elevation | **Not performed** (optional). |
| T10 | Ticket vs. actual changes | Approved scope matches the final state | **PASS.** Each RITM's approved scope matches its evidence rows. |

## Additional checks

- **Joiner first sign-in:** the forced password change worked (`ForceChangePasswordNextSignIn`).
- **Joiner licensing:** Assigned licences = 0, as intended (least privilege).
- **Leaver AD residue:** only `Domain Users` (the primary group) remains, which is expected.
