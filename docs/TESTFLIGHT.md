# TestFlight release

Jot & Shop supports iPhone and iPad on iOS/iPadOS 17+. It has no login, server, analytics, ads, or third-party packages. Recognition runs on-device and lists are stored locally.

## Release configuration

Edit `Config/App.xcconfig` for both Debug and Release:

| Setting | Current value |
| --- | --- |
| Display name | Jot & Shop |
| Bundle identifier | `com.arinyedgarian.shoplist` |
| Developer team | `826CYUKHJN` |
| Version | `1.0.0` |
| Build | `2` |

The existing team is preserved. Apple rejected the original `com.ShopList` identifier as unavailable, so the release uses `com.arinyedgarian.shoplist`. Select this exact identifier in the App Store Connect app record. Any further identifier change must happen **before the first upload**. Increase `CURRENT_PROJECT_VERSION` for each subsequent uploaded build. `Info.plist` uses these settings, and `tools/generate_project.py` preserves them through the shared configuration.

The app includes an opaque 1024 × 1024 icon, camera/photo purpose strings, a bundled privacy manifest declaring no tracking or collection, and `ITSAppUsesNonExemptEncryption = NO`. The current app source does not use required-reason APIs or third-party SDKs. Revisit these declarations when adding networking, analytics, SDKs, preferences, or other covered APIs. System frameworks implement local persistence and recognition.

