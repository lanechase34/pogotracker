import { copyString, removeDuplicates, showSwapLabel } from 'copy';
import { delegate } from 'display';
import { escapeHtml } from 'escape';
import { getWrapper, postWrapper, RequestError, requestErrorMessage } from 'fetch';
import { validatedPacket } from 'form';
import { $loading, $loadingModal } from 'loading';
import { getLocalStorage, setLocalStorage } from 'localstorage';
import { appendLoadedModal, confirmModal, openLoadedModal, resetHandler, submitHandler } from 'modals';
import { createMultiSelect } from 'multiselect';
import { createCustomSearch } from 'search';
import { createToast } from 'toast';

const $pokedexTable = document.getElementById('pokedexTable');
const $customPokedexTable = document.getElementById('customPokedexTable');
const $shadowPokedexTable = document.getElementById('shadowPokedexTable');
const $costumePokedexTable = document.getElementById('costumePokedexTable');

const $addCustomPokedexBtn = document.getElementById('addCustomPokedex');
const customtrainerid = $customPokedexTable?.dataset?.trainerid ?? -1;
const customid = $customPokedexTable?.dataset?.customid ?? -1;

const $copySearchStringBtn = /** @type {NodeListOf<HTMLButtonElement>} */ (
    document.querySelectorAll('button.copySearchString')
);
const $copyMissingSearchStringBtn = /** @type {NodeListOf<HTMLButtonElement>} */ (
    document.querySelectorAll('button.copyMissingSearchString')
);
const $shinyToggle = /** @type {NodeListOf<HTMLButtonElement>} */ (document.querySelectorAll('button.shinyToggle'));
const $monsRegistered = document.getElementById('monsRegistered');
const $pokedexLock = /** @type {NodeListOf<HTMLButtonElement>} */ (document.querySelectorAll('button.pokedexLock'));
const $registerAllBtn = /** @type {NodeListOf<HTMLButtonElement>} */ (document.querySelectorAll('button.registerAll'));

const trainerid = $pokedexTable?.dataset?.trainerid ?? -1;

const fetchStruct = {
    count: 0,
    counter: 0,
    loadingList: false,
    /** @type {IntersectionObserver | null} */
    observer: null,
};

/**
 * `registered` / `total` start as numbers but are reassigned from dataset strings.
 *
 * @type {{
 *     shiny: boolean,
 *     mega: boolean,
 *     shadow: boolean,
 *     costume: boolean,
 *     view: string,
 *     registered: number | string,
 *     total: number | string,
 *     lock: string,
 *     mousedown: boolean,
 *     catching: boolean,
 *     active: string,
 *     temp: { region: string, shiny: boolean },
 *     region?: string,
 * }}
 */
const pokedexStruct = {
    shiny: false,
    mega: false,
    shadow: false,
    costume: false,
    view: '',
    registered: 0,
    total: 0,
    lock: getLocalStorage('pokedexLock') ?? 'false',
    mousedown: false,
    catching: false,
    active: '',
    temp: { region: '', shiny: false },
};

function submitCustomPokedexModal(e, type, $form, $btn, $modal) {
    /** @type {Record<string, FormDataEntryValue | FormDataEntryValue[] | boolean> | null} */
    const packet = validatedPacket($form, e);
    if (!packet) return;

    // A multi-value field - fromEntries keeps only its last value
    packet.pokemon = new FormData($form).getAll('pokemon[]');
    delete packet['pokemon[]'];

    if (
        !(/** @type {string} */ (packet.name).length) ||
        !(/** @type {FormDataEntryValue[]} */ (packet.pokemon).length)
    ) {
        return;
    }

    const temp = $btn.innerHTML;
    submitHandler($modal, $btn);

    if ('public' in packet) {
        packet.public = packet.public === 'on' ? true : false;
    } else {
        packet.public = false;
    }

    const $closeBtns = Array.from(
        /** @type {NodeListOf<HTMLElement>} */ (document.querySelectorAll('.closeCustomForm'))
    );
    $closeBtns.forEach((btn) => {
        btn.style.display = 'none';
    });

    return postWrapper({
        url: `/pokedex/${type}CustomPokedex`,
        $loadingBtn: null,
        loading: '',
        packet: JSON.stringify(packet),
        responseType: 'json',
        dataHandler: (result) => {
            if (!result.success) {
                throw new RequestError(result.message);
            }
            if (type === 'delete') {
                window.location.reload();
            } else {
                window.location.href = `/mycustompokedex/${result.data.id}`;
            }
        },
        errorHandler: (error) => {
            // Hand the modal back so the trainer can fix the form, retry or close it
            resetHandler($modal, $btn, temp);
            $closeBtns.forEach((btn) => {
                btn.style.display = '';
            });
            createToast(
                `Couldn't ${type} the custom Pokedex. ${escapeHtml(requestErrorMessage(error))}`,
                'danger',
                'bi-exclamation-triangle'
            );
        },
    });
}

