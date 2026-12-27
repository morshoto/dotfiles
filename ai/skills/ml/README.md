# Machine learning and data science

Use these skills independently with a local project, a competition, or a managed
training service. Each takes its data access, compute limits, and publication
permissions from the task and project. A request to evaluate a model does not
authorize a competition submission.

## Choose a skill

| Question | Skill | Expected result |
| --- | --- | --- |
| What does a row represent? | [data-exploration](data-exploration/SKILL.md) | Data profile, coverage gaps, and checks to run next |
| Could the model see the answer? | [data-leakage](data-leakage/SKILL.md) | Evidence for each suspect signal and a clean comparison |
| Will these scores transfer? | [validation-design](validation-design/SKILL.md) | Reproducible splits that reflect deployment |
| Which signals add value? | [feature-engineering](feature-engineering/SKILL.md) | Features available at prediction time and measured ablations |
| What would settle a hypothesis? | [experiment-design](experiment-design/SKILL.md) | Control, comparisons, decision rule, and budget |
| How do I run or resume a study? | [experiment-execute](experiment-execute/SKILL.md) | Reconciled runs, artifacts, and resource use |
| Is this result strong enough to adopt? | [experiment-review](experiment-review/SKILL.md) | Paired evidence, uncertainty, and recommendation |
| Can we improve one metric within a budget? | [hillclimb](hillclimb/SKILL.md) | Bounded search with a record of accepted and rejected changes |
| Where does the model fail? | [error-analysis](error-analysis/SKILL.md) | Error concentrations and falsifiable explanations |
| Do models complement each other? | [model-ensemble](model-ensemble/SKILL.md) | Aligned predictions and an independently evaluated combination |
| Can we serve this model faster? | [inference-optimization](inference-optimization/SKILL.md) | Repeatable measurements with a quality check |
| What should we learn from this study? | [experiment-postmortem](experiment-postmortem/SKILL.md) | Supported findings, remaining questions, and follow-up actions |

## Example

For a weekly demand forecast, start with `$validation-design` to simulate the
forecast horizon and reporting delays. Use `$experiment-design` to compare a
seasonal baseline with a lagged feature on the same dates. After the runs,
ask `$experiment-review` whether the improvement holds across stores and weeks.

For an adaptive search, try `$hillclimb Reduce validation MAE by 3% within six
local CPU trials. Keep the final month sealed. Stop after two consecutive
trials without an improvement.`

## Layout

Each `ml/<name>/SKILL.md` owns one skill. Keep `ml/` as a group without a
parent skill. A relative link at `ai/skills/<name>` exposes the same directory
to clients that scan one level. Use the short name in either layout.
