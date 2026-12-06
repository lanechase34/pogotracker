<cfoutput>
<cfset totalPokemon = prc.pokedexIndex.reduce((sum, group) => sum + group.pokemon.len(), 0)>
<cfset totalShiny = prc.pokedexIndex.reduce((sum, group) => sum + group.pokemon.filter((mon) => mon.shiny).len(), 0)>

<!--- Banner - matches the home page hero --->
<div class="pokedex-hero">
    <h1 class="pokedex-hero-title mb-0">Pokémon GO Database</h1>
    <p class="pokedex-hero-subtitle">
        Every Pokémon in Pokémon GO, grouped by generation. Pick a Pokémon to see its max CP,
        base stats, fast and charged moves, evolutions, shiny availability, and past events.
    </p>
    <ul class="pokedex-hero-stats list-unstyled mb-0">
        <li><strong>#numberFormat(totalPokemon, ",")#</strong> Pokémon</li>
        <li><strong>#prc.pokedexIndex.len()#</strong> Generations</li>
        <li><strong>#numberFormat(totalShiny, ",")#</strong> Shiny</li>
        <cfif prc.costumeIndex.len()>
            <li><strong>#numberFormat(prc.costumeIndex.len(), ",")#</strong> Costumes</li>
        </cfif>
    </ul>
</div>

