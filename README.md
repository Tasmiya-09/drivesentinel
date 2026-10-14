# DriveSentinel

DriveSentinel is a data platform built on one quarter of Backblaze's real hard drive telemetry. It answers two concrete business questions that a storage company actually has to answer:

1. **Which drive models are unreliable enough to stop buying?**
2. **Which drives, right now, are showing early warning signs and should be scheduled for replacement before they fail unexpectedly?**

It is built, end to end, on public data: ingestion, a cloud data warehouse, tested transformations, continuous integration, a BI dashboard, and a small full-stack app - with every headline number checked against an independent source before being trusted.

## The real-world problem

Companies like Backblaze run hundreds of thousands of hard drives to store customer data. A handful die every day. Each unplanned failure costs technician time, triggers a data rebuild, and introduces risk while that rebuild is in progress. Two recurring operational decisions follow from this:

- **Procurement:** which drive models fail often enough that buying more of them is a bad idea?
- **Maintenance:** which drives already installed are showing signs of imminent failure, so they can be swapped on a planned schedule instead of failing without warning?

DriveSentinel is built to support both.

## The dataset

Backblaze publishes a daily snapshot of every drive in its fleet, for free, as part of its hard drive reliability stats program. One row in the raw data is one drive, on one day. Each row carries the drive's identity (serial number, model, capacity), a `failure` flag (0 normally, 1 on the day the drive dies - its last recorded row), and a set of SMART self-diagnostic counters the drive reports about its own health.

This project uses Q2 2026 (April through June): 91 daily files, 11.7 GB unzipped, roughly 354,415 distinct drives, 1,498 failures across the quarter, about 31.5 million drive-days of data, and a Backblaze-published annualized failure rate (AFR) of 1.73% for the quarter.

Two ideas matter for understanding the numbers below:

- **Drive-days, not drive count.** A drive active all 91 days contributes 91 rows. Counting drive-days instead of drives is what makes the AFR formula fair when drives are added and removed mid-quarter.
- **AFR is computed as** `failures / (drive-days / 365) * 100`. In plain terms: if this failure rate held for a full year, roughly this percentage of the fleet would die annually.
- **SMART warning flags are checked one day in the past**, not on the day of failure itself. On the day a drive dies, its SMART counters already show the damage that caused the death - checking same-day would make the warning signs look artificially predictive. Checking yesterday's values against today's failure is what makes the "flagged vs. clean" comparison a genuine early-warning signal rather than hindsight.

## Architecture

```
Backblaze CSVs (91 daily files, 11.7 GB unzipped)
      |
      | Python + DuckDB, run locally
      | - merges all 91 files via DuckDB's glob read (FROM 'data/raw/*.csv')
      | - trims ~197 raw columns down to the ~11 actually needed
      | - writes one compact Parquet file
      v
drive_stats_q2_2026.parquet  (local, never committed - .gitignore'd)
      |
      | bq load --source_format=PARQUET
      | (loaded directly into BigQuery from the local file - no
      |  Cloud Storage bucket, since bucket creation requires a
      |  billing account and this project runs in BigQuery's free
      |  sandbox mode)
      v
BigQuery table: drivesentinel.drive_stats_q2_2026  (~32M rows)
      |
      | dbt (dbt-bigquery), authenticated via gcloud application-default
      | credentials locally, via a dedicated service account in CI
      v
  stg_drive_stats (staging view)
      |
      +--> model_reliability   (AFR per drive model)
      +--> fleet_daily         (active drives + failures per day)
      +--> smart_lift          (AFR: flagged-yesterday vs. clean)
      +--> drive_risk          (active flagged drives, ranked)
      |
      | dbt tests: not_null x3, accepted_values on `failure`,
      | a unique_combination_of_columns test on (serial_number, date)
      | to guarantee the grain, and a custom reconciliation test that
      | fails if fleet AFR drifts more than 0.3 points from Backblaze's
      | published 1.73%
      v
GitHub Actions (.github/workflows/dbt-ci.yml)
      | runs `dbt build` (every model + every test) on every push to main
      |
      +---------------------------+---------------------------+
      |                           |                           |
Power BI Desktop          Node/TypeScript API          (Docker container,
(reads the 4 mart          (/api/drive-risk,            deployment-ready
 tables, manager-          queries drive_risk            for Cloud Run -
 facing dashboard)          directly from BigQuery)       see api/DEPLOYMENT.md)
                                   |
                            React/TypeScript app
                            (technician's filterable
                             replacement queue)
```

