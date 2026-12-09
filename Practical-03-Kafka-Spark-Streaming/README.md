<p align="center">
  <a href="https://kafka.apache.org/34/documentation.html"><img src="https://img.shields.io/badge/Apache%20Kafka-3.4.0%20KRaft-black?logo=apachekafka&logoColor=white" alt="Apache Kafka 3.4.0"></a>
  <a href="https://spark.apache.org/docs/3.5.0/structured-streaming-programming-guide.html"><img src="https://img.shields.io/badge/Apache%20Spark-3.5.9%20Structured%20Streaming-orange?logo=apachespark&logoColor=white" alt="Apache Spark"></a>
  <a href="https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-03-Kafka-Spark-Streaming/notebooks/Practical_3_BDFDS.ipynb"><img src="https://colab.research.google.com/assets/colab-badge.svg" alt="Open in Colab"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
</p>

<h1 align="center">Practical 03 — Kafka + Spark Structured Streaming</h1>

<p align="center">
  Publish JSON sensor events to Kafka, consume them with Spark Structured Streaming,<br>
  and aggregate per device over 10-second tumbling windows.
</p>

<p align="center"><a href="../README.md">← Back to repository</a></p>

---

## Aim

Build a real-time pipeline in which a Python producer publishes sensor readings to the Kafka topic `sensor-data`, and Spark Structured Streaming parses the JSON and computes the average temperature, average humidity and reading count per device in 10-second event-time windows.

**Outcomes**

- Run a single-node Kafka 3.4.0 broker in **KRaft** mode (no ZooKeeper)
- Produce and consume messages with `kafka-python-ng` and the Kafka CLI
- Read Kafka as a streaming source with `spark-sql-kafka-0-10`
- Apply `from_json`, watermarking and `window()` aggregation

---

## Architecture

```mermaid
flowchart LR
  P["Python producer\nkafka-python-ng\n40 JSON events"]
  K[("Kafka 3.4.0 (KRaft)\nlocalhost:9092\ntopic: sensor-data\n1 partition, RF 1")]
  S["Spark 3.5.9\nreadStream.format(kafka)"]
  J["from_json → event_ts\nwatermark 5 s"]
  W["window(event_ts, 10 s)\ngroupBy device\navg temp / humidity, count"]
  C["Console sink\noutputMode update"]
  M["Memory sink\noutputMode complete\ntable windowed_metrics"]
  Q["spark.sql\nresult table + checks"]
  P --> K --> S --> J --> W
  W --> C
  W --> M --> Q
```

```text
 Producer ──JSON──► Kafka (KRaft) ──► Spark readStream ──► from_json ──► 10 s tumbling window ─┬─► console sink
                    topic sensor-data                       + watermark 5 s   per device       └─► memory sink ──► spark.sql
```

| Component | Configuration |
|-----------|---------------|
| Kafka | `kafka_2.13-3.4.0`, combined broker + controller (`config/kraft/server.properties`), storage formatted with `kafka-storage.sh random-uuid` + `format` |
| Topic | `sensor-data`, 1 partition, replication factor 1 |
| Event schema | `device` (string), `temperature` (double), `humidity` (double), `event_time` (ISO-8601 UTC string) |
| Spark | `pyspark==3.5.9`, `local[*]`, package `org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.9`, `spark.sql.shuffle.partitions=2` |
| Source | `startingOffsets=latest`, `failOnDataLoss=false` |
| Aggregation | `withWatermark("event_ts", "5 seconds")` → `groupBy(window(event_ts, "10 seconds"), device)` |
| Sinks | `console` (`update`) for driver logs, and `memory` (`complete`) as table `windowed_metrics`, queried with `spark.sql`; both use `trigger(processingTime="2 seconds")` |

> [!NOTE]
> A **tumbling** window is a fixed-size, non-overlapping window (`window(col, "10 seconds")` with no slide duration). Every event belongs to exactly one window.

---

## Run on Google Colab

> [!IMPORTANT]
> Run this notebook on **Google Colab (Linux)**, not on local Windows. It uses `apt-get`, `bash`, `/content` paths and the Kafka `.sh` scripts, and starts the broker as a Linux subprocess.

