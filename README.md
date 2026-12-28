# Predicting NJ Transit Rail Delays

An end-to-end data pipeline that stores **876,538 NJ Transit train stop records** in a normalized SQLite database, joins them with hourly weather data, and uses linear regression to predict how late a train will be and whether it will be delayed by 5 or more minutes.

**Tools:** Python, SQLite, SQL, pandas, NumPy, scikit-learn, Matplotlib, Jupyter

*Final project for CS 210 (Data Management for Data Science), Rutgers University, Fall 2026.*

![Average delay by hour and weekday](figures/fig2_heatmap_hour_dow.png)

## Highlights

- **Database design:** built a normalized 5-table SQLite schema (stations, lines, trains, stops, weather) with primary/foreign keys and `UNIQUE`, `NOT NULL`, and `CHECK` constraints. All 876K stops loaded with zero constraint violations.
- **Query optimization:** adding indexes made a date-range query **44x faster** (39.2 ms → 0.89 ms) and a station lookup **195x faster** (34.3 ms → 0.18 ms).
- **Data integration:** merged train records with hourly Newark Airport weather despite timestamps at different granularities. Each scheduled stop is aligned to its weather hour.
- **Honest evaluation:** the data is split by time (train on Sept 1 – Dec 7, test on Dec 7–31), not randomly, so the model never sees the future. Every model is compared against mean and median baselines.
- **Results:** the best model (B2) beats the mean baseline on MAE and catches **50% of truly delayed stops vs. 36%** for the baseline at about the same accuracy.

## Data

| Source | Description |
|---|---|
| [NJ Transit + Amtrak (NEC) Rail Performance](https://www.kaggle.com/datasets/pranavbadami/nj-transit-amtrak-nec-performance) (Kaggle, P. Badami) | Stop-level train records scraped from NJ Transit DepartureVision. Sept–Dec 2019: 974,472 raw rows, 876,538 NJ Transit stops after cleaning, 11 lines, 164 stations, 68,119 train-days |
| [Meteostat](https://meteostat.net/) station 72502 (Newark Liberty Airport) | Hourly temperature, precipitation, wind, and snow (2,927 hours) |

The raw data files are not included in this repo because of their size. See **How to run** below.

## Database schema

| Table | Key columns | Rows |
|---|---|---|
| `stations` | `station_id` (PK), `name` | 164 |
| `lines` | `line_id` (PK), `name` (UNIQUE) | 11 |
| `trains` | `trip_id` (PK), `train_id`, `service_date`, `line_id` (FK); UNIQUE(`train_id`, `service_date`) | 68,119 |
| `stops` | `stop_id` (PK), `trip_id` (FK), `station_id` (FK), `stop_sequence`, `sched_time`, `actual_time`, `delay_min`, `status` | 876,538 |
| `weather` | `obs_time` (PK, hourly), `temp`, `precip`, `snow`, `wind` | 2,927 |

Indexes: `stops(sched_time)` and `stops(station_id)`. Full definitions are in [`schema.sql`](schema.sql).

## Key findings

- **Delays are heavily right-skewed:** the mean is 4.6 min but the median is 3.0. About 30% of stops are 5+ minutes late.
- **The Atlantic City line is the outlier:** it averages 16.6 min, and 45.7% of its stops are delayed. Most other lines average 3.9–5.0 min.
- **Weekend evenings are worst:** around 8 PM on Saturdays and Sundays, the average delay is over 9 minutes. Delays also build up along a trip, from 2.2 min at the first stop to 5.1 min after the fifth.
- **Rain matters, but only a little:** the mean delay rises from 4.5 min in dry hours to 7.1 min in heavy rain. Schedule and location effects are larger than weather effects.

![Average delay by line and delay distribution](figures/fig1_line_and_histogram.png)

## Models and results

All models use scikit-learn `LinearRegression`. Features are encoded with `OneHotEncoder` inside a `ColumnTransformer` + `Pipeline`.

- **A:** one-hot line + 10 standardized numeric features
- **B1:** A plus line × hour and weekend × hour interactions, squared terms, and a rain flag
- **B2:** B1 plus a one-hot encoding of every station

Test set: Dec 7–31, 2019 (172,878 stops). A stop counts as predicted "delayed" when the prediction is ≥ 5 min.

| Model | MAE (min) | RMSE | R² | Accuracy | Recall (5+ min) |
|---|---|---|---|---|---|
| Baseline: mean by (line, hour) | 3.71 | 8.00 | 0.160 | 0.669 | 0.357 |
| Baseline: median by (line, hour) | 3.44 | 8.22 | 0.112 | 0.710 | 0.100 |
| A: linear regression | 3.95 | 8.43 | 0.065 | 0.632 | 0.418 |
| B1: + interactions | 3.72 | 7.98 | 0.162 | 0.655 | 0.458 |
| **B2: B1 + stations** | **3.68** | **7.96** | **0.168** | 0.658 | **0.499** |

![Model comparison](figures/fig6_model_comparison.png)

**What I learned:** adding interaction terms closed almost all of the gap between the regression and the baseline. Even so, schedule, station, calendar, and weather features explain only about 17% of the variation in delays. Because MAE is minimized by predicting the median, a simple median baseline scores the best MAE. It almost never flags a delayed train, though (recall 0.10). For a "will my train be late?" question, recall matters more than MAE. The clearest next step is real-time information, such as how late the train was at its previous stop.

## How to run

1. Clone the repo and install the dependencies:
   ```bash
   pip install -r requirements.txt
   ```
2. Download the data:
   - From the [Kaggle dataset](https://www.kaggle.com/datasets/pranavbadami/nj-transit-amtrak-nec-performance), save the monthly files as `data/2019_09.csv`, `data/2019_10.csv`, `data/2019_11.csv`, and `data/2019_12.csv`
   - From [Meteostat](https://meteostat.net/), export hourly data for station 72502 (Sept 1 – Dec 31, 2019, Eastern time) and save it as `data/weather.csv`
3. Open `njt_pipeline.ipynb` and run all cells. A full run takes about a minute. It builds `njt.db`, runs the integrity checks and index timings, and saves the figures to `figures/`.

## Repository structure

```
├── njt_pipeline.ipynb    # full pipeline: database, cleaning, EDA, models
├── schema.sql            # SQLite schema (tables, constraints, indexes)
├── figures/              # plots generated by the notebook
├── requirements.txt
└── Final_Report.pdf      # full write-up (optional)
```

## Limitations

- Only pre-trip information is used (schedule, station, calendar, weather). No real-time data.
- 8.8% of stops have an "estimated" rather than recorded arrival time, which adds noise.
- One airport weather station stands in for the whole rail network, and the data covers only four months.
