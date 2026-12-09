<p align="center">
  <a href="https://hadoop.apache.org/"><img src="https://img.shields.io/badge/Apache%20Hadoop-3.x-yellow?logo=apachehadoop&logoColor=white" alt="Apache Hadoop"></a>
  <a href="https://openjdk.org/"><img src="https://img.shields.io/badge/Java-8%2B-red?logo=openjdk&logoColor=white" alt="Java"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
  <a href="https://github.com/liamdev07/big-data-practicals"><img src="https://img.shields.io/badge/Open%20Source-Yes-brightgreen" alt="Open Source"></a>
  <a href="https://github.com/liamdev07/big-data-practicals/stargazers"><img src="https://img.shields.io/github/stars/liamdev07/big-data-practicals?style=social" alt="GitHub stars"></a>
</p>

<h1 align="center">Big Data Practicals</h1>

<p align="center">
  Hands-on Big Data labs covering Hadoop (<strong>HDFS</strong>, <strong>MapReduce</strong>), <strong>Kafka &amp; Spark Streaming</strong>, <strong>Pig</strong>, <strong>HiveQL</strong>, <strong>NoSQL</strong>, <strong>Spark MLlib</strong>, <strong>Collaborative Filtering</strong>, <strong>Spark NLP</strong>, and <strong>Federated Learning</strong>.<br>
  Course: <strong>Big Data Framework</strong> (<code>03023401PE02</code>)
</p>

---

## Table of contents

