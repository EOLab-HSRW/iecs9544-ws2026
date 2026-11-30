# geo1282 Theory primer: from maximum likelihood to random forest

**Companion to:** `geo1282_Random_Forest_Classification.ipynb` · **Read:** before or after the notebook, about 45 min · **Builds on:** geo1281 (classification in QGIS), geo1242 (NDVI in code)

This primer explains the ideas behind the notebook: what a classifier does, why maximum likelihood is a good baseline, how a random forest works, why an accuracy number can lie, and how to read feature importance. Small worked examples let you check the formulas with pen and paper. Numbers quoted as "example" are those of the Kamp-Lintfort clip (one Sentinel-2 date, the example training and validation squares).

---

## 0. Vocabulary and symbols

Machine learning and remote sensing often use different words for the same thing.

| Symbol / term | Meaning in this unit | Also called |
|---|---|---|
| sample | one pixel with its feature values (and, for training, its class) | observation, instance |
| feature | one number per pixel used for the decision (a band, an index) | variable, predictor, band |
| $d$ | number of features (here 9, see section 1) | dimension |
| class, $k$ | land-cover category: 1 water, 2 forest, 3 grassland, 4 cropland, 5 built-up | label, category |
| $K$ | number of classes (here 5) | |
| $N$ | number of samples (pixels) | |
| training data | labelled pixels the model learns from (training polygons) | reference data for training, ROIs |
| validation / test data | labelled pixels the model has **not** seen, used to measure accuracy | check data, ground truth (careful: not always "truth") |
| model, classifier | the rule that maps features to a class | algorithm |
| fit | estimate the model's parameters from training data | train |
| predict | apply the fitted model to new pixels | classify |
| overfitting | the model learns noise and details of the training data that do not hold elsewhere | memorising |

---

## 1. Classification as a decision in feature space

### 1.1 The features

Every pixel is described by a **feature vector** $\mathbf{x} = (x_1, \dots, x_d)$. In the notebook (§3) there are $d = 9$ features:

| # | Feature | What it shows |
|---|---|---|
| 1–3 | B02 blue, B03 green, B04 red | visible reflectance; chlorophyll absorbs blue and red |
| 4 | B05 red edge (705 nm) | steep rise of vegetation reflectance, sensitive to chlorophyll content |
| 5 | B08 near infrared (842 nm) | leaf structure: high for healthy vegetation |
| 6 | B11 shortwave infrared (1610 nm) | water in leaves and soil: low for wet surfaces |
| 7 | NDVI $= \dfrac{B08-B04}{B08+B04}$ | vegetation vigour |
| 8 | NDRE $= \dfrac{B08-B05}{B08+B05}$ | chlorophyll, less saturated than NDVI in dense canopies |
| 9 | NDMI $= \dfrac{B08-B11}{B08+B11}$ | vegetation moisture |

So $d = 6 + 3 = 9$. The three indices add **no new measurements**: they are computed from bands that are already there. This matters for maximum likelihood (section 2.5).

### 1.2 Feature space

Think of each pixel as a point in a 9-dimensional space, one axis per feature. Pixels of the same land cover form a **cloud**: water is dark in all bands, forest is dark in red and bright in NIR, built-up is bright in SWIR. A classifier divides the space into regions, one per class; a new pixel gets the class of the region it falls into. In two dimensions (e.g. red vs NIR) you can draw this: this is what the scatter plots and spectral signatures in the slides show.

### 1.3 The ideal decision

The best possible rule (the **Bayes decision**) picks the class with the highest probability given the pixel's features:

$$
\hat{k}(\mathbf{x}) = \arg\max_k \; p(k \mid \mathbf{x}) = \arg\max_k \; p(\mathbf{x} \mid k)\, P(k)
$$

- $p(\mathbf{x} \mid k)$: how typical the spectrum $\mathbf{x}$ is for class $k$ (likelihood)
- $P(k)$: how common class $k$ is before looking at the pixel (prior)

We never know these distributions exactly; every classifier approximates them in its own way.

