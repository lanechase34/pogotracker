<cfoutput>
<div
    class="row gy-3"
    id="profilerow"
    data-myprofile="#encodeForHTML(prc.myProfile)#"
    data-startdate="#encodeForHTML(prc.startDate)#"
    data-enddate="#encodeForHTML(prc.endDate)#"
>
    <div class="d-flex col-lg-4">
        <div class="h-100 w-100 card shadow-sm">
            <div class="card-body text-center p-4">
                <img class="profileAvatar mb-3" id="profileIcon" src="#encodeForHTMLAttribute(prc.trainer.iconpath)#" alt="#encodeForHTMLAttribute(prc.trainer.iconalttext)#">
                <h5 class="fw-bold mb-1" id="mainProfileUsername" data-trainerid="#prc.trainer.id#">#encodeForHTML(prc.trainer.username)#</h5>
                <span class="badge bg-dark mb-3">Level #prc.statStruct.level#</span>
                <cfif prc.statStruct.level != "--" AND prc.statStruct.level LT 80>
                    <div class="px-2">
                        <div class="d-flex justify-content-between small text-muted mb-1">
                            <span>#numberFormat(prc.statStruct.currxp, ",")#</span>
                            <span>#numberFormat(prc.statStruct.nextlevelxp, ",")# XP</span>
                        </div>
                        <div class="progress" role="progressbar" aria-label="XP Progress" aria-valuenow="#prc.statStruct.progress#" aria-valuemin="0" aria-valuemax="100">
                            <div class="progress-bar" style="width: #prc.statStruct.progress#%"></div>
                        </div>
                    </div>
                </cfif>
            </div>
        </div>
    </div>
    <div class="d-flex col-lg-8">
        <div class="h-100 w-100 card shadow-sm">
            <div class="card-body p-3">
                <div class="home-section-label">
                    <i class="bi bi-person fs-5"></i>Trainer Info
                </div>
                <div class="row g-0 py-2 border-bottom align-items-center">
                    <div class="col-sm-3 text-muted small fw-semibold">Username</div>
                    <div class="col-sm-9" id="profileUsername">#encodeForHTML(prc.trainer.username)#</div>
                </div>
                <cfif prc.myProfile>
                    <div class="row g-0 py-2 border-bottom align-items-center">
                        <div class="col-sm-3 text-muted small fw-semibold">Email</div>
                        <div class="col-sm-9" id="profileEmail">#prc.trainer.email#</div>
                    </div>
                </cfif>
                <div class="row g-0 py-2 border-bottom align-items-center">
                    <div class="col-sm-3 text-muted small fw-semibold">Friend Code</div>
                    <div class="col-sm-9">#prc.trainer.formattedfriendcode#</div>
                </div>
                <div class="row g-0 py-2 align-items-center<cfif prc.myProfile> border-bottom</cfif>">
                    <div class="col-sm-3 text-muted small fw-semibold">Total XP</div>
                    <div class="col-sm-9">#prc.statStruct.totalxp#</div>
                </div>
                <cfif prc.myProfile>
                    <div class="row g-0 pt-3">
                        <div class="col-auto ms-auto d-flex gap-2">
                            <!--- Once today is tracked, the button edits today's stat --->
                            <cfif dateDiff("d", prc.statStruct.dateTracked, now()) LT 1>
                                <button id="trackStats" role="button" class="btn btn-dark btn-sm">
                                    <i class="bi bi-pencil-square me-1"></i>Edit Stats
                                </button>
                            <cfelse>
                                <button id="trackStats" role="button" class="btn btn-dark btn-sm">
                                    <i class="bi bi-graph-up me-1"></i>Track Stats
                                </button>
                            </cfif>
                            <button id="editProfile" role="button" class="btn btn-dark btn-sm">
                                <i class="bi bi-pencil me-1"></i>Edit
                            </button>
                        </div>
                    </div>
                </cfif>
            </div>
        </div>
    </div>
</div>
<div class="row gy-3 mt-0 profileCards">
    <cfif prc.myProfile>
        <div class="col-12 col-xl-6 profileCard" id="friendRequestsDiv"></div>
        <div class="col-12 col-xl-6 profileCard" id="friendsListDiv"></div>
    </cfif>
    <div class="col-12 col-xl-6 profileCard" id="summaryStatsDiv"></div>
    <div class="col-12 col-xl-6 profileCard" id="pokedexStatsDiv"></div>
    <div class="col-12 col-xl-6 profileCard" id="medalSummaryDiv"></div>
    <div class="col-12 col-xl-6 profileCard" id="topDeltasDiv"></div>
</div>
</cfoutput>