<!--- Sticky toolbar: generation jump links (scrollspy highlighted), shiny toggle, client side filter --->
<div class="pokedex-toolbar mb-3" id="pokedexToolbar">
    <nav class="pokedex-jump-wrapper" aria-label="Jump to generation">
        <ul class="pokedex-jump list-unstyled mb-0" id="pokedexJump">
            <cfloop array="#prc.pokedexIndex#" item="group">
                <li>
                    <a
                        class="btn btn-sm btn-outline-dark"
                        href="##gen-#encodeForHTMLAttribute(group.generation)#"
                        title="Generation #encodeForHTMLAttribute(group.generation)#"
                    >
                        #encodeForHTML(group.region)#
                    </a>
                </li>
            </cfloop>
            <cfif prc.costumeIndex.len()>
                <li>
                    <a class="btn btn-sm btn-outline-dark" href="##costumes" title="Costume Pokémon">
                        Costumes
                    </a>
                </li>
            </cfif>
        </ul>
    </nav>
    <div class="pokedex-tools">
        <button
            type="button"
            class="btn btn-sm btn-outline-dark pokedex-shiny-toggle"
            id="pokedexShiny"
            aria-pressed="false"
            title="Show shiny sprites"
        >
            &##x2728; Shiny
        </button>
        <!--- Advanced filter menu --->
        <div class="pokedex-filter">
            <label for="pokedexFilter" class="visually-hidden">Filter Pokémon by name, number, type, or costume</label>
            <!--- dropdown-center: Bootstrap reads it off the toggle's parent to center the menu under Advanced --->
            <div class="input-group input-group-sm dropdown-center">
                <button
                    type="button"
                    class="btn btn-outline-dark dropdown-toggle pokedex-advanced-toggle"
                    id="pokedexAdvancedToggle"
                    data-bs-toggle="dropdown"
                    data-bs-auto-close="outside"
                    aria-expanded="false"
                    aria-controls="pokedexAdvanced"
                >
                    <i class="bi bi-sliders" aria-hidden="true"></i> Advanced
                    <span class="badge rounded-pill text-bg-dark d-none" id="pokedexAdvancedCount"></span>
                </button>
                <form class="dropdown-menu p-3 pokedex-advanced-menu" id="pokedexAdvanced" autocomplete="off">
                    <div class="row g-2">
                        <div class="col-8">
                            <label for="pokedexAdvName" class="form-label small fw-semibold mb-1">Name</label>
                            <input type="search" id="pokedexAdvName" name="name" class="form-control form-control-sm" spellcheck="false">
                        </div>
                        <div class="col-4">
                            <label for="pokedexAdvNumber" class="form-label small fw-semibold mb-1">##</label>
                            <input type="number" id="pokedexAdvNumber" name="number" class="form-control form-control-sm" min="1" step="1" inputmode="numeric">
                        </div>
                        <!--- Native selects can't show images - each type picker is a nested dropdown writing to a hidden input --->
                        <cfloop array="#[{name: 'type1', label: 'Type 1', none: false}, {name: 'type2', label: 'Type 2', none: true}]#" item="picker">
                            <div class="col-6">
                                <span class="form-label small fw-semibold mb-1 d-block" id="pokedexAdv-#picker.name#-label">#picker.label#</span>
                                <input type="hidden" name="#picker.name#" value="">
                                <div class="dropdown pokedex-type-picker" data-picker="#picker.name#">
                                    <button
                                        type="button"
                                        class="form-select form-select-sm text-start pokedex-type-picker-toggle"
                                        data-bs-toggle="dropdown"
                                        aria-expanded="false"
                                        aria-labelledby="pokedexAdv-#picker.name#-label pokedexAdv-#picker.name#-value"
                                    >
                                        <span class="pokedex-type-picker-value" id="pokedexAdv-#picker.name#-value">Any</span>
                                    </button>
                                    <ul class="dropdown-menu pokedex-type-picker-menu">
                                        <li><button type="button" class="dropdown-item" data-value="">Any</button></li>
                                        <cfif picker.none>
                                            <li><button type="button" class="dropdown-item" data-value="none">None</button></li>
                                        </cfif>
                                        <cfloop array="#prc.filterOptions.types#" item="type">
                                            <li>
                                                <button type="button" class="dropdown-item" data-value="#encodeForHTMLAttribute(type)#">
                                                    <img class="pokedex-type-picker-icon" src="/includes/images/typeicon/#encodeForURL(type)#.webp" width="20" height="20" alt="" loading="lazy" decoding="async">
                                                    #encodeForHTML(uCase(left(type, 1)) & mid(type, 2, type.len()))#
                                                </button>
                                            </li>
                                        </cfloop>
                                    </ul>
                                </div>
                            </div>
                        </cfloop>
                        <div class="col-12">
                            <label for="pokedexAdvRegion" class="form-label small fw-semibold mb-1">Region</label>
                            <select id="pokedexAdvRegion" name="region" class="form-select form-select-sm">
                                <option value="">Any</option>
                                <cfloop array="#prc.filterOptions.regions#" item="region">
                                    <option value="#encodeForHTMLAttribute(lCase(region))#">#encodeForHTML(region)#</option>
                                </cfloop>
                            </select>
                        </div>
                        <!--- Checking one shiny box disables the other --->
                        <fieldset class="col-12">
                            <legend class="form-label small fw-semibold mb-1">Shiny</legend>
                            <div class="form-check form-check-inline mb-0">
                                <input type="checkbox" class="form-check-input" id="pokedexAdvReleasedShiny" name="releasedshiny" value="1" data-exclusive="unreleasedshiny">
                                <label class="form-check-label small" for="pokedexAdvReleasedShiny">Released shinies</label>
                            </div>
                            <div class="form-check form-check-inline mb-0 me-0">
                                <input type="checkbox" class="form-check-input" id="pokedexAdvUnreleasedShiny" name="unreleasedshiny" value="1" data-exclusive="releasedshiny">
                                <label class="form-check-label small" for="pokedexAdvUnreleasedShiny">Unreleased shinies</label>
                            </div>
                        </fieldset>
                        <!--- Any boxes checked show only those variants, none checked shows everything --->
                        <fieldset class="col-12">
                            <legend class="form-label small fw-semibold mb-1">Forms</legend>
                            <div class="form-check form-check-inline mb-0">
                                <input type="checkbox" class="form-check-input" id="pokedexAdvMega" name="mega" value="1">
                                <label class="form-check-label small" for="pokedexAdvMega">Mega</label>
                            </div>
                            <div class="form-check form-check-inline mb-0">
                                <input type="checkbox" class="form-check-input" id="pokedexAdvGiga" name="giga" value="1">
                                <label class="form-check-label small" for="pokedexAdvGiga">Gigantamax</label>
                            </div>
                            <div class="form-check form-check-inline mb-0 me-0">
                                <input type="checkbox" class="form-check-input" id="pokedexAdvForm" name="form" value="1">
                                <label class="form-check-label small" for="pokedexAdvForm">Other forms</label>
                            </div>
                        </fieldset>
                        <div class="col-12 d-flex justify-content-end">
                            <button type="reset" class="btn btn-sm btn-link link-dark px-0">Clear filters</button>
                        </div>
                    </div>
                </form>
                <input
                    type="search"
                    id="pokedexFilter"
                    class="form-control"
                    placeholder="Filter name, ##, type"
                    autocomplete="off"
                    spellcheck="false"
                >
            </div>
        </div>
    </div>
