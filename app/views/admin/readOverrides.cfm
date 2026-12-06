<cfset readOnly = prc.readOnly ?: false>
<cfoutput>
<div class="container-fluid">
    <div class="row justify-content-center">
        <div class="col-12 col-xl-10">
            <div class="d-flex align-items-center justify-content-between mb-3">
                <h4 class="m-0">
                    <i class="bi #readOnly ? "bi-braces" : "bi-pencil-square"# me-1"></i>
                    #encodeForHTML(prc.description)#
                </h4>
                <div class="d-flex gap-2">
                    <button id="formatBtn" class="btn btn-sm btn-secondary">
                        <i class="bi bi-braces me-1"></i>Format JSON
                    </button>
                    <cfif !readOnly>
                        <button id="saveBtn" class="btn btn-sm btn-dark">
                            <i class="bi bi-floppy me-1"></i>Save
                        </button>
                    </cfif>
                </div>
            </div>

            <div class="card shadow-sm">
                <div class="card-body p-2">
                    <cfif readOnly>
                        <textarea
                            id="jsonEditor"
                            class="form-control font-monospace"
                            style="min-height: 80vh; resize: vertical; font-size: .8rem;"
                            spellcheck="false"
                            readonly
                        >#encodeForHTML(prc.overridesJSON)#</textarea>
                    <cfelse>
                        <form id="overridesForm" method="post" action="#event.buildLink(prc.submitAction)#" autocomplete="off">
                            <input type="hidden" name="csrf" value="#csrfToken()#">
                            <textarea
                                id="jsonEditor"
                                name="json"
                                class="form-control font-monospace"
                                style="min-height: 80vh; resize: vertical; font-size: .8rem;"
                                spellcheck="false"
                            >#encodeForHTML(prc.overridesJSON)#</textarea>
                        </form>
                    </cfif>
                </div>
            </div>
        </div>
    </div>
</div>
</cfoutput>
