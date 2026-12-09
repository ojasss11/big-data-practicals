<p align="center">
  <a href="https://scikit-learn.org/"><img src="https://img.shields.io/badge/Federated%20Learning-FedAvg-4B8BBE?logo=python&logoColor=white" alt="Federated Learning"></a>
  <a href="https://numpy.org/"><img src="https://img.shields.io/badge/Edge%20Computing-3%20Clients-013243?logo=numpy&logoColor=white" alt="NumPy"></a>
  <a href="https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-10-Federated-Learning-Edge/notebooks/Practical_10_BDFDS.ipynb"><img src="https://colab.research.google.com/assets/colab-badge.svg" alt="Open in Colab"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
</p>

<h1 align="center">Practical 10 — Federated Learning for Edge Computing (FedAvg)</h1>

<p align="center">
  Privacy-preserving multi-round <strong>Federated Averaging (FedAvg)</strong> across 3 simulated edge clients, compared against a centralized baseline.
</p>

<p align="center"><a href="../README.md">← Back to repository</a></p>

---

## Aim

Implement and verify a deterministic multi-round **Federated Learning (FedAvg)** workflow across 3 edge clients on the Breast Cancer dataset (569 rows, 30 features) without exchanging raw training data, and benchmark the aggregated global model against a centralized `LogisticRegression` baseline.

---

## Federated Learning & Edge Computing Architecture

```text
┌───────────────────────────┐
│ Edge Client 1 (142 rows)  │──▶ Local SGD ─┐
├───────────────────────────┤               │   Parameters only
│ Edge Client 2 (142 rows)  │──▶ Local SGD ─┼─▶ (coef_, intercept_) ──▶ Central Aggregator (FedAvg)
├───────────────────────────┤               │                             │  w_k = n_k / N
│ Edge Client 3 (142 rows)  │──▶ Local SGD ─┘                             ▼
└───────────────────────────┘                                       Global Model (Rounds 1..5)
   (0 raw records leave edge)                                             │
                                                                          ▼
                                                              Broadcast back to clients
```

| Step | Component | Description |
|------|-----------|-------------|
| 1. Partitioning | `np.array_split(X_train, 3)` | Splits 426 standardized training rows into 3 local edge silos (`142` each) |
| 2. Local Update | `SGDClassifier(loss="log_loss")` | Initializes from global weights and trains locally for 5 epochs per round |
| 3. Aggregation | Weighted FedAvg (`w_k = n_k / N`) | Averages client `coef_` and `intercept_` on the coordinator |
| 4. Evaluation | `accuracy_score` & `log_loss` | Tracks global convergence across 5 communication rounds vs. centralized baseline |

---

## Execution Steps

### Google Colab

1. Open the notebook via the **Open in Colab** badge above.
2. Run **Runtime → Run all**.
3. Confirm the final cell prints `RESULT: 8/8 checks passed.` and `Practical completed successfully.`

### 1-Click Windows Explorer Run

Double-click [RUN_PRACTICAL_10.bat](RUN_PRACTICAL_10.bat) inside `Practical-10-Federated-Learning-Edge/` to execute `notebooks\Practical_10_BDFDS.ipynb` via `jupyter nbconvert --to notebook --execute --inplace` and keep the window open (`pause`).

