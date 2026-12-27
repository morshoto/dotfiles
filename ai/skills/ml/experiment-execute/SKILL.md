---
name: experiment-execute
description: Run, monitor, recover, or resume an approved ML experiment matrix and reconcile outputs, failures, and compute usage.
---

# Execute and reconcile a study

Read the project runbook and the approved design. Map condition IDs to commands,
inputs, expected outputs, execution environment and resource limits. Preserve
any local-only, privacy, hardware, reserve and concurrency constraints. Use
the project's existing scheduler and artifact conventions.

## Reconcile before launching

Check live jobs, reservations, logs, and prior artifacts for each condition.
Match the data, code, split, seed and configuration before reusing a result.
If a launch timed out, look up the remote job by its stable identity before
retrying. Keep uncertain reservations until ownership and terminal state are
known. Leave other workers' jobs and files alone.

## Run within the allocation

1. Preflight paths, versions, available capacity and output locations. Use a
   small smoke test where useful and mark it separately from a complete run.
2. Record the condition and attempt, command, start time, revision and job ID.
   Monitor progress and resource use. Before the next launch, account for
   running work, retry costs and required reserves.
3. For transient failures, retry within the agreed limit after confirming the
   previous attempt ended. Keep prior evidence. If the fix changes the
   protocol, isolate it as a new condition and flag the comparability change.
4. Complete the fixed matrix within authorization regardless of interim
   scores. On a hard limit, preserve checkpoints and list remaining work.
   Release only reservations owned by this run when safe.

## Verify delivery

Check completion status, artifact readability, row identity and coverage,
finite values, and score reproducibility. Report each condition as verified,
failed, incomplete, or blocked with evidence and the next safe action.
Record measured compute, elapsed time and peak memory where available,
distinguishing estimates and unknowns from zero. Keep private artifacts in
approved storage. Submissions, publication and additional paid resources
require their own authorization.
