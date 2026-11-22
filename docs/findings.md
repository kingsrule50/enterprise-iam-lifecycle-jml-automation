# Findings: Access That Did Not Come From the JML Request

Both findings were caught by the `OtherGroups` column in the cloud evidence row, which lists **every** group the user is in that the lab didn't grant. Checking only the groups you expect would have missed both.

---

## Finding 1: Automatic org-wide Microsoft 365 group membership

| Attribute | Value |
| --- | --- |
| Detected | Joiner snapshot, RITM0010001 |
| Group type | `Unified` (Microsoft 365 group), mail-enabled, not security-enabled, no membership rule |
| Cause | Teams **org-wide team** behaviour: every new member account in the tenant is added automatically |
| Leaver state | **Still a member after disable** (org-wide removal happens at deletion) |
| Risk | Low here (the user has no licence). In a licensed tenant, every joiner gets the org-wide team's chat and files on day 1, outside the access request. |

**Recommendation**
- Treat org-wide teams as a documented **baseline entitlement**, so joiner approvals reflect it.
- Confirm that the leaver process (deletion or retention) removes the membership on schedule.

**Action taken:** none. I recorded it in RITM0010001 and RITM0010003. The group isn't owned by the lab.

---

## Finding 2: Ownerless dynamic security group triggered by a department change

| Attribute | Value |
| --- | --- |
| Detected | Mover-After snapshot, RITM0010002 (absent in Mover-Before) |
| Group | `LAB-Dynamic-IT-Users`: `DynamicMembership`, **SecurityEnabled = True**, processing **On** |
| Rule | `(user.department -eq "IT")` |
| Owners | **None** |
| Created | 2026-09-11 (pre-existing, not created by this lab) |
| Leaver state | **Still a member after disable.** The rule never checks `accountEnabled`. |

**Why it matters**
- An **attribute change granted security-group access** that wasn't in the approved request. Anything assigned to that group (apps, Conditional Access scope, Azure RBAC, file permissions) moves with the user.
- **Ownerless** means no one is accountable for reviewing its membership or what it grants.
- A disabled leaver stays in the group, so re-enabling the account (by mistake or through compromise) restores the access instantly.

**Recommendations**
1. Make dynamic rules lifecycle-aware: `(user.department -eq "IT") -and (user.accountEnabled -eq true)`.
2. Clear or archive the department and other rule-driving attributes as part of leaver processing.
3. Assign an accountable owner, and include the group in periodic access reviews.
4. Add a mover-checklist step: *list dynamic groups whose rules reference changed attributes.*

**Action taken:** none. Dynamic membership can't be removed manually, and the group isn't owned by the lab. I recorded it in RITM0010002 (detection) and RITM0010003 (leaver recheck).

---

## Related observation

The My Apps portal showed tenant-wide apps that don't require user assignment (for example Copilot Studio), visible to every user by default. This is the same pattern again: some access comes from tenant settings, not from the request.
