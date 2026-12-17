# Food library transfer v1

The library document is separate from historical intake JSON and ZIP backups.
It contains schemaVersion: 1 and arrays products and recipes. Each recipe
contains cookedWeight (grams) and ingredients with amount, unit and a complete
product snapshot. Import validates the whole document before writing.

Products use nutritionPer100 (kcal, protein, fat, carbs, sugars, fiber,
saturatedFat, monounsaturatedFat, polyunsaturatedFat, transFat, cholesterol,
sodium, potassium, magnesium, calcium, iron, zinc, phosphorus, vitaminA,
vitaminC, vitaminD, vitaminB6, vitaminB12, niacin). Optional unknowns are null
or omitted. All values are per 100 g or 100 ml, as declared by unit.
Cholesterol, minerals and C/B6/niacin are mg; A/D/B12 are micrograms (A RAE).
Fat subtypes, macros and fiber are grams. Serving data is optional.

A recipe must supply the actual cooked weight; mass/volume must match the
product basis. No implicit density conversion is performed on this path.
Recipe nutrition is recomputed by the existing calculator (which still
uses partial sums for nutrients absent from some ingredients). Photo bytes,
local paths and transient backend portion lists are not part of v1. The
existing ZIP backup remains the lossless backup for those stored assets.
Technical origin metadata is not copied into the portable catalog snapshot;
review source-specific redistribution obligations before sharing externally.

Exact duplicate catalog records are skipped. A same-barcode conflict is not
overwritten; the current storage model cannot yet store both variants with
the same barcode. Recipes use full content equality, not name equality.
Existing diary and profile data are not written.

QR text, when it fits, is ONTLIB1: followed by compact JSON; use JSON files
for large documents. The format is not a replacement for the existing
meal/activity/recipe QR formats.
