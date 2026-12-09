<p align="center">
  <a href="https://pig.apache.org/docs/r0.17.0/"><img src="https://img.shields.io/badge/Apache%20Pig-0.17.0-pink?logo=apache&logoColor=white" alt="Apache Pig 0.17.0"></a>
  <a href="https://openjdk.org/projects/jdk8/"><img src="https://img.shields.io/badge/Java-8-red?logo=openjdk&logoColor=white" alt="Java 8"></a>
  <a href="https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-04-Apache-Pig-Analytics/notebooks/Practical_4_BDFDS.ipynb"><img src="https://colab.research.google.com/assets/colab-badge.svg" alt="Open in Colab"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
</p>

<h1 align="center">Practical 04 — Data Cleaning and Analytics with Apache Pig</h1>

<p align="center">
  Clean a raw student CSV with Pig Latin, then compute department-wise statistics.<br>
  Runs in Pig local mode on Google Colab; no Hadoop cluster required.
</p>

<p align="center"><a href="../README.md">← Back to repository</a></p>

---

## Aim

Use Apache Pig to build a two-stage ETL pipeline:

1. `preprocess.pig` loads `students.csv`, removes incomplete or invalid records and duplicates, and writes `clean_output/`.
2. `analytics.pig` groups the cleaned records by department and writes the student count and average, minimum and maximum marks to `analytics_output/`.

**Outcomes**

- Pig Latin relational operators: `LOAD`, `FOREACH … GENERATE`, `FILTER`, `DISTINCT`, `GROUP`, `ORDER`, `STORE`
- Built-in functions: `TRIM`, `UPPER`, `MATCHES`, `COUNT`, `AVG`, `ROUND_TO`, `MIN`, `MAX`
- Pig local mode (`-x local`) vs MapReduce mode
- Re-runnable scripts (`rmf` before `STORE`)

---

## Pig Latin dataflow

```mermaid
flowchart LR
  A[("students.csv\n8 raw rows")]
  subgraph P1["preprocess.pig"]
    L1["LOAD\n(all chararray)"] --> N["FOREACH\nTRIM / UPPER(dept)"] --> F["FILTER\nMATCHES '[0-9]+'\nnon-empty fields"] --> C["FOREACH\n(int) casts"] --> R["FILTER\n0 ≤ marks ≤ 100"] --> D["DISTINCT"]
  end
  B[("clean_output/\npart-r-00000")]
  subgraph P2["analytics.pig"]
    L2["LOAD\n(typed schema)"] --> G["GROUP BY dept"] --> S["FOREACH\nCOUNT · ROUND_TO(AVG,2)\nMIN · MAX"] --> O["ORDER BY\navg_marks DESC,\ndepartment ASC"]
  end
  E[("analytics_output/\npart-r-00000")]
  A --> L1
  D -->|STORE| B --> L2
  O -->|STORE| E
```

| Script | Relation | Operation |
|--------|----------|-----------|
| `preprocess.pig` | `raw_data` | `LOAD 'students.csv' USING PigStorage(',')`, every field `chararray` so invalid values can be checked before casting |
| | `normalised` | `TRIM` every field; `UPPER(TRIM(dept))` |
| | `complete` | Keep rows whose `roll_no` and `marks` match `'[0-9]+'` and whose `name` and `dept` are non-empty. This drops a header row and blank or non-numeric values. |
| | `typed` → `valid` | Cast `roll_no` and `marks` to `int`; keep `0 ≤ marks ≤ 100` |
| | `clean_data` | `DISTINCT` removes exact duplicate records |
| `analytics.pig` | `grouped_by_dept` | `GROUP clean_data BY dept` → `(group, {bag of records})` |
| | `dept_stats` | `COUNT`, `ROUND_TO(AVG(marks), 2)`, `MIN`, `MAX` |
| | `sorted_stats` | `ORDER BY avg_marks DESC, department ASC` (deterministic order when averages tie) |

Both scripts start with `SET default_parallel 1;` (a single `part-r-00000`) and with `rmf <output_dir>`, because `STORE` fails when the output directory already exists.

---

## Run on Google Colab

> [!IMPORTANT]
> Run this notebook on **Google Colab (Linux)**. It uses `apt-get`, Pig's bash launcher (`bin/pig`) and `/content` paths. Pig 0.17.0 also needs **Java 8**, which the notebook installs.

