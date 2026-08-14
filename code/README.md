# Template Factory

**A meta-template: point Aqua at an existing capsule, and it produces a new
reusable app template from it.**

Three layers:

1. **Factory** (this capsule) — creates *templates* from reference capsules
2. **Template** (the factory's output) — a working, data-agnostic app plus
   generator docs, like the R Shiny Plotter Template
3. **App** (built later from a template) — a user's data + their requested views

## What counts as a reference capsule

Any capsule you can open — your own analysis, a colleague's app, a published
capsule. Aqua duplicates it; the original is never modified. Good references:

- **run cleanly** — the duplicate inherits the reference's environment, so a
  broken environment makes a broken template
- use **one framework** (one Shiny app or one set of R scripts, not a grab-bag)
- read data from **attached data assets**, not files committed under `/code`

It does not need to be an app already — Aqua can wrap a plain analysis script.

## Quick start

Prompt Aqua like this — **the first line is mandatory** (without it Aqua won't
follow the factory workflow), and the reference capsule + category are the two
required inputs:

```
Read the /code/AQUA.md file in the Template Factory for instructions.

Please create a new app template.

Reference capsule: [CAPSULE_ID — copy it from the reference capsule's URL]
Template category: [what kind of apps should this template generate? one short phrase]

Notes (optional):
- [data formats or schemas the template must support]
- [core views/outputs every generated app should offer]
- [packages or framework constraints]
```

Filled example:

```
Read the /code/AQUA.md file in the Template Factory for instructions.

Please create a new app template.

Reference capsule: 4b8f0d2e-3c1a-4e9b-9d7f-2a6c5e8b1f03
Template category: interactive QC dashboards for flow cytometry CSV exports

Notes:
- one CSV per sample: FSC_A, SSC_A, plus marker channel columns
- core views: scatter with axis pickers, per-channel histograms, sample summary table
- stay in R Shiny
```

To revise an existing template instead of creating a new one, keep the magic
line and write: `In template capsule [ID], please change ...`

## What you get back

A new template capsule that:

- runs with **zero data attached** (bundled synthetic examples)
- has a validated headless `run` (the `BUILD SUCCESS` contract)
- carries its own `AQUA.md` generator docs, so anyone can then prompt Aqua
  with a data asset id and get a working app from it

## What's inside this capsule

```
/code/
├── AQUA.md              # Factory instructions (for Aqua) — the workflow + gates
├── template_skeleton/   # Files copied into every generated template
│   ├── AQUA.md.skeleton         # generator hub w/ platform invariants
│   ├── README.md.skeleton       # human quick start + example prompts
│   ├── run.skeleton             # headless validation contract
│   └── aqua_helpers/            # setup / customize / build-test / finalize
├── app.R, ui.R, server.R, helpers/, example_data/, run, validate.R
│                        # Worked example: the R Shiny plotter app, kept
│                        # runnable so this capsule demonstrates the pattern
└── README.md            # This file
```

## Support

Nathaniel Bourgeois — nathaniel.bourgeois@abbvie.com
