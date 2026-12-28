# Global Industrial Products and Supply Chain Analytics

**Author:** Naresh Gone  
**Project type:** End-to-end Data Analytics Portfolio  
**Tools:** SQL Server (SSMS), Python (Jupyter Notebook), Microsoft Excel, Power BI Desktop  
**Dataset:** Global Products Intelligence Dataset (2000–2050) — synthetic training data

## 1. Overview

This project analyzes the profitability, production capacity, market and product mix, supply chain risk, technology adoption, quality, sustainability and forecast scenarios of a simulated global industrial portfolio. It converts five source CSV files into a relational warehouse, reusable SQL views, Python analyses, Excel validation and an interactive nine-page Power BI report.

The business goal is a consistent, auditable view of industrial performance using four complementary tools. The dataset does **not** contain real orders, customers, returns, reviews, inventory balances, suppliers or shipments. All insights are about synthetic data.

## 2. Dataset

| Source file | Rows | Fields |
|---|---:|---:|
| global_industrial_product_forecasting_2000_2050.csv | 163,200 | 48 |
| product_catalog(1).csv | 40 | 6 |
| country_industrial_risk_scores.csv | 1,020 | 9 |
| future_industrial_forecasts_2026_2050.csv | 20,000 | 13 |
| data_dictionary.csv | 48 | 3 |
| **Total** | **184,308** | |

- 51 years (2000–2050); months January, April, July and October only.
- 20 countries, 8 regions, 40 products, 10 industry sectors, 3 sales channels.
- Main fact grain: year × reported month × country × product.
- Country risk grain: country × year.
- Scenario forecast grain: year × country × product × scenario.
- Historical-style analysis: 2000–2025 (83,200 main records).
- Synthetic current year: 2026 (3,200 main records).
- Future projections: 2027–2050 (76,800 main records).
- Scenario source: 2026–2050 (20,000 independent records); dashboard: 2027–2050. Never add these sales to the main fact totals.

Annual figures are sums of four reported snapshots, not necessarily full-year flows. The sample workbook is structure-only; analysis uses the full-grain CSVs.

## 3. Architecture

```text
Raw CSVs
   |
   v
SQL Server: stg -> cln -> dw / dq -> rpt
   |                   |
   |                   +--> Power BI semantic model and dashboards
   v
Python / Jupyter: EDA, statistics, ML, forecasting
   |
   v
Excel: KPI validation, pivots, dashboard, what-if

Cross-tool historical KPI reconciliation
```

### Warehouse

| Table | Rows |
|---|---:|
| Dim_Year | 51 |
| Dim_Date | 204 |
| Dim_Country | 20 |
| Dim_Product | 40 |
| Dim_Scenario | 3 |
| Fact_Product_Performance | 163,200 |
| Fact_Country_Risk | 1,020 |
| Fact_Scenario_Forecast | 20,000 |
| **Total** | **184,538** |

Five dimensions and three facts form a hybrid star schema and ten active single-direction, one-to-many relationships connect them. Year filters reach the date dimension and both annual facts. Country and product dimensions provide shared cross-fact filters where appropriate. Scenario filters the forecast fact only. No direct fact-to-fact joins are required.

## 4. Business questions addressed

- Which countries, regions, products, sectors and channels drive revenue and profit?
- How do net and gross margins, unit economics and cost components vary?
- How much capacity is idle, and how does output compare with sales?
- Which country-year risks and disruptions warrant further analysis?
- How do automation, AI, robotics, sustainability and defect rates vary?
- What are the relationships among pricing, volume, cost, risk and margin?
- How do synthetic scenario forecasts differ, and how does a statistical baseline compare?
- Do source identities and independent KPI calculations reconcile?

## 5. Tool responsibilities

**SQL Server / SSMS:** flat-file imports, staging and cleaning, typed dimension/fact tables, keys and constraints, 32 BRD calculation requirements (including six individual cost-share fields), views, aggregate queries, CTEs, joins, window functions, reporting stored procedures, functions, indexes, audit trigger and quality checks. SQL Q1–Q21 were executed; Q22–Q32 were deferred to Python.

**Python / Jupyter:** SQL connection, pandas EDA, 27 core KPIs, grouped outputs and charts, correlation, statistical tests, regression, random forest, logistic classification, K-means (three groups), chronological forecasting evaluation, price–volume–cost bridge and price simulation. The historical forecasting workflow uses 2000–2020 training and 2021–2025 testing with exponential smoothing and a naïve baseline; statistical projections cover 2026–2030. Model metrics should be read from the notebook outputs, not inferred here.