### Local Jupyter

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1          # macOS/Linux: source .venv/bin/activate
pip install numpy scikit-learn jupyter
jupyter notebook Practical-10-Federated-Learning-Edge/notebooks/Practical_10_BDFDS.ipynb
```

Then select **Run → Run All Cells**. All cells use `SEED = 42` for deterministic results.

---

## Line-by-Line Explanation for Faculty

| Step / Construct | What It Does Internally |
|---|---|
| `train_test_split(..., stratify=y)` & `StandardScaler` | Splits 569 rows into 426 train / 143 test with preserved class ratios and zero-mean/unit-std scaling. |
| `np.array_split(X_train, 3)` | Partitions the 426 training rows into 3 isolated edge silos (`142` records each) with zero raw data sharing. |
| `SGDClassifier(loss="log_loss", eta0=0.05, max_iter=5)` | Trains local logistic regression on each client starting from `coef_init=global_coef`, `intercept_init=global_intercept`. |
| `sum(w * c for w, c in zip(weights, local_coefs))` | Performs sample-weighted **FedAvg** parameter aggregation (`w_k = n_k / N`) on the central coordinator. |
| `sigmoid(X_test @ global_coef.ravel() + global_intercept[0])` | Evaluates the aggregated global model on `X_test` to compute per-round Accuracy and Log-Loss (`0.0885 -> 0.0697`). |
| `LogisticRegression(max_iter=2000).fit(X_train, y_train)` | Trains a centralized baseline on combined data (`98.60%`) to benchmark against FedAvg (`97.90%`). |
| Final Verification (`8/8`) | Dynamically asserts 3 clients, weight sum `1.0`, finite global weights, 5 rounds, loss decrease, `>= 90%` accuracy, and `0` raw records shared. |

---

## Expected Outputs

```text
Edge Client 1: 142 local records
Edge Client 2: 142 local records
Edge Client 3: 142 local records
Round 1/5 | Global Accuracy: 98.60% | Log-Loss: 0.0885
Round 2/5 | Global Accuracy: 98.60% | Log-Loss: 0.0780
Round 3/5 | Global Accuracy: 97.90% | Log-Loss: 0.0738
Round 4/5 | Global Accuracy: 97.90% | Log-Loss: 0.0714
Round 5/5 | Global Accuracy: 97.90% | Log-Loss: 0.0697
--- Federated vs Centralized Summary ---
Number of edge clients     : 3
Communication rounds       : 5
Federated model accuracy   : 97.90% (loss: 0.0697)
Centralized model accuracy : 98.60% (loss: 0.0679)
Raw training records shared: 0
===== FINAL VERIFICATION =====
 1. Edge clients = 3 (426 train rows)  : PASS ([142, 142, 142])
 2. Aggregation weights sum to 1.0     : PASS (sum=1.0000)
 3. Global weights finite              : PASS (shape=(1, 30))
 4. 5 communication rounds completed   : PASS (5/5 rounds)
 5. Loss decreased across rounds       : PASS (0.0885 -> 0.0697)
 6. Federated accuracy >= 90%          : PASS (97.90%)
 7. Centralized accuracy >= 90%        : PASS (98.60%)
 8. Zero raw records exchanged         : PASS (0 records)
==============================
RESULT: 8/8 checks passed.
Practical completed successfully.
```

---

## Layout

```text
Practical-10-Federated-Learning-Edge/
├── README.md
└── notebooks/
    └── Practical_10_BDFDS.ipynb
```

---

## Viva Q&A

**Q1. What is Federated Learning, and how does it benefit Edge Computing?**  
Federated Learning trains a shared global model across decentralized edge devices without moving raw data to a central server. This preserves data privacy, reduces WAN bandwidth costs, and helps satisfy data-residency regulations (e.g., healthcare/IoT).

**Q2. How does Federated Averaging (FedAvg) aggregate client updates?**  
After each round $t$, each participating client $k$ with $n_k$ local samples sends its updated parameters $w_k^{(t+1)}$ to the coordinator, which computes a sample-weighted average:
$$w_{\text{global}}^{(t+1)} = \sum_{k=1}^{K} \frac{n_k}{N} w_k^{(t+1)}, \quad N = \sum_{k=1}^{K} n_k$$

**Q3. Why did log-loss decrease across all 5 rounds (`0.0885 -> 0.0697`) even when accuracy shifted from `98.60%` to `97.90%`?**  
Log-loss is the continuous convex objective minimized by logistic regression, so each FedAvg round improved probability calibration. Discrete accuracy on a small 143-sample test set can shift by 1 sample (`141/143` vs `140/143`) around the `0.5` decision threshold.

**Q4. What is Non-IID data in Federated Learning, and why is it challenging?**  
In real edge deployments, clients often have Non-IID (non-independent and identically distributed) data — e.g., different label distributions or device sensors. Non-IID data causes **client drift** during local epochs, which can slow FedAvg convergence.

**Q5. How can Federated Learning be hardened against gradient/weight inversion attacks?**  
Even though raw records are not shared, model updates can leak information. Production systems combine FedAvg with **Differential Privacy** (clipping and adding calibrated noise to client updates) and **Secure Aggregation** (cryptographically masking individual updates so the server only sees the sum).

