This folder contains the server-side code for the program,

You can run it with:
(1) With Node.js installed, start the API from `code/backend/src` with `npm install` and `node server.js`.
(2) With Docker and Docker Compose installed, run `docker compose up --build` from `code/backend`.
(3) With nix installed run `nix develop` and then use method 1

Hosted API is on TCP port 3000.

## Google Places search

The backend proxies Place Search and Place Details requests so the Google API key
is never sent to the Flutter client. In Google Cloud, enable Places API (New)
and billing, then create an API key restricted to Places API and the backend's
server IP.

For a local Node.js run, set the key in PowerShell before starting the server:

```powershell
$env:GOOGLE_MAPS_API_KEY = "your-server-side-key"
node server.js
```

For Docker Compose, set `GOOGLE_MAPS_API_KEY` in the environment before running
Compose, or put it in a local `code/backend/.env` file. Do not commit the key.
For deployment, set `ALLOWED_ORIGINS` to a comma-separated list of the frontend
origins allowed to call the backend. Localhost origins are allowed for Flutter
development.