**Excel:** KPI controls, PivotTables, PivotCharts, slicer connections, six dynamic KPI cards, six visuals, validation pass/fail and an illustrative elasticity-based what-if/Goal Seek exercise.

**Power BI:** Import model, Power Query, relationships, 55 DAX measures, page filters, slicers, visual interactions, matrix conditional formatting, scenario comparison and local row-level security testing. Publication to Power BI Service, shared user assignment and scheduled refresh are not claimed.

## 6. Historical KPI controls

All values below are for 2000–2025 (four observations per year, no future projection or scenario data). The completed workflow reported reconciliation across SQL, Python, Excel and Power BI for these ten controls.

| KPI | Control value |
|---|---:|
| Gross revenue | $1,135,459,227,159.24 |
| Total cost | $987,211,514,959.56 |
| Gross profit | $296,988,275,391.72 |
| Net profit | $148,247,712,439.28 |
| Total units sold | 2,321,504,516 |
| Total units produced | 2,745,696,078 |
| Production capacity | 3,566,304,302 |
| Gross margin | 26.1558% |
| Net margin | 13.0562% |
| Capacity utilization | 76.9900% |

Calculate margins and utilization as ratios of sums. For example:

- Net margin = SUM(net profit) / SUM(gross revenue) × 100.
- Capacity utilization = SUM(units produced) / SUM(production capacity) × 100.
- Weighted selling price = SUM(revenue) / SUM(units sold) = $489.10.

The ten controls are not exactly the ten KPI IDs specified in BRD AC-05; full BRD KPI mapping is an open item.

## 7. Dashboard pages

| Page | Analysis |
|---|---|
| 1 | Executive Overview |
| 2 | Revenue & Profitability Analysis |
| 3 | Production & Capacity Analysis |
| 4 | Country Analysis |
| 5 | Product & Industry Analysis |
| 6 | Supply Chain Risk Analysis |
| 7 | Technology Adoption Analysis |
| 8 | Sustainability Analysis |
| 9 | Future Forecast & Scenario Analysis |

Nine Power BI screenshots and one Excel dashboard screenshot are in the reports folder, as organized by the author. Screenshots in the project report document show the actual dashboard states; the Excel screenshot is a filtered example. Page 9 uses future projections and a scenario slicer with Baseline selected by default; the comparison visual retains all scenarios.

## 8. Main findings

- Historical synthetic revenue is approximately $1.135T, net profit $148.25B and weighted net margin 13.06%.
- Capacity utilization is 76.99%; unused capacity is 820.61M units; sell-through is 84.55%.
- Raw materials account for about 59.9% of manufacturing cost (not total cost).
- United Kingdom leads revenue at approximately $86.4B; high-income markets account for 64.1% of revenue.
- Inverter Unit leads product revenue ($40.32B); Irrigation Pump leads the displayed profit margin ranking (17.34%).
- Average supply chain risk is 44.74 and the provisional composite risk score is 51.69. Approximately 38% of historical country-year observations are High risk.
- Average sustainability score is 38.53; simple average defect rate is 6.18%; volume-weighted production quality is 94.00%.
- Baseline forecast (2027–2050) is about $1.013T in sales and $171.45B in profit with 16.92% margin. Scenario totals have unequal row coverage, so matched-key comparison is required before ranking.

These are dataset-specific findings, not real-world market predictions. Review cost structure, low-margin segments, capacity-demand alignment and risk exposure before making simulated decisions.

## 9. Project folder organization

```text
Supply_Chain_Analytics/
├── 01_BRD/
├── 02_Raw_Data/
├── 03_Cleaned_Data/
├── 04_SQL/
├── 05_Python/
│   └── 10_Supply_Chain_Analytics.ipynb
├── 06_Excel/
├── 07_Power_BI/
├── 08_Reports/
└── 09_Documentation/
    ├── Supply_Chain_Analytics_Project_Report.docx
    └── README.md
```

Keep the actual filenames already used for SQL scripts, backup, Excel workbook, PBIX and images. The root folder name is illustrative. The Word report is the case study and acceptance-status record. Place a copy of this README at the repository root if uploading to GitHub so it appears as the project overview.

## 10. Reproduce on another Windows computer

### Prerequisites

Install SQL Server (2019 or later), SSMS, an appropriate Microsoft ODBC Driver for SQL Server, Python/Jupyter, Microsoft Excel and Power BI Desktop. Use versions compatible with the saved project. Do not commit passwords or personal credentials.

Suggested Python dependencies (record the actual tested versions after running):

