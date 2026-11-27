# Netflix Movies & TV Shows Analysis (SAS)

![SAS](https://img.shields.io/badge/SAS-9.4%20%7C%20Viya-0766D1)
![SAS Studio](https://img.shields.io/badge/IDE-SAS%20Studio-1F6FB2)
![PROC SGPLOT](https://img.shields.io/badge/charts-PROC%20SGPLOT-E50914)
![Stats](https://img.shields.io/badge/stats-FREQ%20%7C%20TTEST%20%7C%20GLM%20%7C%20CORR-221F1F)
![Log](https://img.shields.io/badge/log-0%20errors%20%7C%200%20warnings-2E7D32)

An end-to-end SAS project on the Kaggle **Netflix Movies and TV Shows** catalogue (8,807 titles). It covers DATA-step import, cleaning and feature engineering, reusable macros, exploratory tables, 19 publication-style SGPLOT charts, four hypothesis tests, a country spotlight macro, and a bookmarked PDF report plus an Excel workbook built automatically by one `99_run_all.sas` program.

## Demo

[![Demo preview](media/demo_preview.gif)](media/demo.mp4)

https://github.com/user-attachments/assets/74522eca-3f0c-4628-99ea-3c0af9fb4758

A one-minute walkthrough: the project in SAS Studio, a clean log, the results, then every chart. If the player doesn't load, [download the MP4](media/demo.mp4).

### SAS Studio

| Project folders and run-all program | Full run: 0 errors, 0 warnings | Results in SAS Studio |
|---|---|---|
| ![SAS Studio project](images/sas_studio_project.png) | ![SAS Studio clean log](images/sas_studio_clean_log.png) | ![SAS Studio results](images/sas_studio_results.png) |

---

## Contents

- [Business questions](#business-questions)
- [Dataset](#dataset)
- [Repository and SAS folder structure](#repository-and-sas-folder-structure)
- [How to run](#how-to-run)
- [Data cleaning](#data-cleaning)
- [Analysis and test methods](#analysis-and-test-methods)
- [Key findings](#key-findings)
- [Statistical test results](#statistical-test-results)
- [Data quality](#data-quality)
- [Country spotlight: India](#country-spotlight-india)
- [Skills demonstrated](#skills-demonstrated)

## Business questions

1. What is the split between movies and TV shows, and how fast did the catalogue grow?
2. Which countries, genres, directors and actors dominate the catalogue?
3. Who is the content for (audience group and maturity rating)?
4. How long are movies and TV shows, and how old is content when it reaches Netflix?
5. Are the differences statistically significant?

## Dataset

| Item | Detail |
|---|---|
| Source | Kaggle: [Netflix Movies and TV Shows](https://www.kaggle.com/datasets/shivamb/netflix-shows) (shivamb/netflix-shows) |
| File | `netflix_titles.csv`, 8,807 rows x 12 columns |
| Columns | show_id, type, title, director, cast, country, date_added, release_year, rating, duration, listed_in, description |
| Coverage | Titles added to Netflix from Jan 2008 to Sep 2021; release years 1925-2021 |

If the CSV is not already in `data/`, `01_import.sas` downloads an identical public copy:

```sas
filename _raw "&root/data/netflix_titles.csv";
proc http
  url="https://huggingface.co/datasets/hugginglearners/netflix-shows/resolve/main/netflix_titles.csv"
  method="GET" out=_raw;
run;
```

## Repository and SAS folder structure

```
netflix-sas-analysis/            (this repository)
├── programs/
│   ├── 00_setup.sas             options, folders, NFX library, formats, colours, DATTRMAP, helper macros
│   ├── 01_import.sas            DATA-step CSV import (+ PROC HTTP download) and import checks
│   ├── 02_clean.sas             missing-value profile, cleaning, derived fields, duplicates, cleaning log
│   ├── 03_explode.sas           %explode macro: country / genre / director / cast long tables
│   ├── 04_eda.sas               %topn macro and 15 summary tables
│   ├── 05_charts.sas            15 PROC SGPLOT charts
│   ├── 06_stats.sas             4 hypothesis tests + 2 charts
│   ├── 07_country_spotlight.sas %country_spotlight macro (2 charts per country)
│   └── 99_run_all.sas           runs everything, builds the PDF report and Excel workbook
├── images/                      19 charts (PNG) + 3 SAS Studio screenshots
├── media/                       demo video (MP4) and animated preview (GIF)
├── .gitignore
└── README.md

~/netflix_project/               (created in SAS by 00_setup.sas)
├── data/                        netflix_titles.csv
├── programs/                    the .sas files above
├── sasdata/                     NFX library: cleaned and summary tables, format catalog
└── output/
    ├── charts/                  01_movies_vs_tv.png ... 19_india_added_per_year.png
    ├── Netflix_Analysis_Report.pdf
    └── Netflix_Summary_Tables.xlsx
```

## How to run

1. Open **SAS Studio** (SAS Viya for Learners, SAS OnDemand for Academics or any SAS 9.4 install).
2. Create `~/netflix_project/programs` and upload the nine `.sas` files from `programs/`.
3. (Optional) upload `netflix_titles.csv` to `~/netflix_project/data/`. If you skip this, the pipeline downloads it.
4. Open `99_run_all.sas` and press **Run**. The whole pipeline takes well under a minute.
5. Open the outputs in `~/netflix_project/output/`: the 32-page PDF report (four bookmarked sections), the Excel workbook (18 sheets, one per summary table) and the 19 PNG charts.

To use another folder, change `%let root = ...;` at the top of `99_run_all.sas`. Every program also runs on its own after `00_setup.sas`.

## Data cleaning

| Step | What was done | Rows |
|---|---|---|
| Import | DATA step with `infile dsd firstobs=2 truncover lrecl=32767 encoding="utf-8"`, explicit lengths, carriage return stripped from the last field | 8,807 |
| Text tidy | `STRIP` + `COMPBL` on all 11 text fields | 8,807 |
| Shifted values | 3 movies (Louis C.K. specials) had the duration ("74 min") in the rating column: moved back, rating blanked, flag set | 3 |
| Dates | "September 25, 2021" parsed with `SCAN` / `INDEX` on month abbreviations + `MDY`; year, month, month name derived | 8,797 (10 missing) |
| Duration | Minutes for movies, seasons for TV shows (`INPUT` with `??`) | 6,131 / 2,676 |
| Audience | Rating mapped to Little Kids, Older Kids, Teens, Adults, Not Rated | 8,807 |
| Countries | First listed country as primary country, "Unknown" when missing | 831 unknown |
| Other fields | Primary genre, number of countries / genres / cast, has-director / cast / country flags, release decade, release-to-Netflix gap | 8,807 |
| Duplicates | `PROC SORT NODUPKEY DUPOUT=` on type + title + release year | 0 |

Rating groups: **Little Kids** TV-Y, TV-G, G · **Older Kids** TV-Y7, TV-Y7-FV, PG, TV-PG · **Teens** PG-13, TV-14 · **Adults** R, NC-17, TV-MA · **Not Rated** NR, UR, missing.

## Analysis and test methods

- **Reusable macros:** `%explode` (comma-separated column to long table with `COUNTW`/`SCAN`), `%topn` (top-N with movie/TV split plus a long version for stacked bars, ranked with a DATA step so no `OUTOBS=` warning), `%country_spotlight`, and chart helpers (`%img`, `%lbl`, `%charts_on`).
- **Exploration:** PROC SQL, PROC FREQ, PROC MEANS and PROC TABULATE tables with labels and formats (`$audord`, `lagf`, `durf`, `audn`, `monf`).
- **Charts:** PROC SGPLOT at 9 x 5 in with a DATTRMAP so Movie is always Netflix red (`CXE50914`) and TV Show always black (`CX221F1F`); bars, series, histogram + kernel density, box plots, a heat map (HEATMAPPARM + TEXT) and error bars.
- **Tests (alpha = 0.05):**
  - T1 PROC FREQ chi-square test of independence with Cramer's V (Not Rated excluded).
  - T2 PROC TTEST (Satterthwaite / Welch) with PROC NPAR1WAY Wilcoxon rank-sum as a check.
  - T3 PROC GLM one-way ANOVA with Tukey `CLDIFF`, plus Kruskal-Wallis.
  - T4 PROC CORR Pearson and Spearman, and mean duration by decade with 95% confidence limits.
- **Reporting:** ODS PDF (`style=pearl`, `pdftoc=1`) with a cover page, ODS PROCLABEL bookmarks and a new page per section; XLSX LIBNAME engine for the workbook; `ODS SELECT` keeps the output focused.

## Key findings

### 1. Seven in ten titles are movies
6,131 movies (69.6%) and 2,676 TV shows (30.4%).

![Movies vs TV shows](images/01_movies_vs_tv.png)

### 2. The catalogue grew fast from 2016 and additions peaked in 2019
2,016 titles were added in 2019. Additions dipped in 2020, and 2021 only covers January to September. TV shows made up about a third of additions in 2020-2021.

![Titles added per year](images/02_added_per_year.png)

![Titles by release year](images/03_release_year_trend.png)

The busiest single months were July 2021 (257 titles) and November 2019 (255).

![Additions heat map](images/12_added_heatmap.png)

### 3. The United States and India dominate
United States 3,690 · India 1,046 · United Kingdom 806 · Canada 445 · France 393. Japan and South Korea lean heavily towards TV shows. Co-productions count once for each country listed.

![Top countries](images/04_top_countries.png)

### 4. International content and dramas lead both formats
Movies: International Movies 2,752 · Dramas 2,427 · Comedies 1,674. TV: International TV Shows 1,351 · TV Dramas 763 · TV Comedies 581.

| | |
|---|---|
| ![Top movie genres](images/05_top_movie_genres.png) | ![Top TV genres](images/06_top_tv_genres.png) |

### 5. Netflix skews adult
Adults are the largest audience: 46.7% of movies and 42.9% of TV shows. TV has double the share of Little Kids content (10.1% vs 4.9%). TV-MA (3,207) and TV-14 (2,160) are the most common ratings.

| | |
|---|---|
| ![Audience mix](images/07_audience_mix.png) | ![Ratings](images/08_ratings.png) |

### 6. A typical movie runs about an hour and a half; most TV shows last one season
Median movie length is 98 minutes. Little Kids movies are the shortest (median 72 min) and Teens movies the longest (median 106 min). 67.0% of TV shows have a single season.

![Movie duration histogram](images/09_duration_histogram.png)

| | |
|---|---|
| ![Duration by audience](images/10_duration_by_audience.png) | ![TV seasons](images/11_tv_seasons.png) |

### 7. TV reaches Netflix faster than movies
Median gap between release and Netflix addition: **2 years for movies, 0 for TV shows**. 51.7% of TV shows were added in their release year, compared with 30.4% of movies, and 17.5% of movies are more than 10 years old when added.

![Release-to-Netflix gap](images/13_release_gap.png)

### 8. Indian talent tops the people charts
Rajiv Chilaka is the most frequent director (22 titles, the Chhota Bheem films). Anupam Kher is the most frequent actor (43 titles), and 8 of the top 10 actors are Indian. Takahiro Sakurai and Yuki Kaji appear mostly in anime series.

| | |
|---|---|
| ![Top directors](images/14_top_directors.png) | ![Top actors](images/15_top_actors.png) |

### 9. Indian movies are about half an hour longer, and newer movies are shorter
Indian movies average 126.5 minutes against 92.0 for US movies (primary country). Mean movie length falls from 147 minutes for 1960s releases to 97 for the 2010s.

| | |
|---|---|
| ![India vs US duration](images/16_india_vs_us_duration.png) | ![Duration by decade](images/17_duration_by_decade.png) |

## Statistical test results

All four null hypotheses are rejected at alpha = 0.05.

| Test | Question | Method | Result | Effect | Conclusion |
|---|---|---|---|---|---|
| T1 | Is audience mix independent of type? | Chi-square test of independence (n = 8,717) | χ² = 107.5, df = 3, p < .0001 | Cramér's V = 0.11 | Movies and TV differ in audience mix, but the association is weak |
| T2 | Are Indian movies longer than US movies? | Welch t-test (Satterthwaite) + Wilcoxon rank-sum | t = 35.08, df = 1,666, p < .0001 | India 126.5 vs US 92.0 min | Indian movies are about 34 minutes longer |
| T3 | Does movie duration differ by audience? | One-way ANOVA + Tukey; Kruskal-Wallis | F(3, 6044) = 268.7, p < .0001 | R² = 0.12 | Audience explains about 12% of the variation in length |
| T4 | Are newer movies shorter? | Pearson and Spearman correlation | r = −0.21, ρ = −0.19, p < .0001 | Weak negative | Newer releases are slightly shorter |

## Data quality

| Field | Missing | % missing | Handling |
|---|---|---|---|
| director | 2,634 | 29.9% | Kept; `has_director` flag; excluded from director counts |
| country | 831 | 9.4% | Primary country "Unknown"; excluded from country ranking |
| cast | 825 | 9.4% | Kept; `has_cast` flag |
| date_added | 10 | 0.1% | Left missing; excluded from time-based analysis |
| rating | 4 (+3 shifted) | <0.1% | Grouped as Not Rated |
| duration | 3 | <0.1% | Recovered from the rating column |

Other checks: 8,807 rows read, 8,807 distinct `show_id` values, 0 duplicates on type + title + release year. Every summary table is saved in the NFX library and in the Excel workbook. The cleaning log and missing-value profile are tables too, so the checks are reproducible.

## Country spotlight: India

`%country_spotlight(country=India, n=10)` profiles any country. It stops with a warning if the country has no titles and deletes its temporary tables at the end.

| Metric | Value |
|---|---|
| Titles | 1,046 |
| Movies | 962 (92.0%) |
| TV shows | 84 (8.0%) |
| Average movie length | 125.9 min |
| Median release year | 2015 |
| Years titles were added | 2016 to 2021 |

| | |
|---|---|
| ![India top genres](images/18_india_top_genres.png) | ![India titles added per year](images/19_india_added_per_year.png) |

India's catalogue is almost entirely movies. International Movies (864), Dramas (662) and Comedies (323) lead, and additions peaked in 2018.

## Skills demonstrated

- DATA step: `INFILE` options, explicit lengths, arrays, `SELECT`/`WHEN`, `SCAN`/`INDEX`/`COUNTW`/`COMPBL`/`PRXMATCH`/`PRXCHANGE`, `INPUT` with `??`, date functions
- Macro language: parameterised macros, `%IF`/`%RETURN`, `%SYSFUNC`, `%INCLUDE` pipeline, macro variables from PROC SQL `INTO`
- PROC SQL (joins, subqueries, `CALCULATED`), PROC SORT `NODUPKEY DUPOUT=`, PROC FORMAT (stored catalog), PROC DATASETS
- PROC FREQ, MEANS, TABULATE, TTEST, NPAR1WAY, GLM, CORR with `ODS SELECT` / `ODS OUTPUT`
- PROC SGPLOT with DATTRMAP, HEATMAPPARM, TEXT overlays, histograms with kernel density, box plots and error bars
- ODS PDF (bookmarks, cover page, sections), ODS LISTING PNG export, XLSX LIBNAME engine, PROC HTTP
- Reproducibility: one-click run, folder creation, automatic data download, clean log (0 errors, 0 warnings)

---

**Author:** Monish Kumar R
