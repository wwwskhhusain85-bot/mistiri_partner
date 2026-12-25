# Mistiri Partner App

Flutter mobile application for service providers (Mistiri / Helpers).

**Developer:** Sk Husain Bin Kasim

## Features

### Authentication Flow
- Language selection and Firebase phone OTP sign-in
- Profile and category setup; partner approval is required to go online

### Categories
- Electrician, Masonary, Metal Worker, Carpenter, Plumber, Painter, Tilling
- Appliance (AC, Washing Machine, Fridge, Dish Washer, Cooler, Fan, Others)
- Mechanic (Car/Bike + Electric/Fuel/Both)
- Cleaner

### Home Screen
- Welcome header with name, notification, profile
- Location selector (Map / Current / Pin / Search)
- Online / Offline toggle
- Advertise banner
- Running job card
- Incoming / Accepted jobs with Accept, Reschedule, Cancel, Chat

### Chat
- Running & Incoming / Done tabs
- Conversation with text, voice, photo (camera/gallery)
- Call button & Go to Order Details

### Jobs
- All / Incoming / Done / Cancelled tabs
- Job details with full info and actions
- New Job Popup notification

### Account
- Profile pic upload (camera/gallery)
- Name, ID, Reviews, Today Earn, Total Earn
- Account details (phone, email, age, gender, address, emergency number, payment methods)
- Settings: Language, Theme (System/Light/Dark/Blue/Green/Orange), Notifications
- Terms, Privacy, Help, Login Sessions
- Logout
- Emergency button opens an SMS draft with the last selected location; the user sends it

### Job cost summary
- Editable items, discount, and fee; completes the active job with a total
- Payment collection and downloadable invoices require a payment backend

## Getting Started

```bash
# Navigate to project
cd mistiri_partner

# Get dependencies
flutter pub get

# Run on device/emulator
flutter run
```

## Project Structure

```
lib/
├── main.dart
├── providers/          # State management (Auth, Job, Theme, Language, Location)
├── screens/
│   ├── auth/           # Login, OTP, Password, Document, Profile, Category
│   ├── home/           # Home + widgets
│   ├── chat/           # Chat list + Conversation
│   ├── job/            # Job list, Details, New Job Popup
│   ├── account/        # Account, Details, Settings
│   └── invoice/        # Editable Invoice
├── utils/              # Theme, Routes
└── models/             # (extend as needed)
```

## Notes

- Both apps use the shared Firebase project `mistiri-b077c`. Customer bookings are published to `service_requests`, which this app watches for approved, online partners with matching categories. Keep the Firestore rules in both app folders aligned; deploy the rules from either folder with `firebase deploy --only firestore:rules --project mistiri-b077c`.
- Web uses the supplied Firebase app configuration, but web push notifications and browser phone sign-in are not configured.
- Firebase phone auth and an approved partner profile must be configured in the Firebase project.
- Search and GPS work without an embedded map. To enable the Android map, configure
  an Android-restricted Google Maps SDK key in the `GOOGLE_MAPS_API_KEY`
  environment variable and build with `--dart-define=GOOGLE_MAPS_ENABLED=true`.
  Enable the Maps SDK for Android and restrict the key to the app's package and
  signing certificate. Do not commit the key.
- Customer contact details and distance become available after a customer shares
  their information and the partner accepts the job. Distance is a straight-line estimate.
- Wallet transactions require a connected payment service.

## License

Private - Developed by Sk Husain Bin Kasim
