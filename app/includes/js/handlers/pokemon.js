import { debounce } from 'display';
import { getWrapper } from 'fetch';
import { createPokemonSearch } from 'search';

/**
 * Update (or drop) a query param in place so filtered views can be shared, without adding history entries
 * @param {string} name
 * @param {string} value
 */
const setUrlParam = (name, value) => {
    const url = new URL(location.href);
    if (value) url.searchParams.set(name, value);
    else url.searchParams.delete(name);
    if (url.href !== location.href) history.replaceState(history.state, '', url);
};

/**
 * Keep CSS vars in sync with the sticky main navbar + pokedex toolbar heights
 * so the toolbar docks right under the navbar and anchor jumps clear both
 * @param {HTMLElement} $toolbar
 */
const trackStickyOffsets = ($toolbar) => {
    const $nav = /** @type {HTMLElement | null} */ (document.querySelector('#mainbody > nav.sticky-top'));
    const root = document.documentElement.style;
    const update = () => {
        root.setProperty('--main-nav-height', `${$nav?.offsetHeight ?? 0}px`);
        root.setProperty('--pokedex-toolbar-height', `${$toolbar.offsetHeight}px`);
    };
    update();
    const observer = new ResizeObserver(update);
    if ($nav) observer.observe($nav);
    observer.observe($toolbar);

    // Shadow once the toolbar is docked - sentinel sits just above it in normal flow
    const $sentinel = document.createElement('div');
    $sentinel.setAttribute('aria-hidden', 'true');
    $toolbar.before($sentinel);
    new IntersectionObserver(([entry]) => {
        $toolbar.classList.toggle('is-stuck', !entry.isIntersecting && entry.boundingClientRect.top < 0);
    }).observe($sentinel);
};

// Must match the .pokedex-grid minmax() tile width in pokemon.css
const TILE_MIN_WIDTH = 104;

/**
 * Sections use content-visibility: auto, so an unrendered one is sized from --pokedex-section-height.
 * Estimate each from the first section's measured row height and the current column count so the scrollbar
 * and smooth generation jumps land in the right place. Skipped while filtering (CSS renders everything then)
 * @param {HTMLElement[]} $sections
 * @returns {() => void} recompute the estimates
 */
const estimateSectionHeights = ($sections) => {
    const $refCard = /** @type {HTMLElement | null} */ ($sections[0]?.querySelector('.card'));
    const $refGrid = /** @type {HTMLElement | null} */ ($sections[0]?.querySelector('.pokedex-grid'));
    if (!$refCard || !$refGrid) return () => {};

    const tileCounts = $sections.map(($s) => $s.querySelector('.pokedex-grid')?.childElementCount ?? 0);
    let lastWidth = -1;

    /** @param {boolean} force */
    const update = (force) => {
        if (document.body.classList.contains('pokedex-filtering')) return;
        const width = $refGrid.clientWidth;
        if (!width || (!force && width === lastWidth)) return;
        lastWidth = width;

        const gap = parseFloat(getComputedStyle($refGrid).rowGap) || 0;
        const cols = Math.max(1, Math.floor((width + gap) / (TILE_MIN_WIDTH + gap)));
        const rowPitch = ($refGrid.offsetHeight + gap) / Math.max(1, Math.ceil(tileCounts[0] / cols));
        const chrome = $refCard.offsetHeight - $refGrid.offsetHeight; // card header + body padding

        $sections.forEach(($s, i) => {
            const rows = Math.ceil(tileCounts[i] / cols);
            $s.style.setProperty('--pokedex-section-height', `${Math.round(chrome + rows * rowPitch - gap)}px`);
        });
    };

    update(true);
    new ResizeObserver(() => update(false)).observe($refGrid);
    return () => update(true);
};

/**
 * Highlight the generation currently in view and keep its button visible in the (mobile) scroll strip
 * @param {HTMLElement} $jump
 * @param {HTMLElement[]} $sections
 */
const trackActiveGeneration = ($jump, $sections) => {
    const $links = new Map(
        [...$jump.querySelectorAll('a[href^="#"]')].map(($a) => [
            /** @type {HTMLAnchorElement} */ ($a).hash.slice(1),
            /** @type {HTMLElement} */ ($a),
        ])
    );
    const visible = new Set();

    const setActive = () => {
        // First section (in document order) that is on screen wins
        const $current = $sections.find(($s) => visible.has($s.id) && !$s.hidden);
        $links.forEach(($a, id) => {
            const active = id === $current?.id;
            $a.classList.toggle('active', active);
            if (active) {
                $a.setAttribute('aria-current', 'location');
                // scroll the strip only, never the page
                if ($jump.scrollWidth > $jump.clientWidth) {
                    $jump.scrollTo({
                        left: $a.offsetLeft - ($jump.clientWidth - $a.offsetWidth) / 2,
                        behavior: 'smooth',
                    });
                }
            } else {
                $a.removeAttribute('aria-current');
            }
        });
    };

    // Band below the sticky bars down to ~mid screen counts as "in view"
    const offset =
        parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--main-nav-height')) +
            parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--pokedex-toolbar-height')) || 0;
    const observer = new IntersectionObserver(
        (entries) => {
            entries.forEach((entry) => {
                if (entry.isIntersecting) visible.add(entry.target.id);
                else visible.delete(entry.target.id);
            });
            setActive();
        },
        { rootMargin: `-${Math.round(offset + 16)}px 0px -50% 0px` }
    );
    $sections.forEach(($s) => observer.observe($s));

    return { $links, refresh: setActive };
};

