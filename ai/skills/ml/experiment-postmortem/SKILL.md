---
name: experiment-postmortem
description: Reconstruct an ML study after a failure, surprise, or completed campaign and extract lessons for future experiments.
---

# Learn from an experiment

Start with the original question, expected outcome and decision rule. Use the
plan, revision history, run metadata and observed artifacts to reconstruct
what was known at each decision. Distinguish hindsight from evidence that
was available then.

1. Build a short timeline of consequential choices and deviations. Account
   for abandoned trials, retries, missing results, compute spent and changes
   in data, metrics or execution environment.
2. Separate scientific findings from operational incidents. A failed run
   may reveal a resource limit while leaving its model hypothesis unanswered.
   Identify which conclusions survive each deviation.
3. Compare the leading explanation with alternatives such as selection noise,
   pipeline changes, distribution shift, or a broken control. Cite supporting
   and contradictory evidence. Name a cheap replay or falsification check
   when the cause remains uncertain.
4. Identify what to reuse, retire, and investigate. For each recommendation,
   state which future decision it changes and how to tell if it helped.
   Prefer a targeted preflight check when the same mistake can recur.

Deliver a concise retrospective with evidence locations, reusable findings
and open questions. Scrub sensitive examples and credentials. Keep proposed
changes to workflows, issue trackers and shared guidance separate from the
retrospective unless implementation was requested.
