# dbt-usaspending-analytics

A dbt + DuckDB analytics project that turns raw federal contract awards from [USAspending.gov](https://api.usaspending.gov) into a clean, tested
dimensional model.

![Lineage](dbt_usaspending/docs/lineage.png)

## What it does

- Ingests the top 500 federal contract awards for FY2024 from the USAspending.gov API into a local DuckDB file (`scripts/ingest_raw.py`).
- Transforms `raw_awards` through a three-layer dbt project (staging → intermediate → marts) into one fact table (`fct_awards`, incremental) and two
dimensions (`dim_agency`, `dim_recipient`, surrogate keys via `dbt_utils.generate_surrogate_key`).
- 25 tests run on every `dbt build` (24 generic + 1 singular), covering uniqueness, not-null, accepted values, and referential integrity between fact and
dimensions.

## Stack

- **dbt Core** 1.11+ with **dbt-duckdb** 1.10+
- **DuckDB** as the warehouse (single local file, zero-config)
- **dbt_utils** 1.3+ for surrogate keys
- **Python** 3.12 for the ingest script (`requests`, `pandas`, `duckdb`)
- **Source:** USAspending.gov API v2 (`/api/v2/search/spending_by_award/`), no auth required

## Run locally

First, configure dbt's profile. Either add this to `~/.dbt/profiles.yml`, or create `dbt_usaspending/profiles.yml` and set `DBT_PROFILES_DIR=.`:

```yaml
dbt_usaspending:
  target: dev
  outputs:
    dev:
      type: duckdb
      path: dev.duckdb
      threads: 4
```

Then:

```bash
git clone https://github.com/jcarlosrv/dbt-usaspending-analytics.git
cd dbt-usaspending-analytics

python -m venv .venv
.venv\Scripts\activate            # Windows
# source .venv/bin/activate       # macOS/Linux

pip install -r requirements.txt

python scripts/ingest_raw.py      # USAspending API → dev.duckdb

cd dbt_usaspending
dbt deps
dbt build
```

Expected: `PASS=25 WARN=0 ERROR=0 SKIP=0 NO-OP=0 TOTAL=25`.

![Build](dbt_usaspending/docs/build.png)

To explore the lineage and column-level docs interactively:

```bash
dbt docs generate
dbt docs serve
```

Or browse the [hosted docs site](https://jcarlosrv.github.io/dbt-usaspending-analytics/) (deployed from `target/` via GitHub Pages).

## Project layout

```
dbt-usaspending-analytics/
├── scripts/
│   └── ingest_raw.py                # USAspending API → DuckDB raw_awards
├── dbt_usaspending/
│   ├── models/
│   │   ├── staging/
│   │   │   ├── stg_awards.sql       # type casts, renames (view)
│   │   │   └── _sources.yml         # source declaration + freshness
│   │   ├── intermediate/
│   │   │   └── int_awards_enriched.sql  # adds fiscal_year via macro (view)
│   │   └── marts/
│   │       ├── dim_agency.sql       # one row per agency (table)
│   │       ├── dim_recipient.sql    # one row per recipient (table)
│   │       └── fct_awards.sql       # one row per award (incremental)
│   ├── seeds/
│   │   ├── award_type_codes.csv     # contract/grant type lookup
│   │   └── _seeds.yml               # seed schema + accepted_values tests
│   ├── macros/
│   │   └── fiscal_year.sql          # US fiscal calendar (Oct–Sep)
│   ├── tests/
│   │   └── assert_fct_awards_no_null_agency.sql  # singular test
│   ├── docs/                        # build + lineage screenshots
│   ├── dbt_project.yml
│   └── packages.yml                 # dbt_utils
└── requirements.txt
```

Materializations are configured in `dbt_project.yml`: staging + intermediate as views, marts as tables. `fct_awards` overrides with
`materialized='incremental'` and `unique_key='award_id'` — re-runs only insert rows whose `start_date` is newer than the current max.

## Known gotchas

- **`award_type_codes` seed is loaded but not joined into any model.** The USAspending ingest does not currently scrape every field needed to make a
meaningful join against the lookup — the seed is kept as scaffolding for a future ingest broadening. The `'CONTRACTS'::varchar as award_category` literal
in `stg_awards.sql` is a placeholder until that happens. See the description in `seeds/_seeds.yml` for details.
- **Ingest filter is contracts-only.** `scripts/ingest_raw.py` requests `award_type_codes: ["A", "B", "C", "D"]` from the API, so the seed's grant codes
(`02`–`05`) currently have no matching rows in `raw_awards`.
- **Incremental rebuilds need `--full-refresh` when upstream schemas change.** `fct_awards` won't pick up new columns added upstream without `dbt build
--full-refresh`.
- **DuckDB single-file warehouse.** `dev.duckdb` is rebuilt locally from the ingest + `dbt build` — never committed.

## License

MIT — see [LICENSE](LICENSE).