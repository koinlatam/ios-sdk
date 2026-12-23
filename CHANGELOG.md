# Changelog

Integrator-facing changes of `KoinAntifraud` / `KoinFingerprint`. Earlier versions are
listed on the [releases page](https://github.com/koinlatam/ios-sdk/releases).

## [2.0.0]

### Breaking payload changes

Consumers of the payload must migrate to the 2.0 names before upgrading:

- **`schemaVersion` goes from `1.0` to `2.0`.** The payload is now
  `{organizationId, sessionId, metrics, mobile, deviceInfo, sdkVersion, schemaVersion}`.
  This is a clean cut: the SDK no longer sends the 1.0 format, and the backend rejects
  (HTTP 400) a payload that mixes 1.0 and 2.0 names.
- **Keys moved and renamed.** Section data lives in `mobile.<section>.<field>`; device
  data lives in `deviceInfo.<field>`, including `deviceInfo.screen.*` and
  `deviceInfo.battery.*` (replacing the 1.0 `device` and `screen` sections). In addition:
  - boolean keys gain the `is` prefix (`mobile.hardware.isGpsAvailable`,
    `mobile.sensors.isHasNfc`, `mobile.integrity.isThirdPartyKeyboardDetected`,
    `mobile.integrity.jailbreakIndicators.isCydiaAvailable`, `isHasSuspiciousFiles`,
    `isSandboxCompromised`);
  - `connectionType` is now `mobile.connectivity.networkType`;
  - `locale` is now `mobile.operativeSystem.languageCountryCode`;
  - `hardware.sensors` is now `mobile.sensors.availableSensorNames`;
  - `integrity.quantityInstalledAppsFinance`, `quantityInstalledAppsShopping` and
    `quantityInstalledAppsGames` are now `mobile.appCategoryCounts.{finance,shopping,games}`;
  - the `*Temporal` series stay in `mobile.sensors`.
- **New collection rule for absent keys, `null` and `[]`:**
  - a field iOS cannot collect (`mobileSignalStrength`, battery temperature, voltage,
    health and type, `ringerMode`, `contactsAddedLast30Days`) is **omitted**;
  - a field that can be collected but has no value at the moment (no SIM, no
    permission or usage description, read failed) is `null`;
  - a field disabled in `FraudConfig` is now `null` (it was omitted);
  - a section disabled in `FraudConfig`, or whose collector failed or timed out, is
    `null` as a whole (it was omitted or `{}`);
  - a list whose collection ran and found nothing is `[]`: `mobile.behavioral.touchPatterns`,
    `scrollPatterns`, `swipePatterns`, `interactionIntervals` (they were `null` in
    1.9.0), `mobile.sensors.availableSensorNames`, and the `*Temporal` series when the
    sensor is present but has no sample yet.

  `deviceInfo` (device + screen data) and `mobile.sensors` (sensors section +
  `availableSensorNames`) are `null` only when every source is missing; otherwise the
  keys of the missing source are `null`. Consumers must accept `null` in any section
  and field of `mobile` and in `deviceInfo`.
- **`mobile.application` and `deviceInfo` are never `null`** (the backend rejects a
  session where they are). When their section is disabled, fails or times out, the
  object is sent with every key `null`. `mobile.application` is no longer sent as `{}`.
- **Flat `permission` key removed** from `contacts`, `calendar`, `media` and
  `location`. Without granted access (status not granted, usage description missing,
  or reading the status failed) every count is `null` (in 1.9.0 the counts were
  omitted). `.limited` counts as granted. `mobile.calendar.eventsRemindersCount` stays
  independent of the events axis. The access status moves to `mobile.permissions`
  (see Added).

### Breaking API changes

- **Minimum iOS is now 15.0** for the framework, the `KoinAntifraud` pod and the Swift
  package. Apps targeting iOS 14 must raise their deployment target before upgrading.
- **`FraudConfig` flags renamed** to follow the 2.0 keys. Integration code that uses
  the old names no longer compiles:

  | 1.9.0 | 2.0.0 |
  |---|---|
  | `OperativeSystemConfig.locale` | `OperativeSystemConfig.languageCountryCode` |
  | `HardwareConfig.sensors` | `HardwareConfig.availableSensorNames` |
  | `HardwareConfig.gpsAvailable` | `HardwareConfig.isGpsAvailable` |
  | `ConnectivityConfig.connectionType` | `ConnectivityConfig.networkType` |
  | `LocationConfig.isLocationPermissionsAlways` | `LocationConfig.isLocationPermissionAlways` |
  | `IntegrityConfig.thirdPartyKeyboardDetected` | `IntegrityConfig.isThirdPartyKeyboardDetected` |
  | `SensorsConfig.hasNfc` | `SensorsConfig.isHasNfc` |
  | `LocationConfig.permission`, `ContactsConfig.permission`, `CalendarConfig.permission`, `MediaConfig.permission` | Removed (no replacement) |

- **`IntegrityConfig.targetApps` controls only `mobile.integrity.targetApps`.** The
  category counts now have their own flag, `IntegrityConfig.appCategoryCounts` (see
  Added).

### Added

- **`mobile.permissions`**: sent even when sections are disabled, with eleven keys
  (`accounts`, `application`, `behavioral`, `calendar`, `connectivity`, `hardware`,
  `integrity`, `location`, `media`, `screen`, `sensors`), each `"GRANTED"` or
  `"NOT_GRANTED"`. The eight
  categories that no user permission gates on iOS are always `GRANTED`; `calendar`
  follows the events authorization, `media` the photo library authorization
  (`.limited` is `GRANTED`) and `location` the app's location authorization. A missing
  usage description, a denied or undetermined status, or a failure reading it is
  `NOT_GRANTED`. There is no `FraudConfig` flag and no `contacts` key. The SDK still
  never prompts.
- **`IntegrityConfig.appCategoryCounts`** (default `true`): controls the
  `mobile.appCategoryCounts` node; with `false` the whole node is `null`.

### Changed

- **`sessionId` lifetime drops from about 20 hours to 2 hours.** `profile()` reuses the
  stored `sessionId` for up to 2 hours from its creation (or from the last
  `profile(sessionId:)` call), then creates a new one.
- **A blank `sessionId` is not sent.** `profile(sessionId:)` with an empty or
  whitespace-only value replaces the stored id but sends no payload, and the next
  `profile()` creates a new `sessionId` instead of returning the blank one. Before,
  the payload was sent with `"sessionId": ""`. The value is not trimmed.

### Notes

- **CocoaPods:** CocoaPods trunk stopped accepting new versions on December 2, 2026,
  so 2.0.0 is not on trunk. Install it from this repository with
  `pod 'KoinAntifraud', :git => 'https://github.com/koinlatam/ios-sdk.git', :tag => '2.0.0'`
  (see the [README](README.md#cocoapods)). SPM is unaffected.
- **Xcode 26 or later.** The framework is built with Xcode 26 and tested on Xcode 26.2
  and 27; earlier Xcode versions are not supported.
- **Xcode 27 and CocoaPods:** with the iOS 15.0 minimum, the `post_install` snippet
  that 1.9.0 required in the `Podfile` is no longer needed and can be removed.
- On iOS 15 and later the payload values do not change because of the new minimum.
  The iOS 14 fallbacks (`null` in `mobile.integrity.isDoNotDisturbEnabled` and
  `mobile.location.isLocationSpoofed`) no longer exist.

## [1.9.0]

### Breaking payload changes

Consumers of the payload must handle these before upgrading:

- **`metrics.connectivity.extraData.locationServices` removed.** `metrics.connectivity`
  now carries only `dispatchedAt` and `executionTime`. The permission signal moves to
  `location.permission` (see Added). The position read time is no longer reported.
- **Fields that now emit `null` when not captured** (aligned with the Android SDK):
  - `connectivity.connectionType` (was `"unknown"`);
  - `connectivity.isSimPresent`, `simCount`, `isDualSimActive` (were `false` / `0` / `false`);
  - `hardware.cpuArchitecture` and `environment.installSource` (were `"unknown"`);
  - `crossApplicationUniqueId` (was `""`);
  - `integrity.isDebuggerAttached` (was `false`);
  - `integrity.targetApps` and `quantityInstalledApps*` (were `[]` and `0`), when the
    host declares no queried scheme in `LSApplicationQueriesSchemes`, and on the simulator;
  - the `*Temporal` series in `sensors` (key was omitted or `[]`);
  - `behavioral.touchPatterns`, `scrollPatterns`, `swipePatterns`, `interactionIntervals`
    (were `[]`).

  `0`, `false` and `[]` still mean "captured, and this is the value".
- **`sensors.hasNfc` can be `null`** (was always `Bool`). See Fixed.
- **`contacts`, `calendar` and `media` omit their counts** when `permission` is not
  `GRANTED` (they were sent as `null`). See Added.

### Added

- **Swift Package Manager.** Add `https://github.com/koinlatam/ios-sdk`, product and
  module `KoinFingerprint`. 1.9.0 is the first tag with a package manifest. CocoaPods
  (`KoinAntifraud`) and manual installation are unchanged.
- **`permission` in `contacts`, `calendar` and `media`**: `"GRANTED"`, `"DENIED"` or
  `"ERROR"`, controlled by the `permission` flag of each config (default `true`).
  In `calendar` it describes the events axis only; `eventsRemindersCount` is
  independent. The SDK still never prompts.
- **`permission` in `location`**: same values, read from
  `CLLocationManager.authorizationStatus` without prompting. `Always` and `When In Use`
  are `GRANTED`. Controlled by `LocationConfig.permission` (default `true`). Unlike the
  other three sections, a non-`GRANTED` value does not omit the other `location` keys.
- **`sensors.accelerometerTemporal`, `gyroscopeTemporal`, `magnetometerTemporal`**: up
  to 5 samples `{x, y, z}` per axis, oldest first, at least 50 ms apart, rounded half-up
  to 3 decimal places. A disabled flag omits the key; an axis without hardware emits
  `null`.
- **Privacy manifest**: `PrivacyInfo.xcprivacy` now declares the `UserDefaults`
  (`CA92.1`) and `FileTimestamp` (`C617.1`) required-reason APIs. See the README for the
  fields whose APIs are not declared yet.

### Changed

- **Typing timing** (`behavioral.typingCadence` / `typingSpeed`) is now also recorded in
  `UIKeyInput` hosts that are neither `UITextField` nor `UITextView`. Timing only, never
  the content. Typing inside `WKWebView` is not captured.

### Fixed

- **Host app crash** caused by an Objective-C exception while reading NFC availability
  in hosts without the NFC entitlement. Exceptions raised inside any collector are now
  contained: the field is dropped (`sensors.hasNfc` becomes `null`) and the app keeps
  running.

### Notes

- **Minimum iOS stays 14.0.** On Xcode 27, which only accepts iOS 15.0+, CocoaPods hosts
  need the `post_install` snippet in the README. SPM and manual installation are not
  affected.
- **Host requirements** for `sensors.barometricPressure` (`NSMotionUsageDescription` and,
  on iOS 17.4+, Motion & Fitness authorization) and `integrity.isDoNotDisturbEnabled`
  (Communication Notifications setup) are documented in the README. Without the Intent
  Extension, `isDoNotDisturbEnabled` can be a constant `false` instead of `null`.

## [1.8.0]

### Changed

- **`behavioral.typingCadence`** now emits the **average** inter-event delta (ms, number
  or `null`) instead of the array of deltas.

### Added

- **`KoinFingerprintBridge`**: an Objective-C compatible facade for .NET MAUI Slim
  Binding / Native Library Interop.
- **Extended behavioral collection**: `appForegroundTimeRatio`, `sessionStartHour`,
  `timeToFirstInteractionMs`, `touchXVariance`, `touchYVariance`, `tapPressureAvg`,
  `tapPressureVariance`, `clipboardChangeCount`.
- `device.fontScale`, `hardware.cameraCount`, `isFrontCameraAvailable`,
  `isBackCameraAvailable`, `environment.audioOutputType`, `mediaVolume`.
