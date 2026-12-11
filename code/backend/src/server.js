import express from "express";
import { resolve } from "node:path";
import { fileURLToPath } from "node:url";

const app = express();
const PORT = process.env.PORT || 3000;
const allowedOrigins = new Set(
  (process.env.ALLOWED_ORIGINS || "")
    .split(",")
    .map((origin) => origin.trim())
    .filter(Boolean),
);
const localOrigin = /^https?:\/\/(?:localhost|127\.0\.0\.1)(?::\d+)?$/i;
const requestWindows = new Map();
const requestLimit = 30;
const requestWindowMs = 60_000;
let requestsSeen = 0;
const placesUrl = "https://places.googleapis.com/v1/places";
const searchFieldMask = "places.id,places.displayName,places.formattedAddress";
const placeFieldMask = "id,displayName,formattedAddress";

app.use((req, res, next) => {
  const origin = req.get("Origin");
  if (origin && (allowedOrigins.has(origin) || localOrigin.test(origin))) {
    res.set("Access-Control-Allow-Origin", origin);
    res.set("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
    res.set("Access-Control-Allow-Headers", "Content-Type");
    res.vary("Origin");
  }
  if (req.method === "OPTIONS") return res.sendStatus(204);
  next();
});

app.use(express.json({ limit: "16kb" }));
app.use(express.static("public"));
app.use("/api/places", (req, res, next) => {
  res.set("Cache-Control", "no-store");
  next();
});

app.use("/api/places", (req, res, next) => {
  const now = Date.now();
  requestsSeen += 1;
  if (requestsSeen % 100 === 0) {
    for (const [client, window] of requestWindows) {
      if (window.resetAt <= now) requestWindows.delete(client);
    }
  }
  const client = req.ip || req.socket.remoteAddress || "unknown";
  const window = requestWindows.get(client);
  if (!window || window.resetAt <= now) {
    requestWindows.set(client, { count: 1, resetAt: now + requestWindowMs });
    return next();
  }
  if (window.count >= requestLimit) {
    res.set("Retry-After", String(Math.ceil((window.resetAt - now) / 1000)));
    return res.status(429).json({
      error: "Too many place searches. Please wait a minute and try again.",
    });
  }
  window.count += 1;
  next();
});

app.get("/api/test", (req, res) => {
  res.json({ message: "Message from server" });
});

app.post("/api/places/search", async (req, res) => {
  const query = req.body?.query;
  const destination = req.body?.destination ?? "";
  if (
    typeof query !== "string" ||
    !query.trim() ||
    query.trim().length > 160 ||
    typeof destination !== "string" ||
    destination.trim().length > 120
  ) {
    return res.status(400).json({ error: "Enter a valid place search." });
  }
  if (!process.env.GOOGLE_MAPS_API_KEY) {
    return res.status(503).json({
      error: "Place search is not configured. Set GOOGLE_MAPS_API_KEY on the server.",
    });
  }

  const textQuery = destination.trim()
    ? `${query.trim()} in ${destination.trim()}`
    : query.trim();
  try {
    const response = await fetch(`${placesUrl}:searchText`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-Goog-Api-Key": process.env.GOOGLE_MAPS_API_KEY,
        "X-Goog-FieldMask": searchFieldMask,
      },
      body: JSON.stringify({ textQuery, maxResultCount: 8 }),
      signal: AbortSignal.timeout(10_000),
    });
    if (!response.ok) {
      console.error(`Google Places search failed with status ${response.status}.`);
      return res.status(502).json({
        error: "Google Places could not complete the search. Check the API setup and try again.",
      });
    }

    const data = await response.json();
    const places = Array.isArray(data.places)
      ? data.places.map(toPlace).filter(Boolean)
      : [];
    res.json({ places });
  } catch (error) {
    console.error("Google Places search request failed:", error.message);
    res.status(502).json({
      error: "Could not reach Google Places. Please try again.",
    });
  }
});

app.post("/api/places/details", async (req, res) => {
  const placeId = req.body?.placeId;
  if (
    typeof placeId !== "string" ||
    !placeId.trim() ||
    placeId.trim().length > 255
  ) {
    return res.status(400).json({ error: "Enter a valid Google Place ID." });
  }
  if (!process.env.GOOGLE_MAPS_API_KEY) {
    return res.status(503).json({
      error: "Place search is not configured. Set GOOGLE_MAPS_API_KEY on the server.",
    });
  }

  try {
    const response = await fetch(
      `${placesUrl}/${encodeURIComponent(placeId.trim())}`,
      {
        headers: {
          "X-Goog-Api-Key": process.env.GOOGLE_MAPS_API_KEY,
          "X-Goog-FieldMask": placeFieldMask,
        },
        signal: AbortSignal.timeout(10_000),
      },
    );
    if (!response.ok) {
      console.error(`Google Places details failed with status ${response.status}.`);
      return res.status(502).json({
        error: "Google Places could not load that place. Please try again.",
      });
    }

    const place = toPlace(await response.json());
    if (!place) {
      return res.status(502).json({
        error: "Google Places returned incomplete place details.",
      });
    }
    res.json({ place });
  } catch (error) {
    console.error("Google Places details request failed:", error.message);
    res.status(502).json({
      error: "Could not reach Google Places. Please try again.",
    });
  }
});

function toPlace(place) {
  if (
    typeof place?.id !== "string" ||
    typeof place.displayName?.text !== "string"
  ) {
    return null;
  }
  return {
    placeId: place.id,
    name: place.displayName.text,
    address:
      typeof place.formattedAddress === "string" ? place.formattedAddress : "",
  };
}

if (resolve(process.argv[1] || "") === fileURLToPath(import.meta.url)) {
  app.listen(PORT, () => console.log(`Server listening on ${PORT}`));
}

export default app;
