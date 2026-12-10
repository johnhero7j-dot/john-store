# John Store catalog

قائمة التطبيقات اللي متجر **John Store** بيقراها على الريسيفر.

The store reads `apps.json` from this repo:

```
https://raw.githubusercontent.com/<user>/<repo>/main/apps.json
```

## إضافة أو تحديث تطبيق

```powershell
.\add-app.ps1 -Apk "C:\path\app.apk" -Category players -Notes "وصف قصير"
git add -A
git commit -m "add app"
git push
```

السكربت بيقرا اسم الـ package والإصدار من الـ APK، وبينسخه في `apks/`، وبيحسب الحجم و `sha256`، وبيكتب البيانات في `apps.json`. لو التطبيق موجود قبل كده، بيحدّث بياناته بس.

بعد الـ push، دوس **تحديث القائمة** في المتجر. GitHub ممكن ياخد لحد 5 دقايق علشان يعرض النسخة الجديدة.

## شكل `apps.json`

| الحقل | معناه |
|---|---|
| `kind` | `apk` لتطبيق، أو `file` لملف عادي |
| `category` | الـ `id` بتاع القسم من `sections` |
| `name` | الاسم اللي بيظهر في المتجر |
| `package` | اسم الـ package (للتطبيقات) |
| `versionCode` | لو أكبر من الإصدار المتسطّب، المتجر بيعرض "تحديث" |
| `versionName` | رقم الإصدار اللي بيظهر |
| `url` | رابط التحميل المباشر |
| `sha256` | بصمة الملف، والمتجر بيرفض الملف لو مختلف (اختياري) |
| `size` | الحجم بالبايت (اختياري) |
| `icon` | رابط صورة الأيقونة (اختياري) |
| `notes` | وصف قصير (اختياري) |
| `filename`, `path` | للملفات: اسم الملف ومكان حفظه. لو `path` فاضي، الملف بيتحفظ في `Download` |

GitHub بيرفض أي ملف أكبر من 100 MB. التطبيقات الأكبر من كده ارفعها في **Releases** وحط رابط الـ release في `url`.