## Results

The single most important number in this project is the reconciliation check: does an independently rebuilt pipeline, written from scratch against Backblaze's raw files, land close to Backblaze's own published figure for the same quarter? If the numbers below didn't roughly agree, it would mean something in the pipeline was wrong - a bad join, a miscounted grain, a dropped filter - long before any dashboard or app layer could be trusted.

| Metric | Computed here | Backblaze published |
|---|---|---|
| Fleet AFR, Q2 2026 | **1.74%** (1.7378%, computed independently in DuckDB, verified again in BigQuery, and enforced on every CI run by the dbt reconciliation test) | 1.73% |

Beyond that baseline check, three findings come directly out of the data:

- **Worst reliable model:** `HGST HUH721212ALN604` - 7.63% AFR against an 861,297 drive-day sample (180 failures), roughly 4.4x the fleet average. This model is singled out specifically because its sample size is large enough that the result isn't a small-sample fluke - several other models showed higher raw AFR numbers (up to 9.75%) but on sample sizes small enough (under 90,000 drive-days) that a single additional failure would swing the percentage by nearly half a point, making them unreliable signals on their own.
- **SMART warning lift:** drives flagged by any of 5 SMART counters (5, 187, 188, 197, 198) on the day *before* failure die at **48x** the rate of drives with no flag the day before (16.44% AFR for flagged drive-days vs. 0.34% for clean ones, across 2.68M flagged and 28.7M clean drive-days respectively). Despite flagged drive-days being under 9% of the total, they account for roughly 82% of all failures.
- **Drive risk queue:** of all drives still active on the last day of the quarter, several thousand carry at least one active warning flag; the API and React app expose this list live, ranked by how many of the 5 flags are currently triggered, so a technician can work from the most urgent cases down.

## What's in this repo

| Path | What it is |
|---|---|
| `merge_data.py` | DuckDB script: reads all 91 raw CSVs via a glob pattern, trims to the ~11 columns actually used, writes `drive_stats_q2_2026.parquet` |
| `model_afr.py`, `smart_lift.py`, `drive_risk.py` | The original local DuckDB analyses, run before any cloud step existed, saved as CSVs for later comparison against the dbt/BigQuery versions |
| `drivesentinel_dbt/` | The dbt project. `models/staging/stg_drive_stats.sql` is the single entry point to the raw BigQuery table; `models/marts/` holds the four business-logic models; `models/staging/schema.yml` and `tests/fleet_afr_reconciliation.sql` hold the 6 dbt tests |
| `.github/workflows/dbt-ci.yml` | CI workflow: installs dbt, runs `dbt deps`, writes a service-account-based `profiles.yml` on the fly from a GitHub secret, then runs `dbt build` |
| `DriveSentinel_Dashboard.pbix` | Power BI report built from the 4 mart tables (exported as CSV, since the BigQuery connector's interactive and service-account auth flows both failed in this environment) - AFR by model, failures over time, flagged-vs-clean lift, and the drive risk table |
| `api/server.ts` | Express API with a single endpoint, `/api/drive-risk`, querying BigQuery directly and returning JSON |
| `api/Dockerfile`, `api/DEPLOYMENT.md` | The API containerized and verified to run identically inside Docker as it does natively; `DEPLOYMENT.md` documents the exact `gcloud run deploy` command for when billing is enabled |
| `frontend/` | React + TypeScript + Vite app: calls the API, renders the drive risk queue as a sortable, filterable table |

## Stack

BigQuery (sandbox/free tier) - dbt-bigquery - GitHub Actions - Power BI - Node.js / Express / TypeScript - React + Vite - Docker

## Honest scope - what this is not

- **Not machine learning.** The SMART "warning flag" logic is a simple rule (any of 5 counters above zero), not a trained model. The 48x lift finding is a statistical comparison of two groups, not a prediction.
- **Not real-time.** This is a single quarterly batch load, not a streaming pipeline.
- **Not a production system.** No monitoring, alerting, or data retention policy beyond what's described here. It's a proof of concept built on public data to demonstrate the pipeline end to end.
- **BigQuery runs in sandbox mode** (no billing account attached), which is why data was loaded directly via `bq load` rather than through a Cloud Storage bucket, and why Cloud Run deployment is documented but not live - Cloud Run requires billing, sandbox BigQuery does not.

Data courtesy of [Backblaze](https://www.backblaze.com/cloud-storage/resources/hard-drive-test-data). This project builds the pipeline; Backblaze owns and publishes the underlying data.
