# API Request Map: Visitor and Guard

This report shows **what triggers an API request**, **which endpoint is called**, and **which actions use local data only**.

All HTTP requests go through [`ApiClient`](./FRONTEND/client/lib/services/api_client.dart).

## At a glance

| Area | Automatic API call on app restart? | Pull-to-refresh behavior | Page-open behavior |
| --- | --- | --- | --- |
| Visitor | No | Home/Profile do not fetch on pull-down | Home/Profile use cached data |
| Guard | No | Home and Profile fetch only when pulled down | History and Suspicious Visitors fetch when opened |

**No periodic polling is used in these flows.**

## Visitor

### Screen and lifecycle behavior

| Screen/action | When a request happens | Request count |
| --- | --- | ---: |
| App launch, restart, or resume | No request. Role/token are read from secure storage. | 0 |
| Home opens; Entry/Exit is selected; QR is generated, hidden, or expires | No request. QR and countdown are local. | 0 |
| Profile opens, or user returns from Profile | No request. Profile/name are read from secure storage. | 0 |
| Pull down on Home or Profile | No server refresh exists on these screens. Profile retry rereads local data. | 0 |
| Login | On submitting valid credentials. | 1 |
| Sign up | On submitting the completed form. | 1 |
| Save profile | On saving changed values. Response is cached locally. | 1 |
| Reset password | On confirming the password change. | 1 |
| Delete account | On confirming account deletion. | 1 |
| Logout | No request; local session data is cleared. | 0 |

### Visitor endpoint list

| Method | Endpoint | Trigger |
| --- | --- | --- |
| `POST` | `/permanent_visitor/signin` | Login |
| `POST` | `/permanent_visitor/signup` | Sign up |
| `PUT` | `/permanent_visitor/updateinfo` | Save profile changes |
| `PUT` | `/permanent_visitor/updateinfo` | Reset password (same endpoint, password fields) |
| `DELETE` | `/permanent_visitor/delete` | Delete account |

### Visitor data notes

| Data/action | Source |
| --- | --- |
| Active role and login token | Secure storage |
| Profile shown on Profile page | Cached profile from secure storage |
| Updated profile after save | Server response, then secure storage |
| Home QR payload and expiration timer | Generated locally; no API request |

## Guard

### Screen and lifecycle behavior

| Screen/action | When a request happens | Request count |
| --- | --- | ---: |
| App launch/restart; Guard Home opens | No request. Home reads cached profile and summary. | 0 |
| Return to Home from Scan/Profile/another child page | No request. Home reloads local cache. | 0 |
| Pull down on Guard Home with an active organization | Refreshes profile, then fetches today's summary. | 2 |
| Pull down on Guard Home with no active organization | Refreshes profile, then checks saved pending organization codes until one is approved. | 1 + 0..N |
| Open Guard Profile | No request. Reads cached profile. | 0 |
| Pull down on Guard Profile | Fetches and caches latest profile. | 1 |
| Open Today's Visitors | Fetches today's history. | 1 |
| Open Search History | Fetches history for the initial date (today). | 1 |
| Select a different Search History date | Fetches the newly selected date. | 1 per selection |
| Toggle Currently Inside or expand a history card | Local filtering/display only. | 0 |
| Open Suspicious Visitors | Fetches suspicious records. | 1 |
| Tap Refresh on Suspicious Visitors | Fetches suspicious records again. | 1 |
| Open QR camera | No request until a QR is detected. | 0 |
| Scan visitor QR | Sends the scan for processing. | 1 |
| Submit Aadhaar scan | Sends the identity number for scan processing. | 1 |
| Submit app-visitor entry form | Records the entry after the form is submitted. | 1 |
| Resolve app-visitor conflict | Sends the `pass_this_time` action. | 1 |
| Confirm Mark as Suspicious | Sends the `mark_suspicious` action. | 1 |
| Submit non-app visitor entry or exit | Sends the corresponding entry/exit request. | 1 |
| Resolve non-app visitor conflict | Resubmits the corresponding entry/exit request with resolution details. | 1 |
| Submit organization code | Sends after the guard confirms with their password. | 1 |
| Organization code returns “already approved” | Verifies access by requesting today's history. | 1 additional |
| Save guard profile changes | Updates server profile; response is cached locally. | 1 |
| Delete guard account | Deletes account, then clears local session/caches. | 1 |
| Login / Sign up | Sends credentials or registration data. | 1 |
| Logout | No request; local session is cleared. | 0 |