Apple currently requires Xcode 26+ and an iOS 26+ SDK for uploads. Xcode 26.1.1 with the iOS 26.1 SDK is installed on this Mac. See [Apple’s current upload requirements](https://developer.apple.com/news/upcoming-requirements/).

## Check and archive

From the project root:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project ShopList.xcodeproj -scheme ShopList \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO -parallel-testing-enabled NO test

bash tools/archive_testflight.sh
```

Archives go into `build/` with a timestamp. The script uses the existing local signing assets; it does not create signing assets or upload anything. Alternatively, open the project in Xcode, select **Any iOS Device (arm64)**, and choose **Product → Archive**. The shared scheme archives Release builds with dSYMs.

## Account setup and upload

1. Use the Apple account for team `826CYUKHJN` in **Xcode → Settings → Accounts**. Automatic signing successfully obtained cloud-managed Apple Distribution signing for this team during preparation.
2. The **explicit App ID** `com.arinyedgarian.shoplist` and its App Store distribution profile are now available. Development archives can use the existing wildcard development profile; the exported IPA uses the explicit distribution profile.
3. In **App Store Connect → Apps**, create or select the iOS app record with that exact bundle ID. For a new record, use **Jot & Shop** (subject to Apple confirming availability), English (U.S.), and a unique internal SKU such as `shoplist-ios`. The previous “ShopList” store name was rejected as already in use. Create the record manually before retrying the upload; the app name and bundle identifier are separate fields.
4. Open `build/JotAndShop-TestFlight-2.xcarchive` in Xcode. Choose **Validate App**, then **Distribute App → App Store Connect → Upload**, using automatic signing. Choose **TestFlight & App Store** to support external testers, or **TestFlight Internal Only** for App Store Connect team members. Distribution signing was verified by a successful local App Store export. Alternatively, upload the exported `build/JotAndShop-TestFlightExport-2/Jot & Shop.ipa` using Apple Transporter. These new local artifacts have not been uploaded.
5. After processing, select the build in **TestFlight**, supply the test information below, and add it to a tester group. Internal testers are App Store Connect users; the first external build requires Beta App Review. See [Apple’s TestFlight workflow](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/).

For a local App Store export after distribution signing is configured:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -exportArchive -archivePath build/JotAndShop-TestFlight-2.xcarchive \
  -exportPath build/JotAndShop-TestFlightExport-2 \
  -exportOptionsPlist Config/TestFlightExportOptions.plist
```

Replace the archive path with your actual archive. This exports locally and does not upload. The options preserve the configured build number. Signing assets must already exist locally; add `-allowProvisioningUpdates` to allow Xcode to manage them using the signed-in developer account. This preparation used that option successfully for cloud-managed distribution signing.

## Ready-to-paste test information

**Beta App Description**

Jot & Shop makes grocery shopping quick and simple. Type items or scan a shopping note, review the recognized text, and organize your list into grocery categories. Check off items as you shop and revisit dated lists in History. Everything works on your device, with no account required.

**What to Test**

- Add items by typing, including quantities such as “2 milk” and several items separated by commas.
- Edit an item’s name, quantity, unit, and category. Check and uncheck items and delete entries.
- Scan a printed or handwritten shopping note, or choose an existing photo. Review and correct the text before adding items. Check that duplicates are skipped.
- Complete the last item to archive a trip automatically. Try Finish List with unchecked items, browse History, and use Undo Finish before adding another item.
- Close and reopen the app and confirm lists and history remain. Try light/dark mode, larger text, and VoiceOver.
- Report crashes, missing saved items, recognition problems, and confusing controls through TestFlight. Include your device and iOS version.

**Beta App Review Notes**

No sign-in or demo account is required. Add items with the input at the bottom of the main screen. Tap the camera button to scan a note or choose a library photo; recognized items are only added after review and confirmation. Scanning requires a supported physical device and camera permission; library import is available as an alternative. Recognition currently uses English. Completing the last unchecked item archives the list in History and starts a fresh list. Finish List also archives an incomplete trip. Shopping data stays on-device; there is no cloud sync or sharing.

**Owner-supplied information**

Enter your feedback email and Beta App Review contact name, email, and phone in App Store Connect. For external testing, complete any required Test Information fields shown there. Review the [privacy policy draft](PRIVACY.md), add your support contact, and host it at a public HTTPS URL if needed for the app record. The current code supports a “Data Not Collected” app privacy response; TestFlight feedback and diagnostic information handled by Apple are separate. See [Apple’s test information instructions](https://developer.apple.com/help/app-store-connect/test-a-beta-version/provide-test-information/).

## Physical-device check before inviting testers

- Install a Release/TestFlight build on an iPhone and iPad, since both families are enabled. Check portrait, landscape, keyboard entry, and sheets.
- Capture a real note, deny camera permission and retry from Settings, and import a photo through the system picker. Verify poor/blank photos fail helpfully.
- Confirm current lists and history survive a cold launch and an update from a prior build. Check automatic/manual archive and Undo.
- Check VoiceOver, larger text, dark mode, and haptics. The Simulator cannot establish camera or haptics behavior.

## Local verification — November 15, 2026

The renamed app uses version `1.0.0` (build `2`), bundle ID `com.arinyedgarian.shoplist`, and team `826CYUKHJN`. The home screen, installed name, bundle name, and permission explanations use **Jot & Shop**. Internal Xcode project, target, scheme, and file names remain `ShopList`.

Verified artifacts:

- Archive: `build/JotAndShop-TestFlight-2.xcarchive`.
- IPA: `build/JotAndShop-TestFlightExport-2/Jot & Shop.ipa`.

The build-1 archives and IPA under `build/ShopList*.xcarchive` and `build/TestFlightExport/` predate the rename. Use the build-2 artifacts above for the new name. Public search cannot reserve an App Store name; creating the App Store Connect record is the availability check.

Build 2 archived and exported successfully with App Store distribution signing. Its archive and IPA resolve both bundle name fields to **Jot & Shop**, include the new permission explanations and privacy manifest, and use the configured build number. The exported app’s distribution signature verifies, development debugging is disabled, and TestFlight reporting is enabled. App and dSYM UUIDs match.

Both targeted UI checks passed on iPhone 17 Pro: adding/checking/deleting items and the largest Dynamic Type entry/import-review flow. Results: `build/JotAndShopRenameChecks-2.xcresult`.

Before the rename, 23 iOS unit tests and 7 UI tests passed on iPhone 17 Pro, all 7 UI tests passed on iPad Pro 11-inch (M5), and 10 standalone core tests passed. Those broader suites were not rerun for this name-only change.

App Store Connect record creation, upload, processing, and physical camera/haptics checks remain. The new local build has not been uploaded.
