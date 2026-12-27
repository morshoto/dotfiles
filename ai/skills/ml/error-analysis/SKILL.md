---
name: error-analysis
description: Diagnose ML prediction errors, regressions, and weak subgroups using held-out predictions and concrete failure cases.
---

# Find actionable failure patterns

Use permissible held-out predictions. Join predictions, labels, and allowed
metadata by stable keys with fold and repeat where needed. Reconcile missing
predictions, duplicate keys, label order, units and thresholds before assigning
blame to the model. Keep evaluation-only attributes out of serving features.

1. Reproduce the aggregate score. Choose a diagnostic aligned with its cost,
   such as signed residuals by horizon, class confusion at a fixed threshold,
   calibration by confidence, or missed relevant items per query.
2. Start with important populations and known failure modes. Show slice size,
   base rate, error severity, and uncertainty. Separate frequent errors from
   costly ones. For non-additive metrics, recompute on the affected set and
   describe the effect without summing slice scores.
3. For paired comparisons, count corrections, new errors and persistent
   failures. Check whether composition, threshold changes, or a small number
   of groups explain the difference. Validate newly discovered slices on
   separate data when possible.
4. Inspect a privacy-safe sample of typical failures, severe failures and
   matched successes. Distinguish label ambiguity, missing information,
   pipeline defects and distribution shifts. Mark explanations as hypotheses.

Rank fixes by likely impact and give a discriminating test for each. For
example, if recall falls only on short queries, compare retrieval coverage
before changing the classifier. Retain a regression slice for future checks.
