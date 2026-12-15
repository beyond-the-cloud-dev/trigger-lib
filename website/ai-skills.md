---
description: Free skills that teach AI coding agents how to connect triggers, write handlers and test them without DML with Trigger Lib.
---

# AI Skills

Skills are short guides for AI coding agents, such as Claude Code, Cursor, Codex and GitHub Copilot. These skills tell your agent how to connect triggers, write handlers and test them without DML.

They are free and open source (MIT), like the library.

| Skill                      | What it helps with                                  |
| -------------------------- | --------------------------------------------------- |
| `trigger-lib-orchestrator` | Triggers, orchestrators, handler order and bypasses |
| `trigger-lib-handler`      | The logic that runs for each record                 |
| `trigger-lib-testing`      | Testing handlers without DML                        |

[See the files on GitHub](https://github.com/beyond-the-cloud-dev/trigger-lib/tree/main/skills)

## Install {#install}

Run this in the root folder of your Salesforce project. You need Node.js.

```bash
npx skills add beyond-the-cloud-dev/trigger-lib
```

The installer asks which agent you use and copies the files to the right folder.

You can also copy the folders from `skills` by hand: to `.claude/skills` for Claude Code, or to `.agents/skills` for Cursor, Codex and GitHub Copilot.

The skills do not install Trigger Lib itself. For that, see [Installation](/installation).

## Try it {#try-it}

Ask your agent for something like this:

> When an Opportunity is won, create a follow-up task for its owner. Add tests.

The agent picks the right skill on its own. You don't need to name it.

## Update {#update}

```bash
npx skills update
```

## Rules (optional) {#rules-optional}

A skill is loaded when the agent needs it. A rule is short and applies to every Apex file. If your agent forgets about Trigger Lib, copy the rule as well:

- Claude Code: [`.claude/rules/trigger-lib.md`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/.claude/rules/trigger-lib.md)
- Cursor: [`.cursor/rules/trigger-lib.mdc`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/.cursor/rules/trigger-lib.mdc)

## Something wrong or missing? {#something-wrong-or-missing}

Open an [issue](https://github.com/beyond-the-cloud-dev/trigger-lib/issues) or a pull request.

Need help with your project? [Talk to us](https://beyondthecloud.dev/contact?utm_source=trigger-lib&utm_medium=docs&utm_campaign=ai-skills).
