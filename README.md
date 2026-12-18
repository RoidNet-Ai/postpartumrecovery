# postpartumrecovery

Twelve-week postpartum and C-section recovery programme: weekly steps, bleeding and pain log, pelvic floor, mood check, and the signs that need a doctor.

- Package: `com.roidnet.postpartumrecovery`
- Name: Postpartum Recovery Plan / خطة التعافي بعد الولادة
- Content: 56 guide entries in English and Arabic, 10 sections, 12 programme weeks, 5 log fields.
- Languages: English and Arabic, full RTL, Latin digits.
- Storage: on device only (shared_preferences). No account, no network calls, no analytics, no ads.

## Checks

```
flutter pub get
flutter analyze
flutter test
```

`test/owner_rules_guard_test.dart` is the fleet guard. `test/content_test.dart` fails when a section or entry is thin, when Arabic is missing, or when the sources and disclaimer are not there.

## Sources

- NHS: Your body after the birth: https://www.nhs.uk/pregnancy/labour-and-birth/after-the-birth/your-body/
- NHS: Caesarean section recovery: https://www.nhs.uk/conditions/caesarean-section/recovery/
- NHS: Postnatal depression: https://www.nhs.uk/mental-health/conditions/post-natal-depression/
- NICE NG123: Pelvic floor muscle training: https://www.nice.org.uk/guidance/ng123
- NHS: Breastfeeding and bottle feeding: https://www.nhs.uk/conditions/baby/breastfeeding-and-bottle-feeding/

## Status

Built, analysed and tested locally. Not uploaded to Google Play or the App Store, not signed with his keys, not published. Store copy is in `docs/store-copy.md`.
