---
name: feature-engineering
description: Design and evaluate feature transformations or feature families with point-in-time availability, fold-safe fitting, and controlled ablations.
---

# Test a feature hypothesis

For each proposed signal, write the mechanism it might capture, the failure
mode it addresses, and what should happen if the hypothesis is wrong. Rank
ideas by likely gain, cost of computing them at inference, and data risk.

1. Specify source keys, units, availability time, valid window, missing-value
   behavior, and fallback for an unseen entity. For historical counts, use
   only records published by the prediction cutoff. Exclude the event being
   predicted when it contributes to its own feature.
2. Fit learned transforms on the training partition. Build target-derived
   training features by cross-fitting within it, then fit on that partition
   to transform its validation rows. Preserve group and time constraints.
   Include data version, cutoff, split and transform settings in cache identity.
3. Check small examples by hand, including a late record, an unseen category,
   and an empty history. Changing a future observation or held-out label
   should leave earlier training features unchanged. Compare offline and
   serving values for the same inputs.
4. If execution is in scope, add or remove one family at a time against a
   frozen baseline. Match evaluation IDs, splits, tuning effort and seeds.
   Measure paired score changes, important slices, memory and serving cost.

Return reproducible definitions and a keep, drop, or retest decision per
family. Distinguish proposed signals from measured gains. Check redundant
families together when individual ablations mask substitutable signals.
