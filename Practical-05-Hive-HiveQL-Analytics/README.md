<p align="center">
  <a href="https://cwiki.apache.org/confluence/display/Hive/LanguageManual"><img src="https://img.shields.io/badge/HiveQL-Analytics-yellow?logo=apachehive&logoColor=black" alt="HiveQL"></a>
  <a href="https://duckdb.org/docs/"><img src="https://img.shields.io/badge/DuckDB-SQL%20engine-fff000?logo=duckdb&logoColor=black" alt="DuckDB"></a>
  <a href="https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-05-Hive-HiveQL-Analytics/notebooks/Practical_5_BDFDS.ipynb"><img src="https://colab.research.google.com/assets/colab-badge.svg" alt="Open in Colab"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
</p>

<h1 align="center">Practical 05 — HiveQL Analytics and Partitioning</h1>

<p align="center">
  HiveQL-style querying of a 5,000-row employee dataset, plus a Hive-style partitioned Parquet layout.<br>
  Runs on Google Colab or local Jupyter, using DuckDB as an embedded SQL engine.
</p>

<p align="center"><a href="../README.md">← Back to repository</a></p>

---

## Aim

Write and verify HiveQL queries on a synthetic employee table (5,000 rows, 6 departments, 5 cities). The queries cover projection and filtering, aggregation with `GROUP BY` / `HAVING`, `CASE WHEN`, a dimension-table `JOIN`, a CTE, Top-N queries and partition pruning.

**Outcomes**

- Write HiveQL `SELECT … WHERE … GROUP BY … HAVING … ORDER BY … LIMIT`
- Tell `WHERE` (row filter) apart from `HAVING` (group filter)
- Join a fact table to a small dimension table
- Use a `WITH` CTE to compare each row against a group aggregate
- Explain Hive partitioning and partition pruning, and build the same directory layout

> [!NOTE]
> **Why DuckDB?** A full Hive stack (HDFS, YARN, HiveServer2, metastore) is heavy to run on Colab. DuckDB runs the same SQL in-process. Everything except `COPY … PARTITION_BY` and `read_parquet(...)` is valid HiveQL; those two stand in for Hive's `PARTITIONED BY` table DDL.

---

## HiveQL and partitioning concepts

### Data model

```text
employees (fact, 5,000 rows)                         department_managers (dimension, 6 rows)
emp_id INT | name STRING | department STRING | ...   department STRING | manager STRING
city STRING | salary INT | experience INT | age INT
                    │                                            │
                    └──────────── JOIN ON department ────────────┘
```

| Concept | HiveQL in this practical | Note |
|---------|-------------------------|------|
| Projection / filter | `SELECT … WHERE salary > 100000` | `WHERE` runs before grouping |
| Aggregation | `COUNT`, `MIN`, `MAX`, `ROUND(AVG(salary), 2)` | Executed as map-side partial aggregates plus a reduce |
| Group filter | `GROUP BY department HAVING AVG(salary) > 80000` | `HAVING` runs after aggregation |
| Conditional | `CASE WHEN salary < 60000 THEN 'Low' … END` | Low / Medium / High bands |
| Join | `employees e JOIN department_managers m ON e.department = m.department` | Small table, so Hive can use a **map-side join** |
| CTE | `WITH dept_avg AS (…) SELECT … JOIN dept_avg …` | Employees above their department's average |
| Top-N | `ORDER BY salary DESC LIMIT 10` | `ORDER BY` uses one reducer in Hive; `SORT BY` sorts per reducer |

### Partitioning

In Hive, `PARTITIONED BY` stores each partition value in its own directory, and the partition column is **not** stored inside the data files:

```sql
-- Hive DDL (reference)
CREATE TABLE employees_part (emp_id INT, name STRING, city STRING, salary INT, experience INT, age INT)
PARTITIONED BY (department STRING)
STORED AS PARQUET;

SET hive.exec.dynamic.partition.mode = nonstrict;
INSERT OVERWRITE TABLE employees_part PARTITION (department)
SELECT emp_id, name, city, salary, experience, age, department FROM employees;
```

```text
employees_by_department/
├── department=AI/data_0.parquet
├── department=CSE/data_0.parquet
├── department=Data%20Science/data_0.parquet      # the space is URL-encoded in the directory name
├── department=ECE/data_0.parquet
├── department=Finance/data_0.parquet
└── department=HR/data_0.parquet
```

`WHERE department = 'AI'` on a partitioned table reads only `department=AI/` (**partition pruning**). The notebook builds this layout with `COPY employees TO … (FORMAT PARQUET, PARTITION_BY (department))` and queries it with `read_parquet(…, hive_partitioning = true)`.

