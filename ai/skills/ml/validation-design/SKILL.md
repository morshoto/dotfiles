---
name: validation-design
description: Design reproducible train, validation, and test splits for an ML task, including grouped, temporal, spatial, and nested evaluation.
---

# Design validation around the prediction

Describe the target population, prediction time, horizon, scoring unit, and
which entities will be familiar at inference. Decide how the evaluation should
weight repeated observations, groups, or periods.

## Choose the split

- For independent rows, use a seeded split and stratify when feasible to
  preserve rare outcomes. Check minority counts before choosing the fold count.
- For unseen users, sites, documents, or related examples, keep the entire
  related group together. Use geographic blocks and buffers where nearby
  observations would otherwise make transfer look easier.
- For future predictions, use rolling origins. At each origin fit only on
  labels already available, purge overlapping outcome windows as needed,
  and evaluate the actual horizon. Reproduce reporting delays and cold starts.
- For multiple constraints, enforce them together. For example, evaluate new
  shops in future months by excluding their history and advancing time.
  Report any resulting gaps in the intended population.

## Make the split auditable

Specify a reproducible mapping from stable IDs to each train and evaluation
partition, with data version, seed or cutoffs, and exclusions. Verify disjoint
keys, required group separation, temporal eligibility, coverage, and per-fold
support for the metric. Record missing or repeated held-out predictions by
design, especially for rolling windows.

Fit preprocessing inside each training partition. When choosing models,
thresholds, or blend weights, use inner splits respecting the same constraints.
Reserve outer predictions or a sealed set for assessing the selection procedure.
Specify whether the metric is pooled or averaged over folds and why. Report
how uncertainty will reflect the independent unit and any remaining mismatch
between evaluation and deployment.
