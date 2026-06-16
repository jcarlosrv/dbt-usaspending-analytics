# dbt_usaspending

dbt project root. See the [top-level README](../README.md) for setup, architecture, and the lineage diagram.

Quick commands (from this directory):

```bash
dbt deps      # install dbt_utils
dbt build     # seeds + models + tests
dbt docs generate && dbt docs serve   # interactive lineage + column docs

Profile: dbt_usaspending (DuckDB, see profiles.yml).
