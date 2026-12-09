<p align="center">
  <a href="https://hadoop.apache.org/docs/stable/hadoop-mapreduce-client/hadoop-mapreduce-client-core/MapReduceTutorial.html"><img src="https://img.shields.io/badge/Apache%20Hadoop-MapReduce-yellow?logo=apachehadoop&logoColor=white" alt="Apache Hadoop MapReduce"></a>
  <a href="https://openjdk.org/"><img src="https://img.shields.io/badge/Java-8%2B-red?logo=openjdk&logoColor=white" alt="Java"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
  <a href="https://github.com/liamdev07/big-data-practicals"><img src="https://img.shields.io/badge/Open%20Source-Yes-brightgreen" alt="Open Source"></a>
</p>

<h1 align="center">Practical 02 — MapReduce WordCount</h1>

<p align="center">
  Tokenize lines, emit <code>(word, 1)</code>, shuffle by key, sum in the reducer.<br>
  Output: HDFS <code>part-r-00000</code> plus <code>_SUCCESS</code>.
</p>

<p align="center"><a href="../README.md">← Back to repository</a></p>

---

## Aim

Compile and run MapReduce WordCount: stage input on HDFS, submit `hadoop jar`, verify frequencies under `/lab2/output`.

**Outcomes**

- Map → shuffle/sort → reduce
- `TokenizerMapper` and `IntSumReducer` (`Writable` types)
- YARN: ResourceManager and NodeManager
- `_SUCCESS` and `part-r-*`

> [!NOTE]
> MapReduce 2.x+ does **not** use JobTracker/TaskTracker. YARN schedules containers; HDFS stores input and output.

---

## Architecture

### YARN and HDFS

```mermaid
flowchart LR
  Client["Client\nhadoop jar"]
  RM[ResourceManager]
  NM[NodeManager]
  AM[ApplicationMaster]
  HDFS[(HDFS\n/lab2/input\n/lab2/output)]
  Client --> RM
  RM --> AM
  AM --> NM
  NM -->|"map / reduce tasks"| HDFS
```

```text
  Client (hadoop jar)
           │
           ▼
  ResourceManager ──► ApplicationMaster
           │
           ▼
     NodeManager(s) ── map / reduce ──► HDFS
```

| Daemon | `jps` name | Role |
|--------|------------|------|
| NameNode / DataNode | HDFS | Input and `part-r-*` |
| ResourceManager | YARN | Accepts the application |
| NodeManager | YARN | Launches map/reduce JVMs |

> [!TIP]
> Start DFS, then YARN. Optional extra captures: `screenshots/01_yarn_daemons.png`, `screenshots/02_hadoop_cluster_daemons.png`.

### MapReduce pipeline

```mermaid
flowchart TB
  Split[Input split / lines]
  Map[TokenizerMapper]
  Shuf[Shuffle and sort]
  Red[IntSumReducer]
  Out[part-r-00000]
  Split --> Map
  Map -->|"word, 1"| Shuf
  Shuf --> Red
  Red -->|"word, sum"| Out
```

```text
  line  →  TokenizerMapper  →  (word, 1)
                │
                ▼ shuffle / sort
         IntSumReducer  →  (word, count)  →  part-r-00000
```

1. `TextInputFormat` yields `(offset, line)`.
2. Map writes `(Text word, IntWritable 1)`.
3. Shuffle groups values per word.
4. Reduce writes `(word, count)`.
5. OutputFormat writes `part-r-*` and zero-byte `_SUCCESS`.

---

## Dataset

`data/input.txt`:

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

HDFS: `/lab2/input`, `/lab2/output`.

---

## Code walkthrough

Source: [`src/WordCount.java`](src/WordCount.java)

### `TokenizerMapper`