</div>

<p class="text-center text-muted my-5 d-none" id="pokedexNoResults" role="status">
    No Pokémon match that filter.
</p>

<!--- Generations then costumes share one section/tile loop - costumes link to their base pokemon's detail page costume card --->
<cfset sections = prc.pokedexIndex.map((group) => {
    return {
        id       : "gen-#group.generation#",
        title    : "#group.region# Pokémon",
        label    : "Generation #group.generation#",
        hrefHash : "",
        pokemon  : group.pokemon
    };
})>
<cfif prc.costumeIndex.len()>
    <cfset sections.append({
        id       : "costumes",
        title    : "Costume Pokémon",
        label    : "Event costumes",
        hrefHash : "##costumes",
        pokemon  : prc.costumeIndex
    })>
</cfif>

<cfloop index="s" item="section" array="#sections#">
    <section class="pokedex-section<cfif s LT sections.len()> mb-4</cfif>" id="#encodeForHTMLAttribute(section.id)#" aria-labelledby="#encodeForHTMLAttribute(section.id)#-title">
        <div class="card shadow-sm">
            <h2 class="card-header card-header-pokemon" id="#encodeForHTMLAttribute(section.id)#-title">
                #encodeForHTML(section.title)#
                <span class="pokedex-gen-label">#encodeForHTML(section.label)# &middot; <span class="pokedex-gen-count">#section.pokemon.len()#</span></span>
            </h2>
            <div class="card-body">
                <ul class="pokedex-grid list-unstyled mb-0">
                    <cfloop array="#section.pokemon#" item="mon">
                        <cfset costumeType = mon?.costumeType ?: "">
                        <cfset searchText = lCase("#costumeType# #mon.name# #mon.number# #mon.type1# #mon.type2##costumeType.len() ? " costume" : ""##mon.shiny ? " shiny" : ""#")>
                        <li
                            data-search="#encodeForHTMLAttribute(searchText)#"
                            data-name="#encodeForHTMLAttribute(lCase(trim("#mon.name# #costumeType#")))#"
                            data-number="#mon.number#"
                            data-type1="#encodeForHTMLAttribute(lCase(mon.type1))#"
                            data-type2="#encodeForHTMLAttribute(lCase(mon.type2))#"
                            data-region="#encodeForHTMLAttribute(lCase(mon.region))#"
                            data-variant="#mon.variant#"
                            <cfif mon.shiny>data-shiny</cfif>
                        >
                            <a class="pokedex-entry" href="#encodeForHTMLAttribute("/pokemon/#mon.ses##section.hrefHash#")#">
                                <img
                                    class="pokedex-entry-sprite"
                                    src="#encodeForHTMLAttribute(mon.sprite)#"
                                    data-normal-src="#encodeForHTMLAttribute(mon.sprite)#"
                                    <cfif mon.shiny>data-shiny-src="#encodeForHTMLAttribute(mon.shinySprite)#"</cfif>
                                    alt="#encodeForHTMLAttribute(trim("#costumeType# #mon.name#"))#"
                                    width="96"
                                    height="96"
                                    loading="lazy"
                                    decoding="async"
                                >
                                <span class="pokedex-entry-number">###mon.number#</span>
                                <cfif costumeType.len()>
                                    <!--- Same as the costume pokedex: base name secondary, costume type is the primary label --->
                                    <span class="pokedex-entry-base-name">#encodeForHTML(mon.name)#</span>
                                    <span class="pokedex-entry-name text-capitalize">#encodeForHTML(costumeType)#</span>
                                <cfelse>
                                    <span class="pokedex-entry-name">#encodeForHTML(mon.name)#</span>
                                </cfif>
                                <span class="visually-hidden">
                                    #encodeForHTML(mon.type1)#<cfif mon.type2.len()> / #encodeForHTML(mon.type2)#</cfif> type<cfif mon.shiny>, shiny available</cfif>
                                </span>
                            </a>
                        </li>
                    </cfloop>
                </ul>
            </div>
        </div>
    </section>
</cfloop>
</cfoutput>
