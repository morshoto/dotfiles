---
name: experiment-design
description: Plan a controlled ML experiment or ablation before running it. Define the hypothesis, comparisons, resource budget, and decision criteria.
---

# Design a decision-making experiment

Identify the decision the study should change. State a falsifiable prediction,
the proposed mechanism, and an outcome that would contradict it. If the
question can be answered by replaying existing artifacts, start there.

## Freeze the comparison

- Pin the control and its reproduction command, data snapshot, split IDs,
  evaluation code, environment, and random seeds. Record known deviations.
- Give each condition a stable ID. For an ablation, vary one factor against
  the same control. For an interaction, include the individual changes and
  their combination. Distinguish independent variants from cumulative steps.
- Choose the primary metric, direction, minimum useful effect, safety or cost
  limits, and uncertainty method before looking at results. Specify the unit
  of replication and how repeated runs are paired. Protect confirmation data.
- Separate a fixed comparison matrix from an adaptive search. For a fixed
  study list every planned condition, including negative controls where useful.
  For adaptive work specify the search space, stopping rule and independent
  confirmation. Do not convert between designs based on interim scores.

## Check feasibility

Estimate cost from a representative pilot or existing measurements. Include
baseline reruns, setup, retries and final confirmation. Check runtime, storage,
hardware, concurrency and quotas. Identify the smallest informative design
when resources are tight and flag any change to an agreed protocol.

Deliver a runnable plan with a condition table, expected artifacts, validation
checks, and explicit adopt, reject, and inconclusive outcomes. Separate planning
from launching jobs. State any missing access or budget needed to proceed.
