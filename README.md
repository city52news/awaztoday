# APK کیسے بنائیں (مفت، کمپیوٹر سے)
1. github.com پر اکاؤنٹ بنائیں اور New repository بنائیں۔
2. اس فولڈر کی تمام فائلیں اور فولڈر (lib, assets, icons, pubspec.yaml) اپلوڈ کریں۔
3. Add file > Create new file میں نام `.github/workflows/build.yml` لکھیں، build.yml کا مواد پیسٹ کر کے Commit کریں۔
4. Actions ٹیب میں Build APK مکمل ہونے دیں۔ نیچے Artifacts سے awaz-apk ڈاؤن لوڈ کر کے zip کھولیں۔
5. APK موبائل پر بھیج کر انسٹال کریں۔

اپنے کمپیوٹر پر Flutter ہو تو build.yml کی "Create Android project" والی کمانڈز چلا کر `flutter build apk --release`۔

نوٹ: یہ ٹیسٹ APK ہے (debug key سے signed)۔ Play Store کے لیے اپنی signing key ضروری ہے۔
