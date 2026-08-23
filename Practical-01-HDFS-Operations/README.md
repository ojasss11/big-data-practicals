# Practical 01 — HDFS Operations

[![Hadoop](https://img.shields.io/badge/Hadoop-HDFS-yellow?logo=apachehadoop&logoColor=white)](https://hadoop.apache.org/docs/stable/hadoop-project-dist/hadoop-hdfs/HdfsDesign.html)
[![Lab](https://img.shields.io/badge/Lab-01-blue)](#)
[![Course](https://img.shields.io/badge/Course-03023401PE02-informational)](#)

> Hands-on verification of **Hadoop Distributed File System (HDFS)** daemons, namespace operations, and data movement between the local filesystem and the cluster.

---

## 1. Aim

To start HDFS daemons on a local Hadoop installation, create a hierarchical namespace, upload and inspect files, and perform **copy**, **move/rename**, and **download** operations while recording expected versus actual outputs.

**Learning outcomes**

- Distinguish **NameNode** (metadata) from **DataNode** (block storage).
- Use the `hdfs dfs` CLI for POSIX-like operations (`mkdir`, `put`, `ls`, `cat`, `cp`, `mv`, `get`).
- Confirm cluster health with `jps` after `start-dfs`.

---

## 2. Architecture — NameNode and DataNode

HDFS is a **write-once, read-many** distributed filesystem. A file is split into **blocks** (default 128 MB in modern Hadoop). Clients talk to the NameNode for metadata and to DataNodes for block bytes.

```
                    ┌─────────────────────────────┐
                    │         Client / CLI        │
                    │   hdfs dfs -put / -get …    │
                    └─────────────┬───────────────┘
                                  │ metadata (paths, blocks, replicas)
                    ┌─────────────▼───────────────┐
                    │          NameNode           │
                    │  • namespace (inodes)       │
                    │  • block → DataNode map     │
                    │  • FsImage + EditLog        │
                    └─────────────┬───────────────┘
                                  │ heartbeats / block reports
              ┌───────────────────┼───────────────────┐
              ▼                   ▼                   ▼
        ┌──────────┐        ┌──────────┐        ┌──────────┐
        │ DataNode │        │ DataNode │        │ DataNode │
        │  blocks  │        │  blocks  │        │  blocks  │
        └──────────┘        └──────────┘        └──────────┘
```

| Component | Role | Failure impact |
|-----------|------|----------------|
| **NameNode** | Single source of truth for the directory tree and block locations. Serves `mkdir`, `ls`, `mv`. Does **not** store file contents. | Cluster is unusable for namespace ops until NameNode is restored (or HA failover). |
| **DataNode** | Stores and serves HDFS blocks. Sends heartbeats and block reports. | Lost replicas are re-replicated from remaining copies if replication factor > 1. |
| **Secondary NameNode** (optional) | Periodically checkpoints FsImage + edits. **Not** a hot standby. | Checkpointing lags; NameNode recovery from edits takes longer. |

On this lab (Windows, single-node), `jps` typically shows **NameNode** + **DataNode** after `start-dfs.cmd`. Replication is often `1`, so DataNode loss is not masked by extra replicas.

---

## 3. Environment used in this lab

| Item | Value |
|------|--------|
| OS | Windows 10 / 11 (PowerShell) |
| Hadoop home | `C:\hadoop` |
| Project root | `C:\hadoop\big-data-practicals` |
| HDFS path | `/lab1/input` |
| Local input | `Practical-01-HDFS-Operations/data/input.txt` |
| HDFS owner / group | `OJAS` / `supergroup` |

---

## 4. Step-by-step commands

Run from `C:\hadoop\big-data-practicals`. Ensure `HADOOP_HOME` and `PATH` include Hadoop `bin` and `sbin`.

### 4.1 Start HDFS and create the namespace

```powershell
jps
start-dfs.cmd
jps
hdfs dfs -mkdir -p /lab1/input
hdfs dfs -ls /lab1
```

**Expected after second `jps`:** processes named `NameNode` and `DataNode` (plus `Jps`).

**Actual (this run):** `6080 NameNode`, `48792 DataNode`, `25448 Jps`.

**Expected `ls`:** one directory `/lab1/input`.

**Actual:**

```text
Found 1 items
drwxr-xr-x   - OJAS supergroup          0 2026-08-21 10:54 /lab1/input
```

![HDFS daemons and mkdir](screenshots/01_hdfs_daemons_and_mkdir.png)

*Figure 1 — `jps` before/after `start-dfs.cmd`, then `mkdir` and `ls`.*

![Daemons, mkdir, and local file](screenshots/04_hdfs_daemons_mkdir_local_file.png)

*Figure 2 — Same daemon start plus local `input.txt` creation (`Hello Hadoop`).*

### 4.2 Prepare local data and upload (`put`), list (`ls`), print (`cat`)

```powershell
"Hello Hadoop" | Out-File -FilePath Practical-01-HDFS-Operations\data\input.txt -Encoding ascii
Get-Content Practical-01-HDFS-Operations\data\input.txt

hdfs dfs -put -f "C:/hadoop/big-data-practicals/Practical-01-HDFS-Operations/data/input.txt" /lab1/input/
hdfs dfs -ls /lab1/input
hdfs dfs -cat /lab1/input/input.txt
```

> On Windows, prefer **absolute** paths for `-put`. Relative paths can fail if Hadoop’s working directory is not the project folder.

**Expected `cat`:** `Hello Hadoop`

**Actual `ls`:** file size **14** bytes, path `/lab1/input/input.txt` (timestamp `2026-08-21 10:58`).

**Actual `cat`:** `Hello Hadoop`

![put, ls, cat](screenshots/02_hdfs_put_ls_cat.png)

*Figure 3 — Upload with `-put -f`, verify with `-ls` and `-cat`.*

### 4.3 Copy, rename/move, and download (`get`)

```powershell
hdfs dfs -cp /lab1/input/input.txt /lab1/input/input_backup.txt
hdfs dfs -mv /lab1/input/input_backup.txt /lab1/input/backup.txt
hdfs dfs -ls /lab1/input
hdfs dfs -get /lab1/input/input.txt "C:/hadoop/big-data-practicals/Practical-01-HDFS-Operations/data/downloaded_input.txt"
```

| Operation | Semantics |
|-----------|-----------|
| `-cp` | Duplicate inode + blocks (new file in the same directory). |
| `-mv` | Rename within the namespace (cheap metadata operation; no block recopy if same filesystem). |
| `-get` | Copy bytes from HDFS to the local disk. |

**Expected `ls` after `mv`:** `input.txt` and `backup.txt` (not `input_backup.txt`).

**Actual:**

```text
Found 2 items
-rw-r--r--   1 OJAS supergroup         14 2026-08-21 10:59 /lab1/input/backup.txt
-rw-r--r--   1 OJAS supergroup         14 2026-08-21 10:58 /lab1/input/input.txt
```

Local copy: `data/downloaded_input.txt` contains `Hello Hadoop`.

![cp, mv, get](screenshots/03_hdfs_cp_mv_get.png)

*Figure 4 — Copy, rename, list, and download.*

![Workspace view of the same operations](screenshots/05_hdfs_cp_mv_get_workspace.png)

*Figure 5 — Same CLI sequence with explorer context.*

---

## 5. Expected vs actual outputs (summary)

| Step | Expected | Actual (lab, 2026-08-21) |
|------|----------|---------------------------|
| `jps` before DFS | Only `Jps` | `22488 Jps` |
| `jps` after `start-dfs` | NameNode + DataNode | PIDs `6080` / `48792` |
| `mkdir -p /lab1/input` | Path exists | Listed under `/lab1` |
| Local `input.txt` | `Hello Hadoop` | `Hello Hadoop` |
| `-put` | File in HDFS | 14 bytes, owner `OJAS` |
| `-cat` | `Hello Hadoop` | `Hello Hadoop` |
| `-cp` then `-mv` | `backup.txt` + `input.txt` | Both files, 14 bytes each |
| `-get` | Local `downloaded_input.txt` | Content matches source |

---

## 6. Command cheat sheet

| Command | Purpose |
|---------|---------|
| `jps` | List JVM processes (Hadoop daemons). |
| `start-dfs.cmd` / `stop-dfs.cmd` | Start / stop NameNode + DataNode (Windows). |
| `hdfs dfs -mkdir -p <path>` | Create directories, including parents. |
| `hdfs dfs -ls [-R] <path>` | List files (recursive with `-R`). |
| `hdfs dfs -put [-f] <local> <hdfs>` | Upload (`-f` overwrites). |
| `hdfs dfs -cat <hdfs>` | Print file contents. |
| `hdfs dfs -cp <src> <dst>` | Copy inside HDFS. |
| `hdfs dfs -mv <src> <dst>` | Move or rename. |
| `hdfs dfs -get <hdfs> <local>` | Download to local disk. |
| `hdfs dfs -rm [-r] <path>` | Delete (use with care). |

---

## 7. Folder layout (this practical)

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
```

---

## 8. Viva voce — Q&A

**Q1. What is HDFS and why not a local NTFS/ext4 filesystem for big data?**  
HDFS is designed for large files, sequential reads, and commodity hardware. It stores data in blocks with replication, and metadata is centralized so thousands of machines can be addressed as one namespace.

**Q2. Difference between NameNode and DataNode?**  
NameNode holds the filesystem tree and block locations (metadata). DataNodes store actual block data and report health via heartbeats.

**Q3. Does `hdfs dfs -mv` copy block bytes?**  
Usually no, when source and destination are on the same HDFS cluster: it is a metadata rename. Cross-filesystem moves may copy then delete.

**Q4. What does `hdfs dfs -put` do internally?**  
The client splits the file into blocks, asks the NameNode for DataNode pipelines, and streams bytes to DataNodes. The NameNode then records the new inode and block IDs.

**Q5. Why is `-mkdir -p` used?**  
`-p` creates missing parent directories (`/lab1` then `/lab1/input`) and does not fail if they already exist.

**Q6. What is a block report?**  
A DataNode periodically tells the NameNode which block IDs it holds so the NameNode can rebuild the block map after restart.

**Q7. What is replication factor?**  
How many copies of each block exist. Lab clusters often use `1`; production typically uses `3`.

**Q8. What happens if the NameNode process dies?**  
New namespace operations fail. Existing DataNodes still hold bytes, but clients cannot resolve paths until the NameNode is back (or HA takes over).

**Q9. `ls` shows size 0 for directories. Why?**  
Directories are metadata-only; size 0 does not mean “empty of children.” Use `ls` on the directory to see files.

**Q10. Difference between `-put` and `-copyFromLocal`?**  
On current Hadoop they are aliases. Historically `-copyFromLocal` refused CRC sources; today both upload local files.

**Q11. Difference between `-get` and `-copyToLocal`?**  
Also aliases: both download HDFS files to the local filesystem.

**Q12. Why did a relative `-put` fail on Windows?**  
The Hadoop client may resolve relative paths against a different working directory than PowerShell’s. Absolute paths (`C:/...`) avoid that.

**Q13. What does `supergroup` mean in `ls` output?**  
HDFS group of the file. The first superuser is typically the OS user who formatted/started HDFS (`OJAS` here).

**Q14. What is `FsImage` vs `EditLog`?**  
`FsImage` is a checkpoint of the namespace. `EditLog` is a write-ahead log of mutations. Together they reconstruct NameNode state.

**Q15. Can you edit a file in the middle of an HDFS file like on NTFS?**  
Classic HDFS is append-oriented (and originally write-once). Random in-place updates of arbitrary offsets are not the HDFS model.

**Q16. What is a heartbeat?**  
A periodic DataNode → NameNode RPC. Missing heartbeats mark the DataNode dead; the NameNode schedules re-replication.

**Q17. How do you confirm HDFS is running without `jps`?**  
`hdfs dfsadmin -report` (if configured) or browse the NameNode web UI (often port `9870` on Hadoop 3).

**Q18. Why keep `downloaded_input.txt` in `data/`?**  
It is evidence that `-get` reconstructed the same 14-byte payload locally.

**Q19. Safe way to stop the cluster?**  
`stop-dfs.cmd` (Windows) or `stop-dfs.sh` (Linux). Killing JVMs with Task Manager can leave NameNode in an unclean shutdown.

**Q20. How is this practical different from Practical 02?**  
This lab is **storage and namespace**. Practical 02 uses HDFS as input/output for a **MapReduce** computation (YARN + mappers/reducers).

---

## 9. References

- [HDFS Architecture](https://hadoop.apache.org/docs/stable/hadoop-project-dist/hadoop-hdfs/HdfsDesign.html)
- [FileSystem Shell](https://hadoop.apache.org/docs/stable/hadoop-project-dist/hadoop-common/FileSystemShell.html)
