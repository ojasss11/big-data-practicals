<p align="center">
  <a href="https://spark.apache.org/docs/latest/ml-features.html"><img src="https://img.shields.io/badge/Apache%20Spark-NLP%20%26%20MLlib-E25A1C?logo=apachespark&logoColor=white" alt="Spark MLlib"></a>
  <a href="https://spark.apache.org/docs/latest/api/python/"><img src="https://img.shields.io/badge/PySpark-Pipeline-3776AB?logo=python&logoColor=white" alt="PySpark"></a>
  <a href="https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-09-Twitter-Sentiment-Spark/notebooks/Practical_9_BDFDS.ipynb"><img src="https://colab.research.google.com/assets/colab-badge.svg" alt="Open in Colab"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
</p>

<h1 align="center">Practical 09 — Twitter Sentiment Analysis with Apache Spark</h1>

<p align="center">
  Distributed 3-class sentiment classification (<code>Negative</code>, <code>Neutral</code>, <code>Positive</code>) using a structured <strong>PySpark MLlib Pipeline</strong> (Regex cleaning, <code>RegexTokenizer</code>, <code>StopWordsRemover</code>, TF-IDF, and <code>LogisticRegression</code>).
</p>

<p align="center"><a href="../README.md">← Back to repository</a></p>

---

## Aim

Build, train, and evaluate a distributed **Twitter Sentiment Analysis** pipeline using **Apache Spark SQL & MLlib (`pyspark.ml`)** on 36 labeled tweet-style messages (`Negative`, `Neutral`, `Positive`), with dynamic schema/metric assertions and clean `SparkSession` shutdown.

---

## Spark Sentiment Pipeline Architecture

```text
Labeled Tweets (36 rows: tweet_id, tweet, label)
   │
   ├── Spark SQL Regex Cleaning (lowercase, strip URLs/@mentions/#hashtags/punctuation)
   ├── randomSplit([0.75, 0.25], seed=42) ──▶ train_df / test_df
   │
   ▼
PySpark Pipeline (5 stages)
   ├── Stage 1 (Transformer): RegexTokenizer     -> clean_tweet -> tokens
   ├── Stage 2 (Transformer): StopWordsRemover   -> tokens -> filtered_tokens
   ├── Stage 3 (Transformer): HashingTF          -> filtered_tokens -> raw_features (256 dims)
   ├── Stage 4 (Estimator)  : IDF                -> raw_features -> features (TF-IDF)
   └── Stage 5 (Estimator)  : LogisticRegression -> features -> prediction (0.0 / 1.0 / 2.0)
          │
          ▼
   MulticlassClassificationEvaluator (Accuracy, Weighted Precision, Weighted Recall, F1)
```

| Stage | Component | Purpose |
|-------|-----------|---------|
| Preprocessing | `F.regexp_replace` + `F.lower` | Removes noise (URLs, `@mentions`, `#hashtags`, punctuation) in Spark SQL |
| Tokenization | `RegexTokenizer` | Splits cleaned text on whitespace into word tokens |
| Stop-word Removal | `StopWordsRemover` | Filters common English stop-words (`the`, `is`, `at`, etc.) |
| Feature Extraction | `HashingTF` + `IDF` | Converts token lists into TF-IDF feature vectors |
| Classification | `LogisticRegression` | Learns multinomial weights for `Negative`, `Neutral`, and `Positive` |

---

## Execution Steps

### Google Colab

**1-Click Windows Explorer Launch:** Double-click [OPEN_PRACTICAL_9_COLAB.bat](OPEN_PRACTICAL_9_COLAB.bat) inside `Practical-09-Twitter-Sentiment-Spark/` to open the notebook directly in Google Colab.

1. Open the notebook via the **Open in Colab** badge above (or [OPEN_PRACTICAL_9_COLAB.bat](OPEN_PRACTICAL_9_COLAB.bat)).
2. Run **Runtime → Run all**.
3. Verify the final cell prints `RESULT: 8/8 checks passed.` and `SparkSession stopped. Practical completed successfully.`

