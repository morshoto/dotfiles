# Shared skills

Place skills shared by Codex, Claude Code, and Antigravity (`agy`) here. Home
Manager symlinks this directory to `~/.codex/skills`, `~/.claude/skills`, and
`~/.gemini/config/skills` using out-of-store links, so edits in this repo apply
directly.

## Machine learning and data science

[Browse the ML skills](ml/README.md) for validation, experiment design,
model optimization, and analysis across platforms. Try
`$hillclimb` for bounded optimization or `$experiment-review` to evaluate
existing results. Edit the files under `ml/`. The short names in this
directory are relative symlinks for clients that scan only one level.

## Shared workflow skills

In Codex, type `$` followed by the skill name. For example, try
`$sharpen Reduce inference latency without changing accuracy`.

| Skill | When to use it |
| --- | --- |
| [sharpen](sharpen/SKILL.md) | Rewrite a prompt before running it. |
| [grilling](grilling/SKILL.md) | Stress-test a plan through a guided interview. |
| [define-goal](define-goal/SKILL.md) | Specify a measurable outcome, evidence, and stopping conditions. |
| [research](research/SKILL.md) | Investigate a question using primary sources and cite the findings. |
| [why](why/SKILL.md) | Trace a decision through commits and PR discussions. |
| [blast-radius](blast-radius/SKILL.md) | Test how a change affects downstream consumers. |
| [systematic-debugging](systematic-debugging/SKILL.md) | Reproduce a failure, isolate its cause, and verify the fix. |
| [benchmark-checklist](benchmark-checklist/SKILL.md) | Check that a benchmark measured the intended work under comparable conditions. |
| [handoff](handoff/SKILL.md) | Prepare a private context file for another session. |
| [retro](retro/SKILL.md) | Identify changes to tooling and instructions after a session. |
| [writing-for-agents](writing-for-agents/SKILL.md) | Write agent guidance. Also used by `retro`. |

## Upstream revisions

These are local copies. The links pin the original revisions so future updates
can be compared with the adaptations here. Keep the license files with the skills.

| Source | Imported skills | License |
| --- | --- | --- |
| [Lauren Tan · pstack](https://github.com/cursor/plugins/tree/3f7f415a493a0d5d42c8a178469f0146e8e7f6a1/pstack/skills) | `sharpen`, `why`, `blast-radius`, `benchmark-checklist` | [MIT](licenses/pstack.txt) |
| [Matt Pocock · skills](https://github.com/mattpocock/skills/tree/688f28b1fffc493a91d0d92f4a41ec1a8a853194/skills) | `grilling`, `handoff`, `writing-for-agents` from productivity and `retro`, `research` from engineering | [MIT](licenses/mattpocock-skills.txt) |
| [Jesse Vincent · Superpowers](https://github.com/obra/superpowers/tree/522986dabe61efd8bee711a6ffe30df679cf6195/skills/systematic-debugging) | `systematic-debugging` | [MIT](licenses/superpowers.txt) |
| [OpenAI · skills](https://github.com/openai/skills/tree/49f948faa9258a0c61caceaf225e179651397431/skills/.curated/define-goal) | `define-goal` | [Apache 2.0](define-goal/LICENSE.txt) |

Local changes keep the frontmatter portable and retain Codex's explicit
invocation settings for `handoff` and `retro`. Other hosts may select skills
automatically. Research and review can run without delegation. Debugging
includes the test and verification steps inline. Benchmarks respect the
experiment budget. Goal drafting works without goal tools.
