component extends="tests.resources.baseTest" asyncAll="false" {

    function beforeAll() {
        super.beforeAll();
        mockTrainer = getInstance("tests.resources.mockTrainer");
        trainer     = mockTrainer.make();

        bulbasaurId = globalFunctions.pokemonId(1, "Bulbasaur");
        megaId      = queryExecute("SELECT MIN(id) AS id FROM pokemon WHERE mega = true AND shiny = true").id;
        gigaId      = queryExecute("SELECT MIN(id) AS id FROM pokemon WHERE giga = true AND shiny = true").id;

        setup();
        var event = post(
            route  = "/pokedex/addCustomPokedex",
            params = {
                name   : "Mega Giga Shiny #left(createUUID(), 50)#",
                public : false,
                pokemon: [bulbasaurId, megaId, gigaId]
            }
        );
        customid = deserializeJSON(event.getRenderedContent()).data.id;
    }

    function afterAll() {
        super.afterAll();
        mockTrainer.deleteTrainer();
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

    function run() {
        describe("Custom pokedex with mega and gigantamax pokemon", () => {
            it("Shows mega and gigantamax entries in the caught view", () => {
                var html = customHtml(false);
                expect(html).toContain("data-id=""#bulbasaurId#""");
                expect(html).toContain("data-id=""#megaId#""");
                expect(html).toContain("data-id=""#gigaId#""");
            });

            it("Hides mega and gigantamax entries in the shiny view", () => {
                var html = customHtml(true);
                expect(html).toContain("data-id=""#bulbasaurId#""");
                expect(html).notToContain("data-id=""#megaId#""");
                expect(html).notToContain("data-id=""#gigaId#""");
            });
        });
    }

}