- [Quick start](#quick-start)
- [Practicals](#practicals)
- [Repository layout](#repository-layout)
- [Prerequisites](#prerequisites)
- [Environment](#environment)
- [Cluster lifecycle](#cluster-lifecycle)
- [Contributing](#contributing)
- [License](#license)
- [Quick reference cheatsheet](#quick-reference-cheatsheet)

---

## Quick start

> [!TIP]
> Clone first, then set `JAVA_HOME` and `HADOOP_HOME` before starting daemons. Hadoop `bin` and `sbin` must be on `PATH`.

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

Continue with [Practical 01](Practical-01-HDFS-Operations/README.md) and [Practical 02](Practical-02-MapReduce-WordCount/README.md).

---

## Practicals

| # | Module | What you learn | Runtime | Guide |
|---|--------|----------------|---------|-------|
| 01 | HDFS Operations | NameNode / DataNode, `mkdir`, `put`, `ls`, `cat`, `cp`, `mv`, `get` | Local Windows Hadoop | [README](Practical-01-HDFS-Operations/README.md) |
| 02 | MapReduce WordCount | YARN, `TokenizerMapper`, `IntSumReducer`, `_SUCCESS` / `part-r-*` | Local Windows Hadoop | [README](Practical-02-MapReduce-WordCount/README.md) |
| 03 | Kafka + Spark Streaming | Kafka broker/topics, Structured Streaming, windowed aggregation | Google Colab / Linux | [README](Practical-03-Kafka-Spark-Streaming/README.md) · [Notebook](Practical-03-Kafka-Spark-Streaming/notebooks/Practical_3_BDFDS.ipynb) |
| 04 | Apache Pig Analytics | Pig Latin (`LOAD`, `FILTER`, `GROUP`, `FOREACH`, `ORDER`, `STORE`) | Google Colab / Linux | [README](Practical-04-Apache-Pig-Analytics/README.md) · [Notebook](Practical-04-Apache-Pig-Analytics/notebooks/Practical_4_BDFDS.ipynb) |
| 05 | HiveQL Analytics | `SELECT`, `GROUP BY`/`HAVING`, `CASE WHEN`, `JOIN`, CTEs, partition pruning | Colab or Local Jupyter | [README](Practical-05-Hive-HiveQL-Analytics/README.md) · [Notebook](Practical-05-Hive-HiveQL-Analytics/notebooks/Practical_5_BDFDS.ipynb) |
| 06 | NoSQL: MongoDB & HBase | Document CRUD (`pymongo`) and Wide-Column CRUD (`hbsh`) | Google Colab / Linux | [README](Practical-06-NoSQL-MongoDB-HBase/README.md) · [Notebook](Practical-06-NoSQL-MongoDB-HBase/notebooks/Practical_6_BDFDS.ipynb) |
| 07 | Spark MLlib Pipeline | `VectorAssembler`, `StandardScaler`, `RandomForestClassifier`, AUC-ROC | Google Colab / Linux | [README](Practical-07-Spark-MLlib/README.md) · [Notebook](Practical-07-Spark-MLlib/notebooks/Practical_7_BDFDS.ipynb) |
| 08 | Recommendation System | Item-based CF (Mahout pattern), cosine similarity, Top-N ranking | Colab or Local Jupyter | [README](Practical-08-Recommendation-System-Mahout/README.md) · [Notebook](Practical-08-Recommendation-System-Mahout/notebooks/Practical_8_BDFDS.ipynb) |
| 09 | Twitter Sentiment (Spark) | Spark SQL regex cleaning, `HashingTF` + `IDF`, `LogisticRegression` | Google Colab / Linux | [README](Practical-09-Twitter-Sentiment-Spark/README.md) · [Notebook](Practical-09-Twitter-Sentiment-Spark/notebooks/Practical_9_BDFDS.ipynb) |
| 10 | Federated Learning (Edge) | Multi-round FedAvg across 3 edge clients, zero raw data shared | Colab or Local Jupyter | [README](Practical-10-Federated-Learning-Edge/README.md) · [Notebook](Practical-10-Federated-Learning-Edge/notebooks/Practical_10_BDFDS.ipynb) |

> [!NOTE]
> **Runtime Environments:**
> - **Local Windows Hadoop** (single-node pseudo-distributed cluster): Practicals **01–02**.
> - **Google Colab / Linux** (Ubuntu container with Java/Kafka/Pig/MongoDB/HBase/Spark): Practicals **03–04, 06–07, 09**.
> - **Google Colab or Local Jupyter** (pure Python / DuckDB / scikit-learn): Practicals **05, 08, 10**.

```mermaid
flowchart LR
  subgraph storage [HDFS]
    NN[NameNode]
    DN[DataNode]
  end
  subgraph compute [YARN + MapReduce]
    RM[ResourceManager]
    NM[NodeManager]
    MR[WordCount job]
  end
  Client --> NN
  NN --> DN
  Client --> RM
  RM --> NM
  NM --> MR
  MR --> DN
```

> [!NOTE]
> Practical 01 is **storage**. Practical 02 is **compute**. Both assume a single-node (pseudo-distributed) Hadoop cluster.

---

## Repository layout

```text
big-data-practicals/
├── LICENSE
├── README.md
├── .gitignore
├── Practical-01-HDFS-Operations/
│   ├── README.md
│   ├── data/
│   ├── screenshots/
│   └── scripts/
├── Practical-02-MapReduce-WordCount/
│   ├── README.md
│   ├── data/
│   ├── screenshots/
│   ├── scripts/
│   └── src/
│       └── WordCount.java
├── Practical-03-Kafka-Spark-Streaming/
│   ├── README.md
│   └── notebooks/
│       └── Practical_3_BDFDS.ipynb
├── Practical-04-Apache-Pig-Analytics/
│   ├── README.md
│   └── notebooks/
│       └── Practical_4_BDFDS.ipynb
├── Practical-05-Hive-HiveQL-Analytics/
│   ├── README.md
│   └── notebooks/
│       └── Practical_5_BDFDS.ipynb
├── Practical-06-NoSQL-MongoDB-HBase/
│   ├── README.md
│   └── notebooks/
│       └── Practical_6_BDFDS.ipynb
├── Practical-07-Spark-MLlib/
│   ├── README.md
│   └── notebooks/
│       └── Practical_7_BDFDS.ipynb
├── Practical-08-Recommendation-System-Mahout/
│   ├── README.md
│   └── notebooks/
│       └── Practical_8_BDFDS.ipynb
├── Practical-09-Twitter-Sentiment-Spark/
│   ├── README.md
│   └── notebooks/
│       └── Practical_9_BDFDS.ipynb
└── Practical-10-Federated-Learning-Edge/
    ├── README.md
    └── notebooks/
        └── Practical_10_BDFDS.ipynb
```

Build products (`*.class`, `*.jar`, `output/`, `_SUCCESS`, logs) are ignored. See [`.gitignore`](.gitignore).

---

## Prerequisites

| Requirement | Notes |
|-------------|--------|
| JDK 8+ | Match the version your Hadoop binary was built with. |
| Apache Hadoop | Unpack a release and point `HADOOP_HOME` at it. |
| Windows extras | Native `winutils` if you run Hadoop on Windows. |
| Shell | PowerShell or CMD on Windows; bash (or zsh) on Linux/macOS. |

**PowerShell**

```powershell
java -version
javac -version
hadoop version
```

**Bash**

```bash
java -version
javac -version
hadoop version
```

---

## Environment

> [!IMPORTANT]
> Use **your** install paths. Never commit personal drive letters, usernames, or emails.

**PowerShell**

```powershell
$env:JAVA_HOME = "C:\Path\To\jdk"
$env:HADOOP_HOME = "C:\Path\To\hadoop"
$env:PATH = "$env:JAVA_HOME\bin;$env:HADOOP_HOME\bin;$env:HADOOP_HOME\sbin;$env:PATH"
```

**Bash**

```bash
export JAVA_HOME="/usr/lib/jvm/java-8-openjdk"   # example
export HADOOP_HOME="/opt/hadoop"                 # example
export PATH="$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH"
```

Persist variables in Windows Environment Variables or `~/.bashrc` / `~/.zshrc`.

---

## Cluster lifecycle

| Action | Bash | PowerShell / CMD |
|--------|------|------------------|
| Start HDFS | `start-dfs.sh` | `start-dfs.cmd` |
| Start YARN | `start-yarn.sh` | `start-yarn.cmd` |
| Stop YARN | `stop-yarn.sh` | `stop-yarn.cmd` |
| Stop HDFS | `stop-dfs.sh` | `stop-dfs.cmd` |
| List JVMs | `jps` | `jps` |

**PowerShell**

```powershell
jps
start-dfs.cmd
start-yarn.cmd
jps
hdfs dfs -ls /
```

**Bash**

```bash
jps
start-dfs.sh
start-yarn.sh
jps
hdfs dfs -ls /
```

<details>
<summary><b>Click to expand: example <code>jps</code> after a full start</b></summary>

```text
NameNode
DataNode
ResourceManager
NodeManager
Jps
```

Process IDs vary per machine. Names above are what matter.

</details>

---

## Contributing

1. Fork and clone your fork.
2. Create a topic branch (`git checkout -b docs/fix-hdfs-steps`).
3. Keep docs platform-agnostic (no personal home paths, usernames, or emails).
4. Use relative screenshot paths with forward slashes.
5. Open a pull request against [liamdev07/big-data-practicals](https://github.com/liamdev07/big-data-practicals).

> [!TIP]
> Describe Hadoop version and OS in every issue and PR.

---

## License

This project is licensed under the [MIT License](LICENSE).

Apache Hadoop is a separate Apache License 2.0 project; this repository contains lab notes, sample data, and example MapReduce source.

---

## Quick reference cheatsheet

| Task | PowerShell | Bash |
|------|------------|------|
| Clone | `git clone https://github.com/liamdev07/big-data-practicals.git` | same |
| Enter repo | `Set-Location big-data-practicals` | `cd big-data-practicals` |
| Set Java | `$env:JAVA_HOME = "..."` | `export JAVA_HOME="..."` |
| Set Hadoop | `$env:HADOOP_HOME = "..."` | `export HADOOP_HOME="..."` |
| Start HDFS | `start-dfs.cmd` | `start-dfs.sh` |
| Start YARN | `start-yarn.cmd` | `start-yarn.sh` |
| Stop YARN | `stop-yarn.cmd` | `stop-yarn.sh` |
| Stop HDFS | `stop-dfs.cmd` | `stop-dfs.sh` |
| List JVMs | `jps` | `jps` |
| List HDFS root | `hdfs dfs -ls /` | `hdfs dfs -ls /` |
| Hadoop version | `hadoop version` | `hadoop version` |
| Practical 01 | [HDFS Operations](Practical-01-HDFS-Operations/README.md) | same |
| Practical 02 | [MapReduce WordCount](Practical-02-MapReduce-WordCount/README.md) | same |