| Family | Idea | Examples |
|---|---|---|
| **Generative** | model $p(\mathbf{x} \mid k)$ per class, apply Bayes' rule | minimum distance, maximum likelihood (QDA), naive Bayes |
| **Discriminative** | learn the boundary between classes directly, without modelling the clouds | random forest, SVM, neural networks |

**Check:** In the QGIS tool (geo1281), which family is *minimum distance*? *(Generative in disguise: every class is a Gaussian with the same round shape, so only the class means count.)*

---

## 2. Maximum likelihood = quadratic discriminant analysis (QDA)

### 2.1 One name, two communities

Remote sensing calls it **maximum likelihood classification** (geo1281 tool, GRASS `i.maxlik`, SCP). Statistics and scikit-learn call the same model **quadratic discriminant analysis (QDA)**. With equal priors both give identical results (example: OA 0.83, kappa 0.78).

### 2.2 The model

Each class is modelled as a multivariate Gaussian with

- a **mean vector** $\boldsymbol{\mu}_k$: the average spectrum of the class (its spectral signature), and
- a **covariance matrix** $\boldsymbol{\Sigma}_k$ ($d \times d$): how much each feature varies within the class (diagonal) and how features vary together (off-diagonal).

$$
p(\mathbf{x} \mid k) = \frac{1}{(2\pi)^{d/2} |\boldsymbol{\Sigma}_k|^{1/2}}
\exp\!\left(-\tfrac{1}{2}(\mathbf{x}-\boldsymbol{\mu}_k)^\top \boldsymbol{\Sigma}_k^{-1} (\mathbf{x}-\boldsymbol{\mu}_k)\right)
$$

Taking the logarithm and dropping constants gives the **discriminant function**; the pixel goes to the class with the largest $g_k$:

$$
g_k(\mathbf{x}) = \ln P(k) - \tfrac{1}{2}\ln|\boldsymbol{\Sigma}_k| - \tfrac{1}{2}\,\underbrace{(\mathbf{x}-\boldsymbol{\mu}_k)^\top \boldsymbol{\Sigma}_k^{-1} (\mathbf{x}-\boldsymbol{\mu}_k)}_{\text{squared Mahalanobis distance}}
$$

The **Mahalanobis distance** is a distance measured in units of the class's own spread, in every direction. The term $-\tfrac{1}{2}\ln|\boldsymbol{\Sigma}_k|$ penalises "wide" classes, so a broad class does not swallow everything.

$|\boldsymbol{\Sigma}_k|$ is the **determinant** of the covariance matrix (also called the *generalised variance*). It equals the product of the eigenvalues, i.e. of the variances along the principal axes of the class cloud, so $\sqrt{|\boldsymbol{\Sigma}_k|}$ is proportional to the **volume** of the cloud's ellipsoid. In one dimension it is simply $\sigma^2$, and $|\boldsymbol{\Sigma}_k|^{1/2} = \sigma$ is the familiar $1/\sigma$ normalisation of the Gaussian. If one feature is a linear combination of others, the cloud is flat in one direction, one eigenvalue is 0 and so is the determinant (section 2.5).

Physically, the covariance captures that bands are not independent: within vegetation, B02, B03 and B04 rise and fall together (illumination, canopy shadow), and NIR is anti-correlated with red as vigour changes.

### 2.3 Worked example in one dimension (NDVI only)

| Class | mean NDVI | standard deviation |
|---|---|---|
| forest | 0.85 | 0.04 |
| grassland | 0.70 | 0.08 |

A pixel has NDVI = 0.78.

- **Minimum distance:** $|0.78 - 0.85| = 0.07$ vs $|0.78 - 0.70| = 0.08$ → **forest**.
- **Maximum likelihood:** in standard deviations, $z_\text{forest} = -1.75$, $z_\text{grass} = +1.0$. Likelihood $\propto \frac{1}{\sigma} e^{-z^2/2}$:
  forest $\frac{1}{0.04} e^{-1.53} \approx 5.4$; grassland $\frac{1}{0.08} e^{-0.5} \approx 7.6$ → **grassland**.

Forest is a narrow class: 0.78 is unusually low for forest but quite normal for the more variable grassland. Maximum likelihood uses the spread, minimum distance does not.

### 2.4 Three relatives

