# Big Data Framework (`03023401PE02`) — Exam Cheatsheet

Quick-reference commands, 1-click launchers, Colab links, and 2-line viva summaries for all 10 practicals.

---

## Practical 01 — HDFS Operations (Local Windows Hadoop)

**1-Click:** Double-click [`Practical-01-HDFS-Operations/RUN_PRACTICAL_1.bat`](Practical-01-HDFS-Operations/RUN_PRACTICAL_1.bat) (opens `http://localhost:9870` on `11/11` PASS).

**Direct PowerShell / CMD:**

```powershell
# 1. Check / start HDFS daemons (avoid start-dfs.cmd Security Warning popups)
jps
hdfs namenode                                    # minimized / separate window if missing
hdfs datanode                                    # minimized / separate window if missing
hdfs dfsadmin -safemode get                      # wait for: Safe mode is OFF
hdfs dfsadmin -safemode leave                    # force-exit safe mode if stuck

# 2. HDFS CRUD operations (data/input.txt = "Hello Hadoop")
hdfs dfs -mkdir -p /lab1/input
hdfs dfs -put -f Practical-01-HDFS-Operations/data/input.txt /lab1/input/
hdfs dfs -ls /lab1/input
hdfs dfs -cat /lab1/input/input.txt
hdfs dfs -cp -f /lab1/input/input.txt /lab1/input/input_backup.txt
hdfs dfs -rm -f /lab1/input/backup.txt
hdfs dfs -mv /lab1/input/input_backup.txt /lab1/input/backup.txt
hdfs dfs -get -f /lab1/input/input.txt Practical-01-HDFS-Operations/data/downloaded_input.txt
```

- **Viva Summary:** NameNode stores namespace metadata and block locations in RAM (`FsImage` + `EditLog`); DataNodes store actual file blocks. `-mkdir`/`-ls`/`-mv` touch NameNode metadata only, while `-put`/`-cat`/`-cp`/`-get` stream DataNode blocks.

---

## Practical 02 — MapReduce WordCount (Local Windows Hadoop)

**1-Click:** Double-click [`Practical-02-MapReduce-WordCount/RUN_PRACTICAL_2.bat`](Practical-02-MapReduce-WordCount/RUN_PRACTICAL_2.bat) (`12/12` PASS).

**Direct PowerShell (from repo root):**

```powershell
# 1. Ensure NameNode + DataNode are up and safe mode is OFF
jps
hdfs dfsadmin -safemode leave                    # if NameNode is still in safe mode

# 2. Compile & package WordCount.jar
$cp = (& hadoop classpath 2>$null | Select-Object -Last 1)
New-Item -ItemType Directory -Force Practical-02-MapReduce-WordCount\build\classes | Out-Null
javac -classpath $cp -d Practical-02-MapReduce-WordCount\build\classes Practical-02-MapReduce-WordCount\src\WordCount.java
jar cf Practical-02-MapReduce-WordCount\WordCount.jar -C Practical-02-MapReduce-WordCount\build\classes .

# 3. Stage input & clear output (FileOutputFormat fails if output exists)
hdfs dfs -mkdir -p /lab2/input
hdfs dfs -put -f Practical-02-MapReduce-WordCount\data\input.txt /lab2/input/
hdfs dfs -rm -r -f -skipTrash /lab2/output

# 4. Windows fix: HADOOP_CLASSPATH + local mapred-site.xml (avoids Hadoop 3.4.0 RunJar NTFS POSIX error)
$env:HADOOP_CONF_DIR  = "$env:TEMP\lab2-hadoop-conf-local"   # contains mapreduce.framework.name=local
$env:HADOOP_CLASSPATH = (Resolve-Path Practical-02-MapReduce-WordCount\WordCount.jar).Path
hadoop WordCount /lab2/input /lab2/output

# 5. Inspect output (Expected: Big 2, Data 2, Hadoop 2, Hello 2)
hdfs dfs -ls /lab2/output
hdfs dfs -cat /lab2/output/part-r-00000
```

- **Viva Summary:** `TokenizerMapper` emits `(word, 1)` Writables (`Text`, `IntWritable`); Shuffle & Sort groups and sorts keys lexicographically; `IntSumReducer` sums counts into `/lab2/output/part-r-00000` with a `_SUCCESS` marker. On Windows, putting `WordCount.jar` on `HADOOP_CLASSPATH` with `hadoop WordCount` bypasses `RunJar`'s NTFS POSIX permission crash.

---

## Practicals 03–10 (Google Colab / Local Jupyter)

