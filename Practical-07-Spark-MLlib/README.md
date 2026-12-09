<p align="center">
  <a href="https://spark.apache.org/docs/latest/ml-pipeline.html"><img src="https://img.shields.io/badge/Apache%20Spark-MLlib-E25A1C?logo=apachespark&logoColor=white" alt="Spark MLlib"></a>
  <a href="https://spark.apache.org/docs/latest/api/python/"><img src="https://img.shields.io/badge/PySpark-DataFrame%20API-3776AB?logo=python&logoColor=white" alt="PySpark"></a>
  <a href="https://colab.research.google.com/github/liamdev07/big-data-practicals/blob/main/Practical-07-Spark-MLlib/notebooks/Practical_7_BDFDS.ipynb"><img src="https://colab.research.google.com/assets/colab-badge.svg" alt="Open in Colab"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
</p>

<h1 align="center">Practical 07 — Classification with Apache Spark MLlib Pipeline</h1>

<p align="center">
  Distributed binary classification using <strong>PySpark MLlib</strong> (<code>VectorAssembler</code>, <code>StandardScaler</code>, <code>RandomForestClassifier</code>) inside a structured <code>Pipeline</code>.
</p>

<p align="center"><a href="../README.md">← Back to repository</a></p>

---

## Aim

Build, train, and evaluate a reproducible machine learning **Pipeline** using **Apache Spark MLlib (`pyspark.ml`)** on the Wisconsin Breast Cancer dataset (569 rows, 30 numeric features, binary target `label`), with dynamic schema/metric assertions and clean `SparkSession` lifecycle management.

---

## Spark MLlib Pipeline Architecture

```text
Spark DataFrame (569 rows, 30 numeric features + DoubleType label)
   │
   ├── randomSplit([0.75, 0.25], seed=42) ──▶ train_df / test_df
   │
   ▼
Pipeline (3 stages)
   ├── Stage 1 (Transformer): VectorAssembler   -> combines 30 columns into raw_features
   ├── Stage 2 (Estimator)  : StandardScaler    -> zero-mean, unit-std -> features
   └── Stage 3 (Estimator)  : RandomForestClassifier (numTrees=100, maxDepth=6)
          │
          ▼
   PipelineModel.transform(test_df) ──▶ predictions (rawPrediction, probability, prediction)
          │
          ▼
   Evaluators: BinaryClassificationEvaluator (AUC-ROC) & MulticlassClassificationEvaluator (Accuracy, Precision, Recall, F1)
```

| Component | Role in Pipeline | Key Benefit |
|-----------|------------------|-------------|
| `VectorAssembler` | Merges scalar feature columns into a single `Vector` | Required input format for Spark MLlib estimators |
| `StandardScaler` | Fits mean/std on `train_df` only; transforms `train_df` & `test_df` | Prevents data leakage across train/test splits |
| `RandomForestClassifier` | Trains an ensemble of 100 decision trees in parallel | Handles non-linear interactions and resists overfitting |
| `Pipeline` / `PipelineModel` | Chains stages into one fit/transform workflow | Ensures identical preprocessing at training and inference |

---

## Execution Steps

### Google Colab

1. Open the notebook via the **Open in Colab** badge above.
2. Run **Runtime → Run all**.
3. Verify the final cell prints `RESULT: 9/9 checks passed.` and `SparkSession stopped. Practical completed successfully.`

### Local Jupyter

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1          # macOS/Linux: source .venv/bin/activate
pip install pyspark scikit-learn pandas jupyter
jupyter notebook Practical-07-Spark-MLlib/notebooks/Practical_7_BDFDS.ipynb
```

> [!NOTE]
> PySpark requires **Java 11 or 17** (`JAVA_HOME` set and `java` on `PATH`) when running locally.

Then select **Run → Run All Cells**.

---

## Expected Outputs

- **Dataset & Split:** `569 rows x 30 features` (`label=0.0`: 212 malignant, `label=1.0`: 357 benign), split ~75% train / ~25% test (`seed=42`).
- **Evaluation Metrics:** `AUC-ROC >= 0.90` (typically ~0.98–0.99), `Accuracy >= 0.85` (typically ~0.94–0.96), `F1 Score >= 0.85`.
- **Final Verification:**
  ```text
  ===== FINAL VERIFICATION =====
   1. Dataset rows = 569               : PASS (569 rows)
   2. Feature columns = 30 numeric     : PASS (30 features)
   3. Zero null/NaN values             : PASS (0 nulls)
   4. Train/test split valid           : PASS (...)
   5. Pipeline stages = 3              : PASS (Assembler -> Scaler -> RF)
   6. Predictions non-empty            : PASS (... rows)
   7. AUC-ROC >= 0.90                  : PASS (...)
   8. Accuracy >= 0.85                 : PASS (...)
   9. F1 Score >= 0.85                 : PASS (...)
  ==============================
  RESULT: 9/9 checks passed.
  SparkSession stopped. Practical completed successfully.
  ```

---

## Layout

```text
Practical-07-Spark-MLlib/
├── README.md
└── notebooks/
    └── Practical_7_BDFDS.ipynb
```

---

## Viva Q&A

**Q1. What is the difference between a `Transformer` and an `Estimator` in Spark MLlib?**  
A `Transformer` (e.g., `VectorAssembler`, `PipelineModel`) implements `.transform(df)` to append or modify DataFrame columns deterministically. An `Estimator` (e.g., `StandardScaler`, `RandomForestClassifier`, `Pipeline`) implements `.fit(df)` to learn parameters from data and return a `Transformer` (`Model`).

**Q2. Why do we use `VectorAssembler` in Spark MLlib?**  
Spark MLlib algorithms expect all input features packed into a single `VectorUDT` column (dense or sparse). `VectorAssembler` combines multiple numeric/vector columns into that single feature vector column.

**Q3. How does putting `StandardScaler` inside a `Pipeline` prevent data leakage?**  
`pipeline.fit(train_df)` computes the feature means and standard deviations **only** on `train_df`. When `pipeline_model.transform(test_df)` runs, it applies those exact training statistics to `test_df` without ever peeking at test-set distributions.

**Q4. What is the difference between `pyspark.mllib` (RDD-based) and `pyspark.ml` (DataFrame-based)?**  
`pyspark.mllib` is the legacy RDD-based API (in maintenance mode). `pyspark.ml` is the modern DataFrame-based API that leverages Catalyst optimization, Tungsten execution, and unified `Pipeline` abstractions.

**Q5. Why should `spark.stop()` be called at the end of a Spark job or notebook?**  
`spark.stop()` releases JVM memory, shuts down driver/executor threads, frees cluster slots, and clears the active `SparkSession` so subsequent runs do not collide with stale resources.