### Local Jupyter

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1          # macOS/Linux: source .venv/bin/activate
pip install pyspark jupyter
jupyter notebook Practical-09-Twitter-Sentiment-Spark/notebooks/Practical_9_BDFDS.ipynb
```

> [!NOTE]
> PySpark requires **Java 11 or 17** (`JAVA_HOME` set and `java` on `PATH`) when running locally.

Then select **Run → Run All Cells**.

---

## Line-by-Line Explanation for Faculty

| Stage / API | What It Does Internally |
|---|---|
| `SparkSession.builder.master("local[*]").getOrCreate()` | Starts a local Spark driver using all CPU cores with `spark.sql.shuffle.partitions=4`. |
| `spark.createDataFrame(tweets, ["tweet_id", "tweet", "label"])` | Loads 36 balanced tweets (`12` Negative `0.0`, `12` Neutral `1.0`, `12` Positive `2.0`) and enforces `IntegerType`/`StringType`/`DoubleType` schema. |
| `F.regexp_replace(F.lower(F.col("tweet")), ...)` | Normalizes tweet text in Spark SQL/Catalyst (lowercases and strips URLs, `@mentions`, `#hashtags`, punctuation, extra spaces). |
| `df_clean.randomSplit([0.75, 0.25], seed=42)` | Deterministically splits cleaned tweets into cached training and test DataFrames. |
| `RegexTokenizer` → `StopWordsRemover` | Splits `clean_tweet` on `\s+` into `tokens`, then removes common English stop-words (`filtered_tokens`). |
| `HashingTF(numFeatures=256)` → `IDF(minDocFreq=1)` | Converts token lists into 256-dim term-frequency vectors, then scales by inverse document frequency (fit on `train_df` only). |
| `LogisticRegression(maxIter=30, regParam=0.05)` | Trains a multinomial classifier over TF-IDF features to predict `0.0` (Negative), `1.0` (Neutral), or `2.0` (Positive). |
| `MulticlassClassificationEvaluator` | Evaluates test-set `accuracy`, `f1`, `weightedPrecision`, and `weightedRecall`, plus inference on 3 unseen tweets. |
| `spark.stop()` | Releases cached DataFrames and shuts down the Spark JVM (`_jsc is None`). |

---

## Expected Outputs

- **Dataset:** 36 labeled tweets (`12` Negative `0.0`, `12` Neutral `1.0`, `12` Positive `2.0`), split ~75% train / ~25% test (`seed=42`).
- **Evaluation & Unseen Inference:** `Accuracy >= 0.50`, `F1 Score >= 0.45`, and unseen tweets classified into `Positive`, `Negative`, and `Neutral`.
- **Final Verification:**
  ```text
  ===== FINAL VERIFICATION =====
   1. Labeled dataset = 36 tweets      : PASS (36 rows)
   2. Clean tweets non-empty           : PASS (0 empty)
   3. Train/test split valid           : PASS (.../...)
   4. NLP Pipeline stages = 5          : PASS (Tokenizer->StopWords->TF->IDF->LR)
   5. Test predictions non-empty       : PASS (... rows)
   6. Valid sentiment classes          : PASS (['Negative', 'Neutral', 'Positive'])
   7. Accuracy >= 0.50                 : PASS (...)
   8. F1 Score >= 0.45                 : PASS (...)
  ==============================
  RESULT: 8/8 checks passed.
  SparkSession stopped. Practical completed successfully.
  ```

---

## Layout

```text
Practical-09-Twitter-Sentiment-Spark/
├── README.md
└── notebooks/
    └── Practical_9_BDFDS.ipynb
```

---

## Viva Q&A

**Q1. Why use TF-IDF (`HashingTF` + `IDF`) instead of raw word counts (`CountVectorizer`)?**  
Raw term frequency gives high weight to frequent words across all documents. **IDF** (Inverse Document Frequency) down-weights words that appear in many tweets and boosts words that are distinctive to a particular sentiment class.

**Q2. What is the difference between `HashingTF` and `CountVectorizer` in Spark MLlib?**  
`HashingTF` hashes tokens into a fixed-size vector (`numFeatures=256`) in a single pass with no vocabulary fitting step, making it fast and stateless (though hash collisions are possible). `CountVectorizer` is an `Estimator` that builds an exact vocabulary dictionary on `fit()`.

**Q3. Why should `IDF` be inside the `Pipeline` rather than fit on the entire dataset before splitting?**  
Fitting `IDF` on the full dataset leaks test-set document frequencies into training features. Inside `Pipeline`, `idf.fit()` runs only on `train_df` and `transform()` applies those weights to `test_df`.

**Q4. Why do we clean tweets with Spark SQL (`F.regexp_replace`) instead of a Python UDF?**  
Built-in Spark SQL expressions execute natively in the JVM/Catalyst engine without Python-JVM serialization overhead, making them orders of magnitude faster at scale than Python UDFs.

**Q5. How would you scale this pipeline to live Twitter/X streams?**  
Read tweets from Apache Kafka using Spark Structured Streaming (`spark.readStream.format("kafka")`), apply the saved `PipelineModel.transform(stream_df)` to each micro-batch, and write sentiment counts to a sink such as Delta Lake, console, or a dashboard.

