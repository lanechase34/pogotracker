<!--- CDN libraries this page needs - read by layouts/header for preconnects and below for the tags --->
<cfset prc.vendorLibs = getInstance("services.assets").getVendorLibs(prc.currEvent)/>
<cfoutput>
<!DOCTYPE html>
<html lang="en">
<head>
    #view(view='/layouts/header', args={moduleEntry: 'global'})#

    <cfif prc.vendorLibs.multiselect>
        <link rel="stylesheet" type="text/css" href="#getSetting('cssPath')#/multiselect#getSetting('minifiedCSS')#.css#getSetting('cacheBuster')#" media="print" onload="this.media='all'"/>
    </cfif>
    <cfif prc.vendorLibs.daterangepicker>
        <link rel="stylesheet" type="text/css" href="https://cdn.jsdelivr.net/npm/daterangepicker@3.1.0/daterangepicker.css" integrity="sha384-zLkQsiLfAQqGeIJeKLC+rcCR1YoYaQFLCL7cLDUoKE1ajKJzySpjzWGfYS2vjSG+" crossorigin="anonymous" media="print" onload="this.media='all'"/>
    </cfif>
    <cfif prc.vendorLibs.datatables>
        <link rel="stylesheet" type="text/css" href="https://cdn.datatables.net/v/bs5/dt-2.1.8/b-3.2.0/fh-4.0.1/r-3.0.3/datatables.min.css" integrity="sha384-LEBUQaRxOXSHy5b75ws2/XGuukLTe8bxOMaFEBZwqxipueCJndxN+ijmD8Zo1T7Z" crossorigin="anonymous" media="print" onload="this.media='all'"/>
    </cfif>
    <cfif prc.vendorLibs.select2>
        <link rel="stylesheet" type="text/css" href="https://cdn.jsdelivr.net/npm/select2@4.1.0-rc.0/dist/css/select2.min.css" integrity="sha384-OXVF05DQEe311p6ohU11NwlnX08FzMCsyoXzGOaL+83dKAb3qS17yZJxESl8YrJQ" crossorigin="anonymous" media="print" onload="this.media='all'"/>
        <link rel="stylesheet" type="text/css" href="https://cdn.jsdelivr.net/npm/select2-bootstrap-5-theme@1.3.0/dist/select2-bootstrap-5-theme.min.css" integrity="sha384-IrMr0LFnIMa9H6HhC5VVqVuWNEIwspnRLKQc0SUyPj4Cy4s02DiWDZEoJOo5WNK6" crossorigin="anonymous" media="print" onload="this.media='all'"/>
    </cfif>

    <!--- Handler styles --->
    <cfif getInstance("services.assets").hasHandlerCSS(prc.currHandler)>
        <link rel="stylesheet" type="text/css" href="#getSetting('cssPath')#/#prc.currHandler##getSetting('minifiedCSS')#.css#getSetting('cacheBuster')#"/>
    </cfif>

    <script>let globalModals = {'init': true};</script>