async function getCustomPokedexModal(type, customidLoad) {
    let url = `/pokedex/${type}Custompokedexform`;
    if (customidLoad.length) {
        url += `/customid/${customidLoad}`;
    }

    return await getWrapper({
        url,
        $loadingDiv: null,
        loading: '',
        dataHandler: (data) => {
            const $customPokedexModal = appendLoadedModal(data, 'customPokedexModal');
            globalModals.$customPokedexModal = new bootstrap.Modal($customPokedexModal, {});
            createMultiSelect(document.getElementById('pokemonList'), 'Select Pokemon', 100, true);

            const $customPokedexForm = document.getElementById('customPokedexForm');
            const $submitCustomBtn = document.getElementById('submitCustomForm');
            $submitCustomBtn.addEventListener('click', (e) => {
                submitCustomPokedexModal(e, type, $customPokedexForm, $submitCustomBtn, $customPokedexModal);
            });

            if (type === 'edit') {
                const $deleteCustomBtn = document.getElementById('deleteCustomForm');
                $deleteCustomBtn.addEventListener('click', (e) => {
                    submitCustomPokedexModal(e, 'delete', $customPokedexForm, $deleteCustomBtn, $customPokedexModal);
                });
            }
        },
    });
}

function toggleLock() {
    pokedexStruct.lock = pokedexStruct.lock === 'true' ? 'false' : 'true';
    setLocalStorage('pokedexLock', pokedexStruct.lock);
    document.body.classList.toggle('pokedex-locked', pokedexStruct.lock === 'true');

    Array.from($pokedexLock).forEach((btn) => {
        showSwapLabel(btn, pokedexStruct.lock === 'true' ? 'locked' : 'unlocked');
    });
}

function updateShinyToggleStyle() {
    Array.from($shinyToggle).forEach((btn) => {
        btn.classList.toggle('btn-success', pokedexStruct.shiny);
        btn.classList.toggle('btn-danger', !pokedexStruct.shiny);
    });
}

async function toggleShiny() {
    pokedexStruct.shiny = !pokedexStruct.shiny;
    if ($pokedexTable) {
        await switchPokedex({
            region: pokedexStruct.region,
            $tableDiv: $pokedexTable,
        });
    } else if ($customPokedexTable) {
        await switchCustomPokedex();
    } else if ($shadowPokedexTable) {
        await switchPokedex({
            region: 'shadowRegion',
            $tableDiv: $shadowPokedexTable,
            shadow: true,
        });
    } else if ($costumePokedexTable) {
        await switchPokedex({
            region: 'costumeRegion',
            $tableDiv: $costumePokedexTable,
            costume: true,
        });
    }

    updateShinyToggleStyle();
}

function registerAllConfirm() {
    confirmModal(
        `This will register ALL ${pokedexStruct.shiny ? 'Shiny ' : ''}pokemon currently unregistered for the ${
            pokedexStruct.region
        } region. Proceed?`,
        '<i class="bi bi-arrow-right me-1"></i>Proceed',
        () => {
            registerAll();
        }
    );
}

function createEditEvent(count) {
    const $editCustomPokedexBtn = document.querySelectorAll(`.editCustomPokedex${count}`);
    Array.from($editCustomPokedexBtn).forEach((btn) => {
        btn.addEventListener('click', (evt) => {
            const editid = /** @type {HTMLElement} */ (evt.currentTarget).dataset.customid;

            // Always fetched fresh - an edit modal is removed once it closes
            document.getElementById('customPokedexModal')?.remove();
            openLoadedModal('customPokedexModal', async () => {
                const loaded = await getCustomPokedexModal('edit', editid);
                if (loaded) {
                    document.getElementById('customPokedexModal').addEventListener('hidden.bs.modal', () => {
                        document.getElementById('customPokedexModal').remove();
                    });
                }
                return loaded;
            });
        });
    });
}