**1-Click Windows Explorer Launch:** Double-click [OPEN_PRACTICAL_3_COLAB.bat](OPEN_PRACTICAL_3_COLAB.bat) inside `Practical-03-Kafka-Spark-Streaming/` to open the notebook directly in Google Colab.

1. Open the notebook with the **Open in Colab** badge above (or [OPEN_PRACTICAL_3_COLAB.bat](OPEN_PRACTICAL_3_COLAB.bat)), or upload [`notebooks/Practical_3_BDFDS.ipynb`](notebooks/Practical_3_BDFDS.ipynb) at [colab.research.google.com](https://colab.research.google.com/).
2. Use a fresh runtime: **Runtime → Disconnect and delete runtime**, then reconnect.
3. **Runtime → Run all**, or run the cells top to bottom. Do not skip cells: later cells use `kafka_proc`, `spark` and `streaming_queries`.
4. Wait for section 12 to print `RESULT: 11/11 checks passed.` (it raises `AssertionError` if any check fails).
5. Section 13 stops Spark and the Kafka broker; then disconnect the runtime.

The notebook's sections (the table of contents is in Colab's left sidebar):

| Section | Stage |
|---------|-------|
| 1. Environment setup | Python 3 check, OpenJDK 17 + `JAVA_HOME`, `pip install pyspark==3.5.9 kafka-python-ng` |
| 2. Download Kafka 3.4.0 | Check port 9092, download and extract Kafka, check CLI tools |
| 3. Start Kafka in KRaft mode | Format KRaft storage, start the broker, wait for port 9092, API-versions check |
| 4. Create the topic and smoke-test it | Create and describe `sensor-data`, send one test event, read it back |
| 5. Spark session and Kafka source | Spark with the Kafka connector, `readStream` from `sensor-data` |
| 6. Parse JSON and define the window | `from_json`, 5 s watermark, `window(event_ts, "10 seconds")` per device |
| 7. Start the streaming queries | Console and memory sinks; waits until both have fixed their starting offsets |
| 8. Produce sensor events | 40 events, 0.5 s apart, each acknowledged by the broker |
| 9. Drain and stop | `processAllAvailable()` on both queries, then stop them and check for errors |
| 10. Windowed results | `spark.sql` over `windowed_metrics`: window table and per-device totals |
| 11. Inspect the raw topic | First 5 messages via `kafka-console-consumer.sh` |
| 12. Final verification | 11 live checks (details below) |
| 13. Cleanup | Stop Spark and Kafka |

<details>
<summary><b>Click to expand: Colab troubleshooting</b></summary>

| Symptom | Fix |
|---------|-----|
| `Kafka did not become ready` | Check `/content/kafka-server.log`, then restart the runtime and run all cells again. |
| `Port already in use` on 9092 | An old broker is still running. Restart the runtime. |
| Plain `java -version` prints 21 | Expected: Colab's default `java` on `PATH` is 21. The notebook checks `$JAVA_HOME/bin/java` (17), which Kafka and Spark use. |
| `dataproc-spark-connect ... requires pyspark~=4.0.0` | Harmless pip warning; this lab pins `pyspark==3.5.9`. |
| `Failed to find data source: kafka` | The `spark.jars.packages` coordinate must match the PySpark version (`3.5.9`, Scala `2.12`). |
| Console-sink batches not shown in Colab | The console sink writes to the Spark driver's stdout, which Colab often hides. Use the section 10 output, which reads the memory sink with `spark.sql`. |
| `Streaming queries did not initialise within 60 seconds` | Spark is still downloading the Kafka connector, or the broker is down. Check `/content/kafka-server.log`, then re-run from section 5. |
| `Readings aggregated` below 40 | Some events were produced before the query fixed its `latest` offsets. Re-run from section 5; the check only requires more than 0. |

</details>

---

## Line-by-Line Explanation for Faculty