```bash
python -m pip install pandas numpy scipy statsmodels scikit-learn matplotlib seaborn sqlalchemy pyodbc openpyxl jupyter
```

### A. Restore SQL Server

1. Copy the complete project folder to the new computer.
2. In SSMS, connect to the target Database Engine.
3. Right-click **Databases → Restore Database**. Choose **Device**, browse to the saved `.bak` in `04_SQL`, and inspect the destination database name and file locations. Use appropriate local SQL data/log paths if needed.
4. Restore and verify table counts against Section 3. If no compatible backup is available, import the five source CSVs and execute the saved SQL scripts in dependency order instead.
5. Record the real server and database names. Do not overwrite an unrelated existing database.

### B. Refresh Python

1. Open the saved notebook in Jupyter from `05_Python`.
2. Update the connection in its SQL setup cell. Replace the previous machine name with the local SQL Server instance and confirm the database name and installed ODBC driver. Use secure local authentication and avoid storing passwords.
3. Run the connection and inspect the table shapes first. Run remaining cells in sequence; regenerate analysis outputs into the chosen local project directories.
4. Verify the historical controls and statistical output files. If a package or path differs, fix that dependency or local path before re-running.

### C. Open Excel

1. Open the existing workbook in `06_Excel`.
2. If the workbook uses external links or queries, update data source paths or connection credentials (Data tab) and use Refresh All.
3. Confirm the Validation sheet and PivotTables. Test Year, Country, Industry Sector and Risk Level slicers; clear filters when checking overall controls.
4. Save the workbook after successful refresh.

### D. Open Power BI

1. Open the PBIX in `07_Power_BI` using Power BI Desktop.
2. If the SQL source points to the old instance, update the SQL Server source in data source settings or the Power Query source step to the new server/database. Authenticate, apply changes and refresh.
3. Verify relationships, the ten control KPIs, historical and scenario page filters and slicer interactions.
4. In Desktop use Manage Roles/View as to test the saved Global, India, Europe and North America roles. Actual access enforcement for other users requires appropriate Service deployment and role assignment.
5. Save the refreshed PBIX without replacing the only backup copy.

A fresh restore and refresh on another machine have not been independently verified. Keep backups and rerun validation after migration.

## 11. Known limitations and open requirements

- Source data is entirely synthetic; no claim about actual businesses, countries or future outcomes is appropriate.
- Only four monthly snapshots per year exist. Confirm annual aggregation and forecast comparison scale (BRD A-05).
- Strict $0.05 financial identity checks show deviations: manufacturing 129,265, total cost 133,448, gross profit 105,772 and net profit 109,599. A diagnostic tolerance of $0.05 + 0.001% of the reference amount produced zero failures for these four, but is not a sponsor-approved substitute. Preserve source values and flags.
- Three high-profit flag threshold mismatches remain at the rounded 15% boundary. Complete per-rule DQ logging and automated repeatable refresh/validation are not established.
- Scenario records have unequal coverage in 2027–2050 (Baseline 6,440; Optimistic 6,408; Risk_Adjusted 6,352). Compare only matched year-country-product keys for fair scenario analysis.
- Composite risk is provisional until the meaning/direction of the energy-security score is confirmed (A-09).
- The implemented 55 DAX measures do not by themselves prove every one of the 53 BRD KPI definitions is mapped and validated. Optional risk-level dimension relationship, dedicated About/data quality pages, global period toggle and all proposed parameters are not evidenced.
- Model accuracy metrics and statistical significance results should be verified directly in the notebook. Correlation and ML importance do not prove causation.
- Fresh restore, final PDF export and GitHub publication are not independently confirmed.
- Keep original CSVs and BRD; no unsupported orders, reviews, returns or inventory metrics should be represented as real measures.

## 12. Documentation and evidence

- Original BRD: version 1.0 dated 08 December 2026.
- Final project report: `09_Documentation/Supply_Chain_Analytics_Project_Report.docx`.
- Report covers dataset grain, warehouse, SQL, Python, Excel, Power BI, ten controls, findings, scenario caveats, BRD acceptance status and ten dashboard screenshots.
- SQL row-count/scenario output and Excel validation screenshots were reviewed during documentation; local source files were not executed again.

## 13. Portfolio summary

Developed a four-tool analytics solution for 163,200 synthetic product-country-period performance records. Designed a SQL Server hybrid star warehouse with five dimensions and three facts, created reusable views and business queries, conducted statistical and forecasting analysis in Python, validated ten historical KPIs in Excel, and built a nine-page Power BI dashboard with 55 DAX measures. Documented data quality exceptions, forecast limitations and reproducibility steps.

