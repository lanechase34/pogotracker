component extends="base" {

    /**
     * Seeds the event pokedexes
     * Pokemon are matched on their natural key
     * Events whose link already exists, and pokemon this environment doesn't have, are skipped
     */
    function run(qb, mockdata) {
        var events = super.getEvents();
        if(!events.len()) return;

        var pokemonIds = queryExecute(
            "SELECT id, number, name, gender, costume, costumetype FROM pokemon",
            {},
            {returnType: "array"}
        ).reduce((ids, row) => {
            ids[pokemonKey(row)] = row.id;
            return ids;
        }, {});

        events.each((event) => {
            var pokemon = event.pokemon.map((mon) => pokemonIds[pokemonKey(mon)] ?: 0).filter((id) => id > 0);

            if(!pokemon.len()) return;

            var custom = queryExecute(
                "
                INSERT INTO custom (name, link, public, begins, ends, commday, trainerid)
                VALUES (:name, :link, :public, :begins, :ends, :commday, :trainerid)
                ON CONFLICT DO NOTHING
                RETURNING id
                ",
                {
                    name  : {value: event.name, cfsqltype: "varchar"},
                    link  : {value: event.link, cfsqltype: "varchar"},
                    public: {value: event.public, cfsqltype: "boolean"},
                    begins: {
                        value    : event.begins,
                        cfsqltype: "timestamp",
                        null     : !len(event.begins)
                    },
                    ends: {
                        value    : event.ends,
                        cfsqltype: "timestamp",
                        null     : !len(event.ends)
                    },
                    commday  : {value: event.commday, cfsqltype: "boolean"},
                    trainerid: {value: 1, cfsqltype: "integer"}
                }
            );

            // Link already seeded
            if(!custom.recordCount) return;

            queryExecute(
                "
                INSERT INTO custompokedex (customid, pokemonid)
                SELECT :customid, pokemon.id
                FROM pokemon
                WHERE pokemon.id IN (:ids)
                ON CONFLICT (customid, pokemonid) DO NOTHING
                ",
                {
                    customid: {value: custom.id, cfsqltype: "integer"},
                    ids     : {
                        value    : pokemon.toList(),
                        cfsqltype: "integer",
                        list     : true
                    }
                }
            );
        });
    }

    /**
     * A pokemon's unq_pokemon_identity columns as one key
     *
     * @pokemon struct with number, name, gender, costume, costumetype
     */
    private string function pokemonKey(required struct pokemon) {
        var costume = isBoolean(pokemon.costume) && pokemon.costume ? 1 : 0;
        return "#pokemon.number#|#pokemon.name#|#pokemon.gender#|#costume#|#pokemon.costumetype#";
    }

}
