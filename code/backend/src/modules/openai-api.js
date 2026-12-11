// Handles calls to the OpenAI API
import fs from "fs";
import OpenAI from "openai";

const client = new OpenAI({
	  apiKey: fs.readFileSync(`/run/secrets/openai-api-key`, "utf8").trim()
	});

const MODEL = "gpt-4o-mini";

// The example below is valid JSON on purpose: the model is asked to echo this
// shape back, and anything it returns is parsed directly. Dates are ISO 8601
// so the Flutter client can hand them to DateTime.parse.
const header = `
A user wishes to create or modify an itinerary.
Respond with a single JSON object in the following format, and nothing else:

{
	"title": "[Itinerary Title]",
	"destination": "[Destination name]",
	"startDate": "[first day, ISO 8601]",
	"endDate": "[last day, ISO 8601]",
	"budget": "[Budget in USD, as a number]",
	"events": [
		{
			"startTime": "[start time/date of event, ISO 8601]",
			"endTime": "[end time/date of event, ISO 8601]",
			"location": "[location name of event]",
			"title": "[name of event]",
			"description": "[short description]"
		}
	]
}

Provided user input:
`;

const changeHeader = "\nProvided old Itinerary:\n";

class OpenApi {
	// Sends one prompt and returns the itinerary the model replied with.
	async #requestItinerary(prompt) {
		const completion = await client.chat.completions.create({
			model: MODEL,
			response_format: { type: "json_object" },
			messages: [{ role: "user", content: prompt }],
		});

		const content = completion.choices[0]?.message?.content;
		if (!content) throw new Error("OpenAI returned an empty response");

		return JSON.parse(content);
	}

	// Request a new Itinerary given a user request
	async requestNewItinerary(userRequest) {
		return await this.#requestItinerary(
			header + JSON.stringify(userRequest, null, 2),
		);
	}

	// Request a new Itinerary given an old Itinerary and a request
	async requestChangedItinerary(userRequest, oldItinerary) {
		return await this.#requestItinerary(
			header +
				JSON.stringify(userRequest, null, 2) +
				changeHeader +
				JSON.stringify(oldItinerary, null, 2),
		);
	}
}

export default new OpenApi();
