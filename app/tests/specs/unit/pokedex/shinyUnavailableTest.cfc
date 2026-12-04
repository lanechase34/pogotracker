component extends="tests.resources.baseTest" asyncAll="false" {

    function beforeAll() {
        super.beforeAll();
        mockTrainer = getInstance("tests.resources.mockTrainer");
        trainer     = mockTrainer.make(); // read-only specs, one trainer is enough

        noShinyRegion    = "Kanto";
        noShinyId        = globalFunctions.pokemonId(1, "Bulbasaur");
        shinyId          = globalFunctions.pokemonId(2, "Ivysaur");
        noShinyCostumeId = globalFunctions.pokemonId(1, "Bulbasaur", "Party Hat");
        shinyCostumeId   = globalFunctions.pokemonId(1, "Bulbasaur", "Pikachu Visor");
        // The same two pokemon double as the shadow pokemon without / with a shiny shadow
        noShinyShadowId  = noShinyId;
        shinyShadowId    = shinyId;

        // The specs set the release flags they need, afterAll puts every row back as it was
        var flags = {
            "#noShinyId#": {
                live       : true,
                shiny      : false,
                shadow     : true,
                shadowshiny: false
            },
            "#shinyId#": {
                live       : true,
                shiny      : true,
                shadow     : true,
                shadowshiny: true
            },
            "#noShinyCostumeId#": {live: true, shiny: false},
            "#shinyCostumeId#"  : {live: true, shiny: true}
        };
        originalFlags = {};
        try {
            flags.each((id, data) => {
                var row           = testData.getRowById("pokemon", id);
                originalFlags[id] = data.map((column) => row[column]);
                testData.updateRow("pokemon", id, data);
            });

            // Custom pokedex of only the pokemon with no shiny
            setup();
            var event = post(
                route  = "/pokedex/addCustomPokedex",
                params = {
                    name   : "No Shiny #left(createUUID(), 50)#",
                    public : false,
                    pokemon: [noShinyId]
                }
            );
            customid = deserializeJSON(event.getRenderedContent()).data.id;
        }
        catch(any e) {
            restoreFlags();
            rethrow;
        }
    }

    function afterAll() {
        super.afterAll();
        restoreFlags();
        mockTrainer.deleteTrainer();
    }

    /**
     * Put the pokemon release flags back as they were before this spec
     */
    private void function restoreFlags() {
        originalFlags.each((id, data) => {
            testData.updateRow("pokemon", id, data);
        });
        originalFlags = {};
        getInstance("services.pokemon").clearAllCaches();
    }

    /**
     * The rendered getPokedex grid
     */
    private string function pokedexHtml(required struct params) {
        setup();
        var event = get(route = "/pokedex/getPokedex", params = arguments.params);
        return event.getRenderedContent();
    }

    /**
     * The rendered getCustomPokedex grid
     */
    private string function customHtml(required boolean shiny) {
        setup();
        var event = get(
            route  = "/pokedex/getCustomPokedex",
            params = {
                customid: customid,
                shiny   : arguments.shiny,
                hundo   : false
            }
        );
        return event.getRenderedContent();
    }

    /**
     * The cell is a disabled, display only cell with the normal sprite
     */
    private void function expectUnavailable(required string html, required numeric pokemonid) {
        var block = globalFunctions.cellBlock(arguments.html, arguments.pokemonid);
        expect(block).toContain("shiny not released");
        expect(block).toContain("/sprites/");
        expect(block).notToContain("/shinysprites/");
        expect(block).notToContain("role=""checkbox""");
        expect(block).notToContain("tabindex");
    }

    /**
     * The cell is a normal registerable cell with the shiny sprite
     */
    private void function expectRegisterableShiny(required string html, required numeric pokemonid) {
        var block = globalFunctions.cellBlock(arguments.html, arguments.pokemonid);
        expect(block).notToContain("shiny not released");
        expect(block).toContain("role=""checkbox""");
        expect(block).toContain("/shinysprites/");
    }

    /**
     * The registered tally only counts the registerable cells
     */
    private void function expectTotalMatchesRegisterable(required string html) {
        var registerable = reMatch("role=""checkbox""", arguments.html).len();
        expect(arguments.html).toContain("data-total=""#registerable#""");
    }

    function run() {
        describe("Shiny views keep pokemon without a released shiny as unavailable cells", () => {
            describe("Pokedex", () => {
                it("Shows a pokemon with no shiny as unavailable, with its normal sprite, in the shiny view", () => {
                    var html = pokedexHtml({region: noShinyRegion, shiny: true});
                    expect(html).toContain("data-view=""shiny""");
                    expectUnavailable(html, noShinyId);
                    expectRegisterableShiny(html, shinyId);
                    expectTotalMatchesRegisterable(html);
                });

                it("Keeps the same pokemon registerable in the caught view", () => {
                    var html  = pokedexHtml({region: noShinyRegion, shiny: false});
                    var block = globalFunctions.cellBlock(html, noShinyId);
                    expect(block).toContain("role=""checkbox""");
                    expect(block).notToContain("shiny not released");
                    expect(html).notToContain("unavailable");
                });
            });

            describe("Custom pokedex", () => {
                it("Shows a pokemon with no shiny as unavailable in the shiny view", () => {
                    expectUnavailable(customHtml(true), noShinyId);
                });

                it("Counts nothing, without the empty message, when no entry has a shiny", () => {
                    var html = customHtml(true);
                    expect(html).toContain("data-total=""0""");
                    expect(html).toContain("data-registered=""0""");
                    expect(html).notToContain("No Pokemon found");
                });

                it("Keeps the same pokemon registerable in the caught view", () => {
                    var html = customHtml(false);
                    expect(globalFunctions.cellBlock(html, noShinyId)).toContain("role=""checkbox""");
                    expect(html).toContain("data-total=""1""");
                });
            });

            describe("Shadow pokedex", () => {
                it("Shows a shadow pokemon with no shiny shadow as unavailable in the shiny view", () => {
                    var html = pokedexHtml({
                        region: "shadowRegion",
                        shiny : true,
                        shadow: true
                    });
                    expect(html).toContain("data-view=""shadowshiny""");
                    expectUnavailable(html, noShinyShadowId);
                    expectRegisterableShiny(html, shinyShadowId);
                    expectTotalMatchesRegisterable(html);
                });

                it("Keeps the same pokemon registerable in the shadow view", () => {
                    var html = pokedexHtml({
                        region: "shadowRegion",
                        shiny : false,
                        shadow: true
                    });
                    expect(globalFunctions.cellBlock(html, noShinyShadowId)).toContain("role=""checkbox""");
                    expect(html).notToContain("unavailable");
                });
            });

            describe("Costume pokedex", () => {
                it("Shows a costume pokemon with no shiny as unavailable in the shiny view", () => {
                    var html = pokedexHtml({
                        region : "costumeRegion",
                        shiny  : true,
                        costume: true
                    });
                    expect(html).toContain("data-view=""costumeshiny""");
                    expectUnavailable(html, noShinyCostumeId);
                    expectRegisterableShiny(html, shinyCostumeId);
                    expectTotalMatchesRegisterable(html);
                });

                it("Keeps the same pokemon registerable in the costume view", () => {
                    var html = pokedexHtml({
                        region : "costumeRegion",
                        shiny  : false,
                        costume: true
                    });
                    expect(globalFunctions.cellBlock(html, noShinyCostumeId)).toContain("role=""checkbox""");
                    expect(html).notToContain("unavailable");
                });
            });
        });
    }

}