| # | Practical | 1-Click Colab Launcher | Direct Google Colab Link |
|---|-----------|------------------------|--------------------------|
| 03 | Kafka + Spark Streaming | [`OPEN_PRACTICAL_3_COLAB.bat`](Practical-03-Kafka-Spark-Streaming/OPEN_PRACTICAL_3_COLAB.bat) | https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-03-Kafka-Spark-Streaming/notebooks/Practical_3_BDFDS.ipynb |
| 04 | Apache Pig Analytics | [`OPEN_PRACTICAL_4_COLAB.bat`](Practical-04-Apache-Pig-Analytics/OPEN_PRACTICAL_4_COLAB.bat) | https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-04-Apache-Pig-Analytics/notebooks/Practical_4_BDFDS.ipynb |
| 05 | HiveQL Analytics | [`OPEN_PRACTICAL_5_COLAB.bat`](Practical-05-Hive-HiveQL-Analytics/OPEN_PRACTICAL_5_COLAB.bat) · [`RUN_PRACTICAL_5.bat`](Practical-05-Hive-HiveQL-Analytics/RUN_PRACTICAL_5.bat) | https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-05-Hive-HiveQL-Analytics/notebooks/Practical_5_BDFDS.ipynb |
| 06 | NoSQL: MongoDB & HBase | [`OPEN_PRACTICAL_6_COLAB.bat`](Practical-06-NoSQL-MongoDB-HBase/OPEN_PRACTICAL_6_COLAB.bat) | https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-06-NoSQL-MongoDB-HBase/notebooks/Practical_6_BDFDS.ipynb |
| 07 | Spark MLlib Pipeline | [`OPEN_PRACTICAL_7_COLAB.bat`](Practical-07-Spark-MLlib/OPEN_PRACTICAL_7_COLAB.bat) | https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-07-Spark-MLlib/notebooks/Practical_7_BDFDS.ipynb |
| 08 | Recommendation System | [`OPEN_PRACTICAL_8_COLAB.bat`](Practical-08-Recommendation-System-Mahout/OPEN_PRACTICAL_8_COLAB.bat) · [`RUN_PRACTICAL_8.bat`](Practical-08-Recommendation-System-Mahout/RUN_PRACTICAL_8.bat) | https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-08-Recommendation-System-Mahout/notebooks/Practical_8_BDFDS.ipynb |
| 09 | Twitter Sentiment (Spark) | [`OPEN_PRACTICAL_9_COLAB.bat`](Practical-09-Twitter-Sentiment-Spark/OPEN_PRACTICAL_9_COLAB.bat) | https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-09-Twitter-Sentiment-Spark/notebooks/Practical_9_BDFDS.ipynb |
| 10 | Federated Learning (Edge) | [`OPEN_PRACTICAL_10_COLAB.bat`](Practical-10-Federated-Learning-Edge/OPEN_PRACTICAL_10_COLAB.bat) · [`RUN_PRACTICAL_10.bat`](Practical-10-Federated-Learning-Edge/RUN_PRACTICAL_10.bat) | https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-10-Federated-Learning-Edge/notebooks/Practical_10_BDFDS.ipynb |

### 2-Line Viva Summaries (Practicals 03–10)

- **Practical 03 (Kafka + Spark Streaming):** Runs Kafka 3.4.0 in KRaft mode (no ZooKeeper), publishes 40 JSON sensor events via `KafkaProducer`, and aggregates per-device averages in Spark Structured Streaming using `from_json`, a 5s watermark, and 10s tumbling windows (`11/11` checks).
- **Practical 04 (Apache Pig):** Executes a two-stage Pig Latin pipeline (`-x local`): `preprocess.pig` cleans `students.csv` (`TRIM`, `UPPER`, `FILTER`, `DISTINCT`), and `analytics.pig` computes per-department `COUNT`/`AVG`/`MIN`/`MAX` sorted by `avg_marks DESC` (`9/9` checks).
- **Practical 05 (HiveQL Analytics):** Runs HiveQL analytics over 5,000 synthetic employees in DuckDB (`WHERE`, `GROUP BY`/`HAVING`, `CASE WHEN`, dimension `JOIN`, `WITH dept_avg` CTE) and demonstrates Hive-style `PARTITION_BY (department)` Parquet pruning (`13/13` checks).
- **Practical 06 (NoSQL: MongoDB & HBase):** Demonstrates idempotent document CRUD in MongoDB 8.0 (`pymongo`: `insert_one`, `insert_many`, `$set`, `$inc`, `delete_one`/`many`) and wide-column CRUD in standalone HBase 2.5.11 (`create`, `put`, `get`, `scan`, `delete`, `deleteall`) (`9/9` checks).
- **Practical 07 (Spark MLlib Pipeline):** Builds a 3-stage `pyspark.ml.Pipeline` (`VectorAssembler` → `StandardScaler` → `RandomForestClassifier` with 100 trees) on the 569x30 Breast Cancer Spark DataFrame, evaluating `AUC-ROC`, `Accuracy`, and `F1` before calling `spark.stop()` (`9/9` checks).
- **Practical 08 (Recommendation System / Mahout):** Implements Item-Based Collaborative Filtering (`5x4` user-item matrix → `4x4` symmetric cosine similarity → similarity-weighted score prediction) returning unseen Top-N recommendations (`U1 -> Movie_D`, `3.0456`, `8/8` checks).
- **Practical 09 (Twitter Sentiment / Spark):** Cleans 36 labeled tweets in Spark SQL and trains a 5-stage `pyspark.ml.Pipeline` (`RegexTokenizer` → `StopWordsRemover` → `HashingTF` → `IDF` → `LogisticRegression`) for 3-class sentiment (`Negative`/`Neutral`/`Positive`, `8/8` checks).
- **Practical 10 (Federated Learning / Edge):** Simulates 5 rounds of sample-weighted FedAvg (`SGDClassifier`) across 3 edge clients (`142` rows each) with `0` raw records exchanged, achieving `97.90%` accuracy (`0.0885 -> 0.0697` log-loss) vs. `98.60%` centralized (`8/8` checks).
