<p align="center">
  <a href="https://www.mongodb.com/docs/"><img src="https://img.shields.io/badge/MongoDB-8.0-47A248?logo=mongodb&logoColor=white" alt="MongoDB"></a>
  <a href="https://hbase.apache.org/"><img src="https://img.shields.io/badge/Apache%20HBase-2.5.11-D22128?logo=apache&logoColor=white" alt="Apache HBase"></a>
  <a href="https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-06-NoSQL-MongoDB-HBase/notebooks/Practical_6_BDFDS.ipynb"><img src="https://colab.research.google.com/assets/colab-badge.svg" alt="Open in Colab"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
</p>

<h1 align="center">Practical 06 — NoSQL Databases: MongoDB &amp; Apache HBase</h1>

<p align="center">
  End-to-end CRUD operations across a document store (<strong>MongoDB 8.0</strong> via <code>pymongo</code>) and a wide-column store (<strong>Apache HBase 2.5.11</strong> via HBase Shell).
</p>

<p align="center"><a href="../README.md">← Back to repository</a></p>

---

## Aim

Implement and verify idempotent **Create, Read, Update, and Delete (CRUD)** operations on two NoSQL databases:
1. **MongoDB** (`college_db.students` collection) using `pymongo` (`insert_one`, `insert_many`, `find`, `find_one`, `update_one`, `update_many`, `delete_one`, `delete_many`).
2. **Apache HBase** (`students_hbase` table, column family `info`) using HBase Shell (`create`, `put`, `get`, `scan`, `delete`, `deleteall`).

---

## MongoDB vs. Apache HBase Architecture

```text
MongoDB (Document Store)                     Apache HBase (Wide-Column Store)
────────────────────────                     ────────────────────────────────
Database -> Collection -> Document (BSON)    Namespace -> Table -> RowKey -> CF:Qualifier
Dynamic JSON-like documents, nested fields   Sorted key-value map: (RowKey, CF:Col, TS) -> Value
Primary + secondary B-tree indexes           RowKey lexicographical index (LSM-Tree + HFiles)
Replica Sets + Sharding (mongos)             HMaster + RegionServers + ZooKeeper + HDFS
```

| Dimension | MongoDB | Apache HBase |
|-----------|---------|--------------|
| **Data Model** | Document-oriented (BSON/JSON) | Wide-column (Column Family + Qualifier) |
| **Schema** | Schema-flexible per document | Column families fixed at creation; qualifiers dynamic |
| **Storage Engine** | WiredTiger (B-tree / cache) | LSM-Tree (MemStore -> HFile on HDFS/local FS) |
| **Querying** | Rich query language, secondary indexes, aggregation pipeline | Fast RowKey `get` / range `scan` (no native secondary indexes) |
| **Consistency (CAP)** | Tunable (CP by default with primary writes) | Strongly consistent per row (**CP**) via ZooKeeper + HMaster |
| **Best Fit** | Catalogs, user profiles, flexible JSON APIs | Time-series, IoT telemetry, sparse petabyte-scale tables |

---

## Execution Steps

### Google Colab (Recommended)

**1-Click Windows Explorer Launch:** Double-click [OPEN_PRACTICAL_6_COLAB.bat](OPEN_PRACTICAL_6_COLAB.bat) inside `Practical-06-NoSQL-MongoDB-HBase/` to open the notebook directly in Google Colab.

1. Open the notebook using the **Open in Colab** badge above (or [OPEN_PRACTICAL_6_COLAB.bat](OPEN_PRACTICAL_6_COLAB.bat)).
2. Run **Runtime → Run all** (Ubuntu container installs MongoDB 8.0, `pymongo`, OpenJDK 11, and HBase 2.5.11 in `/content`).
3. Confirm the final cell prints `RESULT: 9/9 checks passed.` and `Practical completed successfully.`

### Local Jupyter (Linux / WSL2)

> [!NOTE]
> The setup cells use `apt-get`, `systemd`-free `mongod --fork`, and `/content` paths tailored for Ubuntu/Colab. On local Linux or WSL2, run Jupyter with `sudo` or pre-install MongoDB 8.0 and HBase 2.5.11 and point `hbsh` / `/content` paths to your local directories.

```bash
pip install jupyter pymongo
jupyter notebook Practical-06-NoSQL-MongoDB-HBase/notebooks/Practical_6_BDFDS.ipynb
```

Then select **Run → Run All Cells**. Every CRUD cell is idempotent and safe to re-run.

---

## Line-by-Line Explanation for Faculty

