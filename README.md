# ios-sdk
Koin's iOS SDK for Mobile Fingerprinting

> **Migrating from the `KoinFingerprint` pod?** Replace it with the `KoinAntifraud` line
> from [CocoaPods](#cocoapods). The Swift module is still `KoinFingerprint`, so your
> `import KoinFingerprint` does not change.

See the [CHANGELOG](CHANGELOG.md) for what changed in each version. **2.0.0 changes
the payload contract** (`schemaVersion` 2.0, with keys moved and renamed) **and the
public API** (renamed `FraudConfig` flags, iOS 15.0 minimum); read it before upgrading.

## Requirements

- iOS 15.0 or later.
- Xcode 26 or later. The framework is built with Xcode 26 and tested on Xcode 26.2 and
  27; earlier Xcode versions are not supported. App Store uploads also require Xcode 26
  (Apple rule).

> **Upgrading from 1.9.0 with CocoaPods?** 2.0.0 is not on CocoaPods trunk: replace
> `pod 'KoinAntifraud'` with the `:git` / `:tag` line from [CocoaPods](#cocoapods). The
> `post_install` snippet that forced `IPHONEOS_DEPLOYMENT_TARGET = 15.0` on Xcode 27 is
> no longer needed and can be removed from your `Podfile`.

## Installation

### CocoaPods

CocoaPods trunk [stopped accepting new versions](https://blog.cocoapods.org/CocoaPods-Specs-Repo/)
on December 2, 2026, so 2.0.0 and later are not on trunk. Install them from this
repository by adding the following line to your Podfile:

```ruby
pod 'KoinAntifraud', :git => 'https://github.com/koinlatam/ios-sdk.git', :tag => '2.0.0'
```

To upgrade, change the `:tag` to the new version. Versions are listed on the
[releases page](https://github.com/koinlatam/ios-sdk/releases). Versions up to 1.9.0
are still on trunk (`pod 'KoinAntifraud', '~> 1.9'`).
If you want to learn more about CocoaPods for dependency management, check out their
[Using CocoaPods](https://guides.cocoapods.org/using/using-cocoapods.html) guide.

### Swift Package Manager

Available from **1.9.0**.

1. In Xcode, choose **File → Add Package Dependencies…**.
2. Enter the package Git URL: `https://github.com/koinlatam/ios-sdk`.
3. Choose **Exact Version** `2.0.0` (or **Up to Next Major** from `2.0.0`).
4. Add the `KoinFingerprint` library product to your target.
5. Import the module:

```swift
import KoinFingerprint
```

The Swift module and SPM product are `KoinFingerprint`. The CocoaPods pod name remains `KoinAntifraud`.

2.0.0 is a new major version, so an **Up to Next Major** rule starting at `1.9.0` does
not pick it up: change the rule to start at `2.0.0`. Tags earlier than 1.9.0 have
neither a package manifest nor a GitHub Release with `KoinFingerprint-xcframework.zip`,
so they do not resolve through SPM.

Equivalent `Package.swift` dependency:

```swift
.package(url: "https://github.com/koinlatam/ios-sdk.git", exact: "2.0.0")
```

### Manually
- Download `KoinFingerprint-xcframework.zip` from the [releases page](https://github.com/koinlatam/ios-sdk/releases) and unzip it.
- Drag the `KoinFingerprint.xcframework` into the Project Navigator of your Xcode project.
- When prompted with the options for adding files:
  Make sure that `Copy items if needed` is checked, as well as the target you want to add the library to.
- Check your target's "*Frameworks, Libraries, and Embedded Content*" section and make sure the library embed option is set to "*Embed & Sign*". If the framework does not appear there, click the `+` button and select it from the list of available frameworks.
- Check your target's "*Build Phases*" section and make sure the library is listed under "*Link Binary With Libraries*" with its status set to "*Required*". If the framework does not appear there, click the `+` button and select it from the list of available frameworks.

## Usage

First, import the library in your AppDelegate or main file:
```swift
import KoinFingerprint
```

### Basic registration

Now, initiate the beacon at the end of `didFinishLaunchingWithOptions` or `applicationDidFinishLaunching`:
```swift
KoinFingerprinter.register(organizationId: "YOUR_ORG_ID")
```
For production environments an override of the default URL is needed, [learn more here.](docs/methods.md)

### Profiling

After your organization is registered, you can proceed with profiling the
device to get the `sessionId`.

```swift
let sessionId = KoinFingerprinter.profile()
```

The `sessionId` returned needs to be provided by the backend when using
Koin's Gateway or Fraud Prevention services. Custom sessionId and timeout
can be provided when profiling, [learn more here.](docs/methods.md)

- `profile()` reuses the same `sessionId` for 2 hours, then creates a new one.
- Every call collects and sends a new payload in the background. There is no
  completion callback; failed uploads are retried up to 3 times.
- A custom `sessionId` that is empty or whitespace-only sends nothing; the next
  `profile()` creates a new `sessionId`.
- The device position is read at `register()`. If the user grants location access
  later, the position appears from the next app launch on.

### .NET MAUI / ObjC interop facade

Available since 1.8.0. When integrating from C# (.NET MAUI Slim Binding / Native
Library Interop), prefer the ObjC-compatible `KoinFingerprintBridge` over calling
`KoinFingerprinter` directly — it exposes explicit overloads (no Swift default
parameters) and Foundation-friendly types:

```objc
NSError *error = nil;
[KoinFingerprintBridge registerWithOrganizationId:@"YOUR_ORG_ID"
                                              url:KoinFingerprintBridge.defaultURL
                               geoLocationEnabled:YES
                                          timeout:5.0
                                            error:&error];
NSString *sessionId = [KoinFingerprintBridge profile];
```

`register` fails with an error when `organizationId` or `url` is blank, and clamps
`timeout` to `KoinFingerprintBridge.minTimeout`; that timeout is reused by every
`profile` call. `profile` returns the session id immediately — collection and upload
continue asynchronously, with no completion callback. A custom session id can be
passed with `profileWithSessionId:error:`.

The bridge always uses the default `FraudConfig`: `geoLocationEnabled` only turns the
`location` section on or off. To disable other sections, integrate through
`KoinFingerprinter` in Swift.

### Registration with granular configuration

Starting in 1.4.0, `register` accepts an optional `FraudConfig` that lets you
enable or disable individual fields within each section of the payload.

By default, `FraudConfig()` collects everything — so you only need to provide
a config when you want to turn something off.

**Recommended: configure via initializer** (concise, declarative):

```swift
let config = FraudConfig(
    connectivity: ConnectivityConfig(wifiSsid: false, wifiBssid: false),
    behavioral: BehavioralConfig(enabled: false)
)

KoinFingerprinter.register(
    organizationId: "YOUR_ORG_ID",
    url: "YOUR_PRODUCTION_URL",
    config: config
)
```

**Alternative: mutate properties after instantiation** (useful when flags
come from runtime values, feature flags, etc.):

```swift
var config = FraudConfig()
config.behavioral.enabled = false
config.connectivity.wifiSsid = false
config.connectivity.networkType = false
config.integrity.isThirdPartyKeyboardDetected = false

KoinFingerprinter.register(organizationId: "YOUR_ORG_ID", config: config)
```

Every section exposes an `enabled` flag plus one boolean per field. A field disabled
via `FraudConfig` is sent as `null`; a disabled section is sent as `null` as a whole
(see [Reading the payload](#reading-the-payload)). When a field exists only on another
platform (e.g. Android), the iOS SDK does not emit mock keys.

### Reading the payload

Every payload carries `schemaVersion: "2.0"`:

```json
{
  "organizationId": "...",
  "sessionId": "...",
  "metrics": { },
  "mobile": { },
  "deviceInfo": { },
  "sdkVersion": "...",
  "schemaVersion": "2.0"
}
```

- `metrics` keeps the per-section timing (`dispatchedAt`, `executionTime`).
- `mobile.<section>.<field>` holds the data of the sections `accounts`,
  `appCategoryCounts`, `application`, `behavioral`, `calendar`, `connectivity`,
  `contacts`, `crossApplicationUniqueId`, `deviceId`, `environment`, `hardware`,
  `integrity`, `localAuths`, `location`, `media`, `operativeSystem`, `permissions`
  and `sensors`.
- `deviceInfo.<field>` holds the device data (`name`, `model`, `hardwareName`,
  `manufacturer`, `isTablet`, `deviceUptime`, `installedFontsCount`,
  `webViewUserAgent`, `fontScale`), plus `deviceInfo.battery.*` and
  `deviceInfo.screen.*`. `DeviceConfig` and `ScreenConfig` control these keys.

The backend rejects (HTTP 400) a payload that mixes 1.0 and 2.0 names. All paths in
this document are 2.0 paths.

| What you see | Meaning |
|---|---|
| Key absent | iOS cannot collect the field: `mobile.connectivity.mobileSignalStrength`, `deviceInfo.battery` temperature, voltage, health and type, `mobile.environment.ringerMode`, `mobile.contacts.contactsAddedLast30Days`. |
| Key with `null` | The SDK could not read the value on this device or run (the API failed, timed out, or the host did not grant what the field needs), or the field is disabled in `FraudConfig`. |
| Section with `null` | The section is disabled in `FraudConfig` (`enabled = false`), or its collection failed or timed out. |
| `[]` | The list was collected and has no items (e.g. no touches in the window, no motion sensor). |
| `0`, `false` | The SDK read the value and that is what it is. |

`mobile.application` and `deviceInfo` are never `null` (the backend rejects sessions
where they are). When their section is disabled, fails or times out, the object is
still sent with all its keys `null` (for `deviceInfo`, missing screen data sets
`deviceInfo.screen` to `null`). `mobile.sensors` is built from the `sensors` section
plus `availableSensorNames` from the `hardware` section: it is `null` only when both
are missing; otherwise the keys of the missing one are `null`.

Fields that emit `null` when not captured:

| Field | `null` when |
|-------|-------------|
| `mobile.connectivity.networkType` | the network monitor did not answer in time, or the active interface is none of wifi, cellular and ethernet (`"none"` still means no connectivity) |
| `mobile.connectivity.isSimPresent`, `simCount`, `isDualSimActive` | neither the telephony API nor the cellular path answered |
| `mobile.hardware.cpuArchitecture` | `sysctl` failed (`"unknown"` still means an unmapped CPU type) |
| `mobile.environment.installSource` | no provisioning profile and no receipt were found |
| `mobile.crossApplicationUniqueId` | no Metal device is available |
| `mobile.integrity.isDebuggerAttached` | `sysctl` failed |
| `mobile.integrity.targetApps`, `mobile.appCategoryCounts.*` | none of the queried schemes is declared in `LSApplicationQueriesSchemes`, or on the simulator |
| `mobile.sensors.accelerometerTemporal`, `gyroscopeTemporal`, `magnetometerTemporal` | the sensor is unavailable (`[]` when it is available but no sample was captured yet) |
| `mobile.sensors.isHasNfc` | reading the NFC availability failed (hosts without the NFC entitlement) |
| `mobile.contacts.*`, `mobile.calendar.*`, `mobile.media.*` counts | the host does not hold the authorization (see [Privacy-sensitive sections](#privacy-sensitive-sections)) |

`mobile.integrity.suspiciousLibraries` and `mobile.integrity.jailbreakIndicators.suspiciousFiles`
are `[]` when the scan finds nothing. The same applies to `mobile.behavioral.touchPatterns`,
`scrollPatterns`, `swipePatterns` and `interactionIntervals` when there was no event in
the window, and to `mobile.sensors.availableSensorNames` when the device has no motion
sensor.

#### Migrating from 1.9.0

Payload keys that moved or were renamed (besides the `mobile.` / `deviceInfo.` prefix,
and `device` / `screen` becoming `deviceInfo` / `deviceInfo.screen`):

| 1.9.0 key | 2.0.0 key |
|---|---|
| `connectivity.connectionType` | `mobile.connectivity.networkType` |
| `operativeSystem.locale` | `mobile.operativeSystem.languageCountryCode` |
| `hardware.sensors` | `mobile.sensors.availableSensorNames` |
| `hardware.gpsAvailable` | `mobile.hardware.isGpsAvailable` |
| `sensors.hasNfc` | `mobile.sensors.isHasNfc` |
| `integrity.thirdPartyKeyboardDetected` | `mobile.integrity.isThirdPartyKeyboardDetected` |
| `integrity.jailbreakIndicators.cydiaAvailable`, `hasSuspiciousFiles`, `sandboxCompromised` | `mobile.integrity.jailbreakIndicators.isCydiaAvailable`, `isHasSuspiciousFiles`, `isSandboxCompromised` |
| `integrity.quantityInstalledAppsFinance`, `quantityInstalledAppsShopping`, `quantityInstalledAppsGames` | `mobile.appCategoryCounts.finance`, `shopping`, `games` |
| `permission` in `contacts`, `calendar`, `media`, `location` | Removed; see [`mobile.permissions`](#mobilepermissions) |

`FraudConfig` flags were renamed with the keys, so integration code that uses the old
names no longer compiles:

| 1.9.0 flag | 2.0.0 flag |
|---|---|
| `OperativeSystemConfig.locale` | `OperativeSystemConfig.languageCountryCode` |
| `HardwareConfig.sensors` | `HardwareConfig.availableSensorNames` |
| `HardwareConfig.gpsAvailable` | `HardwareConfig.isGpsAvailable` |
| `ConnectivityConfig.connectionType` | `ConnectivityConfig.networkType` |
| `LocationConfig.isLocationPermissionsAlways` | `LocationConfig.isLocationPermissionAlways` |
| `IntegrityConfig.thirdPartyKeyboardDetected` | `IntegrityConfig.isThirdPartyKeyboardDetected` |
| `SensorsConfig.hasNfc` | `SensorsConfig.isHasNfc` |
| `LocationConfig.permission`, `ContactsConfig.permission`, `CalendarConfig.permission`, `MediaConfig.permission` | Removed (no replacement) |

`IntegrityConfig.targetApps` now controls only `mobile.integrity.targetApps`; the new
`IntegrityConfig.appCategoryCounts` (default `true`) controls `mobile.appCategoryCounts`.

### Privacy-sensitive sections

Some sections read data through Apple frameworks that require **`Info.plist` keys or
entitlements in the host app**. Without them the SDK never touches the underlying
framework — there is no prompt and no crash. **The SDK never triggers a system
permission prompt**: the host requests each authorization at the moment that fits its
UX, and the next `profile()` reflects it.

| Field / section | Host requirement |
|---|---|
| `mobile.media` | `NSPhotoLibraryUsageDescription` |
| `mobile.contacts` | `NSContactsUsageDescription` |
| `mobile.calendar` (events) | `NSCalendarsFullAccessUsageDescription` (iOS 17+) and `NSCalendarsUsageDescription` (iOS 16 and earlier) |
| `mobile.calendar` (reminders) | `NSRemindersFullAccessUsageDescription` (iOS 17+) and `NSRemindersUsageDescription` (iOS 16 and earlier) |
| `mobile.location` (position) | `NSLocationWhenInUseUsageDescription` |
| `mobile.location` (visit metrics) | `NSLocationAlwaysAndWhenInUseUsageDescription` and `Always` authorization (see below) |
| `mobile.sensors.barometricPressure` | `NSMotionUsageDescription` and, on iOS 17.4+, the user's Motion & Fitness authorization |
| `mobile.integrity.isDoNotDisturbEnabled` | Communication Notifications setup (see below) |
| `mobile.integrity.targetApps`, `mobile.appCategoryCounts.*` | the queried schemes in `LSApplicationQueriesSchemes` (see below) |
| `mobile.integrity.jailbreakIndicators.isCydiaAvailable` | `cydia` in `LSApplicationQueriesSchemes` |
| `mobile.connectivity.wifiSsid`, `wifiBssid` | the `com.apple.developer.networking.wifi-info` entitlement and location authorization |
| `mobile.application.advertisingId` | `NSUserTrackingUsageDescription` and App Tracking Transparency authorization; otherwise iOS returns a zeroed identifier |

#### `mobile.permissions`

Since 2.0.0 the authorization status is reported only in `mobile.permissions`, read
without prompting. It is sent with exactly these eleven keys, each `"GRANTED"` or
`"NOT_GRANTED"`. It has no `FraudConfig` flag: disabling a section does not remove its
key. Like any other section, `mobile.permissions` is `null` only when its collection
fails or times out.

| Key | Value |
|---|---|
| `accounts`, `application`, `behavioral`, `connectivity`, `hardware`, `integrity`, `screen`, `sensors` | Always `GRANTED`: no user permission gates these sections on iOS |
| `calendar` | Events authorization (iOS 17 `.fullAccess` or `.authorized`). `.writeOnly` is `NOT_GRANTED` |
| `media` | Photo library authorization (`.authorized` or `.limited`) |
| `location` | App location authorization (`Always` or `When In Use`) |

A missing usage description, a denied or undetermined status, or a failure reading it
is `NOT_GRANTED`. There is no `contacts` key.

The sections themselves no longer carry a `permission` key:

- **`mobile.contacts`, `mobile.calendar`, `mobile.media`:** without granted access
  (status not granted, usage description missing, or reading the status failed) every
  count is `null`. iOS 17 `.fullAccess` and iOS 18 `.limited` count as granted
  (limited counts reflect the authorized subset). In `calendar`, the events
  authorization decides `eventsCount`, `eventsNext30Days` and `eventsWithLocation`;
  `eventsRemindersCount` follows the reminders authorization only.
- **`mobile.location`:** the fields that cannot be read stay `null` (for example, the
  coordinates without authorization) without dropping the other keys. Use
  `mobile.location.isLocationPermissionAlways` to tell `Always` from `When In Use`.

#### `location` — visit metrics

`mobile.location.locationVisitsLast7Days`, `frequentLocationsCount` and
`avgDailyMovementKm` come from the SDK's own visit history
(`CLLocationManager.startMonitoringVisits()`). They require `Always` authorization,
both location usage descriptions, and `register(...)` called early in
`application(_:didFinishLaunchingWithOptions:)`. No background mode is needed. The
values stay `null` until the monitor has run for at least 24 hours and then cover a
rolling 7-day window, so a high `null` rate is expected.

#### `sensors` — temporal series

`mobile.sensors.accelerometerTemporal`, `gyroscopeTemporal` and `magnetometerTemporal`
carry up to 5 samples `{x, y, z}`, oldest first, at least 50 ms apart, rounded half-up
to 3 decimal places (same contract as the Android SDK). A disabled flag or an
unavailable axis sends `null`; an available axis with no sample yet sends `[]`.

#### App Review considerations

Defaults are `enabled = true` for parity with the Android SDK, but keeping
`contacts`, `calendar` and `media` enabled in production is subject to App Review
under Guideline 5.1.1 (Data Collection and Storage). Turn a section off
(`enabled = false`) if your app cannot justify that permission to Apple.

### Privacy manifest

The framework ships a `PrivacyInfo.xcprivacy`, which Xcode merges into your app's
privacy report for CocoaPods, SPM and manual integration. It declares the
`UserDefaults` (`CA92.1`) and `FileTimestamp` (`C617.1`) required-reason APIs.

`deviceInfo.deviceUptime`, `mobile.hardware.totalStorage` / `availableStorage` and
`mobile.integrity.isThirdPartyKeyboardDetected` read required-reason APIs (system boot
time, disk space, active keyboards) that are not declared in 2.0.0 and may trigger an
`ITMS-91053` warning on upload. To avoid it, turn those flags off:

```swift
var config = FraudConfig()
config.device.deviceUptime = false
config.hardware.totalStorage = false
config.hardware.availableStorage = false
config.integrity.isThirdPartyKeyboardDetected = false
```

Your App Privacy answers in App Store Connect remain your responsibility, since only
your app knows which sections it enables.

### Payload · `mobile.integrity`

#### `targetApps` signal (installed-apps list)

**What it is.** Optional signal at `mobile.integrity.targetApps` that reports which
applications from a **curated list of URL schemes** respond to
`UIApplication.shared.canOpenURL`. The signal returns the schemes that match,
in the configured order. On the **simulator** the SDK emits `null` — the query
is not reliable outside a physical device. Detection is limited by design:
Apple only allows inspecting previously declared schemes, and most Brazilian
apps (banks, fintechs, gov) now publish only **Universal Links** — those are
**not detectable** through `canOpenURL` and fall outside the signal's reach.

The list is not a list of app names or bundle IDs — it is a list of **URL
schemes** (e.g. `whatsapp`, `instagram`, `nu-branch`). The SDK ships with a
curated default validated on a physical device; you can override it with
your own list when needed.

The same query feeds `mobile.appCategoryCounts` (`finance`, `shopping`, `games`).
With a custom `targetAppsSchemes` list the three counts are always `0`.

**Host-app prerequisites.** For the signal to work, the app embedding the
SDK must:

1. Declare **every desired scheme** inside `LSApplicationQueriesSchemes` in
   the host app's `Info.plist`. Declaring none of them makes `targetApps` and the
   three `mobile.appCategoryCounts` keys come out `null`; declaring only part of the
   list silently **undercounts**.
2. Respect Apple's **~50-entry limit** on `LSApplicationQueriesSchemes` —
   that budget is shared between the SDK's schemes and the host app's own.
3. Account for the **App Review** impact: long lists or sensitive schemes
   may be questioned. Align curation with product/compliance.

<details>
<summary>Default schemes (42)</summary>

```
whatsapp, instagram, fb, tiktok, tg, linkedin, waze, nflx, nordvpn, uberdriver,
ifood.driver, unidriver, meli, mercadopago, shopeebr, nu-branch, picpay,
bancointer, c6bank, itauempresas, itauvarejo, bbapp, santanderpf,
br.gov.caixa.caixamais, com.btg.pactual.banking, appxpinvestimentos,
bradescoapppf, bradescocartoes, bvpd, recarga, crefisamais, pagaleve,
psmyaccount, meugovbr, ectpsmobile, meuinss, caixa.tem, cdt,
br.gov.caixa.caixaloterias, br.gov.caixa.fgm, serasaapp, tp
```

</details>

**How to configure on the SDK.** The signal is toggleable via
`IntegrityConfig.targetApps` (defaults to `true`), and the list of queried
schemes via `IntegrityConfig.targetAppsSchemes`. When `targetAppsSchemes` is
`nil` or empty, the SDK uses its built-in curated default of **42 schemes**. The
category counts are toggled independently via `IntegrityConfig.appCategoryCounts`
(defaults to `true`; `false` sends `mobile.appCategoryCounts` as `null`). To
customize:

```swift
var config = FraudConfig()
config.integrity.targetApps = true
config.integrity.appCategoryCounts = true
// nil or [] keeps the SDK's 42 default schemes; pass an array to override:
config.integrity.targetAppsSchemes = ["whatsapp", "instagram", "my-custom-app"]

KoinFingerprinter.register(organizationId: "YOUR_ORG_ID", config: config)
```

#### `isDoNotDisturbEnabled` signal (Focus Status)

**What it is.** Optional signal at `mobile.integrity.isDoNotDisturbEnabled` that
reports whether the user has a Focus mode (Do Not Disturb, Work, Sleep,
etc.) active. Type: `Bool | null`. Read via Apple's `INFocusStatusCenter`.

**Host-app prerequisites.** Apple restricts this API to **communication
apps**. Without the full setup below the signal is `null` (status not authorized)
or a constant `false` (status authorized but no Intent Extension) — by
design, not a bug. To receive real values the host must:

1. Enable **Communication Notifications** capability on its App ID
2. Register a separate App ID for an Intent Extension (`<host-bundle-id>.FocusStatusIntent`) with the same capability
3. Add an **Intent Extension** target in Xcode declaring `INSendMessageIntent` / `INStartCallIntent`
4. Add `NSFocusStatusUsageDescription` to the host's `Info.plist`
5. Add `com.apple.developer.usernotifications.communication` to the host's `.entitlements`
6. Call `INFocusStatusCenter.default.requestAuthorization` from the host code

See the [host integration guide](docs/host-integration-isDoNotDisturbEnabled.md)
for the full step-by-step.

> **App Review risk.** The Communication Notifications capability is intended
> for messaging and calling apps. Non-communication hosts (delivery, banking,
> e-commerce) should align with their compliance team before submission.
> Apple has been hardening this API in recent iOS versions — treat the signal
> as best-effort.

**How to configure on the SDK.** The signal is toggleable via
`IntegrityConfig.isDoNotDisturbEnabled` (defaults to `true`). When `false`,
the key is sent as `null` and the SDK skips reading the Focus status. Hosts that
will not adopt the setup above can turn it off. The SDK never calls
`requestAuthorization` on its own — that responsibility lives on the host.

```swift
var config = FraudConfig()
config.integrity.isDoNotDisturbEnabled = false
KoinFingerprinter.register(organizationId: "YOUR_ORG_ID", config: config)
```

#### `isThirdPartyKeyboardDetected` — precise signal (optional)

iOS exposes no API to list installed keyboards, so
`mobile.integrity.isThirdPartyKeyboardDetected` is a heuristic by default. To make it
precise, forward the host's extension-point callback; the SDK always allows the
extension and only records it:

```swift
func application(_ application: UIApplication,
                 shouldAllowExtensionPointIdentifier identifier: UIApplication.ExtensionPointIdentifier) -> Bool {
    KoinFingerprinter.shouldAllowExtensionPoint(identifier)
}
```

### Payload · `mobile.behavioral` — typing

`mobile.behavioral.typingCadence` and `typingSpeed` capture typing **timing only —
never the content**, from `UITextField`, `UITextView` and other `UIKeyInput` hosts.
Typing inside a `WKWebView` is not captured. Both are `null` until at least two events
occur.

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| SPM fails to resolve the package | A version earlier than 1.9.0 is selected. SPM needs 1.9.0 or later; the current version is `2.0.0`. |
| SPM keeps resolving a 1.x version | The rule is **Up to Next Major** from `1.9.0`, which excludes 2.0.0. Start the rule at `2.0.0`. |
| `pod install` fails with *None of your spec sources contain a spec satisfying the dependency: `KoinAntifraud (~> 2.0)`* | 2.0.0 is not on CocoaPods trunk. Use the `:git` / `:tag` line from [CocoaPods](#cocoapods). |
| `pod install` or the build fails with a minimum deployment target error | The app targets iOS 14. 2.0.0 requires iOS 15.0. |
| `FraudConfig` code stops compiling after upgrading | Flags were renamed or removed in 2.0.0. See [Migrating from 1.9.0](#migrating-from-190). |
| App crashes at launch with *Library not loaded: KoinFingerprint* (manual install) | The framework is not set to *Embed & Sign*. |
| `mobile.integrity.targetApps` / `mobile.appCategoryCounts.*` always `null` | No queried scheme declared in `LSApplicationQueriesSchemes`, or running on the simulator. |
| `mobile.contacts`, `mobile.calendar` or `mobile.media` counts always `null` | The usage description is missing, or the host has not requested / been granted access (`mobile.permissions` shows `NOT_GRANTED` for `calendar` and `media`). |
| `mobile.location` coordinates `null` with `mobile.permissions.location: "GRANTED"` | Access was granted after `register()`; the position appears from the next launch. |
| Nothing is sent | `register` was not called before `profile`, or the custom `sessionId` is blank. |
| Sessions are not found in production | The production URL was not passed in `register`; without it, payloads go to the sandbox endpoint. |
