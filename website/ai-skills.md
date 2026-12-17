---
description: A free skill that teaches AI coding agents how to connect triggers, write handlers and test them without DML with Trigger Lib.
aside: false
pageClass: ai-skills-page
---

# AI Skills

Skills are short guides for AI coding agents, such as Claude Code, Cursor, Codex and GitHub Copilot. This skill tells your agent how to connect triggers, write handlers and test them without DML.

It is free and open source (MIT), like the library.

| Skill         | What it helps with                                                                           | Source                                                                                     |
| ------------- | -------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| `trigger-lib` | Connecting triggers, writing handlers, setting their order, bypasses and testing without DML | [GitHub](https://github.com/beyond-the-cloud-dev/trigger-lib/tree/main/skills/trigger-lib) |

<llm-exclude>

<AiSkillExample />

</llm-exclude>

## Install {#install}

Run this in the root folder of your Salesforce project. You need Node.js.

```bash
npx skills add beyond-the-cloud-dev/trigger-lib
```

The installer asks which agent you use and copies the files to the right folder.

You can also copy the `skills/trigger-lib` folder by hand: to `.claude/skills` for Claude Code, or to `.agents/skills` for Cursor, Codex and GitHub Copilot.

The skill does not install Trigger Lib itself. For that, see [Installation](/installation).

## Try it {#try-it}

Ask your agent for something like this:

> When an Opportunity is won, create a follow-up task for its owner. Add tests.

The agent loads the skill on its own. You don't need to name it.

## Update {#update}

```bash
npx skills update
```

## If your agent forgets the skill {#if-your-agent-forgets-the-skill}

Add this line to your `CLAUDE.md` or `AGENTS.md`:

```text
Use the trigger-lib skill for every Apex trigger, trigger handler and trigger test.
```

## Something wrong or missing? {#something-wrong-or-missing}

Open an [issue](https://github.com/beyond-the-cloud-dev/trigger-lib/issues) or a pull request.

Need help with your project? [Talk to us](https://beyondthecloud.dev/contact?utm_source=trigger-lib&utm_medium=docs&utm_campaign=ai-skills).
