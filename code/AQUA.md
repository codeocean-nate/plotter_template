# AQUA.md — Template Factory

This capsule is a **template factory**. It does not build end-user apps.
Given a **reference capsule** (an existing app or analysis), you produce a new
**template capsule**: a data-agnostic working app plus generator docs, so that
a *future* Aqua session can build user-specific apps from it.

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
- **App category** — one sentence, e.g. "interactive QC dashboard for
  long-read sequencing runs". If missing, propose one from the reference and
  confirm.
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
  failure. A template whose `run` passes on bundled data reliably produces
  working apps; one that doesn't will fail unpredictably later.
- **Platform rules** (also embedded verbatim in every template you generate):
  entry point location is fixed per framework (`/code/app.R` for Shiny);
  `/data` is read-only and mounts are referenced by folder name only; outputs
  go to `/results` only; packages change only via
  `capsule_environment(action="update")`, never by editing the Dockerfile or
  installing at runtime.
- **Fill skeletons, don't paraphrase them.** The fixed text in
  `/code/template_skeleton/` is fixed for a reason.

## Workflow — 7 steps, each with a gate. Do not skip gates.

### 1. Inspect the reference
Read the reference capsule's metadata, file listing, entry point, helper
code, and environment (Dockerfile / package list). Note its data assets:
formats, column schemas, mount names.
**Gate:** you can state in ≤5 bullets: what the app/analysis does, its
framework, its data shape(s), and the packages it actually uses.

### 2. Create the template capsule
Duplicate the **reference** capsule (this keeps its environment, which is the
hard part). Rename immediately: `<Category> Template`. Detach any
user-specific data assets.
**Gate:** new capsule exists, renamed, no private data attached.

### 3. Generalize the app code
Refactor the reference's code into template shape, following the worked
example in this capsule:
- Discover input files from `/data` with `/code/example_data` as fallback.
- Pull every user-varying value (column names, thresholds, labels) into a
  central config or state object — no hard-coded columns in plot/logic code.
- Graceful empty states everywhere; missing columns must never crash the app.
- Split helpers: data loading/validation vs. plotting/analysis logic.
- Delete any data files the reference committed under `/code` — real data
  never ships in a template.
**Gate:** no hard-coded reference data paths or columns remain; the app's
core outputs build on example data alone. Steps 5+7 are how you prove this —
don't claim it by assertion.

### 4. Synthesize example data
≤50-row synthetic files in `/code/example_data/` matching the reference's
schemas (same column names and types, invented values), plus a short README
listing columns and suggested views.
**Gate:** every core view builds from the example files — the validation
script (step 5) must exercise all of them.

### 5. Write the validation `run`
Adapt `template_skeleton/run.skeleton` (and `validate` pattern) to the new
app: package load → example-data load → build every core output → artifacts
to `/results` → `BUILD SUCCESS`.
**Gate:** you can enumerate what the script proves; every core output is
covered.

### 6. Author the generator docs
Copy the doc skeletons from `/code/template_skeleton/` into the new
capsule's `/code`, dropping the `.skeleton` suffix — `AQUA.md`, `README.md`,
`aqua_helpers/01_setup.md`, `02_customize.md`, `03_build_test.md`,
`04_finalize.md`. Do **not** copy `run.skeleton` (you already adapted it in
step 5). Fill every `{{PLACEHOLDER}}` including the provenance line, delete
every `FACTORY` comment, keep the "Non-negotiable rules" block verbatim.
**Gate:** searching the new capsule for `{{` or `FACTORY:` returns nothing.

### 7. Build-test until clean, then accept
`run_capsule` → read the log (`list_computation_results` +
`download_and_read_a_file_from_computation(file_path="output")`) → diagnose →
fix → repeat until `BUILD SUCCESS` with artifacts in `/results`. Then run the
acceptance checklist and hand back the capsule link.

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
