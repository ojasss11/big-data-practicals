<p align="center">
  <a href="https://hadoop.apache.org/docs/stable/hadoop-project-dist/hadoop-hdfs/HdfsDesign.html"><img src="https://img.shields.io/badge/Apache%20Hadoop-HDFS-yellow?logo=apachehadoop&logoColor=white" alt="Apache Hadoop HDFS"></a>
  <a href="https://openjdk.org/"><img src="https://img.shields.io/badge/Java-8%2B-red?logo=openjdk&logoColor=white" alt="Java"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
  <a href="https://github.com/liamdev07/big-data-practicals"><img src="https://img.shields.io/badge/Open%20Source-Yes-brightgreen" alt="Open Source"></a>
</p>

<h1 align="center">Practical 01 — HDFS Operations</h1>

<p align="center">
  Start daemons, create a namespace, upload and inspect files, then copy, rename, and download.
</p>

<p align="center"><a href="../README.md">← Back to repository</a></p>

---

## Aim

Start HDFS, create directories, upload a small text file, and verify **copy**, **move/rename**, and **get**.

**Outcomes**

- NameNode (metadata) vs DataNode (blocks)
- `hdfs dfs` shell: `mkdir`, `put`, `ls`, `cat`, `cp`, `mv`, `get`
- Health check with `jps` after `start-dfs`

> [!NOTE]
> This practical is **storage only**. Compute (MapReduce / YARN) is [Practical 02](../Practical-02-MapReduce-WordCount/README.md).

---

## Architecture

HDFS is a **write-once, read-many** filesystem. Files are split into **blocks** (typically 128 MB). Clients contact the NameNode for metadata and DataNodes for bytes.

```mermaid
flowchart TB
  Client["Client / hdfs dfs"]
  NN["NameNode\nnamespace, block map\nFsImage + EditLog"]
  DN1[DataNode]
  DN2[DataNode]
  DN3[DataNode]
  Client -->|"metadata"| NN
  NN -->|"heartbeats / block reports"| DN1
  NN --> DN2
  NN --> DN3
  Client -->|"block I/O"| DN1
```

```text
                    ┌─────────────────────────────┐
                    │         Client / CLI        │
                    │      hdfs dfs -put / -get   │
                    └─────────────┬───────────────┘
                                  │ metadata
                    ┌─────────────▼───────────────┐
                    │          NameNode           │
                    │  namespace + block map      │
                    └─────────────┬───────────────┘
                                  │ heartbeats
              ┌───────────────────┼───────────────────┐
              ▼                   ▼                   ▼
        ┌──────────┐        ┌──────────┐        ┌──────────┐
        │ DataNode │        │ DataNode │        │ DataNode │
        └──────────┘        └──────────┘        └──────────┘
```

| Component | Role | Failure impact |
|-----------|------|----------------|
| **NameNode** | Directory tree and block locations. Does not store file contents. | Namespace operations stop until restore or HA failover. |
| **DataNode** | Stores blocks; heartbeats and block reports. | Lost replicas are rebuilt if replication factor &gt; 1. |
| **Secondary NameNode** | Checkpoints FsImage + edits. Not a hot standby. | Recovery from a large edit log takes longer. |

> [!TIP]
> On a single-node lab, `jps` after `start-dfs` should show **NameNode** and **DataNode**. Replication is often `1`.

---

## Paths used in this lab

| Kind | Path |
|------|------|
| HDFS | `/lab1/input` |
| Local input | `Practical-01-HDFS-Operations/data/input.txt` |
| Local download | `Practical-01-HDFS-Operations/data/downloaded_input.txt` |

HDFS owner/group in listings is whatever user started the cluster (often your OS user and `supergroup`).

---

## Commands

Clone and work from the **repository root**.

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