| Stage / API / Flag | What It Does Internally |
|---|---|
| `kafka-storage.sh random-uuid` & `format -t <uuid> -c server.properties` | Initializes the KRaft metadata log directory (`__cluster_metadata`) with a unique cluster ID so Kafka runs without ZooKeeper. |
| `kafka-server-start.sh config/kraft/server.properties` | Launches a single combined Kafka broker + KRaft controller process listening on `localhost:9092`. |
| `kafka-topics.sh --create --topic sensor-data --partitions 1 --replication-factor 1` | Registers the `sensor-data` topic in KRaft metadata with 1 partition and replication factor 1 (single-broker lab). |
| `KafkaProducer(value_serializer=lambda v: json.dumps(v).encode("utf-8"))` | Serializes each Python sensor dict into UTF-8 JSON bytes and publishes it to `sensor-data`; `.get(timeout=10)` awaits broker ack. |
| `spark.readStream.format("kafka").option("subscribe", "sensor-data")` | Connects Spark Structured Streaming to Kafka using `spark-sql-kafka-0-10`; each Kafka message arrives as binary `key`/`value` + `offset`/`timestamp`. |
| `from_json(col("value").cast("string"), sensor_schema)` | Casts raw Kafka bytes to UTF-8 string and parses JSON fields (`device`, `temperature`, `humidity`, `event_time`) into typed Spark columns. |
| `withWatermark("event_ts", "5 seconds")` | Tracks event-time progress (`max(event_ts) - 5s`) so Spark can safely finalize closed windows and bound state memory. |
| `groupBy(window(col("event_ts"), "10 seconds"), col("device"))` | Assigns each event to a non-overlapping 10-second tumbling window and computes `avg(temperature)`, `avg(humidity)`, and `count` per device. |
| `.format("memory").queryName("windowed_metrics").outputMode("complete")` | Materializes the full aggregated window table in driver memory so `spark.sql(...)` can query live results directly. |
| `q.processAllAvailable()` | Blocks until Spark drains all Kafka offsets currently available in `sensor-data` before stopping the streaming queries. |
| Section 12 Dynamic Checks (`11/11`) | Queries live Python, Java 17, port `9092`, topic metadata, partition end offset, Spark `lastProgress`, null counts, and window widths (`10s`). |

---

## Expected output

The producer prints 40 acknowledgements on partition 0 at offsets 1–40; offset 0 is the earlier test event:

```text
01 -> {'device': 'D01', 'temperature': 25.5, 'humidity': 70.7, 'event_time': '...'} | partition=0, offset=1
...
40 -> {'device': 'D02', 'temperature': 31.61, 'humidity': 66.62, 'event_time': '...'} | partition=0, offset=40

PASS: 40 sensor events were published to Kafka.
```

Section 10 prints the 10-second tumbling-window table from the memory sink. Values and timestamps are random; with 40 events over about 20 s, expect around 3 windows × 3 devices:

```text
10-second tumbling window aggregation (memory sink -> spark.sql):

+-------------------+-------------------+------+---------------+------------+-------------+
|window_start       |window_end         |device|avg_temperature|avg_humidity|reading_count|
+-------------------+-------------------+------+---------------+------------+-------------+
|2026-12-09 04:09:40|2026-12-09 04:09:50|D01   |29.64          |64.96       |2            |
|2026-12-09 04:09:40|2026-12-09 04:09:50|D02   |31.51          |57.8        |2            |
|2026-12-09 04:09:40|2026-12-09 04:09:50|D03   |29.91          |48.47       |3            |
|2026-12-09 04:09:50|2026-12-09 04:10:00|D01   |30.32          |64.58       |6            |
|...                |...                |...   |...            |...         |...          |
+-------------------+-------------------+------+---------------+------------+-------------+

Window rows: 9
Readings aggregated: 40 / 40 published
PASS: windowed aggregation results are available via spark.sql.
```

Section 12 runs live checks and must end with **11/11** (the details vary per run):