/**
 * @typedef {object} PokedexEntry
 * @property {HTMLElement} $li
 * @property {string} text      free text search haystack
 * @property {string} name      lower case name (plus costume type)
 * @property {string} number
 * @property {string} type1
 * @property {string} type2     empty when single typed
 * @property {string} region    lower case
 * @property {boolean} shiny     shiny released
 * @property {string} variant   mega | giga | form | '' for a base form
 */

// Form variant checkboxes - each name matches a data-variant value
const VARIANTS = /** @type {const} */ (['mega', 'giga', 'form']);

// Advanced filter form field names, each one kept in the URL under the same name (checkboxes as =1)
const ADVANCED_FIELDS = /** @type {const} */ ([
    'name',
    'number',
    'type1',
    'type2',
    'region',
    'releasedshiny',
    'unreleasedshiny',
    ...VARIANTS,
]);

/**
 * Checkboxes with data-exclusive="<other field name>" - checking one unchecks and disables the other
 * @param {HTMLFormElement} $form
 * @returns {() => void} re-sync every pair's disabled state from the current checked states
 */
const createExclusiveCheckboxes = ($form) => {
    const pairs = /** @type {HTMLInputElement[]} */ ([...$form.querySelectorAll('input[data-exclusive]')]).map(
        ($box) => ({
            $box,
            $other: /** @type {HTMLInputElement | null} */ ($form.elements.namedItem($box.dataset.exclusive ?? '')),
        })
    );

    const sync = () =>
        pairs.forEach(({ $box, $other }) => {
            if (!$other) return;
            if ($box.checked) $other.checked = false;
            $other.disabled = $box.checked;
        });

    $form.addEventListener('change', (e) => {
        if (/** @type {HTMLElement} */ (e.target).matches('input[data-exclusive]')) sync();
    });
    return sync;
};

/**
 * Type pickers - a nested dropdown per type field (native selects can't show the icons) writing to a hidden input
 * @param {HTMLFormElement} $form
 * @param {() => void} onPick
 * @returns {(name: string, value: string) => void} set a picker's value and label
 */
const createTypePickers = ($form, onPick) => {
    /** @type {Map<string, {$input: HTMLInputElement, $value: HTMLElement | null, $items: HTMLElement[]}>} */
    const pickers = new Map();
    $form.querySelectorAll('[data-picker]').forEach(($el) => {
        const $picker = /** @type {HTMLElement} */ ($el);
        const name = $picker.dataset.picker ?? '';
        const $input = /** @type {HTMLInputElement | null} */ ($form.elements.namedItem(name));
        if (!$input) return;
        pickers.set(name, {
            $input,
            $value: $picker.querySelector('.pokedex-type-picker-value'),
            $items: /** @type {HTMLElement[]} */ ([...$picker.querySelectorAll('[data-value]')]),
        });
    });

    /** @type {(name: string, value: string) => void} */
    const set = (name, value) => {
        const picker = pickers.get(name);
        if (!picker) return;
        const $item = picker.$items.find(($i) => $i.dataset.value === value) ?? picker.$items[0];
        picker.$input.value = $item?.dataset.value ?? '';
        picker.$items.forEach(($i) => $i.classList.toggle('active', $i === $item));
        // Same icon + label as the chosen option
        if (picker.$value && $item) picker.$value.innerHTML = $item.innerHTML;
    };

    $form.addEventListener('click', (e) => {
        const $item = /** @type {HTMLElement | null} */ (
            /** @type {HTMLElement} */ (e.target).closest('[data-picker] [data-value]')
        );
        const name = /** @type {HTMLElement | null} */ ($item?.closest('[data-picker]'))?.dataset.picker;
        if (!$item || !name) return;
        set(name, $item.dataset.value ?? '');
        onPick();
    });

    return set;
};

