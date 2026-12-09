<p align="center">
  <a href="https://mahout.apache.org/"><img src="https://img.shields.io/badge/Apache%20Mahout-CF%20Pattern-C21325?logo=apache&logoColor=white" alt="Apache Mahout"></a>
  <a href="https://scikit-learn.org/"><img src="https://img.shields.io/badge/scikit--learn-Cosine%20Similarity-F7931E?logo=scikitlearn&logoColor=white" alt="scikit-learn"></a>
  <a href="https://colab.research.google.com/github/ojasss11/big-data-practicals/blob/main/Practical-08-Recommendation-System-Mahout/notebooks/Practical_8_BDFDS.ipynb"><img src="https://colab.research.google.com/assets/colab-badge.svg" alt="Open in Colab"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
</p>

<h1 align="center">Practical 08 — Collaborative Filtering Recommendation System (Apache Mahout Pattern)</h1>

<p align="center">
  Item-Based Collaborative Filtering using cosine item similarity and similarity-weighted preference prediction, modeled on Apache Mahout's <code>GenericItemBasedRecommender</code>.
</p>

<p align="center"><a href="../README.md">← Back to repository</a></p>

---

## Aim

Build, validate, and test an **Item-Based Collaborative Filtering** recommendation system following the **Apache Mahout** architecture: construct a user-item rating matrix, compute pairwise item-item cosine similarity, predict preference scores for unseen items, and rank Top-N recommendations with dynamic assertions.

---

## Collaborative Filtering & Mahout Architecture

```text
Explicit Ratings (user, item, rating)
   │
   ▼
DataModel / User-Item Matrix (5 users x 4 items)
   │
   ▼
ItemSimilarity (Pairwise Cosine Similarity: 4 x 4 symmetric matrix)
   │
   ▼
GenericItemBasedRecommender (Weighted sum of seen ratings / sum of |similarity|)
   │
   ▼
Top-N Ranked Recommendations (unseen items only, sorted descending)
```

| Mahout Concept | Notebook Equivalent | Purpose |
|----------------|---------------------|---------|
| `DataModel` (`FileDataModel`) | `ratings` + `user_item` pivot table | Maps `(userID, itemID, preference)` into a fast lookup matrix |
| `ItemSimilarity` (`UncenteredCosineSimilarity`) | `cosine_similarity(user_item.T)` | Measures angular similarity between item rating vectors |
| `GenericItemBasedRecommender` | `recommend(user_id, top_n)` | Predicts unseen item scores from the user's rated items |
| `RecommendedItem` list | Ranked `pd.DataFrame` | Returns Top-N unseen items ordered by predicted preference |

---

## Execution Steps

### Google Colab

1. Open the notebook via the **Open in Colab** badge above.
2. Run **Runtime → Run all**.
3. Confirm the final cell prints `RESULT: 8/8 checks passed.` and `Practical completed successfully.`

### 1-Click Windows Explorer Run

Double-click [RUN_PRACTICAL_8.bat](RUN_PRACTICAL_8.bat) inside `Practical-08-Recommendation-System-Mahout/` to execute `notebooks\Practical_8_BDFDS.ipynb` via `jupyter nbconvert --to notebook --execute --inplace` and keep the window open (`pause`).