| Method | Assumption about the class clouds | Boundaries | Parameters per class ($d = 9$) |
|---|---|---|---|
| minimum distance | all round and of equal size | straight lines (planes) | $d$ = 9 |
| LDA (linear discriminant analysis) | same shape for all classes (one shared $\boldsymbol{\Sigma}$) | straight lines (planes) | $d$ = 9, plus one shared $\boldsymbol{\Sigma}$ |
| **QDA = maximum likelihood** | each class its own shape and orientation ($\boldsymbol{\Sigma}_k$) | curved (quadrics) | $d + d(d+1)/2$ = 54 |

### 2.5 Why it breaks with nine features

- **Redundancy:** NDVI, NDRE and NDMI are functions of the bands. Within a homogeneous class, where reflectances vary only a little, these functions are almost linear in the bands. Then one feature is (nearly) a linear combination of others, $\boldsymbol{\Sigma}_k$ is (nearly) singular, $|\boldsymbol{\Sigma}_k| \approx 0$ and $\boldsymbol{\Sigma}_k^{-1}$ does not exist. scikit-learn raises an error or warns about collinear variables.
- **Parameters vs samples:** QDA estimates 27 numbers per class for $d = 6$, but **54** for $d = 9$. A 50 m square gives 25 pixels, but they are near-copies (section 5), so there are far fewer independent samples than parameters. A covariance matrix estimated from too few samples is noisy, and its inverse amplifies the noise.

Remedies, if you need them: drop the indices (the bands already contain the information), use LDA (one shared covariance), or regularise (`QuadraticDiscriminantAnalysis(reg_param=...)` shrinks each $\boldsymbol{\Sigma}_k$ towards a simpler matrix).

### 2.6 Why it is a strong baseline here

The example squares were placed where the land cover is homogeneous (WorldCover the same in a 70 m window), so each class really is one compact, roughly Gaussian cloud: exactly the model's assumption.

**Check:** Which class would you expect to violate the Gaussian assumption most in a summer scene? *(Cropland: several crops at different growth stages, bare soil and harvested fields give several clusters, not one.)*

---

## 3. Decision trees

### 3.1 How a tree grows

A decision tree asks yes/no questions about one feature at a time, e.g. "B11 < 0.18?". Starting with all training pixels at the **root**, it

1. tries every feature and many thresholds,
2. picks the split that makes the two resulting groups as **pure** as possible,
3. repeats this in each group (**node**) until the groups are pure or a stopping rule applies (maximum depth, minimum pixels per **leaf**).

A new pixel runs down the tree and gets the majority class of the leaf it lands in. The regions in feature space are **boxes** with edges parallel to the axes.

### 3.2 Purity: the Gini impurity

$$
G = 1 - \sum_{k=1}^{K} p_k^2
$$

with $p_k$ the share of class $k$ in a node. $G = 0$: pure node; $G = 0.5$: two classes in equal parts.

**Worked example.** A node holds 10 forest and 10 grassland pixels: $G = 1 - (0.5^2 + 0.5^2) = 0.5$.
Split "B08 > 0.30?": left 9 forest + 1 grassland, right 1 forest + 9 grassland.
$G_\text{left} = G_\text{right} = 1 - (0.9^2 + 0.1^2) = 0.18$. Weighted mean $= 0.18$.
**Impurity decrease** $= 0.5 - 0.18 = 0.32$. The tree takes the split with the largest decrease. (The built-in feature importance in section 7 is the sum of these decreases per feature.)

### 3.3 Bias and variance

Two ways a model can be wrong:

- **Bias:** the model is too simple for the real boundaries (a straight line where the boundary is curved). It is wrong in the same way whatever the training data.
- **Variance:** the model follows the particular training sample too closely (noise, single odd pixels). A different sample would give a quite different model.

A **deep tree** has low bias (it can fit any boundary) but high variance (it fits the training pixels perfectly, including their noise): it **overfits**. A **shallow tree** has the opposite problem.

**Check:** Why does a deep tree reach OA 1.00 on its own training pixels? *(Each leaf can end up with just a few pixels of one class: the tree memorises.)*

---

## 4. Random forest

### 4.1 The idea

