// Handles calls to the database
import fs from "fs";
import { MongoClient } from "mongodb";

const mongoPasswd = fs.readFileSync(`/run/secrets/mongodb-password`, "utf8").trim();

// Connection URI. 10.121.1.3 is the database service's static address on the
// internal compose network. The password is URL encoded so that special
// characters in the secret file do not corrupt the URI.
const uri = "mongodb://root:" + encodeURIComponent(mongoPasswd) + "@10.121.1.3:27017/?authSource=admin";
const client = new MongoClient(uri);

// Every user gets a single document in this collection holding all of their
// itineraries, matching the shape in docs/api-spec.json:
//
//   { userId, name, itineraries: [ { title, destination, startDate,
//                                    endDate, budget, events: [ ... ] } ] }
const DB_NAME = "travelbuddy";
const COLLECTION = "users";

class Database {
	constructor() {
		this.users = client.db(DB_NAME).collection(COLLECTION);
	}

	// Opens the connection pool. Called once during startup so that an
	// unreachable database fails loudly instead of on the first request.
	async connect() {
		await client.connect();
		// One document per user, so userId must be unique.
		await this.users.createIndex({ userId: 1 }, { unique: true });
	}

	async disconnect() {
		await client.close();
	}

	// All itineraries belonging to a user. Unknown users have none yet, which
	// is not an error -- they simply get an empty list.
	async getItineraries(userId) {
		const user = await this.users.findOne(
			{ userId },
			{ projection: { _id: 0, itineraries: 1 } },
		);
		return user?.itineraries ?? [];
	}

	// A single itinerary by title, or null when the user has no such trip.
	// Titles are the only identifier the itinerary format provides.
	async getItinerary(userId, title) {
		const itineraries = await this.getItineraries(userId);
		return itineraries.find((itinerary) => itinerary.title === title) ?? null;
	}

	// Stores an itinerary. Any change replaces the whole itinerary, so an
	// existing trip with the same title is overwritten rather than duplicated.
	// Returns true when an existing itinerary was replaced.
	async addItinerary(userId, itinerary) {
		const replaced = await this.users.updateOne(
			{ userId, "itineraries.title": itinerary.title },
			{ $set: { "itineraries.$": itinerary } },
		);
		if (replaced.matchedCount > 0) return true;

		// No itinerary with that title yet -- append it, creating the user
		// document if this is their first trip.
		await this.users.updateOne(
			{ userId },
			{
				$push: { itineraries: itinerary },
				$setOnInsert: { userId },
			},
			{ upsert: true },
		);
		return false;
	}

	// Drops an itinerary by title. Returns true when one was actually removed.
	async removeItinerary(userId, title) {
		const result = await this.users.updateOne(
			{ userId },
			{ $pull: { itineraries: { title } } },
		);
		return result.modifiedCount > 0;
	}
}

// A single shared instance -- the Mongo driver pools connections internally,
// so there is no reason for callers to build their own.
export default new Database();
