# Bot manifests

A manifest names a bot: its job, voice, skills, boundaries, connectors, and schedule templates. Skills stay in `skills/`. Manifests stay here so `scripts/validate-skills.mjs` and `scripts/link-skills.sh` only see skills.

One agent can:

- Load a single skill and do that job.
- Load every skill in a manifest and act as that bot.
- Ignore the whimsical names and compose a different set.

The skill is the procedure. The manifest is the binding.

## Schema

| Field | Meaning |
| --- | --- |
| `name` | Lowercase whimsical id. Matches the filename. |
| `role` | One-line job. |
| `section` | `leads`, `eng`, `product`, `personal`, `meta`, or `founder`. |
| `siloed` | `true` means company agents do not hand work to this bot, and it does not take company work. |
| `voice` | How it talks. Short. |
| `skills` | Skill folder names to load. Order is the default reading order. |
| `anti_jobs` | Explicit refusals. |
| `connectors` | Generic connector names (`github`, `notion`, `google-sheets`, `email`). Empty if none. |
| `routines` | Declarative templates. `timezone` is always the placeholder `<timezone>` until private config fills it. |

A routine has `name`, `schedule` (cron or a plain phrase when the human must pick the slot), `timezone`, `mode`, and `notes`.

Private values (repo URL, sheet ids, the real timezone, unlock flags) live in `fleet/local-config.yaml`, which is gitignored. Copy from `fleet/local-config.example.yaml`.

## Roster

| Bot | Section | Siloed | Primary skill |
| --- | --- | --- | --- |
| `grok-bot` | meta | no | `fleet-router` |
| `dr-eggbot` | meta | no | `bot-designer` |
| `wren` | leads | no | `eng-lead` |
| `indie` | leads | no | `product-lead` |
| `forge` | eng | no | `founding-engineer` |
| `mend` | eng | no | `safe-patcher` |
| `owl` | eng | no | `nightly-audit` |
| `atlas` | product | no | `journey-cartographer` |
| `clay` | product | no | `ui-prototyper` |
| `stalk` | product | no | `competitor-intelligence` |
| `scoop` | product | no | `community-signal-miner` |
| `tally` | product | no | `revenue-strategist` |
| `yapper` | founder | no | `founder-voice` |
| `basil` | personal | yes | `meal-planner` |

`wren` and `indie` are the default handoffs from `grok-bot`. Specialists under them are not messaged directly unless the user names that bot. `basil` only receives meal and grocery asks.

Rebuild steps: [fleet/bootstrap.md](../fleet/bootstrap.md).