async function fetchCustomPokedexList(counter) {
    const $nextGroup = document.getElementById(`nextGroup${counter}`);
    if (!$nextGroup) return;

    return await getWrapper({
        url: `/pokedex/customPokedexList/offset/${counter}`,
        $loadingDiv: $nextGroup,
        loading: $loading,
        dataHandler: (data) => {
            $nextGroup.insertAdjacentHTML('afterend', data);
            $nextGroup.remove();

            createEditEvent(counter);

            fetchStruct.counter += fetchStruct.count;
        },
    });
}

/**
 * Infinite scroll for the custom pokedex list - each page ends with a #nextGroup{offset} placeholder
 * Loads the next page once that placeholder is within 150px of the viewport (right away if the page
 * doesn't fill the window) and stops once a page comes back without one
 */
function observeCustomPokedexList() {
    fetchStruct.observer?.disconnect();

    const observer = new IntersectionObserver(
        async (entries) => {
            if (!entries.some((entry) => entry.isIntersecting) || fetchStruct.loadingList) return;
            observer.disconnect();

            const counter = fetchStruct.counter;
            fetchStruct.loadingList = true;
            await fetchCustomPokedexList(counter);
            fetchStruct.loadingList = false;

            const $nextGroup = document.getElementById(`nextGroup${fetchStruct.counter}`);
            if (!$nextGroup) return;

            if (fetchStruct.counter === counter) {
                // Fetch failed and the same placeholder is still in view - wait for the next scroll instead of retrying in a loop
                window.addEventListener('scroll', () => observer.observe($nextGroup), { once: true, passive: true });
            } else {
                observer.observe($nextGroup);
            }
        },
        { rootMargin: '0px 0px 150px 0px' }
    );
    fetchStruct.observer = observer;

    const $nextGroup = document.getElementById(`nextGroup${fetchStruct.counter}`);
    if ($nextGroup) observer.observe($nextGroup);
}

/**
 * @param {object} [options]
 * @param {boolean} [options.prerendered] - grid was rendered with the page, attach to it instead of fetching
 */
async function switchCustomPokedex({ prerendered = false } = {}) {
    // First load - the server already rendered this grid into the page
    if (prerendered && $customPokedexTable.querySelector('#pokedexGrid')) {
        initPokedexGrid($customPokedexTable);
        return;
    }

    return await getWrapper({
        url: `/pokedex/getCustomPokedex/trainerid/${customtrainerid}/customid/${customid}/shiny/${pokedexStruct.shiny}/hundo/false`,
        $loadingDiv: $customPokedexTable,
        loading: $loading,
        dataHandler: (data) => {
            $customPokedexTable.innerHTML = data;
            initPokedexGrid($customPokedexTable);
        },
    });
}

/**
 * Pending register requests per cell, so requests for one cell are sent in click order
 *
 * @type {WeakMap<HTMLElement, { tail: Promise<unknown>, sequence: number }>}
 */
const registerQueue = new WeakMap();

/**
 * Mark a cell caught/not caught for the given view and update the register tally
 */
function setCellCaught(cell, view, caught) {
    cell.dataset[view] = caught;
    cell.classList.toggle('caught', caught);
    pokedexStruct.registered = Number(pokedexStruct.registered) + (caught ? 1 : -1);
    cell.setAttribute('aria-checked', caught ? 'true' : 'false');
    updateRegistered();
}

/**
 * Calls /register endpoint to mark a pokemon caught/not caught
 *
 * @param {HTMLElement} cell the .pokemonCell being registered
 */
async function register(cell) {
    const dataset = cell.dataset;

    let currView = pokedexStruct.view;
    if (currView === 'costumeshiny') currView = 'shiny';
    if (currView === 'costume') currView = 'caught';

    // Depending on view, this flips that respective flag aka 'catch' / 'uncatch'
    // Only the flipped flag is sent, so a stale grid can't overwrite flags changed elsewhere (another tab/device)
    const caught = dataset[currView] !== 'true';
    const body = { pokemonid: dataset.id, [currView]: caught };

    // Always show positive feedback and process in the background
    // Update the cell's dataset, mark caught/remove caught, and update register tally
    setCellCaught(cell, currView, caught);

    // Requests for the same cell run one after another, so a quick catch/uncatch lands in click order
    const queue = registerQueue.get(cell) ?? { tail: Promise.resolve(), sequence: 0 };
    const sequence = ++queue.sequence;
    registerQueue.set(cell, queue);

    const request = queue.tail.then(() =>
        postWrapper({
            url: '/pokedex/register',
            $loadingBtn: null,
            loading: '',
            packet: JSON.stringify(body),
            responseType: 'json',
            dataHandler: (data) => {
                if (!data.success) {
                    throw new Error(data.message);
                }
            },
            errorHandler: () => {
                // Save failed - undo the optimistic update, unless a newer click on this cell has replaced it
                if (sequence === queue.sequence && cell.dataset[currView] === String(caught)) {
                    setCellCaught(cell, currView, !caught);
                }
                createToast(
                    `Couldn't save ${escapeHtml(dataset.name ?? 'that Pokemon')}. Please try again.`,
                    'danger',
                    'bi-exclamation-triangle'
                );
            },
        })
    );
    queue.tail = request;
    await request;

    return caught;
}

