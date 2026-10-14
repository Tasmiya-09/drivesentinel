# \# DriveSentinel

# 

# A data platform that turns daily health reports from \~354,000 real hard drives into two answers: \*\*which drive models fail the most\*\* (for a manager deciding what to stop buying), and \*\*which drives should be replaced now\*\* (for a technician's daily queue).

# 

# Built on one quarter (Q2 2026) of Backblaze's publicly available hard drive dataset: 354,415 drives, 1,498 failures, \~31.5M drive-days, published AFR of 1.73%.

# 

# \## Pipeline

# 

# Backblaze CSVs (91 files, 11.7 GB)

# &#x20;     -> Python + DuckDB: trim to \~11 columns, merge, fix types

# One Parquet file

# &#x20;     -> bq load

# BigQuery (sandbox mode, no billing)

# &#x20;     -> dbt: models + tests + reconciliation check

# &#x20; -> Node/TypeScript API            Power BI dashboard (manager view)

# &#x20;     -> React app (technician view)

# &#x20;     -> Docker container (Cloud Run deployment-ready)

# 

# GitHub Actions runs `dbt build` (every model + every test) on every push to main.

# 

# \## Results

# 

# | Metric | This project | Backblaze published |

# |---|---|---|

# | Fleet AFR | 1.74% | 1.73% |

# 

# \- Worst reliable model: HGST HUH721212ALN604 - 7.63% AFR, \~4.4x the fleet average, backed by 861K+ drive-days

# \- SMART warning lift: drives flagged the day before failing fail at \~48x the rate of clean drives (16.44% vs 0.34% AFR)

# \- Drive risk queue: active drives currently showing warning signs, ranked by flag count

# 

# \## What's in this repo

# 

# \- merge\_data.py, model\_afr.py, smart\_lift.py, drive\_risk.py - local DuckDB scripts, first-pass analysis

# \- drivesentinel\_dbt/ - dbt project: staging model, 4 mart models, 6 tests including the AFR reconciliation check

# \- .github/workflows/dbt-ci.yml - CI, runs dbt build on every push

# \- DriveSentinel\_Dashboard.pbix - Power BI dashboard

# \- api/ - Node/TypeScript API serving BigQuery data, with Dockerfile and DEPLOYMENT.md

# \- frontend/ - React/TypeScript technician replacement queue app

# 

# \## Stack

# 

# BigQuery, dbt, Power BI, GitHub Actions, Node.js/TypeScript, React, Docker

# 

# \## What this is not

# 

# \- Not machine learning - rule-based SMART flags plus statistics

# \- Not real-time - one quarterly batch

# \- Not a production system - a portfolio proof of concept on public data

# 

# Data courtesy of Backblaze: https://www.backblaze.com/cloud-storage/resources/hard-drive-test-data

