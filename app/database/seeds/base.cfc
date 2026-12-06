component {

    // Stub
    function run() {
        application.delete("pokemonData");
    }

    /**
     * Get the pokemon data json struct
     * Store in application scope to be shared throughout seeder
     */
    public struct function getPokemonData() {
        if(!application.keyExists("pokemonData")) {
            application.pokemonData = deserializeJSON(fileRead("resources/pokedex.json", "UTF-8"));
        }
        return application.pokemonData;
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
