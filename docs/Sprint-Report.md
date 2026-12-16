# Sprint 1 Report
Video Link: [Submitted on canvas]
## What's New (User Facing)
* Updates automatically roll out
* There is an installable app
## Work Summary (Developer Facing)
We built a foundation for the project, choosing which tools and structure we will use to create the rest of the application. We also implmeneted a CI/CD pipline to deploy our backend on commits to master. And were able to compile the flutter demo on our machines.
## Unfinished Work
We did not finish our user database integration with the backend. This was due to there being no current login feature or class definitions in code. Which made it hard to plan out how we would structure our database. Though we could use our UML diagrams for this, we have decided to postpone it until the login frontend part is finished so we are sure we are only implmenting what is needed.
## Completed Issues/User Stories
Here are links to the issues that we completed in this sprint:
* https://github.com/B0gos/TravelBuddy/issues/11 11
* https://github.com/B0gos/TravelBuddy/issues/19 19
* https://github.com/B0gos/TravelBuddy/issues/20 20
* https://github.com/B0gos/TravelBuddy/issues/3 3
## Incomplete Issues/User Stories
Here are links to issues we worked on but did not complete in this sprint:
* https://github.com/B0gos/TravelBuddy/issues/22 22 <<Have not decided all details regarding login feature or finilized classes - Moved to next sprint>>
## Code Files for Review
Please review the following code files, which were actively developed during this
sprint, for quality:
* [Backend API server.js file](https://github.com/B0gos/TravelBuddy/blob/master/code/backend/src/server.js)
* [Dockerfile](https://github.com/B0gos/TravelBuddy/blob/master/code/backend/src/Dockerfile)
* [Docker Compose file](https://github.com/B0gos/TravelBuddy/blob/master/code/backend/docker-compose.yml)
* [Github Workflow](https://github.com/B0gos/TravelBuddy/blob/master/.github/workflows/deply-backend_on-push.yml)
* [Flutter demo code](https://github.com/B0gos/TravelBuddy/blob/master/code/frontend/)
## Retrospective Summary
Here's what went well:
* Got most of what we planned done
* No major communication conflicts
* Agreed upon build toolchain / CI-CD pipeline tools that we all are comfortable with using.
Here's what we'd like to improve:
* Our rate at which we are implementing user stories.
Here are changes we plan to implement in the next sprint:
* Spending more time working on project each week

# Sprint 2 Report
Video Link: [Submitted on canvas]
## What's New (User Facing)
* Users can export/import itineraries from the app
* User can create itineraies based on date/budget/location
* User can edit itineraies
* User can search for places to add to an itinerary
* User can view all itineraries they have made/imported
## Work Summary (Developer Facing)
We finished what is basically a minimuim viable product, however without the AI integration this app is supposed to have. With the backend supporting google maps api calls, and the frontend being able to create / edit / view itineraries. And using that maps api to add itinerary items. This means most of our frontend is finished, and the backend just needs the database integration and openai inegration. Along with helpers in the frontend to utilize those features.
## Unfinished Work
Same as last sprint, we did not implement the database integration, for the same reasons as last sprint. However, we also did not implement the proposal class, as this would be directly connected to the openAI integration, which was not completed this sprint, so we did not work on it. As for the openai integration itself, we ran into issues near the end of the sprint due to reaching our token limit, and have chosen to postpone this addition until next sprint rather than buying tokens.
## Completed Issues/User Stories
Here are links to the issues that we completed in this sprint:
* https://github.com/B0gos/TravelBuddy/issues/23 23
* https://github.com/B0gos/TravelBuddy/issues/21 21
* https://github.com/B0gos/TravelBuddy/issues/17 17
* https://github.com/B0gos/TravelBuddy/issues/16 16
* https://github.com/B0gos/TravelBuddy/issues/15 15
* https://github.com/B0gos/TravelBuddy/issues/14 14
* https://github.com/B0gos/TravelBuddy/issues/12 12
* https://github.com/B0gos/TravelBuddy/issues/6 6
* https://github.com/B0gos/TravelBuddy/issues/5 5
## Incomplete Issues/User Stories
Here are links to issues we worked on but did not complete in this sprint:
* https://github.com/B0gos/TravelBuddy/issues/22 22 <<Have not decided all details regarding login feature or finilized classes - Moved to next sprint>>
* https://github.com/B0gos/TravelBuddy/issues/18 18 <<Depends on OpenAi integration being finished - Moved to next Sprint>>
* https://github.com/B0gos/TravelBuddy/issues/9 9 <<Was least priority for this sprint, ran into issues due to token limits>>
## Code Files for Review
Please review the following code files, which were actively developed during this
sprint, for quality:
* [API Server, including all modules](https://github.com/B0gos/TravelBuddy/blob/master/code/backend/src/)
* [Updated Docker Compose file](https://github.com/B0gos/TravelBuddy/blob/master/code/backend/docker-compose.yml)
* [Frontend including helpers, Classes, and views](https://github.com/B0gos/TravelBuddy/blob/master/code/frontend/lib/)
## Retrospective Summary
Here's what went well:
* Got most of a minuimum viable product done
* Current Application structure seems easy to work on and maintainable for now
Here's what we'd like to improve:
* Communication between frontend and backend groups.
Here are changes we plan to implement in the next sprint:
* Creating API specifications which both the frontend and backend groups can use to finish features, without relying on an implmentation to be finished by either side. (Ex: frontend finishes search, and backend simply needs to implement the api spec. So frontend does not need to wait for backend to do anything for their feature to be techinically ready for testing)
