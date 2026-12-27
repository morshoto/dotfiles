---
name: hillclimb
description: Iteratively improve one measurable objective within a bounded search. Use for adaptive optimization with a repeatable baseline, guardrails, and a stopping rule.
---

# Improve a metric under constraints

Use adaptive search only when the task permits choosing the next trial from
earlier results. Preserve predeclared comparisons and mandatory trials.

## Establish the baseline

- Pin the starting candidate, evaluation command, workload, input IDs,
  splits, seeds, environment, metric direction and units. Keep confirmation
  data out of the search.
- Define the target relative to the original baseline, minimum useful step,
  noise tolerance, and constraints such as quality, memory, or latency.
  Distinguish relative percentages from percentage points.
- Establish a finite trial, time, or compute ceiling within the authorized
  allocation. Include failed attempts and reserve confirmation cost. If no
  meaningful bound or measurable objective exists, propose one before running.
- Reproduce the baseline. Verify output completeness and the amount of work
  done. Estimate variability with repeated or paired measurements. Stop and
  repair an insensitive or unstable measurement before optimizing it.

## Run each trial

1. Check remaining budget, prior attempts, and stopping rules. Choose one
   mechanism and predict how it should move the metric. Start from the
   current best feasible candidate in an isolated copy or configuration.
2. Hold the evaluation procedure fixed. Compare against the incumbent on
   matched inputs. Check correctness and all guardrails before accepting a
   gain. A faster run that skipped examples is invalid.
3. Log the trial ID, parent, hypothesis, exact change, score, paired delta,
   resource cost, constraints, evidence location, and verdict. Record
   failures and ambiguous results. Preserve the incumbent on ties, noisy
   improvements or violations. Discard only changes owned by this trial.
4. Use the observed result to choose the next experiment. Never spend past
   a hard limit to meet a target. Stop on the agreed success or plateau
   condition, exhausted budget, or loss of valid measurement.

Report the best feasible candidate against the original baseline, total cost,
stopping reason and unsuccessful ideas. Confirm the frozen selection once
on reserved evidence when authorized. If confirmation fails, retain the
control and report the search gain as exploratory. Do not tune on that result.