</head>
<body>
<div id="mainbody" class="d-flex flex-column min-vh-100">
    <!--- Navbar and header --->
    <nav class="bg-dark sticky-top container-fluid d-block" aria-label="Main">
        <div class="mx-lg-3 py-2 py-md-1">
            <div class="row">
                <!--- offcanvas hamburger --->
                <div class="col-2 col-xl-4 d-flex align-items-center">
                    <button 
                        class="my-auto d-flex align-items-center hamburgerButton iconHover" 
                        type="button" 
                        data-bs-toggle="offcanvas" 
                        data-bs-target="##sideNavbar" 
                        aria-controls="sideNavbar" 
                        aria-label="Toggle navigation"
                    >
                        <i class="bi bi-list hamburgerIcon"></i>
                    </button>
                    <h2 class="hfs-5 text-light m-0 p-0" id="navHeader">
                        #prc?.header ?: ''#
                    </h2>
                </div>

                <!--- custom header buttons section --->
                <div class="col-10 col-xl-8 d-flex align-items-center justify-content-end">
                    <cfif "pokedex.mycustompokedex,pokedex.mypokedex,pokedex.myshadowpokedex,pokedex.mycostumepokedex".contains(prc.currEvent)>
                        <div id="monsRegistered" class="ms-auto basic me-3 my-auto hfs-6">-- Registered</div>

                        <!--- btn dropdown for small screens --->
                        <div class="d-block d-md-none btn-group" role="group">
                            <button type="button" class="btn btn-primary dropdown-toggle" data-bs-toggle="dropdown" aria-expanded="false">
                                Actions
                            </button>
                            <ul class="dropdown-menu dropdown-menu-dark dropdown-menu-start">
                                <li>
                                    <button class="copySearchString dropdown-item label-swap">
                                        <span class="label-swap-item active" data-label="default"><i class="bi bi-copy me-2"></i>String</span>
                                        <span class="label-swap-item" data-label="copied"><i class="bi bi-check2 me-1"></i>Copied</span>
                                    </button>
                                </li>
                                <li><hr class="dropdown-divider"></li>
                                <li>
                                    <button class="copyMissingSearchString dropdown-item label-swap">
                                        <span class="label-swap-item active" data-label="default"><i class="bi bi-copy me-2"></i>Missing</span>
                                        <span class="label-swap-item" data-label="copied"><i class="bi bi-check2 me-1"></i>Copied</span>
                                    </button>
                                </li>
                                <li><hr class="dropdown-divider"></li>
                                <cfif prc.currEvent EQ "pokedex.mycustompokedex" AND len(prc.custom.link ?: "")>
                                    <li>
                                        <a href="#prc.custom.link#" target="_blank" class="dropdown-item" role="button">
                                            <i class="bi bi-link-45deg me-2"></i>Leekduck
                                        </a>
                                    </li>
                                    <li><hr class="dropdown-divider"></li>
                                </cfif>
                                <cfif prc.currEvent EQ "pokedex.mypokedex">
                                    <li>
                                        <button class="registerAll dropdown-item">
                                            <i class="bi bi-list-check me-2"></i>Register All
                                        </button>
                                    </li>
                                    <li><hr class="dropdown-divider"></li>
                                </cfif>
                                <li>
                                    <button class="pokedexLock dropdown-item label-swap">
                                        <span class="label-swap-item active" data-label="unlocked"><i class="bi bi-unlock me-1"></i>Unlocked</span>
                                        <span class="label-swap-item" data-label="locked"><i class="bi bi-lock me-1"></i>Locked</span>
                                    </button>
                                </li>
                                <li><hr class="dropdown-divider"></li>
                                <li>
                                    <button class="shinyToggle dropdown-item">
                                        <i class="bi bi-stars me-2"></i>Shiny
                                    </button>
                                </li>
                            </ul>
                        </div>

                        <!--- btn group for large screens --->
                        <div id="pokedexBtnGroup" class="d-none d-md-flex btn-group" role="group">
                            <button class="copySearchString btn btn-adjust btn-primary label-swap" type="button">
                                <span class="label-swap-item active" data-label="default"><i class="bi bi-copy me-2"></i>String</span>
                                <span class="label-swap-item" data-label="copied"><i class="bi bi-check2 me-1"></i>Copied</span>
                            </button>
                            <button class="copyMissingSearchString btn btn-adjust btn-primary label-swap" type="button">
                                <span class="label-swap-item active" data-label="default"><i class="bi bi-copy me-2"></i>Missing</span>
                                <span class="label-swap-item" data-label="copied"><i class="bi bi-check2 me-1"></i>Copied</span>
                            </button>
                            <cfif prc.currEvent EQ "pokedex.mypokedex">
                                <button class="registerAll btn btn-adjust btn-primary" type="button">
                                    <i class="bi bi-list-check me-2"></i>Register All
                                </button>
                            </cfif>
                            <cfif prc.currEvent EQ "pokedex.mycustompokedex" AND len(prc.custom.link ?: "")>
                                <a href="#prc.custom.link#" target="_blank" class="btn btn-adjust btn-primary" role="button">
                                    <i class="bi bi-link-45deg me-2"></i>Leekduck
                                </a>
                            </cfif>
                            <button class="pokedexLock btn btn-adjust btn-secondary label-swap" type="button">
                                <span class="label-swap-item active" data-label="unlocked"><i class="bi bi-unlock me-1"></i>Unlocked</span>
                                <span class="label-swap-item" data-label="locked"><i class="bi bi-lock me-1"></i>Locked</span>
                            </button>
                            <button class="shinyToggle btn btn-adjust <cfif rc.keyExists('shiny') AND rc.shiny>btn-success<cfelse>btn-danger</cfif>" type="button">
                                <i class="bi bi-stars me-2"></i>Shiny
                            </button>
                        </div>
                    <cfelseif prc.currEvent EQ "pokedex.custompokedexlist">
                        <div class="col-11 col-xl-8">
                            <div class="input-group flex-wrap">
                                <select id="customSearch" class="form-select optionalSelect flex-grow-1 flex-sm-grow-0" name="customid"></select>
                                <button id="addCustomPokedex" class="btn btn-primary input-group-btn flex-grow-1 flex-sm-grow-0" data-count="#prc.count#" role="button" type="button">
                                    <i class="bi bi-plus-square me-1"></i>Add
                                </button>
                            </div>
                        </div>
                    <cfelseif "blog.writeform,blog.editform".contains(prc.currEvent)>
                        <button id="submitBlog" role="button" class="ms-auto btn btn-primary">
                            <i class="bi bi-pencil-fill me-2"></i>Write
                        </button>
                    <cfelseif prc.currEvent EQ "stats.overview" AND (prc.myProfile ?: false)>
                        <!--- Tracking is only for your own stats - not on a friend's overview --->
                        <!--- Once today is tracked, the button edits today's stat --->
                        <cfif dateDiff("d", prc.trainerStatStruct.dateTracked, now()) LT 1>
                            <button id="trackStats" role="button" class="btn btn-primary">
                                <i class="bi bi-pencil-square me-2"></i>Edit Stats
                            </button>
                        <cfelse>
                            <button id="trackStats" role="button" class="btn btn-primary">
                                <i class="bi bi-graph-up me-2"></i>Track Stats
                            </button>
                        </cfif>
                    <cfelseif prc.currEvent EQ "blog.read" AND (prc?.oCurrentUser?.hasPermission("admin") ?: false)>
                        <a href="/editblog/#encodeForHTML(prc.blog.id)#" id="editBlog" role="button" class="btn btn-primary">
                            <i class="bi bi-pencil-fill me-2"></i>Edit
                        </a>
                    <cfelseif listFindNoCase("home.home,pokemon.index,pokemon.detail", prc.currEvent)>
                        <div class="col-11 col-xl-8">
                            <select id="pokemonSearch" class="form-control" name="pokemonid" autocomplete="off">
                                <option></option>
                            </select>
                        </div>
                    <cfelseif prc.currEvent EQ "admin.listpokemon">
                        <div class="btn-group" role="group" aria-label="Pokemon view toggle">
                            <button id="pokemonViewBtn" class="btn btn-primary active" type="button">Pokemon</button>
                            <button id="costumeViewBtn" class="btn btn-primary" type="button">Costume</button>
                        </div>
                    <cfelseif prc.currEvent EQ "admin.logviewer">
                        <a id="downloadAllLogs" href="/admin/downloadLogs" class="btn btn-primary" role="button" title="Download every log as a zip">
                            <i class="bi bi-file-earmark-zip me-2"></i>Download All
                        </a>
                    <cfelseif prc.currEvent EQ "admin.serverinfo">
                        <button id="showServerInfo" class="btn btn-secondary" role="button" data-bs-toggle="modal" data-bs-target="##serverInfoModal">
                            More Info
                        </button>
                    <cfelse>
                        <button id="placeHolder" role="button" class="btn btn-primary invisible" disabled>
                            place
                        </button>
                    </cfif>
                </div>
            </div>
        </div>
    </nav>

    <!--- Offcanvas side bar --->
    <nav class="navbar navbar-dark offcanvas-nav-wrapper" aria-label="Sidebar">
    <div 
        class="offcanvas offcanvas-start text-bg-dark " 
        data-bs-scroll="false" 
        tabindex="-1" 
        id="sideNavbar"
        aria-labelledby="sideNavbarLabel"
    >
        <div class="offcanvas-header pe-0 pt-sm-3 pt-md-2 pb-2 d-flex align-items-center">
            <img src="/includes/images/favicon.svg?v=#getSetting('favIcoVersion')#" alt="POGO Tracker Logo" class="logo me-1">
            <span class="fs-4 m-0" id="sideNavbarLabel">POGO Tracker</span>
            <button type="button" id="closeSideNavbar" class="btn-close btn-close-white ms-auto me-3" data-bs-dismiss="offcanvas" aria-label="Close"></button>
        </div>
        <div class="offcanvas-body d-flex pt-0">
            <ul class="navbar-nav flex-grow-1">
                <li class="nav-item d-flex">
                    <a class="nav-link fs-6 w-100 iconHover text-start d-flex align-items-center <cfif prc.currHandler EQ "home">active</cfif>" href="/">
                        <i class="bi bi-house-fill me-2 navIcon"></i>Home
                    </a>
                </li>
                <li class="nav-item d-flex">
                    <a class="nav-link fs-6 w-100 iconHover text-start d-flex align-items-center <cfif prc.currEvent EQ "pokemon.index">active</cfif>" href="/pokemon">
                        <i class="bi bi-grid-3x3-gap-fill me-2 navIcon"></i>Database
                    </a>
                </li>
                <li class="nav-item d-flex">
                    <a class="nav-link fs-6 w-100 iconHover text-start d-flex align-items-center <cfif prc.currEvent EQ "pokedex.mypokedex">active</cfif>" href="/mypokedex" <cfif !prc.keyExists("oCurrentUser")>rel="nofollow"</cfif>>
                        <i class="bi bi-ui-checks-grid me-2 navIcon"></i>Pokedex
                    </a>
                </li>
                <li class="nav-item d-flex">
                    <a class="nav-link fs-6 w-100 iconHover text-start d-flex align-items-center <cfif prc.currEvent EQ "pokedex.mycostumepokedex">active</cfif>" href="/mycostumepokedex" <cfif !prc.keyExists("oCurrentUser")>rel="nofollow"</cfif>>
                        <i class="bi bi-star me-2 navIcon"></i>Costume Pokedex
                    </a>
                </li>
                <li class="nav-item d-flex">
                    <a class="nav-link fs-6 w-100 iconHover text-start d-flex align-items-center <cfif prc.currEvent EQ "pokedex.myshadowpokedex">active</cfif>" href="/myshadowpokedex" <cfif !prc.keyExists("oCurrentUser")>rel="nofollow"</cfif>>
                        <i class="bi bi-fire me-2 navIcon"></i>Shadow Pokedex
                    </a>
                </li>
                <li class="nav-item d-flex">
                    <a class="nav-link fs-6 w-100 iconHover text-start d-flex align-items-center <cfif prc.currEvent EQ "pokedex.custompokedexlist" OR prc.currEvent EQ "pokedex.mycustompokedex">active</cfif>" href="/custompokedexlist" <cfif !prc.keyExists("oCurrentUser")>rel="nofollow"</cfif>>
                        <i class="bi bi-pencil-fill me-2 navIcon"></i>Custom Pokedex
                    </a>
                </li>
                <li class="nav-item d-flex">
                    <a class="nav-link fs-6 w-100 iconHover text-start d-flex align-items-center <cfif prc.currHandler EQ "trade">active</cfif>" href="/buildtradeplan" <cfif !prc.keyExists("oCurrentUser")>rel="nofollow"</cfif>>
                        <i class="bi bi-arrow-left-right me-2 navIcon"></i>Trade Plan
                    </a>
                </li>
                <li class="nav-item d-flex">
                    <a class="nav-link fs-6 w-100 iconHover text-start d-flex align-items-center <cfif prc.currHandler EQ "stats">active</cfif>" href="/overview" <cfif !prc.keyExists("oCurrentUser")>rel="nofollow"</cfif>>
                        <i class="bi bi-graph-up me-2 navIcon"></i>Stats
                    </a>
                </li>
                <cfif (prc?.oCurrentUser?.hasPermission("admin") ?: false)>
                    <li class="nav-item d-flex">
                        <a class="nav-link fs-6 w-100 iconHover text-start d-flex align-items-center <cfif prc.currHandler EQ "admin">active</cfif>" href="/admin">
                            <i class="bi bi-tools me-2 navIcon"></i>Admin
                        </a>
                    </li>
                </cfif>
                <cfif (prc?.oCurrentUser?.hasPermission("developer") ?: false) AND getSetting('environment') NEQ "production">
                    <li class="nav-item d-flex">
                        <a class="nav-link fs-6 w-100 iconHover text-start d-flex align-items-center <cfif prc.currHandler EQ "dev">active</cfif>" href="/dev">
                            <i class="bi bi-code-slash me-2 navIcon"></i>Dev
                        </a>
                    </li>
                </cfif>
                <cfif prc.keyExists("oCurrentUser")>
                    <li class="nav-item mt-auto dropup" data-bs-theme="dark">
                        <div id="profileGroup" class="d-flex align-items-center iconHover" data-bs-toggle="dropdown" aria-expanded="false">
                            <img class="profileIcon me-2" id="sidebarIcon" src="#encodeForHTMLAttribute(prc.oCurrentUser.getIconPath())#" alt="#encodeForHTMLAttribute(prc.oCurrentUser.getIconAltText())#">
                            <span id="sidebarUsername">#encodeForHTML(prc.oCurrentUser.getUsername())#</span>
                            <i class="bi bi-three-dots ms-auto navIcon"></i>
                        </div>
                        <ul class="dropdown-menu dropdown-menu-dark mb-2">
                            <li><a class="dropdown-item" href="/profile"><i class="bi bi-person me-1"></i>Profile</a></li>
                            <li>
                                <form action="/logout" method="post" class="m-0">
                                    <input type="hidden" name="csrf" value="#csrfToken()#">
                                    <button type="submit" class="dropdown-item" id="logoutBtn"><i class="bi bi-door-open me-1"></i>Log Out</button>
                                </form>
                            </li>
                        </ul>
                    </li>
                <cfelse>
                    <li class="nav-item mt-auto w-100">
                        <a id="loginBtn" class="btn btn-dark border border-light-subtle w-100 fs-6 d-flex justify-content-left align-items-center" href="/login">
                            <i class="bi bi-person me-2 navIcon"></i>Log In
                        </a>
                    </li>
                </cfif>
            </ul>
        </div>
    </div>
    </nav> 

    <!--- Main content --->
    <main class="container-fluid flex-grow-1 d-flex flex-column">
        <div class="row flex-grow-1">
            <div id="mainSection" class="col-12 d-flex flex-column">
                <!--- The layout owns the space above and below the page, so page views start and end flush --->
                <div class="mx-sm-1 mx-lg-3 pt-3 pb-3 flex-grow-1 d-flex flex-column">
                    <cfif prc.keyExists('header') AND prc.header.len()>
                        <h1 class="text-center hfs-5 m-0 p-0 fw-bold" id="bodyHeader">
                            #prc?.header ?: ''#
                        </h1>
                        <hr class="smallDisplayOnly">
                    <cfelseif !prc.keyExists('suppressH1')>
                        <h1 class="visually-hidden">#prc.title.len() ? prc.title : getSetting('title')#</h1>
                    </cfif>
                    #view("/views/fragment/alert")#
                    #view()#
                </div>
            </div>
        </div>
    </main>
    
    <cfif prc.currHandler NEQ 'admin' AND prc.currHandler NEQ 'dev'>
        #view(view='/layouts/footer')#
    </cfif>

    #view(view="/views/modal/loading")#

    <div id="confirmModalDiv"></div>

    <!--- Dont manipulate the entire dom body! this overrides everything in js --->
    <div id="loadedModal"></div>
    
    <!--- toasts live here --->
    <div id="toastsDiv"></div>
