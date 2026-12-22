component extends="tests.resources.baseTest" asyncAll="false" {

    function beforeAll() {
        super.beforeAll();
        cache       = getInstance("cachebox:appCache");
        blogService = getInstance("services.blog");

        // The real scraped lists (if cached), put back after so the next page doesn't have to scrape them live
        savedLists = {};
        [
            "external.events.list",
            "external.events.current",
            "external.news.list"
        ].each((key) => {
            var value = cache.get(key);
            if(!isNull(value)) savedLists[key] = value;
        });

        fakeEvents = [];
        for(var i = 1; i <= 5; i++) {
            fakeEvents.append({
                type         : "Event",
                title        : "Fake Event #i#",
                timestamp    : "",
                link         : "https://leekduck.com/events/fake-event-#i#/",
                datatimestamp: now()
            });
        }

        // Live (one also in the upcoming list, as an event that just started), not started yet and ended
        fakeCurrentEvents = [
            {
                type         : "Event",
                title        : "Fake Live Event",
                timestamp    : "",
                link         : "https://leekduck.com/events/fake-live-event/",
                datatimestamp: dateAdd("h", -1, now()),
                endtimestamp : dateAdd("h", 1, now())
            },
            {
                type         : "Event",
                title        : "Fake Event 1",
                timestamp    : "",
                link         : fakeEvents[1].link,
                datatimestamp: dateAdd("n", -5, now()),
                endtimestamp : dateAdd("d", 1, now())
            },
            {
                type         : "Event",
                title        : "Fake Later Event",
                timestamp    : "",
                link         : "https://leekduck.com/events/fake-later-event/",
                datatimestamp: dateAdd("h", 2, now()),
                endtimestamp : dateAdd("h", 3, now())
            },
            {
                type         : "Event",
                title        : "Fake Ended Event",
                timestamp    : "",
                link         : "https://leekduck.com/events/fake-ended-event/",
                datatimestamp: dateAdd("h", -3, now()),
                endtimestamp : dateAdd("h", -1, now())
            }
        ];

        fakeNews = [];
        for(var i = 1; i <= 4; i++) {
            fakeNews.append({
                link  : "https://pokemongo.com/en/news/fake-#i#",
                img   : "",
                date  : now(),
                header: "Fake News #i#"
            });
        }
    }

    function afterAll() {
        super.afterAll();
        clearExternalCache();
        // Same 10 minute timeouts the blog service caches them with
        savedLists.each((key, value) => {
            cache.set(key, value, 10, 10);
        });
    }

    function run() {
        describe("Blog service - external news/events cache", () => {
            beforeEach(() => {
                setup();
                cache.set(
                    "external.events.list",
                    duplicate(fakeEvents),
                    10,
                    10
                );
                // No events happening now unless a spec sets them
                cache.set("external.events.current", [], 10, 10);
                cache.set(
                    "external.news.list",
                    duplicate(fakeNews),
                    10,
                    10
                );
                // Even numbered fake events are location specific
                fakeEvents.each((event, index) => {
                    cache.set(
                        "external.events.locationSpecific|link=#event.link#",
                        index % 2 == 0,
                        720,
                        720
                    );
                });
                fakeCurrentEvents.each((event) => {
                    cache.set(
                        "external.events.locationSpecific|link=#event.link#",
                        false,
                        720,
                        720
                    );
                });
            });

            it("Slices a page of events and attaches the location specific flag", () => {
                var events = blogService.getEvents(pageSize = 2, offset = 1);

                expect(events.len()).toBe(2);
                expect(events[1].title).toBe("Fake Event 2");
                expect(events[2].title).toBe("Fake Event 3");
                expect(events[1].locationSpecific).toBeTrue();
                expect(events[2].locationSpecific).toBeFalse();
                expect(events[1].current).toBeFalse();
            });

            it("Lists events happening now first, once each, and skips ones not started or ended", () => {
                cache.set(
                    "external.events.current",
                    duplicate(fakeCurrentEvents),
                    10,
                    10
                );

                var events = blogService.getEvents(pageSize = 10, offset = 0);

                expect(events.map((event) => event.title)).toBe([
                    "Fake Live Event",
                    "Fake Event 1",
                    "Fake Event 2",
                    "Fake Event 3",
                    "Fake Event 4",
                    "Fake Event 5"
                ]);
                expect(events.map((event) => event.current)).toBe([true, true, false, false, false, false]);
            });

            it("Skips events of a skipped type (Choose Your Path) in both lists", () => {
                var skipped = {
                    type         : "Choose Your Path",
                    title        : "Fake Choose Your Path",
                    timestamp    : "",
                    link         : "https://leekduck.com/events/fake-choose-your-path/",
                    datatimestamp: dateAdd("h", -1, now()),
                    endtimestamp : dateAdd("h", 1, now())
                };
                cache.set(
                    "external.events.current",
                    [duplicate(skipped)],
                    10,
                    10
                );
                cache.set(
                    "external.events.list",
                    duplicate(fakeEvents).append(duplicate(skipped)),
                    10,
                    10
                );

                var titles = blogService.getEvents(pageSize = 10, offset = 0).map((event) => event.title);

                expect(titles.len()).toBe(5);
                expect(titles).notToInclude("Fake Choose Your Path");
            });

            it("Leaves out events happening now when includeCurrent is false", () => {
                cache.set(
                    "external.events.current",
                    duplicate(fakeCurrentEvents),
                    10,
                    10
                );

                var events = blogService.getEvents(
                    pageSize       = 10,
                    offset         = 0,
                    includeCurrent = false
                );

                expect(events.len()).toBe(5);
                expect(events[1].title).toBe("Fake Event 1");
                expect(events[1].current).toBeFalse();
            });

            it("Gets only events still happening that started within the given days", () => {
                var oldEvent              = duplicate(fakeCurrentEvents[1]);
                oldEvent.title            = "Fake Old Event";
                oldEvent.datatimestamp    = dateAdd("h", -73, now());
                var recentEvent           = duplicate(fakeCurrentEvents[1]);
                recentEvent.title         = "Fake Recent Event";
                recentEvent.datatimestamp = dateAdd("h", -49, now());
                cache.set(
                    "external.events.current",
                    duplicate(fakeCurrentEvents).append(oldEvent).append(recentEvent),
                    10,
                    10
                );

                var events = blogService.getStartedEvents(2);

                expect(events.map((event) => event.title)).toBe([
                    "Fake Live Event",
                    "Fake Event 1",
                    "Fake Recent Event"
                ]);
                expect(events[1].locationSpecific).toBeFalse();
            });

            it("Does not modify the cached event list", () => {
                blogService.getEvents(pageSize = 5, offset = 0);

                cache
                    .get("external.events.list")
                    .each((event) => {
                        expect(event).notToHaveKey("locationSpecific");
                    });
            });

            it("Returns a short last page and an empty page past the end", () => {
                expect(blogService.getEvents(pageSize = 10, offset = 3).len()).toBe(2);
                expect(blogService.getEvents(pageSize = 5, offset = 5)).toBe([]);
                expect(blogService.getEvents(pageSize = 5, offset = 10)).toBe([]);
            });

            it("Slices a page of news", () => {
                var news = blogService.getNews(pageSize = 2, offset = 2);

                expect(news.len()).toBe(2);
                expect(news[1].header).toBe("Fake News 3");
                expect(news[2].header).toBe("Fake News 4");
                expect(blogService.getNews(pageSize = 2, offset = 4)).toBe([]);
            });

            it("Survives the cache clear done when a blog post is created/edited", () => {
                blogService.clearCache();

                expect(cache.get("external.events.list")).notToBeNull();
                expect(cache.get("external.events.current")).notToBeNull();
                expect(cache.get("external.news.list")).notToBeNull();
                expect(cache.get("external.events.locationSpecific|link=#fakeEvents[1].link#")).notToBeNull();
            });
        });
    }

    private void function clearExternalCache() {
        cache.clear("external.events.list");
        cache.clear("external.events.current");
        cache.clear("external.news.list");
        fakeEvents.each((event) => {
            cache.clear("external.events.locationSpecific|link=#event.link#");
        });
        fakeCurrentEvents.each((event) => {
            cache.clear("external.events.locationSpecific|link=#event.link#");
        });
    }

}
