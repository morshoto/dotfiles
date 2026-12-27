---
name: experiment-review
description: Review completed ML experiments for comparability, statistical uncertainty, and evidence supporting adoption or further trials.
---

# Review the evidence

Start with the recorded decision rule and full run inventory. Reconcile planned
conditions against attempts, including failures and missing outputs. Treat
an unscored run as missing. Report operational failures separately from
the scientific conclusions.

1. Match predictions to the same eligible examples by stable ID, target,
   fold, and repeat. Check data versions, preprocessing fit boundaries, seeds,
   scoring code and resource constraints. Explain differences before pairing.
   Do not silently drop hard cases that only one model failed to score.
2. Recompute the primary metric from saved outputs when possible. Show
   baseline, candidate, delta with direction, and dispersion across seeds or
   periods. Flag metric changes, selection on the holdout, or uneven tuning.
3. Quantify uncertainty at the independent sampling unit. For correlated rows,
   resample whole groups or time blocks together across models and recompute
   the metric for each paired draw. Overlapping training folds are dependent.
   Explain limits if there are too few independent observations.
4. Compare against the agreed minimum effect, reliability, and cost gates.
   Report exploratory slices and multiple comparisons separately. Assess
   the selected winner on independent evidence before recommending promotion.

Give a decision with supporting artifact paths and the strongest competing
explanation. When evidence is incomplete, identify the smallest check that
could settle it. Keep the current control until the promotion criteria hold.
