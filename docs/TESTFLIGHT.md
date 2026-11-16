# TestFlight release

Shop List supports iPhone and iPad on iOS/iPadOS 17+. It has no login, server, analytics, ads, or third-party packages. Recognition runs on-device and lists are stored locally.

## Release configuration

Edit `Config/App.xcconfig` for both Debug and Release:

| Setting | Current value |
| --- | --- |
| Display name | Shop List |
| Bundle identifier | `com.arinyedgarian.shoplist` |
| Developer team | `826CYUKHJN` |
| Version | `1.0.0` |
| Build | `1` |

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
3. In **App Store Connect → Apps**, create or select the iOS app record with that exact bundle ID. For a new record, use **Shop List** (subject to availability), English (U.S.), and a unique internal SKU such as `shoplist-ios`.
4. Open `build/ShopList-TestFlight.xcarchive` in Xcode. Choose **Validate App**, then **Distribute App → App Store Connect → Upload**, using automatic signing. Distribution signing was verified by a successful local App Store export. Alternatively, upload the exported `build/TestFlightExport/ShopList.ipa` using Apple Transporter. Neither artifact has been uploaded yet.
5. After processing, select the build in **TestFlight**, supply the test information below, and add it to a tester group. Internal testers are App Store Connect users; the first external build requires Beta App Review. See [Apple’s TestFlight workflow](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/).

For a local App Store export after distribution signing is configured:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -exportArchive -archivePath build/ShopList-TestFlight.xcarchive \
  -exportPath build/TestFlightExport \
  -exportOptionsPlist Config/TestFlightExportOptions.plist
```

Replace the archive path with your actual archive. This exports locally and does not upload. The options preserve the configured build number. Signing assets must already exist locally; add `-allowProvisioningUpdates` to allow Xcode to manage them using the signed-in developer account. This preparation used that option successfully for cloud-managed distribution signing.

## Ready-to-paste test information

**Beta App Description**

Shop List makes grocery shopping quick and simple. Type items or scan a shopping note, review the recognized text, and organize your list into grocery categories. Check off items as you shop and revisit dated lists in History. Everything works on your device, with no account required.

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

Release archive: `build/ShopList-TestFlight.xcarchive`, version `1.0.0` (build `1`), bundle ID `com.arinyedgarian.shoplist`, team `826CYUKHJN`, arm64, iOS 17 minimum, built with the iOS 26.1 SDK. It contains the privacy manifest, resolved display/version values, and matching app/dSYM UUIDs. Its development signature verifies successfully.

The exported IPA is `build/TestFlightExport/ShopList.ipa`. Export succeeded with a **Cloud Managed Apple Distribution** certificate and the explicit **iOS Team Store Provisioning Profile: com.arinyedgarian.shoplist**. The exported app’s signature verifies, `get-task-allow` is false, `beta-reports-active` is true, and its provisioning profile has no device restrictions. The IPA contains the privacy manifest and the configured version/build values.

The original `com.ShopList` App ID was rejected by Apple as unavailable. The original development archive at `build/ShopList.xcarchive` is superseded by `build/ShopList-TestFlight.xcarchive`; use the latter for distribution.

App Store Connect app-record setup, upload, processing, and physical camera/haptics checks remain. No build has been uploaded or validated by Apple.

Validation completed:

- 23 iOS unit tests passed, covering persistence, migration, parser/classifier behavior, list history, and actual Vision recognition.
- 7 UI tests passed on iPhone 17 Pro (iOS 26.1), including a successful final rerun of all 23 unit tests and 7 UI tests with the replacement bundle identifier. Results: `build/TestFlightFinalChecks.xcresult`.
- 7 UI tests passed on iPad Pro 11-inch (M5), iPadOS 26.1, using the same source before the bundle identifier changed.
- 10 standalone core package tests passed.
- Project regeneration in an isolated copy preserved the shared app configuration and privacy manifest resource.
- The Release binary excludes the `--ui-testing` in-memory store switch; app and dSYM UUIDs match.

Xcode reported a nonfatal Simulator diagnostics-collection warning because the global command-line tools selection points to the standalone tools. All test suites passed and `xcodebuild test` exited successfully. App builds and archives use the explicit `DEVELOPER_DIR` shown above.