A random forest (Breiman 2001) keeps the deep trees (low bias) and fixes their variance by **averaging many of them**. Two sources of randomness make the trees different:

1. **Bagging (bootstrap aggregating):** each tree is trained on a bootstrap sample: $N$ pixels drawn **with replacement** from the $N$ training pixels. Some pixels appear several times, others not at all.
2. **Random feature subsets:** at each split, the tree may only choose among $m$ randomly picked features (scikit-learn default for classification: $m = \sqrt{d}$, i.e. 3 of 9).

For a new pixel every tree votes; the forest returns the majority class (scikit-learn actually averages the trees' class probabilities, which usually gives the same answer).

### 4.2 Why averaging works

For $B$ trees, each with variance $\sigma^2$ and pairwise correlation $\rho$, the variance of their average is

$$
\operatorname{Var} = \rho\,\sigma^2 + \frac{1-\rho}{B}\,\sigma^2
$$

- More trees ($B \to \infty$) remove the second term.
- The first term stays: if all trees made the same mistakes ($\rho = 1$), averaging would not help at all.
- The random feature subsets lower $\rho$: without them, every tree would start with the same strongest feature (B11) and the trees would look alike.

### 4.3 Out-of-bag (OOB) score

The chance that a given pixel is *not* drawn in a bootstrap sample is $(1 - 1/N)^N \approx e^{-1} \approx 0.37$. So each tree has about 37 % "out-of-bag" pixels it can be tested on, and the forest gets a test score for free (`oob_score=True`).

**But:** the OOB pixels of a tree lie in the same squares as its training pixels (neighbours, near-copies). The OOB score is therefore as optimistic as a random pixel split (section 5). Useful for quick comparisons, not for a report.

### 4.4 Settings (hyperparameters)

| Parameter (scikit-learn) | Meaning | Default | Effect |
|---|---|---|---|
| `n_estimators` | number of trees $B$ | 100 | more is never worse, only slower; 200–500 is plenty here |
| `max_features` | features per split $m$ | `"sqrt"` | smaller: more different trees, each weaker |
| `max_depth` | maximum tree depth | `None` (grow fully) | limiting it reduces overfitting of single trees |
| `min_samples_leaf` | minimum pixels per leaf | 1 | larger values smooth the boundaries |
| `class_weight` | weight per class | `None` | `"balanced"` helps when one class has few training pixels |
| `random_state` | seed | `None` | fix it (`SEED`) so the result is reproducible |

The defaults work well; random forests are known for being forgiving. Tune only with honest validation (section 5.4).

```python
from sklearn.ensemble import RandomForestClassifier
rf = RandomForestClassifier(n_estimators=300, random_state=SEED, n_jobs=-1).fit(X_train, y_train)
```

Properties worth knowing: no scaling of features needed, no distribution assumed, redundant features (the indices) do no harm, robust to a few wrong labels.

### 4.5 Why the forest does not win on one date

Example, one date, clean squares: random forest OA 0.79, maximum likelihood OA 0.83. This is not a bug:

- When the classes really are Gaussian and the training set is small, the matching **parametric** model wins: it needs only to estimate means and covariances, and its boundaries are smooth curves.
- The forest has to approximate those smooth curves with boxes and needs more data to do so.
- The forest gains when classes are **multimodal** (cropland with several crops), boundaries are irregular, or the data are messy.

With a second date (optional §9) both reach 0.85. The second scene separates classes that look alike in June (grassland vs some crops). **Better features matter more than a better algorithm.**

---

## 5. Validation: how honest is the accuracy?

### 5.1 Why we test on other data

A model's accuracy on its own training pixels measures memory, not skill. What we want to know is how well the map works **in places the model has not seen**. So the accuracy must come from pixels that played no role in training.

### 5.2 Spatial autocorrelation

Neighbouring pixels are strongly correlated:

- the sensor's point spread function blurs each pixel into its neighbours,
- mixed pixels at edges share the same mixture,
- one field has one crop, one sowing date, one management.

The 25 pixels of one 50 m square are therefore near-copies. How many independent samples are they worth? With $m$ pixels per square and correlation $\rho$ between them, the **effective sample size** of one square is

$$
n_\text{eff} = \frac{m}{1 + (m - 1)\rho}
$$

For $m = 25$ and $\rho = 0.9$: $n_\text{eff} = 25 / 22.6 \approx 1.1$. One square is worth about **one** independent sample, not 25 (pseudo-replication).

If pixels of the same square end up in both training and test data, the test only measures interpolation between copies: leakage.

### 5.3 Four ways to validate, four answers

| Validation | OA (example) | What it measures |
|---|---|---|
| own training pixels | 1.00 | memory |
| random pixel split (`train_test_split` on pixels) | 0.93 | interpolation between near-copies (leakage) |
| other squares (validation set) | 0.79 | generalisation to new places |
| `GroupKFold`, group = square | 0.82 | the same, using all squares in turn |

**Rule:** test data must be independent of the training data **at the scale of the spatial correlation**: split by polygon (or by block of space), never by pixel (Roberts et al. 2017). Polygons themselves should be far enough apart that they are not in the same field.

```python
from sklearn.model_selection import GroupKFold, cross_val_score
scores = cross_val_score(rf, X, y, groups=square_id, cv=GroupKFold(n_splits=5))
print(scores.mean(), scores.std())
```

**Cross-validation** in one sentence: split the polygons into $k$ groups, train on $k - 1$ groups, test on the remaining one, repeat $k$ times, average. Every polygon is tested exactly once, and the spread of the $k$ scores shows how stable the result is.

**Check:** Two validation squares lie 100 m apart in the same maize field. Are they independent? *(Hardly: same crop, same management, same sowing date.)*

### 5.4 Tuning without cheating

Any choice made by looking at the test data (number of trees, depth, SVM parameters, which features to keep, even which classifier to report) is part of training. Tune inside the cross-validation (`GridSearchCV(..., cv=GroupKFold(...))` with `groups=`, or nested cross-validation) and keep the independent validation polygons for the final number only.

### 5.5 Your own training polygons (§6.3)

Hand-digitised polygons include field edges, mixed pixels and more variation inside a class than the clean example squares. Expect a lower cross-validated accuracy on them. This is a more realistic number, not a worse method. Typical problems that `check_polygons()` looks for: wrong CRS, wrong `class_id`, overlapping polygons, tiny polygons, polygons too close to validation squares, and very unbalanced classes.

---

## 6. Accuracy measures

### 6.1 The confusion matrix

Count the validation pixels by reference class (rows $i$) and mapped class (columns $j$): **rows = reference, columns = map** (as in scikit-learn, the geo1281 report and the slides). $n_{k+}$ is a row sum, $n_{+k}$ a column sum, $N$ the total.

| Measure | Formula | Question it answers | ML name |
|---|---|---|---|
| Overall accuracy | $\mathrm{OA} = \frac{1}{N}\sum_k n_{kk}$ | what share is correct? | accuracy |
| Producer's accuracy | $\mathrm{PA}_k = n_{kk} / n_{k+}$ | how much of the real class $k$ did the map find? | recall; $1-\mathrm{PA}$ = omission error |
| User's accuracy | $\mathrm{UA}_k = n_{kk} / n_{+k}$ | if the map says $k$, how often is it right? | precision; $1-\mathrm{UA}$ = commission error |
| Kappa | $\kappa = \dfrac{\mathrm{OA} - p_e}{1 - p_e}$, $\; p_e = \frac{1}{N^2}\sum_k n_{k+}\,n_{+k}$ | agreement beyond chance | Cohen's kappa |

The names come from the two users of a map: the **producer** wants to know how much of each real class was captured; the **user** in the field wants to know whether the label on the map can be trusted.

### 6.2 Worked example

| reference \ map | forest | grassland | row sum |
|---|---|---|---|
| forest | 45 | 5 | 50 |
| grassland | 15 | 35 | 50 |
| column sum | 60 | 40 | $N = 100$ |

- OA $= (45 + 35)/100 = 0.80$
- PA(forest) $= 45/50 = 0.90$, UA(forest) $= 45/60 = 0.75$: the map finds almost all forest, but a quarter of what it calls forest is grassland.
- PA(grassland) $= 35/50 = 0.70$, UA(grassland) $= 35/40 = 0.875$
- $p_e = (50 \cdot 60 + 50 \cdot 40)/100^2 = 0.50$, $\kappa = (0.80 - 0.50)/(1 - 0.50) = 0.60$

### 6.3 Two cautions

- **Kappa** is still common in older papers, but it adds little to OA and its "chance" baseline is hard to interpret (Pontius & Millones 2011). Current good practice reports OA, PA and UA per class, with confidence intervals (Olofsson et al. 2014). Report kappa if a reader expects it, but do not base conclusions on it.
- **OA depends on the sample design.** With the same number of squares per class, OA describes the sample, not the map. If cropland covers 60 % of the area and water 2 %, a map's real accuracy is dominated by cropland. Estimating the accuracy of the *map* (and unbiased class areas) needs a probability sample (e.g. stratified random) and area weights (Olofsson et al. 2014).

**Check:** After harvest, bare fields are mapped as built-up. Which accuracy suffers, PA(built-up) or UA(built-up)? *(UA(built-up): commission error. PA(cropland) suffers too: omission.)*

---

## 7. Feature importance

### 7.1 Two methods

| | Built-in (mean decrease in impurity, MDI) | Permutation importance |
|---|---|---|
| Computed on | training data | test data (validation squares) |
| Idea | sum of the Gini decreases (section 3.2) of all splits on that feature, over all trees | how much the score drops when one feature's values are shuffled among the pixels |
| Strength | free, instant | measures what actually helps on new data |
| Weakness | favours features with many distinct values; shows what the forest *used*, not what *generalises* | correlated features hide each other |

```python
from sklearn.inspection import permutation_importance
pi = permutation_importance(rf, X_val, y_val, n_repeats=10, random_state=SEED)
```

### 7.2 Correlated features: a thought experiment

B11 and NDMI both carry the SWIR moisture signal. Shuffle B11: the forest still finds the information in NDMI, the score drops a little, B11 looks unimportant. Shuffle NDMI: the same. Remove **both**: the score drops a lot. Correlated features share their importance; to test a group, permute the group together or drop it and retrain.

### 7.3 In the example

**B11 (SWIR, 1610 nm)** dominates: it responds to leaf water and soil moisture and separates built-up land, bare soil and vegetation. Consistent with geo1281: maximum likelihood without SWIR drops from OA 0.83 to 0.73.

Importance shows which features help *this* model on *these* data. It is not a physical cause, and it can change with another date or area.

---

## 8. Two more classifiers (stretch §10)

### 8.1 Support vector machine (SVM)

- Finds the boundary with the **largest margin** to the nearest training pixels of each class (the **support vectors**); pixels far from the boundary do not matter.
- The **RBF kernel** $K(\mathbf{x},\mathbf{x}') = \exp(-\gamma\,\|\mathbf{x}-\mathbf{x}'\|^2)$ allows curved boundaries: $\gamma$ sets how local the influence of a support vector is.
- $C$ sets the trade-off between a wide margin and misclassified training pixels.
- Distances matter, so **standardise** the features first (`StandardScaler` in a `Pipeline`); tune $C$ and $\gamma$ inside `GroupKFold`.
- Strong with small, clean training sets: best in the example (OA 0.86).

### 8.2 Gradient boosting

- Adds **shallow** trees one after another; each new tree fits the errors the previous ones left, scaled by a learning rate.
- Boosting mainly reduces **bias** (many weak trees build up a complex boundary); bagging (the forest) mainly reduces **variance**.
- Often the most accurate on tabular data, but more sensitive to its settings (learning rate, number of trees, depth) and easier to overfit.

### 8.3 And deep learning?

Convolutional neural networks (CNNs) use spatial context (texture, shape, neighbourhood) instead of single pixels, and can be very accurate. But they need thousands of labelled samples (or a pre-trained model) and a GPU. With about 100 squares and nine features per pixel, the classical methods are the right tools; object-based classification (segments such as fields, GRASS `i.segment`) is the next step for spatial context.

---

## 9. Common pitfalls

| Pitfall | Symptom | Remedy |
|---|---|---|
| splitting by pixel | OA > 0.9 that does not hold on new areas | split by polygon, `GroupKFold` |
| validation polygons next to training polygons | same as above, harder to see | keep distance; validation in other fields |
| unbalanced classes | rare class (water) has low PA, OA still looks good | similar numbers of polygons per class, `class_weight="balanced"`, report PA/UA |
| mixed pixels in training polygons | classes overlap in feature space | keep polygons inside fields, away from edges (10 m pixels) |
| clouds, shadows, haze | odd classes in patches | cloud-masked scenes, SCL layer (geo1242) |
| reference from another time | "errors" that are real changes | WorldCover is 2021: a reference, not the truth |
| tuning on the test set | optimistic final number | tune inside cross-validation |
| too many features for QDA | errors or warnings, unstable results | fewer features, LDA, `reg_param`, or a random forest |

---

## 10. Summary in five sentences

1. A classifier divides feature space into classes. Maximum likelihood (QDA) assumes one Gaussian per class; a random forest assumes nothing and averages many decorrelated, overfitting trees.
2. If the assumptions hold and data are few, the simple model can win. Better features (a second date) matter more than a better algorithm.
3. Pixels in one polygon are near-copies: split by polygon, never by pixel, or the accuracy is inflated (0.93 vs 0.79).
4. Report OA with producer's and user's accuracy per class. Treat kappa with care, and remember that OA describes the sample design.
5. Use permutation importance on independent data, and read it as "useful for this model", not "physically causal".

## Self-test

1. List the nine features of the notebook. Which three add no new measurement, and why does that hurt QDA but not the random forest?
2. In the NDVI example of section 2.3, at which NDVI value would minimum distance switch from forest to grassland? Would maximum likelihood switch at the same value?
3. A node holds 12 cropland and 4 built-up pixels. What is its Gini impurity? *(1 − (0.75² + 0.25²) = 0.375)*
4. Why does the random forest use only about $\sqrt{d}$ features per split?
5. Your colleague reports OA 0.95 from `train_test_split` on pixels. What do you ask?
6. Compute OA, PA, UA and kappa for: rows reference (water, forest), columns map: $\begin{pmatrix} 18 & 2 \\ 4 & 76 \end{pmatrix}$. Why is kappa lower than OA here? *(OA 0.94, PA(water) 0.90, UA(water) 0.82, $p_e$ = (20·22 + 80·78)/10 000 = 0.668, κ ≈ 0.82; kappa discounts the agreement you would get by chance from the many forest pixels.)*
7. WorldCover 2021 and your map agree on 63 % of the pixels. Is your map 63 % accurate?

## Sources

- Breiman, L. (2001). Random forests. *Machine Learning* 45, 5–32.
- Roberts, D. R. et al. (2017). Cross-validation strategies for data with temporal, spatial, hierarchical, or phylogenetic structure. *Ecography* 40, 913–929.
- Olofsson, P. et al. (2014). Good practices for estimating area and assessing accuracy of land change. *Remote Sensing of Environment* 148, 42–57.
- Pontius, R. G. & Millones, M. (2011). Death to Kappa: birth of quantity disagreement and allocation disagreement for accuracy assessment. *International Journal of Remote Sensing* 32, 4407–4429.
- Hastie, T., Tibshirani, R. & Friedman, J. (2009). *The Elements of Statistical Learning*, 2nd ed., chapters 4.3 (discriminant analysis), 7 (model assessment, cross-validation), 9.2 (trees), 10 (boosting), 12 (SVM), 15 (random forests). Free PDF from the authors.
- James, G., Witten, D., Hastie, T. & Tibshirani, R. (2021). *An Introduction to Statistical Learning*, 2nd ed., chapters 4, 5, 8, 9. Free PDF from the authors; gentler than the book above.
- scikit-learn user guide: discriminant analysis, ensembles (random forests, gradient boosting), SVM, cross-validation (group k-fold), permutation importance.
- SentiWiki (Sentinel-2 bands, SWIR, red edge); EO College (land-cover classification courses); Natural Resources Canada, *Fundamentals of Remote Sensing* (image classification chapter).
