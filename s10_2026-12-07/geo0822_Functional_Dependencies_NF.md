# geo0822 Functional dependencies and normal forms: DWD climate stations

**Tool:** spreadsheet (Excel or LibreOffice Calc), pen and paper · **Time:** about 75 min in pairs · **Slides:** `geo0820_Relational_Model.pdf` (relations, FDs and normal forms, worked example groundwater sampling)

You know the DWD climate stations from the station list. Here is a **station report** with annual values of two stations near Kamp-Lintfort, Geldern-Walbeck and Duisburg-Baerl, for 2008–2010: real data from the DWD Climate Data Center, in one table as a report or an export would give them. You look for **functional dependencies** (FDs), **keys** and **anomalies**, and split the table step by step into the 1st, 2nd and 3rd normal form. The slides show every step on a groundwater sampling log (geo0823); you do the same with the climate data. The station history holds a few surprises.

## Files
| File | Use |
|---|---|
| `geo0822_DWD_Annual_Normalisation.xlsx` | sheet *Overview*: the station report, one row per station, year and parameter (18 rows) |

Work in a copy (`geo0822_DWD_Annual_Normalisation_mine.xlsx`): add one sheet per normal form, with the relation name in the cell above each table's header row. Pen and paper are fine for the FDs and the schemas.

**Columns:** `height` in m, `lat`/`lon` in degrees (as published by the DWD), position at the end of the year · `parameter`: DWD code (`JA_TT` annual mean temperature, `JA_RR` annual precipitation, `JA_SD_S` annual sunshine duration) · `value`: `-999` means missing (DWD convention) · `instrument`, `method`: as written by the DWD.

## Notation
- Relation schema: `report(station, height, …, method)`; key attributes are underlined (on paper) or marked `*` (in text), foreign keys with `→`: `sample(*sample_id, sample_date, station_id → groundwater_well)`.
- Names as in a database: **lowercase, words joined by `_` (snake_case), no blanks**, a relation named in the singular after what one row is (`station`, not `Stations` or `Station Data`). These names work unchanged in SQL (geo0825).
- FD: `X → Y` means *every value of X determines exactly one value of Y* (if I give you an X, you know the Y).

## Task
1. **Read the table.** What does one row describe? Which attribute is **not atomic**? What is wrong with storing `-999` as a value – what happens if you compute the mean sunshine duration of all rows? Find at least three values that are stored more than once.
2. **The FDs** (we develop them together in class). For each one, write down whether it holds and give a reason:
   `parameter → unit`, `unit → parameter`, `station → height`, `(station, year) → height`, `instrument → method`, `(station, parameter) → instrument`, `year → value`.
   The data can **refute** an FD (two rows with the same X but different Y). Which of your FDs do the 18 rows **not** refute although you doubt them? What would you need to know to decide?
3. **The key** (we develop it together in class). Which (minimal) set of attributes identifies every row? Write down how you tested it with the data, why it is minimal, and which set is unique in these 18 rows only by chance.
4. **Anomalies.** Give one concrete example from the table for each (other ones than on the slides):
   - **update anomaly** (a change must be made in several rows),
   - **insertion anomaly** (a fact cannot be stored without another one),
   - **deletion anomaly** (deleting rows deletes more than intended).
5. **1NF.** Make all attributes atomic, decide how to store a missing value, and write the schema with the key from task 3.
6. **2NF.** Which non-key attributes depend on only **part** of the key? Split the relation so that every non-key attribute depends on the whole key. Write the new schemas with their keys.
7. **3NF.** Which non-key attribute depends on **another non-key attribute** (transitive dependency)? Split again. How many relations do you get? Mark primary keys and **foreign keys**, and draw the relationships between the relations (1:n, m:n).
8. **Check.** Rebuild the original report from your 3NF relations (join them on the keys: on paper, with `INDEX`+`MATCH` in Excel or LibreOffice – `XLOOKUP` if your version has it – or in SQL with the notebook geo0825). Do you get exactly the 18 rows back?
9. **Think further.** Geldern-Walbeck moved on 2009-02-18 from 40 m to 37 m. Which height belongs to the annual value of 2009? How would you store the station's position so that a move does not change all old rows? (Hint: *valid from / valid to*.)

## Hand in
- the FD list (task 2) with a one-line reason each;
- the key (task 3) and the anomaly examples (task 4);
- the schemas of 1NF, 2NF and 3NF with keys and foreign keys, and a sketch of the 3NF relationships (tasks 5–7);
- your answers to tasks 8 and 9 in two or three sentences.

Deadline and channel: see the course plan.

## Data and further reading
- Data: Deutscher Wetterdienst (DWD), Climate Data Center, CC BY 4.0 – annual values and station metadata of stations 01590 and 13670: https://opendata.dwd.de/climate_environment/CDC/observations_germany/climate/annual/kl/historical/
- Wikipedia: [Functional dependency](https://en.wikipedia.org/wiki/Functional_dependency) · [Candidate key](https://en.wikipedia.org/wiki/Candidate_key) · [Database normalization](https://en.wikipedia.org/wiki/Database_normalization) · [Third normal form](https://en.wikipedia.org/wiki/Third_normal_form) · [Temporal database](https://en.wikipedia.org/wiki/Temporal_database)

*© 2026 Rolf Becker, EOLab-HSRW, CC BY-SA 4.0 (task); data © DWD, CC BY 4.0.*
