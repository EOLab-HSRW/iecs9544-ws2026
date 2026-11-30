# geo1282 Land-cover classification with a random forest

**Tool:** Jupyter notebook `geo1282_Random_Forest_Classification.ipynb` (scikit-learn; internet only for the optional §9) · **Time:** about 1.5 h in class + homework · **Slides:** `geo1220_RS_Fundamentals.pdf` (part *Classification*) · **Builds on:** geo1281 (classification in QGIS), geo1242 (NDVI in code, STAC, COG windows) · **Data:** `data/rs_kamp_lintfort/`, `data/geo1281_training_example.gpkg`, `data/geo1281_validation_example.gpkg`

In QGIS (geo1281) you classified the Kamp-Lintfort clip with minimum distance and maximum likelihood. Here you train a random forest on the same image and the same reference squares, and you find out how honest an accuracy number is: random pixel split, other areas, cross-validation by area.

## Files
| File | Content |
|---|---|
| `geo1282_Random_Forest_Classification.ipynb` | the workbook: read the text cells, fill in the cells marked `# YOUR CODE HERE` |
| `data/rs_kamp_lintfort/s2_kamp_lintfort.tif` | Sentinel-2 L2A, 25 June 2026, bands B02 B03 B04 B05 B08 B11, reflectance × 10 000 |
| `data/rs_kamp_lintfort/worldcover_kamp_lintfort.tif` | ESA WorldCover 2021, same 10 m grid |
| `data/geo1281_training_example.gpkg` | 54 training squares (50 m × 50 m), fields `class_id`, `class_name` |
| `data/geo1281_validation_example.gpkg` | 53 validation squares in other places, same classes |
| `training.gpkg` (yours) | your own training polygons from QGIS, next to the notebook (layer `training`, EPSG:25832, `class_id` 1–5) |

Your results go into `geo1282_out/` next to the notebook.

## Tasks
1. **Labelled pixels (§2):** `burn(gdf, field)`: polygons → array on the image grid.
2. **Features (§3):** six bands + NDVI, NDRE, NDMI; spectral signatures of the classes.
3. **Baseline (§4):** maximum likelihood (QDA) on the six bands: the same result as the geo1281 tool. Why does it break with nine features?
4. **Random forest (§5):** `report()` with confusion matrix (rows = reference), OA, kappa, producer's and user's accuracy; random forest vs maximum likelihood.
5. **Validation (§6):** own training pixels, random pixel split, other areas, `GroupKFold` by square. Which number goes into a report?
6. **Your own training polygons (§6.3):** digitise `training.gpkg` in QGIS (as in geo1281), check it with `check_polygons()`, train maximum likelihood and the random forest on your pixels and test them on the same validation squares. Better than the squares?
7. **Feature importance (§7):** built-in vs permutation importance.
8. **Map (§8):** classify the whole clip, GeoTIFF with colour table, compare with WorldCover 2021.
9. **Optional (§9):** add the scene of 15 September 2026: does the second date or the algorithm matter more?
10. **Stretch (§10):** forest settings, gradient boosting, SVM, all with the same honest validation.

## Hints
- One reference square = 25 pixels that are almost copies of each other: split by **square**, never by pixel.
- Confusion matrix: rows = reference, columns = map (as in the geo1281 report and the slides).
- Fix `random_state` (`SEED`) so that everybody gets the same forest and the same numbers.
- WorldCover is a model result for 2021: a reference, not the truth.

## Hand in
Upload the notebook (with outputs), `geo1282_out/rf_map.png` and your answers to the questions of §5–§8 to Moodle.

**Homework: classify your own area.** Same steps (§2–§8) for an area you choose: a clear Sentinel-2 scene via STAC and `read_clip` (geo1242), your own training **and** validation polygons from QGIS (geo1281; at least 8 polygons per class, validation polygons in other places), random forest, validation by area, map, comparison with WorldCover, one paragraph: how good is your map, and how do you know?

## Sources
- Contains modified Copernicus Sentinel data 2026; Earth Search (Element 84), Sentinel-2 COGs on AWS Open Data. ESA WorldCover 2021 v200, CC BY 4.0.
- Breiman (2001) Random forests, *Machine Learning* 45; Olofsson et al. (2014) Good practices for estimating area and assessing accuracy of land change, *Remote Sensing of Environment* 148; Roberts et al. (2017) Cross-validation strategies for data with spatial structure, *Ecography* 40.
- scikit-learn user guide (random forests, cross-validation, permutation importance); SentiWiki (Sentinel-2); ESA WorldCover product user manual; EO College.
