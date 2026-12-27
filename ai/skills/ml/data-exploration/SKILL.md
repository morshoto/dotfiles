---
name: data-exploration
description: Profile an unfamiliar dataset before modeling. Use for exploratory analysis, schema checks, data quality, or distribution shifts.
---

# Explore the data

Start with the intended prediction or decision. Identify the observation unit,
entity key, reference time, target definition, and when labels mature. Separate
what the data dictionary promises from what the records show.

1. Inventory versions, partitions, row counts, types, units, and join keys.
   On large inputs, project the needed columns and sample reproducibly across
   time and sources. State the sample frame, size, seed, and coverage. Label
   approximate counts and distinguish checks that require the full population.
2. Check candidate keys for nulls and duplicates. Compare row and distinct-key
   counts before and after each join. Investigate unmatched rows and fan-out.
   For example, joining orders to items can silently weight the target by basket size.
3. Quantify missing values, sentinel codes, invalid ranges, rare categories,
   and target prevalence or quantiles. Include denominators. Compare important
   distributions by time, source, and relevant cohorts to expose collection changes.
4. Keep sealed labels untouched. Compare unlabeled evaluation inputs only if
   the protocol permits it. Use training data for target associations and name
   possible proxies that need a leakage audit.

Return a compact profile and rank findings by their likely effect on the
decision. For each consequential anomaly, give a reproducible aggregate check
and the next investigation. Keep raw examples and identifiers private.
