---
name: model-ensemble
description: Build or assess ML blends, voting, and stacking with aligned predictions, leakage checks, and independent evaluation of model selection.
---

# Evaluate a combination

Inventory each model's training data, fold assignments, fit history, feature
availability, prediction scale, class order, and inference cost. Identify
the strongest eligible single model under the same validation protocol.

## Align predictions

Join by immutable sample ID and repeat. For one row per ranked item, use
the query ID, item ID and repeat together. Verify unique coverage,
label identity, class ordering, units and finite values. Check probability
ranges and normalization where applicable. Preserve query boundaries for
ranking. Resolve missing predictions explicitly before comparing candidates.

Trace each out-of-fold prediction to a model whose fitting and selection
excluded the held-out example and any related groups or future information
disallowed by the split. Quarantine unverifiable predictions. For an external
model, document any unknown training overlap.

## Measure incremental value

1. Examine residual correlation, joint failures and performance by slice.
   Start with a simple fixed combination on comparable scales. Include the
   best single model and equal weights as controls.
2. For learned weights, calibration, stacking, or model selection, reserve an
   independent evaluation set or use nested splits. Within each outer training
   set generate inner out-of-fold features for the combiner. Refit base models
   on the outer training set, predict its untouched outer validation set,
   then apply the fitted combiner. Keep all tuning inside the outer boundary.
3. A global out-of-fold matrix can still leak between outer folds through
   base-model training. If only that matrix exists, label a tuned in-sample
   blend exploratory and specify what independent evidence is missing.
4. Measure paired improvement, stability, cost, and the effect of removing
   each component. Favor the simplest combination meeting the decision rule.

Record component versions, transformations, weights or fitted combiner,
prediction order, and a reproducing command. Verify the final inference
recipe matches the evaluated procedure before recommending deployment.