### Local Jupyter

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1          # macOS/Linux: source .venv/bin/activate
pip install numpy pandas scikit-learn jupyter
jupyter notebook Practical-08-Recommendation-System-Mahout/notebooks/Practical_8_BDFDS.ipynb
```

Then select **Run → Run All Cells**. Every cell is deterministic and idempotent.

---

## Line-by-Line Explanation for Faculty

| Step / Function | What It Does Internally |
|---|---|
| `ratings = pd.DataFrame(..., columns=["user", "item", "rating"])` | Creates 14 explicit `(user, item, rating)` interactions across `U1`–`U5` and `Movie_A`–`Movie_D` (equivalent to Mahout's `FileDataModel`). |
| `ratings.pivot_table(index="user", columns="item", values="rating", fill_value=0.0)` | Builds a sorted `5 x 4` user-item rating matrix where `0.0` marks unseen items. |
| `cosine_similarity(user_item.T)` | Computes pairwise angular similarity between item vectors, producing a symmetric `4 x 4` matrix with `1.0` on the diagonal. |
| `weighted_sum += similarity * rating` & `similarity_sum += abs(similarity)` | Predicts preference for each unseen candidate item as the similarity-weighted average of the user's seen ratings. |
| `sorted(scores.items(), key=lambda pair: pair[1], reverse=True)[:top_n]` | Ranks unseen items in descending order of predicted preference score and returns the Top-N recommendations. |
| Final Verification (`8/8`) | Dynamically asserts rating count/bounds, matrix shape, similarity symmetry/unit diagonal, unseen-only Top-N items, and valid `[1.0, 5.0]` scores. |

---

## Expected Outputs

- **User-Item Matrix (`5 x 4`):** 14 explicit ratings (`1.0`–`5.0`) across `U1`–`U5` and `Movie_A`–`Movie_D` (`0.0` indicates unseen).
- **Item-Item Cosine Similarity (`4 x 4`):**
  - `Movie_A` & `Movie_B`: `0.728`
  - `Movie_C` & `Movie_D`: `0.760`
- **Recommendations for `U1`:** `Movie_D` with predicted preference score `3.0456` (`3.045558`).
- **Final Verification:**
  ```text
  ===== FINAL VERIFICATION =====
   1. Ratings count = 14                 : PASS (14 rows)
   2. Ratings in [1, 5]                  : PASS (valid range)
   3. User-item shape = (5, 4)           : PASS ((5, 4))
   4. Similarity matrix symmetric        : PASS (4x4 symmetric)
   5. Similarity diagonal = 1.0          : PASS (unit diagonal)
   6. U1 top recommendation = Movie_D    : PASS (Movie_D)
   7. All 5 users have valid Top-N recs  : PASS (5/5 users)
   8. All predicted scores in [1, 5]     : PASS (all in [1.0, 5.0])
  ==============================
  RESULT: 8/8 checks passed.
  Practical completed successfully.
  ```

---

## Layout

```text
Practical-08-Recommendation-System-Mahout/
├── README.md
└── notebooks/
    └── Practical_8_BDFDS.ipynb
```

---

## Viva Q&A

**Q1. What is the difference between User-Based and Item-Based Collaborative Filtering?**  
User-Based CF finds users with similar rating histories to the target user and recommends what they liked. Item-Based CF (used in this practical) computes similarity between **items** based on co-rating patterns; it scales better in production because item-item relationships change much more slowly than user-user relationships.

**Q2. How does Apache Mahout's `GenericItemBasedRecommender` predict a rating?**  
For a candidate unseen item $i$ and target user $u$, it computes the weighted average of $u$'s ratings on seen items $j$, weighted by the item-item similarity $s(i, j)$:
$$\hat{r}_{u,i} = \frac{\sum_{j \in \text{seen}(u)} s(i, j) \cdot r_{u,j}}{\sum_{j \in \text{seen}(u)} |s(i, j)|}$$

**Q3. Why is Cosine Similarity preferred over Euclidean Distance for sparse rating matrices?**  
Cosine similarity measures the angle between two rating vectors rather than their magnitude, so it is less sensitive to users who rate more items or rate systematically higher/lower, and handles sparse zero-filled vectors cleanly.

**Q4. What is the cold-start problem in Collaborative Filtering, and how is it mitigated?**  
New users (no rating history) and new items (no ratings yet) have zero overlap, so similarity cannot be computed. It is mitigated using content-based metadata, popularity-based fallbacks, or hybrid recommenders.

**Q5. How did Apache Mahout evolve from Hadoop MapReduce to Samsara?**  
Early Mahout ran iterative CF and clustering algorithms on Hadoop MapReduce (slow due to disk I/O between stages). Modern Mahout (**Samsara**) provides a linear-algebra DSL (`DRM` — Distributed Row Matrix) running on faster in-memory engines like Apache Spark and Flink.