**Pending-code refresh detail:** `1 + 0..N` means one profile refresh, followed by zero or more history checks. The number of history checks depends on how many pending organization codes are saved; checking stops when access is confirmed.

### Guard endpoint list

| Method | Endpoint | Trigger |
| --- | --- | --- |
| `POST` | `/security_guard/signin` | Login |
| `POST` | `/security_guard/signup` | Sign up |
| `GET` | `/security_guard/refreshProfile` | Pull down on Guard Home or Guard Profile |
| `PUT` | `/security_guard/updateInfo` | Save guard profile |
| `PUT` | `/security_guard/updateOrganizationInfo` | Submit organization code |
| `DELETE` | `/security_guard/delete` | Delete account |
| `POST` | `/guardHomePage/search_history` | Open Today/Search History, change date, refresh home summary, or verify organization approval |
| `POST` | `/guardHomePage/suspicious_visitors` | Open/refresh Suspicious Visitors |
| `POST` | `/scan_appVisitor/scanVisitor` | Scan visitor QR or submit Aadhaar scan |
| `POST` | `/scan_appVisitor/completeScan` | Submit entry, resolve conflict, or mark suspicious |
| `POST` | `/scan_nonAppVisitor/visitorEntry` | Submit/resolve non-app visitor entry |
| `POST` | `/scan_nonAppVisitor/visitorExit` | Submit/resolve non-app visitor exit |

## Important navigation and refresh rules

| User action | Makes a request? | Notes |
| --- | --- | --- |
| Restart app | No | Session and initial screen data come from secure storage/cache. |
| Visitor changes pages | No | Profile and Home use cached values. |
| Guard returns to Home from a child page | No | Dashboard reloads local cache only. |
| Guard opens History/Suspicious Visitors | Yes | These pages fetch their data when opened. |
| Guard changes Search History date | Yes | One history request for the newly selected date. |
| Guard toggles Currently Inside/expands a record | No | Display-only local operation. |
| Any periodic timer/background polling | No | No polling is used in these flows. |

## Main source files

| Area | Source files |
| --- | --- |
| Session gate | [`common_authGate.dart`](./FRONTEND/client/lib/auth/common/common_authGate.dart) |
| Visitor screens and API service | [`homeScreen.dart`](./FRONTEND/client/lib/features/visitor/home/homeScreen.dart), [`profileScreen.dart`](./FRONTEND/client/lib/features/visitor/profile/profileScreen.dart), [`updateProfileScreen.dart`](./FRONTEND/client/lib/features/visitor/profile/updateProfileScreen.dart), [`vistitor_auth_service.dart`](./FRONTEND/client/lib/services/vistitor_auth_service.dart), [`QRservice.dart`](./FRONTEND/client/lib/services/QRservice.dart) |
| Guard screens and API services | [`guardHome.dart`](./FRONTEND/client/lib/features/guard/home/guardHome.dart), [`guard_profile_screen.dart`](./FRONTEND/client/lib/features/guard/home/guard_profile_screen.dart), [`guard_history_screen.dart`](./FRONTEND/client/lib/features/guard/home/guard_history_screen.dart), [`guard_suspicious_visitors_screen.dart`](./FRONTEND/client/lib/features/guard/home/guard_suspicious_visitors_screen.dart), [`guard_auth_service.dart`](./FRONTEND/client/lib/services/guard_auth_service.dart), [`guard_visit_service.dart`](./FRONTEND/client/lib/services/guard_visit_service.dart) |