/**
 * Attach the register handlers once to the table container (event delegation).
 * The grid's innerHTML is swapped on region/shiny changes, but the container persists,
 * so this replaces 4 listeners per cell with 4 listeners total.
 *
 * @param {HTMLElement | null} container
 */
function createRegisterEvent(container) {
    if (!container || container.dataset.registerBound === 'true') return;
    container.dataset.registerBound = 'true';

    // Unavailable cells (shiny not released) are display only
    const registerable = '.pokemonCell:not(.unavailable)';

    delegate(container, 'mousedown', registerable, async (evt, cell) => {
        evt.preventDefault();
        if (pokedexStruct.lock === 'false') {
            pokedexStruct.mousedown = true;
            pokedexStruct.catching = await register(cell);
        }
    });

    // mouseover/mouseout bubble - ignore moves between a cell's own children to mimic mouseenter/mouseleave
    delegate(container, 'mouseover', registerable, (evt, cell) => {
        if (cell.contains(/** @type {Node | null} */ (/** @type {MouseEvent} */ (evt).relatedTarget))) return;
        if (
            pokedexStruct.lock === 'false' &&
            pokedexStruct.mousedown &&
            pokedexStruct.catching === !cell.classList.contains('caught')
        ) {
            cell.classList.add('registering');
            register(cell);
        }
    });

    delegate(container, 'mouseout', registerable, (evt, cell) => {
        if (cell.contains(/** @type {Node | null} */ (/** @type {MouseEvent} */ (evt).relatedTarget))) return;
        cell.classList.remove('registering');
    });

    delegate(container, 'keydown', registerable, async (evt, cell) => {
        const { key } = /** @type {KeyboardEvent} */ (evt);
        if ((key === ' ' || key === 'Enter') && pokedexStruct.lock === 'false') {
            evt.preventDefault();
            await register(cell);
        }
    });
}

/**
 * Wire up a freshly rendered pokedex grid: current view, register handlers and the registered tally
 *
 * @param {HTMLElement} $tableDiv container holding #pokedexGrid
 */
function initPokedexGrid($tableDiv) {
    pokedexStruct.view = /** @type {HTMLElement} */ ($tableDiv.querySelector('#pokedexGrid'))?.dataset?.view ?? 'none';
    createRegisterEvent($tableDiv);

    const currRegistered = document.getElementById('registeredCount').dataset;
    pokedexStruct.registered = currRegistered.registered;
    pokedexStruct.total = currRegistered.total;

    updateRegistered();
}

/**
 * Switches the current pokedex view
 *
 * @region region to load
 * @$tableDiv where to put loaded data
 * @shadow optional, if this is shadow view
 * @costume optional, if this is costume view
 *
 * @param {object} [options]
 * @param {string} [options.region] - region to load (required in practice; `region.length` is read unguarded)
 * @param {HTMLElement} [options.$tableDiv] - where to put loaded data
 * @param {boolean} [options.shadow] - if this is shadow view
 * @param {boolean} [options.costume] - if this is costume view
 * @param {boolean} [options.prerendered] - grid was rendered with the page, attach to it instead of fetching
 */
