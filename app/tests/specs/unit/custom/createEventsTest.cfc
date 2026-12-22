component extends="tests.resources.baseTest" asyncAll="false" {

    function beforeAll() {
        super.beforeAll();
        adminService = getInstance("services.admin");

        // adminService is a singleton shared with the app - the real services are put back in afterAll
        originalBlog    = adminService.getBlogService();
        originalScraper = adminService.getScraperService();
    }

    function afterAll() {
        if(!isNull(variables.originalBlog)) {
            adminService.setBlogService(originalBlog);
        }
        if(!isNull(variables.originalScraper)) {
            adminService.setScraperService(originalScraper);
        }
        super.afterAll();
    }

    /**
     * An event as the blog service lists it
     */
    private struct function fakeEvent(
        required string slug,
        required date starts,
        string type              = "Event",
        boolean locationSpecific = false
    ) {
        return {
            type            : arguments.type,
            title           : arguments.slug,
            timestamp       : "",
            link            : "https://leekduck.com/events/#arguments.slug#/",
            datatimestamp   : arguments.starts,
            locationSpecific: arguments.locationSpecific
        };
    }

    /**
     * Run createEvents against fake event lists
     * Every event page is served empty, so createEvent stops before it writes anything to the database
     *
     * @return the slug of each event page that was fetched, in order
     */
    private array function runCreateEvents(array upcoming = [], array started = []) {
        var fetched = [];
        var jsoup   = getInstance("javaloader:org.jsoup.Jsoup");

        blogStub = createEmptyMock("models.services.blog")
            .$("getEvents", arguments.upcoming)
            .$("getStartedEvents", arguments.started);
        adminService.setBlogService(blogStub);

        adminService.setScraperService(
            createEmptyMock("models.services.scraper")
                .$(method = "getData", preserveArguments = true)
                .$callback((required string targetURL, boolean returnJSON = false) => {
                    fetched.append(listLast(arguments.targetURL, "/"));
                    return jsoup.parse("<html><body></body></html>");
                })
        );

        adminService.createEvents(eventDaysBefore = 3, eventDaysAfter = 2);
        return fetched;
    }

    function run() {
        describe("adminService.createEvents", () => {
            beforeEach(() => {
                setup();
            });

            it("Creates upcoming events that start within eventDaysBefore", () => {
                var fetched = runCreateEvents(
                    upcoming = [
                        fakeEvent("soon", dateAdd("h", 73, now())),
                        fakeEvent("too-far-away", dateAdd("h", 97, now()))
                    ]
                );

                expect(fetched).toBe(["soon"]);
            });

            it("Updates events that already started, asking for eventDaysAfter days", () => {
                var fetched = runCreateEvents(
                    upcoming = [fakeEvent("soon", dateAdd("h", 25, now()))],
                    started  = [fakeEvent("started", dateAdd("h", -25, now()))]
                );

                expect(fetched).toBe(["soon", "started"]);
                expect(blogStub.$callLog().getStartedEvents[1][1]).toBe(2);
            });

            it("Only processes an event once when it is in both lists", () => {
                var justStarted = fakeEvent("just-started", dateAdd("h", -1, now()));

                var fetched = runCreateEvents(upcoming = [justStarted], started = [duplicate(justStarted)]);

                expect(fetched).toBe(["just-started"]);
            });

            it("Skips started events that are location specific or not a tracked type", () => {
                var fetched = runCreateEvents(
                    started = [
                        fakeEvent(
                            slug             = "local",
                            starts           = dateAdd("h", -1, now()),
                            locationSpecific = true
                        ),
                        fakeEvent(
                            slug   = "untracked",
                            starts = dateAdd("h", -1, now()),
                            type   = "Raid Hour"
                        ),
                        fakeEvent(
                            slug   = "raid-day",
                            starts = dateAdd("h", -1, now()),
                            type   = "Raid Day"
                        )
                    ]
                );

                expect(fetched).toBe(["raid-day"]);
            });
        });
    }

}
