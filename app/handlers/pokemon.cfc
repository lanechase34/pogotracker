component extends="base" {

    this.allowedMethods = {
        index            : "GET",
        detail           : "GET",
        updateDetail     : "POST",
        search           : "GET",
        getPreviousEvents: "GET"
    };

    property name="pokemonService" inject="services.pokemon";
    property name="seoService"     inject="services.seo";

    function preHandler(event, rc, prc, action, eventArguments) {
        prc.metaDescription = "View a detailed breakdown of all a Pokemon's Information";
    }

    /**
     * Every pokemon grouped by generation, linking to their detail pages
     * Public and server rendered so search engines can crawl every detail page
     */
    function index(event, rc, prc) {
        prc.title           = "Pokémon GO Database - All Pokémon by Generation | #getSetting("siteName")#";
        prc.metaDescription = "Browse every Pokémon in Pokémon GO by generation and region. See max CP, base stats, moves, evolutions, and shiny availability for each Pokémon.";
        prc.canonicalURL    = "#getSetting("domain")#/pokemon";
        prc.suppressH1      = true; // view provides its own h1
        prc.structuredData  = seoService.getPokedexIndex(
            name        = "Pokémon GO Database",
            description = prc.metaDescription,
            pageURL     = prc.canonicalURL
        );
        prc.indexContentCacheTimeout = pokemonService.getCacheTime() * 15;
    }

    /**
     * Viewlet rendering the body of the Pokedex index, cached in the template cache by views/pokemon/index
     */
    private string function indexContent(event, rc, prc) {
        prc.pokedexIndex  = pokemonService.getIndex();
        prc.costumeIndex  = pokemonService.getCostumeIndex();
        prc.filterOptions = pokemonService.getIndexFilterOptions();
        return view(view = "/views/pokemon/fragment/indexContent", nolayout = true);
    }

    /**
     * Pokemon's detail view
     *
     * @rc.ses SES url that is a unique key for a pokemon
     */
    function detail(event, rc, prc) {
        if(hasValidationErrors(target = rc, constraints = "pokemon.detail")) {
            htmlValidationFailure(event = event, redirectEvent = "home");
            return;
        }

        /**
         * Attempt to load the cached detail info based on ses
         * The page body is a cached viewlet (detailContent) so a warm cache never touches the DB
         */
        prc.detailInfo = pokemonService.getDetailInfo(ses = rc.ses);
        if(prc.detailInfo.isEmpty()) {
            event.setLayout("basic");
            htmlNotFound(event = event);
            return;
        }

        prc.detailContentCache = {
            suffix: pokemonService.getDetailContentCacheSuffix(
                ses     = rc.ses,
                isAdmin = (prc?.oCurrentUser?.hasPermission("admin") ?: false)
            ),
            timeout: pokemonService.getCacheTime() * 15
        };

        prc.metaDescription = prc.detailInfo.metaDescription;
        prc.title           = "#prc.detailInfo.title# | #getSetting("siteName")#";
        prc.suppressH1      = true; // pokemon's name is h1
        // Sprites are 96px - too small for social share cards, so og:image keeps the site default
        prc.structuredData  = seoService.getPokemonDetail(
            name        = prc.detailInfo.fullname,
            description = prc.metaDescription,
            pageURL     = prc.canonicalURL,
            image       = prc.detailInfo.ogImage
        );
    }

    /**
     * Viewlet rendering the body of a pokemon's detail page, cached in the template cache by views/pokemon/detail
     *
     * @ses SES url that is a unique key for a pokemon
     */
    private string function detailContent(event, rc, prc, required string ses) {
        prc.detail = pokemonService.getDetail(ses = arguments.ses);
        return view(view = "/views/pokemon/fragment/detailContent", nolayout = true);
    }

    /**
     * Update a pokemon's detail
     *
     * @rc.pokemonid         pokemon pk
     * @rc.liveSwitch        (optional) on/off switch
     * @rc.shinySwitch       (optional) on/off switch
     * @rc.shadowSwitch      (optional) on/off switch
     * @rc.shinyShadowSwitch (optional) on/off switch
     * @rc.tradableSwitch    (optional) on/off switch
     */
    function updateDetail(event, rc, prc) secured="admin" {
        if(hasValidationErrors(target = rc, constraints = "pokemon.updateDetail")) {
            htmlValidationFailure(event = event, redirectEvent = "home");
            return;
        }

        prc.pokemon = pokemonService.getFromId(pokemonid = parseNumber(rc.pokemonid));

        pokemonService.updateDetail(
            pokemon     = prc.pokemon,
            live        = (rc?.liveSwitch ?: "off") == "on",
            shiny       = (rc?.shinySwitch ?: "off") == "on",
            shadow      = (rc?.shadowSwitch ?: "off") == "on",
            shinyShadow = (rc?.shinyShadowSwitch ?: "off") == "on",
            tradable    = (rc?.tradableSwitch ?: "off") == "on"
        );

        relocate(uri = "/pokemon/#prc.pokemon.ses#");
    }

    /**
     * Load more previous events for a pokemon's detail page
     *
     * @rc.ses    pokemon SES key
     * @rc.offset number of events already shown
     */
    function getPreviousEvents(event, rc, prc) {
        if(hasValidationErrors(target = rc, constraints = "pokemon.getPreviousEvents")) {
            htmlValidationFailure(event = event);
            return;
        }

        prc.pokemon = pokemonService.getFromSes(ses = rc.ses);
        if(isNull(prc.pokemon)) {
            htmlValidationFailure(event = event);
            return;
        }

        prc.events = pokemonService.getPreviousEvents(
            pokemon = prc.pokemon,
            limit   = 5,
            offset  = rc.offset
        );

        event.setView(
            view     = "/views/pokemon/fragment/eventRows",
            nolayout = true,
            args     = {
                events: prc.events,
                ses   : rc.ses,
                offset: rc.offset + 5,
                limit : 5
            }
        );
    }

    /**
     * Paginated search of pokemon filtered against the cached search array
     *
     * @rc.search (optional) search term
     * @rc.page   numeric page number
     */
    function search(event, rc, prc) {
        if(hasValidationErrors(target = rc, constraints = "pokemon.search")) {
            jsonValidationFailure(event = event, message = "Invalid Pokemon Search");
            return;
        }

        prc.responseObj.data = pokemonService.searchPokemon(search = rc?.search ?: "", page = rc.page);

        jsonOk(event = event, data = prc.responseObj.data);
    }

}