| | Partitioning | Bucketing |
|---|--------------|-----------|
| Hive clause | `PARTITIONED BY (col)` | `CLUSTERED BY (col) INTO n BUCKETS` |
| Storage | One directory per value | Fixed number of files; rows placed by hash(col) mod n |
| Best for | Low-cardinality filter columns (date, department) | High-cardinality join or sample keys (id) |
| Benefit | Skips whole directories | Bucket map joins, efficient sampling |

---

## Execution steps

### Google Colab

1. Open the notebook with the **Open in Colab** badge above.
2. **Runtime → Run all**.
3. Check that section 11 prints `RESULT: 13/13 checks passed.`

### 1-Click Windows Explorer Run

Double-click [RUN_PRACTICAL_5.bat](RUN_PRACTICAL_5.bat) inside `Practical-05-Hive-HiveQL-Analytics/` to execute `notebooks\Practical_5_BDFDS.ipynb` via `jupyter nbconvert --to notebook --execute --inplace` and keep the window open (`pause`).

### Local Jupyter

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1          # macOS/Linux: source .venv/bin/activate
pip install duckdb pandas numpy jupyter
jupyter notebook Practical-05-Hive-HiveQL-Analytics/notebooks/Practical_5_BDFDS.ipynb
```

Then **Run → Run All Cells**.

### Where the data is written

Section 1 uses the first writable directory in this list:

| Priority | Location | When |
|----------|----------|------|
| 1 | `$HIVEQL_DATA_DIR` | The environment variable is set |
| 2 | `/content` | Google Colab |
| 3 | Current working directory | Local Jupyter (the notebook's folder) |
| 4 | System temp directory | None of the above is writable |

It creates `hiveql_practical.duckdb` and `employees_by_department/` there. Both are generated files and safe to delete. Every cell can be re-run: tables use `CREATE OR REPLACE`, the partition folder is rebuilt, and re-running the connection cell closes the old connection first.

| Section | Content |
|---------|---------|
| 1. Setup | `%pip install duckdb`, choose the data directory, connect |
| 2. Dataset | 5,000 seeded employees → `employees` table |
| 3. Basic retrieval | `SELECT`, `WHERE`, `AND`, `ORDER BY`, `LIMIT` |
| 4. Aggregation | Aggregates, `GROUP BY`, `HAVING` |
| 5. `CASE WHEN` | Salary bands |
| 6. `JOIN` | `department_managers` dimension table |
| 7. Analysis | Top-10, by city, by department × city, experience > 10 |
| 8. Partitioning | Partition-column filter, `COPY … PARTITION_BY`, `hive_partitioning` read |
| 9. CTE + `JOIN` | Employees above their department's average |
| 10. Summary | Rows, departments, cities, per-department averages |
| 11. Verification | 13 dynamic checks |
| 12. Cleanup | Close the connection |

---

## Line-by-Line Explanation for Faculty

| SQL / Python Construct | What It Does Internally |
|---|---|
| `CREATE OR REPLACE TABLE employees AS SELECT * FROM df` | Registers the 5,000-row pandas DataFrame as a materialized DuckDB table (standing in for a Hive managed table). |
| `SELECT ... WHERE department = 'CSE' AND salary > 100000` | Row-level projection and filtering (`WHERE` executes before any grouping/aggregation). |
| `GROUP BY department` + `COUNT`, `MIN`, `MAX`, `ROUND(AVG(salary), 2)` | Partitions rows by department and computes partial + final aggregates (map-side combine + reduce in Hive). |
| `HAVING AVG(salary) > 80000` | Filters **groups** after `GROUP BY` (unlike `WHERE`, which filters individual rows before grouping). |
| `CASE WHEN salary < 60000 THEN 'Low' ... END` | Evaluates conditional row-by-row salary band classification (`Low` / `Medium` / `High`). |
| `employees e JOIN department_managers m ON e.department = m.department` | Equi-join between fact table (`employees`) and 6-row dimension table (`department_managers`, ideal for a Hive map-side join). |
| `WITH dept_avg AS (...) SELECT ... JOIN dept_avg` | Common Table Expression (CTE) computing per-department averages once, then joining back to find above-average earners. |
| `ORDER BY salary DESC LIMIT 10` | Global Top-N sort (single reducer in Hive when `LIMIT` is applied). |
| `COPY employees TO '...' (FORMAT PARQUET, PARTITION_BY (department))` | Writes Hive-style `department=<value>/data_0.parquet` directories, stripping the partition column from inside each Parquet file. |
| `read_parquet('.../department=*/*.parquet', hive_partitioning = true)` | Reads partitioned Parquet files and reconstructs `department` from directory names; `WHERE department = 'AI'` prunes all other folders. |

---

## Expected output

The data uses a fixed seed (`np.random.seed(42)`), so these values are identical on every run.

**Aggregate**

```text
total_employees  minimum_salary  maximum_salary  average_salary
           5000           30015          149982        89535.76
