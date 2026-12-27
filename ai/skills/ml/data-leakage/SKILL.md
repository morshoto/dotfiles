---
name: data-leakage
description: Audit ML features, training pipelines, and evaluation splits for target leakage, temporal lookahead, or train–validation contamination.
---

# Audit information flow

Define the prediction cutoff and the information a fresh prediction may use.
Trace the path from raw records through joins, transformations, fitting,
model selection, and scoring. Include cached features and pretrained artifacts.

- **Time.** Compare event, publication, revision, and label availability times.
  Rebuild a snapshot as of the cutoff. A backfilled diagnosis can have an early
  event date and still be unavailable at inference.
- **Identity.** Count shared entities, duplicate content, and related samples
  across partitions. Check groups before augmentation. Decide whether returning
  entities belong in evaluation using the deployment scenario.
- **Fitting.** Trace fit indices for imputers, vocabularies, target statistics,
  feature selection, calibration, thresholds, and ensemble weights. An outer
  validation label must have no path into that fold's fitted decisions.
- **Selection.** Audit repeated holdout queries, leaderboard feedback, and
  model choices informed by the evaluation set. Mark an exposed holdout as
  development data and identify a fresh confirmation path.

For each suspect path, show the source, forbidden information, affected rows
or folds, and a check capable of disproving the suspicion. When authorized,
mask the suspect source or rebuild the affected stages inside folds, then
compare on identical eligible rows. A score drop alone cannot prove leakage.

Return confirmed violations, cleared suspicions, and unresolved risks separately.
Identify which results and cached descendants need recomputation. Preserve
original artifacts for audit.
