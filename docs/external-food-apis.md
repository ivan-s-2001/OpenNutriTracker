# Food API integration (based on clean main)

The diary, layouts and navigation remain those of upstream 2.7.0+69.
No old design changes were restored.

## Sources

- Open Food Facts: existing keyless search and barcode endpoint.
- Existing Supabase catalog: exact indexed barcode lookup on food_summary,
  including the existing branded-food corpus. No new backend required.
- USDA FoodData Central API: optional personal API key, branded-food
  search and exact GTIN filtering. Data is public domain (CC0).
- YAZIO v22: experimental, unofficial, opt-in adapter. It requires a token
  that the account holder is authorized to use and permission to import
  nutrition records. The app does not extract credentials, impersonate
  YAZIO versions or bypass access restrictions. A refused or expired token
  makes that provider unavailable; it does not break the other sources.

Configure personal credentials in Settings → Food databases → Additional
food APIs. Credentials are in platform secure storage, not in Git, Hive
food exports or the APK. Removing a credential stops live requests.
Existing saved diary entries remain. YAZIO search responses are not
bulk-cached in the 90-day remote catalog.

Text search combines direct USDA and YAZIO results with the existing Food
search; the All tab already merges the Food and Products tabs.
Barcode scanning first honors personal foods and cached detailed records.
For live lookup it prefers a complete OFF result, then the existing
Supabase catalog, then the configured direct APIs. A provider outage is
distinct from a confirmed absence. The existing screen presents one result,
not an alternative-product picker.

GTIN-8/UPC-A/EAN-13/GTIN-14 codes are validated and compared via the
zero-padded GTIN-14 representation. No fuzzy barcode matches are accepted.
For USDA, nutrient IDs are normalized to the existing model; YAZIO detail
values are multiplied by 100 exactly once only for a known gram/ml basis.
Missing core nutrients are not substituted with zero.

## Other providers evaluated, not enabled

- FatSecret: official barcode endpoint needs Premier + barcode scope.
  Its standard terms allow indefinite storage of IDs, not the nutrition
  payload; persistent diary snapshots require appropriate rights.
- Edamam: UPC/EAN search with application credentials; check storage rights
  and subscription before integrating.
- perek.us: Russian/Kazakh catalog, official name/barcode API; its key must
  remain server-side, attribution is required on the free tier, and its
  retention terms must fit the local diary. Do not embed its key in the app.
- FoodBase: Russian/Belarusian catalog; paid license and storage restrictions.
- MyFitnessPal, Lifesum and other private catalogs: no authorized public
  integration established for this project.

These are not enabled by merely documenting them. There is no mandatory
additional server, and no commercial credentials were created.

## References

https://fdc.nal.usda.gov/api-guide/
https://github.com/yazio-community/yazio-api-specification
https://github.com/CodeWithCJ/SparkyFitness/issues/1442
https://platform.fatsecret.com/docs/v3/food.find_id_for_barcode
https://platform.fatsecret.com/docs/guides/storable-data
https://developer.edamam.com/food-database-api-docs
https://perek.us/developers
https://food-bd.com/

Automated tests use synthetic responses and do not validate live YAZIO
authentication or coverage of Russian barcodes.
