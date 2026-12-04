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

            it("Shows mega and gigantamax entries as unavailable, with their normal sprite, in the shiny view", () => {
                var html           = customHtml(true);
                var bulbasaurBlock = globalFunctions.cellBlock(html, bulbasaurId);
                expect(bulbasaurBlock).notToContain("shiny not released");
                expect(bulbasaurBlock).toContain("role=""checkbox""");
                expect(bulbasaurBlock).toContain("/shinysprites/");

                for(var id in [megaId, gigaId]) {
                    var block = globalFunctions.cellBlock(html, id);
                    expect(block).toContain("shiny not released");
                    expect(block).toContain("/sprites/");
                    expect(block).notToContain("/shinysprites/");
                    expect(block).notToContain("role=""checkbox""");
                }

                // Only the registerable entry counts toward the tally
                expect(html).toContain("data-total=""1""");
            });
        });
    }

}
