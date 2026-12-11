// Runs the api
import openapi from "./openai-api.js"
import database from "./database.js"
import express from "express";
// Imported only so the error handler can tell an upstream OpenAI failure
// apart from a bug in this server.
import OpenAI from "openai";

const app = express();
const PORT = process.env.PORT || 3000;

// Parse JSON request bodies on the POST routes below.
app.use(express.json());

// The Flutter web build is served from a different origin than this API, so
// browsers preflight every POST. Allowing it here avoids a CORS dependency.
app.use((req, res, next) => {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Headers", "Content-Type");
  res.set("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
  if (req.method === "OPTIONS") return res.sendStatus(204);
  next();
});

// Serve static client files
app.use(express.static("public"));

// There is no login system, so the client states which account it is acting
// on: a query parameter on GETs, a body field on POSTs. Responds 400 and
// returns null when it is missing.
function requireUserId(req, res) {
  const userId = req.method === "GET" ? req.query.userId : req.body?.userId;
  if (typeof userId !== "string" || userId.trim() === "") {
    res.status(400).json({ error: "userId is required" });
    return null;
  }
  return userId;
}


// API test to see if server is working
app.get("/api/test", (req, res) => {
  res.json({ message: "Message from server" });
});

// Adds a new Itinerary to the account
app.post('/api/user/itineraries/add', async (req, res) => {
  const userId = requireUserId(req, res);
  if (userId === null) return;

  const itinerary = req.body?.itinerary;
  if (!itinerary || typeof itinerary.title !== "string") {
    return res.status(400).json({ error: "itinerary with a title is required" });
  }

  // Titles identify itineraries, so storing one that already exists replaces
  // it rather than creating a second copy.
  const replaced = await database.addItinerary(userId, itinerary);
  res.status(replaced ? 200 : 201).json({ replaced });
});

// Removes Itinerary from user account (any change replaces whole itinerary)
app.post('/api/user/itineraries/remove', async (req, res) => {
  const userId = requireUserId(req, res);
  if (userId === null) return;

  const title = req.body?.title;
  if (typeof title !== "string" || title.trim() === "") {
    return res.status(400).json({ error: "title is required" });
  }

  const removed = await database.removeItinerary(userId, title);
  if (!removed) return res.status(404).json({ error: "itinerary not found" });
  res.json({ removed: true });
});

// Get all Itineraries
app.get('/api/user/itineraries/fetchAll', async (req, res) => {
  const userId = requireUserId(req, res);
  if (userId === null) return;

  res.json({ itineraries: await database.getItineraries(userId) });
});

// Get all Itinerary Items
app.get('/api/user/itineraries/fetchItems', async (req, res) => {
  const userId = requireUserId(req, res);
  if (userId === null) return;

  const title = req.query.title;
  if (typeof title !== "string" || title.trim() === "") {
    return res.status(400).json({ error: "title is required" });
  }

  const itinerary = await database.getItinerary(userId, title);
  if (itinerary === null) return res.status(404).json({ error: "itinerary not found" });
  res.json({ events: itinerary.events ?? [] });
});

// Generates a brand new Itinerary from a plain language request. The result is
// returned but not stored -- the client saves it with /add once the user
// accepts it.
app.post('/api/user/itineraries/generate', async (req, res) => {
  const request = req.body?.request;
  if (!request) return res.status(400).json({ error: "request is required" });

  res.json({ itinerary: await openapi.requestNewItinerary(request) });
});

// Reworks one of the user's stored Itineraries. Like /generate, the result is
// returned rather than saved, so the user can reject the suggestion.
app.post('/api/user/itineraries/modify', async (req, res) => {
  const userId = requireUserId(req, res);
  if (userId === null) return;

  const { title, request } = req.body ?? {};
  if (typeof title !== "string" || !request) {
    return res.status(400).json({ error: "title and request are required" });
  }

  const oldItinerary = await database.getItinerary(userId, title);
  if (oldItinerary === null) return res.status(404).json({ error: "itinerary not found" });

  res.json({ itinerary: await openapi.requestChangedItinerary(request, oldItinerary) });
});

// Express 5 forwards rejected promises from the handlers above to here, so a
// failed database or OpenAI call becomes a 500 instead of an unhandled
// rejection that takes the process down.
app.use((err, req, res, next) => {
  // express.json() marks unparseable bodies as safe to show the caller, which
  // is the client's own mistake and worth reporting precisely. Errors from
  // upstream services carry a status too, but not this flag -- those get
  // logged and reduced to a 502 so provider details stay server side.
  if (err.expose) {
    return res.status(err.status ?? 400).json({ error: err.message });
  }

  console.error(err);
  const upstream = err instanceof OpenAI.APIError;
  res.status(upstream ? 502 : 500).json({
    error: upstream ? "itinerary service unavailable" : "internal server error",
  });
});

// Fail during startup rather than on the first request if Mongo is unreachable.
// compose restarts the container, which doubles as a retry while the database
// is still coming up.
try {
  await database.connect();
} catch (err) {
  console.error("Could not connect to the database:", err.message);
  process.exit(1);
}

app.listen(PORT, () => console.log(`Server listening on ${PORT}`));
