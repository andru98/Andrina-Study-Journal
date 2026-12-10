# Airline Revenue Intelligence Platform

An end-to-end data engineering project that builds a revenue-management data platform for a single airline route, calibrated to real U.S. government data.

I spent about two years in airline revenue management analytics at Sabre, so I know what this data looks like from the analyst side. This project is me building the other side: the pipeline that produces and serves it.

**Status: v1 in progress (target: Dec 22, 2026).** The route simulator is calibrated against real data. The Databricks medallion pipeline and KPI layer are what I'm building next. The "What is next" and "Production practices" tables mark exactly what is done and what is still planned.

**At a glance (Peoria to Chicago O'Hare, Q2 2025):**

- Real targets from BTS: 59 seats and about 45 passengers per flight (T-100), $182.70 average fare (DB1B).
- Simulator output after calibration: 45.0 passengers and a $184.71 average fare per flight, within 1.1% of the real fare.
- Fare bucket prices come from real ticket data, not guesses: L $106, K $148, M $247, Y $300.

---

## The problem

Airlines sell the same seat at different prices. A cheap fare bucket fills first, then the next, then the expensive ones. Revenue management is the work of deciding how many seats go into each bucket, and to answer that you need clean booking data at the ticket level.

Public data does not give you that. The U.S. Bureau of Transportation Statistics (BTS) publishes:

- **T-100**: how many flights, seats and passengers per route (a full census, but only totals).
- **DB1B**: a 10% sample of actual ticket fares (real prices, but no booking dates and no flight-level detail).

Neither one shows *who bought which fare, how many days before departure*. So I generate that layer myself, and I anchor it to the real data so the numbers are defensible, not invented.

## The approach

1. **Calibrate to real data.** Pull seats, passengers and fares for a real route (Peoria to Chicago O'Hare, PIA to ORD) from BTS.
2. **Simulate bookings.** Build a synthetic booking generator whose output matches those real totals.
3. **Build the platform.** Land the bookings in Databricks (bronze, silver, gold, with Unity Catalog), then compute revenue KPIs on top.

```
 BTS T-100 + DB1B (real)
          |
          v
 Calibration  -->  Booking simulator  -->  Bronze  -->  Silver  -->  Gold  -->  KPIs
 (pandas)          (Python, seeded)        (raw)       (clean)      (star       (load factor,
                                                                    schema)     avg fare, spill)
```

*(A proper architecture diagram will replace this sketch before v1 is tagged.)*

---

## Data sources

The fares and capacity are real. The bookings are synthetic and calibrated to the real BTS statistics. Both real datasets come from the U.S. DOT Bureau of Transportation Statistics (TranStats, transtats.bts.gov), downloaded 2 Nov 2026.

| Dataset | Table | Filters | Rows |
|---|---|---|---|
| DB1B Market | DB1BMarket | Illinois (origin or destination), 2025 Q2 | 619,222 |
| T-100 Domestic Segment | Air Carrier Statistics, U.S. Carriers | Illinois (origin or destination), 2025, all months | 42,771 |

### Sampling note: 10% vs 40%

DB1B is a sample of tickets, not every ticket. BTS describes it as a 10% sample, and carriers began reporting 40% of their tickets from July 2025. 2025 Q2 is the last quarter of the 10% sample.

- Passenger counts and fare totals in the file are about one tenth of the true totals in a 10% quarter, and about four tenths in a 40% quarter.
- Quarters before and after July 2025 are not comparable without an adjustment. Mixing them would show a fake jump in demand of about four times.
- The pipeline will add a `sample_rate` column (0.10 up to 2025 Q2, 0.40 after) and an estimated passenger count, `passengers / sample_rate`.
- Average fares are less affected, but a larger sample gives less noise on small routes.

### Validation at ingestion

- T-100 months 1 to 12 are all present (3,264 to 3,808 rows per month).
- Header columns are recorded for both files in `data/logs/check.txt`.

### Known caveats

- DB1B is a 10% ticket sample for this quarter, so counts and revenue are about one tenth of the true totals and do not represent total revenue.
- The geography filter keeps rows where origin OR destination is Illinois.
- T-100 includes zero-departure records, so I filter `DEPARTURES_PERFORMED > 0`.
- T-100 is segment data (one row per carrier, origin, destination and month), not itinerary data, so it cannot be summed across connections.
- The T-100 file has seats and passengers but no revenue. Revenue comes from DB1B fares.

---

## What is done

### 1. Real-data exploration (`analysis/explore_bts.py`)

I calibrate on one quarter (Apr to Jun 2025) so the T-100 capacity numbers line up with the DB1B fare quarter.

**T-100 (capacity and passengers).** Scheduled passenger flights only, with seats and flights greater than zero. For PIA to ORD:

| Metric | Value |
|---|---|
| Departures | 637 |
| Seats per flight | 59.3 |
| Passengers per flight | 44.95 |
| Load factor | 75.8% |

**DB1B (fares).** I kept nonstop tickets, dropped bulk fares, and applied a $25 minimum fare to remove obvious data junk (the $25 floor is my own assumption, flagged in the limitations). That left 76 fare rows for PIA to ORD.

### 2. Fare buckets from real prices

The simulator sells four fare buckets: L (cheapest), K, M, Y (most expensive). I needed a real price for each.

My method: give each bucket a slice of the sorted fare distribution proportional to its share of seats (27% / 33% / 23% / 17%), then take the **median fare inside each slice**.

| Bucket | Seat share | Seats (of 59) | Price |
|---|---|---|---|
| L | 27% | 16 | $106 |
| K | 33% | 19 | $148 |
| M | 23% | 14 | $247 |
| Y | 17% | 10 | $300 |

**Sanity check:** the seat-share-weighted average of these prices is $185.30, versus the real passenger-weighted average of $182.70. That is a 1.4% gap.

### 3. The booking simulator (`simulator/generator.py`)

How one flight gets sold:

- **Two customer segments.** Leisure customers accept buckets L, K, M. Business customers accept M, Y.
- **Booking curve.** Demand is spread over 91 days before departure in four windows. Leisure books early (50% of leisure demand arrives 90 to 60 days out). Business books late (45% arrives in the last week).
- **Arrivals are random but reproducible.** Daily customer counts are Poisson draws from a seeded random generator, so every run gives identical data (important for testing and debugging), while flights within a run still differ from each other.
- **Selling rule.** Each customer buys the cheapest open bucket they accept. When a bucket's seats hit zero it closes. If nothing they accept is open, they are spilled (a lost sale), even when the plane still has empty seats in other buckets.

### 4. Calibration: two knobs, two real targets

The simulator has two free inputs, and the real data gives me two targets to fit them to.

| Knob | Fitted to | Result |
|---|---|---|
| Total demand per flight | ~45 passengers per flight (T-100) | **45** gives 45.0 sold (with the final split) |
| Leisure/business split | $182.70 average fare (DB1B) | **55 / 45** gives $184.71 |

**Demand sweep** (100 simulated flights per row, 59 seats, 60/40 split):

| Demand | Avg sold | Spilled | Avg fare |
|---|---|---|---|
| 40 | 40.3 | 0.1 | $175.06 |
| 45 | 44.3 | 0.2 | $177.71 |
| 50 | 48.8 | 0.6 | $179.99 |
| 55 | 52.5 | 1.6 | $182.00 |
| 60 | 55.4 | 4.4 | $183.99 |

**Split test** (demand 45, same random seed for every split so the comparison is fair):

| Leisure / Business | Avg sold | Spilled | Avg fare | Gap vs real $182.70 |
|---|---|---|---|---|
| 40 / 60 | 41.2 | 3.6 | $200.17 | +$17.47 |
| 50 / 50 | 43.4 | 1.1 | $190.51 | +$7.81 |
| **55 / 45** | **45.0** | **0.5** | **$184.71** | **+$2.01** |
| 60 / 40 | 44.3 | 0.2 | $177.71 | -$4.99 |
| 70 / 30 | 44.4 | 0.3 | $166.83 | -$15.87 |

I picked 55/45 because it lands closest to the real fare. Revenue per flight is roughly $7,900 to $8,300 across the plausible splits, so I report it as a range, not a single number.

One thing I noticed: a higher load factor pushes the average fare up, because the cheap buckets sell out first. That matches how real airline data behaves.

---

## What is next

| Phase | Target | Status |
|---|---|---|
| Real-data exploration (T-100, DB1B) | Dec 10 | Done |
| Simulator calibrated for PIA to ORD | Dec 10 | Done |
| Booking-level output (one row per ticket sold) and bronze data contract | Dec 11 | Next |
| Databricks bronze / silver / gold for one route, Unity Catalog | Dec 12 to 16 | Planned |
| Revenue KPIs (load factor, average fare, spill, revenue per flight) and a Databricks dashboard on the gold tables | Dec 17 to 19 | Planned |
| Architecture diagram, README polish, tag `v1` | Dec 20 to 22 | Planned |
| **v2:** more routes and quarters, streaming ingestion with Kafka, dbt models, and a live booking simulation with a small booking UI feeding the same dashboard | January 2027 | Planned |

I am deliberately getting one route working end to end before adding more. A pipeline that works for one route and is easy to extend is more useful than ten half-built ones.

**Planned data model:** a star schema where the fact table has one row per ticket sold on one flight, with dimensions for route, date, fare bucket and customer segment.

---

## Production practices

The goal is for this to look and behave like a real team's pipeline, not a notebook. Each practice below says what it protects against, and where it stands.

| Practice | What it protects against | How I'm doing it | Status |
|---|---|---|---|
| **Data contract** | Upstream changes silently breaking downstream tables | A Pydantic model for the bronze booking record (`flight_id`, `route`, `flight_date`, `day_out`, `segment`, `bucket`, `fare`). The types and rules live in code (bucket must be L/K/M/Y, fare greater than 0, `day_out` between 0 and 90), and the grain is documented: one row per ticket sold | v1 |
| **Record-level validation** | Bad rows reaching bronze and silver | Every booking is validated against the Pydantic model before it is written. Rows that fail are quarantined with the reason, not silently dropped | v1 |
| **Table-level checks** | Problems no single row can show (duplicate tickets, missing flights, a sudden row-count drop) | Checks that run over the whole table, written in PySpark or SQL | v1 |
| **Reconciliation** | A pipeline that runs fine but produces the wrong numbers | Compare simulated seats, passengers and average fare per flight to the real T-100 / DB1B targets, and fail the run if they drift beyond a set tolerance | v1 |
| **Unit tests** | Regressions when I refactor the simulator | pytest: same seed gives the same data, a closed bucket never sells, spill happens when nothing accepted is open, sold never exceeds seats | v1 |
| **Orchestration** | Manual, order-dependent runs | One Databricks Workflow: bronze, then silver, then gold, then quality checks, with retries and failure alerts | v1 |
| **CI** | Broken code reaching `main` | GitHub Actions on every push: lint, unit tests, and a small simulator run checked against the contract | v1 |
| **Configuration** | Hard-coded numbers buried in code | Per-route inputs live in `config/route_config.yaml`, not inside functions | v1 |
| **Governance** | Uncontrolled access and unclear lineage | Unity Catalog: catalog, schema and table permissions, plus lineage from bronze to gold | v1 |
| **Idempotent loads** | Duplicate data when a job reruns | Silver and gold use merge/upsert on a business key, so reruns don't double-count | v1 |
| **Continuous deployment** | "Works on my workspace" | Databricks Asset Bundles deployed from GitHub Actions | v2 |
| **Streaming ingestion** | Batch-only latency | Kafka producer feeding bronze | v2 |
| **Transformation tests and docs** | Untested SQL logic | dbt models with tests and generated lineage docs | v2 |
| **Monitoring** | Silent pipeline decay | Run history, data freshness and row-count trend alerts | v2 |

---

## Assumptions and limitations

I would rather state these up front than have them found later.

- **Synthetic bookings.** Booking dates and customer segments are simulated. Only the totals (seats, passengers, fares) come from real data.
- **Thin fare sample.** DB1B is a 10% sample, and PIA to ORD has only 76 usable fare rows, so each bucket price rests on roughly 13 to 25 tickets. More quarters will tighten this.
- **Fares reflect local travelers only.** DB1B counts by whole-trip origin and destination, so most Peoria to Chicago passengers (who connect onward) are not in the PIA to ORD fare rows.
- **$25 minimum fare** is my own cutoff to drop junk rows, not a BTS rule.
- **Leisure/business split.** 55/45 is what fits the real average fare. I started from a more leisure-heavy assumption (roughly 60 to 70% leisure), and 60/40 is only about $5 off, so I treat the split as a fitted parameter, not a measured fact.
- **No price response.** Customers do not react to price changes, so the simulator describes demand but cannot recommend pricing or seat-allocation changes.
- **Noise.** An average over 100 simulated flights carries about plus or minus 0.7 passengers of noise, so I do not read meaning into small decimal differences.

---

## Tech stack

- **Python, pandas, NumPy**: data exploration, calibration, simulation
- **Databricks (Delta Lake, Unity Catalog)**: medallion architecture *(next, Dec 12 to 16)*
- **Azure**: storage *(next, Dec 12 to 16)*
- **Pydantic**: data contract and record validation *(planned for v1)*
- **pytest, GitHub Actions**: testing and CI *(planned for v1)*
- **Databricks Workflows**: orchestration *(planned for v1)*
- **Kafka, dbt, Databricks Asset Bundles**: planned for v2, not built yet

## Repo layout

Items marked **(built)** exist today. Everything else is planned, with the phase in brackets.

```
airline-revenue-platform/
  README.md                          (built)
  pyproject.toml                     # dependencies, lint and test config [v1]
  .github/workflows/
    ci.yml                           # lint + unit tests + data checks on every push [v1]
    deploy.yml                       # deploy jobs to Databricks with Asset Bundles [v2]
  config/
    route_config.yaml                # seats, prices, demand, split per route [v1]
  analysis/
    explore_bts.py                   # T-100 and DB1B exploration (built)
  simulator/
    generator.py                     # booking simulator (built)
  pipelines/
    bronze/                          # raw ingestion, Auto Loader [v1]
    silver/                          # cleaning, typing, dedup [v1]
    gold/                            # star schema + KPI tables [v1]
  contracts/
    booking.py                       # Pydantic model: the schema and rules for one booking record [v1]
  data_quality/
    table_checks.py                  # whole-table checks: duplicates, row counts [v1]
    reconciliation.sql               # simulated totals vs real T-100 / DB1B [v1]
  orchestration/
    workflow.yml                     # Databricks Workflow: bronze -> silver -> gold -> checks [v1]
  tests/
    test_generator.py                # seed reproducibility, bucket closing, spill logic [v1]
    test_contracts.py                # valid records pass, bad records are rejected [v1]
    test_table_checks.py             # duplicate and row-count checks [v1]
  docs/
    architecture.png                 # [v1]
    data_contract.md                 # bronze schema, grain, column meanings [v1]
    assumptions.md                   # [v1]
  data/
    raw/                             # untouched downloads (not in git)
    processed/                       # filtered and cleaned outputs
    logs/                            # ingestion checks (check.txt)
```

## Reproducing the data

The raw BTS files are large, so they are not in this repo. Both come from transtats.bts.gov.

**DB1B Market**

1. Open the DB1B table page (Airline Origin and Destination Survey) and click Download next to DB1BMarket.
2. Tick the fields listed in the header columns recorded in `data/logs/check.txt`.
3. Filters: Geography = Illinois (origin or destination), Year = 2025, Quarter = 2.
4. Download, unzip, and move the CSV to `data/raw/`.

**T-100 Domestic Segment**

1. From the TranStats home page: Aviation, then Air Carrier Statistics (Form 41 Traffic) for U.S. carriers, then Download next to T-100 Domestic Segment (U.S. Carriers).
2. Tick the fields listed in `data/logs/check.txt`.
3. Filters: Geography = Illinois (origin or destination), Year = 2025, all months.
4. Download, unzip, and move the CSVs to `data/raw/`.

Then:

```bash
pip install pandas numpy
python analysis/explore_bts.py     # explore the real data
python simulator/generator.py      # run the calibrated simulation
```

## Data dictionaries

- DB1B table page and field definitions (Table Profile): https://www.transtats.bts.gov/Tables.asp?QO_VQ=EFI
- DB1B record description: https://www.bts.gov/sites/bts.dot.gov/files/DB1B_Record_Description_Product%20for%20bookstore.pdf
- T-100 field definitions: the Table Profile of the T-100 Domestic Segment table on TranStats (transtats.bts.gov).

## About me

I'm Anna, a data professional moving into data engineering. Master's in Data Science, about two years in airline revenue management analytics at Sabre (including a seat price optimization proof of concept), based in Peoria, Illinois. Open to data engineering and data science roles.

Connect with me: [LinkedIn](https://www.linkedin.com/in/YOUR-HANDLE) | [GitHub](https://github.com/YOUR-USERNAME)