</div>
#view(view="/views/fragment/data")#

<!--- JS Lib - only the libraries this page uses, in dependency order --->
<script type="text/javascript" defer src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.8/dist/js/bootstrap.bundle.min.js" integrity="sha384-FKyoEForCGlyvwx9Hj09JcYn3nv7wiPVlz7YYwJrWVcXK/BmnVDxM+D2scQbITxI" crossorigin="anonymous"></script>
<cfif prc.vendorLibs.chart>
<script type="text/javascript" defer src="https://cdn.jsdelivr.net/npm/chart.js@4.4.4/dist/chart.umd.js" integrity="sha384-G436+Z2nlA8+PNoeRvWdxKbvOf8E/y+lYxqht2iBwNHTQDV5CJr3+AGVj8fGZi5t" crossorigin="anonymous"></script>
</cfif>
<cfif prc.vendorLibs.masonry>
<script type="text/javascript" defer src="https://cdnjs.cloudflare.com/ajax/libs/masonry/4.2.2/masonry.pkgd.min.js" integrity="sha512-JRlcvSZAXT8+5SQQAvklXGJuxXTouyq8oIMaYERZQasB8SBDHZaUbeASsJWpk0UUrf89DP3/aefPPrlMR1h1yQ==" crossorigin="anonymous" referrerpolicy="no-referrer"></script>
</cfif>
<cfif prc.vendorLibs.jquery>
<script type="text/javascript" defer src="https://cdnjs.cloudflare.com/ajax/libs/jquery/3.7.1/jquery.min.js" integrity="sha512-v2CJ7UaYy4JwqLDIrZUI/4hqeoQieOmAZNXBeQyjo21dadnwR+8ZaIJVT8EE2iyI61OV8e6M8PP2/4hpQINQ/g==" crossorigin="anonymous" referrerpolicy="no-referrer"></script>
</cfif>
<cfif prc.vendorLibs.moment>
<script type="text/javascript" defer src="https://cdnjs.cloudflare.com/ajax/libs/moment.js/2.30.1/moment.min.js" integrity="sha512-QoJS4DOhdmG8kbbHkxmB/rtPdN62cGWXAdAFWWJPvUFF1/zxcPSdAnn4HhYZSIlVoLVEJ0LesfNlusgm2bPfnA==" crossorigin="anonymous" referrerpolicy="no-referrer"></script>
</cfif>
<cfif prc.vendorLibs.daterangepicker>
<script type="text/javascript" defer src="https://cdn.jsdelivr.net/npm/daterangepicker@3.1.0/daterangepicker.js" integrity="sha384-mnAM7GRdEYmwFIfdpoD/nOPQFbdJrbTrXa7om4CrSzKCQfysFJ0jbwgw+55cdvi7" crossorigin="anonymous"></script>
</cfif>
<cfif prc.vendorLibs.datatables>
<script type="text/javascript" defer src="https://cdn.datatables.net/v/bs5/dt-2.1.8/b-3.2.0/fh-4.0.1/r-3.0.3/datatables.min.js" integrity="sha384-iQSEMJu0K+n5/meciE2xGh/DhMUVUTd47E2TGA+3Sy3BY2dh1FzjxHLpMVeA49s+" crossorigin="anonymous"></script>
</cfif>
<cfif prc.vendorLibs.select2>
<script type="text/javascript" defer src="https://cdn.jsdelivr.net/npm/select2@4.1.0-rc.0/dist/js/select2.min.js" integrity="sha384-d3UHjPdzJkZuk5H3qKYMLRyWLAQBJbby2yr2Q58hXXtAGF8RSNO9jpLDlKKPv5v3" crossorigin="anonymous"></script>
</cfif>

<script type="module" src="#getSetting('jsPath')#/global#getSetting('minifiedJS')#.js#getSetting('cacheBuster')#"></script>

<!--- Chromium prerenders the Pokemon database (large page) once a link to it is hovered/pressed, so the click opens instantly - other browsers ignore this --->
<cfif prc.currEvent NEQ "pokemon.index">
<script type="speculationrules">
{"prerender": [{"where": {"href_matches": "/pokemon"}, "eagerness": "moderate"}]}
</script>
</cfif>
</body>
</html>
</cfoutput>