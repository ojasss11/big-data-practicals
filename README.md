# Big Data Practicals

[![Hadoop](https://img.shields.io/badge/Apache-Hadoop-yellow?logo=apachehadoop&logoColor=white)](https://hadoop.apache.org/)
[![HDFS](https://img.shields.io/badge/Storage-HDFS-informational)](Practical-01-HDFS-Operations/README.md)
[![MapReduce](https://img.shields.io/badge/Compute-MapReduce-orange)](Practical-02-MapReduce-WordCount/README.md)
[![Course](https://img.shields.io/badge/03023401PE02-Big_Data_Framework-blue)](#course-information)
[![Platform](https://img.shields.io/badge/OS-Windows-0078D6?logo=windows&logoColor=white)](#environment-setup)

Laboratory repository for **Big Data Framework** — local Hadoop (HDFS + MapReduce/YARN) exercises with recorded commands, outputs, and viva notes.

---

## Course information

| Field | Detail |
|-------|--------|
| **Course title** | Big Data Framework |
| **Course code** | **03023401PE02** |
| **Labs in this repo** | Practical 01 (HDFS), Practical 02 (MapReduce WordCount) |
| **Runtime** | Apache Hadoop (pseudo-distributed / single-node), Windows PowerShell |
| **Install root used in labs** | `C:\hadoop` |
| **Project root** | `C:\hadoop\big-data-practicals` |

---

## Practicals index

| # | Practical | Focus | Evidence | Guide |
|---|-----------|--------|----------|--------|
| 01 | **HDFS Operations** | Daemons, `mkdir`, `put` / `ls` / `cat`, `cp` / `mv` / `get` | [screenshots](Practical-01-HDFS-Operations/screenshots/) | [README](Practical-01-HDFS-Operations/README.md) |
| 02 | **MapReduce WordCount** | Mapper, reducer, YARN, `part-r-00000`, `_SUCCESS` | [screenshots](Practical-02-MapReduce-WordCount/screenshots/) | [README](Practical-02-MapReduce-WordCount/README.md) |

---

## Repository layout

```text
big-data-practicals/
│
├── README.md                          ← this file
├── .gitignore
│
├── Practical-01-HDFS-Operations/
│   ├── README.md
│   ├── data/
│   │   ├── input.txt
│   │   └── downloaded_input.txt
│   ├── screenshots/
│   │   ├── 01_hdfs_daemons_and_mkdir.png
│   │   ├── 02_hdfs_put_ls_cat.png
│   │   ├── 03_hdfs_cp_mv_get.png
│   │   ├── 04_hdfs_daemons_mkdir_local_file.png
│   │   └── 05_hdfs_cp_mv_get_workspace.png
│   └── scripts/
│
└── Practical-02-MapReduce-WordCount/
    ├── README.md
    ├── data/
    │   └── input.txt
    ├── screenshots/
    │   └── 03_mapreduce_wordcount_output.png
    ├── scripts/
    └── src/
        └── WordCount.java
```

Generated artifacts (`*.class`, `*.jar`, `output/`, `_SUCCESS`, logs, `.vscode/`) are listed in [`.gitignore`](.gitignore) and are not part of source control.

---

## Environment setup

### 1. Prerequisites

- **JDK 8** (or the version required by your Hadoop build) — `java -version`, `javac -version`
- **Apache Hadoop** unpacked under `C:\hadoop` (or set `HADOOP_HOME` accordingly)
- **Windows** with Hadoop Windows binaries / `winutils` if required by your distribution
- **PowerShell** with Hadoop `bin` and `sbin` on `PATH`

### 2. Environment variables (typical)

```powershell
$env:JAVA_HOME = "C:\Program Files\Java\jdk1.8.0_xxx"   # your JDK path
$env:HADOOP_HOME = "C:\hadoop"
$env:PATH = "$env:JAVA_HOME\bin;$env:HADOOP_HOME\bin;$env:HADOOP_HOME\sbin;$env:PATH"
```

Persist these via **System Properties → Environment Variables** so new terminals inherit them.

### 3. Start / stop cluster

```powershell
jps
start-dfs.cmd          # NameNode + DataNode
start-yarn.cmd         # ResourceManager + NodeManager (MapReduce)
jps                    # confirm daemons

# when finished
stop-yarn.cmd
stop-dfs.cmd
```

### 4. Sanity checks

```powershell
hdfs dfs -ls /
hadoop version
```

### 5. Clone and work locally

```powershell
cd C:\hadoop\big-data-practicals
# Local git identity for this repo is configured as:
#   user.name  = liamdev07
#   user.email = hello.liam1107@gmail.com
```

Do not push until you are ready; this workspace is initialized for local commits only.

---

## Quick links

- [Practical 01 — HDFS Operations](Practical-01-HDFS-Operations/README.md) — architecture (NameNode / DataNode), CLI lab, viva Q&A  
- [Practical 02 — MapReduce WordCount](Practical-02-MapReduce-WordCount/README.md) — pipeline, `TokenizerMapper` / `IntSumReducer`, job runbook, viva Q&A  

---

## License / academic use

Prepared for coursework under **Big Data Framework (03023401PE02)**. Hadoop is Apache-licensed software; this repo contains student lab notes, sample data, and source for WordCount.
