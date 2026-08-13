# Template Factory

**A meta-template: point Aqua at an existing capsule, and it produces a new
reusable app template from it.**

Three layers:

1. **Factory** (this capsule) — creates *templates* from reference capsules
2. **Template** (the factory's output) — a working, data-agnostic app plus
   generator docs, like the R Shiny Plotter Template
3. **App** (built later from a template) — a user's data + their requested views

## Quick start

**Always include this line in your prompt:**

```
Read the /code/AQUA.md file in the Template Factory for instructions.
```

Then provide the two required inputs:

```
Read the /code/AQUA.md file in the Template Factory for instructions.

Please create a new app template.

Reference capsule: [CAPSULE_ID of an existing app or analysis]
Template category: [one sentence — what kind of apps should this template generate?]

Notes (optional):
- [data formats or schemas the template must support]
- [core views/outputs every generated app should offer]
- [packages or framework constraints]
```

Aqua will duplicate the reference capsule, generalize its code into a
data-agnostic app, synthesize bundled example data, write the generator docs
(AQUA.md + helpers + README) from the skeletons in `/code/template_skeleton/`,
and iterate on reproducible runs until validation prints `BUILD SUCCESS`.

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