```

**Department summary**

```text
  department  employees  avg_salary
          AI        870    89273.43
         CSE        812    90846.01
Data Science        803    90286.07
         ECE        842    89005.29
     Finance        821    88939.38
          HR        852    88946.65
```

**Partition query** (`department=AI` only)

```text
department  employee_count  avg_salary
        AI             870    89273.43
```

**Final verification**

```text
===== FINAL VERIFICATION =====
 1. DuckDB database connection      : PASS  (/content/hiveql_practical.duckdb)
 2. Employee rows = 5,000           : PASS  (5000 rows)
 3. Departments = 6                 : PASS  (6: ['AI', 'CSE', 'Data Science', 'ECE', 'Finance', 'HR'])
 4. Cities = 5                      : PASS  (5: ['Ahmedabad', 'Delhi', 'Mumbai', 'Pune', 'Vadodara'])
 5. emp_id unique (1001-6000)       : PASS  (5000 unique ids, range 1001-6000)
 6. Aggregate functions             : PASS  (min 30015, max 149982, avg 89,535.76)
 7. GROUP BY department             : PASS  ({'AI': 870, 'CSE': 812, 'Data Science': 803, 'ECE': 842, 'Finance': 821, 'HR': 852})
 8. HAVING AVG(salary) > 80,000     : PASS  (6 departments with avg salary > 80,000)
 9. CASE WHEN salary bands          : PASS  ({'Medium': 1660, 'Low': 1281, 'High': 2059})
10. JOIN department_managers        : PASS  (5000 joined rows, 0 without a manager)
11. CTE + JOIN above dept average   : PASS  (2505 above dept average (pandas: 2505))
12. ORDER BY / Top-10               : PASS  (top salary 149,982)
13. Hive-style partitions           : PASS  (6 partitions, 5000 rows, AI partition 870)
==============================
RESULT: 13/13 checks passed.
Practical completed successfully.
```

Each check runs a SQL query and compares it with the same calculation in pandas on the source DataFrame. For example, check 11 counts employees above their department's average in both SQL and pandas, and checks 2–4 require exactly 5,000 rows, 6 departments and 5 cities. The path in check 1 shows wherever the database was created.

---

## Layout

```text
Practical-05-Hive-HiveQL-Analytics/
├── README.md
└── notebooks/
    └── Practical_5_BDFDS.ipynb
```

---

## Viva Q&A

**Q1. What is Hive, and how is HiveQL executed?**  
Hive is a data warehouse layer on Hadoop. HiveQL queries are parsed and optimised using table metadata from the **metastore**, then compiled into MapReduce, Tez or Spark jobs that read files on HDFS. Hive is **schema-on-read**: the schema is applied when data is read, not enforced when it is loaded.

**Q2. What is the difference between `WHERE` and `HAVING`?**  
`WHERE` filters individual rows **before** grouping and cannot use aggregates. `HAVING` filters groups **after** `GROUP BY`, so it can use aggregates such as `HAVING AVG(salary) > 80000`.

**Q3. What is partition pruning, and how do you choose a partition column?**  
With `PARTITIONED BY (department)`, each value is stored in its own directory, so `WHERE department = 'AI'` reads only `department=AI/` and skips the rest. Choose a **low-cardinality** column that queries filter on often (date, region, department). A high-cardinality column such as `emp_id` creates thousands of tiny files and overloads the NameNode and metastore.

**Q4. What is the difference between `ORDER BY`, `SORT BY`, `DISTRIBUTE BY` and `CLUSTER BY` in Hive?**  
`ORDER BY` gives a total order through a single reducer, so use it with `LIMIT` on large data. `SORT BY` sorts within each reducer only. `DISTRIBUTE BY col` sends rows with the same key to the same reducer. `CLUSTER BY col` is shorthand for `DISTRIBUTE BY col SORT BY col`.

**Q5. Why use a CTE, and what is a map-side join?**  
A CTE (`WITH dept_avg AS (…)`) names an intermediate result, so the query reads clearly and the department averages are defined once and joined back to each employee. A **map-side join** (`/*+ MAPJOIN(m) */`, or automatic via `hive.auto.convert.join`) loads a small table such as `department_managers` into memory on every mapper, which avoids a shuffle and reduce phase.

---

## References

- [Hive Language Manual](https://cwiki.apache.org/confluence/display/Hive/LanguageManual)
- [Hive DDL — Partitioned Tables](https://cwiki.apache.org/confluence/display/Hive/LanguageManual+DDL#LanguageManualDDL-PartitionedTables)
- [DuckDB — Hive Partitioning](https://duckdb.org/docs/data/partitioning/hive_partitioning)
