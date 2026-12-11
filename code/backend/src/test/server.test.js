import assert from "node:assert/strict";
import { after, before, test } from "node:test";

import app from "../server.js";

let server;
let baseUrl;

before(async () => {
  server = app.listen(0);
  await new Promise((resolve) => server.once("listening", resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  server.closeAllConnections();
  await new Promise((resolve, reject) => {
    server.close((error) => (error ? reject(error) : resolve()));
  });
});

test("search and details return only requested place fields", async (t) => {
  const originalFetch = globalThis.fetch;
  const originalApiKey = process.env.GOOGLE_MAPS_API_KEY;
  process.env.GOOGLE_MAPS_API_KEY = "test-server-key";
  t.after(() => {
    globalThis.fetch = originalFetch;
    if (originalApiKey === undefined) {
      delete process.env.GOOGLE_MAPS_API_KEY;
    } else {
      process.env.GOOGLE_MAPS_API_KEY = originalApiKey;
    }
  });

  globalThis.fetch = async (url, options) => {
    assert.equal(options.headers["X-Goog-Api-Key"], "test-server-key");
    assert.equal(
      options.headers["X-Goog-FieldMask"],
      String(url).endsWith(":searchText")
        ? "places.id,places.displayName,places.formattedAddress"
        : "id,displayName,formattedAddress",
    );
    if (String(url).endsWith(":searchText")) {
      assert.deepEqual(JSON.parse(options.body), {
        textQuery: "pizza places in Seattle",
        maxResultCount: 8,
      });
      return Response.json({
        places: [
          {
            id: "ChIJtest123",
            displayName: { text: "Example Pizzeria" },
            formattedAddress: "1 Main Street, Seattle",
          },
        ],
      });
    }
    assert.equal(String(url), "https://places.googleapis.com/v1/places/ChIJtest123");
    return Response.json({
      id: "ChIJtest123",
      displayName: { text: "Example Pizzeria" },
      formattedAddress: "1 Main Street, Seattle",
    });
  };

  const search = await originalFetch(`${baseUrl}/api/places/search`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Origin: "http://localhost:54321",
    },
    body: JSON.stringify({ query: "pizza places", destination: "Seattle" }),
  });
  assert.equal(search.status, 200);
  assert.equal(
    search.headers.get("access-control-allow-origin"),
    "http://localhost:54321",
  );
  assert.deepEqual(await search.json(), {
    places: [
      {
        placeId: "ChIJtest123",
        name: "Example Pizzeria",
        address: "1 Main Street, Seattle",
      },
    ],
  });
  assert.equal(search.headers.get("cache-control"), "no-store");

  const details = await originalFetch(`${baseUrl}/api/places/details`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ placeId: "ChIJtest123" }),
  });
  assert.equal(details.status, 200);
  assert.deepEqual(await details.json(), {
    place: {
      placeId: "ChIJtest123",
      name: "Example Pizzeria",
      address: "1 Main Street, Seattle",
    },
  });
});

test("rejects malformed queries and reports missing server configuration", async (t) => {
  const originalFetch = globalThis.fetch;
  const originalApiKey = process.env.GOOGLE_MAPS_API_KEY;
  delete process.env.GOOGLE_MAPS_API_KEY;
  globalThis.fetch = () => {
    throw new Error("Google Places must not be called");
  };
  t.after(() => {
    globalThis.fetch = originalFetch;
    if (originalApiKey === undefined) {
      delete process.env.GOOGLE_MAPS_API_KEY;
    } else {
      process.env.GOOGLE_MAPS_API_KEY = originalApiKey;
    }
  });

  const invalid = await originalFetch(`${baseUrl}/api/places/search`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ query: " " }),
  });
  assert.equal(invalid.status, 400);

  const unconfigured = await originalFetch(`${baseUrl}/api/places/search`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ query: "pizza places" }),
  });
  assert.equal(unconfigured.status, 503);
  assert.match((await unconfigured.json()).error, /GOOGLE_MAPS_API_KEY/);
});