Ensure `HADOOP_HOME` and `PATH` include Hadoop `bin` and `sbin` ([root README](../README.md#environment)).

### 1. Start HDFS and create the namespace

**PowerShell**

```powershell
jps
start-dfs.cmd
jps
hdfs dfs -mkdir -p /lab1/input
hdfs dfs -ls /lab1
```

**Bash**

```bash
jps
start-dfs.sh
jps
hdfs dfs -mkdir -p /lab1/input
hdfs dfs -ls /lab1
```

> [!IMPORTANT]
> The second `jps` must list `NameNode` and `DataNode` before you run any `hdfs dfs` command.

<details>
<summary><b>Click to expand: example terminal log (daemons + mkdir)</b></summary>

```text
jps
# Jps

start-dfs.sh   # or start-dfs.cmd

jps
# NameNode
# DataNode
# Jps

hdfs dfs -mkdir -p /lab1/input
hdfs dfs -ls /lab1

Found 1 items
drwxr-xr-x   - <user> supergroup          0  YYYY-MM-DD HH:MM /lab1/input
```

</details>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="screenshots/01_hdfs_daemons_and_mkdir.png" alt="HDFS daemons and mkdir" />
      <br />
      <sub><b>Figure 1.</b> <code>jps</code> before/after starting DFS, then <code>mkdir</code> and <code>ls</code>.</sub>
    </td>
    <td align="center" width="50%">
      <img src="screenshots/04_hdfs_daemons_mkdir_local_file.png" alt="Daemons, mkdir, and local file" />
      <br />
      <sub><b>Figure 2.</b> Daemon start plus local <code>input.txt</code> (<code>Hello Hadoop</code>).</sub>
    </td>
  </tr>
</table>

### 2. Local file, then `put`, `ls`, `cat`

Repo sample already contains `Hello Hadoop` in `data/input.txt`. Recreate it if needed.

**PowerShell**

```powershell
Set-Content -Encoding ascii -Path Practical-01-HDFS-Operations\data\input.txt -Value "Hello Hadoop"
Get-Content Practical-01-HDFS-Operations\data\input.txt

hdfs dfs -put -f Practical-01-HDFS-Operations/data/input.txt /lab1/input/
hdfs dfs -ls /lab1/input
hdfs dfs -cat /lab1/input/input.txt
```

**Bash**

```bash
printf 'Hello Hadoop\n' > Practical-01-HDFS-Operations/data/input.txt
cat Practical-01-HDFS-Operations/data/input.txt

hdfs dfs -put -f Practical-01-HDFS-Operations/data/input.txt /lab1/input/
hdfs dfs -ls /lab1/input
hdfs dfs -cat /lab1/input/input.txt
```

> [!TIP]
> If `-put` cannot resolve a relative path, pass an absolute path to the same file. Hadoop’s working directory may differ from the shell’s.

<details>
<summary><b>Click to expand: example terminal log (put / ls / cat)</b></summary>

```text
hdfs dfs -put -f Practical-01-HDFS-Operations/data/input.txt /lab1/input/
hdfs dfs -ls /lab1/input

Found 1 items
-rw-r--r--   1 <user> supergroup         14  YYYY-MM-DD HH:MM /lab1/input/input.txt

hdfs dfs -cat /lab1/input/input.txt
Hello Hadoop
```

</details>

<table>
  <tr>
    <td align="center">
      <img src="screenshots/02_hdfs_put_ls_cat.png" alt="put, ls, and cat" />
      <br />
      <sub><b>Figure 3.</b> Upload with <code>-put -f</code>, then <code>-ls</code> and <code>-cat</code>.</sub>
    </td>
  </tr>
</table>

### 3. Copy, rename/move, download

HDFS paths are identical on every OS.

**PowerShell**

```powershell
hdfs dfs -cp /lab1/input/input.txt /lab1/input/input_backup.txt
hdfs dfs -mv /lab1/input/input_backup.txt /lab1/input/backup.txt
hdfs dfs -ls /lab1/input
hdfs dfs -get /lab1/input/input.txt Practical-01-HDFS-Operations/data/downloaded_input.txt
```

**Bash**

```bash
hdfs dfs -cp /lab1/input/input.txt /lab1/input/input_backup.txt
hdfs dfs -mv /lab1/input/input_backup.txt /lab1/input/backup.txt
hdfs dfs -ls /lab1/input
hdfs dfs -get /lab1/input/input.txt Practical-01-HDFS-Operations/data/downloaded_input.txt
```

| Operation | Semantics |
|-----------|-----------|
| `-cp` | New inode (and blocks) at the destination. |
| `-mv` | Namespace rename when source and dest are the same HDFS cluster. |
| `-get` | Copy bytes from HDFS to the local filesystem. |

<details>
<summary><b>Click to expand: example terminal log (cp / mv / get)</b></summary>

```text
hdfs dfs -cp /lab1/input/input.txt /lab1/input/input_backup.txt
hdfs dfs -mv /lab1/input/input_backup.txt /lab1/input/backup.txt
hdfs dfs -ls /lab1/input

Found 2 items
-rw-r--r--   1 <user> supergroup         14  YYYY-MM-DD HH:MM /lab1/input/backup.txt
-rw-r--r--   1 <user> supergroup         14  YYYY-MM-DD HH:MM /lab1/input/input.txt

hdfs dfs -get /lab1/input/input.txt Practical-01-HDFS-Operations/data/downloaded_input.txt
```

Local `data/downloaded_input.txt` should match `Hello Hadoop`.

</details>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="screenshots/03_hdfs_cp_mv_get.png" alt="cp, mv, and get" />
      <br />
      <sub><b>Figure 4.</b> Copy, rename, list, and download.</sub>
    </td>
    <td align="center" width="50%">
      <img src="screenshots/05_hdfs_cp_mv_get_workspace.png" alt="Workspace view of cp, mv, get" />
      <br />
      <sub><b>Figure 5.</b> Same sequence in an editor workspace.</sub>
    </td>
  </tr>
</table>

---

## Expected vs actual

| Step | Expected | Typical actual |
|------|----------|----------------|
| `jps` before DFS | `Jps` only | JVM list without Hadoop daemons |
| `jps` after `start-dfs` | NameNode + DataNode | Those process names present |
| `mkdir -p /lab1/input` | Path exists | Listed under `/lab1` |
| Local `input.txt` | `Hello Hadoop` | Same |
| `-put` / `-cat` | File in HDFS; `Hello Hadoop` | Same |
| `-cp` then `-mv` | `backup.txt` + `input.txt` | Two files, equal size |
| `-get` | `data/downloaded_input.txt` | Content matches source |

---

## Line-by-Line Explanation for Faculty

| Command / Flag | What It Does Internally (NameNode vs. DataNode) |
|---|---|
| `jps` | Queries the local JVM process table to confirm `NameNode` (metadata master) and `DataNode` (block worker) are running. |
| `start-dfs.cmd` | Starts the NameNode and DataNode daemons; NameNode loads `FsImage` + `EditLog` into RAM and awaits DataNode heartbeats. |
| `hdfs dfsadmin -safemode get` | Checks whether NameNode has received enough DataNode block reports to exit read-only **Safe Mode** (`Safe mode is OFF`). |
| `hdfs dfs -mkdir -p /lab1/input` | Creates `/lab1` and `/lab1/input` directory **inodes** in NameNode metadata only (`-p` creates missing parents without error). Zero DataNode blocks are allocated. |
| `hdfs dfs -put -f <local> /lab1/input/` | Registers a file inode on NameNode, allocates a block on DataNode, and streams local bytes into the DataNode block (`-f` overwrites if the file already exists). |
| `hdfs dfs -ls /lab1/input` | Reads directory entries, permissions, replication factor, size, and timestamps purely from **NameNode metadata** (no DataNode block I/O). |
| `hdfs dfs -cat /lab1/input/input.txt` | Asks NameNode for the file's block locations, then streams raw block bytes directly from **DataNode** to `stdout`. |
| `hdfs dfs -cp -f <src> <dst>` | Creates a **new NameNode inode** and allocates/writes **new DataNode block replicas** (`-f` overwrites an existing destination). |
| `hdfs dfs -rm -f /lab1/input/backup.txt` | Removes the file inode from NameNode metadata and schedules DataNode block deletion (`-f` ignores missing files so re-runs stay idempotent). |
| `hdfs dfs -mv <src> <dst>` | Updates **only the NameNode namespace pointer** in `EditLog` (`O(1)` metadata rename); DataNode blocks remain untouched on disk. |
| `hdfs dfs -get -f <hdfs> <local>` | Resolves block locations via NameNode, reads block bytes from **DataNode**, and writes the file to the local filesystem (`-f` overwrites local target). |

---

## Exam Quick-Run & Troubleshooting

**1-Click Windows Explorer Run:** Double-click [RUN_PRACTICAL_1.bat](RUN_PRACTICAL_1.bat) inside `Practical-01-HDFS-Operations/`. It runs `scripts/run_hdfs_lab.ps1` with `-ExecutionPolicy Bypass`, prints live `[EXPLAIN]` internals, keeps the window open (`pause`), and automatically opens `http://localhost:9870` in your default browser when all 11 checks pass.

**One-command run (Windows, from the repository root):**

```powershell
.\Practical-01-HDFS-Operations\scripts\run_hdfs_lab.ps1
# If script execution is blocked:
powershell -ExecutionPolicy Bypass -File .\Practical-01-HDFS-Operations\scripts\run_hdfs_lab.ps1
```

The script checks `jps`, runs `start-dfs.cmd` if NameNode/DataNode are missing, waits for safe mode OFF, then runs `mkdir`, `put`, `ls`, `cat`, `cp`, `mv`, and `get -f`. It ends with a PASS/FAIL table and `OVERALL: PASS (11/11 checks)` (exit code `0`). Use `-StartupTimeoutSec 180` on slow machines.

**Verify in the NameNode Web UI:**

1. Open [http://localhost:9870](http://localhost:9870); **Overview** should show `active` and **Live Nodes = 1**.
2. Go to **Utilities → Browse the file system** and open `/lab1/input`.
3. Expect `input.txt` and `backup.txt`, each **14 B**.

**If `start-dfs.cmd` stalls** (no NameNode/DataNode in `jps`, or the daemon windows close immediately), start each daemon in its own terminal and keep both open:

```powershell
# Terminal 1
hdfs namenode
# Terminal 2
hdfs datanode
# Terminal 3, once both log that they started
jps
.\Practical-01-HDFS-Operations\scripts\run_hdfs_lab.ps1
```

| Symptom | Fix |
|---------|-----|
| `Connection refused ... localhost:9000` | NameNode not up yet; wait, or start it manually as above |
| `Name node is in safe mode` | Wait for the DataNode to report, or `hdfs dfsadmin -safemode leave` |
| `jps` hangs or is not found | Check `JAVA_HOME` and that `%JAVA_HOME%\bin` is on `PATH` |
| `mv: ... File exists` | Run `hdfs dfs -rm -f /lab1/input/backup.txt` (the script does this) |

---

## Layout

```text
Practical-01-HDFS-Operations/
├── README.md
├── data/
│   ├── input.txt
│   └── downloaded_input.txt
├── screenshots/
│   ├── 01_hdfs_daemons_and_mkdir.png
│   ├── 02_hdfs_put_ls_cat.png
│   ├── 03_hdfs_cp_mv_get.png
│   ├── 04_hdfs_daemons_mkdir_local_file.png
│   └── 05_hdfs_cp_mv_get_workspace.png
└── scripts/
    └── run_hdfs_lab.ps1
```

---

## Viva Q&A

<details>
<summary><b>Click to expand: viva solutions (20 questions)</b></summary>

**Q1. What is HDFS and why not a local POSIX/NTFS filesystem for big data?**  
HDFS targets large files, sequential reads, and commodity hardware: blocks, replication, and a single namespace across many machines.

**Q2. NameNode vs DataNode?**  
NameNode: tree and block locations. DataNodes: block bytes and heartbeats.

**Q3. Does `-mv` copy block bytes?**  
Usually no on the same cluster (metadata rename). Cross-filesystem moves may copy then delete.

**Q4. What does `-put` do?**  
The client splits the file, asks the NameNode for DataNode pipelines, streams blocks, then the NameNode records the inode.

**Q5. Why `-mkdir -p`?**  
Creates missing parents and is idempotent if the path already exists.

**Q6. Block report?**  
A DataNode lists the block IDs it stores so the NameNode can rebuild the block map.

**Q7. Replication factor?**  
Copies per block. Labs often use `1`; production commonly uses `3`.

**Q8. NameNode process dies?**  
New namespace ops fail. Bytes remain on DataNodes until the NameNode (or HA) returns.

**Q9. Why is directory size 0 in `ls`?**  
Directories are metadata. List the directory to see children.

**Q10. `-put` vs `-copyFromLocal`?**  
Aliases on current Hadoop.

**Q11. `-get` vs `-copyToLocal`?**  
Aliases.

**Q12. Relative `-put` failed?**  
The Hadoop client may not share the shell working directory. Use a path the client can resolve.

**Q13. What is `supergroup`?**  
The HDFS group on the file; the formatting/start user is typically the first superuser.

**Q14. FsImage vs EditLog?**  
Checkpoint of the namespace vs write-ahead log of mutations.

**Q15. Random in-place edits like a local disk?**  
Classic HDFS is append-oriented / write-once, not arbitrary mid-file updates.

**Q16. Heartbeat?**  
Periodic DataNode → NameNode RPC. Missed heartbeats mark the node dead; re-replication follows.

**Q17. Confirm HDFS without `jps`?**  
`hdfs dfsadmin -report` or the NameNode web UI (often port `9870` on Hadoop 3).

**Q18. Why keep `downloaded_input.txt`?**  
Proof that `-get` reconstructed the same payload locally.

**Q19. How to stop safely?**  
`stop-dfs.sh` or `stop-dfs.cmd`. Killing JVMs can leave an unclean NameNode shutdown.

**Q20. How does this differ from Practical 02?**  
This lab is **storage**. Practical 02 is **compute** (MapReduce on YARN) using HDFS for I/O.

</details>

---

## References

- [HDFS Architecture](https://hadoop.apache.org/docs/stable/hadoop-project-dist/hadoop-hdfs/HdfsDesign.html)
- [FileSystem Shell](https://hadoop.apache.org/docs/stable/hadoop-project-dist/hadoop-common/FileSystemShell.html)

---

## Quick reference cheatsheet

| Task | PowerShell | Bash |
|------|------------|------|
| Start HDFS | `start-dfs.cmd` | `start-dfs.sh` |
| Stop HDFS | `stop-dfs.cmd` | `stop-dfs.sh` |
| List JVMs | `jps` | `jps` |
| Create dirs | `hdfs dfs -mkdir -p /lab1/input` | same |
| List | `hdfs dfs -ls /lab1` | same |
| Upload | `hdfs dfs -put -f <local> /lab1/input/` | same |
| Print | `hdfs dfs -cat /lab1/input/input.txt` | same |
| Copy | `hdfs dfs -cp /lab1/input/input.txt /lab1/input/input_backup.txt` | same |
| Rename | `hdfs dfs -mv /lab1/input/input_backup.txt /lab1/input/backup.txt` | same |
| Download | `hdfs dfs -get /lab1/input/input.txt Practical-01-HDFS-Operations/data/downloaded_input.txt` | same |
| Delete | `hdfs dfs -rm -r /lab1` | same |
| Write local sample | `Set-Content -Encoding ascii ... "Hello Hadoop"` | `printf 'Hello Hadoop\n' > .../input.txt` |
| Web UI (Hadoop 3) | NameNode often `http://localhost:9870` | same |
