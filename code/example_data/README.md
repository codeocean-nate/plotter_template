# Bundled example data

Tiny synthetic files so the app and `/code/run` work with **no data attached**.
Attached `/data` assets take priority in the file picker.

| File | Rows | Columns | Suggested plots |
|------|------|---------|-----------------|
| `example_measurements.csv` | 30 | `sample_id`, `condition` (control/treated/knockout), `measurement_1`, `measurement_2`, `score` | Scatter of `measurement_1` vs `measurement_2` colored by `condition` or `score`; distribution of `score` by condition |

All values are synthetic. Never place real user data in this folder.
