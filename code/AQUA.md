# AQUA.md — Template Factory

This capsule is a **template factory**: given a **reference capsule** (an
existing app or analysis), you produce a new **template capsule** — a
data-agnostic working app plus generator docs.

Three layers — always know which one you are on:

1. **Factory** (this capsule) → creates **templates** from reference capsules
2. **Template** (your output) → creates **apps** for a user + their data
3. **App** (built later, from the template — not your job here)

If the user is asking for an app for their own data, they are in the wrong
capsule: point them to an existing template, or build the template first.

The R Shiny app shipped in this capsule's `/code` (app.R, ui.R, server.R,
helpers/, example_data/, run, validate.R) is the **worked example** of what a
finished template's app layer looks like. Copy its patterns, not its plots.

## Inputs required before starting

- **Reference capsule id** — from the user. If missing, ask; never guess.
- **App category** — a plural noun phrase, no leading article (it is slotted
  into "a template for <category>" and "creating <category>"), e.g.
  "interactive QC dashboards for long-read sequencing runs". If missing,
  propose one from the reference and confirm.
- **owner_id** — from `metadata(action="get", capsule_id="<id>")` or session
  context. Never ask the user.

Everything else you decide yourself.

## Non-negotiable rules

- **Never modify this factory or the reference capsule.** Duplicate, rename
  the copy immediately.
- **The template must work with zero data attached.** Bundle tiny synthetic
  example data under `/code/example_data/`. **Never copy real data values
  from the reference capsule into `/code`** — synthesize lookalikes.
- **`/code/run` is a validation contract**, not an app launcher: it loads
  every package, loads example data, builds every core output, writes
  artifacts to `/results`, prints `BUILD SUCCESS`, and exits non-zero on any
  failure.
- **Platform rules** (also embedded verbatim in every template you generate):
  entry point location is fixed per framework (`/code/app.R` for Shiny);
  `/data` is read-only and mounts are referenced by folder name only; outputs
  go to `/results` only; packages change only via
  `capsule_environment(action="update")`, never by editing the Dockerfile or
  installing at runtime.
- **Fill skeletons, don't paraphrase them.** The fixed text in
  `/code/template_skeleton/` is fixed for a reason.

## Workflow — 7 steps, each with a gate. Do not skip gates.

A gate is a self-check. Failing it means you stay on that step: fix and
re-check before moving on. If a gate still fails after three honest attempts,
stop and tell the user what is blocking and what you tried — never proceed
past a failed gate, and never quietly weaken one to pass it. (Step 7's
build-test loop has its own, larger budget.)

**Revision requests:** when the user names an existing *template* capsule to
fix or extend, work in that capsule directly — inspect it in place of a
reference (step 1), skip step 2, do only the steps the change touches, and
always finish with step 7. This factory and the original reference stay
untouched either way.

### 1. Inspect the reference
Read the reference capsule's metadata, file listing, entry point, helper
code, and environment (Dockerfile / package list). Note its data assets:
formats, column schemas, mount names.
**Gate:** you can state in ≤5 bullets: what the app/analysis does, its
framework, its data shape(s), and the packages it actually uses.

### 2. Create the template capsule
Duplicate the **reference** capsule (this keeps its environment, which is the
hard part). If the id you were given resolves to this factory itself or to an
existing template, stop and ask for the real reference — do not duplicate it.
Rename immediately: `<Category> Template`. Detach any user-specific data
assets.
**Gate:** the new capsule exists and its file listing matches the
**reference's** (not this factory's — duplicating the wrong capsule is the
classic step-2 failure), it is renamed, and no private data is attached.

### 3. Generalize the app code
Refactor the code in the **new capsule** into template shape (the reference
stays untouched), following the worked example in this capsule:
- Discover input files from `/data` with `/code/example_data` as fallback.
- Pull every user-varying value (column names, thresholds, labels) into a
  central config or state object — no hard-coded columns in plot/logic code.
- Graceful empty states everywhere; missing columns must never crash the app.
- Split helpers: data loading/validation vs. plotting/analysis logic.
- Delete any data files the reference committed under `/code` — real data
  never ships in a template.
**Gate:** grep the new capsule's plot/logic code for the reference's data
paths and column names — zero hits; column names may appear only in the
central config's defaults and in `/code/example_data/`. The app's core
outputs build on example data alone; steps 5+7 prove this — don't claim it
by assertion.

### 4. Synthesize example data
≤50-row synthetic files in `/code/example_data/` matching the reference's
schemas (same column names and types, invented values), plus a short README
listing columns and suggested views.
**Gate:** every core view builds from the example files — the validation
script (step 5) must exercise all of them.

### 5. Write the validation `run`
Adapt `template_skeleton/run.skeleton` (and the `validate` pattern) to the
new app so it fulfills the `/code/run` contract in the rules above.
**Gate:** you can enumerate what the script proves; every core output is
covered.

### 6. Author the generator docs
Copy the doc skeletons from `/code/template_skeleton/` into the new
capsule's `/code`, dropping the `.skeleton` suffix — `AQUA.md`, `README.md`,
`aqua_helpers/01_setup.md`, `02_customize.md`, `03_build_test.md`,
`04_finalize.md`. Do **not** copy `run.skeleton` (you already adapted it in
step 5). The duplicate still carries the reference's own docs: the skeleton
copies overwrite `README.md` and `AQUA.md`, but delete any other doc that
describes the reference rather than this template — a leftover analysis note
will misdirect the next Aqua session. Update the new capsule's metadata
description to the template category (`metadata(action="update", ...)`).
Fill every `{{PLACEHOLDER}}` including the provenance line, delete every
`FACTORY` comment, keep the "Non-negotiable rules" block verbatim (filling
its placeholders).
**Gate:** searching the new capsule for `{{` or `FACTORY:` returns nothing,
and no remaining doc or metadata field describes the reference instead of
the template.

### 7. Build-test until clean, then accept
`run_capsule` → read the log (`list_computation_results` +
`download_and_read_a_file_from_computation(file_path="output")`) → diagnose →
fix → repeat. If the same error survives 3 consecutive runs, stop patching
and re-read the exact log line and the actual example data — the usual cause
is fixing an imagined error instead of the printed one. After 8 total failed
runs without clear progress, stop and report to the user: the failing step,
the exact error, what you tried, and your best next option. Never hand back
a red build silently.

Once green, work the acceptance checklist item by item; any unchecked item
sends you back to the step that owns it — the checklist is the gate, not a
summary.
**Gate:** log prints `BUILD SUCCESS`, artifacts exist in `/results`, every
checklist box is checked. Then hand back: the new capsule id + link, the
template category, and one line on what the validation run proves.

## Template acceptance checklist

- [ ] Reproducible run prints `BUILD SUCCESS`; plots/tables exist in `/results`
- [ ] App works with zero data attached (bundled examples only)
- [ ] No real or user-identifiable data anywhere under `/code`
- [ ] No `{{PLACEHOLDER}}` or `FACTORY:` text remains
- [ ] Template README has ≥2 copy-paste prompts that work against the bundled
      example data
- [ ] Template AQUA.md keeps the "Non-negotiable rules" block verbatim, has
      a working task router, and a filled provenance line
- [ ] Capsule name, metadata, and README all describe the same category

**Definition of done:** a fresh Aqua session, given only the template
README's example prompt and a data asset, could build a working app without
guessing anything.