```text
===== FINAL VERIFICATION =====
 1. Python 3             : PASS  (3.x.y)
 2. Java 17              : PASS  (JAVA_HOME java major version = 17)
 3. Kafka installation   : PASS  (/content/kafka_2.13-3.4.0)
 4. Kafka broker         : PASS  (process running=True, port 9092 open=True)
 5. Kafka topic          : PASS  (topics = ['sensor-data'])
 6. Python producer      : PASS  (end offset = 41 (expected >= 41))
 7. Spark session        : PASS  (version 3.5.9, active=True)
 8. Spark-Kafka source   : PASS  (KafkaV2[Subscribe[sensor-data]], input rows = 40)
 9. JSON parsing         : PASS  (rows = 9, rows with null fields = 0)
10. Window aggregation   : PASS  (window rows = 9, window sizes (s) = [10])
11. Streaming execution  : PASS  (queries stopped cleanly=True, readings aggregated = 40/40)
==============================
RESULT: 11/11 checks passed.
Practical completed successfully.
```

| # | What is actually checked |
|---|--------------------------|
| 1 | `sys.version_info.major == 3` |
| 2 | `$JAVA_HOME/bin/java -version` reports major version 17 |
| 3 | `kafka-server-start.sh` exists in the extracted Kafka folder |
| 4 | The broker subprocess is alive and `localhost:9092` accepts TCP connections |
| 5 | `sensor-data` appears in the broker's topic list |
| 6 | Partition 0 end offset ≥ 41 (1 smoke-test event + 40 producer events) |
| 7 | `SparkContext` not stopped and version 3.5.x |
| 8 | The memory query's source is Kafka and its total `numInputRows` > 0 |
| 9 | Window rows > 0, and none has a null `device`, `window` or `avg_temperature` |
| 10 | Window rows > 0, and every window is exactly 10 s long |
| 11 | Both queries stopped without exceptions, and aggregated readings > 0 |

---

## Layout

```text
Practical-03-Kafka-Spark-Streaming/
├── README.md
└── notebooks/
    └── Practical_3_BDFDS.ipynb
```

---

## Viva Q&A

**Q1. What is KRaft, and why use it instead of ZooKeeper?**  
KRaft (Kafka Raft) stores cluster metadata in an internal Raft-replicated log managed by controller nodes, so no separate ZooKeeper ensemble is needed. It simplifies deployment and scales to more partitions. Here a single process acts as both broker and controller, after `kafka-storage.sh format` initialises the storage with a cluster ID.

**Q2. What is the difference between a tumbling and a sliding window?**  
A tumbling window has a fixed size and no overlap (`window(ts, "10 seconds")`), so each event falls into exactly one window. A sliding window adds a slide interval smaller than its size (`window(ts, "10 seconds", "5 seconds")`), so windows overlap and one event can be counted in several.

**Q3. What does `withWatermark("event_ts", "5 seconds")` do?**  
It tells Spark how late data may arrive, measured in event time. Once the maximum event time seen passes a window's end plus 5 seconds, Spark finalises that window and drops its state, and later events for it are discarded. Without a watermark, the state of a streaming aggregation grows without bound.

**Q4. Why does the console sink use `update` but the memory sink use `complete`?**  
`update` emits only the window rows that changed in each micro-batch, which keeps console logs short. The memory sink uses `complete`, so its table always holds every window and `spark.sql` sees the full result. `append` would wait for the watermark to close each window. Both queries use `startingOffsets=latest`, so the smoke-test event at offset 0 is skipped and only the 40 producer events are aggregated.

**Q5. Event time vs processing time — which does this lab use?**  
The window uses **event time** (`event_ts`, parsed from the producer's `event_time` field). The 2-second trigger uses **processing time**: it controls how often micro-batches run. Kafka's own `timestamp` column is also kept, as `kafka_timestamp`, but is not used for windowing.

---

## References

- [Kafka 3.4 documentation — KRaft](https://kafka.apache.org/34/documentation.html#kraft)
- [Structured Streaming + Kafka Integration Guide](https://spark.apache.org/docs/3.5.0/structured-streaming-kafka-integration.html)
- [Structured Streaming — Window operations on event time](https://spark.apache.org/docs/3.5.0/structured-streaming-programming-guide.html#window-operations-on-event-time)
