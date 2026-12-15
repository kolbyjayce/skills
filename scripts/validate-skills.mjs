#!/usr/bin/env node
/**
 * Zero-dependency validator for Agent Skills repositories.
 *
 * Checks every skills/<domain>/<skill-name>/SKILL.md for:
 *  1. Valid YAML frontmatter block with required `name` and `description`
 *  2. `name` matches folder name and is valid lowercase kebab-case (<= 64 chars)
 *  3. `description` is non-empty (<= 1024 chars) and free of unquoted `: ` traps
 *  4. Global uniqueness of skill names across all domain buckets
 *  5. Companion `agents/openai.yaml` with `display_name` and `short_description`
 *  6. Invocation parity: `disable-model-invocation: true` <-> `allow_implicit_invocation: false`
 */

import { existsSync, readFileSync, readdirSync } from "node:fs";
import { basename, dirname, join, relative } from "node:path";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("..", import.meta.url));
const skillsRoot = join(root, "skills");

function* findSkillFiles(dir) {
  if (!existsSync(dir)) return;
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    if (entry.name === "node_modules" || entry.name.startsWith(".")) continue;
    const full = join(dir, entry.name);
    if (entry.isDirectory()) {
      yield* findSkillFiles(full);
    } else if (entry.name === "SKILL.md") {
      yield full;
    }
  }
}

function unquote(raw) {
  const s = raw.trim();
  if (
    (s.startsWith('"') && s.endsWith('"') && s.length >= 2) ||
    (s.startsWith("'") && s.endsWith("'") && s.length >= 2)
  ) {
    return { value: s.slice(1, -1), quoted: true };
  }
  return { value: s, quoted: false };
}

function parseTopLevelFields(yamlText) {
  const fields = {};
  const warnings = [];
  const lines = yamlText.split(/\r?\n/);

  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    if (!line.trim() || line.trim().startsWith("#")) continue;
    // Skip nested keys (indented)
    if (/^\s+/.test(line)) continue;

    const match = line.match(/^([A-Za-z0-9_-]+):(.*)$/);
    if (!match) {
      warnings.push(`line ${i + 1}: cannot parse top-level YAML line "${line}"`);
      continue;
    }
    const [, key, rest] = match;
    const trimmed = rest.trim();
    if (trimmed === "" || trimmed === "|" || trimmed === ">") {
      fields[key] = { value: "", quoted: false, raw: trimmed };
      continue;
    }

    const parsed = unquote(trimmed);
    // Catch unquoted values containing ": " which break strict YAML parsers used by `npx skills`
    if (!parsed.quoted && /:\s/.test(parsed.value)) {
      warnings.push(
        `key \`${key}\` contains an unquoted ": " — wrap the value in double quotes`,
      );
    }
    fields[key] = { ...parsed, raw: trimmed };
  }

  return { fields, warnings };
}

const failures = [];
const seenNames = new Map();
let skillCount = 0;

for (const skillFile of findSkillFiles(skillsRoot)) {
  skillCount++;
  const rel = relative(root, skillFile);
  const skillDir = dirname(skillFile);
  const folderName = basename(skillDir);
  const content = readFileSync(skillFile, "utf8");

  const fmMatch = content.match(/^---\r?\n([\s\S]*?)\r?\n---/);
  if (!fmMatch) {
    failures.push(`${rel}: missing YAML frontmatter block`);
    continue;
  }

  const { fields, warnings } = parseTopLevelFields(fmMatch[1]);
  for (const w of warnings) {
    failures.push(`${rel}: ${w}`);
  }

  const name = fields.name?.value?.trim() ?? "";
  const description = fields.description?.value?.trim() ?? "";

  if (!name) {
    failures.push(`${rel}: missing \`name\``);
  } else {
    if (!/^[a-z0-9][a-z0-9-]{0,63}$/.test(name)) {
      failures.push(
        `${rel}: \`name\` ("${name}") must be lowercase kebab-case (1-64 chars)`,
      );
    }
    if (name !== folderName) {
      failures.push(
        `${rel}: \`name\` ("${name}") does not match folder name ("${folderName}")`,
      );
    }
    if (seenNames.has(name)) {
      failures.push(
        `${rel}: duplicate skill name "${name}" (also defined at ${seenNames.get(name)})`,
      );
    } else {
      seenNames.set(name, rel);
    }
  }

  if (!description) {
    failures.push(`${rel}: missing \`description\``);
  } else if (description.length > 1024) {
    failures.push(
      `${rel}: \`description\` exceeds 1024 chars (${description.length})`,
    );
  }

  const disableModel = fields["disable-model-invocation"]?.value === "true";

  // Check companion agents/openai.yaml
  const openaiPath = join(skillDir, "agents", "openai.yaml");
  const openaiRel = relative(root, openaiPath);
  if (!existsSync(openaiPath)) {
    failures.push(`${rel}: missing companion metadata file ${openaiRel}`);
    continue;
  }

  const openaiYaml = readFileSync(openaiPath, "utf8");
  if (!/^\s*display_name:\s*.+/m.test(openaiYaml)) {
    failures.push(`${openaiRel}: missing \`interface.display_name\``);
  }
  if (!/^\s*short_description:\s*.+/m.test(openaiYaml)) {
    failures.push(`${openaiRel}: missing \`interface.short_description\``);
  }

  const disallowImplicit =
    /^\s*allow_implicit_invocation:\s*false\b/m.test(openaiYaml);

  if (disableModel !== disallowImplicit) {
    failures.push(
      `${rel}: invocation mismatch — SKILL.md disable-model-invocation=${disableModel} vs ${openaiRel} allow_implicit_invocation=${!disallowImplicit}`,
    );
  }
}

if (skillCount === 0) {
  failures.push("No SKILL.md files found under skills/");
}

if (failures.length > 0) {
  console.error("Skill validation failed:\n");
  for (const f of failures) console.error(`  - ${f}`);
  process.exit(1);
}

console.log(`Validated ${skillCount} skill(s): all checks passed.`);