```java
public static class TokenizerMapper
     extends Mapper<Object, Text, Text, IntWritable> {

  private final static IntWritable one = new IntWritable(1);
  private Text word = new Text();

  public void map(Object key, Text value, Context context)
      throws IOException, InterruptedException {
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
| Generics | Input key unused; input value is the line; output `(Text, IntWritable)`. |
| Reused Writables | `one` and `word` are reused; Hadoop serializes on `context.write`. |
| Tokens | `split("\\s+")`; empty tokens skipped. Case-sensitive; no punctuation stripping. |

Line `Hello Hadoop` emits `(Hello, 1)` and `(Hadoop, 1)`.

### `IntSumReducer`

```java
public static class IntSumReducer
     extends Reducer<Text, IntWritable, Text, IntWritable> {

  private IntWritable result = new IntWritable();

  public void reduce(Text key, Iterable<IntWritable> values, Context context)
      throws IOException, InterruptedException {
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
| Input | One key (word); iterator of counts (usually ones). |
| `get()` | Unwraps `IntWritable` to `int`. |
| Combiner | Sum is associative; you may set `setCombinerClass(IntSumReducer.class)`. This driver does not. |

### Driver

```java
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

- `args[0]` — input path  
- `args[1]` — output path (**must not already exist**)  
- `setJarByClass` ships the job JAR to task JVMs  

---

## Commands

**PowerShell**

```powershell
git clone https://github.com/liamdev07/big-data-practicals.git
Set-Location big-data-practicals
```

**Bash**

```bash
git clone https://github.com/liamdev07/big-data-practicals.git
cd big-data-practicals
```

### 1. Start services

**PowerShell**

```powershell
jps
start-dfs.cmd
start-yarn.cmd
jps
```

**Bash**

```bash
jps
start-dfs.sh
start-yarn.sh
jps
```

<details>
<summary><b>Click to expand: example <code>jps</code> (full cluster)</b></summary>

```text
NameNode
DataNode
ResourceManager
NodeManager
Jps
```

</details>

### 2. Stage input

From the repository root:

**PowerShell**

```powershell
hdfs dfs -mkdir -p /lab2/input
hdfs dfs -put -f Practical-02-MapReduce-WordCount/data/input.txt /lab2/input/
hdfs dfs -cat /lab2/input/input.txt
```

**Bash**

```bash
hdfs dfs -mkdir -p /lab2/input
hdfs dfs -put -f Practical-02-MapReduce-WordCount/data/input.txt /lab2/input/
hdfs dfs -cat /lab2/input/input.txt
```

### 3. Compile and package

`HADOOP_HOME` must be set. Compiled classes and JARs are gitignored; rebuild after a clean checkout.

**PowerShell**

```powershell
Set-Location Practical-02-MapReduce-WordCount
$cp = "$env:HADOOP_HOME\share\hadoop\common\*;$env:HADOOP_HOME\share\hadoop\common\lib\*;$env:HADOOP_HOME\share\hadoop\mapreduce\*;$env:HADOOP_HOME\share\hadoop\mapreduce\lib\*"
javac -classpath $cp -d src src\WordCount.java
jar cvf WordCount.jar -C src .
```

**Bash**

```bash
cd Practical-02-MapReduce-WordCount
CP="$HADOOP_HOME/share/hadoop/common/*:$HADOOP_HOME/share/hadoop/common/lib/*"
CP="$CP:$HADOOP_HOME/share/hadoop/mapreduce/*:$HADOOP_HOME/share/hadoop/mapreduce/lib/*"
javac -classpath "$CP" -d src src/WordCount.java
jar cvf WordCount.jar -C src .
```

### 4. Run the job

> [!IMPORTANT]
> MapReduce **fails** if the output directory already exists. Remove it first.

**PowerShell**

```powershell
hdfs dfs -rm -r -f /lab2/output
hadoop jar Practical-02-MapReduce-WordCount/WordCount.jar WordCount /lab2/input /lab2/output
```

**Bash**

```bash
hdfs dfs -rm -r -f /lab2/output
hadoop jar Practical-02-MapReduce-WordCount/WordCount.jar WordCount /lab2/input /lab2/output
```

Run `hadoop jar` from the repository root after packaging, or pass a resolvable path to `WordCount.jar`.

### 5. Inspect output

**PowerShell**

```powershell
hdfs dfs -ls /lab2/output
hdfs dfs -cat /lab2/output/part-r-00000
```

**Bash**

```bash
hdfs dfs -ls /lab2/output
hdfs dfs -cat /lab2/output/part-r-00000
```

<details>
<summary><b>Click to expand: example terminal log (job output)</b></summary>

```text
hdfs dfs -ls /lab2/output

Found 2 items
_SUCCESS          0 bytes
part-r-00000     30 bytes

hdfs dfs -cat /lab2/output/part-r-00000
Big     2
Data    2
Hadoop  2
Hello   2
```

Keys are sorted as Hadoop `Text`.

</details>

<table>
  <tr>
    <td align="center">
      <img src="screenshots/03_mapreduce_wordcount_output.png" alt="MapReduce WordCount output" />
      <br />
      <sub><b>Figure 1.</b> <code>hdfs dfs -ls /lab2/output</code> and <code>cat</code> of <code>part-r-00000</code>.</sub>
    </td>
  </tr>
</table>

---

## Line-by-Line Explanation for Faculty

| Component / Command / Flag | What It Does Internally |
|---|---|
| `TokenizerMapper` (`Mapper<Object, Text, Text, IntWritable>`) | Splits each HDFS input line on `\s+` and emits `(word, 1)` pairs using reusable `Text` and `IntWritable` Writables. |
| `IntSumReducer` (`Reducer<Text, IntWritable, Text, IntWritable>`) | Receives each unique `Text` key with all its grouped `1`s after Shuffle & Sort, sums them, and writes `(word, total)` to HDFS. |
| `WordCount.main()` (`Job` driver) | Binds `TokenizerMapper`, `IntSumReducer`, `Text`/`IntWritable` output types, HDFS input/output paths (`args[0]`, `args[1]`), and calls `job.waitForCompletion(true)`. |
| `jps` & `dfsadmin -safemode get` | Verifies `NameNode` + `DataNode` JVMs are alive and NameNode has exited read-only Safe Mode before staging data. |
| `javac -classpath "$(hadoop classpath)" -d build/classes src/WordCount.java` | Compiles `WordCount.java` against Hadoop's common/mapreduce JARs into 3 `.class` files (`WordCount`, `TokenizerMapper`, `IntSumReducer`). |
| `jar cf WordCount.jar -C build/classes .` | Packages the compiled `.class` files into `WordCount.jar` (`c` = create, `f` = filename, `-C` = change directory). |
| `hdfs dfs -rm -r -f -skipTrash /lab2/output` | Deletes any prior `/lab2/output` directory (`FileOutputFormat` intentionally aborts if the output path already exists). |
| Temp `mapred-site.xml` (`mapreduce.framework.name=local`) | Forces Hadoop's `LocalJobRunner` so Map, Shuffle & Sort, and Reduce run in-JVM without requiring YARN daemons. |
| `HADOOP_CLASSPATH=WordCount.jar` + `hadoop WordCount` | Launches `WordCount` directly on Windows, bypassing `hadoop jar` (`RunJar`) which fails on NTFS due to POSIX permission calls. |
| `_SUCCESS` & `part-r-00000` | `_SUCCESS` is the 0-byte commit marker written on clean completion; `part-r-00000` holds Reducer 0 output sorted lexicographically by `Text` key. |

---

## Exam Quick-Run & Troubleshooting

### 1-Click Windows Explorer Run

Double-click [RUN_PRACTICAL_2.bat](RUN_PRACTICAL_2.bat) inside `Practical-02-MapReduce-WordCount/`. It runs `scripts\run_wordcount_lab.ps1` with `-ExecutionPolicy Bypass`, prints live `[EXPLAIN]` internals, and keeps the terminal open (`pause`).

### One-command run (Windows)

From the repository root:

```powershell
.\Practical-02-MapReduce-WordCount\scripts\run_wordcount_lab.ps1
```

If script execution is blocked:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Practical-02-MapReduce-WordCount\scripts\run_wordcount_lab.ps1
```

The script is safe to re-run. It:

1. Checks `jps` for NameNode + DataNode (runs `start-dfs.cmd` if missing) and waits for safe mode OFF.
2. Compiles `src/WordCount.java` against `hadoop classpath` into `build/classes` and packages `WordCount.jar`.
3. Uploads `data/input.txt` to `/lab2/input/` and deletes the old `/lab2/output`.
4. Runs the job with the local runner (YARN not required).
5. Prints `part-r-00000`, compares it with counts computed from `input.txt`, and prints a PASS/FAIL table. Exit code is `0` only if every check passes.

Expected ending:

```text
OVERALL: PASS (12/12 checks)
```

### Windows fix: `'posix:permissions' not supported`

On Windows, Hadoop 3.4.0 `hadoop jar` crashes before the job starts:

```text
Exception in thread "main" java.lang.UnsupportedOperationException: 'posix:permissions' not supported as initial attribute
    at org.apache.hadoop.util.RunJar.run(RunJar.java:296)
```

`RunJar` unpacks the JAR into a temp directory created with POSIX permissions, which NTFS rejects. The script avoids `RunJar` by putting the JAR on the classpath and running the class directly. It also forces local mode with a temporary `mapred-site.xml`, because `WordCount` does not use `ToolRunner`, so a `-Dmapreduce.framework.name=local` argument would be read as the input path.

Manual equivalent:

```powershell
# Temporary conf dir with mapreduce.framework.name=local
$conf = "$env:TEMP\lab2-hadoop-conf-local"
Copy-Item "$env:HADOOP_HOME\etc\hadoop" $conf -Recurse -Force
@'
<?xml version="1.0"?>
<configuration>
  <property>
    <name>mapreduce.framework.name</name>
    <value>local</value>
  </property>
</configuration>
'@ | Set-Content "$conf\mapred-site.xml" -Encoding ASCII

$env:HADOOP_CONF_DIR  = $conf
$env:HADOOP_CLASSPATH = (Resolve-Path Practical-02-MapReduce-WordCount\WordCount.jar).Path
hdfs dfs -rm -r -f /lab2/output
hadoop WordCount /lab2/input /lab2/output
Remove-Item Env:HADOOP_CONF_DIR, Env:HADOOP_CLASSPATH
```

### Common errors

| Symptom | Fix |
|---------|-----|
| `'posix:permissions' not supported` | Use `HADOOP_CLASSPATH` + `hadoop WordCount` (above) instead of `hadoop jar`. |
| `Output directory ... already exists` | `hdfs dfs -rm -r -f /lab2/output` |
| `Name node is in safe mode` | Wait, or `hdfs dfsadmin -safemode leave` |
| `package org.apache.hadoop... does not exist` | Compile with `javac -classpath (hadoop classpath) ...` |
| `ClassNotFoundException: WordCount` | `HADOOP_CLASSPATH` must point to an existing `WordCount.jar`; re-run the script to rebuild it. |
| `Connection refused` to `localhost:9000` | HDFS not running: `start-dfs.cmd`, then `jps` |
| `WARN ... Implement the Tool interface` | Harmless; the driver does not use `ToolRunner`. |

---

## Expected vs actual

| Check | Expected | Actual |
|-------|----------|--------|
| Input | 3 lines, 8 tokens | Matches `data/input.txt` |
| Keys | `Big`, `Data`, `Hadoop`, `Hello` | Same |
| Counts | All `2` | All `2` |
| Files | `_SUCCESS` + `part-r-00000` | Both present |
| Job | Exit 0 | `_SUCCESS` written |

---

## Layout

```text
Practical-02-MapReduce-WordCount/
├── README.md
├── WordCount.jar              # generated, gitignored
├── build/                     # generated, gitignored
│   └── classes/
├── data/
│   └── input.txt
├── screenshots/
│   └── 03_mapreduce_wordcount_output.png
├── scripts/
│   └── run_wordcount_lab.ps1
└── src/
    └── WordCount.java
```

---

## Viva Q&A

<details>
<summary><b>Click to expand: viva solutions (22 questions)</b></summary>

**Q1. What is MapReduce?**  
Map emits key/value pairs; reduce aggregates all values per key after shuffle/sort.

**Q2. Why `Text` / `IntWritable` instead of `String` / `Integer`?**  
Hadoop serializes **Writables** across the network and to disk.

**Q3. Input key to `map` with TextInputFormat?**  
Byte offset of the line (`LongWritable`). WordCount ignores it.

**Q4. Shuffle?**  
Partition by key, transfer to reducers, sort so each key is grouped.

**Q5. Combiner?**  
Optional map-side mini-reducer. Sum is a valid combiner for WordCount.

**Q6. Why must output not exist?**  
`FileOutputFormat` refuses to overwrite a previous job directory.

**Q7. `_SUCCESS`?**  
Zero-byte commit flag. Downstream tools often wait for it.

**Q8. `part-r-00000`?**  
Reducer partition 0. `N` reducers → `part-r-00000` … `part-r-0000(N-1)`. Map-only jobs use `part-m-*`.

**Q9. HDFS vs MapReduce?**  
Storage vs compute.

**Q10. ResourceManager vs NodeManager?**  
Cluster scheduler vs per-node container launcher.

**Q11. ApplicationMaster?**  
Per-application YARN process that requests containers and monitors tasks.

**Q12. How many reducers here?**  
Default is typically one → a single `part-r-00000`.

**Q13. Case-sensitive?**  
Yes. This mapper does not lowercase.

**Q14. Same word on two mappers?**  
Each emits `(word, 1)`; the reducer sums them.

**Q15. Without YARN?**  
Local (in-process) MapReduce for debugging; clusters use YARN.

**Q16. Why reuse `Text word`?**  
Avoid per-token allocation; Hadoop copies on write.

**Q17. Speculative execution?**  
A duplicate task may run if one is slow; the first success wins.

**Q18. Document frequency instead of term count?**  
Different value type and aggregation (not a plain `IntSumReducer`).

**Q19. `package org.apache.hadoop does not exist`?**  
`javac` classpath must include Hadoop common and mapreduce JARs.

**Q20. “Output directory already exists”?**  
`hdfs dfs -rm -r /lab2/output` and resubmit.

**Q21. Why sorted keys?**  
Reducer input is sorted; one reducer ⇒ globally sorted part file.

**Q22. vs Spark `reduceByKey`?**  
Same idea; Spark uses a different runtime and typically in-memory shuffle.

</details>

---

## References

- [MapReduce Tutorial](https://hadoop.apache.org/docs/stable/hadoop-mapreduce-client/hadoop-mapreduce-client-core/MapReduceTutorial.html)
- [YARN Architecture](https://hadoop.apache.org/docs/stable/hadoop-yarn/hadoop-yarn-site/YARN.html)
- [Hadoop Writable](https://hadoop.apache.org/docs/stable/api/org/apache/hadoop/io/Writable.html)

---

## Quick reference cheatsheet

| Task | PowerShell | Bash |
|------|------------|------|
| Start HDFS | `start-dfs.cmd` | `start-dfs.sh` |
| Start YARN | `start-yarn.cmd` | `start-yarn.sh` |
| Stop YARN | `stop-yarn.cmd` | `stop-yarn.sh` |
| Stop HDFS | `stop-dfs.cmd` | `stop-dfs.sh` |
| Stage input | `hdfs dfs -mkdir -p /lab2/input` then `-put -f ... /lab2/input/` | same |
| Compile classpath | `$env:HADOOP_HOME\share\hadoop\...\*` | `$HADOOP_HOME/share/hadoop/.../*` |
| Compile | `javac -classpath $cp -d src src\WordCount.java` | `javac -classpath "$CP" -d src src/WordCount.java` |
| Package | `jar cvf WordCount.jar -C src .` | same |
| Remove old output | `hdfs dfs -rm -r -f /lab2/output` | same |
| Submit job | `hadoop jar Practical-02-MapReduce-WordCount/WordCount.jar WordCount /lab2/input /lab2/output` | same |
| List output | `hdfs dfs -ls /lab2/output` | same |
| Print counts | `hdfs dfs -cat /lab2/output/part-r-00000` | same |
| Expected keys | `Big`, `Data`, `Hadoop`, `Hello` (all count `2`) | same |
