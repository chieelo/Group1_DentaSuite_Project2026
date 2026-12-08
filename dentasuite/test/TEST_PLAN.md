# DentaSuite Automated Test Plan

## Application scope

DentaSuite is a Flutter clinic-management app. `DentaSuiteApp` opens the login
screen; successful authentication routes to a role-aware home screen with
dashboard, patient directory, treatments, profile, and (for dentists) certificate
or (for administrators) account destinations. Patient records, dental charts,
treatments, staff accounts, and own-account changes are handled by HTTP services
against the configured AWS API. The project uses `StatefulWidget` state, has
four API-backed model types (`AppUser`, `Staff`, `TreatmentHistory`, and
`DentalRecord`), and has no existing repository/provider layer or API test
seam.

## Scenarios and cases

| ID | Scenario / case | Expected result | Test type |
|---|---|---|---|
| U1 | Parse an app user and resolve its name, role, and role flags, including an unknown role | API fields map correctly and unknown roles are reported as `UNKNOWN` | Unit |
| U2 | Parse staff API values represented as strings/booleans and resolve role/status | Staff fields normalize and unknown roles remain safe | Unit |
| U3 | Parse treatment records with alternate IDs and optional tooth/description fields; serialize a record | Supported aliases/defaults and API keys are preserved | Unit |
| U4 | Parse dental-record hex colors and boolean variants, handle invalid colors, serialize, and copy a record | Colors/flags round-trip; invalid colors use the existing ivory fallback; copies retain unchanged fields | Unit |
| U5 | Check access permissions for admin, dentist, and assistant | Each role receives the existing permission matrix | Unit |
| U6 | Login with valid, rejected, malformed, incomplete, and invalid-role API responses | Valid user returned; failures surface as exceptions; username is trimmed in the request | Unit + mocked HTTP |
| U7 | Load nested patient data and reject server errors | Patient and medical fields are mapped; errors are explicit | Unit + mocked HTTP |
| U8 | Load treatment histories and reject blank IDs without sending a request | Valid list is parsed; invalid IDs fail before HTTP | Unit + mocked HTTP |
| W1 | Submit login without credentials and toggle password visibility | Inline form remains available, feedback is shown, no request is sent, and visibility toggles | Widget |
| W2 | Submit login with rejected credentials | Error is shown and the user remains on the login screen | Widget + mocked HTTP |
| W3 | Submit the empty new-patient form | Required-field feedback is shown and no request is sent | Widget |
| W4 | Submit an invalid change-password form | Password validation feedback is shown and no request is sent | Widget |
| I1 | Log in as a dentist, open a patient, open the dental chart, mark a tooth missing, and save | Role-appropriate home is shown; the mocked save contains the patient ID and 32 tooth records with the changed status | End-to-end widget integration |
| I2 | Log in as an administrator and open Accounts | Accounts destination is visible and staff data comes from the fake API | End-to-end widget integration |

## Test isolation and execution

All service-backed tests use `package:http/testing.dart` with an in-memory
`MockClient`; tests do not send real API requests. Widget workflow tests mount
the app and exercise its screens/navigation while routing API calls to the same
fake client. The end-to-end widget integration cases run in the regular Flutter
test runner, so they can be executed in this environment without a device or
live backend.

Run the suites with:

```text
flutter test
```

The test outcome report should distinguish passed, failed, and skipped cases;
no result is considered passed unless the command was executed.