/**
 * Client side filter over the server rendered grid: the free text search (name, dex number, type)
 * combined with the advanced filter menu's exact fields, shiny and form variant checkboxes
 * @param {HTMLInputElement} $input
 * @param {HTMLFormElement | null} $advanced
 * @param {HTMLElement[]} $sections
 * @param {Map<string, HTMLElement>} $links
 * @param {() => void} refreshActive
 * @param {() => void} refreshHeights
 */
const createPokedexFilter = ($input, $advanced, $sections, $links, refreshActive, refreshHeights) => {
    const $noResults = document.getElementById('pokedexNoResults');
    const $advancedCount = document.getElementById('pokedexAdvancedCount');
    const groups = $sections.map(($section) => ({
        $section,
        $count: $section.querySelector('.pokedex-gen-count'),
        entries: [...$section.querySelectorAll('li[data-search]')].map(($el) => {
            const $li = /** @type {HTMLElement} */ ($el);
            const d = $li.dataset;
            return /** @type {PokedexEntry} */ ({
                $li,
                text: d.search ?? '',
                name: d.name ?? '',
                number: d.number ?? '',
                type1: d.type1 ?? '',
                type2: d.type2 ?? '',
                region: d.region ?? '',
                shiny: d.shiny !== undefined,
                variant: d.variant ?? '',
            });
        }),
    }));

    /** @param {(typeof ADVANCED_FIELDS)[number]} name */
    const field = (name) =>
        /** @type {HTMLInputElement | HTMLSelectElement | undefined} */ (
            $advanced?.elements.namedItem(name) ?? undefined
        );

    /** Current advanced values, trimmed + lower cased - '' means unset, a checked checkbox is '1' */
    const readAdvanced = () =>
        Object.fromEntries(
            ADVANCED_FIELDS.map((name) => {
                const $field = field(name);
                if ($field instanceof HTMLInputElement && $field.type === 'checkbox') {
                    return [name, $field.checked ? '1' : ''];
                }
                return [name, ($field?.value ?? '').trim().toLowerCase()];
            })
        );

    const apply = () => {
        // every whitespace separated term must match, '#' prefix allowed for numbers
        const terms = $input.value.toLowerCase().replaceAll('#', '').split(/\s+/).filter(Boolean);
        const adv = readAdvanced();
        const number = adv.number.replace(/^#/, '').replace(/^0+(?=\d)/, '');
        // Checked variant boxes combine as "any of", none checked shows every variant
        const variants = VARIANTS.filter((v) => adv[v]);

        /** @param {PokedexEntry} e */
        const matches = (e) =>
            (!adv.name || e.name.includes(adv.name)) &&
            (!number || e.number === number) &&
            (!adv.type1 || e.type1 === adv.type1) &&
            (!adv.type2 || (adv.type2 === 'none' ? !e.type2 : e.type2 === adv.type2)) &&
            (!adv.region || e.region === adv.region) &&
            (!adv.releasedshiny || e.shiny) &&
            (!adv.unreleasedshiny || !e.shiny) &&
            (!variants.length || variants.includes(/** @type {(typeof VARIANTS)[number]} */ (e.variant))) &&
            terms.every((t) => e.text.includes(t));

        const activeAdvanced = ADVANCED_FIELDS.filter((name) => adv[name]).length;
        const filtering = terms.length > 0 || activeAdvanced > 0;

        let total = 0;
        groups.forEach(({ $section, $count, entries }) => {
            let shown = 0;
            entries.forEach((e) => {
                const match = matches(e);
                e.$li.hidden = !match;
                if (match) shown++;
            });
            total += shown;
            $section.hidden = shown === 0;
            if ($count) $count.textContent = filtering ? `${shown} / ${entries.length}` : `${entries.length}`;
            $links.get($section.id)?.classList.toggle('is-empty', shown === 0);
        });
        $noResults?.classList.toggle('d-none', total > 0);
        if ($advancedCount) {
            $advancedCount.textContent = String(activeAdvanced);
            $advancedCount.classList.toggle('d-none', activeAdvanced === 0);
        }
        // Filtered results render in full - estimates are only valid for unfiltered sections
        document.body.classList.toggle('pokedex-filtering', filtering);
        if (!filtering) refreshHeights();
        setUrlParam('q', $input.value.trim());
        ADVANCED_FIELDS.forEach((name) => setUrlParam(name, adv[name]));
        refreshActive();
    };

    const debouncedApply = debounce(apply, 120);
    $input.addEventListener('input', () => debouncedApply());
    $input.addEventListener('keydown', (e) => {
        if (e.key === 'Escape' && $input.value) {
            $input.value = '';
            debouncedApply.cancel();
            apply();
        }
    });

    /** @type {(name: string, value: string) => void} */
    let setPicker = () => {};
    let syncExclusive = () => {};
    if ($advanced) {
        // Registered before the form's change -> apply listener, so a checked box has unchecked its pair first
        syncExclusive = createExclusiveCheckboxes($advanced);
        setPicker = createTypePickers($advanced, () => {
            debouncedApply.cancel();
            apply();
        });
        $advanced.addEventListener('input', () => debouncedApply());
        $advanced.addEventListener('change', () => debouncedApply());
        $advanced.addEventListener('submit', (e) => {
            e.preventDefault();
            debouncedApply.cancel();
            apply();
        });
        // reset fires before the fields are cleared, and leaves the pickers' hidden inputs alone
        $advanced.addEventListener('reset', () =>
            setTimeout(() => {
                setPicker('type1', '');
                setPicker('type2', '');
                syncExclusive();
                apply();
            })
        );
    }

    // Shared link (?q=, ?type1=, ...), or restored form values on back/forward navigation
    const params = new URLSearchParams(location.search);
    const initial = params.get('q');
    if (initial) $input.value = initial;
    ADVANCED_FIELDS.forEach((name) => {
        const value = params.get(name) ?? '';
        const $field = field(name);
        if (!$field) return;
        if ($field instanceof HTMLInputElement && $field.type === 'checkbox') {
            // A link with both of an exclusive pair keeps the first one
            const $other = /** @type {HTMLInputElement | null} */ (
                $advanced?.elements.namedItem($field.dataset.exclusive ?? '') ?? null
            );
            $field.checked = value === '1' && !$other?.checked;
        } else if (name === 'type1' || name === 'type2') setPicker(name, value.toLowerCase());
        else if (value) $field.value = value;
    });
    syncExclusive();
    if ($input.value || Object.values(readAdvanced()).some(Boolean)) apply();
};

/**
 * Swap every tile with a shiny to its shiny sprite, fade the rest. State lives in ?shiny=1
 * @param {HTMLButtonElement} $btn
 */
const createShinyToggle = ($btn) => {
    const $sprites = /** @type {HTMLImageElement[]} */ ([...document.querySelectorAll('img[data-shiny-src]')]);

    /** @param {boolean} on */
    const set = (on) => {
        $btn.setAttribute('aria-pressed', String(on));
        $btn.title = on ? 'Show normal sprites' : 'Show shiny sprites';
        document.body.classList.toggle('pokedex-shiny-mode', on);
        $sprites.forEach(($img) => {
            const src = on ? $img.dataset.shinySrc : $img.dataset.normalSrc;
            if (src && $img.getAttribute('src') !== src) $img.src = src;
        });
        setUrlParam('shiny', on ? '1' : '');
    };

    $btn.addEventListener('click', () => set($btn.getAttribute('aria-pressed') !== 'true'));
    if (new URLSearchParams(location.search).get('shiny') === '1') set(true);
};

export const runtime = {
    index: () => {
        createPokemonSearch('pokemonSearch');

        const $toolbar = document.getElementById('pokedexToolbar');
        const $jump = document.getElementById('pokedexJump');
        const $filter = /** @type {HTMLInputElement | null} */ (document.getElementById('pokedexFilter'));
        if (!$toolbar || !$jump || !$filter) return;

        const $sections = /** @type {HTMLElement[]} */ ([...document.querySelectorAll('section.pokedex-section')]);

        trackStickyOffsets($toolbar);
        const refreshHeights = estimateSectionHeights($sections);
        const { $links, refresh } = trackActiveGeneration($jump, $sections);
        const $advanced = /** @type {HTMLFormElement | null} */ (document.getElementById('pokedexAdvanced'));
        createPokedexFilter($filter, $advanced, $sections, $links, refresh, refreshHeights);

        const $shiny = /** @type {HTMLButtonElement | null} */ (document.getElementById('pokedexShiny'));
        if ($shiny) createShinyToggle($shiny);
    },
    detail: () => {
        createPokemonSearch('pokemonSearch');

        // Costume collapse chevron rotation is pure CSS (.collapsed .collapse-chevron in global.css)

        const $eventRows = document.getElementById('eventRows');
        if ($eventRows) {
            $eventRows.addEventListener('click', async (e) => {
                const $btn = /** @type {HTMLButtonElement} */ (
                    /** @type {HTMLElement} */ (e.target).closest('#loadMoreEvents')
                );
                if (!$btn) return;

                const ses = $btn.dataset.ses;
                const offset = $btn.dataset.offset;

                $btn.disabled = true;

                await getWrapper({
                    url: `/pokemon/getPreviousEvents?ses=${encodeURIComponent(ses)}&offset=${offset}`,
                    dataHandler: (html) => {
                        const $row = document.getElementById('loadMoreEventsRow');
                        if ($row) $row.remove();

                        $eventRows.insertAdjacentHTML('beforeend', html);
                    },
                });
            });
        }
    },
};
