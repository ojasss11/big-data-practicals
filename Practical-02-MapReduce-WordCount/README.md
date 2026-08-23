# Practical 02 — MapReduce WordCount

[![Hadoop](https://img.shields.io/badge/Hadoop-MapReduce-yellow?logo=apachehadoop&logoColor=white)](https://hadoop.apache.org/docs/stable/hadoop-mapreduce-client/hadoop-mapreduce-client-core/MapReduceTutorial.html)
[![YARN](https://img.shields.io/badge/Resource_Manager-YARN-orange)](https://hadoop.apache.org/docs/stable/hadoop-yarn/hadoop-yarn-site/YARN.html)
[![Course](https://img.shields.io/badge/Course-03023401PE02-informational)](#)

> Classic **WordCount** on Hadoop MapReduce: tokenize lines, emit `(word, 1)`, shuffle by key, and sum counts in the reducer. Output lands in HDFS as `part-r-00000` plus `_SUCCESS`.

---

## 1. Aim

To implement, compile, package, and run a MapReduce **WordCount** job on a local Hadoop cluster: upload input to HDFS, submit the JAR via `hadoop jar`, and verify word frequencies in `/lab2/output`.

**Learning outcomes**

- Explain the **Map → Shuffle/Sort → Reduce** pipeline.
- Walk through `TokenizerMapper` and `IntSumReducer` (Hadoop `Writable` types).
- Relate YARN daemons (**ResourceManager**, **NodeManager**) to job execution.
- Interpret `_SUCCESS` and `part-r-*` output files.

---

## 2. Architecture

### 2.1 YARN (execution) and HDFS (storage)

MapReduce **2.x+** does not run as a JobTracker/TaskTracker pair. **YARN** allocates containers; HDFS stores input splits and reducer output.

```
  ┌──────────────┐     submit JAR + paths      ┌─────────────────────┐
  │    Client    │ ──────────────────────────► │  ResourceManager    │
  │ hadoop jar   │                             │  (YARN scheduler)   │
  └──────────────┘                             └──────────┬──────────┘
                                                          │ ApplicationMaster
                                                          ▼
                                               ┌─────────────────────┐
                                               │    NodeManager(s)   │
                                               │  map / reduce tasks │
                                               └──────────┬──────────┘
                                                          │ read / write
                                               ┌──────────▼──────────┐
                                               │        HDFS         │
                                               │  /lab2/input        │
                                               │  /lab2/output       │
                                               └─────────────────────┘
```

| Daemon | Typical `jps` name | Role |
|--------|--------------------|------|
| NameNode / DataNode | HDFS | Input files and `part-r-*` output |
| ResourceManager | YARN | Accepts the application, schedules resources |
| NodeManager | YARN | Launches mapper/reducer JVMs |
| (Optional) SecondaryNameNode | HDFS checkpoint | Not required to run WordCount |

On a **pseudo-distributed Windows** lab you may start DFS with `start-dfs.cmd` and YARN with `start-yarn.cmd`. Capture `jps` showing YARN daemons as `01_yarn_daemons.png` and a full cluster `jps` as `02_hadoop_cluster_daemons.png` if those screenshots are added later.

### 2.2 MapReduce pipeline

```
  Input split (one or more lines)
           │
           ▼
  ┌─────────────────────┐
  │ TokenizerMapper     │  (word, 1), (word, 1), …
  └──────────┬──────────┘
             │ shuffle + sort by Text key
             ▼
  ┌─────────────────────┐
  │ IntSumReducer       │  (word, sum)
  └──────────┬──────────┘
             ▼
      part-r-00000
```

1. **InputFormat** (`TextInputFormat` by default) splits files into **input splits** and presents each line as `(LongWritable offset, Text line)`.
2. **Map** tokenizes the line and writes `(Text word, IntWritable 1)`.
3. **Shuffle/sort** groups all values for the same word onto one reducer.
4. **Reduce** sums the `1`s and writes `(word, count)`.
5. **OutputFormat** writes `part-r-00000` (one file per reducer; default one reducer → one part file) and a zero-byte **`_SUCCESS`** marker.

---

## 3. Dataset

Local file: `data/input.txt`

```text
Hello Hadoop
Hello Big Data
Hadoop Big Data
```

| Token | Count |
|-------|-------|
| Big | 2 |
| Data | 2 |
| Hadoop | 2 |
| Hello | 2 |

HDFS locations used in this lab: `/lab2/input`, `/lab2/output`.

---

## 4. Code walkthrough

Source: [`src/WordCount.java`](src/WordCount.java)

### 4.1 `TokenizerMapper`

```15:31:Practical-02-MapReduce-WordCount/src/WordCount.java
  public static class TokenizerMapper
       extends Mapper<Object, Text, Text, IntWritable> {

    private final static IntWritable one = new IntWritable(1);
    private Text word = new Text();

    public void map(Object key, Text value, Context context
                    ) throws IOException, InterruptedException {
      String[] tokens = value.toString().split("\\s+");
      for (String token : tokens) {
        if (token.isEmpty()) {
          continue;
        }
        word.set(token);
        context.write(word, one);
      }
    }
  }
```

| Detail | Explanation |
|--------|-------------|
| Generic types | `Mapper<IN_KEY, IN_VAL, OUT_KEY, OUT_VAL>` → input key unused (`Object`), input value is the line (`Text`), output is `(Text, IntWritable)`. |
| Reused `Writable`s | `one` and `word` are instance fields. Hadoop serializes on `context.write`; mutating the same objects is the standard performance pattern. |
| Tokenization | `split("\\s+")` splits on one or more whitespace characters. Empty tokens from leading/trailing space are skipped. |
| Case | Tokens are **case-sensitive**. `Hello` and `hello` would be different keys. This dataset uses title case only. |
| Punctuation | No stemming or punctuation stripping. `Hadoop,` would be a distinct token. |

For line `Hello Hadoop` the mapper emits:

```text
(Hello, 1)
(Hadoop, 1)
```

### 4.2 `IntSumReducer`

```34:48:Practical-02-MapReduce-WordCount/src/WordCount.java
  public static class IntSumReducer
       extends Reducer<Text, IntWritable, Text, IntWritable> {

    private IntWritable result = new IntWritable();

    public void reduce(Text key, Iterable<IntWritable> values,
                       Context context
                       ) throws IOException, InterruptedException {
      int sum = 0;
      for (IntWritable val : values) {
        sum += val.get();
      }
      result.set(sum);
      context.write(key, result);
    }
  }
```

| Detail | Explanation |
|--------|-------------|
| Input | After shuffle, `key` is one distinct word; `values` is an iterator of all `1`s (and any combiner output) for that word. |
| `val.get()` | `IntWritable` is not a Java `Integer`; `.get()` extracts the primitive `int`. |
| Combiner | This class is **associative and commutative**, so it *could* be set as combiner (`job.setCombinerClass(IntSumReducer.class)`) to pre-sum on the map side. This lab’s `main` does not set a combiner. |
| Output | One record per unique word: `(key, total count)`. |

### 4.3 Driver (`main`)

```51:62:Practical-02-MapReduce-WordCount/src/WordCount.java
  public static void main(String[] args) throws Exception {
    Configuration conf = new Configuration();
    Job job = Job.getInstance(conf, "Word Count");
    job.setJarByClass(WordCount.class);
    job.setMapperClass(TokenizerMapper.class);
    job.setReducerClass(IntSumReducer.class);
    job.setOutputKeyClass(Text.class);
    job.setOutputValueClass(IntWritable.class);
    FileInputFormat.addInputPath(job, new Path(args[0]));
    FileOutputFormat.setOutputPath(job, new Path(args[1]));
    System.exit(job.waitForCompletion(true) ? 0 : 1);
  }
```

- `args[0]` — HDFS (or local) **input** directory.  
- `args[1]` — **output** directory; it **must not exist** or the job fails.  
- `setJarByClass` lets Hadoop ship this class’s JAR to task JVMs.  
- Map output types default to the job output types here (`Text`, `IntWritable`). If they differed, you would call `setMapOutputKeyClass` / `setMapOutputValueClass`.

---

## 5. Step-by-step commands

Adjust `HADOOP_HOME` if your install path differs. Compile against Hadoop’s classpath.

### 5.1 Start services

```powershell
jps
start-dfs.cmd
start-yarn.cmd   # if YARN is used on this install
jps
```

**Expected `jps` (full cluster):** `NameNode`, `DataNode`, `ResourceManager`, `NodeManager` (plus `Jps`).

### 5.2 Stage input on HDFS

```powershell
hdfs dfs -mkdir -p /lab2/input
hdfs dfs -put -f "C:/hadoop/big-data-practicals/Practical-02-MapReduce-WordCount/data/input.txt" /lab2/input/
hdfs dfs -cat /lab2/input/input.txt
```

### 5.3 Compile and package

From `Practical-02-MapReduce-WordCount` (example using Hadoop classpath on Windows):

```powershell
cd C:\hadoop\big-data-practicals\Practical-02-MapReduce-WordCount
$cp = "$env:HADOOP_HOME\share\hadoop\common\*;$env:HADOOP_HOME\share\hadoop\common\lib\*;$env:HADOOP_HOME\share\hadoop\mapreduce\*;$env:HADOOP_HOME\share\hadoop\mapreduce\lib\*"
javac -classpath $cp -d src src\WordCount.java
jar cvf WordCount.jar -C src .
```

> Compiled `.class` files and `*.jar` are gitignored at the repo root. Rebuild locally before each run if they were cleaned.

### 5.4 Run the job

Remove a previous output directory first (MapReduce refuses a non-empty existing output path):

```powershell
hdfs dfs -rm -r -f /lab2/output
hadoop jar "C:/hadoop/big-data-practicals/Practical-02-MapReduce-WordCount/WordCount.jar" WordCount /lab2/input /lab2/output
```

### 5.5 Inspect output

```powershell
hdfs dfs -ls /lab2/output
hdfs dfs -cat /lab2/output/part-r-00000
```

**Expected `ls`:** `_SUCCESS` (0 bytes) and `part-r-00000`.

**Actual (this lab, 2026-08-21 11:16):**

```text
Found 2 items
_SUCCESS          0 bytes
part-r-00000     30 bytes
```

**Expected / actual counts:**

```text
Big     2
Data    2
Hadoop  2
Hello   2
```

![MapReduce WordCount output](screenshots/03_mapreduce_wordcount_output.png)

*Figure 1 — `hdfs dfs -ls /lab2/output` and `cat` of `part-r-00000`.*

Recommended additional captures (add to `screenshots/` when available):

| File | Content |
|------|---------|
| `01_yarn_daemons.png` | `jps` after `start-yarn.cmd` (ResourceManager, NodeManager) |
| `02_hadoop_cluster_daemons.png` | Combined HDFS + YARN `jps` |

---

## 6. Expected vs actual outputs (summary)

| Check | Expected | Actual |
|-------|----------|--------|
| Input lines | 3 lines, 8 tokens | Matches `data/input.txt` |
| Unique keys | `Big`, `Data`, `Hadoop`, `Hello` | Same four keys |
| Counts | All `2` | All `2` |
| Output files | `_SUCCESS` + `part-r-00000` | Both present; part file 30 bytes |
| Job success | Exit code 0, `_SUCCESS` | `_SUCCESS` listed |

Keys are sorted lexicographically (`Big`, `Data`, `Hadoop`, `Hello`) because the shuffle sorts `Text` keys.

---

## 7. Folder layout (this practical)

```text
Practical-02-MapReduce-WordCount/
├── README.md
├── WordCount.jar          # generated; ignored by git
├── data/
│   └── input.txt
├── screenshots/
│   └── 03_mapreduce_wordcount_output.png
├── scripts/
└── src/
    └── WordCount.java     # (.class files ignored)
```

---

## 8. Viva voce — Q&A

**Q1. What is MapReduce?**  
A programming model: **map** transforms records into key/value pairs; **reduce** aggregates all values for each key after a distributed **shuffle/sort**.

**Q2. Why `Text` and `IntWritable` instead of `String` and `Integer`?**  
Hadoop serializes **Writables** across the network and to disk. They are compact and reusable; Java wrappers are not the MapReduce wire format.

**Q3. What is the input key to `map` for TextInputFormat?**  
The **byte offset** of the line in the split (`LongWritable`). WordCount ignores it (`Object key`).

**Q4. What does the shuffle phase do?**  
It partitions map output by key, transfers partitions to reducers, and **sorts** so each reducer sees keys grouped together.

**Q5. What is a combiner?**  
An optional mini-reducer on the map side. For WordCount, summing locally cuts network traffic. It must be correct for partial aggregates (sum is).

**Q6. Why must the output directory not exist?**  
`FileOutputFormat` treats an existing path as a safety check so a job does not overwrite previous results by accident.

**Q7. What is `_SUCCESS`?**  
A zero-byte flag written when the job commits successfully. Downstream tools (Hive, Spark, workflows) often wait for this file.

**Q8. What does `part-r-00000` mean?**  
Reducer output, partition `0`. With `N` reducers you get `part-r-00000` … `part-r-0000(N-1)`. Map-only jobs use `part-m-*`.

**Q9. Difference between HDFS and MapReduce?**  
HDFS is **storage**. MapReduce is **compute**. Jobs usually read/write HDFS but can use other filesystems.

**Q10. Role of ResourceManager vs NodeManager?**  
RM is the cluster-wide scheduler. NM runs on worker nodes and launches containers (map/reduce tasks).

**Q11. What is an ApplicationMaster?**  
Per-application YARN process that negotiates containers and monitors tasks for that job.

**Q12. How many reducers ran in this lab?**  
Default is typically **one**, hence a single `part-r-00000`.

**Q13. Is WordCount case-sensitive here?**  
Yes. The mapper does not lowercase tokens.

**Q14. What happens if two mappers process the same word?**  
Each emits `(word, 1)`. Shuffle groups them; the reducer sums all ones.

**Q15. Can you run this without YARN?**  
Hadoop can run MapReduce in **local** mode (in-process) for debugging. A real cluster uses YARN.

**Q16. Why reuse `Text word` instead of `new Text()` every time?**  
Object allocation per token is expensive at scale. Hadoop copies data at write time, so reuse is safe and idiomatic.

**Q17. What is speculative execution?**  
YARN/MapReduce may start a duplicate task if one is slow; the first to finish wins. Useful on heterogeneous clusters.

**Q18. How would you count only unique documents per word (document frequency)?**  
Change the value type and aggregation (e.g. emit document IDs and use a set in the reducer)—not a simple `IntSumReducer`.

**Q19. Compile error `package org.apache.hadoop does not exist`?**  
`javac` classpath must include Hadoop `common` and `mapreduce` JARs (see §5.3).

**Q20. Job failed with “Output directory already exists”?**  
`hdfs dfs -rm -r /lab2/output` then resubmit.

**Q21. Why are keys sorted in the output?**  
Reducer input is sorted by key. With one reducer, the part file is globally sorted.

**Q22. What is the difference between this WordCount and Spark’s `reduceByKey`?**  
Same logical pattern; Spark keeps data in memory/RDD/DataFrame and uses a different runtime. Hadoop MapReduce writes shuffle to disk between stages.

---

## 9. References

- [MapReduce Tutorial](https://hadoop.apache.org/docs/stable/hadoop-mapreduce-client/hadoop-mapreduce-client-core/MapReduceTutorial.html)
- [YARN Architecture](https://hadoop.apache.org/docs/stable/hadoop-yarn/hadoop-yarn-site/YARN.html)
- [Hadoop Writable](https://hadoop.apache.org/docs/stable/api/org/apache/hadoop/io/Writable.html)