**1-Click Windows Explorer Launch:** Double-click [OPEN_PRACTICAL_4_COLAB.bat](OPEN_PRACTICAL_4_COLAB.bat) inside `Practical-04-Apache-Pig-Analytics/` to open the notebook directly in Google Colab.

1. Open the notebook with the **Open in Colab** badge above (or [OPEN_PRACTICAL_4_COLAB.bat](OPEN_PRACTICAL_4_COLAB.bat)), or upload [`notebooks/Practical_4_BDFDS.ipynb`](notebooks/Practical_4_BDFDS.ipynb).
2. **Runtime → Run all**. Every cell can be re-run.
3. Check that section 6 prints `RESULT: 9/9 checks passed.`

| Section | Stage |
|---------|-------|
| 1. Install Java 8 | OpenJDK 8; `JAVA_HOME` and `PATH` |
| 2. Install Apache Pig | Download Pig 0.17.0 once; `PIG_HOME`; `run_pig()` helper (full log saved to `<script>.log`, summary printed) |
| 3. Raw dataset | `%%writefile students.csv` |
| 4. Preprocessing | `%%writefile preprocess.pig`, `run_pig("preprocess.pig")`, show `clean_output/part-r-00000` |
| 5. Department analytics | `%%writefile analytics.pig`, `run_pig("analytics.pig")`, show `analytics_output/part-r-00000` |
| 6. Final verification | 9 dynamic checks (below) |
| 7. Download (optional) | `files.download("analytics_output/part-r-00000")` |

<details>
<summary><b>Click to expand: troubleshooting</b></summary>

| Symptom | Fix |
|---------|-----|
| `Output Location Validation Failed ... already exists` | You are running an old script without `rmf`. Re-run the `%%writefile` cell first. |
| `java.lang.UnsupportedClassVersionError` or Pig startup errors | Pig 0.17.0 needs Java 8. Re-run section 1 and check `java -version` shows `1.8`. |
| `pig: command not found` | Re-run section 2; it sets `PIG_HOME` and `PATH` for the Python process. |
| A `run_pig` cell fails | It prints the last 25 log lines; the full log is in `/content/preprocess.log` or `/content/analytics.log`. |

</details>

---

## Line-by-Line Explanation for Faculty

| Operator / Command / Flag | What It Does Internally |
|---|---|
| `SET default_parallel 1;` | Forces 1 reducer so Pig writes a single consolidated `part-r-00000` output file instead of multiple shards. |
| `rmf clean_output;` / `rmf analytics_output;` | Deletes any existing output directory without failing if absent, keeping `STORE` idempotent on re-runs. |
| `LOAD '...' USING PigStorage(',') AS (...)` | Reads comma-delimited records into a relation; `preprocess.pig` loads fields as `chararray` so bad values are caught before `(int)` casting. |
| `FOREACH ... GENERATE TRIM(...), UPPER(...)` | Applies row-wise projection and string normalization (`TRIM` strips whitespace, `UPPER` standardizes department names). |
| `FILTER ... BY ... MATCHES '[0-9]+'` | Drops header, blank, or non-numeric rows before casting `roll_no` and `marks` to `(int)` and enforcing `0 <= marks <= 100`. |
| `DISTINCT` | Eliminates exact duplicate tuples across all columns. |
| `GROUP clean_data BY dept` | Groups records by department into `(group, {bag_of_tuples})` for bag-level aggregation. |
| `COUNT(clean_data)`, `AVG(...)`, `ROUND_TO(..., 2)`, `MIN`, `MAX` | Computes per-department student count and marks summary over each department's bag. |
| `ORDER dept_stats BY avg_marks DESC, department ASC` | Sorts final department rows by highest average marks, breaking ties alphabetically. |
| `STORE ... INTO '...' USING PigStorage(',')` | Materializes the final relation as CSV `part-r-00000` + `_SUCCESS` under the target directory. |
| `pig -x local -f <script.pig>` | Runs Pig in single-JVM local mode on the local filesystem (no HDFS/YARN cluster required). |

---

## Expected output

`preprocess.pig` reads 8 records and stores 6. Rows 103 (Ravi) and 107 (Neha) are dropped because they have no marks:

```text
Successfully read 8 records from: "file:///content/students.csv"
Successfully stored 6 records in: "file:///content/clean_output"
```

`clean_output/part-r-00000`:

```text
101,Amit,CS,78
102,Priya,IT,85
104,Sneha,ECE,91
105,Karan,IT,67
106,Amit,CS,78
108,Vikram,IT,55
```

`analytics_output/part-r-00000` (`department,num_students,avg_marks,min_marks,max_marks`):

```text
ECE,1,91.0,91,91
CS,2,78.0,78,78
IT,3,69.0,55,85
```

Final verification:

```text
===== FINAL VERIFICATION =====
1. Java 8 runtime                                 : PASS  (openjdk version "1.8.0_...")
2. Apache Pig 0.17.0                              : PASS  (Apache Pig version 0.17.0 (r1797386))
3. clean_output/part-r-00000 non-empty            : PASS  (96 bytes)
4. analytics_output/part-r-00000 non-empty        : PASS  (49 bytes)
5. Clean records are valid                        : PASS  (6 rows, 0 invalid)
6. Clean records are unique                       : PASS  (6 rows, 0 duplicates)
7. Cleaning matches reference                     : PASS  (Pig 6 rows vs reference 6 rows)
8. Dept stats match clean data                    : PASS  (departments = ['CS', 'ECE', 'IT'])
9. Sorted by avg_marks DESC                       : PASS  (ECE(91.0) > CS(78.0) > IT(69.0))
==============================
RESULT: 9/9 checks passed.
Practical completed successfully.
```

Check 7 applies the same cleaning rules in plain Python and compares the result with Pig's output. Check 8 recomputes count, average, minimum and maximum per department from `clean_output`.

> [!NOTE]
> Rows 101 and 106 (Amit, CS, 78) are both kept, because their roll numbers differ and `DISTINCT` only removes rows that are identical in every field. To treat them as one student, deduplicate on `(name, dept, marks)` instead.

---

## Layout

```text
Practical-04-Apache-Pig-Analytics/
├── README.md
└── notebooks/
    └── Practical_4_BDFDS.ipynb   # writes students.csv, preprocess.pig, analytics.pig at runtime
```

---

## Viva Q&A

**Q1. What is Apache Pig, and how does it relate to MapReduce?**  
Pig is a high-level dataflow platform on Hadoop. Scripts written in **Pig Latin** are compiled into a logical plan, optimised, and executed as MapReduce (or Tez/Spark) jobs, so you write a few lines instead of Java mappers and reducers. `-x local` runs in a single JVM on the local file system; `-x mapreduce` runs on a Hadoop cluster against HDFS.

**Q2. Why load every field as `chararray` in `preprocess.pig`?**  
If a field is declared `int`, Pig silently turns a bad value (blank, `N/A`, a header) into `NULL` during the load. Loading as text lets the script `TRIM` and validate each value with `MATCHES '[0-9]+'` before casting, so the cleaning rules are explicit.

**Q3. What does `GROUP clean_data BY dept` produce?**  
One tuple per department: `(group, clean_data)`, where `group` is the department value and `clean_data` is a **bag** of all records for that department. Aggregate functions such as `COUNT(clean_data)` and `AVG(clean_data.marks)` then run over each bag.

**Q4. What is the difference between `DISTINCT` and `GROUP` for removing duplicates?**  
`DISTINCT` removes tuples that are identical in **every** field, which is why rows 101 and 106 both survive. To deduplicate on a subset of fields, `GROUP` by those fields and keep one record per group, for example with `LIMIT` inside a nested `FOREACH`.

**Q5. Why does each script start with `rmf`, and why `SET default_parallel 1`?**  
`STORE` refuses to write into an existing directory, so `rmf` (remove if it exists, with no error if it is absent) makes the scripts re-runnable. `default_parallel 1` uses a single reducer, so each output is one sorted `part-r-00000` file.

---

## References

- [Pig Latin Basics (0.17.0)](https://pig.apache.org/docs/r0.17.0/basic.html)
- [Pig Built-in Functions (0.17.0)](https://pig.apache.org/docs/r0.17.0/func.html)
- [Pig Shell and Utility Commands — `rmf`](https://pig.apache.org/docs/r0.17.0/cmds.html)