async function switchPokedex({ region, $tableDiv, shadow = false, costume = false, prerendered = false } = {}) {
    // Register all btn disabled for mega, giga
    Array.from($registerAllBtn).forEach((btn) => {
        btn.disabled = region === 'mega' || region === 'giga';
    });

    // Shiny btn disabled for mega, giga
    Array.from($shinyToggle).forEach((btn) => {
        btn.disabled = region === 'mega' || region === 'giga';
    });

    const wasNoShinyRegion = pokedexStruct.temp.region === 'mega' || pokedexStruct.temp.region === 'giga';
    const isNoShinyRegion = region === 'mega' || region === 'giga';

    // Entering mega/giga from a normal region - stash the real shiny state once
    if (isNoShinyRegion && !wasNoShinyRegion) {
        pokedexStruct.temp.shiny = pokedexStruct.shiny;
        pokedexStruct.shiny = false;
    }
    // Leaving mega/giga for a normal region - restore the stashed shiny state
    else if (!isNoShinyRegion && wasNoShinyRegion) {
        pokedexStruct.shiny = pokedexStruct.temp.shiny;
    }

    pokedexStruct.temp.region = region;
    updateShinyToggleStyle();

    // If there are navigation buttons for the region supplied
    const activeNavButton = document.querySelector('.pokedex-link.active');
    if (activeNavButton) activeNavButton.classList.remove('active');
    const navButton = document.querySelector(`.${region}link`);
    if (navButton) navButton.classList.add('active');

    // First load - the server already rendered this grid into the page
    if (prerendered && $tableDiv.querySelector('#pokedexGrid')) {
        initPokedexGrid($tableDiv);
        return;
    }

    // Build the url dynamically based on the params
    let url = `/pokedex/getPokedex`;
    if (region.length) {
        url += `/region/${region}`;
    }
    if (/** @type {string} */ (trainerid).length) {
        url += `/trainerid/${trainerid}`;
    }
    url += `/shiny/${pokedexStruct.shiny}`;
    if (shadow) {
        url += `/shadow/${pokedexStruct.shadow}`;
    }
    if (costume) {
        url += `/costume/${pokedexStruct.costume}`;
    }

    return await getWrapper({
        url,
        $loadingDiv: $tableDiv,
        loading: $loading,
        dataHandler: (data) => {
            $tableDiv.innerHTML = data;
            initPokedexGrid($tableDiv);
        },
    });
}

function updateRegistered() {
    $monsRegistered.innerHTML = `${pokedexStruct.registered} / ${pokedexStruct.total} Registered`;
    // Nothing registerable (e.g. a shiny view of only megas) counts as 0%, not complete
    const percentage =
        Number(pokedexStruct.total) > 0
            ? /** @type {number} */ (pokedexStruct.registered) / /** @type {number} */ (pokedexStruct.total)
            : 0;
    $monsRegistered.classList.remove('basic', 'bronze', 'silver', 'gold', 'diamond');
    if (percentage < 0.25) {
        $monsRegistered.classList.add('basic');
    } else if (percentage < 0.5) {
        $monsRegistered.classList.add('bronze');
    } else if (percentage < 0.75) {
        $monsRegistered.classList.add('silver');
    } else if (percentage < 1) {
        $monsRegistered.classList.add('gold');
    } else {
        $monsRegistered.classList.add('diamond');
    }
}

async function registerAll() {
    // Bootstrap ignores hide() while the show transition runs - a fast failure has to wait for it to finish
    const $loadingModalEl = document.getElementById('loadingModal');
    let loadingShown = false;
    $loadingModalEl.addEventListener('shown.bs.modal', () => (loadingShown = true), { once: true });
    $loadingModal.show();

    return await postWrapper({
        url: `/pokedex/registerAll`,
        $loadingBtn: null,
        loading: '',
        packet: JSON.stringify({
            region: pokedexStruct.region,
            shiny: pokedexStruct.shiny,
        }),
        responseType: 'json',
        dataHandler: (data) => {
            if (!data.success) {
                throw new RequestError(data.message);
            }
            location.href = `/mypokedex/region/${pokedexStruct.region}/shiny/${pokedexStruct.shiny}`;
        },
        errorHandler: (error) => {
            if (loadingShown) {
                $loadingModal.hide();
            } else {
                $loadingModalEl.addEventListener('shown.bs.modal', () => $loadingModal.hide(), { once: true });
            }
            createToast(
                `Couldn't register all. ${escapeHtml(requestErrorMessage(error))}`,
                'danger',
                'bi-exclamation-triangle'
            );
        },
    });
}

