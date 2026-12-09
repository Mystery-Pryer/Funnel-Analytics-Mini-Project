# Managed Repository Scope

Managed DQE repositories: `Career-Operations`, `Data-Quality`, `Data-Quality-Portfolio`, `SaaS-Funnel-Data-Quality-Analytics`, `peptide-systems-lab`, `repo-automation`, and `awesome-data-quality`.

The funnel project was published as `Funnel-Analytics-Mini-Project` and renamed to `SaaS-Funnel-Data-Quality-Analytics` once the analysis layer landed. GitHub keeps the old URL as a redirect, so older links still resolve.

Reference/upstream repositories: `awesome`, `fg-data-profiling`, and `pandas_dq`. Do not apply DQE policies, automation, formatting, or commits to them unless the user explicitly changes their classification.

Safety, privacy, authorization, and non-destructive constraints always govern. Current explicit user intent governs intended changes. Verified remote state governs facts, history, and progress. Committed policies and task contracts govern execution unless deliberately changed.

If a checkout is dirty, fetch and inspect without altering it. When safe, create an isolated Git worktree from the verified remote default branch. Never reset, rebase, force-push, auto-stash, overwrite, discard, or silently merge existing work.
