Contains the Flutter code for the frontend application

Requires flutter SDK and the android SDK to compile for android,
These can be installed manually, or for those with nix with ```nix develop```

## Running web place search locally

Place search uses the TravelBuddy backend as a proxy, keeping the Google Maps
API key out of the browser. Enable Places API (New) and billing in Google Cloud,
then create a server-side key restricted to Places API and your backend's IP.

From the repository root, start the backend in one terminal:

```powershell
$env:GOOGLE_MAPS_API_KEY = "put API key here"
cd code\backend\src
npm install
node server.js
```

Start the Flutter web app in a second terminal:

```powershell
cd code\frontend
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000
```

The itinerary editor's **Find a place** action searches the trip destination
for place names or categories such as "pizza places." Google Maps place names
and addresses are fetched for display; itinerary exports retain only Google's
exempt Place ID. Never put the server-side API key in Flutter code or commit it.