function copySearchString($btns, missing) {
    let condition = '';
    let string = '';

    if ('region' in pokedexStruct) {
        string += `${pokedexStruct.region}&`;
    }

    if (pokedexStruct.view === 'costumeshiny') {
        if (missing) condition = `[data-shiny=false]`;
        string += 'costume&shiny&';
    } else if (pokedexStruct.view === 'costume') {
        if (missing) condition = `[data-caught=false]`;
        string += 'costume&';
    } else if (pokedexStruct.view === 'shadowshiny') {
        if (missing) condition = `[data-shadowshiny=false]`;
        string += 'shadow&shiny&';
    } else if (pokedexStruct.view === 'shadow') {
        if (missing) condition = `[data-shadow=false]`;
        string += 'shadow&';
    } else if (pokedexStruct.view === 'shiny') {
        if (missing) condition = `[data-shiny=false]`;
        string += 'shiny&';
    } else {
        if (missing) condition = `[data-caught=false]`;
        string += '';
    }

    const cells = /** @type {NodeListOf<HTMLElement>} */ (
        document.querySelectorAll(`div.pokemonCell:not(.unavailable)${condition}`)
    );
    let cellString = '';
    cells.forEach((cell) => {
        cellString += cell.dataset.form === 'true' ? `${cell.dataset.number},` : `+${cell.dataset.name},`;
    });

    // Remove duplicate cells from string
    string += removeDuplicates(cellString);
    copyString(Array.from($btns), string);
}

export const runtime = {
    all: () => {
        Array.from($copySearchStringBtn).forEach((btn) => {
            btn.addEventListener('click', () => {
                copySearchString($copySearchStringBtn, false);
            });
        });

        Array.from($copyMissingSearchStringBtn).forEach((btn) => {
            btn.addEventListener('click', () => {
                copySearchString($copyMissingSearchStringBtn, true);
            });
        });

        document.body.classList.toggle('pokedex-locked', pokedexStruct.lock === 'true');

        Array.from($pokedexLock).forEach((btn) => {
            if (pokedexStruct.lock === 'true') {
                showSwapLabel(btn, 'locked');
            }
            btn.addEventListener('click', () => {
                toggleLock();
            });
        });

        Array.from($shinyToggle).forEach((btn) => {
            btn.addEventListener('click', async () => {
                await toggleShiny();
            });
        });

        Array.from($registerAllBtn).forEach((btn) => {
            btn.addEventListener('click', () => {
                registerAllConfirm();
            });
        });

        ['mouseup'].forEach((event) => {
            document.addEventListener(event, (evt) => {
                evt.preventDefault();
                pokedexStruct.mousedown = false;
                pokedexStruct.catching = false;
            });
        });
    },
    mypokedex: () => {
        pokedexStruct.region = $pokedexTable.dataset.region;
        pokedexStruct.shiny = $pokedexTable.dataset.shiny === 'true';
        switchPokedex({
            region: pokedexStruct.region,
            $tableDiv: $pokedexTable,
            prerendered: true,
        });

        Array.from(/** @type {NodeListOf<HTMLButtonElement>} */ (document.querySelectorAll('.pokedex-link'))).forEach(
            (navBtn) => {
                navBtn.addEventListener('click', () => {
                    if (
                        !pokedexStruct.catching &&
                        !pokedexStruct.mousedown &&
                        pokedexStruct.region !== navBtn.dataset.region
                    ) {
                        pokedexStruct.region = navBtn.dataset.region;
                        switchPokedex({
                            region: pokedexStruct.region,
                            $tableDiv: $pokedexTable,
                        });
                    }
                });
            }
        );
    },
    mycustompokedex: () => {
        pokedexStruct.shiny = $customPokedexTable.dataset.shiny === 'true';
        switchCustomPokedex({ prerendered: true });
    },
    custompokedexlist: () => {
        $addCustomPokedexBtn.addEventListener('click', () =>
            openLoadedModal('customPokedexModal', () => getCustomPokedexModal('add', ''))
        );

        fetchStruct.count = parseInt(document.getElementById('addCustomPokedex').dataset.count);
        createEditEvent(0);

        // start at defined count
        fetchStruct.counter = fetchStruct.count;
        observeCustomPokedexList();

        createCustomSearch('customSearch', 'Search a Pokedex...', true, '');
    },
    mycostumepokedex: () => {
        pokedexStruct.shiny = $costumePokedexTable.dataset.shiny === 'true';
        pokedexStruct.costume = true;
        switchPokedex({
            region: 'costumeRegion',
            $tableDiv: $costumePokedexTable,
            costume: true,
            prerendered: true,
        });
    },
    myshadowpokedex: () => {
        pokedexStruct.shiny = $shadowPokedexTable.dataset.shiny === 'true';
        pokedexStruct.shadow = true;
        switchPokedex({
            region: 'shadowRegion',
            $tableDiv: $shadowPokedexTable,
            shadow: true,
            prerendered: true,
        });
    },
};
