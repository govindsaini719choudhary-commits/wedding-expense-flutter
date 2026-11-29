# Wedding Expense Manager — Flutter project

This is a complete Flutter source project for building an Android APK.

## Build an APK using GitHub from a phone (no computer build tools needed)

1. Create a GitHub repository.
2. Upload the **contents** of this ZIP to the repository root. The root must show `lib`, `pubspec.yaml`, and `.github`.
3. Open the repository's **Actions** tab.
4. Select **Build Wedding Expense Manager APK**.
5. Tap **Run workflow** (or wait for the automatic build after upload).
6. When the run finishes successfully, open it and download the artifact named `Wedding-Expense-Manager-APK`.
7. Extract the downloaded artifact ZIP. Install `app-release.apk` on Android. If Android asks, allow Chrome/Files to install unknown apps.

## App features

- Offline local storage on the device using SharedPreferences.
- Vendor bookings, agreed amounts, advances, and payment history.
- Payment date **and time**, payment notes, edit/delete vendors and delete payment records.
- Total booked, total paid, pending balances, and payment count.
- JSON backup/restore using the clipboard.

## Important

- This ZIP contains Flutter source code and a GitHub Actions build workflow. It is **not a prebuilt APK**.
- GitHub builds the APK in the cloud. No GitHub Personal Access Token or third-party APK website is needed.
- Back up your app data regularly using Backup / Restore JSON. Uninstalling the app or clearing its data can erase local records.
- Existing records from the earlier HTML app do not automatically appear in this Flutter app. Keep a JSON backup of each app separately.
