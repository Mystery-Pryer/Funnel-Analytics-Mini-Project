# Cross-Repository Promotion Manifest Standard

Every private-to-public evidence promotion must record: source repository and commit; destination repository and commit; selected files; sanitization performed; restriction/privacy review; approval; validation and result; date; operator; and residual risks.

Use `governance/promotion_manifest.csv`. Create a row before promotion with `destination_commit` set to `PENDING`, then update it after the destination commit is verified remotely. Never promote restricted sources, credentials, personal records, or unsupported claims.

## Columns

| Column | Meaning |
|---|---|
| `promotion_id` | Stable identifier for the promotion. |
| `date` | Date the promotion was performed. |
| `source_repository` | Where the evidence came from. |
| `source_commit` | Commit the evidence was taken from. |
| `destination_repository` | Where the evidence was published. |
| `destination_commit` | Commit in the destination, or `PENDING` until it is verified remotely. |
| `selected_files` | The files or folders that were promoted. |
| `sanitization_performed` | What was removed or rewritten before publishing. |
| `restriction_privacy_review` | The review that confirmed nothing restricted was included. |
| `approval` | Who approved the publication. |
| `validation_result` | What was run to confirm the published tree behaves as claimed. |
| `operator` | Who performed the promotion. |
| `residual_risks` | What is still known to be limited or unproven. |
