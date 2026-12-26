# Skill mechanics

The skill-specific branch of [`writing-for-agents`](SKILL.md): what changes when the document is a skill (frontmatter, the invocation choice, and router skills). Everything else about writing it is the universal reference in `SKILL.md`.

## Invocation

Use a precise description for discovery. Check the target agent's metadata rules before changing invocation. For shared skills, keep the frontmatter portable. Claude Code's `disable-model-invocation` field is specific to that host. Codex stores its own invocation policy in `agents/openai.yaml`. Preserve existing policy unless a change is requested.

If a skill depends on another document, link to it with a path relative to the skill. This also works when the agent has no dedicated skill invocation tool.

## Splitting by invocation

The invocation cut of splitting (the sequence cut lives in `SKILL.md`): split off a model-invoked skill when you have a distinct leading word that should trigger it on its own (a trigger word you actually use in your prompts), or another skill must reach it. You pay context load for the new always-loaded description, so that independent reach has to be worth it.

## Router skills

When user-invoked skills multiply past what you can remember, that piled-up cognitive load is cured by a **router skill**: one user-invoked skill that names the others and when to reach for each, so the human has one skill to remember instead of many. Check the host's invocation rules before chaining skills.
