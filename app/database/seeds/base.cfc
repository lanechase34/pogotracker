component {

    // Stub
    function run() {
        application.delete("pokemonData");
    }

    /**
     * Get the pokemon data json struct with the pokedex overrides merged in
     * Store in application scope to be shared throughout seeder
     */
    public struct function getPokemonData() {
        if(!application.keyExists("pokemonData")) {
            var pokedex = deserializeJSON(fileRead("resources/pokedex.json", "UTF-8"));
            applyPokedexOverrides(pokedex, getPokedexOverrides());
            application.pokemonData = pokedex;
        }
        return application.pokemonData;
    }

    /**
     * Merge the pokedex overrides into the pokedex, mirroring adminService.buildPokemonData
     * Delete removes a pokemon, a partial override merges keys, an override with a number adds a new pokemon
     *
     * @pokedex   pokedex struct keyed by override key, modified in place
     * @overrides envpokedexoverrides struct
     */
    private void function applyPokedexOverrides(required struct pokedex, required struct overrides) {
        arguments.overrides.each((name, custom) => {
            if(custom.keyExists("delete") && custom["delete"] == true) {
                pokedex.delete(name);
                return;
            }

            // Partial overrides can't create a pokemon that isn't in the pokedex
            if(!pokedex.keyExists(name)) {
                if(!custom.keyExists("number")) return;
                pokedex[name] = {moves: [], evolutions: []};
            }

            var target = pokedex[name];
            custom.each((key, value) => {
                if(key == "moves") {
                    // Only add new moves, overrides store them as raw nameids with $/* markers
                    var existing = target.moves.map((move) => move.nameid);
                    value.each((move) => {
                        var curr = normalizeMove(move);
                        if(!existing.contains(curr.nameid)) {
                            target.moves.append(curr);
                            existing.append(curr.nameid);
                        }
                    });
                }
                else {
                    target[key] = value;
                }
            });

            if(!target.keyExists("ses")) {
                target.ses = target.number & (len(target.formtype ?: "") ? "-#target.formtype#" : "");
            }
        });
    }

    /**
     * Convert a raw override move (FRUSTRATION$, HYDRO_CANNON*) into the pokedex.json move struct
     *
     * @move raw move string or an already normalized struct
     */
    private struct function normalizeMove(required any move) {
        if(isStruct(arguments.move)) return arguments.move;

        var curr = {
            nameid: arguments.move,
            shadow: false,
            legacy: false
        };
        if(right(arguments.move, 1) == "*") {
            curr.nameid = left(arguments.move, len(arguments.move) - 1);
            curr.legacy = true;
        }
        else if(right(arguments.move, 1) == "$") {
            curr.nameid = left(arguments.move, len(arguments.move) - 1);
            curr.shadow = true;
        }
        return curr;
    }

    /**
     * Get the costume data json struct
     */
    public struct function getCostumeData() {
        return deserializeJSON(fileRead("../../includes/assets/costumes.json", "UTF-8"));
    }

    /**
     * Get the pokedex overrides packet
     */
    public struct function getPokedexOverrides() {
        return deserializeJSON(fileRead("resources/pokedexoverrides.json", "UTF-8"));
    }

    /**
     * Get the name overrides packet
     */
    public struct function getNameOverrides() {
        return deserializeJSON(fileRead("resources/nameoverrides.json", "UTF-8"));
    }

    /**
     * Get the event overrides packet
     */
    public struct function getEventOverrides() {
        return deserializeJSON(fileRead("resources/eventoverrides.json", "UTF-8"));
    }

    /**
     * Get the event pokedexes
     */
    public array function getEvents() {
        var raw = trim(fileRead("resources/events.json", "UTF-8"));
        return raw.len() ? deserializeJSON(raw).events : [];
    }

}
