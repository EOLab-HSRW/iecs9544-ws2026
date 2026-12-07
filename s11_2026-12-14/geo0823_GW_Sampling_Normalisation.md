# geo0823 Normalising a groundwater sampling log (second exercise, with self-check)

**Tool:** spreadsheet (Excel or LibreOffice Calc), pen and paper · **Time:** about 45 min (level M: + 20 min) · **Slides:** `geo0820_Relational_Model.pdf`, part *Worked example: groundwater sampling*

A laboratory sends the results of groundwater samples as a **sampling log**: one row per sample, all results of a sample in one cell. Three monitoring wells near Kamp-Lintfort and Kleve, twelve samples from 2024 to 2026, four substances with their drinking-water limits. The data are fictitious but plausible (positions in EPSG:25832). The slides use this log as the worked example; here you **do it yourself** and then check your result against the workbook. The same tables come back in SQL and PostGIS.

## Files
| File | Use |
|---|---|
| `geo0823_GW_Sampling_Normalisation.xlsx` | sheet *UNF*: the sampling log. The other sheets (*1NF*, *2NF*, *3NF*, *3NF_Join*, *TimeSeries*, *3NF_Spatial*) are the **solution steps**: open each one only after you have done that step yourself. |
| `geo0823_GW_Sampling_DB.sql` | the 3NF result as SQL tables with primary keys, foreign keys and checks (used later in SQL) |

Work in a copy (`geo0823_GW_Sampling_Normalisation_mine.xlsx`) or on paper. Notation as in geo0822: `sample(*sample_id, sample_date, station_id → groundwater_well)`, `*` = key, `→` = foreign key; names of relations and attributes in lowercase snake_case, as in a database (`groundwater_well`, `sample_date`).

## Task
1. **Read the log** (sheet *UNF*). Which attributes are **not atomic**? Which group of values **repeats**? What is the problem with `<0.05`?
2. **1NF.** One row per sample and substance. Split `coords` into `x` and `y` (metres, EPSG:25832) and `<0.05` into a qualifier `<` and the value `0.05`. What is the key now? How many rows do you get?
3. **FDs.** Write down the functional dependencies you see: what does `sample_id` determine, what `station_id`, `municipality`, `gwb_id`, `substance`? Which FD is an **assumption** that real laboratory data may break? (Hint: units.)
4. **2NF.** Which attributes depend on only **part** of the key? Split them off. Write the schemas.
5. **3NF.** Which **transitive** dependencies remain (non-key → non-key)? Split again. Mark primary and **foreign keys** and draw the relationships (1:n, m:n), for example in crow's-foot notation.
6. **Check yourself.** Compare with the sheets *1NF*, *2NF*, *3NF* (and the slides). Where does your result differ? Is the difference a mistake or a different decision you can justify?
7. **Lossless join.** Sheet *3NF_Join* rebuilds the 1NF table from your relations with `INDEX`/`MATCH`. What would go wrong if you joined well and municipality on `county` instead of `municipality`?

### Level M: spatial dependencies
8. **A spatial FD.** The position of a well determines its municipality and its groundwater body: `(x, y) → municipality, gwb_id`. Is that a transitive dependency? Sketch a 3NF variant that stores only the well's position and **derives** municipality and groundwater body from polygons (then compare with sheet *3NF_Spatial*).
9. **Stored or derived?** What happens to both designs when municipal boundaries change (reform) or groundwater bodies are delineated anew?
10. **Is `(x, y)` a key of a well?** Think of monitoring sites with several wells (filters) at different depths at almost the same position. Which kind of entity is a filter of a well, and what would its key be?
11. **Is a geometry atomic?** Discuss in two sentences (hint: in an object-relational DBMS a geometry is a data type with its own operators).

## Hand in
Nothing: this exercise checks itself. Bring your questions to the next session.

## Data and further reading
- Data: fictitious, made for teaching (names of stations and groundwater bodies invented); limit values of the German drinking-water ordinance (TrinkwV): nitrate 50 mg/l, sulfate 250 mg/l, chloride 250 mg/l, ammonium 0.5 mg/l.
- Wikipedia: [Database normalization](https://en.wikipedia.org/wiki/Database_normalization) · [First normal form](https://en.wikipedia.org/wiki/First_normal_form) · [Third normal form](https://en.wikipedia.org/wiki/Third_normal_form) · [Weak entity](https://en.wikipedia.org/wiki/Weak_entity)

*© 2026 Rolf Becker, EOLab-HSRW, CC BY-SA 4.0.*
