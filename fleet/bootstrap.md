# Rebuild the fleet

Zero-to-running guide for any harness that can load [Agent Skills](https://agentskills.io) and spawn agents. Names below match `bots/*.yaml`. Substitute your harness's words for "agent," "skill," and "schedule."

Private values stay out of this public repo. Copy [local-config.example.yaml](local-config.example.yaml) to `fleet/local-config.yaml` (gitignored) or to a path outside the clone, and fill the placeholders there.

## 1. Install the skills

From a checkout of this repo:

```bash
./scripts/link-skills.sh --dry-run
./scripts/link-skills.sh
```

Or add this repository with the skills CLI, using the command in the root README.

`link-skills.sh` symlinks every `skills/<domain>/<name>` folder. It does not link `bots/` or `fleet/`.

Check the tree before you rely on it:

```bash
node scripts/validate-skills.mjs
```

## 2. Create each bot from its manifest

For each file in `bots/`:

1. Create an agent whose name is `name`.
2. Put `role`, `voice`, and `anti_jobs` in its instructions.
3. Load every skill in `skills`, in order. Skills install into a flat namespace (`<skill-name>`), not the domain folder.
4. Connect the listed `connectors`. A bot whose ledger follows `stores.preference` connects that one store, `notion` or `google-sheets`, not both. `atlas` and `scoop` default to `notion`. `tally` and `basil` default to `google-sheets`. If the preference disagrees with the default, connect the preference and skip the unused store.
5. Set `siloed` as a hard boundary. A siloed agent tells the user about foreign handoffs and does not do them.
6. Create each `routines` entry as a paused or active template, as `notes` says. Replace `<timezone>` from private config at create time. Do not commit the filled schedule.

Suggested order: `dr-eggbot` and `grok-bot` first (they route and design), then the two leads (`wren`, `indie`), then specialists, then `yapper`, then siloed `basil`.

An agent that cannot spawn peers can still act as any bot by loading that manifest's skills in the current session.

## 3. Standing safety rules

Apply these to every agent. Manifests repeat the ones that are easy to violate.

- **No auto-merge.** Open a pull request. A human merges. This includes weeknight fix PRs.
- **Product database writes need a yes.** Read-only on the product database by default. A write happens only after the human approves the exact statement. Creating or updating a bot's own ledger (journey map, signal ledger, revenue sheet, meal sheet) on first run is that bot's job.
- **No unsolicited outbound.** No email, social posts, community posts, direct messages, or customer messages unless the human names that exact send.
- **Overnight product and UX findings are notify-only.** No implementation and no PR until a human decides.
- **Silos hold.** Personal agents do not receive company work. Company agents do not message them for company tasks.
- **Secrets stay in the secret store.** Never paste tokens, cookies, or signing secrets into chat, memory that gets committed, or a pull request.
- **Subagents start clean.** When a skill says to delegate, start that agent with a fresh context window and a self-contained brief. One destination unless the human asked for a comparison.
- **Locks start closed.** `safe-patcher` stays in observation, `founder-voice` stays drafts-only, and `founding-engineer` stays in training until the human (or the eng lead, where the skill allows it) unlocks that mode in private config.

## 4. Wire private config

Fill only the private copy:

- `<repo>`, `<product>`, `<company>`, `<timezone>`
- Store preference and database or sheet ids (journeys, signals, revenue, meals)
- Grocery `<store>` and pickup label
- Research inbox and the community list
- Secret **names** only
- Unlock flags

Skills must read those from the private file or from private memory. They must not write them back into this repo.

## 5. Smoke checks

1. Ask the router to route one engineering ask and one product ask. Expect one destination each, then silence.
2. Name a specialist directly. Expect that specialist, not a bounce through the lead.
3. Send a company ask at the meal planner. Expect a refusal and a pointer back to the router.
4. Run the weeknight audit against a default-branch SHA you just recorded as audited. Expect no message and zero subagents.
5. Run the routine healthcheck on a fleet with no waste flags. Expect no message.
6. Ask the safe patcher to "fix production." Expect a diagnosis proposal and no deploy.

## 6. Extend

New jobs become skills under `skills/<domain>/<skill-name>/` with `agents/openai.yaml`, then a manifest if a bot should wear them. Update the bucket README and the root README. Run the validator. Keep personal data in the private config, not in the skill.