| Operation / Command | What It Does Internally |
|---|---|
| `MongoClient("mongodb://127.0.0.1:27017/")` + `ping` | Opens a connection pool to `mongod` and verifies WiredTiger server readiness. |
| `students.create_index("student_id", unique=True)` | Builds a unique B-tree index on `student_id` to prevent duplicate student records. |
| `insert_one(...)` / `insert_many(...)` | Inserts BSON documents into `college_db.students` and returns acknowledged `_id`s. |
| `find({}, {"_id": 0})` / `find_one(...)` | Queries documents with projection (`_id: 0` hides ObjectId) and `$gte` range filter. |
| `update_one(..., {"$set": ...})` | Atomically updates matching fields in-place (`$set` is naturally idempotent). |
| `update_many(..., {"$inc": {"marks": 1}})` | Increments `marks` by `+1` across all matching `semester: 5` documents. |
| `delete_one(...)` / `delete_many(...)` | Removes documents matching exact key or `$lt` filter criteria. |
| `create 'students_hbase', 'info'` | Creates HBase table with column family `info` (physical storage unit in HFiles). |
| `put 'students_hbase', row, 'info:col', val` | Upserts a cell version keyed by `(RowKey, CF:Qualifier, Timestamp)`. |
| `get` / `scan` | `get` performs a point lookup by RowKey; `scan` streams sorted rows in lexicographical order. |
| `delete` / `deleteall` | `delete` tombstones one `CF:Qualifier` cell; `deleteall` tombstones the entire row. |

---

## Expected Outputs

- **MongoDB (`college_db.students`)**:
  - Inserts 3 students (`101` Aarav, `102` Diya, `103` Kabir) with a unique index on `student_id`.
  - Updates `103` (`marks: 88, city: "Vadodara"`), increments all `semester: 5` marks by `+1` (`101 -> 83`, `102 -> 92`, `103 -> 89`), and deletes `102`.
  - Remaining documents: `101` (`marks: 83`) and `103` (`marks: 89, city: "Vadodara"`).
- **Apache HBase (`students_hbase`)**:
  - Creates table `students_hbase` with column family `info`, inserts 3 rows (`101`, `102`, `103`).
  - Updates `103` `info:marks` to `88`, adds `info:city = Vadodara` to `101`, then deletes `info:city` from `101` and deletes row `102` via `deleteall`.
  - Final `scan` returns `2 row(s)` (`101` and `103`).
- **Final Verification**:
  ```text
  ===== FINAL VERIFICATION =====
   1. MongoDB server ping                    : PASS (ok=1)
   2. MongoDB remaining count = 2            : PASS (2 docs)
   3. MongoDB row 101 marks incremented      : PASS (marks=83)
   4. MongoDB row 103 updated & incremented  : PASS (marks=89, city=Vadodara)
   5. MongoDB row 102 deleted                : PASS (absent)
   6. HBase table scan = 2 rows              : PASS (2 row(s))
   7. HBase row 101 info:city deleted        : PASS (info:city absent)
   8. HBase row 102 deleted                  : PASS (row 102 absent)
   9. HBase row 103 marks = 88               : PASS (value=88)
  ==============================
  RESULT: 9/9 checks passed.
  Practical completed successfully.
  ```

---

## Layout

```text
Practical-06-NoSQL-MongoDB-HBase/
├── README.md
└── notebooks/
    └── Practical_6_BDFDS.ipynb
```

---

## Viva Q&A

**Q1. How does MongoDB's document model differ from HBase's wide-column model?**  
MongoDB stores self-describing BSON documents grouped into collections and supports nested arrays/objects and secondary indexes. HBase stores sparse, multidimensional sorted maps indexed by `(RowKey, ColumnFamily:Qualifier, Timestamp)` and optimizes for sequential row-key access rather than ad-hoc attribute queries.

**Q2. What is a Column Family in HBase, and why must it be defined at table creation?**  
A Column Family (e.g., `info`) groups related columns that are stored together in the same HFiles on disk and share compression, TTL, and block-cache settings. Because physical storage directories and RegionServer MemStores are allocated per Column Family, families are fixed in DDL while column qualifiers (`info:name`, `info:city`) can be added dynamically per row.

**Q3. Why are HBase `put` and `delete` operations naturally idempotent?**  
HBase writes are append-only cell versions keyed by `(RowKey, ColumnFamily:Qualifier, Timestamp)`. Repeating a `put` updates/overwrites the latest cell version with the same value, and repeating `delete` / `deleteall` writes a tombstone marker that leaves the cell/row absent.

**Q4. What is the difference between `delete` and `deleteall` in HBase Shell?**  
`delete 'table', 'row', 'cf:qualifier'` removes a specific column cell (or version) from a row, whereas `deleteall 'table', 'row'` deletes all column families and qualifiers for the entire row.

**Q5. When would you choose MongoDB over HBase (and vice versa)?**  
Choose **MongoDB** when you need rich ad-hoc queries, secondary indexes, and nested JSON documents for operational applications. Choose **HBase** when you need petabyte-scale horizontal writes, strict row-level consistency, and fast RowKey lookups/range scans (e.g., time-series or event logs).

