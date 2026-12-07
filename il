// =====================================================================================
// IRIS LOGIC - IMPROVED KERNEL (v2)
// -------------------------------------------------------------------------------------
// Drop-in replacement for IrisLogic.gs. Same public surface used by code.gs:
//   getScraperVersion(), getScraperBookmarklet(), getSelectorConfig(), getMasterLogic()
//
// ⚠️ Do NOT add this file next to IrisLogic.gs in the same Apps Script project: .gs files
// share one global namespace, so the duplicate function names would collide. Replace the
// old file, or A/B test it in a copy of the project.
//
// ⚠️ getMasterLogic is shipped to the target page with Function.toString(). Everything it
// needs MUST live inside it (the old file kept triggerMandatoryFeedbackGate outside, so it
// never existed on the target page and the feedback gate was silently skipped).
//
// Architecture (one pipeline for every platform):
//   Context -> Adapter.structure() -> Net/Hydration sources -> DOM selectors (ordered)
//   -> Heuristic matcher (budgeted) -> AI (verify / fill only) -> Validators -> Store
//   -> Finalize (reconcile, rescue, categories, options) -> Report
// Every field carries provenance (api > hydration > dom > heuristic > ai) and a lower-trust
// source can never overwrite a valid higher-trust value.
// =====================================================================================

// --- VERSION CONTROL ---
// ⚠️ UPDATE THIS DATE MANUALLY EVERY TIME YOU CHANGE THE CODE yyyy-mm-dd
var SCRAPER_VERSION = "2026-11-05 KERNEL_V2 + ZSCALER_API";

function getScraperVersion() {
  return SCRAPER_VERSION;
}

// Unchanged on purpose: the CSP-bypass relay pattern is a sacred contract (Agent.md Directive 5).
function getScraperBookmarklet() {
  const gasUrl = ScriptApp.getService().getUrl();

  const bookmarklet = "javascript:(function(){" +
    "if(window.location.hostname.includes('gemini.google.com')){" +
        "var cb=document.querySelectorAll('code');" +
        "if(cb.length===0){alert('No code block found.');return;}" +
        "var tb=cb[cb.length-1];" +
        "navigator.clipboard.writeText(tb.innerText).then(()=>{window.close();alert('Script copied!');}).catch(e=>{alert('Failed to copy.');});" +
        "return;" +
    "}" +
    "function execScript(code){" +
        "console.log('🔒 IRIS: Executing payload...');" +
        "var s=document.createElement('script');" +
        "var n=document.querySelector('script[nonce]');" +
        "if(n)s.setAttribute('nonce',n.nonce);" +
        "s.textContent=code;" +
        "document.documentElement.appendChild(s);" +
        "s.remove();" +
    "}" +
    "function launchAuth(){" +
        "var p=window.open('"+gasUrl+"?origin='+encodeURIComponent(window.location.origin)+'&targetUrl='+encodeURIComponent(window.location.href),'IrisAuth','width=420,height=520,top=100,left=100');" +
        "window.addEventListener('message',function a(e){" +
            "if((e.origin.includes('googleusercontent.com')||e.origin.includes('google.com'))&&e.data&&e.data.irisScript){" +
                "console.log('🔒 IRIS: Payload received via postMessage. Executing...');" +
                "window.removeEventListener('message',a);" +
                "if(p&&!p.closed)p.close();" +
                "execScript(e.data.irisScript);" +
            "}" +
        "});" +
    "}" +
    "var known=/glovo|wolt|uber|foodora|foody|takeaway|pyszne|lieferando|thuisbezorgd|just-eat|bolt|bistro/i.test(window.location.hostname)" +
        "||!!(window.__NEXT_DATA__&&window.__NEXT_DATA__.props&&window.__NEXT_DATA__.props.app&&window.__NEXT_DATA__.props.app.menu)" +
        "||!!(document.body&&document.body.className.indexOf('woocommerce')>-1)" +
        "||!!document.querySelector('link[href*=woocommerce]');" +
    "if(!known&&navigator.clipboard&&navigator.clipboard.readText){" +
        "navigator.clipboard.readText().then(function(clipText){" +
            "if(clipText&&(clipText.includes('getMasterLogic')||clipText.includes('IRIS ACTIVATED'))){" +
                "console.log('📋 IRIS: Clipboard payload detected. Executing directly...');" +
                "execScript(clipText);" +
            "}else{launchAuth();}" +
        "}).catch(function(){launchAuth();});" +
    "}else{launchAuth();}" +
  "})();";

  return bookmarklet;
}


// --- DEFAULT SELECTORS (FALLBACK) ---
// Kept verbatim from IrisLogic.gs (this is hard-won knowledge). The kernel converts each
// comma list into an ORDERED candidate list, so the first selector that yields a valid value
// wins, instead of whichever element happens to come first in the document.
var DEFAULT_SELECTORS = {
    "Wolt": {
        "Restaurant": {
            "Card": "div[data-test-id='horizontal-item-card'], div[data-test-id='vertical-item-card'], a[data-test-id='menu-item-card'], div[data-test-id='ItemCard']",
            "CategoryTitle": "[data-test-id='MenuSectionTitle'], h2.tirhiig, h2[class*='he7tjdx']",
            "ProductName": "[data-test-id='horizontal-item-card-header'], [data-test-id='menu-item-card-name'], [data-test-id='ImageCentricProductCard.Title'], h3, h2",
            "ProductPrice": "[data-test-id='horizontal-item-card-price'], [data-test-id='menu-item-card-price'], [data-test-id='ImageCentricProductCardPrice'], span[class*='price']",
            "ProductImage": "[data-test-id='horizontal-item-card-image'], [data-test-id='ImageCentricProductCard.ProductImage'], img",
            "ProductDescription": "p[class*='du2tpot']",
            "Clickable": "button[data-test-id='horizontal-item-card-button'], a[data-test-id='CardLinkButton'], a",
            "Modal": "div[data-test-id='product-modal'], div[role='dialog']",
            "ModalName": "[data-test-id='product-modal.name'], h1, h2",
            "ModalPrice": "[data-test-id='product-modal.price']",
            "ModalOriginalPrice": "del[data-test-id='product-modal.original-price']",
            "ModalImage": "img[data-test-id='product-modal.main-image.product-image'], img[class*='product-modal'], img",
            "ModalDescription": "[data-test-id='product-modal-description'], #product-description, p[class*='derkm51']",
            "OptionGroup": "fieldset, [data-test-id='product-option-group']",
            "OptionGroupTitle": "legend, [data-test-id='product-option-group-name']",
            "OptionInput": "input[type='radio'], input[type='checkbox']",
            "OptionName": "div[class*='t1godu2c'], span[class*='n1h7omf3'], .t1godu2c",
            "OptionPriceOriginal": "[data-test-id='PriceColumn.OriginalPrice']",
            "OptionPriceRegular": "[data-test-id='PriceColumn.Price']",
            "CloseButton": "button[data-test-id='modal-close-button'], button[aria-label='Close the dialog']",
            "DetailsButton": "[data-test-id='product-modal.product-info-button']",
            "DetailsContentItems": "div[class*='InfoItem-module']",
            "DetailsCloseButton": "button[data-test-id='modal-close-button']"
        },
        "Retail": {
            "SidebarCategoryLink": "aside a[href*='/items/']",
            "Card": "div[data-test-id='ItemCard'], a[data-test-id='menu-item-card'], div[data-test-id='horizontal-item-card'], a[data-test-id='CardLinkButton']",
            "LinkButton": "a[data-test-id='CardLinkButton'], a",
            "CategoryTitle": "h2.h1piifei, h2.tirhiig, h2[class*='he7tjdx'], h2",
            "Modal": "div[data-test-id='product-modal'], div[role='dialog']",
            "ModalName": "h2, [data-test-id='product-modal.name']",
            "ModalPrice": "[data-test-id='product-modal.price']",
            "ModalOriginalPrice": "del[data-test-id='product-modal.original-price']",
            "ModalImage": "img[data-test-id='product-modal.main-image.product-image'], img.s1siin91, img[class*='product-modal']",
            "ModalDescription": "[data-test-id='product-modal-description'], #product-description, p[class*='derkm51']",
            "DeepFetchButton": "[data-test-id='product-modal.product-info-button']",
            "DeepFetchIframe": "iframe[data-test-id='product-info-iframe']",
            "OptionGroup": "fieldset, [data-test-id='product-option-group']",
            "OptionGroupTitle": "legend, [data-test-id='product-option-group-name']",
            "OptionInput": "input[type='radio'], input[type='checkbox']",
            "OptionName": ".n1h7omf3, .tqksz23",
            "OptionPriceOriginal": "[data-test-id='PriceColumn.OriginalPrice']",
            "OptionPriceRegular": "[data-test-id='PriceColumn.Price']",
            "CloseButton": "button[data-test-id='modal-close-button'], button[aria-label='Close the dialog']",
            "DetailsButton": "[data-test-id='product-modal.product-info-button']",
            "DetailsContentItems": "div[class*='InfoItem-module']",
            "DetailsCloseButton": "button[data-test-id='modal-close-button']"
        }
    },
    "Glovo": {
        "General": {
            "Card": "[data-testid='product-row'], [data-testid='product-tile'], .ItemTile_itemTile__ob2HL, div[class*='ItemTile_itemTile']",
            "Category": "[data-testid='category-title'], h3[class*='List_title'], h3.List_title__Sqg6j, [class*='CarouselExtended_carouselHeaderTitle'] h3, h2, .dish-category-title, [class*='Grid_title'], h2[class*='pintxo-typography']",
            "Clickable": "img, .product-row__name",
            "Modal": "#pintxo-modal-portal-wrapper dialog, [class*='ProductDetailsModal_modalContent']",
            // KERNEL PORT: title/description containers first, so a description is never read as the name
            "ProductName": "[class*='titleContainer'] p, [class*='titleContainer'], [class*='ItemTile_title'], [class*='ProductHeader_title'], span[data-testid='product-row-name'], span.product-row__name, h1, h3, .pintxo-typography-body1",
            "ProductDescription": "[class*='ItemRow_description'], span[data-test-id='product-description'], .product-description, div[class*='ProductDetails_description'], p[class*='ProductHeader_description'], .pintxo-typography-body2:not([class*='price'])",
            "DescriptionExpand": "[class*='ProductDetails_description'] a, [class*='ProductDetails_description'] button, [class*='product-description'] a, button[class*='TextButton'], a[href='#']",
            "ProductPrice": ".product-price, [class*='ProductHeader_price'], span[class*='price']",
            "OriginalPrice": "span[class*='ProductHeader_originalPrice'], span[class*='originalPrice'], s, del",
            "ProductImage": "div[class*='ProductGallery'] img, div[class*='Thumbnail_pintxo'] img",
            "OptionGroupHeader": "[class*='CustomizationTitle_customizationTitle'], h3.pintxo-typography-title3",
            "OptionItem": "[class*='ListItem_pintxo-list-item'], .pintxo-typography-body1",
            "OptionName": "span, div",
            "OptionPrice": "div, span[class*='price']",
            "NutritionalValues": "div[class*='CollapsableSection_content'], div[class*='ExpanderContent_pintxo']",
            "Ingredients": "div[data-test-id*='ingredient'], div[class*='ingredient']",
            "CloseButton": "button[aria-label='Închide'], button[aria-label='Close'], .BaseModal_pintxo-modal__backdrop"
        },
        "Retail": {
            "Card": "[data-testid='product-row'], [data-testid='item-tile'], .ItemTile_itemTile__ob2HL, div[class*='ItemTile_itemTile']",
            "Category": "[data-testid='category-title'], h3[class*='List_title'], h3.List_title__Sqg6j, [class*='CarouselExtended_carouselHeaderTitle'] h3, h2.pintxo-typography-title3, .Grid_title__oD1et, h2, .dish-category-title, [class*='Grid_title'], h2[class*='pintxo-typography']",
            "Clickable": "img.ItemTile_image__Qr45O, .ItemTile_description__Ut54e, .ItemTile_itemTile__ob2HL, img, .product-row__name",
            "Modal": "#pintxo-modal-portal-wrapper dialog, [class*='ProductDetailsModal_modalContent']",
            // KERNEL PORT (same fix as Glovo General above)
            "ProductName": "[class*='titleContainer'] p, [class*='titleContainer'], [class*='ItemTile_title'], [class*='ProductHeader_title'], span[data-testid='product-row-name'], span.product-row__name, h1, h3, .pintxo-typography-body1",
            "ProductDescription": "[class*='ItemRow_description'], span[data-test-id='product-description'], .product-description, div[class*='ProductDetails_description'], p[class*='ProductHeader_description'], .pintxo-typography-body2:not([class*='price'])",
            "DescriptionExpand": "[class*='ProductDetails_description'] a, [class*='ProductDetails_description'] button, [class*='product-description'] a, button[class*='TextButton'], a[href='#']",
            "ProductPrice": "[class*='ItemTile_discountedPrice'], .product-price, [class*='ProductHeader_price'], span[class*='price']",
            "OriginalPrice": "span[class*='ProductHeader_originalPrice'], span[class*='originalPrice'], s, del",
            "ProductImage": "img.ItemTile_image__Qr45O, div[class*='ProductGallery'] img, div[class*='Thumbnail_pintxo'] img",
            "OptionGroupHeader": "[class*='CustomizationTitle_customizationTitle'], h3.pintxo-typography-title3",
            "OptionItem": "[class*='ListItem_pintxo-list-item'], .pintxo-typography-body1",
            "OptionName": "span, div",
            "OptionPrice": "div, span[class*='price']",
            "NutritionalValues": "div[class*='CollapsableSection_content'], div[class*='ExpanderContent_pintxo']",
            "Ingredients": "div[data-test-id*='ingredient'], div[class*='ingredient']",
            "CloseButton": "button[aria-label='Închide'], button[aria-label='Close'], .BaseModal_pintxo-modal__backdrop"
        }
    },
    "Uber": {
        "General": {
            "Card": "li[data-testid^='store-item-']",
            "Menu": "div#store-desktop-menu-nav",
            "CategoryTitle": "div[data-testid='catalog-section-title'] h3",
            "ProductName": "[data-testid='rich-text']",
            "ProductPrice": "[data-testid='rich-text']",
            "ProductDescription": "div:has(> span._mm), span._mm",
            "Modal": "div[role='dialog'], div[aria-modal='true']",
            "OptionInput": "input[type='radio'], input[type='checkbox']",
            "OptionName": "[data-testid='customization-option-label']",
            "CloseButton": "button[aria-label='Close'], svg[title='Close']"
        },
        "Supermarket": {
            "SidebarCategoryButton": "nav[role='navigation'] button, aside button",
            "Card": "li[data-testid^='store-item-'], div[data-testid^='store-item-'], [data-testid='expanded-menu-item']",
            "CategoryParent": "[data-testid='catalog-section-title'], h2",
            "NameRichText": "[data-testid='rich-text'], h3",
            "ThumbnailLabel": "[data-testid='item-thumbnail-label']",
            "DescriptionFetch": "div[data-testid='item-metadata-description_metadata'] p, p[class*='_lp'][class*='_lq'][class*='_pr']",
            "ProductName": "[data-testid='rich-text'], h3",
            "ProductPrice": "[data-testid='rich-text'], span"
        }
    },
    "Foodora": {
        "Restaurant": {
            "Card": "li[data-testid='menu-product']",
            "Clickable": "button[data-testid='menu-product-button-overlay-id']",
            "CategoryHeader": "h2.dish-category-title",
            "Name": "[data-testid='menu-product-name']",
            "Price": "[data-testid='menu-product-price']",
            "OriginalPrice": "[data-testid='menu-product-price-before-discount'], del, s",
            "Description": "[data-testid='menu-product-description']",
            "ImageContainer": "[data-testid='menu-product-image']",
            "Modal": "div[class*='bds-c-modal__content-window']",
            "ModalImage": "img[data-testid='modal-product-image'], picture img, img",
            "OptionGroupTitle": "[data-testid='item-modifier-options-section-title'], h3",
            "OptionContainer": "div:has(> [data-testid='item-modifier-options-section-title']), [data-testid='item-modifier-options-list'], [data-testid='item-modifier-variations-list']",
            "OptionItem": "[data-testid='item-modifier-topping'], .cross-sell-option-row, [data-testid='item-modifier-variation']",
            "OptionName": "[data-testid='item-modifier-item-name'], .product-name",
            "OptionPrice": "[data-testid='item-modifier-item-price'], [data-testid='Cross-sell topping price']",
            "OptionPriceOriginal": "del, s, [class*='original-price']",
            "CloseButton": "button[aria-label='Close']"
        },
        "Shop": {
            "Card": "li[itemprop='itemListElement'], div[data-testid^='groceries-product-card-']",
            "CategoryParent": "div.base-category-page__subcategory",
            "CategoryTitle": "h2[itemprop='name']",
            "Clickable": ".groceries-image-wrapper, [data-testid='groceries-product-card-name']",
            "Name": "[data-testid='groceries-product-card-name']",
            "PriceRegular": "[data-testid='groceries-product-card-price']",
            "PriceDiscount": "[data-testid='groceries-product-card-price-before-discount']",
            "Image": "img[data-testid='card-groceries-image']",
            "Modal": "div.groceries-modal",
            "ModalName": "h1[itemprop='name']",
            "ModalImage": "img[data-testid='pdp-image'], picture img, img",
            "ModalDescription": "[data-testid='pdp-view-info-description']",
            "ModalExpandButton": ".content-expander__button button",
            "ModalExtraInfo": ".nutrition-info-section",
            "CloseButton": "[data-testid='pdp-close-button'], button[aria-label='Zavřít']"
        }
    },
    "Foody": {
        "General": {
            "Card": "div[class*='cc-contentWrapper'], div[data-testid='menu-item-card']",
            "CategoryTitle": "h2",
            "Modal": "div[class*='sn-modalContent'], div[class*='sn-mFullscreen']",
            "ModalName": "div[class*='sc-jZthAc'], h1",
            "ModalPrice": "div[class*='sc-kudfUX']",
            "ModalDescription": "div[class*='sc-ggVGpp']",
            "ModalImage": "div[class*='sc-kGHuge']",
            "OptionGroup": "div[class*='sc-joeuWw']",
            "OptionGroupTitle": "div[class*='sc-clQldi']",
            "OptionItem": "div[class*='sc-iAjLZU']",
            "OptionName": "div[class*='sc-fAipac']",
            "OptionPrice": "div[class*='sc-bHKNPp']",
            "CloseButton": "div[class*='sn-modalClose']"
        }
    },
    "Bolt": {
        "Editor": {
            "ApiKeyword": "getMenuEntitiesWithAgeRestrictions"
        }
    },
    "JustEatGroup": {
        "Restaurant": {
            "Card": "[data-qa='card'], li[data-item-id]",
            "CategoryHeader": "h2[data-qa='heading']",
            "Name": "[data-qa='item-name'], [class*='item-name'], [class*='style_name'], h3[data-qa='heading']",
            "Price": "[data-qa='item-price'], [id^='price-'], [class*='price']",
            "Image": "figure[data-qa='picture'] img, .lazy-image-style_full-width__aD8op img",
            "CardDescription": "[class*='item-description'], div[data-qa='text']",
            "Clickable": "[data-qa='item'], [data-qa='popular-item']",
            "Modal": "div[role='dialog'], div[data-qa='modal-content']",
            "OptionContainer": "div[data-qa='item-choices-options-multi-check'], pie-radio, label, div[data-qa='form-row-item']",
            "OptionName": "[data-qa='item-choices-options-single-name'], [data-qa='item-choices-variants-name'], .checkbox-option-item-style_heading__axGfx span[data-qa='text'], span[data-qa='text']",
            "OptionPrice": "span[class*='price']",
            "CloseButton": "button[data-qa='modal-header-action-close'], button[aria-label='Close']"
        }
    }
};

// Returns raw material only (defaults + sheet rows). The ordering / scoring is done in the
// browser by the kernel, so the server never has to know about candidate ranking.
// Shape: { __v: 2, defaults: DEFAULT_SELECTORS, rows: [{domain,type,field,selector,fingerprint,confidence,updated,source}] }
function getSelectorConfig() {
  var sheetId = '1U7T2HRxW6ZDVNC5_QS7HIqR1DgogmjunCgK50HF9iH8';
  var out = { __v: 2, version: SCRAPER_VERSION, defaults: DEFAULT_SELECTORS, rows: [] };

  var readTab = function(sheet, source) {
    if (!sheet) return;
    var data = sheet.getDataRange().getValues();
    for (var i = 1; i < data.length; i++) {
      var r = data[i];
      if (!r[0] || !r[1] || !r[2] || !r[3]) continue;
      out.rows.push({
        domain: String(r[0]).trim(),
        type: String(r[1]).trim(),
        field: String(r[2]).trim(),
        selector: String(r[3]),
        fingerprint: r[4] ? String(r[4]) : "",
        confidence: Number(r[5]) || (source === 'brain' ? 70 : 90),
        updated: r[6] ? new Date(r[6]).getTime() : 0,
        source: source
      });
    }
  };

  try {
    var ss = SpreadsheetApp.openById(sheetId);
    readTab(ss.getSheetByName('Selectors'), 'sheet');
    readTab(ss.getSheetByName('Nano_Brain'), 'brain');
  } catch (e) {
    out.loadError = String(e);
  }
  return out;
}


function getMasterLogic(userEmail, selectorConfig, gasUrl) {

    // =================================================================================
    // 0. TUNABLES (one place instead of magic numbers spread across 10k lines)
    // =================================================================================
    var IRIS = {
        TRUST: { api: 5, hydration: 4, dom: 3, heuristic: 2, ai: 1 },
        AI_BUDGET: 80,                 // max local AI calls per run (circuit breaker)
        AI_TIMEOUT_MS: 25000,
        AI_COLD_TIMEOUT_MS: 65000,     // generous timeout for first cold GPU load
        AI_PROBE_TIMEOUT_MS: 3500,
        AI_MAX_CONSECUTIVE_ERRORS: 3,
        CALIBRATION_SAMPLES: 2,        // AI reviews the first N items of each template
        HEAL_SAMPLE_SCOPES: 8,         // a healed selector is tested on N other cards
        HEAL_MIN_GENERALIZATION: 0.6,  // ...and must work on >= 60% of them
        MAX_SELECTORS_PER_FIELD: 6,
        PENALTY_AFTER_MISSES: 5,
        CHECKPOINT_EVERY_N: 5,
        CHECKPOINT_EVERY_MS: 3000,
        PROMO_ONLY_POLICY: 'drop',     // 'drop' = old behaviour (but now reported) | 'keep-flagged'
        CATEGORY_COLLAPSE_RATIO: 0.7,
        MULTI_CATEGORY_JOIN: ', ',
        CONSOLE_LOG: true,             // live technique-by-technique log in the browser console
        CONSOLE_MODE: 'demo',          // 'demo' = plain-language story (steps, AI blocks, fixes) | 'debug' = demo + technical detail lines
        LIVE_FEED: true,               // show the same log lines as a scrollable, chat-style feed inside the IRIS widget
        LIVE_FEED_MAX_ROWS: 400,       // rows kept in the page (older ones are dropped from the widget; the full history stays in memory)
        PREFERRED_CURRENCY: /€|\beur\b/i,
        BGN_PER_EUR: 1.95583,
        // Structured-listing tier for UNKNOWN domains (JSON-LD products + learned pagination). ALWAYS ON as a normal
        // technique of the generic path; every gate that fails falls through to the unchanged generic flow.
        // STRUCTURED_TIER / window.IRIS_STRUCTURED_TIER = false is only an emergency kill switch.
        STRUCTURED_TIER: true,
        STRUCTURED_MIN_ITEMS: 3,       // fewer JSON-LD products than this on the page = not a listing, tier skipped
        STRUCTURED_MAX_PAGES: 60,      // hard page cap per listing
        STRUCTURED_MIN_PACE_MS: 1200,  // minimum pause between page requests
        STRUCTURED_PACE_FACTOR: 2.5    // pause = measured response time x this factor (when slower than the minimum)
    };

    // =================================================================================
    // 1. PURE CORE (no DOM at definition time -> unit-testable via the __selfTest hook)
    // =================================================================================
    var Txt = {
        clean: function(s) {
            return String(s == null ? '' : s).replace(/[   ]/g, ' ').replace(/[\r\n\t]+/g, ' ').replace(/\s{2,}/g, ' ').trim();
        },
        lines: function(s) {
            return String(s || '').split(/\r?\n/).map(function(l) { return l.trim(); }).filter(Boolean);
        },
        // Identity key: letters + digits only, no diacritics, lower case ("Café Latte 0,5l" -> "cafelatte05l").
        // Greek final sigma is folded: toLowerCase() picks ς/σ by position, so a CSS-uppercased "ΓΥΡΟΣ"
        // and the API's "Γύρος" would otherwise produce different keys.
        key: function(s) {
            return String(s || '').normalize('NFKD').replace(/[̀-ͯ]/g, '').replace(/[^\p{L}\p{N}]/gu, '').toLowerCase().replace(/ς/g, 'σ');
        },
        words: function(s) {
            return String(s || '').normalize('NFKD').replace(/[̀-ͯ]/g, '').toLowerCase().replace(/ς/g, 'σ')
                .replace(/&/g, ' and ').replace(/[^\p{L}\p{N}%]+/gu, ' ').trim().split(' ').filter(Boolean);
        },
        sameStart: function(a, b, n) {
            a = Txt.key(a); b = Txt.key(b);
            if (!a || !b) return false;
            n = Math.min(n || 6, a.length, b.length);
            return a.slice(0, n) === b.slice(0, n);
        },
        hash: function(s) {
            var h = 0x811c9dc5; s = String(s);
            for (var i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 0x01000193); }
            return (h >>> 0).toString(36);
        },
        isRefusal: function(s) {
            return /\b(unable to|i am sorry|i'm sorry|as an ai|ai language model|cannot fulfill|i cannot)\b/i.test(s || '');
        },
        // Extracts the first balanced JSON object/array from a model answer (handles ``` fences, chatter, trailing/missing commas & truncated tails)
        json: function(s) {
            if (s == null) return null;
            if (typeof s === 'object') return s;
            var str = String(s).replace(/```json/gi, '').replace(/```/g, '');
            var start = str.search(/[\[{]/);
            if (start < 0) return null;
            var open = str[start], close = open === '{' ? '}' : ']', depth = 0, inStr = false, esc = false;
            var cand = '';
            for (var i = start; i < str.length; i++) {
                var ch = str[i];
                if (inStr) { if (esc) esc = false; else if (ch === '\\') esc = true; else if (ch === '"') inStr = false; continue; }
                if (ch === '"') inStr = true;
                else if (ch === open) depth++;
                else if (ch === close) {
                    depth--;
                    if (depth === 0) {
                        cand = str.slice(start, i + 1);
                        try { return JSON.parse(cand); } catch (e) { break; }
                    }
                }
            }
            // Resilient Layer 2 repair: trailing commas, missing object commas, control chars, or truncated tail
            var repairSrc = cand || str.slice(start);
            try {
                var fixed = repairSrc.replace(/,\s*([}\]])/g, '$1').replace(/\}\s*\{/g, '},{').replace(/[\x01-\x1F]+/g, ' ');
                try { return JSON.parse(fixed); } catch (e2a) {
                    var lastBrace = fixed.lastIndexOf('}');
                    if (lastBrace > 0) {
                        var trunc = fixed.slice(0, lastBrace + 1).replace(/,\s*$/, '');
                        var openSq = (trunc.match(/\[/g) || []).length - (trunc.match(/\]/g) || []).length;
                        var openCu = (trunc.match(/\{/g) || []).length - (trunc.match(/\}/g) || []).length;
                        for (var a = 0; a < openSq; a++) trunc += ']';
                        for (var b = 0; b < openCu; b++) trunc += '}';
                        return JSON.parse(trunc);
                    }
                }
            } catch (e2) {}
            return null;
        }
    };

    var Price = {
        CURRENCY_RE: /(€|\beur\b|euro|\blei\b|\bron\b|zł|\bzl\b|\bpln\b|лв|\bbgn\b|kč|\bczk\b|\bft\b|\bhuf\b|\bkr\b|\bsek\b|\bnok\b|\bdkk\b|£|\bgbp\b|\$|\busd\b|\bchf\b|₴|\buah\b|грн|\bdin\b|\brsd\b|\bkn\b|\baed\b|\bkes\b|\bksh\b)/i,
        UNIT_RE: /\d+(?:[.,]\d+)?\s*(?:g|gr|kg|mg|ml|cl|dl|l|oz|lb|szt|pcs|ks|buc|%)(?![\p{L}])/giu,

        // Dual-currency: "3,99 лв. | 2,04 €", "8,50 € (16,62 лв.)" -> keep the preferred-currency segment
        pickSegment: function(s, prefer) {
            var segs = s.split(/[|/(]/);
            if (segs.length < 2) return s;
            var pref = prefer || IRIS.PREFERRED_CURRENCY;
            var preferred = segs.filter(function(x) { return pref.test(x) && /\d/.test(x); })[0];
            if (preferred) return preferred;
            return segs.filter(function(x) { return /\d/.test(x); })[0] || s;
        },

        // "1.234,50" / "1,234.50" / "12,-" / "0.500" / "1 500"
        parseNumber: function(tok) {
            var t = String(tok).replace(/^[-+]\s*/, '').replace(/[.,]+$/, '').trim();
            var spaced = t.split(/[\s '’]+/);
            if (spaced.length > 1) {
                t = spaced.slice(1).every(function(p) { return /^\d{3}(?:[.,]\d+)?$/.test(p); }) ? spaced.join('') : spaced[0];
            }
            if (!/^\d/.test(t)) return null;
            var lastDot = t.lastIndexOf('.'), lastComma = t.lastIndexOf(','), dec = -1;
            if (lastDot > -1 && lastComma > -1) {
                dec = Math.max(lastDot, lastComma);
            } else if (lastDot > -1 || lastComma > -1) {
                var idx = Math.max(lastDot, lastComma), ch = t[idx];
                var count = t.split(ch).length - 1, after = t.length - idx - 1, intPart = t.slice(0, idx);
                if (count === 1 && (after !== 3 || intPart === '0')) dec = idx;
            }
            var num = dec > -1
                ? parseFloat(t.slice(0, dec).replace(/[.,]/g, '') + '.' + t.slice(dec + 1).replace(/[.,]/g, ''))
                : parseFloat(t.replace(/[.,]/g, ''));
            return isFinite(num) ? num : null;
        },

        // Picks the most price-like number in a string (currency-adjacent and 2-decimal tokens win)
        parse: function(input, prefer) {
            if (input === null || input === undefined || input === '') return null;
            if (typeof input === 'number') return isFinite(input) ? { amount: Math.round(Math.abs(input) * 100) / 100, raw: String(input) } : null;
            var s = Price.pickSegment(Txt.clean(input), prefer).replace(Price.UNIT_RE, ' ');
            var re = /[-+]?\s?\d+(?:[.,'’  ]\d+)*(?:,-)?/g, m, best = null;
            while ((m = re.exec(s))) {
                var amount = Price.parseNumber(m[0].replace(/,-$/, ''));
                if (amount === null) continue;
                var around = s.slice(Math.max(0, m.index - 4), m.index + m[0].length + 5);
                var score = (Price.CURRENCY_RE.test(around) ? 2 : 0) + (/[.,]\d{2}\s*$/.test(m[0]) ? 1 : 0);
                if (!best || score > best.score) best = { amount: Math.round(amount * 100) / 100, raw: m[0].trim(), score: score };
            }
            return best;
        },

        // Same output contract as the old normalizePrice(): trimmed string, raw text if unparseable
        format: function(amount) { return Number(Number(amount).toFixed(2)).toString(); },
        normalize: function(input, prefer) {
            if (input === null || input === undefined || input === '') return '';
            var p = Price.parse(input, prefer);
            return p ? Price.format(p.amount) : String(input).trim();
        },
        fromMinor: function(v, units) {
            var n = Number(v);
            return isFinite(n) ? Price.format(n / Math.pow(10, units == null ? 2 : units)) : '';
        },
        looksLikeOnlyPrice: function(s) {
            return /^[\s+\-]*[\d.,\s ]+\s*[^\p{L}]{0,3}\s*(\p{L}{1,4}\.?)?$/u.test(String(s || '').trim()) && Price.CURRENCY_RE.test(s);
        },
        // All textual spellings of an amount, used to verify that an AI value really exists in the DOM
        spellings: function(amount) {
            var a = Number(amount).toFixed(2), b = a.replace('.', ','), c = Price.format(amount);
            return [a, b, c, c.replace('.', ',')];
        }
    };

    // Promo / pseudo-category guard: phrase based instead of single words, so "New York Pizza",
    // "Chef Specials" or "Combos" are no longer silently dropped.
    var Promo = {
        PHRASES: [
            'save on select items', 'picked for you', 'top offers', 'featured items',  // KERNEL PORT (Uber Eats promo shelves)
            'most ordered', 'most popular', 'popular items', 'popular dishes', 'popular now', 'best sellers', 'best seller',
            'bestsellers', 'bestseller', 'top sellers', 'top picks', 'top items', 'top sales', 'top vandute',
            'cele mai comandate', 'cele mai vandute', 'cele mai vandut', 'cele mai populare',
            'najviac objednavane', 'nejcasteji objednavane', 'najczesciej zamawiane', 'daugiausiai uzsakoma', 'visvairak pasutito',
            'mais vendidos', 'mais pedidos', 'artigos em destaque', 'z mysla o tobie', 'polecane pozycje',
            'special offers', 'special glovo offers', 'wolt specials', 'deals and benefits', 'good deals', 'super deals', 'good one',
            'buy 1 get 1', 'frequently bought together', 'you might also like', 'recommended for you',
            'new menu', 'meniu nou', 'noutati', 'noutate', 'novidades', 'novidade',
            'най продавани', 'най поръчвани', 'популярни ястия', 'хіт продажів',
            'προσφορές', 'προσφορά', 'εκπτώσεις', 'δημοφιλή', 'δημοφιλή πιάτα', 'τα πιο δημοφιλή', 'πιο δημοφιλή',
            'οι πιο δημοφιλείς', 'δημοφιλείς επιλογές', 'κορυφαίες επιλογές', 'συχνά παραγγελμένα', 'τα πιο παραγγελμένα',
            'προτεινόμενα', 'προτάσεις για εσένα', 'νέο μενού', 'νέα μενού',
            'promotii', 'promotie', 'promotions', 'promotion', 'promocje', 'promocja', 'oferte', 'oferta', 'discounts', 'deals', 'offers',
            'highlights', 'featured', 'popular', 'popularne', 'popularni', 'polecane', 'akce', 'akcija', 'akcije', 'akcijos',
            'descontos', 'vyhodne', 'reduceri', 'reducere', 'popust', 'campaign', 'campaigns'
        ],
        TOKENS: ['deal', 'deals', 'offer', 'offers', 'promo', 'promos', 'promotions', 'promotii', 'oferte', 'akce', 'promocje',
                 'popust', 'desconto', 'descontos', 'discount', 'discounts', 'reducere', 'reduceri', 'sale', 'bestseller',
                 'bestsellers', 'popular', 'popularne', 'popularni', 'featured', 'highlights', 'polecane', 'novidades', 'noutati',
                 'προσφορα', 'προσφορεσ', 'εκπτωσεισ', 'δημοφιλη', 'δημοφιλεισ'], // already in Txt.words() form (no accents, σ folded)
        extra: [],
        _phraseWords: null,

        isPromo: function(title) {
            var raw = String(title || '').trim();
            if (!raw) return true;
            if (/\b7\s*up\b/i.test(raw)) return false;
            if (/^[-+]?\d+\s*%/.test(raw)) return true;
            var w = Txt.words(raw);
            if (!w.length) return true;
            var joined = ' ' + w.join(' ') + ' ';
            if (!Promo._phraseWords) Promo._phraseWords = Promo.PHRASES.map(function(p) { return Txt.words(p).join(' '); });
            for (var i = 0; i < Promo._phraseWords.length; i++) {
                var p = Promo._phraseWords[i];
                if (joined.indexOf(' ' + p + ' ') > -1 && (w.length - p.split(' ').length) <= 2) return true;
            }
            if (w.length <= 3 && w.some(function(t) { return Promo.TOKENS.indexOf(t) > -1; })) return true;
            if (w[0] === 'top' && w.length <= 2) return true;
            if (w.length <= 3 && /^(отстъпк|намален|промо|оферт|сделк|акци)/.test(w[0])) return true;
            var norm = w.join(' ');
            return Promo.extra.some(function(x) { return Txt.words(x).join(' ') === norm; });
        },

        isAllItems: function(title) {
            return /^(all items|all|todos|ver tudo|ver todos|toate produsele|wszystkie|wszystkie produkty|vsetky polozky|vsechny polozky|vsetko|vsechno|visas vienibas|visos prekes|koik tooted|butun mehsullar|всички|усі товари|все товари|все товары|ολα|ολα τα προιοντα|ολα τα πιατα)$/
                .test(Txt.words(title).join(' '));
        }
    };

    var Sel = {
        // Comma split that respects (), [] and quotes: "div:has(> a, b), x" -> ["div:has(> a, b)", "x"]
        split: function(list) {
            var out = [], depth = 0, quote = null, cur = '', s = String(list || '');
            for (var i = 0; i < s.length; i++) {
                var ch = s[i];
                if (quote) { cur += ch; if (ch === quote) quote = null; continue; }
                if (ch === '"' || ch === "'") { quote = ch; cur += ch; continue; }
                if (ch === '(' || ch === '[') depth++;
                if (ch === ')' || ch === ']') depth--;
                if (ch === ',' && depth === 0) { if (cur.trim()) out.push(cur.trim()); cur = ''; continue; }
                cur += ch;
            }
            if (cur.trim()) out.push(cur.trim());
            return out;
        },
        UTILITY_RE: /^(active|hover|selected|focus|flex|grid|row|col|container|wrapper|visible|hidden|overflow|cursor|pointer|transition|transform|opacity|justify|align|items|self|gap|order)$|^(p|m|px|py|mx|my|pt|pb|pl|pr|mt|mb|ml|mr|w|h|d|z)-|^(text|bg|border|shadow|rounded|font|leading|tracking)-/i,
        isHashed: function(c) {
            if (!c) return true;
            if (/^(css|sc|jsx|emotion|styled)-/i.test(c)) return true;
            if (/^_[a-z0-9]{1,4}$/i.test(c)) return true;
            if (/^[a-z]{1,3}[a-z0-9]{3,8}$/i.test(c) && /\d/.test(c)) return true;
            if (Sel.UTILITY_RE.test(c)) return true;
            return false;
        },
        // CSS-modules "ItemTile_image__Qr45O" -> [class*="ItemTile_image"] (survives redeploys)
        classToken: function(c) {
            var m = c.match(/^([A-Za-z][\w-]*?)__[A-Za-z0-9_-]{4,6}$/);
            if (m) return '[class*="' + m[1] + '"]';
            return '.' + c.replace(/([^\w-])/g, '\\$1');
        }
    };

    var OptCore = {
        // Universal option-group constraint NLP (ported, quieter)
        parseConstraints: function(headerText, hasSteppers, hasRadios) {
            var min = 0, max = 0, eachMax = 1, type = "multiselect";
            var text = String(headerText || '').trim(), lower = text.toLowerCase();
            var isRequired = /required|obrigat[óo]rio|obligatoriu|vyžadované|povinn[éý]|wybranie|wybierz|задължително|απαιτείται|mandatory/i.test(lower);
            if (isRequired) min = 1;
            var minMatch = text.match(/(?:at least|cel pu[țt]in|pelo menos|min\.?|co najmniej|najmenej)\s*(\d+)/i);
            if (minMatch) min = parseInt(minMatch[1], 10);
            var maxMatch = text.match(/(?:up to|p[âa]n[aă] la|at[eé]|max\.?|maks\.?|až|do)\s*(\d+)/i);
            if (maxMatch) max = parseInt(maxMatch[1], 10);
            var exactMatch = text.match(/(?:choose|select|escolha|alege|vyberte|wybierz)\s*(\d+)/i);
            if (exactMatch) {
                var num = parseInt(exactMatch[1], 10);
                if (!maxMatch) max = num;
                if (isRequired && min === 0) min = num;
            }
            if (hasSteppers) { type = "counter"; eachMax = 5; if (max === 0) max = 10; }
            else if (hasRadios) { type = "multiselect"; if (min === 0) min = 1; max = 1; eachMax = 1; }
            if (max > 0 && min > max) min = max;
            return { min: min, max: max, eachMax: eachMax, type: type };
        },

        // Kept byte-for-byte compatible with the old injectContentSignatures(): downstream grouping depends on it.
        injectContentSignatures: function(items) {
            items.forEach(function(item) {
                if (!item.options || !Array.isArray(item.options) || item.options.length === 0) return;
                var internalGroups = {};
                item.options.forEach(function(opt) {
                    var gName = opt.group || "General";
                    if (!internalGroups[gName]) internalGroups[gName] = [];
                    internalGroups[gName].push(opt);
                });
                Object.keys(internalGroups).forEach(function(rawName) {
                    var opts = internalGroups[rawName];
                    opts.sort(function(a, b) {
                        var na = a.name || "", nb = b.name || "";
                        return na.localeCompare(nb) || ((a.price || 0) - (b.price || 0));
                    });
                    var signatureString = rawName + "|";
                    opts.forEach(function(o) { signatureString += (o.name || "").trim() + ":" + (o.price || "0") + "|"; });
                    var signatureHash = "sig_" + signatureString.split("").reduce(function(a, b) {
                        a = ((a << 5) - a) + b.charCodeAt(0);
                        return a & a;
                    }, 0);
                    opts.forEach(function(o) { o.group_content_signature = signatureHash; });
                });
            });
        }
    };

    // Unit-test hook: getMasterLogic(null, { __selfTest: true }) returns the pure core without touching the DOM.
    if (selectorConfig && selectorConfig.__selfTest) {
        return { IRIS: IRIS, Txt: Txt, Price: Price, Promo: Promo, Sel: Sel, OptCore: OptCore };
    }

    (async function() {
        var startTime = performance.now();
        var wait = function(ms) { return new Promise(function(r) { setTimeout(r, ms); }); };
        var pageUrl = document.URL;

        // =============================================================================
        // 2. DOM TOOLKIT
        // =============================================================================
        var DomVer = { n: 0, t: 0 };
        try {
            new MutationObserver(function() { DomVer.n++; DomVer.t = Date.now(); })
                .observe(document.documentElement, { childList: true, subtree: true });
        } catch (e) {}

        var Dom = {
            q: function(root, sel) { if (!root || !sel) return null; try { return root.querySelector(sel); } catch (e) { return null; } },
            qa: function(root, sel) { if (!root || !sel) return []; try { return Array.from(root.querySelectorAll(sel)); } catch (e) { return []; } },
            text: function(el) { return el ? Txt.clean(el.innerText || el.textContent || '') : ''; },
            raw: function(el) { return el ? String(el.innerText || el.textContent || '') : ''; },
            shown: function(el) {
                if (!el || !el.isConnected) return false;
                if (el.offsetParent === null && getComputedStyle(el).position !== 'fixed') return false;
                return getComputedStyle(el).opacity !== '0';
            },
            follows: function(a, b) { return !!(a.compareDocumentPosition(b) & Node.DOCUMENT_POSITION_FOLLOWING); },
            sortDoc: function(arr) { return arr.sort(function(a, b) { return a === b ? 0 : (a.compareDocumentPosition(b) & 4 ? -1 : 1); }); },
            top: function(el) { try { return el.getBoundingClientRect().top + window.scrollY; } catch (e) { return 0; } },
            left: function(el) { try { return el.getBoundingClientRect().left + window.scrollX; } catch (e) { return 0; } },
            esc: function() {
                (document.activeElement || document.body).dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', code: 'Escape', keyCode: 27, which: 27, bubbles: true }));
            },
            // ONE click (the old safeClick fired el.click() AND a synthetic click -> toggles flipped twice)
            click: function(el, human) {
                if (!el) return;
                try {
                    var g = Ctx.current ? Cfg.guide(Ctx.current.domain, Ctx.current.structure) : {};
                    if (human || g.clickStrategy === 'HUMAN_SIMULATION') {
                        var o = { bubbles: true, cancelable: true, view: window, buttons: 1 };
                        el.dispatchEvent(new PointerEvent('pointerdown', o));
                        el.dispatchEvent(new MouseEvent('mousedown', o));
                        el.dispatchEvent(new PointerEvent('pointerup', o));
                        el.dispatchEvent(new MouseEvent('mouseup', o));
                    }
                    el.click();
                } catch (e) { console.log('Click error', e); }
            },
            // Best image URL of an element (img, picture/srcset, data-src, background-image)
            image: function(el) {
                if (!el) return '';
                var img = el.tagName === 'IMG' ? el : el.querySelector('img');
                var pick = function(i) {
                    if (!i) return '';
                    var set = i.getAttribute('srcset') || '';
                    var fromSet = set ? set.split(',').map(function(s) { return s.trim().split(' ')[0]; }).filter(Boolean).pop() : '';
                    var u = i.currentSrc || i.src || i.getAttribute('data-src') || i.getAttribute('data-lazy') || fromSet || '';
                    return /^data:/.test(u) ? (fromSet || i.getAttribute('data-src') || '') : u;
                };
                var u = pick(img);
                if (!u) {
                    var src = el.querySelector('source[srcset]');
                    if (src) u = src.getAttribute('srcset').split(',')[0].trim().split(' ')[0];
                }
                if (!u) {
                    var bgEl = (el.getAttribute('style') || '').indexOf('url(') > -1 ? el : el.querySelector('[style*="url("]');
                    var m = bgEl ? (bgEl.getAttribute('style') || '').replace(/&quot;/g, '"').match(/url\((['"]?)(.*?)\1\)/) : null;
                    if (m) u = m[2];
                }
                return u || '';
            },
            // Smart DOM pruner for prompts (operates on a clone, never on the live page)
            prune: function(node, limit) {
                if (!node) return '';
                limit = limit || 1200;
                try {
                    var clone = node.cloneNode(true);
                    // KERNEL PORT: turn visual strikethrough into <del> before classes are stripped, so a discount is visible to the AI
                    try {
                        Dom.qa(node, '*').forEach(function(origEl) {
                            var comp = window.getComputedStyle(origEl);
                            if (comp && ((comp.textDecorationLine || '').indexOf('line-through') > -1 || (comp.textDecoration || '').indexOf('line-through') > -1)) {
                                var matchText = Txt.clean(origEl.innerText);
                                Dom.qa(clone, '*').forEach(function(cEl) {
                                    if (Txt.clean(cEl.innerText) === matchText && cEl.children.length === 0) {
                                        var del = document.createElement('del');
                                        del.textContent = cEl.textContent;
                                        if (cEl.parentNode) cEl.parentNode.replaceChild(del, cEl);
                                    }
                                });
                            }
                        });
                    } catch (e) {}
                    Dom.qa(clone, 'svg, script, style, iframe, noscript, [class*="stepper"], [class*="counter"]').forEach(function(el) { el.remove(); });
                    Dom.qa(clone, '[data-testid*="cross-sell"], [class*="cross-sell"], [data-testid*="recommendation"]').forEach(function(el) { el.remove(); });
                    Dom.qa(clone, '*').forEach(function(el) {
                        Array.from(el.attributes).forEach(function(a) {
                            if (!/^(data-testid|data-test-id|data-qa|itemprop|aria-label|role|type|href|src|alt)$/.test(a.name)) el.removeAttribute(a.name);
                        });
                    });
                    return (clone.outerHTML || '').replace(/\s+/g, ' ').trim().substring(0, limit);
                } catch (e) {
                    return (node.outerHTML || '').substring(0, limit);
                }
            },
            jsonp: function(targetUrl, timeoutMs) {
                return new Promise(function(resolve) {
                    if (!gasUrl) return resolve(null);
                    var cb = "iris_jsonp_cb_" + Date.now() + "_" + Math.floor(Math.random() * 10000);
                    var script = document.createElement('script');
                    var done = function(v) { clearTimeout(timer); try { delete window[cb]; } catch (e) {} if (script.parentElement) script.parentElement.removeChild(script); resolve(v); };
                    var timer = setTimeout(function() { done(null); }, timeoutMs || 5000);
                    window[cb] = function(data) { done(data && data.status === 'OK' ? data.html : null); };
                    script.onerror = function() { done(null); };
                    script.src = gasUrl + "?action=fetchExternal&callback=" + cb + "&url=" + encodeURIComponent(targetUrl);
                    document.head.appendChild(script);
                });
            }
        };

        // =============================================================================
        // 3. STORY (provenance timeline) + QA collector
        // =============================================================================
        var Story = {
            events: [],
            add: function(method, field, itemName, details) {
                Con.story(method, field, itemName, details);
                if (Story.events.length > 4000) return;
                Story.events.push({ time: new Date().toLocaleTimeString(), method: method, field: field, itemName: String(itemName || '-'), details: details || '' });
            }
        };
        var logSequence = Story.add; // old name kept for readability of ported code

        var QA = { disagreements: [], payloadMisses: [], promoOnly: [], healed: [], penalties: [], modalFailures: [], notes: [] };

        // =============================================================================
        // 3b. CONSOLE (live, styled, technique-by-technique log in DevTools)
        // Single choke point: every technique already reports through Story / Store / Net / Modal / Calib / AI,
        // so those call Con instead of scattering console.* through the platform adapters.
        // Turn off with IRIS.CONSOLE_LOG = false.
        // =============================================================================
        // =============================================================================
        // 3a. LIVE FEED (chat-style log inside the IRIS widget; mirrors the console)
        // Cheap by design: rows are queued and appended in ONE batch every ~120 ms, built with textContent only
        // (page text can never inject HTML), capped at IRIS.LIVE_FEED_MAX_ROWS, and it never reads layout
        // except one scrollHeight per batch. Class names avoid words the page scrapers query for (card, item, title, name...).
        // =============================================================================
        var Feed = {
            el: null, jump: null, pend: [], buf: [], timer: null, unseen: 0,
            EMOJI: /^(\p{Extended_Pictographic}(?:️|‍\p{Extended_Pictographic}|\p{Emoji_Modifier})*)\s*/u,
            attach: function(feedEl, jumpEl) {
                Feed.el = feedEl; Feed.jump = jumpEl; Feed.unseen = 0;
                if (!feedEl) return;
                // Re-draw what was already logged before the widget existed (the first lines of the run)
                Feed.pend = Feed.buf.slice(-IRIS.LIVE_FEED_MAX_ROWS);
                Feed.schedule();
                feedEl.addEventListener('scroll', function() { if (Feed.nearBottom()) Feed.hideJump(); }, { passive: true });
                if (jumpEl) jumpEl.onclick = function() { feedEl.scrollTop = feedEl.scrollHeight; Feed.hideJump(); };
            },
            detach: function() { Feed.el = null; Feed.jump = null; Feed.pend = []; if (Feed.timer) { clearTimeout(Feed.timer); Feed.timer = null; } },
            nearBottom: function() { var e = Feed.el; return !e || (e.scrollHeight - e.scrollTop - e.clientHeight) < 60; },
            hideJump: function() { Feed.unseen = 0; if (Feed.jump) Feed.jump.style.display = 'none'; },
            push: function(kind, text, depth, flag) {
                var row = { kind: kind, text: String(text == null ? '' : text), depth: depth || 0, flag: flag || '', t: Con.el() };
                Feed.buf.push(row);
                if (Feed.buf.length > 2500) Feed.buf.splice(0, 500);
                if (!Feed.el) return;
                Feed.pend.push(row);
                Feed.schedule();
            },
            schedule: function() { if (!Feed.timer && Feed.el) Feed.timer = setTimeout(Feed.flush, 120); },
            build: function(r) {
                var d = document.createElement('div');
                d.className = 'fx-row fx-k-' + r.kind + (r.depth ? ' fx-d1' : '') + (r.flag ? ' fx-' + r.flag : '');
                var text = r.text.replace(/^\s+/, ''), icon = '';
                var m = text.match(Feed.EMOJI);
                if (m) { icon = m[1]; text = text.slice(m[0].length); }
                if (r.flag === 'ban') { d.textContent = text; return d; }
                var t = document.createElement('span'); t.className = 'fx-t'; t.textContent = '+' + r.t;
                var i = document.createElement('span'); i.className = 'fx-i'; i.textContent = icon;
                var x = document.createElement('span'); x.className = 'fx-m'; x.textContent = text;
                d.appendChild(t); d.appendChild(i); d.appendChild(x);
                return d;
            },
            flush: function() {
                Feed.timer = null;
                var el = Feed.el;
                if (!el || !Feed.pend.length) return;
                try {
                    var stick = Feed.nearBottom(), frag = document.createDocumentFragment(), n = Feed.pend.length;
                    for (var i = 0; i < n; i++) frag.appendChild(Feed.build(Feed.pend[i]));
                    Feed.pend = [];
                    el.appendChild(frag);
                    while (el.childElementCount > IRIS.LIVE_FEED_MAX_ROWS) el.removeChild(el.firstChild);
                    if (stick) el.scrollTop = el.scrollHeight;
                    else if (Feed.jump) { Feed.unseen += n; Feed.jump.textContent = '↓ ' + Feed.unseen + ' new log' + (Feed.unseen === 1 ? '' : 's'); Feed.jump.style.display = 'block'; }
                } catch (e) {}
            }
        };

        var Con = {
            t0: Date.now(), cat: null, catCount: 0, fixes: 0, depth: 0,
            S: {
                info: 'color:#3b82f6;font-weight:bold;', ok: 'color:#10b981;font-weight:bold;', warn: 'color:#f59e0b;font-weight:bold;',
                err: 'color:#ef4444;font-weight:bold;', ai: 'color:#9c27b0;font-weight:bold;', heal: 'color:#e67e22;font-weight:bold;',
                skip: 'color:#7f8c8d;font-style:italic;', plain: 'color:#22c55e;', phase: 'color:#10b981;font-weight:bold;font-size:13px;',
                cat: 'color:#f59e0b;font-weight:bold;font-size:12px;'
            },
            // Story events = every named technique, shown with a plain-language prefix
            STORY: {
                Website_API_JSON: ['📦', 'ok', 'DATA SOURCE'], DOM_Visual_Fallback: ['🐢', 'warn', 'FALLBACK'],
                Nano_AI_Healed: ['🔧', 'heal', 'FIXED (smart matching)'], Gemini_Nano_Healed: ['✅', 'ai', 'FIXED BY AI'],
                Selector_Writeback: ['📚', 'heal', 'LEARNED'], Heal_Rejected: ['🚫', 'skip', 'NOT LEARNED'],
                Modal_Identity_Mismatch: ['🛡️', 'warn', 'CHECK'], Auto_Heal_Compliance: ['🔧', 'ai', 'FIXED'],
                SYSTEM_CRASH: ['🔥', 'err', 'SYSTEM CRASH']
            },
            // Plain-language description of every AI task: [title, what the AI is looking for]
            TASKS: {
                calibrate: ['Check product', 'the product name, price, description and option groups'],
                recon_json_map: ['Read hidden page data', 'where the menu items sit inside the embedded JSON'],
                recon_dom_recipe: ['Learn the page layout', 'the CSS pattern that identifies one product card'],
                recon_dom_refine: ['Refine the layout', 'a better selector so more names and prices are found'],
                recon_nav: ['Find how categories switch', 'tabs, "load more" buttons or category links'],
                recon_modal_options: ['Learn option groups', 'the CSS pattern for option groups inside the product popup'],
                recon_agent_: ['Explore the page', 'the next action needed to reach the full menu'],
                rescue_batch_: ['Repair products (batch)', 'the missing fields of several products at once'],
                rescue_: ['Repair product', 'a missing field'],
                category_selector: ['Find category headings', 'how the menu categories are listed']
            },
            task: function(task, opts) {
                var t = Con.TASKS[task];
                if (!t) { var best = ''; Object.keys(Con.TASKS).forEach(function(k) { if (k.charAt(k.length - 1) === '_' && String(task).indexOf(k) === 0 && k.length > best.length) best = k; }); t = Con.TASKS[best]; }
                t = t || [String(task).replace(/_/g, ' '), 'an answer to the question sent'];
                return { title: t[0], looking: (opts && opts.looking) || t[1] };
            },
            // One-line, readable version of whatever the AI answered
            brief: function(v) {
                var s;
                try { s = typeof v === 'string' ? v : JSON.stringify(v); } catch (e) { s = String(v); }
                s = String(s == null ? '' : s).replace(/\s+/g, ' ').trim();
                return s.length > 110 ? s.substring(0, 110) + '…' : s;
            },
            // The "AI ACTIVE" block: one group per AI call (what was asked, what it cost, what came back)
            aiBlock: function(callNum, task, opts, res, val, errMsg) {
                if (!Con.on()) return;
                var tl = Con.task(task, opts), item = opts && opts.item ? ' · "' + String(opts.item).substring(0, 40) + '"' : '';
                Con.group('🤖 AI ACTIVE (call ' + callNum + ' of ' + IRIS.AI_BUDGET + ') · ' + tl.title + item, 'ai');
                Con.say('plain', '   ❓ Looking for : ' + tl.looking);
                if (errMsg !== undefined) {
                    Con.say('warn', '   ⚠️ No usable answer (' + errMsg + ') → keeping what the scraper already found · AI errors ' + AI.errors + '/' + IRIS.AI_MAX_CONSECUTIVE_ERRORS);
                } else {
                    var sent = res && res.usage ? Number(res.usage).toLocaleString('en-US') + ' tokens' : 'page excerpt';
                    Con.say('plain', '   📤 Sent to AI  : ' + sent + ' (' + AI.modelName + ', runs locally in this browser)');
                    if (res && res.ms) Con.say('plain', '   ⏱  Answered in : ' + (res.ms / 1000).toFixed(1) + ' s');
                    Con.say('ai', '   💡 AI answered : ' + Con.brief(val));
                    Con.dbg('skip', '   🔬 debug       : task=' + task + (res && res.usage ? ' · context ' + res.usage + '/' + (AI.contextWindow || '?') : '') + (res && res.schemaUsed ? ' · JSON schema enforced' : ''));
                }
                Con.groupEnd();
            },
            el: function() { return ((Date.now() - Con.t0) / 1000).toFixed(1) + 's'; },
            // Technical lines: only in CONSOLE_MODE = 'debug'
            dbg: function(kind, text) { if (IRIS.CONSOLE_MODE === 'debug') Con.say(kind, text); },
            // Big banner lines (start / end of the run)
            banner: function(lines) {
                if (IRIS.LIVE_FEED) { try { Feed.push('phase', lines.join('  ').replace(/\s+/g, ' ').trim(), 0, 'ban'); } catch (e) {} }
                if (!IRIS.CONSOLE_LOG) return;
                var bar = '════════════════════════════════════════════════════════════';
                try { console.log('%c' + bar + '\n' + lines.join('\n') + '\n' + bar, Con.S.phase); } catch (e) {}
            },
            // True when at least one output (browser console or widget feed) is enabled
            on: function() { return !!(IRIS.CONSOLE_LOG || IRIS.LIVE_FEED); },
            step: function(n, text) { Con.say('phase', '🧭 STEP ' + n + '/5 · ' + text); },
            say: function(kind, text) {
                if (IRIS.LIVE_FEED) { try { Feed.push(kind, text, Con.depth); } catch (e) {} }
                if (!IRIS.CONSOLE_LOG) return;
                try {
                    var fn = kind === 'err' ? console.error : (kind === 'warn' ? console.warn : console.log);
                    fn.call(console, '%c[+' + Con.el() + '] ' + text, Con.S[kind] || Con.S.info);
                } catch (e) {}
            },
            group: function(title, kind) {
                if (IRIS.LIVE_FEED) { try { Feed.push(kind || 'info', title, Con.depth, 'grp'); } catch (e) {} }
                Con.depth++;
                if (IRIS.CONSOLE_LOG) { try { console.group('%c' + title, Con.S[kind] || Con.S.info); } catch (e) {} }
            },
            groupEnd: function() {
                if (Con.depth > 0) Con.depth--;
                if (IRIS.CONSOLE_LOG) { try { console.groupEnd(); } catch (e) {} }
            },
            // Story events = every named technique (API intercept, heuristic heal, AI heal, writeback, guards...)
            story: function(method, field, itemName, details) {
                var m = Con.STORY[method] || ['🔹', 'info', String(method).replace(/_/g, ' ')];
                if (method === 'Gemini_Nano_Healed' || method === 'Auto_Heal_Compliance') Con.fixes++;
                var item = itemName && itemName !== '-' ? ' "' + String(itemName).substring(0, 40) + '"' : '';
                var fld = field && field !== 'All' ? ' · ' + field : '';
                var d = details ? String(details) : '', mm;
                // Rewrite the technical detail strings into plain sentences (the exported Story report keeps the original text)
                if (method === 'Selector_Writeback') {
                    if ((mm = d.match(/^Learned selector (.+)$/))) { Con.say('heal', '📚 LEARNED ·' + (field && field !== 'All' ? ' "' + field + '"' : '') + ' is now found with "' + mm[1] + '" (saved so next time it works without help)'); return; }
                    if ((mm = d.match(/^Penalty for stale selector (.+)$/))) { Con.say('skip', '📉 FORGOTTEN ·' + (field && field !== 'All' ? ' "' + field + '"' : '') + ' selector "' + mm[1] + '" stopped working, it will be tried last'); return; }
                }
                if (method === 'Heal_Rejected' && (mm = d.match(/^(.+) generalized on (\d+)%$/))) {
                    Con.say('skip', '🚫 NOT LEARNED · "' + mm[1] + '" only fits ' + mm[2] + '% of the products → too risky to reuse'); return;
                }
                if (method === 'Nano_AI_Healed' && (mm = d.match(/^Heuristic matcher picked <(\w+)>/))) { d = 'found with smart matching of the page layout (no AI needed)'; }
                var who = [item.trim(), fld.replace(/^ · /, '')].filter(Boolean).join(' · ');
                // The REMEDIATION group printed by Calib.review already reports these fixes, so the one-liner is debug-only
                var say = (method === 'Gemini_Nano_Healed' && /Calibrator/.test(d)) ? Con.dbg : Con.say;
                say(m[1], m[0] + ' ' + m[2] + (who ? ' · ' + who : '') + (d ? ' — ' + d : ''));
            },
            // Category boundaries, tracked centrally from Store.add so it works on every platform
            track: function(cat) {
                if (!Con.on() || !cat || cat === 'General') { Con.catCount++; return; }
                if (cat !== Con.cat) {
                    Con.closeCat();
                    Con.cat = cat; Con.catCount = 0;
                    Con.say('phase', '📂 CATEGORY "' + cat + '"');
                }
                Con.catCount++;
            },
            closeCat: function() {
                if (Con.cat) Con.say('cat', '📁 CATEGORY "' + Con.cat + '" done · ' + Con.catCount + ' item' + (Con.catCount === 1 ? '' : 's'));
                Con.cat = null;
            },
            item: function(rec, cat) {
                if (!Con.on()) return;
                var opts = rec.options || [], groups = new Set(opts.map(function(o) { return o.group; })).size;
                var PROV = { dom: 'page', ai: 'AI', heuristic: 'smart matching', sheet: 'saved recipe', brain: 'saved recipe' };
                var prov = Array.from(new Set(Object.keys(rec._prov || {}).map(function(k) { var p = String(rec._prov[k]); return PROV[p] || (/api|json|net/i.test(p) ? 'website API' : p); }))).join(' + ') || 'page';
                var miss = Rec.missing(rec);
                var optTxt = opts.length ? opts.length + ' option' + (opts.length === 1 ? '' : 's') + ' (' + groups + ' group' + (groups === 1 ? '' : 's') + ')' : 'no options';
                Con.say(miss.length ? 'warn' : 'ok', '   ' + (miss.length ? '⚠️' : '✅') + ' #' + Store.recs.size + ' "' + String(rec.name).substring(0, 50) + '" · ' +
                    (rec.price ? rec.price : 'NO PRICE') + ' · ' + optTxt + ' · read from ' + prov +
                    (miss.length ? ' · missing: ' + miss.join(', ') + ' → cleanup phase will try to recover it' : ''));
            }
        };

        // =============================================================================
        // 4. SELECTOR RESOLVER (ordered candidates, run-local ranking, aliasing)
        // =============================================================================
        var Cfg = (function(raw) {
            raw = raw || {};
            var ALIAS = {
                ProductName: 'Name', NameRichText: 'Name', ProductPrice: 'Price', PriceRegular: 'Price', PriceDiscount: 'OriginalPrice',
                ProductDescription: 'Description', CardDescription: 'Description', DescriptionFetch: 'Description',
                ProductImage: 'Image', ImageContainer: 'Image', Category: 'CategoryTitle', CategoryHeader: 'CategoryTitle',
                CategoryParent: 'CategoryContainer', OptionGroupHeader: 'OptionGroupTitle', OptionContainer: 'OptionGroup',
                OptionPriceRegular: 'OptionPrice', SidebarCategoryLink: 'SidebarCategory', SidebarCategoryButton: 'SidebarCategory',
                LinkButton: 'Clickable', DeepFetchButton: 'DetailsButton', DetailsContentItems: 'DetailsContent', DeepFetchIframe: 'DetailsIframe',
                NutritionalValues: 'Nutrition', ModalExtraInfo: 'Nutrition', ModalExpandButton: 'DescriptionExpand'
            };
            var canon = function(f) { return ALIAS[f] || f; };
            var idx = {}, fps = {}, guides = {}, legacy = {};
            var k = function(d, s, f) { return d + '|' + s + '|' + f; };

            var add = function(d, s, legacyField, selStr, src, conf) {
                var f = canon(legacyField), key = k(d, s, f);
                if (!legacy[key] || src === 'default') legacy[key] = legacyField;
                var list = idx[key] || (idx[key] = []);
                Sel.split(selStr).forEach(function(sel, i) {
                    if (list.some(function(c) { return c.sel === sel; })) return;
                    list.push({ sel: sel, src: src, conf: conf - i * 0.01, hit: 0, miss: 0, streak: 0, flagged: false });
                });
            };
            var ingestGuide = function(d, s, fp) {
                var g = guides[d + '|' + s] || (guides[d + '|' + s] = {});
                if (fp.clickStrategy) g.clickStrategy = fp.clickStrategy;
                if (fp.modalWaitMs) g.modalWaitMs = fp.modalWaitMs;
                if (fp.suppressPhantom) g.suppressPhantom = true;
            };

            var defaults = raw.__v === 2 ? raw.defaults : raw;
            Object.keys(defaults || {}).forEach(function(d) {
                if (d.charAt(0) === '_') return;
                Object.keys(defaults[d] || {}).forEach(function(s) {
                    Object.keys(defaults[d][s] || {}).forEach(function(f) {
                        var v = defaults[d][s][f];
                        if (f.charAt(0) !== '_' && typeof v === 'string') add(d, s, f, v, raw.__v === 2 ? 'default' : 'merged', 100);
                    });
                });
            });
            if (raw.__v === 2) {
                (raw.rows || []).forEach(function(r) {
                    if (r.type === 'CategoryGuard') { Promo.extra.push(r.selector); return; }
                    add(r.domain, r.type, r.field, r.selector, r.source, r.confidence);
                    var fp = r.fingerprint && r.fingerprint.length > 2 ? Txt.json(r.fingerprint) : null;
                    if (fp) { fps[k(r.domain, r.type, canon(r.field))] = fp; ingestGuide(r.domain, r.type, fp); }
                });
            } else if (raw._fingerprints) {
                // Legacy shape from the old getSelectorConfig(): fingerprints + guidance already merged
                Object.keys(raw._fingerprints).forEach(function(d) {
                    Object.keys(raw._fingerprints[d] || {}).forEach(function(s) {
                        Object.keys(raw._fingerprints[d][s] || {}).forEach(function(f) {
                            var fp = raw._fingerprints[d][s][f];
                            if (fp && typeof fp === 'object') { fps[k(d, s, canon(f))] = fp; ingestGuide(d, s, fp); }
                        });
                    });
                });
            }

            var score = function(c) { return c.conf + 40 * (c.hit - c.miss) / (c.hit + c.miss + 2); };
            var ranked = function(list) { return list.slice().sort(function(a, b) { return score(b) - score(a); }); };

            return {
                canon: canon,
                legacyName: function(d, s, f) { return legacy[k(d, s, f)] || f; },
                fp: function(d, s, f) { return fps[k(d, s, f)] || null; },
                guide: function(d, s) { return guides[d + '|' + s] || {}; },
                has: function(d, s, f) { return !!(idx[k(d, s, f)] && idx[k(d, s, f)].length); },
                fields: function(d, s) {
                    var pre = d + '|' + s + '|';
                    return Object.keys(idx).filter(function(x) { return x.indexOf(pre) === 0; }).map(function(x) { return x.slice(pre.length); });
                },
                // Union string, for presence checks / closest() where priority does not matter
                sel: function(d, s, f, fallback) {
                    var list = idx[k(d, s, f)];
                    return list && list.length ? list.map(function(c) { return c.sel; }).join(', ') : (fallback || '');
                },
                // First candidate (by rank) whose element passes the validator. Candidates ranked ABOVE the
                // winner that failed are charged a miss -> stale sheet/brain selectors sink and get penalized.
                find: function(root, d, s, f, validate) {
                    var list = idx[k(d, s, f)];
                    if (!list || !root) return null;
                    var order = ranked(list), failed = [];
                    for (var i = 0; i < order.length; i++) {
                        var c = order[i], els = Dom.qa(root, c.sel).slice(0, 3), win = null;
                        for (var j = 0; j < els.length; j++) { if (!validate || validate(els[j])) { win = els[j]; break; } }
                        if (win) {
                            c.hit++; c.streak = 0;
                            failed.forEach(function(fc) {
                                fc.miss++; fc.streak++;
                                if (!fc.flagged && fc.src !== 'default' && fc.src !== 'merged' && fc.streak >= IRIS.PENALTY_AFTER_MISSES) {
                                    fc.flagged = true;
                                    Heal.post(d, s, f, fc.sel, { primarySelector: fc.sel, reason: 'stale', misses: fc.miss }, true);
                                }
                            });
                            return { el: win, cand: c };
                        }
                        failed.push(c);
                    }
                    return null;
                },
                // Card lists need the UNION (e.g. Wolt horizontal + vertical cards on the same page)
                findAll: function(root, d, s, f) {
                    var list = idx[k(d, s, f)];
                    if (!list || !root) return [];
                    var seen = new Set(), out = [];
                    list.forEach(function(c) { Dom.qa(root, c.sel).forEach(function(el) { if (!seen.has(el)) { seen.add(el); out.push(el); } }); });
                    return Dom.sortDoc(out);
                },
                learn: function(d, s, f, sel, fp) {
                    var key = k(d, s, f), list = idx[key] || (idx[key] = []);
                    if (!list.some(function(c) { return c.sel === sel; })) {
                        list.push({ sel: sel, src: 'learned', conf: 85, hit: 1, miss: 0, streak: 0, flagged: false });
                        if (list.length > IRIS.MAX_SELECTORS_PER_FIELD) {
                            var worst = ranked(list).filter(function(c) { return c.src !== 'default'; }).pop();
                            if (worst) list.splice(list.indexOf(worst), 1);
                        }
                    }
                    if (fp) fps[key] = fp;
                }
            };
        })(selectorConfig);

        // =============================================================================
        // 5. VALIDATORS + PROVENANCE-AWARE RECORDS
        // =============================================================================
        var PRICE_HISTORY_RE = /cel mai mic|pre[țt] anterior|lowest price|ultim(a|ele) \d* ?zile|най-ниска|the lowest|цена за/i;
        // The item's own quantity stepper ("Count", "Număr 1", "Cantitate 2") is UI chrome, never a customization option
        var QTY_NAME_RE = /^\s*(count|quantity|qty|amount|număr|numar|numere|cantitate|ilo[sś][cć]|množství|mno[zž]stvo|количество|ποσότητα|buc|bucăți|bucati|number)\s*\d*\s*$/i;
        // Headings of "suggested / frequently bought together" blocks (these tiles are other products, never options of this item)
        var CROSS_SELL_RE = /další produkt|frequently bought|bought together|inspirujte se|you might also like|customers also|people also|inne produkty|cross-sell|recomandat|recommended for you|polecane do|tamb[eé]m (compr|pedi|gost)|compr(ados|am) (frequentemente|tamb)|comprados frequentemente|a menudo se compran|suelen comprarse|tambi[eé]n (compr|pidi)|souvent ach[eè]t|vous aimerez aussi|h[aä]ufig zusammen|dazu passt|altri clienti|spesso acquistat|vaak samen gekocht|al[tț]ii au mai cump[aă]rat|cump[aă]rate? (frecvent|[iî]mpreun[aă])/i;
        // A rating line ("• 86% (94)", "4.5 (120)") is scraped from a product TILE, never an option label
        var RATING_NAME_RE = /^[\W_]*\d{1,3}\s*%|^[\W_]*\d(?:[.,]\d)?\s*\(\d[\d.,k+]*\)\s*$|\(\d[\d.,k+]*\)\s*$/i;

        // Words that are page chrome, never an item name (close/back/add buttons in the supported languages)
        var UI_WORD_RE = /^\s*(close|fechar|voltar|back|[iî]nchide|inapoi|[iî]napoi|cerrar|volver|fermer|retour|schlie(ß|ss)en|zur[uü]ck|zav[rř][ií]t|zamknij|zatvori|затвори|назад|chiudi|indietro|sluiten|terug|stäng|luk|lukk|sulje|add|adaug[aă]|adicionar|a[nñ]adir|ajouter|hinzuf[uü]gen|aggiungi|dodaj|přidat|pridať|добави|selected item|item)\s*$/i;

        var Verify = {
            name: function(v) {
                v = Txt.clean(v);
                return v.length >= 2 && v.length <= 200 && /\p{L}/u.test(v) && !Price.looksLikeOnlyPrice(v) && !/^(unknown|unknown item|selected item|n\/a|null|undefined)$/i.test(v);
            },
            price: function(v) { var p = Price.parse(v); return !!p && p.amount > 0 && p.amount < 100000; },
            desc: function(v, name) {
                v = Txt.clean(v);
                return v.length >= 3 && Txt.key(v) !== Txt.key(name || '') && !PRICE_HISTORY_RE.test(v) && !/^\d+%\s*\(\d+\)$/.test(v) && !Price.looksLikeOnlyPrice(v);
            },
            image: function(v) {
                return typeof v === 'string' && /^https?:\/\//i.test(v) && !/(placeholder|fallback|data:image|\/icons?\/|badge)/i.test(v) && !/\.svg(\?|$)/i.test(v);
            },
            el: {
                name: function(el) { return Verify.name(Dom.text(el)); },
                price: function(el) { var t = Dom.text(el); return t.length <= 40 && Verify.price(t); },
                desc: function(el) { return Verify.desc(Dom.text(el)); },
                image: function(el) { return Verify.image(Dom.image(el)); },
                any: function(el) { return Dom.text(el).length > 0; },
                // A modal TITLE: never a button ("Fechar"/"Close"), an option row / group label, or a bare UI word
                modalName: function(el) {
                    if (!Verify.el.name(el)) return false;
                    if (el.closest('button, [role="button"], label, fieldset, [role="group"], [class*="ListItem"], [class*="Customization"], [data-testid^="customization"]')) return false;
                    return !UI_WORD_RE.test(Dom.text(el));
                }
            }
        };

        var Rec = {
            make: function(seed, src) {
                var r = { name: '', price: '', desc: '', image: '', cat: '', options: [], _prov: {}, _trust: {} };
                if (seed) ['name', 'price', 'desc', 'image', 'options'].forEach(function(f) { if (seed[f] !== undefined) Rec.set(r, f, seed[f], src || 'dom'); });
                if (seed && seed.status) r.status = seed.status;
                if (seed && seed.sku) r.sku = seed.sku;
                return r;
            },
            valid: function(r, f) {
                if (f === 'name') return Verify.name(r.name);
                if (f === 'price') return Verify.price(r.price);
                if (f === 'desc') return Verify.desc(r.desc, r.name);
                if (f === 'image') return Verify.image(r.image);
                if (f === 'options') return Array.isArray(r.options) && r.options.length > 0;
                return !!r[f];
            },
            // A lower-trust source never overwrites a VALID higher-trust value
            set: function(r, f, v, src) {
                if (v === undefined || v === null || v === '') return false;
                var t = IRIS.TRUST[src] || 0, norm = v;
                if (f === 'price') { norm = Price.normalize(v); if (!Verify.price(norm)) return false; }
                else if (f === 'name') { norm = Txt.clean(v); if (!Verify.name(norm)) return false; }
                else if (f === 'desc') { norm = String(v).replace(/[ \t]+\n/g, '\n').replace(/\n{3,}/g, '\n\n').trim(); if (!Verify.desc(norm, r.name)) return false; }
                else if (f === 'image') { norm = String(v).trim(); if (!Verify.image(norm)) return false; }
                else if (f === 'options') { if (!Array.isArray(v) || !v.length) return false; }
                if (r._trust[f] && r._trust[f] > t && Rec.valid(r, f)) return false;
                r[f] = norm; r._trust[f] = t; r._prov[f] = src;
                return true;
            },
            missing: function(r) { return ['name', 'price', 'desc', 'image'].filter(function(f) { return !Rec.valid(r, f); }); }
        };

        // =============================================================================
        // 6. HEURISTIC MATCHER (budgeted, scoped) + FINGERPRINTS
        // =============================================================================
        var Heur = {
            fingerprint: function(el, scope) {
                var comp = getComputedStyle(el), r = el.getBoundingClientRect();
                var pr = (scope || el.parentElement || document.body).getBoundingClientRect();
                var depth = 0, cur = el;
                while (cur && cur !== scope && cur.parentElement && depth < 30) { depth++; cur = cur.parentElement; }
                var nb = function(n) { return n ? Dom.text(n).substring(0, 30) : null; };
                return {
                    primarySelector: '', tag: el.tagName,
                    style: { color: comp.color, fontWeight: comp.fontWeight, fontSize: comp.fontSize },
                    geometry: { relX: pr.width ? ((r.left - pr.left) / pr.width) * 100 : 0, relY: pr.height ? ((r.top - pr.top) / pr.height) * 100 : 0 },
                    neighbors: [nb(el.previousElementSibling), nb(el.nextElementSibling)],
                    scopeDepth: depth,
                    weights: { style: 20, pattern: 35, context: 15, spatial: 30 }
                };
            },
            // Only ever runs inside a card/modal scope; prefilters by validator BEFORE any style/layout read
            match: function(scope, fp, validate, allowControls) {
                if (!scope || !fp) return null;
                var all = Dom.qa(scope, '*');
                if (all.length > 1500) return null;
                var w = fp.weights || { style: 20, pattern: 35, context: 15, spatial: 30 };
                var style = fp.style || fp.computedStyle || {};
                var cands = all.filter(function(el) { return el.children.length <= 2 && !/^(SCRIPT|STYLE|SVG|PATH|NOSCRIPT)$/i.test(el.tagName); });
                if (validate) cands = cands.filter(validate);
                else if (fp.textPattern) { try { var re = new RegExp(fp.textPattern); cands = cands.filter(function(el) { return re.test(Dom.text(el)); }); } catch (e) {} }
                cands = cands.slice(0, 150);
                var sr = scope.getBoundingClientRect(), best = null, bestScore = 0;
                cands.forEach(function(el) {
                    var score = w.pattern, comp = getComputedStyle(el);
                    if (comp.color === style.color) score += w.style * 0.4;
                    if (comp.fontWeight === style.fontWeight) score += w.style * 0.3;
                    if (comp.fontSize === style.fontSize) score += w.style * 0.3;
                    if (fp.neighbors && fp.neighbors[0] && el.previousElementSibling && Txt.sameStart(Dom.text(el.previousElementSibling), fp.neighbors[0], 8)) score += w.context;
                    if (fp.geometry && sr.width && sr.height) {
                        var r = el.getBoundingClientRect();
                        var dx = Math.abs(fp.geometry.relX - ((r.left - sr.left) / sr.width) * 100);
                        var dy = Math.abs(fp.geometry.relY - ((r.top - sr.top) / sr.height) * 100);
                        if (dx <= 5 && dy <= 5) score += w.spatial; else if (dx <= 15 && dy <= 15) score += w.spatial * 0.5;
                    }
                    if (!allowControls && el.querySelector('input, button, select, [role="radio"], [role="checkbox"], [role="group"], h1, h2')) score -= 60;
                    if (Dom.raw(el).length > 400) score -= 40;
                    if (score > bestScore) { bestScore = score; best = el; }
                });
                return bestScore >= (fp.threshold || 65) ? { el: best, score: bestScore } : null;
            }
        };

        // Field ladder for one scope: ordered selectors -> heuristic fingerprint. Returns {el, via}.
        var Field = {
            get: function(scope, ctx, field, validate, opts) {
                opts = opts || {};
                var hit = Cfg.find(scope, ctx.domain, ctx.structure, field, validate);
                if (hit) return { el: hit.el, via: hit.cand.src === 'default' || hit.cand.src === 'merged' ? 'Default_Code_Selector' : 'Sheet_Fallback_Selector' };
                var fp = Cfg.fp(ctx.domain, ctx.structure, field);
                if (fp) {
                    var m = Heur.match(scope, fp, validate, opts.allowControls);
                    if (m) {
                        Story.add('Nano_AI_Healed', field, opts.item, 'Heuristic matcher picked <' + m.el.tagName.toLowerCase() + '> (score ' + m.score.toFixed(1) + ')');
                        return { el: m.el, via: 'Nano_AI_Healed' };
                    }
                }
                return null;
            },
            text: function(scope, ctx, field, validate, opts) { var r = Field.get(scope, ctx, field, validate, opts); return r ? Dom.text(r.el) : ''; }
        };

        // =============================================================================
        // 7. HEALING LOOP (reverse locate -> stable selector -> generalization test -> writeback)
        // =============================================================================
        var Heal = {
            sent: new Set(), witnesses: new Map(), log: [],
            post: function(d, s, f, selector, fpObj, penalty) {
                var legacyField = Cfg.legacyName(d, s, f);
                var dedupe = d + '|' + s + '|' + legacyField + '|' + selector + '|' + (penalty ? 'P' : 'L');
                if (Heal.sent.has(dedupe)) return;
                Heal.sent.add(dedupe);
                var fpJson = JSON.stringify(Object.assign({}, fpObj || {}, penalty ? { penalty: true } : {}));
                var msg = {
                    type: "IRIS_HEAL_WRITEBACK", domain: d, structure: s, typeParam: s, field: legacyField, selector: selector,
                    fingerprint: fpJson,
                    isFailurePenalty: !!penalty
                };
                Heal.log.push({
                    domain: d, structure: s, field: legacyField, selector: selector,
                    fingerprint: fpJson, isFailurePenalty: !!penalty
                });
                try { window.postMessage(msg, window.location.origin); } catch (e) { window.postMessage(msg, "*"); }
                (penalty ? QA.penalties : QA.healed).push(d + ' > ' + s + ' > ' + legacyField + ': ' + selector);
                Story.add('Selector_Writeback', f, '-', (penalty ? 'Penalty for stale selector ' : 'Learned selector ') + selector);
            },
            piece: function(node) {
                var tag = node.tagName.toLowerCase(), attrs = ['data-testid', 'data-test-id', 'data-qa', 'itemprop', 'data-cy'];
                for (var i = 0; i < attrs.length; i++) {
                    var v = node.getAttribute(attrs[i]);
                    if (v && !/\d{4,}|[a-f0-9]{8,}/i.test(v)) return { sel: '[' + attrs[i] + '="' + v.replace(/"/g, '\\"') + '"]', strong: true };
                }
                var cls = Array.from(node.classList).filter(function(c) { return !Sel.isHashed(c); }).slice(0, 2).map(Sel.classToken);
                return { sel: tag + cls.join(''), strong: false };
            },
            // Scope-relative selector built with descendant combinators (tolerant to wrapper changes)
            build: function(el, scope) {
                var parts = [], cur = el, guard = 0;
                while (cur && cur !== scope && cur.nodeType === 1 && guard++ < 5) {
                    var p = Heal.piece(cur);
                    parts.unshift(p.sel);
                    if (p.strong) break;
                    cur = cur.parentElement;
                }
                var sel = parts.join(' ');
                return /^[a-z0-9]+$/.test(sel) ? '' : sel; // a bare "span" is noise, not knowledge
            },
            locate: function(scope, value, kind) {
                var best = null, bestLen = Infinity, target = Txt.key(value), spell = null;
                if (kind === 'price') { var p = Price.parse(value); if (!p) return null; spell = Price.spellings(p.amount); }
                Dom.qa(scope, '*').forEach(function(el) {
                    if (/^(SCRIPT|STYLE|SVG|PATH|BUTTON|INPUT|NOSCRIPT)$/i.test(el.tagName) || el.children.length > 2) return;
                    var t = Dom.text(el);
                    if (!t) return;
                    var ok = kind === 'price'
                        ? t.length <= 24 && spell.some(function(sp) { return t.indexOf(sp) > -1; })
                        : (Txt.key(t) === target || (Txt.key(t).indexOf(target) === 0 && t.length <= String(value).length * 1.3));
                    if (ok && t.length < bestLen) { best = el; bestLen = t.length; }
                });
                return best;
            },
            generalizes: function(sel, scopes, validate) {
                var ok = 0;
                scopes.forEach(function(sc) { var el = Dom.q(sc, sel); if (el && (!validate || validate(el))) ok++; });
                return scopes.length ? ok / scopes.length : 0;
            },
            // Cards: must generalize on sibling cards. Modals (one at a time): needs 2 independent witnesses.
            learnFromValue: function(ctx, field, scope, value, kind, sampleScopes, validate) {
                try {
                    if (!scope || !value) return false;
                    var el = Heal.locate(scope, String(value), kind);
                    if (!el) return false;
                    var sel = Heal.build(el, scope);
                    if (!sel) return false;
                    var samples = (sampleScopes || []).filter(function(s) { return s !== scope && s.isConnected; }).slice(0, IRIS.HEAL_SAMPLE_SCOPES);
                    var ratio = 1;
                    if (samples.length) {
                        ratio = Heal.generalizes(sel, samples, validate);
                        if (ratio < IRIS.HEAL_MIN_GENERALIZATION) { Story.add('Heal_Rejected', field, value, sel + ' generalized on ' + Math.round(ratio * 100) + '%'); return false; }
                    } else {
                        var wk = ctx.domain + '|' + ctx.structure + '|' + field + '|' + sel, n = (Heal.witnesses.get(wk) || 0) + 1;
                        Heal.witnesses.set(wk, n);
                        if (n < 2) return false;
                    }
                    var fp = Heur.fingerprint(el, scope);
                    fp.primarySelector = sel; fp.generalization = ratio;
                    Cfg.learn(ctx.domain, ctx.structure, field, sel, fp);
                    Heal.post(ctx.domain, ctx.structure, field, sel, fp, false);
                    return true;
                } catch (e) { return false; }
            }
        };

        // =============================================================================
        // 8. IDENTITY STORE (dedupe, multi-category, promo quarantine) + CHECKPOINT
        // =============================================================================
        var Store = {
            recs: new Map(), nodes: new Map(), pending: new Map(), order: 0,
            keyFor: function(hint) {
                if (hint.id !== undefined && hint.id !== null && hint.id !== '') return 'id:' + String(hint.id);
                var n = Txt.key(hint.name);
                if (!n) return null;
                // KERNEL PORT: same name in another category (Pizza 33cm vs Pizza Party 40cm) or with another base price
                // is a different menu product and must never be merged. Callers that pass neither keep the old key.
                var catKey = hint.category ? '|c:' + Txt.key(hint.category) : '';
                var priceKey = hint.price ? '|p:' + Price.normalize(hint.price) : '';
                return 'n:' + n + catKey + priceKey;
            },
            // Card-level identity for handlers without a stable id: name + real category + card price, so the same name in two
            // categories (or two sizes/prices) stays two rows. Promo / "all items" / empty categories are left out of the key.
            // Every name seen is remembered in Store.known so fuzzy prefix matching never confuses two distinct items.
            known: new Set(),
            itemKey: function(name, cat, price) {
                var nk = Txt.key(name);
                if (nk) Store.known.add(nk);
                var real = cat && cat !== 'General' && !Promo.isPromo(cat) && !Promo.isAllItems(cat);
                return Store.keyFor({ name: name, category: real ? cat : '', price: price });
            },
            hasName: function(name) {
                var nk = 'n:' + Txt.key(name), hit = false;
                Store.recs.forEach(function(r, k) { if (k === nk || k.indexOf(nk + '|') === 0) hit = true; });
                return hit;
            },
            has: function(key) { return Store.recs.has(key); },
            // Id-keyed platforms store one row PER real category ("id:X|c:cat"), so a product listed in several
            // categories is never silently folded into the first one. hasBase/twin look across those rows.
            // Every card in the source becomes its own row. slot() decides, for a card whose key already exists, whether it is
            // (a) the same card seen again while scrolling -> null (skip), or (b) a different card that merely looks identical
            // (same name / price / image / category) -> a new "#n" key. Nothing is merged on appearance alone.
            sigs: {},
            idKey: function(id, cat) {
                var real = cat && cat !== 'General' && !Promo.isPromo(cat) && !Promo.isAllItems(cat);
                return 'id:' + String(id) + (real ? '|c:' + Txt.key(cat) : '');
            },
            // Card identity that survives re-rendering: the DOM element, else the card's position in CONTENT space (viewport
            // offset + every ancestor's scroll offset), which a re-render does not change. Ambiguous cases are KEPT (never dropped)
            // and flagged _unconf; Store.reconcile() later trims flagged rows only when the page proves they are surplus.
            poss: {}, fps: {}, unconf: {}, claimed: {},
            POS_TOL: 40,
            pos: function(card) {
                try {
                    var r = card.getBoundingClientRect(), x = r.left, y = r.top;
                    for (var el = card; el; el = el.parentElement) { if (el.scrollTop) y += el.scrollTop; if (el.scrollLeft) x += el.scrollLeft; }
                    return { x: Math.round(x), y: Math.round(y) };
                } catch (e) { return null; }
            },
            fp: function(card) {
                try { return Txt.key(Dom.raw(card)).slice(0, 160) + '|' + Txt.key(Adapter.cleanImage(Dom.image(card)) || ''); } catch (e) { return ''; }
            },
            near: function(a, b) { return !!a && !!b && Math.abs(a.x - b.x) <= Store.POS_TOL && Math.abs(a.y - b.y) <= Store.POS_TOL; },
            slot: function(base, card) {
                var sig = '', pos = null, fp = '';
                try { sig = card ? Txt.key(Adapter.cleanImage(Dom.image(card)) || '') : ''; } catch (e) {}
                if (card) { pos = Store.pos(card); fp = Store.fp(card); }
                var ambiguous = false;
                for (var n = 1; n < 500; n++) {
                    var k = n === 1 ? base : base + '#' + n, rec = Store.recs.get(k);
                    if (!rec) {
                        Store.sigs[k] = sig; Store.poss[k] = pos; Store.fps[k] = fp;
                        if (ambiguous) Store.unconf[k] = true;
                        if (n > 1) Con.say(ambiguous ? 'warn' : 'skip', '🔁 DUPLICATE? "' + base.substring(0, 60) + '" shows up again with the same name, price and category (' + (sig ? 'image ' + (sig === (Store.recs.get(base) || {})._sig ? 'also identical' : 'differs') : 'no image') + ') → kept as separate row #' + n + ' for now');
                        return k;
                    }
                    var node = Store.nodes.get(k);
                    if (card && node === card) return null;                       // same DOM element: a revisit
                    if (sig && rec._sig && rec._sig !== sig) continue;            // different image: a different card
                    if (node && node.isConnected) continue;                       // that slot is another live card: an exact twin
                    // Row restored from a checkpoint: positions from the earlier session are not comparable. Each restored slot is
                    // claimed by exactly one live card (remembered by element, so scrolling past it again is a plain revisit).
                    if (rec._restored) {
                        if (card && !Store.claimed[k]) { Store.claimed[k] = true; if (card) Store.nodes.set(k, card); return null; }
                        continue;
                    }
                    // Earlier element is gone (re-render): same place on the page = same card
                    if (!rec._pos) return null;                                   // no position info: cannot tell, assume revisit
                    if (Store.near(rec._pos, pos)) return null;
                    ambiguous = true;                                             // same look, different place, old element gone: keep it, flag it
                }
                return null;
            },
            // Called at the end of a crawl: the live cards are the ground truth for how many identical cards really exist.
            // Surplus unconfirmed rows are removed; live cards that were never stored are re-offered to the handler.
            reconcile: async function(cards, handle, since) {
                try {
                    var live = {}, byFp = {}, stored = 0;
                    cards.forEach(function(c) { var f = Store.fp(c); if (f) live[f] = (live[f] || 0) + 1; });
                    Store.recs.forEach(function(r) { if (r._order > since) { stored++; if (r._fp) (byFp[r._fp] = byFp[r._fp] || []).push(r); } });
                    // Trim only when every card stored in this crawl is still in the page (not a virtualized list)
                    var complete = cards.length >= stored, trimmed = 0, retried = 0;
                    if (complete) {
                        Object.keys(byFp).forEach(function(f) {
                            var rows = byFp[f], want = live[f] || 0;
                            if (!want || rows.length <= want) return;
                            rows.filter(function(r) { return r._unconf; }).sort(function(a, b) { return b._order - a._order; }).slice(0, rows.length - want).forEach(function(r) {
                                Store.recs.delete(r._key); Store.nodes.delete(r._key); trimmed++;
                                Con.say('warn', '✂️ DUPLICATE REMOVED · "' + r.name + '": the page only shows ' + want + ' (scraper had ' + rows.length + '), extra row dropped');
                            });
                        });
                    }
                    var known = new Set(); Store.nodes.forEach(function(n) { known.add(n); });
                    for (var i = 0; i < cards.length && !Iris.stop; i++) {
                        if (known.has(cards[i]) || !cards[i].isConnected) continue;
                        retried++; await handle(cards[i]);
                    }
                    if (trimmed || retried) Con.say('info', '🔁 Duplicate check done · ' + cards.length + ' cards checked · ' + trimmed + ' removed · ' + retried + ' re-read' + (complete ? '' : ' · (long scrolling list: removal skipped)'));
                } catch (e) { Con.say('warn', '⚠️ Duplicate check skipped: ' + e.message); }
            },            hasBase: function(key) {
                var hit = false;
                Store.recs.forEach(function(r, k) { if (k === key || k.indexOf(key + '|c:') === 0) hit = true; });
                return hit;
            },
            twin: function(wid) {
                var hit = null;
                Store.recs.forEach(function(r) { if (!hit && r._wid === wid) hit = r; });
                return hit;
            },
            add: function(key, rec, opt) {
                opt = opt || {};
                rec._key = key; rec._sig = rec._sig || Store.sigs[key] || ''; rec._pos = rec._pos || Store.poss[key] || null; rec._fp = rec._fp || Store.fps[key] || ''; if (Store.unconf[key]) rec._unconf = true; rec._order = ++Store.order; rec._cats = rec._cats || []; rec._promoCats = rec._promoCats || [];
                Store.recs.set(key, rec);
                if (opt.node) Store.nodes.set(key, opt.node);
                Store.pending.delete(key); Store.pending.delete(key.split('|c:')[0]);
                if (opt.category) Store.category(key, opt.category, opt.multi);
                Con.track(opt.category);
                Con.item(rec, opt.category);
                Ckpt.tick();
                return rec;
            },
            // Promo first, real later -> real wins. Multi-category was removed: a row never carries two categories.
            category: function(key, cat, multi) {
                var rec = Store.recs.get(key);
                cat = Txt.clean(Array.from(new Set(Txt.lines(cat))).join(' ')); // "Sałatki\nSałatki" -> "Sałatki"
                if (!rec || !cat || cat === 'General') return false;
                var promo = Promo.isPromo(cat), list = promo ? rec._promoCats : rec._cats;
                // One category per row, exactly as shown in the source. The same product in another category is another row.
                if (list.length) return true;
                list.push(cat);
                return true;
            },
            promoSeen: function(key, seed, cat) {
                if (key && !Store.hasBase(key) && !(seed && seed.name && Store.hasName(seed.name)) && !Store.pending.has(key)) {
                    Store.pending.set(key, { name: seed && seed.name, cat: cat });
                    Con.say('skip', '🛡️ CHECK · "' + cat + '" is a promo section, not a real category → "' + (seed && seed.name) + '" will only be filed under its real category');
                }
            },
            finalize: function() {
                var list = Array.from(Store.recs.values()).sort(function(a, b) { return a._order - b._order; });
                var out = [];
                list.forEach(function(r) {
                    var real = r._cats || [], promo = r._promoCats || [];
                    r.cat = real.length ? real.join(IRIS.MULTI_CATEGORY_JOIN) : (promo.length ? promo.join(IRIS.MULTI_CATEGORY_JOIN) : 'General');
                    if (!real.length && promo.length && IRIS.PROMO_ONLY_POLICY === 'drop') { QA.promoOnly.push(r.name + ' [' + r.cat + ']'); return; }
                    if (!real.length && promo.length) r._promoOnly = true;
                    out.push(r);
                });
                Store.pending.forEach(function(p) { QA.promoOnly.push((p.name || '?') + ' [' + (p.cat || 'promo') + ']'); });
                Con.closeCat();
                Con.say('info', '📊 Collected ' + out.length + ' product(s) · ' + QA.promoOnly.length + ' promo-only item(s) dropped (they only existed in promo sections)');
                return out;
            }
        };

        var Ckpt = {
            KEY: 'iris_ckpt_v3_' + (location.hostname + location.pathname).replace(/[^a-z0-9]/gi, '_'),
            n: 0, last: 0, warned: false,
            strip: function(r) { var c = Object.assign({}, r); delete c.node; return c; },
            tick: function() {
                Ckpt.n++;
                if (Ckpt.n % IRIS.CHECKPOINT_EVERY_N === 0 || Date.now() - Ckpt.last > IRIS.CHECKPOINT_EVERY_MS) Ckpt.save();
            },
            save: function() {
                try {
                    sessionStorage.setItem(Ckpt.KEY, JSON.stringify({ v: 3, t: Date.now(), order: Store.order, recs: Array.from(Store.recs.values()).map(Ckpt.strip) }));
                    Ckpt.last = Date.now();
                } catch (e) { if (!Ckpt.warned) { Ckpt.warned = true; console.warn('⚠️ Checkpoint save warning:', e); } }
            },
            restore: function() {
                try {
                    var d = JSON.parse(sessionStorage.getItem(Ckpt.KEY) || 'null');
                    if (!d || d.v !== 3 || !Array.isArray(d.recs) || Date.now() - d.t > 6 * 3600 * 1000) return 0;
                    d.recs.forEach(function(r) { r._trust = r._trust || {}; r._prov = r._prov || {}; r._restored = true; Store.recs.set(r._key, r); });
                    Store.order = Math.max(Store.order, d.order || 0);
                    if (d.recs.length) Iris.log('♻️ Recovered ' + d.recs.length + ' items from memory! Resuming...', 'warn');
                    return d.recs.length;
                } catch (e) { return 0; }
            },
            clear: function() { try { sessionStorage.removeItem(Ckpt.KEY); sessionStorage.removeItem('iris_glovo_backup'); } catch (e) {} }
        };
        window.addEventListener('pagehide', function() { Ckpt.save(); });

        // =============================================================================
        // 9. PACING (adaptive, exponential cooldown on 429/503) + NETWORK HUB (one patch)
        // =============================================================================
        var Pace = {
            p: { base: 0, jitter: 0, burstEvery: 0, burstMin: 0, burstMax: 0 }, mult: 1, strikes: 0, lastStrike: 0, coolUntil: 0, count: 0,
            set: function(p) { Pace.p = Object.assign({ base: 0, jitter: 0, burstEvery: 0, burstMin: 0, burstMax: 0 }, p || {}); },
            status: function(code) {
                if (code === 429 || code === 503) {
                    Con.say('warn', '🚦 SLOW DOWN · The website says we are going too fast (HTTP ' + code + ') → scraping ' + Math.min(Pace.mult * 1.5, 4).toFixed(1) + '× slower to stay polite (warning ' + (Pace.strikes + 1) + ')');
                    Pace.strikes++; Pace.lastStrike = Date.now();
                    Pace.mult = Math.min(Pace.mult * 1.5, 4);
                    Pace.coolUntil = Date.now() + Math.min(20000 * Math.pow(2, Pace.strikes - 1), 120000);
                } else if (code >= 200 && code < 300) {
                    Pace.mult = Math.max(1, Pace.mult * 0.97);
                    if (Pace.strikes && Date.now() - Pace.lastStrike > 60000) Pace.strikes--;
                }
            },
            between: async function() {
                Pace.count++;
                if (Date.now() < Pace.coolUntil) {
                    var ms = Pace.coolUntil - Date.now();
                    Iris.log('🚨 Firewall hit (429/503). Cooling down ' + Math.round(ms / 1000) + 's...', 'warn');
                    await wait(ms);
                }
                var d = (Pace.p.base + Math.random() * Pace.p.jitter) * Pace.mult;
                if (d > 0) await wait(d);
                if (Pace.p.burstEvery && Pace.count % Pace.p.burstEvery === 0) {
                    Iris.log('Anti-Bot Pause: Simulating human reading...', 'info');
                    await wait(Pace.p.burstMin + Math.random() * (Pace.p.burstMax - Pace.p.burstMin));
                }
            }
        };

        var Net = {
            hub: null, dbs: {}, recent: [],
            install: function() {
                var hub = window.__IRIS_NET_HUB__;
                if (!hub) {
                    hub = window.__IRIS_NET_HUB__ = { routes: [], statusFns: [] };
                    var emit = function(url, status, getJson) {
                        hub.statusFns.forEach(function(fn) { try { fn(status, url); } catch (e) {} });
                        var routes = hub.routes.filter(function(r) { try { return r.test(url); } catch (e) { return false; } });
                        if (!routes.length) return;
                        Promise.resolve().then(getJson).then(function(json) {
                            if (!json) return;
                            routes.forEach(function(r) { try { r.handle(json, url); } catch (e) { console.warn('[IRIS Net] route ' + r.name, e); } });
                        }).catch(function() {});
                    };
                    var origFetch = window.fetch;
                    window.fetch = async function() {
                        var input = arguments[0];
                        var url = typeof input === 'string' ? input : (input && input.url) || String(input || '');
                        var res = await origFetch.apply(this, arguments);
                        try { emit(url, res.status, function() { return res.clone().json(); }); } catch (e) {}
                        return res;
                    };
                    var origOpen = XMLHttpRequest.prototype.open;
                    XMLHttpRequest.prototype.open = function(method, url) {
                        var xhr = this, u = String(url || '');
                        xhr.addEventListener('load', function() {
                            emit(u, xhr.status, function() {
                                try { return xhr.responseType === 'json' ? xhr.response : JSON.parse(xhr.responseText); } catch (e) { return null; }
                            });
                        });
                        return origOpen.apply(this, arguments);
                    };
                }
                hub.routes.length = 0;
                hub.statusFns.length = 0;
                hub.statusFns.push(Pace.status);
                Net.hub = hub;
            },
            route: function(name, test, handle) { Net.hub.routes.push({ name: name, test: test, handle: handle }); Net.db(name); },
            db: function(name) { return Net.dbs[name] || (Net.dbs[name] = new Map()); },
            // entry: { ids: [], names: [], data: normalizedProduct }
            index: function(name, entry) {
                if (!entry || !entry.data) return;
                var db = Net.db(name);
                entry.t = Date.now(); entry.route = name;
                (entry.ids || []).forEach(function(id) { if (id !== undefined && id !== null && id !== '') db.set('id:' + String(id), entry); });
                (entry.names || []).forEach(function(n) { var k = Txt.key(n); if (k) db.set('n:' + k, entry); });
                Net.recent.push(entry);
                if (Net.recent.length > 300) Net.recent.shift();
                Con.say('plain', '📦 DATA SOURCE · Website API: intercepted ' + name + ' product data for "' + String((entry.names && entry.names[0]) || (entry.data && entry.data.name) || '?').substring(0, 40) + '"' + (IRIS.CONSOLE_MODE === 'debug' ? ' (ID: ' + ((entry.ids && entry.ids[0]) || '-') + ')' : ''));
            },
            lookup: function(name, ids, itemName) {
                var db = Net.db(name);
                for (var i = 0; ids && i < ids.length; i++) { if (ids[i] && db.has('id:' + ids[i])) return db.get('id:' + ids[i]); }
                var k = Txt.key(itemName);
                return k && db.has('n:' + k) ? db.get('n:' + k) : null;
            },
            compatible: function(entry, name) {
                var k = Txt.key(name);
                if (!k) return false;
                var keys = (entry.names || []).map(Txt.key).filter(Boolean);
                if (keys.indexOf(k) > -1) return true;
                // Fuzzy prefix match is only a fallback for truncated names; never accept a payload that is exactly
                // ANOTHER known item ("Coca Cola" vs "Coca Cola Light").
                return keys.some(function(e) {
                    if (Store.known.has(e) && e !== k) return false;
                    return e.indexOf(k.slice(0, 6)) === 0 || k.indexOf(e.slice(0, 6)) === 0;
                });
            },
            // Exact id/name first; otherwise accept the ONLY payload that arrived after our click and whose
            // name is compatible (temporal correlation) - replaces "latest intercept" and "last key" guessing.
            waitFor: async function(name, o) {
                var res = await Net._waitFor(name, o);
                if (res) Con.say('ok', '✅ "' + String(o.name || '?').substring(0, 40) + '" → matched to its ' + name + ' API record (' + ((res.entry.data && res.entry.data.options && res.entry.data.options.length) || 0) + ' option(s)). Reading from the API = most accurate');
                else Con.say('warn', '🐢 "' + String(o.name || '?').substring(0, 40) + '" → no ' + name + ' API record found, reading the visible text on the page instead (slower, less exact)');
                return res;
            },
            _waitFor: async function(name, o) {
                var t0 = Date.now(), timeout = o.timeoutMs || 2400;
                while (true) {
                    var hit = Net.lookup(name, o.ids, o.name);
                    // KERNEL PORT: with o.requireOptions an empty catalogue stub (seen before the click) is not accepted;
                    // we keep waiting for the full payload that carries the customization groups.
                    // A payload that states "this item has NO customizations" (optionsKnownEmpty) is complete too, but only when it arrived
                    // AFTER the click: an older stub (e.g. from a suggestions block) may lack the description.
                    var hitHasOptions = hit && hit.data && ((hit.data.options && hit.data.options.length > 0) || (hit.data.optionsKnownEmpty && hit.t >= o.since));
                    if (hit && (o.requireOptions ? hitHasOptions : hit.t >= (o.minT || 0))) return { entry: hit, how: 'exact' };
                    var fresh = Net.recent.filter(function(e) { return e.route === name && e.t >= o.since; });
                    var freshWithOptions = fresh.filter(function(e) { return !o.requireOptions || (e.data && ((e.data.options && e.data.options.length > 0) || e.data.optionsKnownEmpty)); });
                    if (freshWithOptions.length === 1 && Net.compatible(freshWithOptions[0], o.name)) return { entry: freshWithOptions[0], how: 'temporal' };
                    if (Date.now() - t0 >= timeout || (o.stopWhen && o.stopWhen(Date.now() - t0))) break;
                    await wait(30);
                }
                var cached = Net.lookup(name, o.ids, o.name);
                if (cached && (!o.requireOptions || (cached.data && ((cached.data.options && cached.data.options.length > 0) || (cached.data.optionsKnownEmpty && cached.t >= o.since))))) return { entry: cached, how: 'cache' };
                return null;
            }
        };

        // =============================================================================
        // 10. MODAL CONTROLLER (open -> identity check -> close) + CRAWLER + SECTIONS
        // =============================================================================
        var Modal = {
            find: function(sel) {
                var list = Dom.qa(document, sel).filter(function(m) { return m.offsetHeight > 0 && getComputedStyle(m).opacity !== '0'; });
                // A loose selector (e.g. [class*="ProductDetailsModal_modalContent"]) also matches inner sections of ONE modal, such as the
                // "Customers also bought" carousel block. Keep only the outermost matches, so the modal is the whole dialog, not its last section.
                list = list.filter(function(m) { return !list.some(function(o) { return o !== m && o.contains(m); }); });
                return list.length ? list[list.length - 1] : null;
            },
            loading: function(m) { return !!Dom.q(m, '[class*="skeleton"], [class*="Skeleton"], [class*="shimmer"], [class*="Loader"], [class*="loader"], [data-testid*="loading"]'); },
            title: function(m, titleSel) {
                var h = (titleSel && Dom.q(m, titleSel)) || Dom.q(m, 'h1, h2, h3, [class*="ProductHeader_title"], [class*="title"], [class*="heading"], [data-qa="item-name"]');
                return Dom.text(h);
            },
            matches: function(m, expect, titleSel) {
                if (!expect) return true;
                var t = Modal.title(m, titleSel);
                if (!t || /^(detalii|details|informa[tț]ii|product info|informazioni)/i.test(t)) return true;
                var a = Txt.key(t), b = Txt.key(expect);
                if (a === b) return true;
                if (Store.known.has(a)) return false; // modal is another known item, not a truncated title of this one
                return Txt.sameStart(a, b, 6) || a.indexOf(b.slice(0, 10)) > -1 || b.indexOf(a.slice(0, 10)) > -1;
            },
            // Waits for a modal that was ALREADY triggered; verifies it belongs to `expect` (anti data-bleed)
            await: async function(o) {
                var t0 = Date.now(), m = null;
                while (Date.now() - t0 < (o.timeoutMs || 1500)) { m = Modal.find(o.modalSel); if (m) break; await wait(80); }
                if (!m) return null;
                var t1 = Date.now();
                while (Date.now() - t1 < (o.settleMs || 2500) && (Modal.loading(m) || !Modal.matches(m, o.expect, o.titleSel))) {
                    await wait(80);
                    m = Modal.find(o.modalSel) || m;
                }
                if (!Modal.matches(m, o.expect, o.titleSel)) {
                    QA.modalFailures.push((o.expect || '?') + ' -> modal showed "' + Modal.title(m, o.titleSel) + '"');
                    Story.add('Modal_Identity_Mismatch', 'All', o.expect, 'Modal belonged to another item; skipped to avoid data bleed.');
                    return null;
                }
                if (o.expect) Con.say('plain', '🛡️ CHECK · Popup opened for the right product ("' + String(Modal.title(m, o.titleSel) || o.expect).substring(0, 40) + '") ✔');
                return m;
            },
            // Click ladder: configured target first, then deterministic alternatives; remembers the winner
            open: async function(o) {
                if (Modal.find(o.modalSel)) await Modal.close(o);
                var targets = [o.target].concat(o.retargets || []).filter(function(t, i, arr) { return t && arr.indexOf(t) === i; });
                for (var i = 0; i < targets.length; i++) {
                    Dom.click(targets[i], o.human);
                    var m = await Modal.await(o);
                    if (m) { if (i > 0 && o.onRetarget) o.onRetarget(targets[i]); return m; }
                    if (Modal.find(o.modalSel)) { await Modal.close(o); return null; }
                }
                return null;
            },
            close: async function(o) {
                var m = Modal.find(o.modalSel);
                if (!m) return true;
                var btn = (o.closeSel && (Dom.q(m, o.closeSel) || Dom.q(document, o.closeSel))) ||
                    Dom.q(m, 'button[aria-label*="Close" i], button[aria-label*="Închide"], button[aria-label*="Затвори"], button[aria-label*="Zavřít"], [data-test-id*="close"], button[class*="close"]');
                if (btn) Dom.click(btn); else Dom.esc();
                var t0 = Date.now(), n = 0;
                while (Modal.find(o.modalSel) && Date.now() - t0 < (o.closeTimeoutMs || 2500)) {
                    await wait(100);
                    if (++n % 6 === 0) Dom.esc();
                }
                var gone = !Modal.find(o.modalSel);
                if (gone) await wait(o.graceMs == null ? 220 : o.graceMs);
                return gone;
            }
        };

        var Crawl = {
            els: null,
            scrollers: function() {
                if (!Crawl.els) {
                    Crawl.els = Dom.qa(document, 'main, section, div').filter(function(d) {
                        return !d.closest('#iris-widget') && d.scrollHeight > d.clientHeight + 50 && d.clientHeight > window.innerHeight * 0.4 && /(auto|scroll|overlay)/.test(getComputedStyle(d).overflowY);
                    }).slice(0, 4);
                }
                return Crawl.els;
            },
            reset: function() { Crawl.els = null; },
            position: function() { return window.scrollY + Crawl.scrollers().reduce(function(s, d) { return s + d.scrollTop; }, 0); },
            scrollBy: function(dy) { window.scrollBy(0, dy); Crawl.scrollers().forEach(function(d) { d.scrollTop += dy; }); },
            // Generic virtualized-list loop: process visible cards, scroll, stop when nothing new + not moving
            run: async function(o) {
                var idle = 0, since = Store.order;
                while (!Iris.stop) {
                    var cards = o.cards(), anyNew = false;
                    for (var i = 0; i < cards.length && !Iris.stop; i++) {
                        if ((await o.handle(cards[i])) === 'new') anyNew = true;
                    }
                    if (anyNew) { idle = 0; continue; }
                    var before = Crawl.position();
                    Crawl.scrollBy(window.innerHeight * (o.step || 0.6));
                    await wait(o.settleMs || 500);
                    idle++;
                    var moved = Crawl.position() - before > 5;
                    if (!moved && idle > (o.bottomIdle || 3)) break;
                    if (idle > (o.idleMax || 8)) break;
                }
                // Verify identical-looking cards against what the page really contains (never drops a confirmed card)
                if (!Iris.stop) await Store.reconcile(o.cards(), o.handle, since);
            }
        };

        // Category resolver generalized from the Glovo section resolver: builds competing "section plans"
        // and keeps the one that best partitions the cards. Document order only (no layout reads).
        var Sections = {
            cache: null,
            resolve: function(o) {
                var cfgKey = JSON.stringify(o);
                var cards = Dom.qa(document, o.cardSel);
                if (Sections.cache && Sections.cache.cfgKey === cfgKey && Sections.cache.count === cards.length && Date.now() - Sections.cache.t < 1500) return Sections.cache.plan;
                var chromeSel = o.chromeSel || 'aside, nav, [role="tablist"], [role="dialog"], header';
                var inChrome = function(el) { try { return !!(el.closest(chromeSel) || (o.modalSel && el.closest(o.modalSel))); } catch (e) { return false; } };
                var inCard = function(el) { try { return !!el.closest(o.cardSel); } catch (e) { return false; } };
                var all = cards.filter(function(c) { return !inChrome(c); });
                var heads = Dom.sortDoc(Dom.qa(document, o.headSel).filter(function(h) { return !inCard(h) && !inChrome(h) && Dom.text(h).length > 1; }));
                var plans = [];
                var ownerPlan = function(key, secs, bonus) {
                    var owner = new Map(), depth = function(el) { var d = 0; while (el && el.parentElement) { d++; el = el.parentElement; } return d; };
                    secs.forEach(function(s) { s._d = depth(s.el); });
                    all.forEach(function(c) {
                        var best = null;
                        secs.forEach(function(s) { if (s.el.contains(c) && (!best || s._d > best._d)) best = s; });
                        if (best) owner.set(c, best);
                    });
                    plans.push({ key: key, owner: owner, sections: secs, bonus: bonus });
                };
                if (o.sidebarSel) {
                    var a = [];
                    Dom.qa(document, o.sidebarSel).forEach(function(li) {
                        var slug = (li.getAttribute('data-testid') || '').replace('list-item-', '');
                        var el = slug ? document.getElementById(slug) : null;
                        var name = Dom.text(li.querySelector('h3, h2, span, p') || li);
                        if (el && !inChrome(el) && name) a.push({ id: li.getAttribute('data-testid'), name: name, el: el });
                    });
                    if (a.length) ownerPlan('A:sidebar-slug', a, 0.3);
                }
                if (o.containerSel) {
                    var cands = Dom.qa(document, o.containerSel).filter(function(e) { return !inChrome(e); }).map(function(e) {
                        var hs = heads.filter(function(h) { return e.contains(h); });
                        var names = new Set(hs.map(function(h) { return Txt.key(Dom.text(h)); }));
                        return { el: e, id: e.id || '', name: hs.length ? Dom.text(hs[0]) : '', single: names.size === 1 };
                    }).filter(function(c) { return c.single && c.name; });
                    var b = cands.filter(function(c) { return !cands.some(function(x) { return x !== c && c.el.contains(x.el); }); });
                    if (b.length) ownerPlan('B:containers', b, 0.2);
                }
                var cOwner = new Map(), cSecs = [], nodes = Dom.sortDoc(heads.concat(all)), cur = null;
                nodes.forEach(function(n) {
                    if (heads.indexOf(n) > -1) { cur = { name: Dom.text(n), el: n }; cSecs.push(cur); }
                    else if (cur) cOwner.set(n, cur);
                });
                plans.push({ key: 'C:headings', owner: cOwner, sections: cSecs, bonus: 0 });
                plans.forEach(function(p) {
                    var live = new Set(); p.owner.forEach(function(s) { live.add(s); });
                    p.coverage = all.length ? p.owner.size / all.length : 0;
                    p.score = live.size * p.coverage + (live.size ? p.bonus : 0);
                });
                var best = plans.reduce(function(x, p) { return p.score > x.score ? p : x; }, plans[plans.length - 1]);
                best.heads = heads;
                Sections.cache = { cfgKey: cfgKey, count: cards.length, t: Date.now(), plan: best };
                return best;
            },
            categoryOf: function(card, o) {
                var plan = Sections.resolve(o), s = plan.owner.get(card);
                if (s) return s.name;
                var last = null;
                for (var i = 0; i < plan.heads.length; i++) { if (Dom.follows(plan.heads[i], card)) last = plan.heads[i]; else break; }
                return last ? Dom.text(last) : null;
            },
            cardsOf: function(name, id, o) {
                var plan = Sections.resolve(o), want = Txt.key(name), out = [];
                plan.owner.forEach(function(s, c) { if ((id && s.id === id) || (want && Txt.key(s.name) === want)) out.push(c); });
                return Dom.sortDoc(out);
            }
        };

        // =============================================================================
        // 11. OPTIONS (DOM discovery + finalization)
        // =============================================================================
        var Opt = {
            isCrossSell: function(el) {
                if (!el) return false;
                if (el.closest('[data-testid*="cross-sell"], [class*="cross-sell"], [data-testid*="recommendation"]')) return true;
                var box = el.closest('fieldset, section, div');
                var t = box ? Dom.text(Dom.q(box, 'legend, h3, h4, [data-testid*="title"]')) : '';
                if (CROSS_SELL_RE.test(t)) return true;
                // An element belongs to the nearest heading ABOVE it in the modal: if that heading is a "suggestions" title, it is cross-sell
                var scope = el.closest('[role="dialog"], [aria-modal="true"], dialog');
                if (scope) {
                    var last = null;
                    Dom.qa(scope, 'legend, h2, h3, h4, [data-testid*="title"]').forEach(function(h) {
                        if (h !== el && !h.contains(el) && !el.contains(h) && Dom.follows(h, el)) last = h;
                    });
                    if (last && CROSS_SELL_RE.test(Dom.text(last))) return true;
                }
                return false;
            },
            constraintsFor: function(title, node) {
                var steppers = !!Dom.q(node, 'button[aria-label*="add" i], button[aria-label*="remove" i], [class*="stepper"], [class*="counter"], [class*="quantity"], input[type="number"]');
                var radios = !!Dom.q(node, 'input[type="radio"], [role="radio"]');
                return OptCore.parseConstraints(title, steppers, radios);
            },
            pack: function(group, name, price, c) {
                var o = { group: group, name: name, price: price };
                if (c) { o.group_type = c.type; o.group_min = c.min; o.group_max = c.max; o.group_each_max = c.eachMax; }
                return o;
            },
            // Universal option discovery (ported autoDiscoverOptions, constraint-aware)
            discover: function(modal) {
                if (!modal) return [];
                var options = [];
                var groups = Dom.qa(modal, 'fieldset, [data-testid*="option-group"], [data-test-id*="product-option-group" i], [class*="product-option-group" i], [class*="CustomizationTitle"], div:has(> input)');
                groups.forEach(function(g) {
                    if (Opt.isCrossSell(g)) return;
                    // Ignore checkout bottom-bars, quantity steppers, and add-to-cart containers
                    if (g.closest('[data-test-id*="stepper" i], [class*="stepper" i], [data-test-id*="action-bar" i], [class*="action-bar" i], [data-test-id*="order-button" i]')) return;
                    
                    var title = Dom.text(Dom.q(g, 'legend, h3, h4, [data-test-id*="option-group-name"], [class*="title"], [class*="header"]')) || 'General Options';
                    var c = Opt.constraintsFor(title, g);
                    Dom.qa(g, 'input[type="radio"], input[type="checkbox"], label').forEach(function(input) {
                        // The item's own quantity stepper ("Count 1", "Număr 1") is UI chrome, not a customization option
                        if (input.closest('[data-test-id*="stepper" i], [class*="stepper" i], [data-stepper], [aria-label*="count" i], [aria-label*="număr" i], [aria-label*="numar" i], [aria-label*="cantitate" i], [data-test-id*="action-bar" i]')) return;
                        var box = input.closest('label') || input.parentElement;
                        var raw = Dom.text(box);
                        if (raw.length < 2 || QTY_NAME_RE.test(raw)) return;
                        var p = Price.parse(raw);
                        var name = Txt.clean(p && Price.CURRENCY_RE.test(raw) ? raw.replace(p.raw, '').replace(Price.CURRENCY_RE, '') : raw).replace(/^[+\-\s]+/, '').trim();
                        if (name.length > 1 && !/^\d+$/.test(name)) options.push(Opt.pack(title, name, p && Price.CURRENCY_RE.test(raw) ? Price.format(p.amount) : '0', c));
                    });
                });
                if (options.length) return Opt.dedupe(options);
                // Fallback: leaf price nodes
                var mainTitle = Txt.key(Modal.title(modal));
                Dom.qa(modal, '*').forEach(function(n) {
                    if (n.children.length || Opt.isCrossSell(n)) return;
                    var t = Dom.text(n);
                    if (!/^[+]*\s*\d+[.,]\d+\s*\S{0,4}$/.test(t) || !Price.CURRENCY_RE.test(t)) return;
                    if (n.closest('button') && !n.closest('ul, li, fieldset')) return;
                    // Product tiles / carousels are links to OTHER items, not choices of this one
                    if (n.closest('a[href], [class*="carousel" i], [data-testid*="carousel"], [aria-roledescription="carousel"]')) return;
                    var parent = n.parentElement;
                    var name = Txt.clean(Dom.text(parent).replace(t, '')).replace(/^[+\-\s]+/, '');
                    if (!name || name.length < 2 || /^\d+$/.test(name) || Txt.key(name) === mainTitle || RATING_NAME_RE.test(name)) return;
                    var hdr = parent.closest('div, fieldset');
                    var title = Dom.text(hdr && Dom.q(hdr, 'h3, h4, legend')) || 'Discovered Options';
                    options.push(Opt.pack(title, name, Price.normalize(t), Opt.constraintsFor(title, parent)));
                });
                return Opt.dedupe(options);
            },
            dedupe: function(arr) {
                var m = new Map();
                arr.forEach(function(o) { var k = (o.group || '') + '___' + String(o.name || '').toLowerCase() + '___' + (o.price || ''); if (!m.has(k)) m.set(k, o); });
                return Array.from(m.values());
            },
            // Non-destructive cleanup: drops only exact mirrors of the product / cross-sells / junk
            finalize: function(options, rec) {
                if (!Array.isArray(options)) return [];
                var pKey = Txt.key(rec.name), dKey = Txt.key(rec.desc), lastGood = 'Options';
                var out = options.filter(function(o) { return o && o.name; }).map(function(o) {
                    var g = Txt.clean(o.group || 'Options');
                    if (Price.looksLikeOnlyPrice(g) || /^\d+[.,]\d+$/.test(g)) g = lastGood; else lastGood = g;
                    var c = Object.assign({}, o, { group: g, name: Txt.clean(o.name), price: o.price === '' || o.price == null ? '0' : Price.normalize(o.price) });
                    return c;
                }).filter(function(o) {
                    var k = Txt.key(o.name);
                    if (o.name.length < 2 || /^\d+$/.test(o.name) || PRICE_HISTORY_RE.test(o.name) || QTY_NAME_RE.test(o.name) || RATING_NAME_RE.test(o.name)) return false;
                    if (k && (k === pKey || (dKey && k === dKey))) return false;
                    if (CROSS_SELL_RE.test(o.group)) return false;
                    return true;
                });
                return Opt.dedupe(out);
            }
        };

        // =============================================================================
        // 12. AI GATEWAY (Gemma 4 / Gemini Nano: direct warm-clone or extension bridge)
        //     Text-only & crash-safe, verified, budgeted, correlated, schema-enforced
        // =============================================================================
        var AI = {
            mode: 'off', modelName: 'Offline', tier: 'off', contextWindow: 0,
            hasClone: false, hasMeasureContextUsage: false, hasSchema: false, schemaDisabled: false, warmMs: 0,
            baseSession: null, calls: 0, errors: 0, cache: new Map(), queue: Promise.resolve(),
            SYSTEM: "You are an expert Data Engineer and DOM Parser. Analyze clean HTML snippets and extract requested menu parameters strictly. CRITICAL RULE: NEVER extract cross-sells, up-sells, or suggested items. Never invent values. Output only raw clean values or minified JSON.",
            lm: function() {
                if (typeof LanguageModel !== 'undefined') return { api: LanguageModel, style: 'modern' };
                if (window.LanguageModel) return { api: window.LanguageModel, style: 'modern' };
                if (window.ai && window.ai.languageModel) return { api: window.ai.languageModel, style: 'legacy' };
                if (window._irisAiModelEngine) return { api: window._irisAiModelEngine, style: 'legacy' };
                return { api: null, style: 'none' };
            },
            // Sacred contract: IRIS_TRIGGER_EXTENSION_HEAL -> IRIS_EXTENSION_HEAL_RESPONSE, matched by token ONLY
            bridge: function(prompt, field, timeoutMs) {
                return new Promise(function(resolve) {
                    var token = "ai_" + Date.now() + "_" + Math.random();
                    var handler = function(e) {
                        if (e.data && e.data.type === "IRIS_EXTENSION_HEAL_RESPONSE" && e.data.token === token) {
                            window.removeEventListener("message", handler);
                            clearTimeout(timer);
                            resolve(e.data.value);
                        }
                    };
                    var timer = setTimeout(function() { window.removeEventListener("message", handler); resolve(null); }, timeoutMs || IRIS.AI_TIMEOUT_MS);
                    window.addEventListener("message", handler);
                    var payload = { type: "IRIS_TRIGGER_EXTENSION_HEAL", field: field, html: prompt, token: token };
                    window.postMessage(payload, "*");
                    if (window.top && window.top !== window) { try { window.top.postMessage(payload, "*"); } catch (e) {} }
                });
            },
            dispose: function() {
                if (AI.baseSession && typeof AI.baseSession.destroy === 'function') {
                    try { AI.baseSession.destroy(); } catch (e) {}
                }
                AI.baseSession = null;
            },
            // ACTIVE only when a model really answers (the extension ping alone returns ACTIVE even without a model)
            probe: async function() {
                var info = AI.lm(), lm = info.api, apiStyle = info.style;
                if (lm && typeof lm.create === 'function') {
                    try {
                        var textOut = [{ type: 'text', languages: ['en'] }];
                        var a = 'unavailable';
                        if (typeof lm.availability === 'function') {
                            try { a = await lm.availability({ expectedOutputs: textOut }); }
                            catch (ae) { a = await lm.availability(); }
                        } else if (typeof lm.capabilities === 'function') {
                            a = (await lm.capabilities()).available;
                        }
                        if (a && a !== 'no' && a !== 'unavailable') {
                            var t0 = performance.now();
                            var sess = null;
                            try {
                                sess = await lm.create({ initialPrompts: [{ role: 'system', content: AI.SYSTEM }], expectedOutputs: textOut });
                            } catch (e1) {
                                try { sess = await lm.create({ systemPrompt: AI.SYSTEM, expectedOutputs: textOut }); }
                                catch (e2) { sess = await lm.create({ systemPrompt: AI.SYSTEM }); }
                            }
                            AI.baseSession = sess;
                            AI.contextWindow = Number(sess.contextWindow || sess.inputQuota || sess.maxTokens || 0);
                            AI.hasClone = typeof sess.clone === 'function';
                            AI.hasMeasureContextUsage = typeof sess.measureContextUsage === 'function';
                            AI.hasSchema = apiStyle === 'modern';
                            AI.warmMs = Math.round(performance.now() - t0);
                            var isGemma4 = apiStyle === 'modern' && (AI.contextWindow >= 8192 || AI.hasMeasureContextUsage);
                            AI.tier = isGemma4 ? 'gemma4' : 'nano';
                            AI.modelName = isGemma4 ? 'Gemma 4' : 'Gemini Nano';
                            AI.mode = 'direct';
                            return AI.mode;
                        }
                    } catch (e) {
                        Con.say('warn', '⚠️ AI ENGINE · built-in browser AI not reachable (' + (e && e.message ? e.message : e) + ') → trying the extension bridge');
                    }
                }
                var ping = await AI.bridge("DIAGNOSTIC_PING", "IRIS_DIAGNOSTIC_PING", IRIS.AI_PROBE_TIMEOUT_MS);
                if (ping === "ACTIVE" || ping === true || ping === "OK") {
                    var proof = await AI.bridge("Reply with the single word OK.", "IRIS_PROBE", 15000);
                    if (proof && typeof proof === 'string' && !/^ERROR/i.test(proof) && proof !== "INACTIVE") {
                        AI.mode = 'bridge';
                        AI.tier = 'nano';
                        AI.modelName = 'Gemini Nano';
                        AI.contextWindow = 4096;
                    }
                }
                return AI.mode;
            },
            raw: async function(prompt, field, opts) {
                opts = opts || {};
                var t0 = performance.now();
                if (AI.mode === 'direct') {
                    var session = null, shouldDestroy = false, abortTimer = null;
                    var controller = (typeof AbortController !== 'undefined') ? new AbortController() : null;
                    if (controller && opts.timeoutMs > 0) {
                        abortTimer = setTimeout(function() { try { controller.abort(); } catch (e) {} }, opts.timeoutMs);
                    }
                    try {
                        if (AI.baseSession && AI.hasClone) {
                            session = await AI.baseSession.clone();
                            shouldDestroy = true;
                        } else if (AI.baseSession) {
                            session = AI.baseSession;
                        } else {
                            var lm = AI.lm().api;
                            try { session = await lm.create({ initialPrompts: [{ role: 'system', content: AI.SYSTEM }], expectedOutputs: [{ type: 'text', languages: ['en'] }] }); }
                            catch (e) { session = await lm.create({ systemPrompt: AI.SYSTEM }); }
                            shouldDestroy = true;
                        }
                        var estTokens = null;
                        var useSchema = !!(opts.schema && AI.hasSchema && !AI.schemaDisabled && !opts.preferNativeJson);
                        if (typeof session.measureContextUsage === 'function') {
                            try {
                                estTokens = await session.measureContextUsage(prompt);
                            } catch (me) {}
                        }
                        var ans = null, schemaUsed = false;
                        var sigOpt = controller ? { signal: controller.signal } : {};
                        if (useSchema) {
                            try {
                                ans = await session.prompt(prompt, Object.assign({ responseConstraint: opts.schema }, sigOpt));
                                schemaUsed = true;
                            } catch (scErr) {
                                if (scErr && scErr.name === 'AbortError') throw scErr;
                                // Circuit-breaker: disable slow/failing responseConstraint for remaining calls and retry on a clean clone
                                AI.schemaDisabled = true;
                                Con.dbg('warn', '   🔬 AI schema fallback on "' + field + '" (' + (scErr && scErr.message ? scErr.message : scErr) + ') -> fast native JSON mode');
                                if (shouldDestroy && session && typeof session.destroy === 'function') { try { session.destroy(); } catch (e) {} }
                                session = (AI.baseSession && AI.hasClone) ? await AI.baseSession.clone() : AI.baseSession;
                                shouldDestroy = (session && session !== AI.baseSession);
                                ans = await session.prompt(prompt, sigOpt);
                            }
                        } else {
                            ans = await session.prompt(prompt, sigOpt);
                        }
                        return {
                            text: ans,
                            usage: Number(session.contextUsage || session.inputUsage || estTokens || 0),
                            schemaUsed: schemaUsed,
                            ms: Math.round(performance.now() - t0)
                        };
                    } finally {
                        if (abortTimer) clearTimeout(abortTimer);
                        if (shouldDestroy && session && typeof session.destroy === 'function') { try { session.destroy(); } catch (e) {} }
                    }
                }
                var bridged = await AI.bridge(prompt, field, opts.timeoutMs);
                return { text: bridged, usage: 0, schemaUsed: false, ms: Math.round(performance.now() - t0) };
            },
            ask: function(task, prompt, opts) {
                opts = opts || {};
                if (AI.mode === 'off' || AI.calls >= IRIS.AI_BUDGET) return Promise.resolve(null);
                var ck = Txt.hash(task + '|' + prompt);
                if (AI.cache.has(ck)) return Promise.resolve(AI.cache.get(ck));
                AI.calls++;
                var callNum = AI.calls;
                var timeoutMs = opts.timeoutMs || ((callNum === 1 && !AI.baseSession) ? IRIS.AI_COLD_TIMEOUT_MS : IRIS.AI_TIMEOUT_MS);
                var run = function() {
                    // Printed when the call really starts (calls are queued one at a time), so a viewer sees the AI "light up" live
                    var tl0 = Con.task(task, opts);
                    Con.say('ai', '🤖 AI WORKING (call ' + callNum + ' of ' + IRIS.AI_BUDGET + ') · ' + tl0.title + (opts.item ? ' · "' + String(opts.item).substring(0, 40) + '"' : '') + ' …');
                    var rawOpts = Object.assign({}, opts, { timeoutMs: timeoutMs });
                    return Promise.race([AI.raw(prompt, task, rawOpts), wait(timeoutMs + 1000).then(function() { return null; })]).then(function(res) {
                        var ans = res && typeof res === 'object' ? res.text : res;
                        if (!ans || typeof ans !== 'string' || /^ERROR/i.test(ans) || ans === 'INACTIVE' || Txt.isRefusal(ans)) throw new Error(String(ans || 'empty/timeout'));
                        AI.errors = 0;
                        var val = opts.json ? Txt.json(ans) : ans.replace(/```/g, '').trim();
                        AI.cache.set(ck, val);
                        AI.lastOk = true;
                        try { Con.aiBlock(callNum, task, opts, res && typeof res === 'object' ? res : null, val); } catch (ce) {}
                        return val;
                    }).catch(function(err) {
                        AI.errors++; AI.lastOk = false;
                        try { Con.aiBlock(callNum, task, opts, null, null, err.message); } catch (ce) {}
                        if (AI.errors >= IRIS.AI_MAX_CONSECUTIVE_ERRORS) { AI.mode = 'off'; Iris.log('🔴 AI switched OFF after repeated errors (' + err.message + ') → the rest of the run uses deterministic rules only', 'warn'); }
                        return null;
                    });
                };
                var p = AI.queue.then(run, run);
                AI.queue = p.then(function() {}, function() {});
                return p;
            }
        };

        var Prompts = {
            SCHEMAS: {
                calibrate: {
                    type: 'object',
                    properties: {
                        name: { type: 'string' },
                        price: { type: 'string' },
                        desc: { type: 'string' },
                        optionGroups: { type: 'integer' }
                    },
                    required: ['name', 'price', 'desc', 'optionGroups'],
                    additionalProperties: false
                },
                categorySelector: {
                    type: 'object',
                    properties: {
                        categorySelector: { type: 'string' }
                    },
                    required: ['categorySelector'],
                    additionalProperties: false
                },
                rescueBatch: {
                    type: 'object',
                    properties: {
                        recoveries: {
                            type: 'array',
                            items: {
                                type: 'object',
                                properties: {
                                    idx: { type: 'integer' },
                                    name: { type: 'string' },
                                    price: { type: 'string' },
                                    desc: { type: 'string' }
                                },
                                required: ['idx', 'name', 'price', 'desc'],
                                additionalProperties: false
                            }
                        }
                    },
                    required: ['recoveries'],
                    additionalProperties: false
                },
                reconJsonMap: {
                    type: 'object',
                    properties: {
                        found: { type: 'boolean' },
                        sourceId: { type: 'string' },
                        categoriesPath: { type: 'string' },
                        categoryNameKey: { type: 'string' },
                        itemsPath: { type: 'string' },
                        nameKey: { type: 'string' },
                        priceKey: { type: 'string' },
                        priceDivisor: { type: 'number' },
                        descKey: { type: 'string' },
                        imageKey: { type: 'string' },
                        optionGroupsKey: { type: 'string' },
                        optionGroupNameKey: { type: 'string' },
                        optionChoicesKey: { type: 'string' },
                        optionNameKey: { type: 'string' },
                        optionPriceKey: { type: 'string' }
                    },
                    required: ['found', 'sourceId', 'categoriesPath', 'categoryNameKey', 'itemsPath', 'nameKey', 'priceKey', 'priceDivisor', 'descKey', 'imageKey', 'optionGroupsKey', 'optionGroupNameKey', 'optionChoicesKey', 'optionNameKey', 'optionPriceKey'],
                    additionalProperties: false
                },
                reconDomRecipe: {
                    type: 'object',
                    properties: {
                        layout: { type: 'string', enum: ['cards', 'price_matrix'] },
                        cardSel: { type: 'string' },
                        nameSel: { type: 'string' },
                        priceSel: { type: 'string' },
                        descSel: { type: 'string' },
                        imageSel: { type: 'string' },
                        categoryHeadingSel: { type: 'string' },
                        clickTargetSel: { type: 'string' },
                        modalSel: { type: 'string' },
                        closeBtnSel: { type: 'string' },
                        priceColumns: { type: 'array', items: { type: 'string' } }
                    },
                    required: ['layout', 'cardSel', 'nameSel', 'priceSel', 'descSel', 'imageSel', 'categoryHeadingSel', 'clickTargetSel', 'modalSel', 'closeBtnSel', 'priceColumns'],
                    additionalProperties: false
                },
                reconNav: {
                    type: 'object',
                    properties: {
                        navType: { type: 'string', enum: ['single_page', 'tabs', 'load_more', 'category_subpages'] },
                        tabSelector: { type: 'string' },
                        loadMoreSelector: { type: 'string' },
                        categoryUrls: { type: 'array', items: { type: 'string' } }
                    },
                    required: ['navType', 'tabSelector', 'loadMoreSelector', 'categoryUrls'],
                    additionalProperties: false
                },
                reconModalOptions: {
                    type: 'object',
                    properties: {
                        hasOptions: { type: 'boolean' },
                        optionGroupSel: { type: 'string' },
                        groupTitleSel: { type: 'string' },
                        optionRowSel: { type: 'string' },
                        optionNameSel: { type: 'string' },
                        optionPriceSel: { type: 'string' },
                        pricingMode: { type: 'string', enum: ['delta', 'replacement'] },
                        sampleOptions: {
                            type: 'array',
                            items: {
                                type: 'object',
                                properties: {
                                    group: { type: 'string' },
                                    name: { type: 'string' },
                                    price: { type: 'string' },
                                    required: { type: 'boolean' },
                                    single: { type: 'boolean' }
                                },
                                required: ['group', 'name', 'price', 'required', 'single'],
                                additionalProperties: false
                            }
                        }
                    },
                    required: ['hasOptions', 'optionGroupSel', 'groupTitleSel', 'optionRowSel', 'optionNameSel', 'optionPriceSel', 'pricingMode', 'sampleOptions'],
                    additionalProperties: false
                },
                reconAgentStep: {
                    type: 'object',
                    properties: {
                        action: { type: 'string', enum: ['query_count', 'inspect_element', 'list_json_sources', 'peek_json', 'list_iframes', 'finish_dom', 'give_up'] },
                        css: { type: 'string' },
                        index: { type: 'integer' },
                        sourceId: { type: 'string' },
                        path: { type: 'string' },
                        cardSel: { type: 'string' },
                        nameSel: { type: 'string' },
                        priceSel: { type: 'string' },
                        descSel: { type: 'string' },
                        categoryHeadingSel: { type: 'string' },
                        reason: { type: 'string' }
                    },
                    required: ['action', 'css', 'index', 'sourceId', 'path', 'cardSel', 'nameSel', 'priceSel', 'descSel', 'categoryHeadingSel', 'reason'],
                    additionalProperties: false
                }
            },
            rescueBatch: function(entries) {
                return 'Task: Recover ONLY the requested missing fields for each menu item card below using ONLY text present in its own HTML snippet. Never invent text or borrow values from another item.\n' +
                    'Rules:\n' +
                    '- name: clean item title (no SKU codes, prices, or promo badges), or "" if not requested/not found.\n' +
                    '- price: regular base price, digits + decimal separator only (e.g. 7.50), or "" if not requested/not found.\n' +
                    '- desc: exact description/ingredients text, or "" if not requested/not found.\n' +
                    'Return ONLY minified JSON: {"recoveries":[{"idx":0,"name":"...","price":"...","desc":"..."}]}\n\n' +
                    entries.map(function(e) {
                        return '--- ITEM idx=' + e.idx + ' (missing: ' + e.missing.join(',') + ') ---\n' + e.html;
                    }).join('\n\n');
            },
            calibrate: function(html, draft) {
                return 'Task: You verify data extracted from ONE food-delivery menu item.\n' +
                    'Return ONLY minified JSON: {"name":"...","price":"...","desc":"...","optionGroups":0}\n' +
                    'Rules:\n' +
                    '- name: the item title exactly as written, without promo badges, discounts or ratings.\n' +
                    '- price: the regular base price exactly as written (digits + decimal separator). If two currencies appear, use the € one. "" if none.\n' +
                    '- desc: the item description exactly as written, "" if none. Never invent text.\n' +
                    '- optionGroups: number of customization groups (sizes, extras, sauces). Never count "frequently bought together" or other products.\n' +
                    'Draft: ' + JSON.stringify({ name: draft.name, price: draft.price, desc: String(draft.desc || '').substring(0, 120), optionGroups: new Set((draft.options || []).map(function(o) { return o.group; })).size }) + '\n' +
                    'HTML:\n' + html;
            },
            field: function(field, html) {
                var how = { name: 'the clean item name (no SKU codes, prices or badges)', price: 'the base price, digits and decimal separator only (e.g. 7.50)', desc: 'the description or ingredients list, exactly as written; empty if none' }[field];
                return 'Extract ' + how + ' from this menu item HTML.\n\n' + html + '\n\nOutput ONLY the value, nothing else.';
            },
            categorySelector: function(html) {
                return 'Task: Analyze this menu HTML. Identify the CSS selector that matches the SECTION CATEGORY TITLES of the menu (e.g. "PIZZA", "DESSERTS").\n' +
                    'CRITICAL: Do NOT select product names, top navigation links or buttons.\n' +
                    'Output ONLY minified JSON: {"categorySelector":"css_selector"}\n\nHTML:\n' + html;
            },
            reconJsonMap: function(sourcesSummary) {
                return 'Task: Inspect these collapsed JSON skeletons harvested from an unknown restaurant/store webpage (arrays show 1 sample item + count).\n' +
                    'If ANY source contains the store menu / product catalog (items with names and prices), set found=true and map the exact dot-separated paths.\n' +
                    'Rules:\n' +
                    '- If products are grouped inside categories: set categoriesPath (path to category array), categoryNameKey (e.g. "name"), and itemsPath (relative key inside each category, e.g. "items" or "products").\n' +
                    '- If products are in a single flat array: set categoriesPath="" and itemsPath to the root path of the product array, and categoryNameKey to the category field on each product (or "").\n' +
                    '- priceDivisor: set 100 if prices are in minor units (e.g. 1250 for 12.50), otherwise 1.\n' +
                    '- optionGroupsKey / optionGroupNameKey / optionChoicesKey / optionNameKey / optionPriceKey: fill if options/modifiers exist on each item, otherwise "".\n' +
                    '- If no source holds a product catalog, set found=false and empty strings for all paths.\n\n' +
                    'JSON Sources:\n' + sourcesSummary;
            },
            reconDomRecipe: function(clustersDigest) {
                return 'Task: Analyze these repeating DOM clusters from an unknown restaurant/retail menu page and synthesize a CSS selector recipe to extract every menu item.\n' +
                    'Rules:\n' +
                    '- Prefer stable semantic classes, data-* attributes, or clean structural selectors. Avoid hashed/random classes or nth-child.\n' +
                    '- cardSel: matches EACH individual product card or menu row (NEVER outer grid wrappers, nav bars, footers, or cart items).\n' +
                    '- nameSel, priceSel, descSel, imageSel, clickTargetSel: selectors RELATIVE TO cardSel (use "" if not present).\n' +
                    '- categoryHeadingSel: document-level selector for menu section/category headings (e.g. "h2.section-title"), or "".\n' +
                    '- layout: use "price_matrix" ONLY if each product row has 2+ size/volume price columns (e.g. 28cm / 32cm / 40cm or 150ml / 750ml) and list those column labels in priceColumns; otherwise use "cards" and priceColumns=[].\n' +
                    '- modalSel / closeBtnSel: leave "" if unknown.\n\n' +
                    'DOM Clusters & Samples:\n' + clustersDigest;
            },
            reconDomRefine: function(prevRecipe, report, failingSamples) {
                return 'Task: Your previous CSS recipe was tested live on the webpage and had low coverage on one or more fields. Fix the failing selectors.\n' +
                    'Previous Recipe: ' + JSON.stringify(prevRecipe) + '\n' +
                    'Live Test Report: ' + JSON.stringify(report) + '\n' +
                    'Rules: Keep selectors that already scored >= 80%. Fix selectors that scored low using ONLY tags/classes/attributes actually visible in the sample HTML below.\n\n' +
                    'Sample HTML from Live Page:\n' + failingSamples;
            },
            reconNav: function(navHtml, currentUrl) {
                return 'Task: Inspect this navigation / tab / pagination HTML snippet from an unknown menu page (' + currentUrl + ').\n' +
                    'Classify how the rest of the menu is reached:\n' +
                    '- "single_page": all categories/items are already rendered on this page (or only anchor #jump links exist).\n' +
                    '- "tabs": categories are hidden behind clickable tabs/accordions on this same page -> return tabSelector matching all category tab buttons.\n' +
                    '- "load_more": more items are loaded via a "Load More" / "Show More" button -> return loadMoreSelector.\n' +
                    '- "category_subpages": categories live on separate same-origin URLs (e.g. /menu/pizzas, /menu/drinks) -> list ONLY food/product category URLs in categoryUrls (NEVER include Home, About, Contact, Cart, Login, Checkout, Privacy, Careers, Reservation, or Blog).\n\n' +
                    'Navigation HTML:\n' + navHtml;
            },
            reconModalOptions: function(modalHtml, itemName, basePrice) {
                return 'Task: Inspect this product modal / detail-page HTML for "' + itemName + '" (base price: ' + (basePrice || '0') + ').\n' +
                    '1. Decide if real product customization options exist (sizes, sauces, extras, toppings, variants). NEVER include cross-sell "frequently bought together" / "you may also like" products.\n' +
                    '2. If options exist, synthesize reusable CSS selectors relative to the modal/main container: optionGroupSel, groupTitleSel (relative to group), optionRowSel (relative to group), optionNameSel (relative to row), optionPriceSel (relative to row, or "").\n' +
                    '3. Set pricingMode: "replacement" if option prices show the FULL total item price (e.g. Small 9.00 / Large 13.00 when base is 9.00), or "delta" if they show add-on price (+2.00 / 0).\n' +
                    '4. Also extract sampleOptions (up to 25 options) from this HTML so IRIS can cross-verify your selectors.\n\n' +
                    'Modal / Detail HTML:\n' + modalHtml;
            },
            reconAgentStep: function(pageMeta, history) {
                return 'Task: You are an interactive read-only DOM/JSON investigator trying to locate menu products on an unknown website where automatic discovery found < 3 items.\n' +
                    'You have at most 4 steps. Choose ONE action per step:\n' +
                    '- "query_count": test CSS selector in `css` to see how many elements match + 2 compact samples.\n' +
                    '- "inspect_element": inspect pruned HTML of match #`index` of CSS selector `css`.\n' +
                    '- "list_json_sources": list script/window/XHR JSON blobs on the page.\n' +
                    '- "peek_json": inspect collapsed JSON skeleton at `path` inside `sourceId`.\n' +
                    '- "list_iframes": inspect iframes on the page (menu may live inside an embed).\n' +
                    '- "finish_dom": once you found working selectors, set cardSel, nameSel, priceSel, descSel, categoryHeadingSel.\n' +
                    '- "give_up": if the menu is an image/PDF, behind login, or inside a cross-origin iframe (put explanation in `reason`).\n' +
                    'Set unused fields to "" or 0.\n\n' +
                    'Page Summary:\n' + pageMeta + '\n\n' +
                    'Previous Observations:\n' + (history.length ? JSON.stringify(history) : '(none yet — start by inspecting main container, json sources, or iframes)');
            },
            reconStructuredFields: function(cardHtml, missingFields) {
                return 'Task: These 1-2 product card HTML snippets come from a retail listing where JSON-LD omitted: ' + missingFields.join(', ') + '.\n' +
                    'Return ONLY minified JSON with CSS selectors RELATIVE TO the card element (use "" if not present in the card):\n' +
                    '{"priceSel":"","descSel":"","imageSel":""}\n\n' +
                    'Sample Card HTML:\n' + cardHtml;
            },
            reconGap: function(prevCardSel, missedHtml) {
                return 'Task: Our first card selector ("' + (prevCardSel || '') + '") missed several visible menu/product items that use a different layout.\n' +
                    'Analyze these missed item HTML snippets and synthesize a SECONDARY CSS selector recipe.\n' +
                    'Return ONLY minified JSON:\n' +
                    '{"layout":"cards","cardSel":"...","nameSel":"...","priceSel":"...","descSel":"","imageSel":"img","categoryHeadingSel":"","clickTargetSel":"","modalSel":"","closeBtnSel":"","priceColumns":[]}\n\n' +
                    'Missed Item HTML Samples:\n' + missedHtml;
            },
            reconPrefetchedEndpoints: function(origin, candidates) {
                return 'Task: These URLs / API path strings were found in the HTML and JS bundles of "' + origin + '".\n' +
                    'Pick up to 3 public read-only GET endpoints MOST likely to return the store menu / product catalog as JSON.\n' +
                    'NEVER pick cart, checkout, login, auth, analytics, payment, or tracking endpoints.\n' +
                    'Return ONLY minified JSON: {"urls":["https://..."]}\n\n' +
                    'Candidates:\n' + JSON.stringify(candidates);
            }
        };

        // Replaces the "Swarm Auditor": AI REVIEWS, it never overwrites valid deterministic data.
        var Calib = {
            seen: new Map(),
            // Console wrapper: when the AI was actually consulted, print a calibration group (what was checked / fixed)
            review: async function(rec, card, modal, ctx, siblings) {
                var calls0 = AI.calls, dis0 = QA.disagreements.length;
                var snap = { name: rec.name, price: rec.price, desc: rec.desc, opts: (rec.options || []).length };
                AI.lastOk = null;
                var out = await Calib._review(rec, card, modal, ctx, siblings);
                if (AI.calls === calls0) return out;
                var tag = modal ? 'Modal' : 'Card';
                var shown = String(snap.name || out.name).substring(0, 40);
                var fixedAny = out.price !== snap.price || out.name !== snap.name || out.desc !== snap.desc || (out.options || []).length !== snap.opts;
                Con.group('🔧 REMEDIATION · "' + shown + '" (' + tag.toLowerCase() + ' check by ' + AI.modelName + ', template sample ' + (Calib.seen.get(ctx.domain + '|' + ctx.structure + '|' + (modal ? 'M' : 'C')) || 0) + '/' + IRIS.CALIBRATION_SAMPLES + '+)', 'ai');
                if (AI.lastOk === false) Con.say('err', '   ❌ AI gave no usable answer → keeping the scraper\'s own values');
                else {
                    Con.say(out.price !== snap.price ? 'err' : 'plain', out.price !== snap.price
                        ? '   ✅ FIXED · Price  "' + (snap.price || '(empty)') + '" → "' + out.price + '"  (🛡️ same text found on the page, so the value is accepted)'
                        : '   🛡️ Price: ' + (out.price ? 'confirmed "' + out.price + '"' : '⚠️ none found on the page'));
                    Con.say(out.name !== snap.name ? 'warn' : 'plain', out.name !== snap.name
                        ? '   ✅ FIXED · Name  "' + snap.name + '" → "' + out.name + '"  (cleaned, verified on the page)'
                        : '   🛡️ Name: confirmed');
                    if (out.desc !== snap.desc) Con.say('warn', '   ✅ FIXED · Description filled (verified on the page)');
                    Con.say('plain', '   🛡️ Options: ' + ((out.options || []).length !== snap.opts ? '✅ FIXED · recovered ' + out.options.length + ' choice(s) (scraper had found ' + snap.opts + ')' : 'confirmed ' + snap.opts + ' choice(s)'));
                    for (var i = dis0; i < QA.disagreements.length; i++) Con.say('warn', '   ⚠️ AI and scraper disagree · ' + QA.disagreements[i] + ' → scraper value kept, flagged for review');
                    if (fixedAny) Con.say('ai', '   📈 AI fixes so far: ' + Con.fixes);
                }
                Con.groupEnd();
                return out;
            },
            _review: async function(rec, card, modal, ctx, siblings) {
                if (AI.mode === 'off') return rec;
                var anomalies = Rec.missing(rec).filter(function(f) { return f !== 'image'; });
                var tpl = ctx.domain + '|' + ctx.structure + '|' + (modal ? 'M' : 'C'), n = Calib.seen.get(tpl) || 0;
                if (n >= IRIS.CALIBRATION_SAMPLES && !anomalies.length) return rec;
                Calib.seen.set(tpl, n + 1);
                var cardBudget = AI.tier === 'gemma4' ? 1800 : 700;
                var modalBudget = AI.tier === 'gemma4' ? 4000 : 1400;
                var html = (card && card.isConnected ? Dom.prune(card, cardBudget) : '') + (modal ? '\n--- MODAL ---\n' + Dom.prune(modal, modalBudget) : '');
                if (html.length < 40) return rec;
                var lookingFor = anomalies.length ? 'the missing ' + anomalies.join(' / ').toUpperCase() + ' (and a check of everything else)' : 'a double-check of name, price, description and option groups';
                var ai = await AI.ask('calibrate', Prompts.calibrate(html, rec), { json: true, schema: Prompts.SCHEMAS.calibrate, item: rec.name, looking: lookingFor });
                if (!ai || typeof ai !== 'object') return rec;
                var hayRaw = Dom.raw(card) + ' ' + Dom.raw(modal), hay = Txt.key(hayRaw);
                var scope = modal || card, prefix = modal ? 'Modal' : '';
                var aiP = Price.parse(ai.price);
                if (aiP && aiP.amount > 0) {
                    var inDom = Price.spellings(aiP.amount).some(function(sp) { return hayRaw.indexOf(sp) > -1; });
                    if (!Rec.valid(rec, 'price') && inDom) {
                        Rec.set(rec, 'price', aiP.amount, 'ai');
                        Story.add('Gemini_Nano_Healed', 'Price', rec.name, AI.modelName + ' Calibrator filled price ' + rec.price + ' (verified in DOM)');
                        Heal.learnFromValue(ctx, prefix + 'Price', scope, rec.price, 'price', modal ? null : siblings, Verify.el.price);
                    } else if (Rec.valid(rec, 'price') && Math.abs(Price.parse(rec.price).amount - aiP.amount) > 0.009) {
                        QA.disagreements.push(rec.name + ': price ' + rec.price + ' vs ' + AI.modelName + ' ' + ai.price);
                    }
                }
                if (ai.name && Verify.name(ai.name)) {
                    var aiN = Txt.key(ai.name), detN = Txt.key(rec.name);
                    if ((!Rec.valid(rec, 'name') && hay.indexOf(aiN) > -1) || (detN.length > aiN.length && detN.indexOf(aiN) > -1 && aiN.length >= 3)) {
                        var before = rec.name;
                        rec.name = Txt.clean(ai.name); rec._prov.name = 'ai';
                        Story.add('Gemini_Nano_Healed', 'Name', rec.name, AI.modelName + ' Calibrator cleaned "' + before + '"');
                        Heal.learnFromValue(ctx, prefix + 'Name', scope, rec.name, 'text', modal ? null : siblings, Verify.el.name);
                    }
                }
                if (ai.desc && !Rec.valid(rec, 'desc') && hay.indexOf(Txt.key(String(ai.desc).substring(0, 25))) > -1) {
                    if (Rec.set(rec, 'desc', ai.desc, 'ai')) {
                        Story.add('Gemini_Nano_Healed', 'Description', rec.name, AI.modelName + ' Calibrator filled description (verified in DOM)');
                        Heal.learnFromValue(ctx, prefix + 'Description', scope, String(ai.desc).substring(0, 30), 'text', modal ? null : siblings, Verify.el.desc);
                    }
                }
                var groups = new Set((rec.options || []).map(function(o) { return o.group; })).size;
                // The AI can count a suggestions block as an option group; the price-leaf discovery then fabricates options (Uber: never used)
                if (Number(ai.optionGroups) > 0 && groups === 0 && modal && ctx.domain !== 'Uber') {
                    var found = Opt.finalize(Opt.discover(modal), rec);
                    if (found.length && Rec.set(rec, 'options', found, 'heuristic')) Story.add('Auto_Heal_Compliance', 'Options', rec.name, 'AI saw ' + ai.optionGroups + ' group(s); discovery recovered ' + found.length + ' option(s)');
                    else QA.disagreements.push(rec.name + ': AI sees ' + ai.optionGroups + ' option group(s), scraper found 0');
                }
                return rec;
            }
        };

        // =============================================================================
        // 13. CONTEXT + OUTPUT CONTRACT
        // =============================================================================
        var Ctx = { current: null, set: function(domain, structure) { Ctx.current = { domain: domain, structure: structure }; return Ctx.current; } };

        var Out = {
            item: function(r) {
                var o = { name: r.name || 'Unknown', price: r.price || '0.00', desc: r.desc || '', image: r.image || '', cat: r.cat || 'General', options: r.options || [] };
                if (r.status) o.status = r.status;
                if (r.sku) o.sku = r.sku;
                if (r._promoOnly) o.promoOnly = true;
                return o;
            },
            json: function(recs, extraMeta) {
                var items = recs.map(Out.item);
                OptCore.injectContentSignatures(items);
                var prov = {};
                recs.forEach(function(r) { Object.keys(r._prov || {}).forEach(function(f) { prov[f] = prov[f] || {}; prov[f][r._prov[f]] = (prov[f][r._prov[f]] || 0) + 1; }); });
                var metaObj = { engine: (selectorConfig && selectorConfig.version) || 'KERNEL_V2', ai: AI.mode, aiModel: AI.modelName, aiTier: AI.tier, aiContextWindow: AI.contextWindow, aiCalls: AI.calls, provenance: prov };
                if (Heal.log && Heal.log.length > 0) metaObj.healWritebacks = Heal.log.slice(0, 50);
                return {
                    items: items, sourceUrl: document.URL, parseTime: (performance.now() - startTime).toFixed(2), user: Iris.email,
                    meta: Object.assign(metaObj, extraMeta || {})
                };
            }
        };

        // =============================================================================
        // 14. MANDATORY STAR FEEDBACK GATE (now INSIDE getMasterLogic so it exists on the page)
        // =============================================================================
        var _irisFeedbackSubmitted = new Map();
        function triggerMandatoryFeedbackGate(caseId, domain, email, targetUrl, duration, onComplete) {
            if (_irisFeedbackSubmitted.has(caseId)) { onComplete(_irisFeedbackSubmitted.get(caseId)); return; }
            var fb = document.createElement('div');
            fb.id = 'iris-mandatory-feedback-modal';
            fb.style.cssText = 'position:fixed !important; inset:0 !important; background:rgba(0,0,0,0.8) !important; z-index:2147483647 !important; display:flex !important; align-items:center !important; justify-content:center !important; font-family:-apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif !important;';
            var star = function(n) { return '<svg class="iris-star-btn" data-star="' + n + '" viewBox="0 0 24 24" width="38" height="38" style="cursor:pointer !important; fill:#d1d5db !important; transition:all 0.15s !important;"><path d="M12 17.27L18.18 21l-1.64-7.03L22 9.24l-7.19-.61L12 2 9.19 8.63 2 9.24l5.46 4.73L5.82 21z"/></svg>'; };
            fb.innerHTML = '<div style="background:#fff !important; width:420px !important; padding:25px !important; border-radius:12px !important; box-shadow:0 20px 50px rgba(0,0,0,0.4) !important; text-align:center !important; box-sizing:border-box !important;">' +
                '<h3 style="margin:0 0 8px 0 !important; color:#1f2937 !important; font-size:18px !important;">Rate Extraction Quality</h3>' +
                '<p style="margin:0 0 15px 0 !important; color:#4b5563 !important; font-size:13px !important;">Please select a rating for <b>' + domain + '</b> to unlock your export.</p>' +
                '<div style="display:flex !important; justify-content:center !important; gap:10px !important; margin:15px 0 20px 0 !important;">' + [1, 2, 3, 4, 5].map(star).join('') + '</div>' +
                '<textarea id="iris-feedback-comment" placeholder="Case Observations / Comments (Optional)" style="width:100% !important; height:70px !important; padding:10px !important; border:1px solid #d1d5db !important; border-radius:6px !important; font-size:12px !important; resize:none !important; box-sizing:border-box !important; margin-bottom:15px !important; background:#fff !important; color:#111827 !important;"></textarea>' +
                '<button id="iris-submit-feedback-btn" disabled style="width:100% !important; padding:12px !important; background:#9ca3af !important; color:#fff !important; border:none !important; border-radius:6px !important; font-weight:700 !important; cursor:not-allowed !important;">Submit & Export</button></div>';
            document.body.appendChild(fb);
            var rating = 0, stars = fb.querySelectorAll('.iris-star-btn'), btn = fb.querySelector('#iris-submit-feedback-btn');
            stars.forEach(function(s) {
                s.onclick = function() {
                    rating = parseInt(this.getAttribute('data-star'), 10);
                    stars.forEach(function(x, i) { x.style.setProperty('fill', i < rating ? '#f59e0b' : '#d1d5db', 'important'); x.style.transform = i < rating ? 'scale(1.25)' : 'scale(1)'; });
                    btn.disabled = false;
                    btn.style.setProperty('background', '#2563eb', 'important');
                    btn.style.setProperty('cursor', 'pointer', 'important');
                };
            });
            btn.onclick = function() {
                if (rating < 1) return;
                var fbData = { rating: rating, comments: fb.querySelector('#iris-feedback-comment').value.trim() };
                window.postMessage({
                    type: "IRIS_SUBMIT_FEEDBACK_TELEMETRY",
                    payload: { timestamp: new Date().toLocaleString(), caseId: caseId || "UNKNOWN", userEmail: email || "unknown", rating: rating, domain: domain || "Unknown", market: "Auto", comments: fbData.comments, aht: duration || "0s", targetUrl: targetUrl || location.href }
                }, "*");
                _irisFeedbackSubmitted.set(caseId, fbData);
                fb.remove();
                onComplete(fbData);
            };
        }

        // =============================================================================
        // 15. IRIS UI (widget, protection, report)
        // =============================================================================
        var Iris = {
            overlay: null, widget: null, audioCtx: null, osc: null, wakeLock: null, stop: false, isSilent: false, email: '', name: '',
            // Blocks the user from scrolling/typing into the page while scraping, but lets the user scroll the IRIS log inside the widget
            blocker: function(e) {
                try {
                    var t = e.target && e.target.nodeType === 1 ? e.target : (e.target && e.target.parentElement);
                    if (t && t.closest && t.closest('#iris-widget')) return;
                } catch (x) {}
                e.preventDefault(); e.stopPropagation();
            },

            // Lets the user drag the live-log widget (header) and resize it from any corner. Default size/position is kept until the user changes it;
            // double-click on the header restores it. Pointer capture keeps the drag smooth even when the cursor leaves the widget.
            movable: function(w) {
                var head = w.querySelector('#iris-drag'), defCss = w.style.cssText, MINW = 340, MINH = 190;
                var px = function(n) { return Math.round(n) + 'px'; };
                var free = function() {
                    // switch from bottom/right anchoring to explicit left/top/width/height (once)
                    var r = w.getBoundingClientRect();
                    w.style.transition = 'none';
                    w.style.left = px(r.left); w.style.top = px(r.top); w.style.width = px(r.width); w.style.height = px(r.height);
                    w.style.right = 'auto'; w.style.bottom = 'auto';
                    w.classList.add('fx-sized');
                    return r;
                };
                var track = function(startEvt, onMove) {
                    var el = startEvt.currentTarget, id = startEvt.pointerId;
                    try { el.setPointerCapture(id); } catch (e) {}
                    var move = function(e) { if (e.pointerId === id) onMove(e); };
                    var up = function(e) {
                        if (e.pointerId !== id) return;
                        el.removeEventListener('pointermove', move); el.removeEventListener('pointerup', up); el.removeEventListener('pointercancel', up);
                        try { el.releasePointerCapture(id); } catch (x) {}
                    };
                    el.addEventListener('pointermove', move); el.addEventListener('pointerup', up); el.addEventListener('pointercancel', up);
                };
                head.addEventListener('pointerdown', function(e) {
                    if (e.button !== 0) return;
                    e.preventDefault();
                    var r = free(), sx = e.clientX, sy = e.clientY;
                    head.style.cursor = 'grabbing';
                    track(e, function(m) {
                        var l = Math.min(Math.max(0, r.left + m.clientX - sx), Math.max(0, window.innerWidth - 80));
                        var t = Math.min(Math.max(0, r.top + m.clientY - sy), Math.max(0, window.innerHeight - 40));
                        w.style.left = px(l); w.style.top = px(t);
                    });
                    var rel = function() { head.style.cursor = 'grab'; window.removeEventListener('pointerup', rel, true); };
                    window.addEventListener('pointerup', rel, true);
                });
                head.addEventListener('dblclick', function() { w.style.cssText = defCss; w.classList.remove('fx-sized'); });
                Array.from(w.querySelectorAll('.fx-rz')).forEach(function(h) {
                    h.addEventListener('pointerdown', function(e) {
                        if (e.button !== 0) return;
                        e.preventDefault(); e.stopPropagation();
                        var dir = h.getAttribute('data-dir'), r = free(), sx = e.clientX, sy = e.clientY;
                        track(e, function(m) {
                            var dx = m.clientX - sx, dy = m.clientY - sy, nw = r.width, nh = r.height, nl = r.left, nt = r.top;
                            if (dir.indexOf('e') > -1) nw = Math.min(Math.max(MINW, r.width + dx), window.innerWidth - r.left);
                            if (dir.indexOf('w') > -1) { nw = Math.min(Math.max(MINW, r.width - dx), r.right); nl = r.right - nw; }
                            if (dir.indexOf('s') > -1) nh = Math.min(Math.max(MINH, r.height + dy), window.innerHeight - r.top);
                            if (dir.indexOf('n') > -1) { nh = Math.min(Math.max(MINH, r.height - dy), r.bottom); nt = r.bottom - nh; }
                            w.style.width = px(nw); w.style.height = px(nh); w.style.left = px(nl); w.style.top = px(nt);
                        });
                    });
                });
            },

            init: async function() {
                this.email = userEmail || "unknown@cognizant.com";
                this.name = this.email.split('.')[0];
                this.name = this.name.charAt(0).toUpperCase() + this.name.slice(1);
                this.isSilent = document.URL.includes('foodpartner.bolt.eu');
                if (this.isSilent) return;

                this.overlay = document.createElement('div');
                this.overlay.id = 'iris-curtain';
                this.overlay.style.cssText = 'position:fixed;top:0;left:0;width:100vw;height:100vh;background:transparent;z-index:2147483646;pointer-events:all;transition:background 1s ease;';
                document.body.appendChild(this.overlay);

                this.widget = document.createElement('div');
                this.widget.id = 'iris-widget';
                // Wide, dark "console" widget docked bottom-right. finish() restyles it into the light report.
                this.widget.style.cssText = 'position:fixed;bottom:20px;right:20px;width:min(550px, calc(100vw - 40px));background:#0f172a;border:1px solid #1e293b;border-radius:14px;box-shadow:0 18px 50px rgba(2,6,23,0.55);z-index:2147483647;font-family:-apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;padding:14px 16px 16px;color:#e2e8f0;transition:all 0.5s cubic-bezier(0.4, 0, 0.2, 1);overflow:hidden;';
                this.widget.innerHTML =
                    '<div id="iris-drag" title="Drag to move · double-click to reset position and size" style="display:flex;justify-content:space-between;align-items:center;margin-bottom:10px;cursor:grab;user-select:none;-webkit-user-select:none;touch-action:none;">' +
                        '<div style="margin:0;font-size:15px;font-weight:700;letter-spacing:.4px;display:flex;align-items:center;gap:9px;color:#f1f5f9;"><span style="color:#64748b;font-size:16px;line-height:1;letter-spacing:-2px;">⋮⋮</span><span style="display:inline-block;width:9px;height:9px;background:#22c55e;border-radius:50%;box-shadow:0 0 10px #22c55e;animation:iris-pulse 1.5s infinite;"></span>IRIS ACTIVATED<span style="font-size:10px;font-weight:600;letter-spacing:.8px;color:#38bdf8;background:#0c2a43;border:1px solid #155e8a;border-radius:10px;padding:2px 8px;">LIVE LOG</span></div>' +
                        '<span id="iris-eta" style="font-size:12px;font-weight:600;color:#94a3b8;">ETA: Calc...</span>' +
                    '</div>' +
                    '<div style="background:#1e293b;border-radius:6px;height:6px;width:100%;margin-bottom:8px;overflow:hidden;position:relative;">' +
                        '<div id="iris-progress-bar" style="background:linear-gradient(90deg,#22c55e,#06b6d4);height:100%;width:0%;transition:width 0.3s ease;"></div>' +
                        '<div id="iris-progress-indeterminate" style="position:absolute;top:0;left:0;height:100%;width:30%;background:rgba(255,255,255,0.25);display:none;animation:iris-slide 1s infinite linear;"></div>' +
                    '</div>' +
                    '<div style="display:flex;justify-content:space-between;font-size:11px;color:#94a3b8;margin-bottom:8px;font-weight:600;"><span id="iris-progress-text">Initializing...</span><span id="iris-count-text">0 items</span></div>' +
                    '<div id="iris-live-log" style="font-size:12px;background:#0b1220;padding:7px 10px;border-radius:8px;border:1px solid #1e293b;color:#94a3b8;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;font-family:monospace;margin-bottom:8px;">System standing by...</div>' +
                    '<div class="fx-wrap" style="position:relative;">' +
                        '<div id="iris-feed" class="fx-feed"></div>' +
                        '<div id="iris-feed-jump" class="fx-jump" style="display:none;"></div>' +
                    '</div>' +
                    '<div class="fx-rz fx-rz-nw" data-dir="nw"></div><div class="fx-rz fx-rz-ne" data-dir="ne"></div><div class="fx-rz fx-rz-sw" data-dir="sw"></div><div class="fx-rz fx-rz-se" data-dir="se"></div>' +
                    '<style>@keyframes iris-pulse{0%{opacity:1}50%{opacity:.45}100%{opacity:1}}@keyframes iris-slide{0%{transform:translateX(-100%)}100%{transform:translateX(350%)}}' +
                    '.iris-scorecard{background:#f1f8e9;border:1px solid #c8e6c9;border-radius:8px;padding:12px;text-align:center}.iris-scorecard-value{font-size:24px;font-weight:700;color:#2e7d32;margin-top:5px}' +
                    '#iris-widget .fx-feed{height:min(50px,22vh);overflow-y:auto;overscroll-behavior:contain;background:#0b1220;border:1px solid #1e293b;border-radius:10px;padding:8px;font-size:12.5px;line-height:1.45;scrollbar-width:thin;scrollbar-color:#334155 transparent;}' +
                    '#iris-widget .fx-feed::-webkit-scrollbar{width:8px}#iris-widget .fx-feed::-webkit-scrollbar-thumb{background:#334155;border-radius:8px}' +
                    '#iris-widget .fx-row{display:flex;gap:8px;align-items:flex-start;padding:5px 9px;margin:0 0 3px;border-radius:7px;border-left:3px solid #334155;background:#111a2e;color:#e2e8f0;word-break:break-word;}' +
                    '#iris-widget .fx-t{flex:none;min-width:46px;color:#64748b;font:11px/1.6 ui-monospace,Consolas,monospace;}' +
                    '#iris-widget .fx-i{flex:none;width:20px;text-align:center;}' +
                    '#iris-widget .fx-m{flex:1;min-width:0;}' +
                    '#iris-widget .fx-d1{margin-left:24px;background:#0f1a30;border-left-color:#475569;}' +
                    '#iris-widget .fx-k-ok{border-left-color:#10b981;}' +
                    '#iris-widget .fx-k-warn{border-left-color:#f59e0b;background:#241c0b;color:#fde68a;}' +
                    '#iris-widget .fx-k-err{border-left-color:#ef4444;background:#2a1215;color:#fecaca;}' +
                    '#iris-widget .fx-k-ai{border-left-color:#a855f7;background:#1d1433;color:#e9d5ff;}' +
                    '#iris-widget .fx-k-heal{border-left-color:#f97316;background:#241709;color:#fed7aa;}' +
                    '#iris-widget .fx-k-skip{border-left-color:#475569;color:#94a3b8;font-style:italic;}' +
                    '#iris-widget .fx-k-phase{border-left-color:#22c55e;background:#0d2318;color:#bbf7d0;font-weight:700;}' +
                    '#iris-widget .fx-k-cat{border-left-color:#f59e0b;background:#1f1a0d;color:#fcd34d;font-weight:700;}' +
                    '#iris-widget .fx-grp{font-weight:700;margin-top:4px;}' +
                    '#iris-widget .fx-ban{display:block;text-align:center;padding:7px;margin:6px 0;border:1px solid #1e3a2f;border-radius:8px;background:linear-gradient(90deg,#0d2318,#0c2a43);color:#e2fbe9;font-weight:700;letter-spacing:1.2px;}' +
                    '#iris-widget.fx-sized{display:flex;flex-direction:column;}#iris-widget.fx-sized .fx-wrap{flex:1;min-height:0;}#iris-widget.fx-sized .fx-feed{height:100%;box-sizing:border-box;}' +
                    '#iris-widget .fx-rz{position:absolute;width:18px;height:18px;z-index:3;touch-action:none;}' +
                    '#iris-widget .fx-rz-nw{top:0;left:0;cursor:nwse-resize;}#iris-widget .fx-rz-se{bottom:0;right:0;cursor:nwse-resize;}#iris-widget .fx-rz-ne{top:0;right:0;cursor:nesw-resize;}#iris-widget .fx-rz-sw{bottom:0;left:0;cursor:nesw-resize;}' +
                    '#iris-widget .fx-rz::after{content:"";position:absolute;width:8px;height:8px;border:2px solid #475569;opacity:.7;}' +
                    '#iris-widget .fx-rz:hover::after{border-color:#38bdf8;opacity:1;}' +
                    '#iris-widget .fx-rz-nw::after{top:4px;left:4px;border-right:0;border-bottom:0;border-top-left-radius:4px;}#iris-widget .fx-rz-ne::after{top:4px;right:4px;border-left:0;border-bottom:0;border-top-right-radius:4px;}' +
                    '#iris-widget .fx-rz-sw::after{bottom:4px;left:4px;border-right:0;border-top:0;border-bottom-left-radius:4px;}#iris-widget .fx-rz-se::after{bottom:4px;right:4px;border-left:0;border-top:0;border-bottom-right-radius:4px;}' +
                    '#iris-widget .fx-jump{position:absolute;right:14px;bottom:10px;background:#2563eb;color:#fff;font-size:11px;font-weight:700;padding:5px 11px;border-radius:14px;cursor:pointer;box-shadow:0 4px 14px rgba(0,0,0,.5);}</style>';
                try { Feed.attach(this.widget.querySelector('#iris-feed'), this.widget.querySelector('#iris-feed-jump')); } catch (e) {}
                try { Iris.movable(this.widget); } catch (e) {}

                var allowedTrainers = ['andre.homem@cognizant.com', 'inesa.povar@cognizant.com', 'vinesh.nair@cognizant.com'];
                if (allowedTrainers.indexOf(this.email.toLowerCase()) > -1) {
                    var tb = document.createElement('button');
                    tb.innerText = "🧠 TRAIN";
                    tb.style.cssText = "position:fixed; bottom:20px; left:20px; z-index:2147483647; background:#e8f5e9; color:#2e7d32; border:2px solid #4caf50; padding:8px 16px; font-size:12px; cursor:pointer; font-weight:bold; border-radius:6px; box-shadow:0 4px 10px rgba(0,0,0,0.15);";
                    tb.onclick = function() { Iris.stop = true; this.style.display = 'none'; runTrainingMode(); };
                    document.body.appendChild(tb);
                }
                document.body.appendChild(this.widget);

                // FOCUS LOCK: keep the SPA believing the tab is visible while the user works elsewhere
                try {
                    Object.defineProperty(document, 'hidden', { value: false, writable: false });
                    Object.defineProperty(document, 'visibilityState', { value: 'visible', writable: false });
                    window.addEventListener('blur', function(e) { e.stopImmediatePropagation(); }, true);
                } catch (e) {}

                // ANTI-SLEEP: wake lock + inaudible oscillator (prevents background tab throttling)
                try {
                    var self = this;
                    if ('wakeLock' in navigator) {
                        var requestLock = async function() {
                            try { self.wakeLock = await navigator.wakeLock.request('screen'); self.wakeLock.addEventListener('release', function() { self.wakeLock = null; }); } catch (err) {}
                        };
                        await requestLock();
                        document.addEventListener('visibilitychange', async function() { if (self.wakeLock === null) { await wait(500); await requestLock(); } });
                    }
                    var AC = window.AudioContext || window.webkitAudioContext;
                    this.audioCtx = new AC();
                    if (this.audioCtx.state === 'suspended') await this.audioCtx.resume();
                    this.osc = this.audioCtx.createOscillator();
                    var gain = this.audioCtx.createGain();
                    gain.gain.value = 0.0001;
                    this.osc.connect(gain); gain.connect(this.audioCtx.destination); this.osc.start();
                    setInterval(function() { if (self.audioCtx && self.audioCtx.state === 'suspended') self.audioCtx.resume(); }, 30000);
                } catch (e) {}
                await wait(300);
            },

            log: function(message, type, noConsole) {
                if (Con.on()) {
                    // Per-item progress lines ("Scraping 5: Margherita") duplicate the "#5 ..." item lines, so they are debug-only
                    if (!noConsole && !(IRIS.CONSOLE_MODE !== 'debug' && type !== 'error' && type !== 'warn' && /^(Scraping|Scraped|Extracting|Retrying)\b/.test(String(message)))) {
                        Con.say(type === 'error' ? 'err' : type === 'warn' ? 'warn' : type === 'phase' ? 'phase' : 'plain', (type === 'phase' ? '▶ ' : type === 'info' ? '   • ' : '') + message);
                    }
                }
                else if (type === 'error') console.error("IRIS:", message); else if (type === 'warn') console.warn("IRIS:", message); else console.log("IRIS:", message);
                if (this.isSilent || !this.widget) return;
                var el = document.getElementById('iris-live-log');
                if (!el) return;
                el.innerText = message;
                if (type === 'error') { el.style.background = '#2a1215'; el.style.color = '#fecaca'; }
                else if (type === 'phase') { el.style.background = '#0c2a43'; el.style.color = '#7dd3fc'; var pt = document.getElementById('iris-progress-text'); if (pt) pt.innerText = message; }
                else { el.style.background = '#0d2318'; el.style.color = '#86efac'; setTimeout(function() { el.style.background = '#0b1220'; el.style.color = '#94a3b8'; }, 200); }
            },

            updateProgress: function(current, total) {
                if (this.isSilent || !this.widget) return;
                var bar = document.getElementById('iris-progress-bar'), ind = document.getElementById('iris-progress-indeterminate');
                var cnt = document.getElementById('iris-count-text'), eta = document.getElementById('iris-eta');
                if (!bar || !cnt) return;
                cnt.innerText = current + (total ? (" / " + total) : "") + " items";
                if (total > 0) {
                    bar.style.width = Math.min(100, Math.round((current / total) * 100)) + "%";
                    ind.style.display = "none";
                    if (current > 0) {
                        var s = Math.round(((performance.now() - startTime) / current) * (total - current) / 1000);
                        eta.innerText = s > 60 ? "ETA: " + Math.floor(s / 60) + "m " + (s % 60) + "s" : "ETA: " + s + "s";
                    }
                } else { bar.style.width = "0%"; ind.style.display = "block"; eta.innerText = "Running..."; }
            },

            blockInput: function() { ['wheel', 'touchmove', 'keydown'].forEach(function(t) { window.addEventListener(t, Iris.blocker, { passive: false }); }); },
            restoreInput: function() {
                ['wheel', 'touchmove', 'keydown'].forEach(function(t) { window.removeEventListener(t, Iris.blocker); });
                if (this.wakeLock) this.wakeLock.release().then(function() { Iris.wakeLock = null; });
            },
            startScrapingMode: function() {
                if (this.isSilent) return;
                this.blockInput();
                var st = document.createElement('style');
                st.innerHTML = '* { transition: none !important; animation: none !important; scroll-behavior: auto !important; } #iris-widget, #iris-widget * { animation: revert !important; }';
                document.head.appendChild(st);
            },

            finish: async function(recs, error, census) {
                AI.dispose();
                if (!error) Ckpt.clear();
                this.restoreInput();
                if (this.osc) { try { this.osc.stop(); } catch (e) {} }
                if (!this.widget) return;
                if (this.overlay) this.overlay.style.background = "rgba(0, 0, 0, 0.85)";
                var self = this, totalMs = performance.now() - startTime;
                var feedback = null;
                var payloadJson = function() { return JSON.stringify(Out.json(recs, { feedback: feedback, qa: { promoOnly: QA.promoOnly.length, disagreements: QA.disagreements.length, modalMismatches: QA.modalFailures.length, healed: QA.healed.length } }), null, 2); };

                var n = recs.length, cats = new Set(), prices = 0, imgs = 0, descs = 0, groups = new Set(), opts = new Set();
                recs.forEach(function(r) {
                    cats.add(r.cat);
                    if (Rec.valid(r, 'price')) prices++;
                    if (Rec.valid(r, 'image')) imgs++;
                    if (Rec.valid(r, 'desc')) descs++;
                    (r.options || []).forEach(function(o) { groups.add(o.group + (o.group_content_signature ? '_' + o.group_content_signature : '')); opts.add(o.name + '_' + (o.price || '0')); });
                });
                var health = n ? Math.round(((prices + descs + imgs) / (n * 3)) * 100) : 0;
                var missed = [];
                if (census && census.size) {
                    var have = new Set(recs.map(function(r) { return Txt.key(r.name); }));
                    census.forEach(function(c) { if (!have.has(Txt.key(c))) missed.push(c); });
                }
                var esc = function(s) { return String(s).replace(/[&<>"]/g, function(c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); };
                var card = function(label, val, id) { return '<div class="iris-scorecard"><div>' + label + '</div><div class="iris-scorecard-value"' + (id ? ' id="' + id + '"' : '') + '>' + val + '</div></div>'; };
                var drop = function(title, items, color) {
                    if (!items.length) return '<div style="color:#4caf50;margin-bottom:10px;">✅ ' + title + ' (0)</div>';
                    return '<details style="margin-bottom:10px;border:1px solid ' + color + ';border-radius:6px;overflow:hidden;"><summary style="background:' + color + '22;padding:8px 10px;cursor:pointer;font-weight:600;color:' + color + ';">⚠️ ' + title + ' (' + items.length + ')</summary>' +
                        '<div style="padding:10px;max-height:150px;overflow-y:auto;background:#fafafa;">' + items.slice(0, 500).map(function(i) { return '<div style="padding:4px 0;border-bottom:1px solid #eee;">' + esc(i) + '</div>'; }).join('') + '</div></details>';
                };
                var qaHtml = function() {
                    var zero = recs.filter(function(r) { return !Rec.valid(r, 'price'); }).map(function(r) { return r.name; });
                    var noImg = recs.filter(function(r) { return !Rec.valid(r, 'image'); }).map(function(r) { return r.name; });
                    var noDesc = recs.filter(function(r) { return !Rec.valid(r, 'desc'); }).map(function(r) { return r.name; });
                    return drop("Missed Census Items", missed, "#ff9800") +
                        drop("Items with 0.00 / N/A Price", zero, "#f44336") +
                        drop("Items Missing Images", noImg, "#9c27b0") + (noImg.length ? '<button id="iris-retry-images" style="width:100%;margin:0 0 10px;padding:10px;background:#9c27b0;color:#fff;border:none;border-radius:6px;cursor:pointer;font-weight:bold;">🔄 Lazy-Load Recovery: Fetch ' + noImg.length + ' Missing Images</button>' : '') +
                        drop("Items Missing Descriptions", noDesc, "#e67e22") + (noDesc.length ? '<button id="iris-retry-descs" style="width:100%;margin:0 0 10px;padding:10px;background:#e67e22;color:#fff;border:none;border-radius:6px;cursor:pointer;font-weight:bold;">🕵️ Deep Scan: Fetch ' + noDesc.length + ' Missing Descriptions</button>' : '') +
                        drop("Promo-only items (" + (IRIS.PROMO_ONLY_POLICY === 'drop' ? 'not exported' : 'exported, flagged') + ")", QA.promoOnly, "#795548") +
                        drop("AI / Scraper disagreements", QA.disagreements, "#3f51b5") +
                        drop("Modal identity guard (skipped to avoid bleed)", QA.modalFailures, "#607d8b") +
                        drop("API payload misses (DOM used)", QA.payloadMisses, "#9e9e9e") +
                        drop("Selectors learned & sent to Nano_Brain", QA.healed, "#00897b") +
                        drop("Stale selectors penalized", QA.penalties, "#c62828");
                };

                var w = this.widget;
                Feed.detach(); // the live log is replaced by the report below (its full history stays in memory)
                // The report uses its own fixed layout: drop any drag/resize position the user set on the live widget
                w.classList.remove('fx-sized');
                ['left', 'top', 'height', 'width'].forEach(function(p) { w.style[p] = ''; });
                w.style.cssText += ';width:90vw;height:90vh;bottom:5vh;right:5vw;max-width:1200px;max-height:900px;display:flex;flex-direction:column;background:#f8fdf8;border:1px solid #a5d6a7;padding:15px;color:#2e7d32;z-index:2147483647;';
                w.style.setProperty("user-select", "text", "important");
                w.style.setProperty("pointer-events", "auto", "important");
                w.innerHTML =
                    '<div style="display:flex;justify-content:space-between;align-items:center;border-bottom:2px solid #c8e6c9;padding-bottom:15px;margin-bottom:20px;">' +
                        '<h2 style="margin:0;color:#2e7d32;display:flex;align-items:center;gap:10px;"><span style="font-size:28px;">' + (error ? "⚠️" : "✅") + '</span>IRIS SYSTEM REPORT' +
                        '<span style="font-size:12px;background:#e8f5e9;padding:4px 8px;border-radius:12px;border:1px solid #a5d6a7;color:#4caf50;">' + (error ? "System Recovered: " + esc(error.message || error) : "Extraction Complete") + '</span>' +
                        '<span style="font-size:11px;background:' + (AI.tier === 'gemma4' ? '#ecfdf5' : '#f3e5f5') + ';padding:4px 8px;border-radius:12px;border:1px solid ' + (AI.tier === 'gemma4' ? '#a7f3d0' : '#e1bee7') + ';color:' + (AI.tier === 'gemma4' ? '#047857' : '#9c27b0') + ';font-family:monospace;">' + (AI.mode === 'off' ? 'AI: 🔴 OFF (Deterministic)' : (AI.tier === 'gemma4' ? '✨ ' : '🧠 ') + AI.modelName + ': 🟢 ' + AI.mode.toUpperCase() + (AI.contextWindow ? ' · ' + AI.contextWindow + ' ctx' : '') + ' (' + AI.calls + ' calls)') + '</span></h2>' +
                        '<button id="iris-close-dash" style="background:none;border:none;font-size:20px;cursor:pointer;color:#81c784;">✖</button>' +
                    '</div>' +
                    '<div style="display:grid;grid-template-columns:repeat(auto-fit, minmax(120px, 1fr));gap:15px;margin-bottom:25px;">' +
                        card('Health Score', health + '%') + card('Total Items', n) + card('Categories', cats.size) + card('Prices Found', prices) +
                        card('Images Found', imgs, 'score-images') + card('Descriptions', descs) + card('Option Groups', groups.size) + card('Unique Options', opts.size) +
                        card('Avg Speed', (n ? (totalMs / n / 1000).toFixed(2) : 0) + 's/item') +
                    '</div>' +
                    '<div style="display:flex;gap:20px;flex:1;min-height:0;">' +
                        '<div style="flex:2;display:flex;flex-direction:column;border:1px solid #c8e6c9;border-radius:8px;background:#fff;overflow:hidden;min-height:0;">' +
                            '<div style="display:flex;border-bottom:1px solid #c8e6c9;background:#e8f5e9;">' +
                                '<button id="iris-tab-json" style="flex:1;padding:10px;font-weight:600;background:#e8f5e9;border:none;border-bottom:3px solid #2e7d32;color:#2e7d32;cursor:pointer;">Extracted JSON</button>' +
                                '<button id="iris-tab-story" style="flex:1;padding:10px;font-weight:600;background:transparent;border:none;border-bottom:3px solid transparent;color:#66bb6a;cursor:pointer;">Extraction Sequence Story</button>' +
                            '</div>' +
                            '<div style="flex:1;position:relative;min-height:0;overflow:hidden;">' +
                                '<div id="iris-view-json" style="position:absolute;inset:0;display:flex;flex-direction:column;">' +
                                    '<div style="background:#e8f5e9;padding:10px 15px;border-bottom:1px solid #c8e6c9;display:flex;justify-content:flex-end;"><button id="iris-copy-btn" style="background:#4caf50;color:#fff;border:none;padding:6px 12px;border-radius:4px;cursor:pointer;font-size:12px;font-weight:600;">Copy JSON</button></div>' +
                                    '<textarea id="iris-json-out" readonly style="flex:1;width:100%;border:none;padding:15px;font-family:monospace;font-size:12px;resize:none;outline:none;box-sizing:border-box;color:#111 !important;background:#fff !important;pointer-events:auto !important;user-select:text !important;"></textarea>' +
                                '</div>' +
                                '<div id="iris-view-story" style="position:absolute;inset:0;display:none;overflow-y:auto;padding:15px 15px 50px;background:#fafafa;font-size:12px;font-family:monospace;box-sizing:border-box;"></div>' +
                            '</div>' +
                        '</div>' +
                        '<div style="flex:1;display:flex;flex-direction:column;border:1px solid #ffccbc;border-radius:8px;background:#fff;overflow:hidden;">' +
                            '<div style="background:#fbe9e7;padding:10px 15px;border-bottom:1px solid #ffccbc;font-weight:600;color:#d84315;">Quality Assurance Audit</div>' +
                            '<div id="iris-qa-container" style="flex:1;overflow-y:auto;padding:15px;font-size:13px;"></div>' +
                        '</div>' +
                    '</div>';

                var out = document.getElementById('iris-json-out');
                var refresh = function() { out.value = payloadJson(); document.getElementById('iris-qa-container').innerHTML = qaHtml(); bindRecovery(); };

                // Story: timeline + per-layer table + per-field provenance
                var viewStory = document.getElementById('iris-view-story');
                var methods = {};
                Story.events.forEach(function(ev) { (methods[ev.method] = methods[ev.method] || new Set()).add(ev.itemName); });
                var layerRows = [
                    ['Layer 1: Scraped via API/JSON Traps', 'Website_API_JSON'], ['Layer 2: Mined via React Fiber / Hydration Memory', 'React_Fiber_Memory'],
                    ['Layer 3: Native Selector Query (code defaults)', 'Default_Code_Selector'], ['Layer 3b: Sheet / Nano_Brain selectors', 'Sheet_Fallback_Selector'],
                    ['Layer 4: Spatial Heuristic Engine Matcher', 'Nano_AI_Healed'], ['Layer 5: ' + (AI.mode === 'off' ? 'Local AI (OFF)' : AI.modelName + ' (verified fills)'), 'Gemini_Nano_Healed'],
                    ['Late API reconciliation', 'Late_API_Reconciliator'], ['Parachute: DOM fallbacks', 'DOM_Visual_Fallback'], ['Crashes / wipes', 'SYSTEM_CRASH']
                ];
                var provTotals = {};
                recs.forEach(function(r) { Object.keys(r._prov || {}).forEach(function(f) { provTotals[f] = provTotals[f] || {}; provTotals[f][r._prov[f]] = (provTotals[f][r._prov[f]] || 0) + 1; }); });
                viewStory.innerHTML = '<h3>Extraction Methods Resume Table (Unique Items)</h3><table style="width:100%;border-collapse:collapse;">' +
                    layerRows.map(function(l) { return '<tr style="border-bottom:1px solid #eee;"><td style="padding:6px;">' + l[0] + '</td><td style="padding:6px;text-align:right;">' + (methods[l[1]] ? methods[l[1]].size : 0) + '</td></tr>'; }).join('') + '</table>' +
                    '<h3 style="margin-top:20px;">Field Provenance (which source won, per field)</h3><table style="width:100%;border-collapse:collapse;">' +
                    Object.keys(provTotals).map(function(f) { return '<tr style="border-bottom:1px solid #eee;"><td style="padding:6px;font-weight:bold;">' + f + '</td><td style="padding:6px;">' + Object.keys(provTotals[f]).map(function(s) { return s + ': ' + provTotals[f][s]; }).join(' · ') + '</td></tr>'; }).join('') + '</table>' +
                    '<h3 style="margin-top:20px;">Extraction Sequence Timeline</h3><ul style="list-style:none;padding-left:0;line-height:1.6;">' +
                    Story.events.slice(0, 1500).map(function(ev) {
                        var color = /Healed/.test(ev.method) ? '#e67e22' : (/Fallback|Mismatch/.test(ev.method) ? '#e74c3c' : (/API|Fiber/.test(ev.method) ? '#2e7d32' : '#333'));
                        return '<li style="color:' + color + ';margin-bottom:6px;border-bottom:1px solid #f0f0f0;"><b style="color:#888;">[' + ev.time + ']</b> <b>' + esc(ev.itemName.substring(0, 35)) + '</b> <span style="background:#eee;padding:1px 4px;border-radius:3px;font-size:10px;">' + esc(ev.field) + '</span><br><span style="padding-left:60px;">' + esc(ev.details) + '</span></li>';
                    }).join('') + '</ul>';

                var tabJson = document.getElementById('iris-tab-json'), tabStory = document.getElementById('iris-tab-story');
                tabJson.onclick = function() { tabJson.style.borderBottomColor = '#2e7d32'; tabStory.style.borderBottomColor = 'transparent'; document.getElementById('iris-view-json').style.display = 'flex'; viewStory.style.display = 'none'; };
                tabStory.onclick = function() { tabStory.style.borderBottomColor = '#2e7d32'; tabJson.style.borderBottomColor = 'transparent'; document.getElementById('iris-view-json').style.display = 'none'; viewStory.style.display = 'block'; viewStory.scrollTop = 0; };

                var bindRecovery = function() {
                    var ri = document.getElementById('iris-retry-images');
                    if (ri) ri.onclick = async function() {
                        ri.disabled = true; ri.innerText = "⏳ Hunting for images. Please do not touch mouse...";
                        var fixed = 0;
                        for (var i = 0; i < recs.length; i++) {
                            var r = recs[i];
                            if (Rec.valid(r, 'image')) continue;
                            var node = Store.nodes.get(r._key);
                            if (!node || !node.isConnected) continue;
                            node.scrollIntoView({ behavior: "auto", block: "center" });
                            await wait(800);
                            if (Rec.set(r, 'image', Adapter.cleanImage(Dom.image(node)), 'dom')) fixed++;
                        }
                        ri.innerText = '✅ Recovered ' + fixed + ' images!';
                        setTimeout(refresh, 1500);
                    };
                    var rd = document.getElementById('iris-retry-descs');
                    if (rd) rd.onclick = async function() {
                        rd.disabled = true; rd.innerText = "⏳ Deep Scanning Modals. Hands off mouse...";
                        var fixed = 0, ctx = Ctx.current || { domain: 'Unknown', structure: 'General' };
                        var modalSel = Cfg.sel(ctx.domain, ctx.structure, 'Modal', 'div[role="dialog"], [class*="modal"], [data-test-id*="modal"]');
                        for (var i = 0; i < recs.length; i++) {
                            var r = recs[i];
                            if (Rec.valid(r, 'desc')) continue;
                            var node = Store.nodes.get(r._key);
                            if (!node || !node.isConnected) continue;
                            node.scrollIntoView({ behavior: "auto", block: "center" });
                            await wait(400);
                            var m = await Modal.open({ target: Dom.q(node, Cfg.sel(ctx.domain, ctx.structure, 'Clickable')) || node, retargets: [Dom.q(node, 'a, button, [role="button"]'), node], modalSel: modalSel, expect: r.name, timeoutMs: 3000 });
                            if (!m) continue;
                            await wait(300);
                            var best = '';
                            Dom.qa(m, 'p, span, div[class*="description"], [data-test-id*="description"], [class*="info-text"]').forEach(function(x) {
                                var t = Dom.text(x);
                                if (t.length > 15 && t.length > best.length && Txt.key(t) !== Txt.key(r.name) && !/^\d+[,.]\d+/.test(t) && !PRICE_HISTORY_RE.test(t)) best = t;
                            });
                            if (best && Rec.set(r, 'desc', best, 'dom')) fixed++;
                            await Modal.close({ modalSel: modalSel });
                        }
                        rd.innerText = '✅ Recovered ' + fixed + ' descriptions!';
                        setTimeout(refresh, 1500);
                    };
                };
                refresh();

                document.getElementById('iris-copy-btn').onclick = function() {
                    var btn = this;
                    var copy = function() {
                        out.value = payloadJson();
                        var ok = function() { btn.innerText = "✅ Copied!"; btn.style.background = "#2e7d32"; setTimeout(function() { btn.innerText = "Copy JSON"; btn.style.background = "#4caf50"; }, 2000); };
                        var fallback = function() {
                            try { out.removeAttribute('readonly'); out.focus(); out.select(); var s = document.execCommand('copy'); out.setAttribute('readonly', 'true'); if (s) ok(); else alert("Please select the text in the box and press Ctrl+C / Cmd+C."); }
                            catch (err) { alert("Copy failed. Please copy text manually from the box."); }
                        };
                        if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(out.value).then(ok).catch(fallback); else fallback();
                    };
                    // Feedback is collected by the sidebar when the table is reset/replaced, not here: at copy time
                    // the user has not yet verified the scrape, so a rating would be meaningless.
                    copy();
                };
                document.getElementById('iris-close-dash').onclick = function() { if (Iris.widget) Iris.widget.remove(); if (Iris.overlay) Iris.overlay.remove(); };
            }
        };

        // =============================================================================
        // 16. TRAINING MODE (field list now comes from the selector config, not a hardcoded table)
        // =============================================================================
        async function runTrainingMode() {
            if (Iris.overlay) Iris.overlay.style.display = 'none';
            var ctx = Ctx.current || { domain: 'Unknown', structure: 'General' };
            var tags = Cfg.fields(ctx.domain, ctx.structure).map(function(f) { return Cfg.legacyName(ctx.domain, ctx.structure, f); });
            if (!tags.length) tags = ["Card", "Clickable", "CloseButton", "CategoryTitle", "ProductName", "ProductPrice", "ProductDescription", "ProductImage", "OptionGroup", "OptionGroupTitle", "OptionName", "OptionPrice"];
            var colorOf = function(t) {
                var l = t.toLowerCase();
                if (l.indexOf('name') > -1) return '#e74c3c'; if (l.indexOf('price') > -1) return '#2ecc71'; if (l.indexOf('desc') > -1) return '#3498db';
                if (l.indexOf('image') > -1 || l.indexOf('img') > -1) return '#9b59b6'; if (l.indexOf('cat') > -1) return '#f1c40f';
                var h = 0; for (var i = 0; i < t.length; i++) h = t.charCodeAt(i) + ((h << 5) - h);
                return '#' + ('00000' + (h & 0xFFFFFF).toString(16)).slice(-6);
            };
            var host = document.createElement('div');
            host.style.cssText = "position:fixed; bottom:20px; left:20px; z-index:2147483647; width:320px;";
            document.documentElement.appendChild(host);
            var shadow = host.attachShadow({ mode: 'open' });
            var bar = document.createElement('div');
            bar.style.cssText = "background:#111; color:#fff; padding:15px; border-radius:10px; font-family:sans-serif; box-shadow:0 10px 30px rgba(0,0,0,0.5); max-height:80vh; overflow-y:auto;";
            bar.innerHTML = '<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:10px;"><h3 style="margin:0;color:#0f0;">🧠 TRAINER (' + ctx.domain + ')</h3><button id="trn-toggle" style="background:#444;color:#fff;border:none;padding:4px 8px;font-size:10px;cursor:pointer;">PAUSE</button></div>' +
                '<div style="font-size:10px;color:#aaa;margin-bottom:5px;">Structure: ' + ctx.structure + '</div>' +
                '<div style="display:grid;grid-template-columns:1fr 1fr;gap:5px;margin-bottom:10px;">' + tags.map(function(t) { return '<button class="trn-btn" data-tag="' + t + '" style="border-left:4px solid ' + colorOf(t) + ';">' + t + '</button>'; }).join('') + '</div>' +
                '<button id="trn-save" style="width:100%;background:#0a0;color:#fff;border:none;padding:8px;border-radius:4px;cursor:pointer;">💾 Copy Config</button><div id="trn-status" style="margin-top:10px;font-size:11px;color:#aaa;">Active. Click field to train.</div>' +
                '<style>.trn-btn{background:#333;color:#fff;border:1px solid #555;padding:5px;cursor:pointer;font-size:11px;text-align:left;overflow:hidden;text-overflow:ellipsis}.trn-btn.active{background:#0f0;color:#000}</style>';
            shadow.appendChild(bar);
            var trap = function(e) { if (/^(mousedown|pointerdown|touchstart)$/.test(e.type)) e.preventDefault(); e.stopPropagation(); e.stopImmediatePropagation(); };
            ['mousedown', 'pointerdown', 'touchstart', 'click', 'mouseup', 'pointerup', 'keydown', 'keyup', 'wheel'].forEach(function(t) { host.addEventListener(t, trap, false); });
            var active = null, paused = false, data = [], selected = new Map(), lastHover = null, status = shadow.getElementById('trn-status');
            shadow.getElementById('trn-toggle').onclick = function() { paused = !paused; this.innerText = paused ? "RESUME" : "PAUSE"; status.innerText = paused ? "Paused. You can click freely." : "Active."; active = null; };
            bar.querySelectorAll('.trn-btn').forEach(function(b) {
                b.onclick = function() { if (paused) return; bar.querySelectorAll('.trn-btn').forEach(function(x) { x.classList.remove('active'); }); b.classList.add('active'); active = b.getAttribute('data-tag'); status.innerText = "Select element for: " + active; };
            });
            shadow.getElementById('trn-save').onclick = function() { navigator.clipboard.writeText(JSON.stringify(data, null, 2)); alert("Config copied! Paste into Sidebar."); };
            document.addEventListener('mousemove', function(e) {
                if (paused || !active) return;
                var stack = document.elementsFromPoint(e.clientX, e.clientY).filter(function(el) { return !host.contains(el) && el !== document.documentElement && el !== document.body && !(el.id || '').startsWith('iris-'); });
                var target = e.shiftKey && stack.length > 1 ? stack[1] : stack[0];
                if (lastHover && lastHover !== target && !lastHover.dataset.irisSelected) lastHover.style.outline = '';
                if (target && target !== lastHover) { target.style.outline = '2px dashed ' + colorOf(active); status.innerText = "Hovering <" + target.tagName + ">. Hold Shift to drill down."; lastHover = target; }
            });
            document.addEventListener('click', function(e) {
                if (paused || !active || host.contains(e.target)) return;
                e.preventDefault(); e.stopPropagation();
                var el = lastHover || e.target;
                if (/image|img/i.test(active) && el.tagName !== 'IMG') el = el.querySelector('img') || (el.parentElement && el.parentElement.querySelector('img')) || el;
                var cardSel = Cfg.sel(ctx.domain, ctx.structure, 'Card'), modalSel = Cfg.sel(ctx.domain, ctx.structure, 'Modal', '[role="dialog"]');
                var scope = (modalSel && el.closest(modalSel)) || (cardSel && el.closest(cardSel)) || document.body;
                var selStr = Heal.build(el, scope) || el.tagName.toLowerCase();
                var fp = Heur.fingerprint(el, scope); fp.primarySelector = selStr;
                if (selected.has(active)) { var prev = selected.get(active); prev.style.outline = ''; delete prev.dataset.irisSelected; data = data.filter(function(d) { return d.field !== active; }); }
                data.push({ domain: ctx.domain, type: ctx.structure, field: active, selector: selStr, fingerprint: fp });
                el.style.outline = '4px solid ' + colorOf(active); el.dataset.irisSelected = "true";
                selected.set(active, el);
                status.innerText = "Captured: " + active + " -> " + selStr;
                active = null;
                bar.querySelectorAll('.trn-btn').forEach(function(x) { x.classList.remove('active'); });
            }, true);
        }

        // Pre-flight census (what SHOULD be scraped), used for the "Missed Census Items" QA list
        function runCensus(ctx) {
            var census = new Set();
            var cards = Cfg.findAll(document, ctx.domain, ctx.structure, 'Card');
            if (!cards.length) cards = Dom.qa(document, 'li, [class*="card"], [class*="item"]').slice(0, 3000);
            cards.filter(function(c) { return !c.closest('aside, nav, [class*="sidebar"], [class*="menu-nav"]') && /\d/.test(Dom.raw(c)); }).forEach(function(c) {
                var hit = Cfg.find(c, ctx.domain, ctx.structure, 'Name', Verify.el.name);
                var el = hit ? hit.el : Dom.q(c, 'h3, h4, strong, [class*="name"], [class*="title"]');
                var name = el ? (Txt.lines(Dom.raw(el))[0] || '') : '';
                if (name.length > 2 && !Promo.isPromo(name)) census.add(name);
            });
            return census;
        }

        // =============================================================================
        // 17. SHARED ADAPTER TOOLKIT
        // =============================================================================
        var Adapter = {
            cleanImage: function(u) {
                if (!u) return '';
                u = String(u);
                if (u.indexOf('glovo.dhmedia.io') > -1 && u.indexOf('=') > -1) return u.split('=')[0];
                return u.split('?')[0];
            },
            // "Nuclear link stripper": card anchors navigate away instead of opening the modal
            stripAnchors: function(node) {
                var anchors = Dom.qa(node, 'a');
                if (node.tagName === 'A') anchors.push(node);
                var parent = node.closest('a');
                if (parent && anchors.indexOf(parent) === -1) anchors.push(parent);
                var saved = [];
                anchors.forEach(function(a) { var h = a.getAttribute('href'); if (h) { saved.push([a, h]); a.removeAttribute('href'); } });
                return function() { saved.forEach(function(s) { if (s[0].isConnected) s[0].setAttribute('href', s[1]); }); };
            },
            // The CARD name is the item's identity. A modal title may only confirm / extend it (or fill it when the card gave none);
            // anything unrelated (first option label, "Close", a cross-sell title) is rejected and the card name is kept.
            modalName: function(rec, text, where) {
                var t = Txt.clean(text || '');
                if (!t || !Verify.name(t)) return false;
                var a = Txt.key(rec.name || ''), b = Txt.key(t);
                if (!Rec.valid(rec, 'name') || !a) return Rec.set(rec, 'name', t, 'dom');
                if (a === b || (b.length > 2 && (a.indexOf(b) > -1 || b.indexOf(a) > -1)) || Txt.sameStart(rec.name, t, 8)) return Rec.set(rec, 'name', t, 'dom');
                Con.say('warn', '🛡️ CHECK · ' + (where || 'Popup') + ' title "' + t.substring(0, 40) + '" differs from the card "' + String(rec.name).substring(0, 40) + '" → keeping the card name');
                return false;
            },
            cardName: function(card, ctx) {
                // KERNEL PORT 1: direct title container lookup (immune to stale learned selectors)
                var titleEl = Dom.q(card, "[class*='titleContainer'] p, [class*='titleContainer'], [class*='ItemRow_title'], [class*='ItemTile_title'], [data-testid='product-row-name']");
                if (titleEl && Verify.name(Dom.text(titleEl))) return Txt.lines(Dom.raw(titleEl))[0] || Dom.text(titleEl);
                // KERNEL PORT 2: the card image alt usually carries the clean item name
                var imgAlt = Dom.q(card, 'img[alt]');
                if (imgAlt && Verify.name(imgAlt.getAttribute('alt'))) {
                    var altText = Txt.clean(imgAlt.getAttribute('alt'));
                    if (altText.length > 2 && !/image|product|glovo/i.test(altText)) return altText;
                }
                // KERNEL PORT 3: learned/default selector, but never an element that is a description
                var hit = Field.get(card, ctx, 'Name', function(el) {
                    var cls = String(el.className || '').toLowerCase();
                    if (cls.indexOf('description') > -1 || cls.indexOf('body2') > -1) return false;
                    if (el.closest('[class*="description"], [class*="Description"]')) return false;
                    return Verify.el.name(el);
                });
                if (hit) return Txt.lines(Dom.raw(hit.el))[0] || Dom.text(hit.el);
                var lines = Txt.lines(Dom.raw(card)).filter(function(l) { return l.length > 2 && /\p{L}/u.test(l) && !/^[-+]\d+(%|€|\$|lei|лв|zł)/i.test(l) && !Price.looksLikeOnlyPrice(l); });
                return lines[0] || '';
            },
            // Base price policy (kept from the old engines): ORIGINAL (pre-discount) price wins over promo price
            cardPrice: function(card, ctx, prefix) {
                prefix = prefix || '';
                var orig = Field.get(card, ctx, prefix + 'OriginalPrice', Verify.el.price);
                if (orig) return Price.normalize(Dom.text(orig.el));
                var std = Field.get(card, ctx, prefix + 'Price', Verify.el.price);
                if (std) {
                    var clone = std.el.cloneNode(true);
                    Dom.qa(clone, 'del, s, [data-testid*="before-discount"], [class*="originalPrice"]').forEach(function(x) { x.remove(); });
                    return Price.normalize(Dom.text(clone));
                }
                return '';
            },
            siblings: function(card, cardSel) {
                return Dom.qa(document, cardSel).filter(function(c) { return c !== card && c.isConnected; }).slice(0, 12);
            },
            emit: function(ctx, key, rec, node, category, multi) {
                rec.options = Opt.finalize(rec.options, rec);
                Store.add(key, rec, { node: node, category: category, multi: multi });
                var p = document.getElementById('iris-progress-text');
                if (p) p.innerText = String(rec.name).substring(0, 30);
                Iris.updateProgress(Store.recs.size, 0);
            },
            lockNavigation: function() {
                if (window.IRIS_NAV_LOCKED) return;
                window.addEventListener('beforeunload', function(e) { if (!Iris.stop) { e.preventDefault(); e.returnValue = 'Iris is actively scraping! Cancel to save the script.'; return e.returnValue; } });
                try { window.location.reload = function() { console.warn("🚨 IRIS PREVENTED A FATAL PAGE REFRESH!"); }; } catch (e) {}
                window.IRIS_NAV_LOCKED = true;
            },
            nutritionText: function(el) {
                if (!el) return '';
                var clone = el.cloneNode(true), ignore = ['none', 'n/a', '-', 'niciunul', 'fara', 'fără', 'nu', 'brak', 'żadne', 'ninguno', 'sin', 'nada', 'няма', 'нищо', 'null'];
                var rows = Dom.qa(clone, 'div[class*="gridTable"], div[class*="SpecsTable"]');
                if (!rows.length) rows = Dom.qa(clone, 'div').filter(function(d) { return d.children.length === 2 && d.children[0].tagName === 'DIV' && d.children[1].tagName === 'DIV'; });
                rows.forEach(function(r) { if (ignore.indexOf(Dom.text(r.children[1]).toLowerCase()) > -1) r.remove(); });
                Dom.qa(clone, 'h3, [class*="ExpanderHeader"]').forEach(function(h) { if (/informații|product info|informacje|información/i.test(Dom.text(h))) h.remove(); });
                return Dom.raw(clone).trim().replace(/\n{3,}/g, '\n\n');
            }
        };

        // =============================================================================
        // 18. ADAPTERS - PRE-FETCHED (Zscaler canvas isolation) / ChoiceQR / WooCommerce
        // =============================================================================
        var Prefetched = {
            match: function() {
                return !!((window._irisPreFetchedBase64 && window._irisPreFetchedBase64.length > 0) ||
                    (window._irisPreFetchedMeta && window._irisPreFetchedMeta.isIsolated));
            },
            // The page the user really wants (the isolation host only shows a picture of it)
            targetUrl: function() {
                if (window._irisPreFetchedMeta && window._irisPreFetchedMeta.realUrl) return window._irisPreFetchedMeta.realUrl;
                var m = location.href.match(/original_url=([^&]+)/);
                try { if (m) return decodeURIComponent(m[1]); } catch (e) {}
                return window._irisPreFetchedTargetUrl || location.href;
            },
            // Django-style menu JSON: [{ name, is_active, dishes:[{name, description, base_price, image, is_available, addons:[{name, price}]}],
            // subcategories:[{name, is_active, dishes:[...]}] }]. Category = the top-level one (as on Glovo/Wolt sub-folders).
            fromMenuJson: function(j, apiOrigin) {
                var out = [], cats = Array.isArray(j) ? j : ((j && (j.categories || j.results || j.data)) || []);
                var add = function(d, cat) {
                    var name = d && (d.name || d.title);
                    if (!name) return;
                    var img = d.image || d.image_url || '';
                    if (img && img.charAt(0) === '/') img = apiOrigin + img;
                    var opts = [];
                    (d.addons || d.add_ons || d.options || []).forEach(function(a) {
                        if (a && a.name) opts.push(Opt.pack('Add-ons', a.name, Price.normalize(a.price != null ? a.price : 0), { type: 'multiselect', min: 0, max: 0, eachMax: 1 }));
                    });
                    out.push({
                        seed: { name: name, price: d.base_price != null ? d.base_price : d.price, desc: d.description || '', image: img, options: opts, status: d.is_available === false ? 'UNAVAILABLE' : undefined },
                        cat: cat, src: 'api'
                    });
                };
                cats.forEach(function(c) {
                    if (!c || c.is_active === false) return;
                    var cn = c.name || 'Menu';
                    (c.dishes || c.items || c.products || []).forEach(function(d) { add(d, cn); });
                    (c.subcategories || []).forEach(function(s) {
                        if (!s || s.is_active === false) return;
                        (s.dishes || s.items || s.products || []).forEach(function(d) { add(d, cn); });
                    });
                });
                return out;
            },
            // JavaScript shop front (React/Vue shell): the menu is loaded by the browser from an API. Read the site's own script
            // files through the Google tunnel to find that API host + path, then fetch the menu there (public GET only).
            // Z4: When Gemma 4 is active, also harvests broader public catalog endpoint candidates and maps ANY JSON schema via Recon.
            api: async function(html, target, ctx, doc) {
                var origin = (target.match(/^(https?:\/\/[^\/]+)/i) || [])[1];
                if (!origin) return [];
                var srcs = [], hosts = [], paths = [], rawCandidates = [];
                var badEpRe = /order|checkout|cart|pay|stripe|paypal|login|auth|signup|register|track|analytics|gtag|sentry|hotjar|cookie|consent|feedback|review|font|\.css|\.png|\.jpg|\.jpeg|\.webp|\.svg|\.ico|\.woff|\.js(\?|$)/i;
                (html.match(/<script[^>]+src=["'][^"']+["']/gi) || []).forEach(function(t) {
                    var u = (t.match(/src=["']([^"']+)/i) || [])[1];
                    try { if (u) srcs.push(new URL(u, origin + '/').href); } catch (e) {}
                });
                // Scan HTML itself for public JSON/API URL hints (e.g. data-api-url, /menu.json, /v1/...)
                (html.match(/["'`]((?:https?:\/\/[^"'`\s]+|\/[a-z0-9\/_-]+)(?:menu|catalog|product|dish|item|store|shop)[a-z0-9\/_.-]*(?:\.json)?)["'`]/gi) || []).slice(0, 20).forEach(function(m) {
                    var clean = m.replace(/["'`]/g, '');
                    if (!badEpRe.test(clean)) rawCandidates.push(clean);
                });

                for (var i = 0; i < Math.min(srcs.length, 6); i++) {
                    var js = await Dom.jsonp(srcs[i], 30000);
                    if (!js) continue;
                    (js.match(/["'`](?:https?:\/\/)?(api\.[a-z0-9-]+(?:\.[a-z0-9-]+)+)["'`]/gi) || []).forEach(function(m) { hosts.push(m.replace(/["'`]/g, '').replace(/^https?:\/\//, '')); });
                    (js.match(/["'`](\/api\/[a-z0-9\/_-]*(?:menu|catalog|products?)[a-z0-9\/_-]*)["'`]/gi) || []).forEach(function(m) { if (!badEpRe.test(m)) paths.push(m.replace(/["'`]/g, '')); });
                    // Z4: Collect broader public catalog path/URL candidates for Gemma 4 endpoint picker
                    if (Recon.isReady()) {
                        (js.match(/["'`]((?:https?:\/\/[a-z0-9.-]+)?\/(?:api|v\d+|public|store|cdn|data|menu|catalog|wp-json)[a-z0-9\/_.-]{2,80})["'`]/gi) || []).slice(0, 25).forEach(function(m) {
                            var clean = m.replace(/["'`]/g, '');
                            if (!badEpRe.test(clean) && !/\$\{|\{|\}|%s/.test(clean)) rawCandidates.push(clean);
                        });
                    }
                }
                var hostName = origin.replace(/^https?:\/\//, ''), root = hostName.split('.').slice(-2).join('.');
                var apiHosts = Array.from(new Set(hosts.concat(['api.' + root]))).map(function(h) { return 'https://' + h; }).concat([origin]);
                var apiPaths = Array.from(new Set(paths.concat(['/api/menu/']))).slice(0, 4);
                var fetchedBlobs = [];
                for (var h = 0; h < apiHosts.length && h < 5; h++) {
                    for (var p = 0; p < apiPaths.length; p++) {
                        var url = apiHosts[h] + apiPaths[p], txt = await Dom.jsonp(url, 20000), json = null;
                        if (!txt || txt.charAt(0) === '<') continue;
                        try { json = JSON.parse(txt); } catch (e) { continue; }
                        var list = Prefetched.fromMenuJson(json, apiHosts[h]);
                        if (list.length) { Con.say('ok', '🛰️ FIREWALL BYPASS · Menu fetched through the Google tunnel: ' + list.length + ' dish(es) found (' + url + ')'); Story.add('Website_API_JSON', 'All', '-', 'Menu read from ' + url + ' through the Google tunnel.'); return list; }
                        if (txt.length >= 1200 && txt.length <= 1500000) fetchedBlobs.push({ id: 'pf_api_' + fetchedBlobs.length, label: 'API:' + url.slice(-55), size: txt.length, data: json });
                    }
                }

                // Z4: Ask Gemma 4 to pick top 3 public read-only catalog URLs and map ANY returned JSON shape via Recon
                if (Recon.isReady() && ctx) {
                    var uniqCands = Array.from(new Set(rawCandidates)).slice(0, 35);
                    if (uniqCands.length) {
                        var pick = await AI.ask('recon_pf_endpoints', Prompts.reconPrefetchedEndpoints(origin, uniqCands), { json: true, preferNativeJson: true });
                        var pickedUrls = (pick && Array.isArray(pick.urls)) ? pick.urls.slice(0, 3) : [];
                        for (var ui = 0; ui < pickedUrls.length && !Iris.stop; ui++) {
                            var absUrl = '';
                            try { absUrl = new URL(pickedUrls[ui], origin + '/').href; } catch (e) { continue; }
                            if (badEpRe.test(absUrl)) continue;
                            var bodyTxt = await Dom.jsonp(absUrl, 20000);
                            if (!bodyTxt || bodyTxt.charAt(0) === '<') continue;
                            try {
                                var parsedJson = JSON.parse(bodyTxt);
                                var list2 = Prefetched.fromMenuJson(parsedJson, new URL(absUrl).origin);
                                if (list2.length) {
                                    Con.say('ok', '🛰️ [Zscaler + Gemma 4 API]: ' + list2.length + ' dish(es) from ' + absUrl);
                                    return list2;
                                }
                                if (bodyTxt.length >= 1200 && bodyTxt.length <= 1500000) {
                                    fetchedBlobs.push({ id: 'pf_g4_' + ui, label: 'API:' + absUrl.slice(-55), size: bodyTxt.length, data: parsedJson });
                                }
                            } catch (e) {}
                        }
                    }
                    if (fetchedBlobs.length) {
                        var mappedCount = await Recon.tryJsonExtract(ctx, doc, fetchedBlobs);
                        if (mappedCount >= 3) return [{ _alreadyEmitted: true }];
                    }
                }
                return [];
            },
            // Menu JSON the SERVER already fetched (universal structured items OR Django-style menu JSON)
            serverApi: function() {
                var a = window._irisPreFetchedApi;
                if (!a || !a.b64) return [];
                try {
                    var bin = atob(a.b64), bytes = new Uint8Array(bin.length);
                    for (var i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
                    var parsed = JSON.parse(new TextDecoder('utf-8').decode(bytes));
                    var apiOrigin = (a.url.match(/^(https?:\/\/[^\/]+)/i) || [])[1] || '';

                    // 1. Universal structured envelope from code.gs (irisBuildPreFetchedPayload_)
                    if (parsed && Array.isArray(parsed.items)) {
                        var list = parsed.items.filter(function(it) { return it && it.name; }).map(function(it) {
                            return {
                                seed: {
                                    name: it.name,
                                    price: it.price,
                                    desc: it.desc || '',
                                    image: it.image || '',
                                    options: Array.isArray(it.options) ? it.options : [],
                                    status: it.status,
                                    sku: it.sku
                                },
                                cat: it.cat || 'Menu',
                                src: parsed.source === 'nuxt3_ssr' || parsed.source === 'next_data' ? 'hydration' : 'api'
                            };
                        });
                        if (list.length) {
                            Con.say('ok', '🛰️ FIREWALL BYPASS · Menu fetched through the Google tunnel (' + (parsed.source || 'server') + '): ' + list.length + ' dish(es) found (' + a.url + ')');
                            Story.add('Website_API_JSON', 'All', '-', 'Menu + options extracted on Google servers (' + (parsed.source || 'server') + ') from ' + a.url);
                        }
                        return list;
                    }

                    // 2. Legacy Django-style JSON [{ name, dishes: [...] }]
                    var legacyList = Prefetched.fromMenuJson(parsed, apiOrigin);
                    if (legacyList.length) {
                        Con.say('ok', '🛰️ FIREWALL BYPASS · Menu fetched through the Google tunnel: ' + legacyList.length + ' dish(es) found (' + a.url + ')');
                        Story.add('Website_API_JSON', 'All', '-', 'Menu read from ' + a.url + ' by the Google server.');
                    }
                    return legacyList;
                } catch (e) {
                    Con.say('warn', '⚠️ FIREWALL BYPASS · The menu data could not be read: ' + e.message);
                    return [];
                }
            },
            decode: function() {
                try {
                    var bin = atob(window._irisPreFetchedBase64), bytes = new Uint8Array(bin.length);
                    for (var i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
                    return new TextDecoder("utf-8").decode(bytes);
                } catch (e) { console.error("🔥 Base64 Decode Error:", e); return ''; }
            },
            // Z5: Clear, honest root-cause diagnosis when pre-fetched static HTML genuinely contains no menu
            diagnoseEmpty: function(html, doc, meta, targetUrl) {
                if (meta && meta.statusCode && meta.statusCode !== 200) {
                    var msg = meta.error === 'bot_gate'
                        ? ('Target server returned HTTP ' + meta.statusCode + ' with bot/WAF protection (Cloudflare/CAPTCHA) for ' + targetUrl + ' — cannot be read via static pre-fetch.')
                        : ('Target server returned HTTP ' + meta.statusCode + ' for ' + targetUrl + ' (no HTML menu delivered).');
                    Iris.log('⚠️ Zscaler pre-fetch: ' + msg, 'error');
                    QA.notes.push(msg);
                    Story.add('Prefetched_Diagnosis', 'All', '-', msg);
                    return;
                }
                if (meta && meta.error && !html) {
                    var errMsg = 'Server pre-fetch failed for ' + targetUrl + ': ' + meta.error;
                    Iris.log('⚠️ Zscaler pre-fetch: ' + errMsg, 'error');
                    QA.notes.push(errMsg);
                    Story.add('Prefetched_Diagnosis', 'All', '-', errMsg);
                    return;
                }
                if (doc) {
                    if (/cloudflare|cf-browser-verification|turnstile|g-recaptcha|hcaptcha|perimeterx|datadome|attention required/i.test(html.slice(0, 8000))) {
                        var botMsg = 'The fetched page is a bot/CAPTCHA challenge page (cannot be bypassed automatically).';
                        Iris.log('⚠️ Zscaler pre-fetch: ' + botMsg, 'error');
                        QA.notes.push(botMsg);
                        Story.add('Prefetched_Diagnosis', 'All', '-', botMsg);
                        return;
                    }
                    var menuIframes = Dom.qa(doc, 'iframe[src]').map(function(fr) { return fr.getAttribute('src') || ''; }).filter(function(s) {
                        return s && !/google|doubleclick|facebook|recaptcha|youtube|vimeo|maps\.|hotjar|cookie/i.test(s);
                    });
                    if (menuIframes.length) {
                        var ifrMsg = 'No inline menu found, but an embedded menu iframe was detected: ' + menuIframes[0] + ' — try opening that URL directly.';
                        Iris.log('🖼️ Zscaler pre-fetch: ' + ifrMsg, 'warn');
                        QA.notes.push(ifrMsg);
                        Story.add('Prefetched_Diagnosis', 'All', '-', ifrMsg);
                        return;
                    }
                    var pdfLinks = Dom.qa(doc, 'a[href*=".pdf" i]').map(function(a) {
                        try { return new URL(a.getAttribute('href'), targetUrl).href; } catch (e) { return a.getAttribute('href') || ''; }
                    }).filter(Boolean);
                    if (pdfLinks.length) {
                        var pdfMsg = 'No HTML menu found, but a PDF menu link was detected: ' + pdfLinks[0] + ' — use IRIS PDF workflow.';
                        Iris.log('📄 Zscaler pre-fetch: ' + pdfMsg, 'warn');
                        QA.notes.push(pdfMsg);
                        Story.add('Prefetched_Diagnosis', 'All', '-', pdfMsg);
                        return;
                    }
                }
                var spaMsg = 'Pre-fetched HTML (' + (html ? html.length : 0) + ' chars) contains no readable menu (likely a client-side JS-rendered SPA with private APIs).';
                Iris.log('⚠️ Zscaler pre-fetch: ' + spaMsg, 'error');
                QA.notes.push(spaMsg);
                Story.add('Prefetched_Diagnosis', 'All', '-', spaMsg);
            },

            run: async function() {
                var target = Prefetched.targetUrl();
                var meta = window._irisPreFetchedMeta || null;
                var html = Prefetched.decode();
                var hostDomain = Recon.hostDomain(target);
                var ctx = Ctx.set(hostDomain || 'Prefetched', 'General');

                // Z5: If server fetch failed (HTTP 403/503/bot gate/network error), report cleanly instead of scraping blank canvas
                if (!html) {
                    Prefetched.diagnoseEmpty('', null, meta, target);
                    return false;
                }

                Iris.log("Parsing pre-fetched cloud HTML (" + hostDomain + ")...", 'phase');
                var items = Prefetched.serverApi();
                var doc = new DOMParser().parseFromString(html, 'text/html');
                var origin = (target.match(/^(https?:\/\/[^\/]+)/i) || [])[1] || '';

                // Fast zero-AI extractors (preserved verbatim + Shopify + Structured JSON-LD)
                if (!items.length) {
                    var nd = html.match(/<script id="__NEXT_DATA__" type="application\/json">([\s\S]*?)<\/script>/);
                    if (nd) {
                        try {
                            var app = (JSON.parse(nd[1]).props || {}).app || null;
                            if (app && (app.menu || app.categories)) {
                                var catMap = {};
                                (app.categories || []).forEach(function(c) { catMap[c._id] = c.name || "General"; });
                                (app.menu || []).forEach(function(it) {
                                    if (it.name) items.push({ seed: { name: it.name, price: it.price ? Price.fromMinor(it.price) : '', desc: it.description || '', image: it.media && it.media[0] && it.media[0].url ? it.media[0].url : '' }, cat: catMap[it.category] || 'Menu', src: 'hydration' });
                                });
                            }
                        } catch (e) { console.warn("⚠️ __NEXT_DATA__ parse error:", e); }
                    }
                }
                if (!items.length) {
                    var db = html.match(/menuDatabase\s*:\s*(\[\s*\{[\s\S]*?\}\s*\])\s*,\s*\/\//) || html.match(/menuDatabase\s*:\s*(\[\s*\{[\s\S]*?\}\s*\])/);
                    if (db) {
                        try {
                            JSON.parse(db[1].replace(/(\w+)\s*:/g, '"$1":').replace(/'/g, '"')).forEach(function(it) {
                                if (it.name) items.push({ seed: { name: it.name, price: String(it.price || ''), desc: it.desc && it.desc !== 'no description' ? it.desc : '' }, cat: it.cat || 'Menu', src: 'hydration' });
                            });
                        } catch (e) { console.warn("⚠️ JS Database match found, but JSON parsing failed.", e); }
                    }
                }
                // U1 + Z2: Shopify fast-path over Dom.jsonp (0 AI)
                if (!items.length && origin && Shopify.detect(doc, html)) {
                    var shEmitted = await Shopify.run(ctx, target, async function(u) {
                        var t = await Dom.jsonp(u, 15000);
                        return t ? JSON.parse(t) : null;
                    });
                    if (shEmitted >= 3) {
                        Iris.log('📊 Pre-fetched Shopify parser extracted ' + Store.recs.size + ' items', 'info');
                        return true;
                    }
                }
                // WooCommerce Store API over Dom.jsonp (0 AI)
                if (!items.length && origin && (html.indexOf('wp-content') > -1 || html.indexOf('woocommerce') > -1)) {
                    var body = await Dom.jsonp(origin + '/wp-json/wc/store/v1/products?per_page=100', 10000) || await Dom.jsonp(origin + '/wp-json/wc/store/products?per_page=100', 10000);
                    try {
                        var wooList = body ? JSON.parse(body) : [];
                        if (Array.isArray(wooList)) {
                            wooList.forEach(function(p) {
                                var seed = Woo.toSeed(p);
                                if (seed.name) items.push({ seed: seed, cat: p.categories && p.categories[0] ? Woo.decode(p.categories[0].name) : 'General', src: 'api' });
                            });
                        }
                    } catch (e) { console.warn("⚠️ WooCommerce tunnel parse failed", e); }
                }
                // Z2: Deterministic Structured JSON-LD Product listing + Z3 pagination over Dom.jsonp (0 AI)
                if (!items.length && Structured.enabled()) {
                    var slItems = Structured.items(doc);
                    var hasMenuLd = Structured.nodes(doc).some(function(n) { return /Menu/.test([].concat(n['@type'] || '').join(',')); });
                    if (slItems.length >= IRIS.STRUCTURED_MIN_ITEMS && !hasMenuLd) {
                        var slSeen = new Set();
                        var heading1 = Txt.clean((Dom.q(doc, 'main h1, h1') || {}).textContent || '');
                        var pushSl = function(arr, fallbackH) {
                            var added = 0;
                            arr.forEach(function(it) {
                                var k = Structured.keyOf(it);
                                if (slSeen.has(k)) return;
                                slSeen.add(k); added++;
                                items.push({ seed: { name: it.name, price: it.price, desc: it.desc, image: it.image, sku: it.sku || undefined }, cat: it.cat || fallbackH || 'General', src: 'hydration' });
                            });
                            return added;
                        };
                        pushSl(slItems, heading1);
                        var pfPag = Structured.learnPagination(slItems.length, doc, target);
                        if (pfPag && origin) {
                            Con.say('info', '🧱 [Zscaler · Structured Pagination]: Learned page link ("' + pfPag.linkText + '") → fetching up to 12 pages via tunnel...');
                            for (var pn = pfPag.curPage + 1; pn <= pfPag.curPage + 11 && !Iris.stop; pn++) {
                                if (pfPag.expectedPages && pn > pfPag.expectedPages) break;
                                await wait(1000);
                                var pgHtml = await Dom.jsonp(pfPag.mk(pn), 15000);
                                if (!pgHtml) break;
                                var pgDoc = new DOMParser().parseFromString(pgHtml, 'text/html');
                                var pgItems = Structured.items(pgDoc);
                                if (!pgItems.length) break;
                                var freshN = pushSl(pgItems, heading1);
                                if (freshN / pgItems.length < 0.9 || pgItems.length < slItems.length * 0.5) break;
                            }
                        }
                        if (items.length) Con.say('ok', '🧱 [Zscaler · Structured]: Extracted ' + items.length + ' product(s) from JSON-LD (0 AI calls).');
                    }
                }

                // Z1: Lazy Gemma 4 Boot — ONLY runs if all zero-AI fast paths above returned 0 items!
                if (!items.length && Store.recs.size === 0 && AI.mode === 'off') {
                    await AI.probe();
                    window.IS_MULTI_AGENT_CAPABLE = AI.mode !== 'off';
                    window._irisGeminiActiveDisplayFlag = AI.mode !== 'off' ? ("🟢 ACTIVE (" + AI.modelName + ")") : "🔴 INACTIVE";
                    if (AI.mode !== 'off') Con.say('ok', '🤖 [Zscaler + ' + AI.modelName + ']: Lazy-booted local AI for deep pre-fetched HTML/JSON extraction.');
                }

                // Z2: Universal Inline JSON / Hydration / Inertia data-page Mapper (Gemma 4)
                if (!items.length && Store.recs.size === 0 && Recon.isReady()) {
                    var inlineCount = await Recon.tryJsonExtract(ctx, doc);
                    if (inlineCount >= 3) {
                        Iris.log('📊 Pre-fetched Recon JSON extracted ' + Store.recs.size + ' items', 'info');
                        return true;
                    }
                }

                // Z4: Public Catalog API Discovery (existing regex + Gemma 4 endpoint picker + Recon JSON mapper)
                if (!items.length && Store.recs.size === 0) {
                    var apiRes = await Prefetched.api(html, target, ctx, doc);
                    if (apiRes.length && apiRes[0]._alreadyEmitted) {
                        Iris.log('📊 Pre-fetched API + Recon extracted ' + Store.recs.size + ' items', 'info');
                        return true;
                    }
                    items = apiRes;
                }

                // Z2 + Z3: Recon DOM Recipe Synthesizer + Price Matrix + Subpages / Pagination on parsed doc
                if (!items.length && Store.recs.size === 0) {
                    var pfSeen = new Set();
                    var scrapeParsedDoc = function(pDoc, recipe, fallbackCat) {
                        if (!pDoc || !pDoc.body) return 0;
                        var added = 0;
                        var defaultSel = 'section[data-menu-section] a[href], .product-card, .x9_box, li[class*="item"], [class*="card"]:not([class*="cards"]):not([class*="card-list"]):not([class*="card-grid"])';
                        var cards = (recipe && recipe.cardSel) ? Dom.qa(pDoc, recipe.cardSel).filter(function(el) { return !Recon.isChromeNode(el) && Dom.raw(el).length >= 5; }) : [];
                        if (!cards.length) {
                            cards = Dom.qa(pDoc, defaultSel).filter(function(el) {
                                if (Recon.isChromeNode(el)) return false;
                                var raw = Dom.raw(el);
                                return (Price.CURRENCY_RE.test(raw) && !!Price.parse(raw)) || el.matches('.product-card, .x9_box');
                            });
                        }
                        cards = cards.filter(function(c) { return !cards.some(function(o) { return o !== c && c.contains(o); }); });
                        var secOpts = {
                            cardSel: (recipe && recipe.cardSel) ? recipe.cardSel : defaultSel,
                            headSel: (recipe && recipe.categoryHeadingSel ? recipe.categoryHeadingSel + ', ' : '') + '.menu-category, h2, h3, [class*="category"]',
                            containerSel: 'section, [data-testid*="category"]',
                            chromeSel: '[role="dialog"], aside, nav, footer, header'
                        };
                        cards.forEach(function(card) {
                            var nameEl = (recipe && recipe.nameSel ? Dom.q(card, recipe.nameSel) : null) || Dom.q(card, 'h3, h2, h4, strong, b, [class*="title"], [class*="name"]');
                            var name = Txt.clean(nameEl ? Dom.text(nameEl) : (Txt.lines(Dom.raw(card))[0] || ''));
                            if (name.length < 2) return;
                            var matrix = Recon.extractPriceMatrix(card, recipe);
                            var priceTxt = matrix ? matrix.basePrice : ((recipe && recipe.priceSel ? Dom.text(Dom.q(card, recipe.priceSel)) : '') || Dom.text(Dom.q(card, '[class*="price"]')));
                            if (!priceTxt || !Price.parse(priceTxt)) {
                                var pl = Dom.qa(card, 'span, div, p, strong, b, td').find(function(el) { return el.children.length === 0 && Dom.text(el).length <= 35 && Price.CURRENCY_RE.test(Dom.text(el)) && !!Price.parse(Dom.text(el)); });
                                if (pl) priceTxt = Dom.text(pl);
                            }
                            var descEl = (recipe && recipe.descSel ? Dom.q(card, recipe.descSel) : null) || Dom.q(card, '[class*="desc"], p');
                            var desc = descEl ? Txt.clean(Dom.text(descEl)) : '';
                            if (Txt.key(desc) === Txt.key(name)) desc = '';
                            var imgEl = (recipe && recipe.imageSel) ? Dom.q(card, recipe.imageSel) : Dom.q(card, 'img');
                            var imgSrc = (imgEl && (imgEl.getAttribute('src') || imgEl.getAttribute('data-src'))) || '';
                            if (imgSrc && imgSrc.charAt(0) === '/' && origin) imgSrc = origin + imgSrc;
                            var cat = Sections.categoryOf(card, secOpts) || fallbackCat || 'Menu';
                            var dk = Txt.key(name) + '|' + (priceTxt || '') + '|' + Txt.key(cat);
                            if (pfSeen.has(dk)) return;
                            pfSeen.add(dk);
                            items.push({
                                seed: { name: name, price: Price.normalize(priceTxt), desc: desc, image: Adapter.cleanImage(imgSrc), options: matrix ? matrix.options : [] },
                                cat: cat,
                                src: 'dom'
                            });
                            added++;
                        });
                        return added;
                    };

                    var pfRecipe = await Recon.synthesizeDomRecipe(ctx, doc, hostDomain);
                    var firstPfCount = scrapeParsedDoc(doc, pfRecipe, '');

                    // Z3: Follow numbered pagination OR category subpages via Dom.jsonp
                    if (firstPfCount >= 3 && origin && !Iris.stop) {
                        var domPfPag = Structured.learnPagination(firstPfCount, doc, target);
                        if (domPfPag) {
                            Con.say('info', '🧭 [Zscaler · DOM Pagination]: Crawling up to 12 pages via tunnel...');
                            for (var dp = domPfPag.curPage + 1; dp <= domPfPag.curPage + 11 && !Iris.stop; dp++) {
                                if (domPfPag.expectedPages && dp > domPfPag.expectedPages) break;
                                await wait(1000);
                                var pgH = await Dom.jsonp(domPfPag.mk(dp), 15000);
                                if (!pgH) break;
                                var pgD = new DOMParser().parseFromString(pgH, 'text/html');
                                var pgAdded = scrapeParsedDoc(pgD, pfRecipe, Dom.text(Dom.q(pgD, 'main h1, h1')) || '');
                                if (pgAdded === 0 || pgAdded < firstPfCount * 0.35) break;
                            }
                        }
                    }

                    if (items.length < 3 && origin && Recon.isReady() && !Iris.stop) {
                        var pfNav = await Recon.discoverNavigation(ctx, doc, target);
                        if (pfNav.navType === 'category_subpages' && Array.isArray(pfNav.categoryUrls) && pfNav.categoryUrls.length) {
                            var badU = /cart|checkout|login|register|account|contact|about|privacy|terms|cookie|blog|career|reserv|book|table|gallery|review|faq|mailto:|tel:/i;
                            var subUrls = [], seenU = new Set([target]);
                            pfNav.categoryUrls.forEach(function(ru) {
                                try {
                                    var pu = new URL(ru, origin + '/');
                                    if (pu.origin !== origin || badU.test(pu.pathname)) return;
                                    var hc = pu.href.split('#')[0];
                                    if (!seenU.has(hc)) { seenU.add(hc); subUrls.push(hc); }
                                } catch (e) {}
                            });
                            subUrls = subUrls.slice(0, 12);
                            if (subUrls.length) {
                                Con.say('info', '🌐 [Zscaler · Subpages]: Fetching ' + subUrls.length + ' category page(s) via tunnel...');
                                for (var si = 0; si < subUrls.length && !Iris.stop; si++) {
                                    var sh = await Dom.jsonp(subUrls[si], 15000);
                                    if (!sh) continue;
                                    var sd = new DOMParser().parseFromString(sh, 'text/html');
                                    var sCat = Dom.text(Dom.q(sd, 'main h1, h1')) || Txt.clean(decodeURIComponent(new URL(subUrls[si]).pathname.split('/').filter(Boolean).pop() || '').replace(/[-_]+/g, ' '));
                                    if (!pfRecipe) pfRecipe = await Recon.synthesizeDomRecipe(ctx, sd, hostDomain);
                                    scrapeParsedDoc(sd, pfRecipe, sCat);
                                    await wait(350);
                                }
                            }
                        }
                    }
                }

                // Final unchanged deterministic h2/h3 fallback if everything above found 0 items (zero regression for non-AI)
                if (!items.length && Store.recs.size === 0) {
                    var roots = [doc.body];
                    Dom.qa(doc, 'template').forEach(function(t) { if (t.content) roots.push(t.content); });
                    var seen = new Set();
                    roots.forEach(function(root) {
                        var curCat = 'Menu';
                        Dom.qa(root, 'h2, h3, h4, [class*="category"], [class*="title"], [class*="name"]').forEach(function(el) {
                            var t = (Txt.lines(el.textContent)[0] || '');
                            if (t.length < 2) return;
                            var parent = el.closest('div, li, article, tr, a') || el.parentElement;
                            var pt = parent ? parent.textContent || '' : '';
                            var hasPrice = (Price.CURRENCY_RE.test(pt) || /[¢₵]|\bghs\b/i.test(pt)) && !!Price.parse(pt);

                            if (!hasPrice && (el.tagName === 'H2' || /category|section/i.test(String(el.className || '')))) {
                                if (!Promo.isPromo(t) && !Promo.isAllItems(t)) curCat = t;
                                return;
                            }
                            if (!hasPrice || t.length < 3 || seen.has(t + '|' + curCat)) return;
                            seen.add(t + '|' + curCat);
                            var dn = parent.querySelector('p, [class*="desc"]');
                            var im = parent.querySelector('img');
                            items.push({
                                seed: {
                                    name: t,
                                    price: Price.normalize(pt),
                                    desc: dn ? Txt.clean(dn.textContent) : '',
                                    image: im ? (im.getAttribute('src') || im.getAttribute('data-src') || '') : ''
                                },
                                cat: curCat,
                                src: 'dom'
                            });
                        });
                    });
                }

                items.forEach(function(it, i) {
                    var key = Store.keyFor({ name: it.seed.name }) + '#' + i;
                    Adapter.emit(ctx, key, Rec.make(it.seed, it.src), null, it.cat, false);
                });
                if (!Store.recs.size) {
                    Prefetched.diagnoseEmpty(html, doc, meta, target);
                }
                Iris.log('📊 Pre-fetched parser extracted ' + Store.recs.size + ' items', 'info');
                return true;
            }
        };

        var ChoiceQr = {
            match: function() { return !!(window.__NEXT_DATA__ && window.__NEXT_DATA__.props && window.__NEXT_DATA__.props.app && window.__NEXT_DATA__.props.app.menu); },
            run: async function() {
                Iris.log("ChoiceQR API Sniper (Memory Scan)", 'phase');
                var ctx = Ctx.set('ChoiceQR', 'General');
                await wait(800);
                var app = window.__NEXT_DATA__.props.app, menus = [].concat(app.menu || []), cats = [].concat(app.categories || []);
                var sections = app.sections || [];
                for (var i = 0; i < sections.length; i++) {
                    var sec = sections[i];
                    if (app.currentSection && sec.hurl === app.currentSection.hurl) continue;
                    Iris.log('Syncing Section: ' + (sec.name || sec.hurl) + '...', 'info');
                    try {
                        var html = await (await fetch(location.origin + '/delivery/' + sec.hurl)).text();
                        var m = html.match(/<script id="__NEXT_DATA__" type="application\/json">([\s\S]*?)<\/script>/);
                        var sa = m ? ((JSON.parse(m[1]).props || {}).app || {}) : {};
                        if (sa.menu) menus.push.apply(menus, sa.menu);
                        if (sa.categories) cats.push.apply(cats, sa.categories);
                    } catch (e) {}
                }
                var catMap = {};
                cats.forEach(function(c) { catMap[c._id] = c.name || "General"; });
                var unique = new Map();
                menus.forEach(function(it) { unique.set(it._id || (it.name + it.price), it); });
                unique.forEach(function(it, id) {
                    if (!it.name) return;
                    var options = [], visited = new Set();
                    var scan = function(obj, parentKey) {
                        if (!obj || typeof obj !== 'object' || visited.has(obj)) return;
                        visited.add(obj);
                        if (Array.isArray(obj)) {
                            obj.forEach(function(v) {
                                if (v && typeof v === 'object') {
                                    if (v.name && (v.price !== undefined || v.basePrice !== undefined)) {
                                        options.push({ group: parentKey.charAt(0).toUpperCase() + parentKey.slice(1), name: v.name, price: Price.fromMinor(v.price !== undefined ? v.price : (v.basePrice || 0)), group_type: 'multiselect', group_min: 0, group_max: 0, group_each_max: 1 });
                                    } else scan(v, parentKey);
                                }
                            });
                        } else {
                            for (var k in obj) { if (['media', 'webp', 'marketing', 'seo', 'externalMedia'].indexOf(k) === -1) scan(obj[k], k); }
                        }
                    };
                    scan(it, 'Options');
                    var rec = Rec.make({ name: it.name, price: it.price ? Price.fromMinor(it.price) : '', desc: it.description || '', image: it.media && it.media[0] && it.media[0].url ? it.media[0].url : '', options: options }, 'hydration');
                    Story.add('React_Fiber_Memory', 'All', it.name, 'Extracted from __NEXT_DATA__ memory.');
                    Adapter.emit(ctx, 'id:' + id, rec, null, catMap[it.category] || 'General', false);
                });
                Iris.log('Secured ' + Store.recs.size + ' items with memory scan.', 'info');
                return true;
            }
        };

        var Woo = {
            match: function() {
                if (document.body && document.body.className.indexOf('woocommerce') > -1) return true;
                if (window.wc_add_to_cart_params || window.woocommerce_params) return true;
                return !!document.querySelector('link[href*="woocommerce"], script[src*="woocommerce"], .woocommerce, .wc-block-grid, .wc-block-components-product-name');
            },
            decode: function(h) { var t = document.createElement("textarea"); t.innerHTML = h || ''; return t.value; },
            money: function(pr) {
                if (!pr) return '';
                var minor = pr.currency_minor_unit != null ? pr.currency_minor_unit : 2;
                // Prefer regular (pre-discount) price over sale price, matching IRIS pricing policy
                var raw = (pr.regular_price != null && pr.regular_price !== '' && Number(pr.regular_price) > 0) ? pr.regular_price : pr.price;
                if (raw === undefined || raw === null || raw === '') return '';
                return Price.fromMinor(raw, minor);
            },
            toSeed: function(p) {
                var baseStr = Woo.money(p.prices);
                var baseNum = parseFloat(baseStr) || 0;
                var opts = [];
                (p.variations || []).forEach(function(v) {
                    var attrs = Array.isArray(v.attributes) ? v.attributes : [];
                    var gName = (attrs[0] && attrs[0].name) ? Woo.decode(attrs[0].name) : 'Variant';
                    var vName = Woo.decode(attrs.map(function(a) { return a.value; }).filter(Boolean).join(' / '));
                    if (!vName) return;
                    var vPriceStr = Woo.money(v.prices);
                    var vNum = parseFloat(vPriceStr) || 0;
                    var delta = (vNum > 0 && baseNum > 0 && vNum >= baseNum) ? Price.format(Math.max(0, vNum - baseNum)) : (vPriceStr || '0');
                    opts.push(Opt.pack(gName, vName, delta, { type: 'multiselect', min: 1, max: 1, eachMax: 1 }));
                });
                return {
                    name: Woo.decode(p.name || (p.title && p.title.rendered) || ''),
                    price: baseStr,
                    desc: Woo.decode(String(p.short_description || p.description || '').replace(/(<([^>]+)>)/gi, ' ').replace(/\s+/g, ' ').trim()),
                    image: p.images && p.images[0] ? Adapter.cleanImage(p.images[0].src) : '',
                    sku: p.sku || undefined,
                    options: opts
                };
            },
            run: async function() {
                Iris.log("WooCommerce API Sniper Mode", 'phase');
                var ctx = Ctx.set('WooCommerce', 'General');
                var eps = ['/wp-json/wc/store/v1/products', '/wp-json/wc/store/products', '/wp-json/wp/v2/product'], ep = null;
                for (var i = 0; i < eps.length && !ep; i++) {
                    try {
                        var probe = await fetch(location.origin + eps[i] + '?per_page=1');
                        if (probe.ok) {
                            var sample = await probe.json();
                            if (Array.isArray(sample) && sample.length > 0) ep = eps[i];
                        }
                    } catch (e) {}
                }
                if (!ep) { Con.say('warn', '⚠️ WooCommerce Store API unavailable → falling back to Structured / Recon DOM scrape.'); return false; }

                var collected = [];
                for (var page = 1; page < 200 && !Iris.stop; page++) {
                    Iris.log('Fetching WooCommerce API Page ' + page + '...', 'info');
                    var data;
                    try { var res = await fetch(location.origin + ep + '?per_page=50&page=' + page); if (!res.ok) break; data = await res.json(); } catch (e) { break; }
                    if (!Array.isArray(data) || !data.length) break;
                    data.forEach(function(p) {
                        var seed = Woo.toSeed(p);
                        if (seed.name) {
                            collected.push({
                                key: 'id:' + (p.id || Txt.key(seed.name)),
                                id: p.id,
                                rawVariations: Array.isArray(p.variations) ? p.variations : [],
                                seed: seed,
                                cat: Woo.decode(p.categories && p.categories[0] ? p.categories[0].name : 'General')
                            });
                        }
                    });
                    if (data.length < 50) break;
                    await wait(350);
                }

                // Guard: /wp-json/wp/v2/product omits prices & category names; if < 50% priced, fall through cleanly to Structured / Recon!
                var pricedCount = collected.filter(function(x) { return Price.parse(x.seed.price) && Price.parse(x.seed.price).amount > 0; }).length;
                if (!collected.length || pricedCount / collected.length < 0.5) {
                    Con.say('warn', '⚠️ WooCommerce endpoint "' + ep + '" returned ' + collected.length + ' item(s) with only ' + pricedCount + ' priced → falling back to Structured / Recon.');
                    return false;
                }

                // Enrich missing variable-product variation prices via Store v1 API (bounded to first 25 variable items so large stores stay fast)
                if (ep.indexOf('/wc/store/') > -1) {
                    var varItems = collected.filter(function(x) {
                        return x.rawVariations.length > 1 && x.seed.options.every(function(o) { return !o.price || o.price === '0' || o.price === '0.00'; });
                    }).slice(0, 25);
                    if (varItems.length) {
                        Iris.log('Enriching WooCommerce variation prices for ' + varItems.length + ' variable product(s)...', 'info');
                        for (var vi = 0; vi < varItems.length && !Iris.stop; vi++) {
                            var it = varItems[vi];
                            var baseN = parseFloat(it.seed.price) || 0;
                            var varIds = it.rawVariations.slice(0, 12).map(function(v) { return v.id; }).filter(Boolean);
                            if (!varIds.length) continue;
                            try {
                                var vr = await fetch(location.origin + ep + '?include=' + varIds.join(',') + '&per_page=' + varIds.length);
                                if (!vr.ok) continue;
                                var vList = await vr.json();
                                if (!Array.isArray(vList)) continue;
                                var priceById = {};
                                vList.forEach(function(vo) { priceById[vo.id] = parseFloat(Woo.money(vo.prices)) || 0; });
                                var allPrices = varIds.map(function(id) { return priceById[id] || baseN; }).filter(function(n) { return n > 0; });
                                var minP = allPrices.length ? Math.min.apply(null, allPrices) : baseN;
                                if (minP > 0 && (!baseN || minP < baseN)) it.seed.price = Price.format(minP);
                                var newOpts = [];
                                it.rawVariations.forEach(function(v) {
                                    var attrs = Array.isArray(v.attributes) ? v.attributes : [];
                                    var gName = (attrs[0] && attrs[0].name) ? Woo.decode(attrs[0].name) : 'Variant';
                                    var vName = Woo.decode(attrs.map(function(a) { return a.value; }).filter(Boolean).join(' / '));
                                    var vp = priceById[v.id] || minP;
                                    if (vName) newOpts.push(Opt.pack(gName, vName, Price.format(Math.max(0, vp - minP)), { type: 'multiselect', min: 1, max: 1, eachMax: 1 }));
                                });
                                if (newOpts.length) it.seed.options = newOpts;
                            } catch (e) {}
                        }
                    }
                }

                collected.forEach(function(x) {
                    Adapter.emit(ctx, x.key, Rec.make(x.seed, 'api'), null, x.cat, false);
                });
                return Store.recs.size > 0;
            }
        };

        // U1: Shopify Storefront JSON Fast-Path (0 AI needed; strictly called from Generic / Prefetched, never known delivery platforms)
        var Shopify = {
            detect: function(doc, htmlStr) {
                if (!doc || doc === document) {
                    if (window.Shopify) return true;
                    if (document.querySelector('script[src*="cdn.shopify.com"], link[href*="cdn.shopify.com"], meta[name="shopify-checkout-api-token"]')) return true;
                }
                if (doc && doc.querySelector && doc.querySelector('script[src*="cdn.shopify.com"], link[href*="cdn.shopify.com"], meta[name="shopify-checkout-api-token"]')) return true;
                return !!(htmlStr && /cdn\.shopify\.com|Shopify\.theme|shopify-checkout-api-token/i.test(htmlStr));
            },
            run: async function(ctx, targetUrl, fetchJsonFn) {
                var u;
                try { u = new URL(targetUrl || location.href); } catch (e) { return 0; }
                var origin = u.origin;
                var colMatch = u.pathname.match(/\/collections\/([^\/?#]+)/i);
                var colSlug = (colMatch && colMatch[1] && colMatch[1].toLowerCase() !== 'all') ? colMatch[1] : '';
                var basePath = colSlug ? ('/collections/' + colSlug + '/products.json') : '/products.json';
                var fallbackCat = colSlug ? Txt.clean(decodeURIComponent(colSlug).replace(/[-_]+/g, ' ')) : 'General';
                var emitted = 0;

                for (var page = 1; page <= 10 && !Iris.stop; page++) {
                    var url = origin + basePath + '?limit=250&page=' + page;
                    var data = null;
                    try {
                        if (typeof fetchJsonFn === 'function') {
                            data = await fetchJsonFn(url);
                        } else {
                            var res = await fetch(url, { credentials: 'same-origin' });
                            if (!res.ok) break;
                            data = await res.json();
                        }
                    } catch (e) { break; }
                    var prods = (data && Array.isArray(data.products)) ? data.products : [];
                    if (!prods.length) break;

                    prods.forEach(function(p) {
                        if (!p || !p.title) return;
                        var variants = Array.isArray(p.variants) ? p.variants : [];
                        var varPrices = variants.map(function(v) {
                            var reg = parseFloat(v.compare_at_price) || 0;
                            var cur = parseFloat(v.price) || 0;
                            return (reg > cur && cur > 0) ? reg : cur;
                        }).filter(function(n) { return n > 0; });
                        var basePrice = varPrices.length ? Math.min.apply(null, varPrices) : 0;

                        var opts = [];
                        var optGroupName = (Array.isArray(p.options) && p.options[0] && p.options[0].name && p.options[0].name !== 'Title') ? Txt.clean(p.options[0].name) : 'Variant';
                        if (variants.length > 1 || (variants.length === 1 && variants[0].title && variants[0].title !== 'Default Title')) {
                            variants.forEach(function(v) {
                                var vTitle = Txt.clean(v.title || '');
                                if (!vTitle || vTitle === 'Default Title') return;
                                var reg = parseFloat(v.compare_at_price) || 0;
                                var cur = parseFloat(v.price) || 0;
                                var vp = (reg > cur && cur > 0) ? reg : cur;
                                opts.push(Opt.pack(optGroupName, vTitle, Price.format(Math.max(0, vp - basePrice)), { type: 'multiselect', min: 1, max: 1, eachMax: 1 }));
                            });
                        }

                        var cleanDesc = Txt.clean(String(p.body_html || '').replace(/<[^>]+>/g, ' ')).slice(0, 600);
                        var img = (Array.isArray(p.images) && p.images[0] && p.images[0].src) ? Adapter.cleanImage(p.images[0].src) : '';
                        var cat = Txt.clean(p.product_type || '') || fallbackCat || 'General';
                        var sku = (variants[0] && variants[0].sku) ? String(variants[0].sku) : String(p.id || '');
                        var rec = Rec.make({ name: Txt.clean(p.title), price: basePrice > 0 ? Price.format(basePrice) : '', desc: cleanDesc, image: img, sku: sku || undefined, options: opts }, 'api');
                        Adapter.emit(ctx, 'sh:' + (p.id || Txt.key(p.title)), rec, null, cat, false);
                        emitted++;
                    });

                    if (prods.length < 250) break;
                    await wait(250);
                }

                if (emitted > 0) {
                    Con.say('ok', '🛍️ [Shopify Fast-Path]: Extracted ' + emitted + ' product(s) with variants directly from ' + basePath + ' (0 AI calls)!');
                    Story.add('Website_API_JSON', 'All', '-', 'Shopify /products.json extracted ' + emitted + ' product(s).');
                }
                return emitted;
            }
        };

        // =============================================================================
        // 19. ADAPTER - GLOVO (Retail sidebar queue + Restaurant section crawl, API-first)
        // =============================================================================
        var Glovo = {
            match: function(h) { return h.indexOf('glovo') > -1; },
            structure: function() {
                var storeMenu = !!document.querySelector('#store-menu, [class*="StoreView_storeMenu"], [class*="StoreMenu_menu"]');
                var p = location.pathname.toLowerCase();
                return (storeMenu || /\/(stores|supermercado|express|retail)\//.test(p)) ? 'Retail' : 'General';
            },
            img: function(id) {
                if (!id) return '';
                if (String(id).indexOf('http') === 0) return id;
                var c = String(id).replace('dh:', '').replace(/^glovo\//, '');
                return 'https://glovo.dhmedia.io/image/' + c;
            },
            legal: function(json, name, desc) {
                var out = '', n = Txt.key(name), d = Txt.key(desc);
                try {
                    var els = (json && json.data && json.data.body && json.data.body.data && json.data.body.data.elements) || (json && json.elements) || (json && json.data && json.data.elements) || (json && json.body && json.body.elements) || (json && json.body && json.body.data && json.body.data.elements) || [];
                    els.forEach(function(el) {
                        if (el.type === 'COLLAPSABLE_CONTAINER' && el.data && el.data.elements) {
                            out += '\n\n--- ' + (el.data.title || 'Info') + ' ---';
                            el.data.elements.forEach(function(sub) {
                                out += sub.type === 'TWO_COLUMN_ROW_TEXT' ? '\n' + sub.data.firstColumnText + ': ' + sub.data.secondColumnText : '\n' + (sub.data.text || sub.data.content || '');
                            });
                        } else if (el.type === 'TEXT' || el.type === 'LEGAL_INFO') {
                            var t = String((el.data && (el.data.text || el.data.content)) || '').trim(), k = Txt.key(t);
                            if (t.length > 5 && k !== n && k !== d && d.indexOf(k) === -1 && !Price.looksLikeOnlyPrice(t)) out += '\n' + t;
                        }
                    });
                } catch (e) {}
                return out.trim();
            },
            // Normalizes BOTH payload generations into one shape (prices always decimal)
            entry: function(json) {
                if (!json) return null;
                var root = json.data || json;
                if (root && (root.type === "PRODUCT_VIEW_SCREEN_V1" || root.id === "PRODUCT_VIEW")) {
                    var name = '', price = null, desc = '', ext = '', options = [];
                    // Glovo moved the screen elements from body.elements to body.data.elements (seen 2026-11); both generations are read.
                    var bodyEls = (root.body && (root.body.elements || (root.body.data && root.body.data.elements))) || [];
                    // Option prices: the old payload sent integer cents, the new one plain decimals (price: 6 = 6.00). The text Glovo
                    // itself displays (priceText) is the truth; then priceInfo.amount (decimal); the raw number is the last resort.
                    var newGen = !(root.body && root.body.elements);
                    var optPrice = function(dd) {
                        var shown = dd.priceText ? Price.parse(dd.priceText) : null;
                        if (shown && shown.amount >= 0) return Price.format(shown.amount);
                        if (dd.priceInfo && dd.priceInfo.amount != null) return Price.normalize(dd.priceInfo.amount);
                        if (typeof dd.price === 'number') return newGen ? Price.format(dd.price) : Price.fromMinor(dd.price);
                        return Price.normalize(dd.price || 0);
                    };
                    // Exact selection rules per group (metadata.product.attributeGroups: min / max / multipleSelection), indexed by attribute id
                    var metaByAttr = {};
                    ((root.metadata && root.metadata.product && root.metadata.product.attributeGroups) || []).forEach(function(mg) {
                        (mg.attributes || mg.options || []).forEach(function(a) {
                            var id = a.attributeId != null ? a.attributeId : a.id;
                            if (id != null) metaByAttr[String(id)] = mg;
                        });
                    });
                    // n = how many options the group lists. The payload has no per-option limit, but a group whose max exceeds its option
                    // count (e.g. "Adaugă băutură": max 10, 6 options) can only be filled by picking the same option repeatedly -> counter.
                    var rulesOf = function(mg, n) {
                        if (!mg || (mg.min == null && mg.max == null)) return null;
                        var mn = Number(mg.min) || 0, mx = Number(mg.max) || 0;
                        if (mg.multipleSelection === false && mx === 0) mx = 1;   // single choice
                        if (mx > 0 && mn > mx) mn = mx;
                        if (mx > 1 && n > 0 && mx > n) return { type: 'counter', min: mn, max: mx, eachMax: mx };
                        return { type: 'multiselect', min: mn, max: mx, eachMax: 1 };
                    };
                    var priceCands = [], seenGroup = false;
                    bodyEls.forEach(function(el) {
                        var d = el.data || {};
                        if (el.type === 'TEXT' && d.text) {
                            var st = (d.styles && d.styles.type) || '';
                            if (st.indexOf('PRIMARY_BOLD_24') > -1) name = d.text.trim();
                            else if (st === 'EXPANDABLE_TEXT') desc = d.text.trim();
                            else if (!seenGroup && d.text.length <= 40 && Price.CURRENCY_RE.test(d.text)) {
                                // Every price shown above the option groups (sale price AND the struck-through original, in any style).
                                // The BASE price is the highest of them: a discount can only lower it.
                                (d.text.match(/\d+(?:[.,]\d{1,2})?/g) || []).forEach(function(tok) {
                                    var a = Price.parseNumber(tok);
                                    if (a != null && a > 0) priceCands.push(a);
                                });
                            }
                        }
                        if (el.type === 'ATTRIBUTES_GROUP') seenGroup = true;
                        if (el.type === 'QUANTITY_SELECTOR' && d.minusActions && d.minusActions[0] && d.minusActions[0].data) ext = d.minusActions[0].data.productExternalId || '';
                        if (el.type === 'ATTRIBUTES_GROUP') {
                            var g = d.title || d.name || 'Options';
                            // The group's displayed title differs from metadata's internal name ("cartofi bucket"), so the exact choose-N rule
                            // is found through the attribute ids the two lists share.
                            var mg = null;
                            (d.elements || []).some(function(sub) {
                                var id = sub.data && (sub.data.attributeId != null ? sub.data.attributeId : sub.data.id);
                                if (id != null && metaByAttr[String(id)]) { mg = metaByAttr[String(id)]; return true; }
                                return false;
                            });
                            // The body group states its own rules (min / max / isMultipleSelection); metadata is the fallback
                            var own = (d.min != null || d.max != null) ? { min: d.min, max: d.max, multipleSelection: d.isMultipleSelection } : mg;
                            var rules = rulesOf(own, (d.elements || []).length);
                            (d.elements || []).forEach(function(sub) {
                                if (sub.type === 'ATTRIBUTE' && sub.data) options.push(Opt.pack(g, sub.data.name || 'Unknown', optPrice(sub.data), rules));
                            });
                        }
                    });
                    if (!options.length) {
                        ((root.metadata && root.metadata.product && root.metadata.product.attributeGroups) || []).forEach(function(g) {
                            var rules = rulesOf(g, (g.attributes || g.options || g.elements || []).length);
                            (g.attributes || g.options || g.elements || []).forEach(function(o) { options.push(Opt.pack(g.name || 'Options', o.name || 'Unknown', optPrice(o), rules)); });
                        });
                    }
                    if (priceCands.length) price = Math.max.apply(null, priceCands);
                    // The toolbar title carries the item name too: used when the styled title element is renamed again.
                    if (!name && root.header && root.header.data && root.header.data.title) name = Txt.clean(root.header.data.title);
                    if (!name) {
                        // Never drop a payload silently: a changed API shape must be visible in the console and in the QA panel.
                        Con.say('warn', '⚠️ CHECK · Glovo API data ignored: no product name inside it (the API format may have changed) → falling back to the page text');
                        QA.notes.push('Glovo PRODUCT_VIEW payload ignored: no name found (body elements: ' + bodyEls.length + ')');
                        return null;
                    }
                    return { ids: [ext], names: [name], data: { name: name, price: price, desc: desc, image: '', options: options, extra: Glovo.legal(root, name, desc) } };
                }
                var prod = (json.data && json.data.metadata && json.data.metadata.product) || json.product || (json.data && json.data.name ? json.data : json);
                if (prod && prod.name && (prod.id || prod.externalId)) {
                    var opts = [];
                    var els = (json.data && json.data.body && json.data.body.data && json.data.body.data.elements) || json.elements || [];
                    els.forEach(function(el) {
                        if (el.type === 'ATTRIBUTES_GROUP' && el.data) {
                            var g = el.data.title || el.data.name || 'Options';
                            (el.data.attributes || el.data.options || []).forEach(function(o) { opts.push({ group: g, name: o.name || 'Unknown', price: o.priceInfo && o.priceInfo.amount != null ? Price.normalize(o.priceInfo.amount) : Price.normalize(o.price || 0) }); });
                        }
                    });
                    if (!opts.length) {
                        (prod.attributeGroups || prod.attributes || []).forEach(function(g) {
                            (g.options || g.attributes || []).forEach(function(o) { opts.push({ group: g.name || 'Options', name: o.name || 'Unknown', price: o.priceInfo && o.priceInfo.amount != null ? Price.normalize(o.priceInfo.amount) : Price.normalize(o.price || 0) }); });
                        });
                    }
                    return { ids: [prod.id, prod.externalId], names: [prod.name], data: { name: prod.name, price: prod.priceInfo && prod.priceInfo.amount != null ? prod.priceInfo.amount : prod.price, desc: prod.description || '', image: Glovo.img(prod.imageUrl || prod.imageId), options: opts, extra: Glovo.legal(json, prod.name, prod.description) } };
                }
                return null;
            },
            install: function() {
                Net.route('glovo', function(u) { return u.indexOf('glovoapp.com') > -1 && (u.indexOf('/products/') > -1 || u.indexOf('/screens/') > -1 || u.indexOf('productExternalId') > -1); },
                    function(json) { var e = Glovo.entry(json); if (e) { Net.index('glovo', e); } });
            },
            optionsFromModal: function(modal) {
                var options = [], group = "General";
                var q = '[class*="CustomizationTitle"], [class*="customizationTitle"], [class*="CustomizationHeader"], h3.pintxo-typography-title3, h3, [class*="ListItem"], [class*="list-item"], label, [data-testid*="attribute"], [data-testid*="option"], [class*="ChoiceRow"], [class*="ProductAttribute"]';
                Dom.qa(modal, q).forEach(function(node) {
                    var isHeader = false;
                    try { isHeader = node.matches('[class*="CustomizationTitle"], h3.pintxo-typography-title3') || node.tagName === 'H3'; } catch (e) { isHeader = node.tagName === 'H3'; }
                    if (isHeader) {
                        var t = Txt.lines(Dom.raw(node))[0] || '';
                        if (t.length > 1 && !Price.looksLikeOnlyPrice(t)) group = t.replace(':', '').trim();
                        return;
                    }
                    if (node.querySelector('[class*="ListItem_pintxo-list-item"]')) return;
                    var raw = Dom.text(node);
                    if (raw.length < 2) return;
                    var pm = raw.match(/(\+?\s*\d+[.,]\d+\s*(?:RON|lei|€|\$|zł|лв)?)/i);
                    var name = raw.replace(pm ? pm[0] : '', '').replace(/(RON|lei|€|\$|zł|лв)/gi, '').replace(/^[+\-\s]+/, '').trim();
                    if (!name || name.length < 2 || /^[\d.,\s]+$/.test(name)) return;
                    options.push({ group: group, name: name, price: pm ? Price.normalize(pm[0].replace('+', '')) : '0' });
                });
                return options.filter(function(o) { return !PRICE_HISTORY_RE.test(o.name); });
            },
            // DOM modal extraction (old processGlovoItem, minus the AI-first shortcut that skipped the DOM)
            fromModal: async function(modal, rec, ctx) {
                var nm = Field.get(modal, ctx, 'Name', Verify.el.modalName);
                if (nm) Adapter.modalName(rec, Dom.text(nm.el), 'Glovo');
                // "... mai mult" is now a <button class="TextButton_..."> (it used to be an <a>), so look at links AND buttons;
                // the configured selector is tried first (self-healing), then any short "more" control inside the modal.
                var MORE_RE = /(\.{3}|…)?\s*(mai mult(e)?|arat[aă]\s+mai\s+mult|read more|show more|see more|more|viac|více|więcej|още|περισσότερα|mehr)\s*$/i;
                var expanded = false;
                Dom.qa(modal, Cfg.sel(ctx.domain, ctx.structure, 'DescriptionExpand', "[class*='ProductDetails_description'] a, a[href='#']") + ", button[class*='TextButton'], [class*='ProductDetails_description'] button").some(function(x) {
                    var t = Dom.text(x).toLowerCase();
                    if (t.length < 30 && (t.indexOf('...') > -1 || t.indexOf('more') > -1 || t.indexOf('mult') > -1)) { Dom.click(x); expanded = true; return true; }
                    return false;
                });
                if (!expanded) Dom.qa(modal, 'button, a, [role="button"]').some(function(x) {
                    var t = Dom.text(x);
                    if (t.length < 30 && MORE_RE.test(t)) { Dom.click(x); expanded = true; return true; }
                    return false;
                });
                await wait(expanded ? 350 : 250);
                // If the control could not be clicked, keep the visible text instead of discarding the whole description.
                var parts = Cfg.findAll(modal, ctx.domain, ctx.structure, 'Description').map(Dom.raw).map(function(t) { return t.replace(MORE_RE, '').trim(); })
                    .filter(function(t) { return t && Verify.desc(t, rec.name); });
                var desc = Array.from(new Set(parts)).join('\n');
                if (!desc) {
                    // Configured selectors found nothing: take the best description-like text block in the modal (no title / price / button / counter)
                    var titleKey = Txt.key(rec.name || ''), found = null;
                    Dom.qa(modal, 'p, [class*="escription"], [class*="Description"]').forEach(function(el) {
                        if (el.closest('button, [role="group"], [class*="Counter"], h1, h2, h3')) return;
                        var t = Dom.raw(el).replace(MORE_RE, '').trim();
                        if (t.length < 3 || Txt.key(t) === titleKey || !Verify.desc(t, rec.name)) return;
                        if (/^\s*(adaug[aă]|add|\d+[.,]\d{2})/i.test(t)) return;
                        if (!found || t.length > Dom.raw(found).length) found = el;
                    });
                    if (found) {
                        desc = Dom.raw(found).replace(MORE_RE, '').trim();
                        Con.say('plain', '🩹 FALLBACK · "' + String(rec.name).substring(0, 30) + '" description read from the popup text (the standard source was empty)');
                        try { Heal.learnFromValue(ctx, 'ModalDescription', modal, desc.substring(0, 30), 'text', null, Verify.el.desc); } catch (e) {}
                    } else Con.say('plain', '⚠️ "' + String(rec.name).substring(0, 30) + '" has no description on the website (nothing to read)');
                }
                var ing = Adapter.nutritionText((Field.get(modal, ctx, 'Ingredients', Verify.el.any) || {}).el);
                var nut = Adapter.nutritionText((Field.get(modal, ctx, 'Nutrition', Verify.el.any) || {}).el);
                if (ing.length > 5) desc += "\n\nIngredients:\n" + ing;
                if (nut.length > 5 && /kcal|kj|calor|protein|gras|fat|tłuszcz|węglow|carb|zucch|sugar|cukier|sare|salt|sód|sodium|valoare nutritionala/i.test(nut)) desc += "\n\nNutritional Values:\n" + nut;
                Rec.set(rec, 'desc', desc, 'dom');
                Rec.set(rec, 'price', Adapter.cardPrice(modal, ctx), 'dom');
                var im = Field.get(modal, ctx, 'Image', Verify.el.image);
                if (im) Rec.set(rec, 'image', Adapter.cleanImage(Dom.image(im.el)), 'dom');
                if (Dom.q(modal, 'input[type="radio"], input[type="checkbox"], [class*="ListItem_pintxo"], [class*="Customization"], [data-testid*="attribute-option"]')) {
                    var scroller = Glovo.scroller(modal), seen = new Map(), last = 0, still = 0;
                    for (var a = 0; a < 15; a++) {
                        Glovo.optionsFromModal(modal).forEach(function(o) { seen.set(o.group + '|' + o.name + '|' + o.price, o); });
                        if (seen.size === last) still++; else still = 0;
                        if (still > 2) break;
                        last = seen.size;
                        if (scroller) scroller.scrollTop += 300;
                        await wait(200);
                    }
                    var opts = Array.from(seen.values());
                    if (!opts.length) opts = Opt.discover(modal);
                    Rec.set(rec, 'options', Opt.finalize(opts, rec), 'dom');
                }
                return rec;
            },
            scroller: function(modal) {
                var best = modal, maxH = 0;
                Dom.qa(modal, 'div').forEach(function(el) { if (el.scrollHeight > el.clientHeight && el.scrollHeight > maxH) { maxH = el.scrollHeight; best = el; } });
                return best;
            },

            run: async function(ctx) {
                var d = ctx.domain, s = ctx.structure, retail = s === 'Retail';
                Iris.log(retail ? "Glovo Retail: Harmonic Accordion Crawler" : "Glovo Restaurant: Deep Mapping", 'phase');
                Pace.set({ base: 2500, jitter: 1800, burstEvery: 6, burstMin: 4500, burstMax: 7500 });
                Adapter.lockNavigation();
                window.addEventListener('unhandledrejection', function(ev) { if (ev.reason && /429|503|status code/.test(String(ev.reason))) ev.preventDefault(); });

                var CARD = Cfg.sel(d, s, 'Card'), MODAL = Cfg.sel(d, s, 'Modal'), CLOSE = Cfg.sel(d, s, 'CloseButton') + ', button[aria-label*="Close"], button[aria-label="Затвори"], button[aria-label="Închide"]';
                var secOpts = {
                    cardSel: CARD, modalSel: MODAL,
                    headSel: '[class*="List_title"], [class*="carouselHeaderTitle"] h3, [data-testid="category-title"], h3, h2, ' + Cfg.sel(d, s, 'CategoryTitle'),
                    chromeSel: '#store-menu, [class*="StoreMenu"], aside, nav, [role="tablist"], [role="dialog"], #header',
                    containerSel: 'div[id*="-s."], [class*="List_list"][id], [class*="CarouselExtended"][id], div[data-testid="store-category"], div[class*="StoreCategory"]',
                    sidebarSel: '[data-testid^="list-item-"]'
                };

                var processCard = async function(card, category) {
                    if (!card.isConnected || Dom.text(card).length < 3) return 'skip';
                    var name = Adapter.cardName(card, ctx);
                    if (!name) return 'skip';
                    var key = Store.itemKey(name, category, (Dom.raw(card).match(/(\d+[,.]\d{2})/) || [])[0]);
                    key = Store.slot(key, card); if (key === null) return 'dup';
                    if (category && Promo.isPromo(category) && IRIS.PROMO_ONLY_POLICY === 'drop') { Store.promoSeen(key, { name: name }, category); return 'skip'; }

                    var rec = Rec.make({ name: name, price: (Dom.raw(card).match(/(\d+[,.]\d{2})/) || [])[0], image: Adapter.cleanImage(Dom.image(Dom.q(card, Cfg.sel(d, s, 'Image')) || card)) }, 'dom');
                    Iris.log('Scraping ' + (Store.recs.size + 1) + ': ' + name.substring(0, 25), 'info');
                    if (Modal.find(MODAL)) await Modal.close({ modalSel: MODAL, closeSel: CLOSE });
                    var y = window.scrollY, divs = Crawl.scrollers().map(function(x) { return [x, x.scrollTop]; });
                    card.scrollIntoView({ behavior: "auto", block: "center" });
                    await wait(300 + Math.random() * 300);
                    var restore = Adapter.stripAnchors(card);
                    var clickable = (Field.get(card, ctx, 'Clickable', null) || {}).el || card;
                    var since = Date.now();
                    Dom.click(clickable);
                    var got = await Net.waitFor('glovo', { name: name, since: since, timeoutMs: 2400, stopWhen: function(ms) { return ms > 1200 && !!Modal.find(MODAL); } });
                    if (!got && !Modal.find(MODAL)) {
                        Dom.click(clickable);
                        got = await Net.waitFor('glovo', { name: name, since: since, timeoutMs: 1500, stopWhen: function(ms) { return ms > 700 && !!Modal.find(MODAL); } });
                    }
                    var modal = await Modal.await({ modalSel: MODAL, expect: name, timeoutMs: got ? 700 : 1500 });
                    if (got) {
                        var p = got.entry.data;
                        Rec.set(rec, 'name', p.name, 'api');
                        Rec.set(rec, 'price', p.price, 'api');
                        Rec.set(rec, 'desc', [p.desc, p.extra].filter(Boolean).join('\n\n'), 'api');
                        Rec.set(rec, 'image', p.image, 'api');
                        Rec.set(rec, 'options', Opt.finalize(p.options, rec), 'api');
                        Story.add('Website_API_JSON', 'All', name, got.how === 'temporal' ? 'Matched the only payload that arrived after the click.' : 'Matched API payload by id/name.');
                    } else {
                        QA.payloadMisses.push(name);
                        Story.add('DOM_Visual_Fallback', 'All', name, 'API payload missing. Extracted via DOM.');
                    }
                    if (modal && (!got || !Rec.valid(rec, 'options') || !Rec.valid(rec, 'desc'))) await Glovo.fromModal(modal, rec, ctx);
                    // Base price policy: what the page shows struck-through (the pre-discount price) beats an API value that is lower.
                    // (The old engine always let the modal's original price win; the API outranks the DOM here, so it is checked explicitly.)
                    if (modal) {
                        // generic "s, del" must not pick a discounted OPTION row or a suggested product
                        var strike = Field.get(modal, ctx, 'OriginalPrice', function(el) {
                            return Verify.el.price(el) && !el.closest('[class*="ListItem"], [class*="Customization"], [class*="carousel" i], fieldset, [role="group"], button, a[href]');
                        });
                        var sp = strike ? Price.parse(Dom.text(strike.el).split('(')[0]) : null, cur = Rec.valid(rec, 'price') ? Price.parse(rec.price) : null;
                        if (sp && (!cur || sp.amount > cur.amount + 0.009)) {
                            Con.say('warn', '💰 PRICE FIX · "' + String(name).substring(0, 30) + '": ' + (cur ? cur.amount : 'none') + ' → ' + sp.amount + ' (the popup shows a struck-through original price, so that one is used)');
                            rec.price = Price.format(sp.amount); rec._trust.price = IRIS.TRUST.api; rec._prov.price = 'dom';
                        }
                    }
                    rec = await Calib.review(rec, card, modal, ctx, Adapter.siblings(card, CARD));
                    restore();
                    Adapter.emit(ctx, key, rec, card, category, true);
                    await Modal.close({ modalSel: MODAL, closeSel: CLOSE });
                    window.scrollTo(0, y);
                    divs.forEach(function(x) { x[0].scrollTop = x[1]; });
                    await Pace.between();
                    return 'new';
                };

                if (retail) {
                    var unhide = function(root) {
                        Dom.qa(root || document, '[class*="StoreMenuItem_hidden"]').forEach(function(el) {
                            Array.from(el.classList).forEach(function(c) { if (c.indexOf('StoreMenuItem_hidden') > -1) el.classList.remove(c); });
                            el.style.display = 'block';
                        });
                    };
                    var topLevel = function() {
                        unhide();
                        return Dom.qa(document, '[data-testid^="list-item-"]').map(function(el) {
                            return { el: el, id: el.getAttribute('data-testid'), name: Txt.lines(Dom.raw(el))[0] || '' };
                        }).filter(function(x) {
                            return x.id && x.name && !Promo.isPromo(x.name) && !Promo.isAllItems(x.name) && !x.el.closest('ul[class*="subItems"], ul[data-testid^="sublist-"], [class*="StoreMenuItem_indented"]');
                        }).map(function(x) { return { id: x.id, name: x.name }; });
                    };
                    var cardsFor = function(cur, queueEmpty) {
                        var cards = Sections.cardsOf(cur.name, cur.id, secOpts);
                        if (!cards.length) {
                            var heads = Dom.qa(document, secOpts.headSel).filter(function(h) { return !h.closest('#store-menu, [class*="StoreMenu"], aside, nav, [role="tablist"]'); });
                            var target = heads.filter(function(h) { return Txt.key(Dom.text(h)) === Txt.key(cur.name); })[0];
                            if (target) {
                                var wrap = target.closest('div[data-testid="store-category"], div[class*="StoreCategory"], div[class*="List_list"], [class*="CarouselExtended"], section, [id*="-s."]') || (target.parentElement && target.parentElement.parentElement);
                                if (wrap) cards = Dom.qa(wrap, CARD);
                                if (!cards.length) {
                                    var next = heads[heads.indexOf(target) + 1];
                                    cards = Dom.qa(document, CARD).filter(function(c) { return Dom.follows(target, c) && (!next || Dom.follows(c, next)); });
                                }
                            }
                        }
                        if (!cards.length) {
                            var sm = String(cur.id).match(/(s\.\d+)/);
                            if (sm) {
                                var box = Dom.qa(document, '[id*="' + sm[1] + '"], [data-testid*="' + sm[1] + '"]').filter(function(e) { return !e.closest('#store-menu, [class*="StoreMenu"], [role="tablist"]') && e.querySelector(CARD); })[0];
                                if (box) cards = Dom.qa(box, CARD);
                            }
                        }
                        if (!cards.length && (queueEmpty || cur.name === 'General')) cards = Dom.qa(document, CARD);
                        return cards.filter(function(el) {
                            if (el.offsetParent === null || el.closest(MODAL) || el.closest('[role="dialog"]')) return false;
                            var t = Dom.raw(el);
                            if ((el.closest('[aria-roledescription="slide"], [aria-roledescription="carousel"]') || el.querySelector('img')) && t.length > 2) return true;
                            return /\d+[,.]\d{2}/.test(t) || !!el.querySelector('button');
                        });
                    };

                    var queue = topLevel(), queued = new Set(queue.map(function(c) { return c.id; })), done = new Set();
                    if (!queue.length) queue = [{ id: 'fallback-main-page', name: 'General' }];
                    while (queue.length && !Iris.stop) {
                        var cur = queue.shift();
                        if (done.has(cur.id)) continue;
                        done.add(cur.id);
                        var linkEl = Dom.q(document, '[data-testid="' + cur.id + '"]'), slug = String(cur.id).replace('list-item-', '');
                        if (linkEl) {
                            var isLink = linkEl.tagName === 'A' || linkEl.hasAttribute('href');
                            var needsNav = isLink && location.href.indexOf(slug) === -1;
                            var li = linkEl.closest('li'), ul = li ? li.querySelector('ul') : null;
                            var closed = ul && (ul.className.indexOf('StoreMenuItem_hidden') > -1 || getComputedStyle(ul).display === 'none');
                            if (needsNav || closed || !isLink) {
                                var side = linkEl.closest('[data-scrollbar-variant], [class*="scrollbar"], aside');
                                if (side) side.scrollTop = Math.max(0, linkEl.offsetTop - 100);
                                linkEl.scrollIntoView({ behavior: "auto", block: "center" });
                                await wait(200);
                                Dom.click(linkEl, true);
                                if (needsNav) { for (var uw = 0; uw < 30 && location.href.indexOf(slug) === -1; uw++) await wait(200); }
                                else await wait(800);
                                for (var wc = 0; wc < 40 && Dom.q(document, '[class*="Skeleton"], [class*="loader"], [data-test-id*="loading"]'); wc++) await wait(100);
                                await wait(600);
                            }
                        }
                        Crawl.reset();
                        await wait(800);
                        var idle = 0;
                        while (!Iris.stop) {
                            var cards = cardsFor(cur, queue.length === 0);
                            if (!Dom.qa(document, CARD).length && Store.recs.size > 0) {
                                Story.add('SYSTEM_CRASH', 'All', 'Multiple', 'Glovo security firewall wiped the page. Checkpoint saved.');
                                Ckpt.save();
                                Iris.log('🚨 Page wiped! Data saved to memory. Please Refresh Page and Run Script again to resume.', 'error');
                                break;
                            }
                            var anyNew = false, anyDup = false;
                            for (var i = 0; i < cards.length && !Iris.stop; i++) {
                                var r = await processCard(cards[i], cur.name);
                                if (r === 'new') anyNew = true; else if (r === 'dup') anyDup = true;
                            }
                            if (anyNew) { idle = 0; continue; }
                            var before = Crawl.position();
                            Crawl.scrollBy(window.innerHeight * (anyDup ? 0.8 : 0.5));
                            await wait(anyDup ? 300 : 800);
                            var moved = Crawl.position() - before > 5;
                            idle = moved && anyDup ? 0 : idle + 1;
                            if ((!moved && idle > 3) || idle > 8) break;
                        }
                        // Expand sub-folders and queue them right after the mother category (mother name is kept)
                        if (linkEl && linkEl.isConnected) {
                            var wrapEl = linkEl.closest('[class*="StoreMenuItem_listItemWrapper"]') || linkEl.closest('div');
                            var chevron = wrapEl ? wrapEl.querySelector('[data-testid="chevron-down"], [aria-label*="menu"]') : null;
                            if (chevron) Dom.click(chevron, true);
                            var pLi = linkEl.closest('li'), cUl = pLi ? pLi.querySelector('ul') : null;
                            if (cUl) {
                                unhide(pLi);
                                cUl.style.display = 'block';
                                var subs = [];
                                Array.from(cUl.children).filter(function(n) { return n.tagName === 'LI'; }).forEach(function(sub) {
                                    var c = sub.querySelector('[data-testid^="list-item-"]');
                                    if (!c) return;
                                    var cid = c.getAttribute('data-testid'), ct = Dom.text(c);
                                    if (!Promo.isPromo(ct) && !Promo.isAllItems(ct) && !queued.has(cid)) { queued.add(cid); subs.push({ id: cid, name: cur.name }); }
                                });
                                if (subs.length) queue.unshift.apply(queue, subs);
                            }
                        }
                    }
                } else {
                    // Restaurant: one section-resolved crawl (replaces the 3 divergent container/fallback paths)
                    var carousels = Dom.qa(document, '[class*="CarouselExtended_carouselWrapper"], [aria-roledescription="carousel"]');
                    for (var ci = 0; ci < carousels.length; ci++) {
                        var c = carousels[ci];
                        var track = Dom.q(c, '[aria-roledescription="carousel"], [class*="container___"]') || c;
                        var nextBtn = Dom.q(c, 'button[aria-label="Următorul"], button[aria-label="Next"], [class*="arrowButton"]');
                        if (track.scrollWidth > track.clientWidth || nextBtn) {
                            for (var pass = 0, lastPos = -1; pass < 8 && track.scrollLeft !== lastPos; pass++) { lastPos = track.scrollLeft; track.scrollLeft += 500; if (nextBtn) Dom.click(nextBtn, true); await wait(200); }
                            track.scrollLeft = 0;
                        }
                    }
                    Dom.qa(document, '[class*="StoreMenuItem_hidden"], [class*="StoreMenuItem_subItems"]').forEach(function(u) {
                        Array.from(u.classList).forEach(function(cl) { if (cl.indexOf('StoreMenuItem_hidden') > -1) u.classList.remove(cl); });
                        u.style.display = 'block'; u.style.visibility = 'visible';
                    });
                    window.scrollTo(0, 0);
                    await wait(1000);
                    var lastCat = 'General';
                    await Crawl.run({
                        cards: function() {
                            return Dom.qa(document, CARD).filter(function(el) {
                                return el.offsetParent !== null && !el.closest(MODAL) && !el.closest('[role="dialog"]') && (/\d+[,.]\d{2}/.test(Dom.raw(el)) || !!el.querySelector('button'));
                            });
                        },
                        handle: function(card) {
                            var cat = Sections.categoryOf(card, secOpts);
                            if (cat && Txt.key(cat) !== Txt.key(Adapter.cardName(card, ctx))) lastCat = cat;
                            return processCard(card, cat || lastCat);
                        },
                        step: 0.6, settleMs: 800, bottomIdle: 3, idleMax: 6
                    });
                }
            }
        };

        // =============================================================================
        // 20. ADAPTER - UBER EATS (network + hydration index, strict matching, real modal fallback)
        // =============================================================================
        var Uber = {
            match: function(h) { return h.indexOf('uber') > -1; },
            structure: function() { return document.querySelector('nav[role="navigation"] button, aside button, [data-testid="catalog-sections-sidebar"]') ? 'Supermarket' : 'General'; },
            // Kept from the old engine: integers without '.' are minor units (cents)
            money: function(raw) {
                if (raw && typeof raw === 'object') raw = raw.value !== undefined ? raw.value : (raw.amount || 0);
                var n = parseFloat(raw || 0);
                if (!isFinite(n) || n <= 0) return '';
                return (Number.isInteger(n) && String(raw).indexOf('.') === -1) ? Price.fromMinor(n) : Price.format(n);
            },
            entryOf: function(o) {
                var name = o.title || o.name;
                if (!o.uuid || !name || typeof name !== 'string') return null;
                var img = o.imageUrl || o.image_url || (typeof o.image === 'string' ? o.image : '') || '';
                if (!img && o.images && o.images[0]) img = o.images[0].imageUrl || o.images[0].image_url || o.images[0].url || '';
                // KERNEL PORT: prefer the pre-discount price the payload carries; the sale price is only the fallback
                var baseRaw = o.originalPrice || o.original_price || o.rawPrice || o.regularPrice || o.strikethroughPrice || o.basePrice || o.base_price;
                if (!baseRaw && o.price !== undefined) baseRaw = o.price;
                var basePrice = Uber.money(baseRaw);
                var opts = [];
                var customs = o.customizationsList || o.customizations || o.modifier_groups || o.customizations_list || [];
                if (Array.isArray(customs)) customs.forEach(function(g) {
                    var gName = g.title || g.name || 'Options';
                    var list = g.options || g.customizationOptions || g.modifier_options || g.customization_options || [];
                    var c = { type: 'multiselect', min: Number(g.minPermitted || g.min_permitted || 0) || 0, max: Number(g.maxPermitted || g.max_permitted || 0) || 0, eachMax: 1 };
                    if (Array.isArray(list)) list.forEach(function(op) {
                        var opPrice = op.price !== undefined ? op.price : (op.price_modifier || 0);
                        opts.push(Opt.pack(gName, op.title || op.name || 'Unknown', Uber.money(opPrice) || '0', c));  // KERNEL PORT: constraints always attached
                    });
                });
                // Uber states it explicitly: hasCustomizations:false + empty customizationsList = the dish has no option groups (not "unknown")
                var knownEmpty = o.hasCustomizations === false && opts.length === 0;
                return { ids: [o.uuid], names: [name], data: { name: name, price: basePrice, desc: o.itemDescription || o.item_description || o.description || '', image: Adapter.cleanImage(img), options: opts, optionsKnownEmpty: knownEmpty } };
            },
            // Indexes EVERY menu-item-like object (the old trap kept only the first uuid object it met)
            walk: function(json) {
                var seen = new WeakSet(), count = 0;
                var go = function(o, depth) {
                    if (!o || typeof o !== 'object' || seen.has(o) || depth > 14 || count > 30000) return;
                    seen.add(o); count++;
                    if (o.uuid && (o.title || o.name) && (o.price !== undefined || o.customizationsList || o.customizations || o.itemDescription || o.imageUrl)) {
                        var e = Uber.entryOf(o);
                        if (e) Net.index('uber', e);
                    }
                    (Array.isArray(o) ? o : Object.keys(o).map(function(k) { return o[k]; })).forEach(function(v) { go(v, depth + 1); });
                };
                go(json, 0);
            },
            install: function() {
                Net.route('uber', function(u) { return /getMenuItem|graphql/i.test(u); }, Uber.walk);
                try { var nd = document.getElementById('__NEXT_DATA__'); if (nd) Uber.walk(JSON.parse(nd.textContent)); } catch (e) {}
                Con.say('ok', '📦 DATA SOURCE · Uber page data read from memory (' + Net.db('uber').size + ' product keys indexed)');
            },
            fromModal: async function(modal, rec, ctx) {
                var d = ctx.domain;
                if (!modal) return;  // KERNEL PORT
                var nameHit = Field.get(modal, { domain: d, structure: 'General' }, 'Name', Verify.el.modalName);
                if (nameHit) Adapter.modalName(rec, Dom.text(nameHit.el), 'Uber');
                // KERNEL PORT: the modal price is no longer read. The biggest price in a modal is often a cross-sell item
                // ("Frequently bought together"); the base price comes from the card (pre-discount) or the API payload.
                var descEl = Dom.q(modal, 'div[data-testid="item-metadata-description_metadata"]') || (Field.get(modal, ctx, 'Description', Verify.el.desc) || {}).el;
                var dt = Dom.text(descEl);
                if (dt && !/special instructions|frequently bought|choose|required|opcional/i.test(dt)) Rec.set(rec, 'desc', dt, 'dom');
                var opts = [];
                // KERNEL PORT: read option GROUPS first (title + its inputs, cross-sell blocks skipped, min/max from the group)
                var groupContainers = Dom.qa(modal, 'div[data-testid^="customization-pick-"], section, fieldset, div[role="group"]');
                groupContainers.forEach(function(gBox) {
                    if (Opt.isCrossSell(gBox)) return;
                    var titleEl = Dom.q(gBox, 'div[class*="_h3"], div[class*="_h4"], div[class*="_h5"], [class*="_sz"], legend, h2, h3, h4, [data-testid*="title"]');
                    var gTitle = Dom.text(titleEl);
                    if (!gTitle || /special instructions|instructions|frequently bought/i.test(gTitle)) return;
                    gTitle = gTitle.replace(/\s*\([^)]*\)/g, '').trim();
                    Dom.qa(gBox, 'input[type="radio"], input[type="checkbox"]').forEach(function(input) {
                        var row = input.closest('label') || input.parentElement;
                        if (!row) return;
                        var nameNode = Dom.q(row, '[data-testid="customization-option-label"]') || row;
                        var optName = Txt.clean(Dom.text(nameNode)).replace(/^[+\-\s]+/, '').trim();
                        var rawRowText = Dom.text(row);
                        var p = Price.parse(rawRowText);
                        var optPrice = (p && Price.CURRENCY_RE.test(rawRowText)) ? Price.format(p.amount) : '0';
                        if (optName && optName.length > 1 && !/^\d+$/.test(optName)) opts.push(Opt.pack(gTitle, optName, optPrice, Opt.constraintsFor(gTitle, gBox)));
                    });
                });
                // Fallback (the original traversal): input by input, group = the nearest heading above it
                if (!opts.length) Dom.qa(modal, Cfg.sel(d, 'General', 'OptionInput', 'input[type="radio"], input[type="checkbox"]')).forEach(function(input) {
                    var label = (input.parentElement && input.parentElement.querySelector('label')) || (input.id ? Dom.q(document, 'label[for="' + input.id + '"]') : null) || input.closest('label');
                    if (!label) return;
                    var nameNode = Dom.q(label, Cfg.sel(d, 'General', 'OptionName', '[data-testid="customization-option-label"]'));
                    var text = Dom.text(nameNode || label);
                    var group = 'Options', cur = input;
                    for (var k = 0; k < 6 && cur; k++) {
                        cur = cur.parentElement;
                        var prev = cur && cur.previousElementSibling;
                        if (prev && Dom.text(prev) && !prev.querySelector('input, label')) {
                            var candidate = Txt.lines(Dom.raw(prev))[0];
                            if (candidate && candidate.length > 2 && !/frequently bought/i.test(candidate)) { group = candidate.replace(/\s*\([^)]*\)/g, '').trim(); break; }
                        }
                    }
                    var p = Price.parse(text);
                    if (text) opts.push({ group: group, name: p && Price.CURRENCY_RE.test(text) ? Txt.clean(text.replace(p.raw, '').replace(Price.CURRENCY_RE, '')).replace(/^[+\s]+/, '') : text, price: p && Price.CURRENCY_RE.test(text) ? Price.format(p.amount) : '0' });
                });
                // No Opt.discover() here: Uber customizations are always radio/checkbox inputs (read above). Without them the dish simply
                // has no options; the price-leaf fallback would read the "frequently bought together" tiles as fake options.
                if (opts.length > 0) Rec.set(rec, 'options', Opt.finalize(opts, rec), 'dom');
            },
            run: async function(ctx) {
                Iris.log("Uber Dual-Engine Activated", 'phase');
                Pace.set({ base: 0, jitter: 0 });
                var d = ctx.domain;
                var CARD = "li[data-testid^='store-item-'], div[data-testid^='store-item-'], [data-testid='expanded-menu-item']";
                var MODAL = Cfg.sel(d, 'General', 'Modal', "div[role='dialog'], div[aria-modal='true']");
                var secOpts = { cardSel: CARD, headSel: "div[data-testid='catalog-section-title'], h2, h3", chromeSel: 'aside, nav, footer, [class*="sidebar"], [role="dialog"], [aria-modal="true"], #iris-widget' };

                var visibleCards = function() {
                    var raw = Dom.qa(document, CARD);
                    if (!raw.length) raw = Dom.qa(document, "a[href*='mod=quickView'], a[href*='/item/']");
                    return raw.filter(function(el) {
                        var pop = el.closest('[role="dialog"], [aria-modal="true"], main dialog');
                        if (pop && (pop.querySelector('[data-testid="menu-item-title"]') || pop.querySelector('h1'))) return false;
                        return !el.closest('aside, nav, footer, [class*="sidebar"]') && el.offsetParent !== null;
                    });
                };
                var processCard = async function(card, fallbackCat) {
                    var link = card.getAttribute('href') || (Dom.q(card, 'a') ? Dom.q(card, 'a').getAttribute('href') : null) || (card.closest('a') ? card.closest('a').getAttribute('href') : null);
                    if (!link) return 'skip';
                    var cat = Sections.categoryOf(card, secOpts) || fallbackCat;
                    var nameEl = Dom.q(card, "[data-testid='rich-text'], [class*='name']") || Dom.q(card, 'h3, h4, span');
                    var name = nameEl ? Dom.text(nameEl) : (Txt.lines(Dom.raw(card))[0] || '');
                    if (!name) return 'skip';
                    var uuid = (link.match(/itemUuid.*?([a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12})/i) || link.match(/item\/([a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12})/i) || [])[1];
                    // KERNEL PORT: accurate BASE price from the card. The struck-through (pre-discount) price wins; without one the
                    // biggest price on the card is used. The old "second rich-text" guess read the sale or a cross-sell price.
                    var priceSpans = Dom.qa(card, "[data-testid='rich-text'], span").filter(function(el) {
                        var t = Dom.text(el);
                        return t && t.length < 35 && Price.CURRENCY_RE.test(t) && Price.parse(t);
                    });
                    var origPrice = '';
                    if (priceSpans.length > 0) {
                        var strikethroughEl = priceSpans.find(function(el) {
                            if (/^(DEL|S)$/i.test(el.tagName)) return true;
                            if (el.className && String(el.className).indexOf('_nn') > -1) return true;
                            try {
                                var comp = window.getComputedStyle(el);
                                return comp && ((comp.textDecorationLine || '').indexOf('line-through') > -1 || (comp.textDecoration || '').indexOf('line-through') > -1);
                            } catch (e) { return false; }
                        });
                        if (strikethroughEl) origPrice = Price.normalize(Dom.text(strikethroughEl));
                        else {
                            var maxAmount = 0;
                            priceSpans.forEach(function(el) { var pp = Price.parse(Dom.text(el)); if (pp && pp.amount > maxAmount && pp.amount < 500000) maxAmount = pp.amount; });
                            if (maxAmount > 0) origPrice = Price.format(maxAmount);
                        }
                    }
                    // KERNEL PORT: category + base price are part of the key (same name in two categories / sizes = two products)
                    var key = Store.keyFor({ name: name, category: cat, price: origPrice });
                    key = Store.slot(key, card); if (key === null) return 'dup';
                    if (cat && Promo.isPromo(cat) && IRIS.PROMO_ONLY_POLICY === 'drop') { Store.promoSeen(key, { name: name }, cat); return 'skip'; }
                    var rec = Rec.make({ name: name, price: origPrice, image: Adapter.cleanImage(Dom.image(card)), desc: Dom.text(Dom.q(card, 'p, div[data-testid="item-metadata-description_metadata"]')) }, 'dom');
                    Iris.log('Scraping ' + (Store.recs.size + 1) + ': ' + name.substring(0, 20), 'info');

                    var entry = Net.lookup('uber', [uuid], name), modal = null, how = 'cache';
                    // KERNEL PORT: the modal is skipped only when the payload we already hold has the option groups
                    var needsModal = !entry || !entry.data.options || entry.data.options.length === 0;
                    if (needsModal) {
                        var since = Date.now();
                        card.scrollIntoView({ behavior: "instant", block: "center" });
                        await wait(80);
                        Dom.click(Dom.q(card, 'a') || card.closest('a') || Dom.q(card, 'button') || card);
                        // wait for the response that carries the customizations (a catalogue stub without options does not count)
                        var got = await Net.waitFor('uber', { ids: [uuid], name: name, since: since, requireOptions: true, timeoutMs: 2200 });
                        if (got && got.entry && ((got.entry.data.options && got.entry.data.options.length > 0) || got.entry.data.optionsKnownEmpty)) { entry = got.entry; how = got.how; }
                        else {
                            // no payload: wait for the modal DOM to finish mounting its customization elements
                            modal = await Modal.await({ modalSel: MODAL, expect: name, timeoutMs: 1200, settleMs: 500 });
                            if (modal) await Uber.fromModal(modal, rec, ctx);
                        }
                        Dom.esc();
                        await wait(60);
                        if (Modal.find(MODAL)) await Modal.close({ modalSel: MODAL, closeSel: Cfg.sel(d, 'General', 'CloseButton'), graceMs: 60 });
                    }
                    if (entry && entry.data) {
                        var p = entry.data;
                        Rec.set(rec, 'name', p.name, 'api');
                        if (!rec.price && p.price) Rec.set(rec, 'price', p.price, 'api');  // the card's base price is kept; the payload fills a gap only
                        Rec.set(rec, 'desc', p.desc, 'api'); Rec.set(rec, 'image', p.image, 'api');
                        if (p.options && p.options.length > 0) Rec.set(rec, 'options', Opt.finalize(p.options, rec), 'api');
                        Story.add(how === 'cache' ? 'React_Fiber_Memory' : 'Website_API_JSON', 'All', rec.name, how === 'cache' ? 'Matched pre-indexed hydration/network record.' : 'Matched API payload (' + how + ').');
                    } else if (!rec.options || rec.options.length === 0) {
                        QA.payloadMisses.push(name);
                        Story.add('DOM_Visual_Fallback', 'All', name, modal ? 'API payload missing. Extracted from the modal DOM.' : 'API payload missing. Card data only.');
                    }
                    rec = await Calib.review(rec, card, modal, ctx, Adapter.siblings(card, CARD));
                    Adapter.emit(ctx, key, rec, card, cat, true);
                    return 'new';
                };
                var grid = function(catName) {
                    return Crawl.run({ cards: visibleCards, handle: function(c) { return processCard(c, catName); }, step: 0.4, settleMs: 500, idleMax: 8, bottomIdle: 8 });
                };

                if (ctx.structure !== 'Supermarket') { await grid('General'); return; }
                var navSel = Cfg.sel(d, 'Supermarket', 'SidebarCategory', 'nav[role="navigation"] button');
                var names = [];
                Dom.qa(document, navSel).forEach(function(b) { var t = Dom.text(b); if (t && !Promo.isAllItems(t) && b.offsetParent !== null && names.indexOf(t) === -1) names.push(t); });
                var waitSwap = async function(oldUrl, staleHref) {
                    for (var u = 0; u < 20 && location.href === oldUrl; u++) await wait(200);
                    for (var dw = 0; dw < 40; dw++) {
                        var chk = Dom.q(document, 'a[href*="/item/"], a[href*="mod=quickView"]');
                        if (!chk || (staleHref && chk.getAttribute('href') !== staleHref) || Dom.q(document, '[data-testid="store-item-loading"]')) break;
                        await wait(100);
                    }
                    for (var wc = 0; wc < 40 && Dom.q(document, '[data-testid="store-item-loading"]'); wc++) await wait(100);
                    await wait(800);
                    window.scrollTo(0, 0);
                    Crawl.reset();
                };
                for (var ti = 0; ti < names.length && !Iris.stop; ti++) {
                    var top = Dom.qa(document, navSel).filter(function(b) { return Dom.text(b) === names[ti] && b.offsetParent !== null; })[0];
                    if (!top) continue;
                    var oldUrl = location.href, stale = Dom.q(document, 'a[href*="/item/"], a[href*="mod=quickView"]'), staleHref = stale ? stale.getAttribute('href') : null;
                    top.scrollIntoView({ behavior: "auto", block: "center" });
                    await wait(300);
                    Dom.click(top, true);
                    await wait(800);
                    var allBtn = Dom.qa(document, navSel).filter(function(b) { return b.offsetParent !== null && Promo.isAllItems(Dom.text(b)); })[0];
                    var subs = [];
                    if (allBtn) {
                        var box = allBtn.closest('div[class*="_ou"]') || (allBtn.parentElement && allBtn.parentElement.parentElement);
                        if (box) subs = Dom.qa(box, 'button').map(Dom.text).filter(function(t) { return t && !Promo.isAllItems(t); });
                    }
                    if (!subs.length) { Iris.log('Loading Category: ' + names[ti], 'info'); await waitSwap(oldUrl, staleHref); await grid(names[ti]); continue; }
                    for (var si = 0; si < subs.length && !Iris.stop; si++) {
                        var sb = Dom.qa(document, navSel).filter(function(b) { return Dom.text(b) === subs[si] && b.offsetParent !== null; })[0];
                        if (!sb) continue;
                        var so = location.href, ss = Dom.q(document, 'a[href*="/item/"], a[href*="mod=quickView"]'), ssh = ss ? ss.getAttribute('href') : null;
                        sb.scrollIntoView({ behavior: "auto", block: "center" });
                        await wait(200);
                        Dom.click(sb, true);
                        Iris.log('Loading Subcategory: ' + subs[si], 'info');
                        await waitSwap(so, ssh);
                        await grid(subs[si]);
                    }
                }
            }
        };

        // =============================================================================
        // 21. ADAPTER - WOLT (React fiber first, DOM modal fallback, nutrition/iframe extractor)
        // =============================================================================
        var Wolt = {
            match: function(h) { return h.indexOf('wolt') > -1; },
            structure: function() {
                var u = location.href;
                if (u.indexOf('/venue/') > -1) return 'Retail';
                if (u.indexOf('/restaurant/') > -1) return 'Restaurant';
                return document.querySelector("a[data-test-id='CardLinkButton']") ? 'Retail' : 'Restaurant';
            },
            fiber: function(node) {
                var fk = Object.keys(node).find(function(k) { return k.indexOf('__reactFiber$') === 0; });
                if (!fk) return null;
                var cur = node[fk], found = null;
                for (var depth = 0; cur && !found && depth < 15; depth++, cur = cur.return) {
                    var p = cur.memoizedProps;
                    if (!p) continue;
                    if (p.item || p.menuItem || p.product || p.dish) { found = p.item || p.menuItem || p.product || p.dish; break; }
                    var search = function(obj, d) {
                        if (!obj || typeof obj !== 'object' || d > 3 || found) return;
                        if (obj.name && (obj.price !== undefined || obj.basePrice !== undefined)) { found = obj; return; }
                        try { Object.keys(obj).forEach(function(k) { search(obj[k], d + 1); }); } catch (e) {}
                    };
                    search(p, 0);
                }
                return found;
            },
            fiberOptions: function(item) {
                var out = [], src = item && (item.options || item.choices || item.modifiers);
                if (!Array.isArray(src)) return out;
                src.forEach(function(g) {
                    var gName = g.name || "Options";
                    var min = g.minTotalSelectionAmount != null ? Number(g.minTotalSelectionAmount) : 0;
                    var max = g.maxTotalSelectionAmount != null ? Number(g.maxTotalSelectionAmount) : 0;
                    if (g.minTotalSelectionAmount === undefined && g.selectionConstraints) {
                        min = g.selectionConstraints.min != null ? Number(g.selectionConstraints.min) : 0;
                        max = g.selectionConstraints.max != null ? Number(g.selectionConstraints.max) : 0;
                    }
                    var each = g.maxSingleOptionValueQuantity != null ? Number(g.maxSingleOptionValueQuantity) : 1;
                    (g.values || g.choices || g.items || []).forEach(function(c) {
                        out.push({ group: gName, name: c.name || c.label || "Unknown", price: Price.fromMinor(c.price !== undefined ? c.price : (c.priceDelta || 0)), group_type: each > 1 ? 'counter' : 'multiselect', group_min: min, group_max: max, group_each_max: each });
                    });
                });
                return out;
            },
            fiberModalOptions: function(modal) {
                try {
                    var fk = Object.keys(modal).find(function(k) { return k.indexOf('__reactFiber$') === 0; });
                    if (!fk) return [];
                    var seen = new WeakSet();
                    var find = function(obj, keys, d) {
                        if (!obj || typeof obj !== 'object' || d > 15 || seen.has(obj)) return null;
                        seen.add(obj);
                        for (var i = 0; i < keys.length; i++) if (obj[keys[i]] != null) return obj[keys[i]];
                        var ks = Object.keys(obj);
                        for (var j = 0; j < ks.length; j++) { try { var v = obj[ks[j]]; if (v && typeof v === 'object') { var r = find(v, keys, d + 1); if (r) return r; } } catch (e) {} }
                        return null;
                    };
                    var data = find(modal[fk].memoizedProps, ['menuItem', 'productInfo', 'product'], 0);
                    return data ? Wolt.fiberOptions(data) : [];
                } catch (e) { return []; }
            },
            domModalOptions: function(modal, ctx) {
                var d = ctx.domain, s = ctx.structure, out = [];
                var groups = Dom.qa(modal, Cfg.sel(d, s, 'OptionGroup'));
                if (!groups.length) groups = Dom.qa(modal, Cfg.sel(d, s, 'OptionGroupTitle')).map(function(l) { return l.parentElement; }).filter(Boolean);
                groups.forEach(function(g) {
                    var title = Dom.text(Dom.q(g, Cfg.sel(d, s, 'OptionGroupTitle'))) || "Options";
                    Dom.qa(g, Cfg.sel(d, s, 'OptionInput')).forEach(function(input) {
                        var row = input.closest('label');
                        if (!row) return;
                        var clone = row.cloneNode(true);
                        var orig = Dom.q(clone, Cfg.sel(d, s, 'OptionPriceOriginal')), reg = Dom.q(clone, Cfg.sel(d, s, 'OptionPrice'));
                        var price = Price.normalize(orig && Dom.text(orig) ? Dom.text(orig) : Dom.text(reg));
                        [orig, reg].concat(Dom.qa(clone, 'del, input, svg')).forEach(function(x) { if (x) x.remove(); });
                        var nm = Dom.text(Dom.q(clone, Cfg.sel(d, s, 'OptionName')) || clone).replace(/^[,\-\+]+/, '').trim();
                        if (nm) out.push({ group: title, name: nm, price: price || '0' });
                    });
                });
                return out;
            },
            nutrition: async function(currentDesc, ctx, modal, expectedName) {
                var finalDesc = currentDesc || '', extra = '';
                var scan = function(context) {
                    if (!context) return '';
                    var clone = context.cloneNode(true), out = '';
                    Dom.qa(clone, "script, style, noscript, iframe, svg, fieldset, [data-test-id*='product-option-group'], [data-test-id*='option-group'], [data-test-id*='OptionGroup'], form, input, button").forEach(function(el) { el.remove(); });
                    var okHead = /allerg|alerg|aditiv|additiv|nutri|ingredient|valori|skład|odżyw|slož|výživ|zlož|prísad|koostis|toitev|sastāv|uztur|suded|maistin|αλλεργ|συστατικ|διατροφ|προσθετ|алерг|інгред|състав|хранител|харчов|добав|informa[tț]i|detalii|ingrediente|e-uri|aditivi|gramaj|calorii|caloric|kj|kcal/i;
                    var none = /^(none|nu|brak|nie|ne|žádné|žiadne|bez|όχι|κανένα|χωρίς|ні|няма|-)$/i, loading = /loading|încarc|incarc|wczyty|načít|загруз|заван|laddar|charg|cargand|yüklen/i;
                    Dom.qa(clone, 'h3, h4, h2, h5, dt, strong, b').forEach(function(h) {
                        var title = Dom.text(h), low = title.toLowerCase();
                        if (low.indexOf('gtin') > -1 || !okHead.test(low) || /alege|selecteaz[aă]|op[tț]iun|extra|ambalaj|tac[aă]mur/i.test(low)) return;
                        var val = Dom.text(h.nextElementSibling);
                        if (!val && h.parentElement) { var inner = h.parentElement.querySelector('p, dd, div[class*="description"], span[class*="value"]'); if (inner && inner !== h) val = Dom.text(inner); }
                        if (!val || /\+40|\+\d{10}/.test(val) || loading.test(val) || none.test(val)) return;
                        if (out.indexOf(title + ":") === -1) out += title + ": " + val.replace(/\s{2,}/g, ' ') + "\n";
                    });
                    Dom.qa(clone, 'div[class*="InfoItem"], div[class*="info-item"], dl, div[class*="row"]').forEach(function(item) {
                        var l = Dom.q(item, 'dt, span[class*="label"], strong, b, h4, h3'), v = Dom.q(item, 'dd, span[class*="value"], p, span:not(:first-child)');
                        var lt = Dom.text(l), vt = Dom.text(v);
                        if (lt && vt && lt.toLowerCase().indexOf('gtin') === -1 && !none.test(vt) && !/\+40|\+\d{10}/.test(vt) && out.indexOf(lt + ":") === -1) out += lt + ": " + vt + "\n";
                    });
                    if (!out) {
                        var raw = Dom.raw(clone.body || clone);
                        var grab = function(re) { var m = raw.match(re); return m && m[1] ? m[1].trim().replace(/\n+/g, ' ') : ''; };
                        var ing = grab(/(?:Ingrediente|Ingredients)[:\s]*([\s\S]*?)(?=(?:Alergeni|Aditivi|Valori|E-uri|GTIN|\n\n|$))/i);
                        var alg = grab(/(?:Alergeni|Allergens)[:\s]*([\s\S]*?)(?=(?:Ingrediente|Aditivi|Valori|E-uri|GTIN|\n\n|$))/i);
                        var adt = grab(/(?:Aditivi|Aditivi alimentari|E-uri|Conservanți|Coloranți)[:\s]*([\s\S]*?)(?=(?:Ingrediente|Alergeni|Valori|GTIN|\n\n|$))/i);
                        var nut = grab(/(?:Valori nutriționale|Nutritional values|100g)[:\s]*([\s\S]*?)(?=(?:Ingrediente|Alergeni|Aditivi|GTIN|\n\n|$))/i);
                        if (ing) out += "Ingrediente: " + ing + "\n"; if (alg) out += "Alergeni: " + alg + "\n"; if (adt) out += "Aditivi: " + adt + "\n"; if (nut) out += "Valori nutriționale: " + nut + "\n";
                    }
                    return out.replace(/GTIN[:\s]*\d+\s*\n?/gi, '').replace(/(?:arătați mai mult|aratati mai mult|mai multe informații|mai multe informatii)/gi, '').trim();
                };
                if (modal) {
                    var sc = Dom.q(modal, 'div[class*="scrollbar"] > div') || Dom.q(modal, 'div[style*="overflow"]') || modal;
                    sc.scrollTop = 0; await wait(100); sc.scrollTop = 1200; await wait(200);
                }
                extra = scan(modal ? (Dom.q(modal, '[data-test-id="product-modal-description"], #product-description, p[class*="derkm51"]') || modal) : null);
                if (!extra) {
                    var root = modal || document.body, src = null;
                    var frame = Dom.q(root, "iframe[data-test-id='product-info-iframe'], iframe#product-info-iframe");
                    if (frame && frame.src) src = frame.src;
                    if (!src) {
                        var det = (Field.get(root, ctx, 'DetailsButton', null) || {}).el;
                        if (!det) det = Dom.qa(root, 'span, button, a').filter(function(x) { return /product info|detalii produs|informa[tț]ii produs|informazioni|alergen|allergen info|πληροφορίες|informace|produktinfo|product details|ver detalhes|informacje/i.test(Dom.text(x)); })[0];
                        var btn = det ? (det.tagName === 'BUTTON' ? det : det.closest('button')) : null;
                        if (btn) {
                            Dom.click(btn, true);
                            for (var wc = 0; wc < 12 && !src; wc++) { await wait(200); var f2 = Dom.q(document, "iframe[data-test-id='product-info-iframe'], iframe#product-info-iframe"); if (f2 && f2.src) src = f2.src; }
                        }
                    }
                    if (src) {
                        var html = await Dom.jsonp(src, 4000);
                        if (html) { try { extra = scan(new DOMParser().parseFromString(html, 'text/html')); } catch (e) {} }
                    }
                    var dialogs = Dom.qa(document, 'div[role="dialog"]');
                    if (dialogs.length > 1) {
                        var topD = dialogs[dialogs.length - 1], cb = Dom.q(topD, "button[data-test-id='modal-close-button'], button[aria-label*='Close']");
                        if (cb) Dom.click(cb, true); else Dom.esc();
                        await wait(200);
                    }
                }
                if (extra) { Story.add('Website_API_JSON', 'Nutrition', expectedName, 'Nutrition / allergens extracted.'); finalDesc += (finalDesc ? "\n\n" : "") + extra; }
                return finalDesc.trim();
            },
            run: async function(ctx) {
                var d = ctx.domain, s = ctx.structure, retail = s === 'Retail';
                Iris.log("Wolt God Mode: Fiber + Full DOM Fallback", 'phase');
                Pace.set({ base: 0, jitter: 0 });
                var MODAL = Cfg.sel(d, s, 'Modal'), CLOSE = Cfg.sel(d, s, 'CloseButton');
                var CARD = retail ? "li[data-test-id='ItemCard'], " + Cfg.sel(d, s, 'Card') : Cfg.sel(d, s, 'Card');
                var secOpts = { cardSel: CARD, headSel: retail ? Cfg.sel(d, s, 'CategoryTitle') : 'h2, ' + Cfg.sel(d, s, 'CategoryTitle'), chromeSel: 'aside, nav, [role="dialog"], #iris-widget', containerSel: '[data-test-id="MenuSection"]' };
                var targets = [location.pathname], names = new Map();
                if (retail) {
                    var prim = Dom.qa(document, 'a[data-variant^="primary"]');
                    if (!prim.length) prim = Dom.qa(document, 'a[data-test-id="navigation-bar-link"], a[data-test-id="navigation-bar-active-link"]').filter(function(a) { return !a.closest('[class*="subItems"], ul ul'); });
                    prim.forEach(function(a) {
                        var href = a.getAttribute('href');
                        if (!href || href.indexOf('/items/') === -1) return;
                        var nm = Dom.text(Dom.q(a, '[data-test-id="NavigationListItem-title"]') || a);
                        if (!Promo.isPromo(nm) && !names.has(href)) names.set(href, nm);
                    });
                    if (names.size) targets = Array.from(names.keys());
                }
                var cardOne = Sel.split(Cfg.sel(d, s, 'Card'))[0];
                var mother = 'General';

                var processCard = async function(card) {
                    if (Dom.text(card).length < 3) return 'skip';
                    var cat = retail ? mother : (Dom.text(Dom.q(card.closest('[data-test-id="MenuSection"]') || document.createElement('i'), '[data-test-id="MenuSectionTitle"] h2, [data-test-id="MenuSectionTitle"], h2')) || Sections.categoryOf(card, secOpts) || mother);
                    var head = !retail && !card.closest('[data-test-id="MenuSection"]') ? Sections.resolve(secOpts).heads.filter(function(h) { return Dom.follows(h, card); }).pop() : null;
                    var carousel = head && (!!head.closest('#popular, [class*="r1j2ymwb"]') || !!(head.parentElement && head.parentElement.querySelector('button[aria-label*="Precedent"], button[aria-label*="Înainte"], button[aria-label*="Previous"], button[aria-label*="Next"]')));
                    var nameEl = Dom.q(card, '[data-test-id="horizontal-item-card-header"], [data-test-id*="name"], h3') || (Field.get(card, ctx, 'Name', Verify.el.name) || {}).el;
                    var name = nameEl ? Dom.text(nameEl) : (Txt.lines(Dom.raw(card))[0] || '');
                    var href = (Dom.q(card, 'a') || { getAttribute: function() { return ''; } }).getAttribute('href') || '';
                    // KERNEL PORT: Wolt's own content id sits in the card DOM (id="item-card-content-<hex>"); it is the most reliable key
                    var contentNode = Dom.q(card, '[id^="item-card-content-"], [data-test-id*="item-card-content-"]');
                    var cardIdHex = contentNode && contentNode.id ? contentNode.id.replace('item-card-content-', '').trim() : '';
                    var idm = cardIdHex || (href.match(/itemid-([a-f0-9]+)/i) || href.match(/item\/([a-f0-9]+)/i) || String(card.id || '').match(/([a-f0-9]{12,})/i) || [])[1];
                    // Without an id, the card price keeps different portion sizes of one name apart
                    var prePrice = (Dom.raw(card).match(/(\d+[,.]\d{2})/) || [])[0] || '';
                    // One row per product PER real category: the same product id listed in "Gifts" and "Sweet Gifts" is two rows,
                    // so aggregate categories never vanish. Deciding whether they are true duplicates is left to the user.
                    var realCat = !carousel && cat !== 'General' && !Promo.isPromo(cat) && !Promo.isAllItems(cat);
                    var baseKey = idm ? 'id:' + idm : Store.keyFor({ name: name, category: cat, price: prePrice });
                    var key = baseKey && idm && realCat ? baseKey + '|c:' + Txt.key(cat) : baseKey;
                    if (!key) return 'skip';
                    if (!realCat && Store.hasBase(baseKey)) return 'dup'; // promo/carousel copy of a product already captured in a real category
                    key = Store.slot(key, card); if (key === null) return 'dup';
                    if ((carousel || Promo.isPromo(cat)) && IRIS.PROMO_ONLY_POLICY === 'drop') { Store.promoSeen(key, { name: name }, carousel ? 'carousel' : cat); return 'skip'; }

                    // Same product already scraped under another category: reuse its data instead of re-opening the modal
                    var twin = idm ? Store.twin(idm) : null;
                    if (twin) {
                        var clone = JSON.parse(JSON.stringify(twin));
                        delete clone._key; delete clone._order; delete clone._cats; delete clone._promoCats;
                        Con.say('skip', '🔁 "' + name + '" is also listed under "' + cat + '" (first seen under "' + ((twin._cats || [])[0] || '?') + '") → kept as its own row per category');
                        Adapter.emit(ctx, key, clone, card, cat, false);
                        return 'new';
                    }

                    Iris.log('Scraping: ' + name.substring(0, 20) + '...', 'info');
                    var rec = Rec.make({ name: name }, 'dom');
                    rec._wid = idm || '';
                    var item = Wolt.fiber(card);
                    if (item) {
                        Story.add('React_Fiber_Memory', 'All', item.name || name, "Extracted from Wolt's internal React RAM.");
                        var base = item.originalPrice !== undefined ? item.originalPrice : (item.basePrice !== undefined ? item.basePrice : item.price);
                        Rec.set(rec, 'name', item.name, 'hydration');
                        Rec.set(rec, 'desc', item.description, 'hydration');
                        if (base !== undefined) Rec.set(rec, 'price', Price.fromMinor(base), 'hydration');
                        Rec.set(rec, 'image', Adapter.cleanImage(item.imageSrc || (item.images && item.images[0] ? item.images[0].url : '')), 'hydration');
                        Rec.set(rec, 'options', Wolt.fiberOptions(item), 'hydration');
                    } else {
                        var pEl = Dom.q(card, '[data-test-id*="price"], [aria-label*="Price"], [class*="price"]');
                        if (pEl) Rec.set(rec, 'price', pEl.getAttribute('aria-label') || Dom.text(pEl), 'dom');
                        Rec.set(rec, 'desc', Dom.text(Dom.q(card, '[data-test-id*="description"], p.du2tpot, p')), 'dom');
                        Rec.set(rec, 'image', Adapter.cleanImage(Dom.image(card)), 'dom');
                    }
                    card.scrollIntoView({ behavior: "instant", block: "center" });
                    await wait(200);
                    var clickable = Dom.q(card, '[data-test-id*="item-card-button"]') || (Field.get(card, ctx, 'Clickable', null) || {}).el || card;
                    var modal = await Modal.open({ target: clickable, retargets: [Dom.q(card, 'a, button, [role="button"]'), card], modalSel: MODAL, closeSel: CLOSE, expect: rec.name, timeoutMs: 1500 });
                    if (modal) {
                        Dom.qa(modal, 'div[class*="overflow"], div[style*="overflow"], div[class*="scrollbar"]').forEach(function(sc) { sc.scrollTop = sc.scrollHeight; });
                        await wait(450);
                        if (!item) {
                            Adapter.modalName(rec, Field.text(modal, ctx, 'ModalName', Verify.el.modalName), 'Wolt');
                            Rec.set(rec, 'desc', Field.text(modal, ctx, 'ModalDescription', Verify.el.desc), 'dom');
                            Rec.set(rec, 'price', Adapter.cardPrice(modal, ctx, 'Modal'), 'dom');
                            var mi = Field.get(modal, ctx, 'ModalImage', Verify.el.image);
                            if (mi) Rec.set(rec, 'image', Adapter.cleanImage(Dom.image(mi.el)), 'dom');
                        }
                        if (!Rec.valid(rec, 'options')) {
                            var mo = Wolt.fiberModalOptions(modal), via = 'hydration';
                            if (!mo.length) { mo = Wolt.domModalOptions(modal, ctx); via = 'dom'; }
                            // If Wolt explicitly renders the option form and it is empty, the dish has zero modifiers.
                            // Only run heuristic discover if no dedicated option form container exists.
                            var woltForm = modal.querySelector('form#product-option-form, [data-test-id="product-options-form"]');
                            var hasExplicitEmptyForm = woltForm && !woltForm.querySelector('input, fieldset, [data-test-id*="option-group"]');
                            
                            if (!mo.length && !hasExplicitEmptyForm) { 
                                mo = Opt.discover(modal); 
                                via = 'heuristic'; 
                            }
                            if (mo.length) {
                                Rec.set(rec, 'options', Opt.finalize(mo, rec), via);
                            }
                        }
                        var full = await Wolt.nutrition(rec.desc, ctx, modal, rec.name);
                        if (full && full !== rec.desc) { rec.desc = full; rec._prov.desc = rec._prov.desc || 'dom'; }
                    }
                    rec = await Calib.review(rec, card, modal, ctx, Adapter.siblings(card, CARD));
                    if (modal) await Modal.close({ modalSel: MODAL, closeSel: CLOSE });
                    Adapter.emit(ctx, key, rec, card, cat, false);
                    return 'new';
                };

                for (var ci = 0; ci < targets.length && !Iris.stop; ci++) {
                    window.scrollTo(0, 0);
                    await wait(600);
                    if (retail && names.size) {
                        var href = targets[ci], slug = href.split('?')[0].split('/').pop(), linkSel = 'a[href$="' + slug + '"]';
                        mother = names.get(href) || 'General';
                        if (location.pathname.indexOf(slug) === -1) {
                            var stale = Dom.q(document, cardOne), staleTxt = stale ? Dom.text(stale) : null;
                            var link = Dom.q(document, linkSel);
                            if (link) {
                                var side = link.closest('[class*="scrollbar"], [data-scrollbar-variant]');
                                if (side) side.scrollTop = Math.max(0, link.offsetTop - 100);
                                link.scrollIntoView({ behavior: "auto", block: "center" });
                                await wait(400);
                                link = Dom.q(document, linkSel);
                                if (link) Dom.click(link, true);
                                Iris.log("Loading Category " + (ci + 1) + " of " + targets.length, 'info');
                                for (var uw = 0; uw < 30 && location.pathname.indexOf(slug) === -1; uw++) {
                                    await wait(200);
                                    if (uw % 5 === 4) { link = Dom.q(document, linkSel); if (link) Dom.click(link, true); }
                                }
                                for (var dw = 0; dw < 40; dw++) {
                                    var chk = Dom.q(document, cardOne);
                                    if (!chk || (staleTxt && Dom.text(chk) !== staleTxt) || Dom.q(document, '[class*="Skeleton"], [data-test-id*="loading"]')) break;
                                    await wait(100);
                                }
                                for (var wc = 0; wc < 40 && Dom.q(document, '[class*="Skeleton"], [class*="loader"], [data-test-id*="loading"]'); wc++) await wait(100);
                                await wait(800);
                                window.scrollTo(0, 0);
                            }
                        } else {
                            Iris.log("Scraping Category " + (ci + 1) + " of " + targets.length, 'info');
                            await wait(1000);
                        }
                        // Guard: the page must actually show THIS category's heading before cards are read, otherwise the
                        // previous category's cards would be labelled with the new name.
                        var wantHead = Txt.key(mother), headOk = false;
                        for (var hw = 0; hw < 40 && !headOk; hw++) {
                            headOk = Dom.qa(document, 'main h2, [data-test-id="MenuSectionTitle"]').some(function(h) { return Txt.key(Dom.text(h)) === wantHead; });
                            if (!headOk) {
                                if (hw === 20) { var rl = Dom.q(document, linkSel); if (rl) Dom.click(rl, true); }
                                await wait(200);
                            }
                        }
                        Con.say(headOk ? 'info' : 'warn', (headOk ? '🛡️ CHECK · Page switched to category "' : '⚠️ CHECK · Heading for category "') + mother + (headOk ? '" ✔' : '" never appeared → scraping anyway (items may be filed under the wrong category)'));
                        Crawl.reset();
                    }
                    await Crawl.run({
                        cards: function() { return Dom.qa(document, CARD).filter(function(el) { return el.offsetParent !== null; }); },
                        handle: processCard, step: 0.4, settleMs: 600, bottomIdle: 10, idleMax: 20
                    });
                }
                if (retail && names.size) {
                    var emptyCats = [];
                    names.forEach(function(nm) {
                        var n = 0;
                        Store.recs.forEach(function(r) { if ((r._cats || []).some(function(c) { return Txt.key(c) === Txt.key(nm); })) n++; });
                        if (!n) emptyCats.push(nm);
                    });
                    Con.say(emptyCats.length ? 'warn' : 'ok', '🧭 Category coverage · ' + names.size + ' categories found, ' + (names.size - emptyCats.length) + ' contain products' + (emptyCats.length ? ' · EMPTY: ' + emptyCats.join(', ') : ''));
                    if (emptyCats.length) QA.notes.push('Wolt categories with no items: ' + emptyCats.join(', '));
                }
            }
        };

        // =============================================================================
        // 22. ADAPTER - FOODORA (GraphQL + __NEXT_DATA__ cache, Shop & Restaurant)
        // =============================================================================
        var Foodora = {
            match: function(h) { return h.indexOf('foodora') > -1; },
            structure: function() { return location.href.indexOf('/shop/') > -1 ? 'Shop' : 'Restaurant'; },
            // The old code labelled variants "Vyberte variantu" (Czech) on EVERY market
            variantLabel: function() { return (document.documentElement.lang || '').slice(0, 2).toLowerCase() === 'cs' ? 'Vyberte variantu' : 'Variant'; },
            labelling: function(fl) {
                if (!fl) return '';
                var out = '';
                ['allergens', 'additives', 'nutritionFacts', 'productInfos', 'warnings'].forEach(function(k) {
                    (fl[k] || []).forEach(function(info) { out += (info.labelTitle || k) + ': ' + (info.labelValues ? info.labelValues.join(', ') : '') + '\n'; });
                });
                return out.trim() ? "--- Nutritional Info ---\n" + out.trim() : '';
            },
            entry: function(prod, retail) {
                var id = retail ? (prod.productID || prod.parentID || prod.id) : prod.id;
                var name = retail ? (prod.name || prod.title) : (prod.title || prod.name);
                if (!id || !name) return null;
                var opts = [], price = prod.price, vl = Foodora.variantLabel();
                // Only "Další produkty" (other products) is a cross-sell; "Další přísady" (more toppings) is a REAL group
                var isXSell = function(t) { return /další produkt|cross-sell/i.test(t || ''); };
                if (Array.isArray(prod.variations) && prod.variations.length) {
                    if (prod.variations.length > 1) prod.variations.forEach(function(v) { opts.push({ group: vl, name: v.name || v.title || 'Variant', price: Price.normalize(v.price != null ? v.price : 0) }); });
                    else if (prod.variations[0].price != null) price = prod.variations[0].price;
                    (prod.variations[0].choiceGroups || []).forEach(function(g) {
                        var gn = g.title || 'Options';
                        if (isXSell(gn)) return;
                        (g.choices || []).forEach(function(c) { opts.push({ group: gn, name: c.title || c.name || 'Unknown', price: Price.normalize(c.price != null ? c.price : 0) }); });
                    });
                } else if (Array.isArray(prod.product_variations)) {
                    if (prod.product_variations.length > 1) prod.product_variations.forEach(function(v) { opts.push({ group: vl, name: v.name || 'Variant', price: Price.normalize(v.price != null ? v.price : 0) }); });
                    (prod.toppings || []).forEach(function(t) {
                        var tn = t.title || t.name || 'Options';
                        if (isXSell(tn)) return;
                        (t.options || []).forEach(function(o) { opts.push({ group: tn, name: o.name || 'Unknown', price: Price.normalize(o.price != null ? o.price : 0) }); });
                    });
                }
                var desc = [prod.description || '', Foodora.labelling(prod.foodLabelling)].filter(Boolean).join('\n\n');
                return { ids: [id], names: [name], data: { name: name, price: price, desc: desc, image: prod.imageUrl || (prod.urls && prod.urls[0]) || '', options: opts, cat: prod.menuCategory && prod.menuCategory.title } };
            },
            install: function() {
                Net.route('foodora', function(u) { return u.indexOf('graphql') > -1; }, function(json) {
                    if (!json || !json.data) return;
                    var d = json.data, e = null;
                    if (d.restaurantProduct) e = Foodora.entry(d.restaurantProduct, false);
                    else if (d.product && d.product.title) e = Foodora.entry(d.product, false);
                    else if (d.productDetails && d.productDetails.product) e = Foodora.entry(d.productDetails.product, true);
                    if (e) Net.index('foodora', e);
                });
                try {
                    var nd = document.getElementById('__NEXT_DATA__');
                    if (nd) {
                        var seen = new WeakSet();
                        var walk = function(o) {
                            if (!o || typeof o !== 'object' || seen.has(o)) return;
                            seen.add(o);
                            if (o.__typename === "RestaurantProductData" && o.id && o.title) { var e = Foodora.entry(o, false); if (e) Net.index('foodora', e); }
                            (Array.isArray(o) ? o : Object.keys(o).map(function(k) { return o[k]; })).forEach(walk);
                        };
                        walk(JSON.parse(nd.textContent));
                    }
                } catch (e) {}
            },
            domOptions: function(modal) {
                var out = [];
                Dom.qa(modal, '[data-testid="item-modifier-variations-list"], [data-testid="item-modifier-options-list"]').forEach(function(list) {
                    var gn = Dom.text(Dom.q(list, '[data-testid="item-modifier-options-section-title"], h3')) || 'Options';
                    if (/další produkt|cross-sell/i.test(gn)) return;
                    Dom.qa(list, '[data-testid="item-modifier-variation"], [data-testid="item-modifier-topping"]').forEach(function(it) {
                        var nm = Dom.text(Dom.q(it, '[data-testid="item-modifier-item-name"]'));
                        if (!nm) return;
                        var orig = Dom.q(it, 'del, s, [data-testid*="price-before-discount"]'), std = Dom.q(it, '[data-testid="item-modifier-item-price"]');
                        var raw = orig && /\d/.test(Dom.text(orig)) ? Dom.text(orig) : '';
                        if (!raw && std) { var c = std.cloneNode(true); Dom.qa(c, 'del, s').forEach(function(x) { x.remove(); }); raw = Dom.text(c); }
                        out.push({ group: gn, name: nm, price: Price.normalize(raw.replace(nm, '')) || '0' });
                    });
                });
                return out;
            },
            run: async function(ctx) {
                var d = ctx.domain, s = ctx.structure, shop = s === 'Shop';
                Iris.log(shop ? "Foodora Shop Turbo Mode" : "Foodora Restaurant Turbo Mode", 'phase');
                Pace.set({ base: 0, jitter: 0 });
                var MODAL = Cfg.sel(d, s, 'Modal', "div[role='dialog']") + ", div[role='dialog']", CLOSE = Cfg.sel(d, s, 'CloseButton');
                var CARD = Cfg.sel(d, s, 'Card');
                var heads = { cardSel: CARD, headSel: Cfg.sel(d, s, 'CategoryTitle', 'h2'), chromeSel: 'aside, nav, [role="dialog"], #iris-widget' };
                if (shop) await wait(2000);
                var cards = Cfg.findAll(document, d, s, 'Card');
                Iris.log('Found ' + cards.length + ' items.', 'info');
                for (var i = 0; i < cards.length && !Iris.stop; i++) {
                    var card = cards[i];
                    if (!card.isConnected) continue;
                    var name = Field.text(card, ctx, 'Name', Verify.el.name) || Adapter.cardName(card, ctx);
                    var cat = 'General';
                    if (shop) {
                        var parent = card.closest(Cfg.sel(d, s, 'CategoryContainer', 'div.base-category-page__subcategory'));
                        if (parent) cat = Field.text(parent, ctx, 'CategoryTitle', Verify.el.any) || cat;
                    } else cat = Sections.categoryOf(card, heads) || 'General';
                    var key = Store.itemKey(name, cat, Adapter.cardPrice(card, ctx));
                    if (!key) continue;
                    key = Store.slot(key, card); if (key === null) continue;
                    if (Promo.isPromo(cat) && cat !== 'General' && IRIS.PROMO_ONLY_POLICY === 'drop') { Store.promoSeen(key, { name: name }, cat); continue; }

                    var rec = Rec.make({ name: name, price: Adapter.cardPrice(card, ctx), desc: shop ? '' : Field.text(card, ctx, 'Description', Verify.el.desc) }, 'dom');
                    var imgEl = (Field.get(card, ctx, 'Image', null) || {}).el;
                    Rec.set(rec, 'image', Dom.image(imgEl || card), 'dom');
                    Iris.log('Scraping ' + (i + 1) + '/' + cards.length, 'info');
                    Iris.updateProgress(i + 1, cards.length);
                    card.scrollIntoView({ behavior: "auto", block: "center" });
                    var since = Date.now();
                    Dom.click((Field.get(card, ctx, 'Clickable', null) || {}).el || card);
                    var got = await Net.waitFor('foodora', { name: name, since: since, timeoutMs: 1800, stopWhen: function(ms) { var m = Modal.find(MODAL); return ms > 1050 && m && !Modal.loading(m); } });
                    if (!got && !Modal.find(MODAL)) { Dom.click(card); got = await Net.waitFor('foodora', { name: name, since: since, timeoutMs: 1200 }); }
                    var modal = await Modal.await({ modalSel: MODAL, expect: name, timeoutMs: 500 });
                    if (got) {
                        var p = got.entry.data;
                        Story.add('Website_API_JSON', 'All', p.name, 'Successfully extracted from API/JSON intercept (' + got.how + ').');
                        Rec.set(rec, 'name', p.name, 'api'); Rec.set(rec, 'price', p.price, 'api'); Rec.set(rec, 'desc', p.desc, 'api');
                        Rec.set(rec, 'image', p.image, 'api'); Rec.set(rec, 'options', Opt.finalize(p.options, rec), 'api');
                        if (p.cat && !shop) cat = p.cat;
                    } else QA.payloadMisses.push(name);
                    if (modal) {
                        if (shop && !got) {
                            Rec.set(rec, 'desc', Field.text(modal, ctx, 'ModalDescription', Verify.el.desc), 'dom');
                            var exp = (Field.get(modal, ctx, 'DescriptionExpand', null) || {}).el;
                            if (exp) {
                                Dom.click(exp); await wait(500);
                                var extra = Cfg.findAll(modal, d, s, 'Nutrition').map(Dom.text).filter(Boolean).join('\n');
                                if (extra) Rec.set(rec, 'desc', (rec.desc ? rec.desc + '\n' : '') + extra, 'dom');
                            }
                        }
                        if (!shop && !Rec.valid(rec, 'options')) {
                            var mo = Foodora.domOptions(modal);
                            if (!mo.length) mo = Opt.discover(modal);
                            Rec.set(rec, 'options', Opt.finalize(mo, rec), 'dom');
                        }
                        if (!got) { var mi = Field.get(modal, ctx, 'ModalImage', Verify.el.image); if (mi) Rec.set(rec, 'image', Dom.image(mi.el), 'dom'); }
                    }
                    rec = await Calib.review(rec, card, modal, ctx, Adapter.siblings(card, CARD));
                    if (modal) await Modal.close({ modalSel: MODAL, closeSel: CLOSE, graceMs: 50 }); else Dom.esc();
                    Adapter.emit(ctx, key, rec, card, cat, true);
                }
            }
        };

        // =============================================================================
        // 23. ADAPTER - JUST EAT GROUP (CDN blueprint miner, section crawl OR tab mode)
        // =============================================================================
        var JustEat = {
            items: new Map(), groups: new Map(), mods: new Map(), bgWarned: false,
            match: function(h) { return /just-eat|takeaway|pyszne|lieferando|thuisbezorgd|bistro\.sk/.test(h); },
            structure: function() { return 'Restaurant'; },
            indexItem: function(it) {
                var nm = it.Name || it.name;
                if (typeof nm === 'object' && nm) nm = Object.values(nm)[0];
                if (nm) JustEat.items.set('n:' + Txt.key(nm), it);
                if (it.Id || it.id) JustEat.items.set('id:' + String(it.Id || it.id), it);
            },
            mine: async function() {
                var ingest = function(json) {
                    if (!json) return;
                    (json.Items || []).forEach(JustEat.indexItem);
                    (json.ModifierGroups || []).forEach(function(g) { JustEat.groups.set(String(g.Id), g); });
                    (json.ModifierSets || []).forEach(function(m) { JustEat.mods.set(String(m.Id), m); });
                };
                var res = performance.getEntriesByType("resource").map(function(r) { return r.name; });
                var html = document.documentElement.innerHTML;
                var findUrl = function(suffix) {
                    var u = res.filter(function(n) { return n.indexOf(suffix) > -1; })[0];
                    if (!u) { var m = html.match(new RegExp('https:\\/\\/[^"\'\\s]*globalmenucdn[^"\'\\s]*' + suffix.replace('.', '\\.'), 'i')); if (m) u = m[0].replace(/\\u002F/g, '/'); }
                    return u;
                };
                var urls = [findUrl('_items.json'), findUrl('_itemDetails.json')].filter(Boolean);
                await Promise.all(urls.map(function(u) { return fetch(u).then(function(r) { return r.json(); }).then(ingest).catch(function() {}); }));
                // Pyszne preloaded state (walked with a WeakSet - the old miner wrote _visited onto the site's own objects)
                try {
                    var state = window.next.router.components['/menu'].props.appProps.preloadedState, seen = new WeakSet();
                    var walk = function(o) {
                        if (!o || typeof o !== 'object' || seen.has(o)) return;
                        seen.add(o);
                        if (typeof o.name === 'string' && o.variations && o.variations[0] && o.variations[0].basePrice !== undefined) JustEat.indexItem(o);
                        else if (o.name && Array.isArray(o.modifiers) && o.maxChoices !== undefined && o.id) JustEat.groups.set(String(o.id), o);
                        else if (o.modifier && o.modifier.name && o.modifier.additionPrice !== undefined && o.id) JustEat.mods.set(String(o.id), o);
                        Object.keys(o).forEach(function(k) { if (k !== 'parent' && k !== 'window') walk(o[k]); });
                    };
                    walk(state);
                } catch (e) {}
                Con.say('ok', '📦 DATA SOURCE · Just Eat menu data read from the page (' + JustEat.items.size + ' product keys indexed)');
            },
            // Bulgaria (euro since 2026-01-01): only convert BGN->EUR when the card price says so
            money: function(raw, cardAmount) {
                var n = parseFloat(raw);
                if (!isFinite(n) || n <= 0) return 0;
                if (!/\.bg|\/bg/.test(location.href)) return n;
                var conv = n / IRIS.BGN_PER_EUR;
                if (cardAmount) return Math.abs(conv - cardAmount) < Math.abs(n - cardAmount) ? conv : n;
                if (!JustEat.bgWarned) { JustEat.bgWarned = true; QA.notes.push('BG market: blueprint prices converted BGN->EUR without a card price to confirm.'); }
                return conv;
            },
            build: function(it, rec, cardAmount) {
                var vars = it.Variations || it.variations || [], opts = [];
                Rec.set(rec, 'desc', it.Description || it.description, 'api');
                if (vars.length) {
                    var base = vars[0].BasePrice !== undefined ? vars[0].BasePrice : vars[0].basePrice;
                    var amount = JustEat.money(base, cardAmount);
                    if (amount) Rec.set(rec, 'price', amount, 'api');
                    if (vars.length > 1) vars.forEach(function(v) {
                        var vn = v.Name || v.name || "Variant";
                        if (typeof vn === 'object') vn = Object.values(vn)[0] || "Variant";
                        opts.push({ group: "Size / Variant", name: vn, price: Price.format(JustEat.money(v.BasePrice !== undefined ? v.BasePrice : v.basePrice, null)), group_type: 'multiselect', group_min: 0, group_max: 1, group_each_max: 1 });
                    });
                }
                var imgs = it.ImageSources || it.imageSources || [];
                if (imgs.length) { var path = imgs[0].Path || imgs[0].path; if (path) Rec.set(rec, 'image', path.replace('{transformations}', 'c_fill,f_auto,q_auto,w_600'), 'api'); }
                var gids = new Set();
                vars.forEach(function(v) { [].concat(v.ModifierGroupsIds || v.modifierGroupsIds || [], v.MenuGroupIds || v.menuGroupIds || []).forEach(function(id) { gids.add(String(id)); }); });
                gids.forEach(function(gid) {
                    var g = JustEat.groups.get(gid);
                    if (!g) return;
                    var gn = g.Name || g.name || 'Options';
                    if (typeof gn === 'object') gn = Object.values(gn)[0];
                    var min = Number(g.MinSelected !== undefined ? g.MinSelected : (g.minSelected || 0)), max = Number(g.MaxSelected !== undefined ? g.MaxSelected : (g.maxSelected || 0));
                    (g.Modifiers || g.modifiers || []).forEach(function(mid) {
                        var w = JustEat.mods.get(String(mid));
                        if (!w) return;
                        var m = w.Modifier || w.modifier || w;
                        var on = m.Name || m.name || 'Unknown';
                        if (typeof on === 'object') on = Object.values(on)[0];
                        opts.push({ group: gn, name: on, price: Price.format(JustEat.money(m.AdditionPrice !== undefined ? m.AdditionPrice : (m.additionPrice || 0), null)), group_type: 'multiselect', group_min: min, group_max: max, group_each_max: 1 });
                    });
                });
                Rec.set(rec, 'options', opts, 'api');
            },
            run: async function(ctx) {
                var d = ctx.domain, s = ctx.structure;
                Iris.log("JustEat/Bistro Turbo Mode (JSON Blueprint)", 'phase');
                Pace.set({ base: 0, jitter: 0 });
                await JustEat.mine();
                window.scrollTo(0, 0);
                await wait(500);
                var CARD = Cfg.sel(d, s, 'Card', '[data-qa="item"], li[data-item-id], [data-testid="menu-item"]');
                var secOpts = {
                    cardSel: CARD, headSel: Cfg.sel(d, s, 'CategoryTitle', 'h2, h3, [data-qa="heading"]'),
                    containerSel: 'section[data-qa="item-category"], [data-testid="menu-section"], section',
                    chromeSel: 'aside, nav, [role="dialog"], #iris-widget'
                };
                var POPULAR = '[data-qa="popular-items"], [class*="popular-items"], [class*="PopularItems"]';
                var handle = async function(card, fixedCat) {
                    if (card.offsetParent === null || card.closest(POPULAR)) return 'skip';
                    var domId = card.getAttribute('data-item-id') || card.getAttribute('id');
                    var name = Field.text(card, ctx, 'Name', Verify.el.name) || (Txt.lines(Dom.raw(card))[0] || '');
                    if (!name) return 'skip';
                    var cat = fixedCat || Sections.categoryOf(card, secOpts) || 'General';
                    var key = domId ? Store.idKey(domId, cat) : Store.itemKey(name, cat, Adapter.cardPrice(card, ctx));
                    if (!key) return 'skip';
                    key = Store.slot(key, card); if (key === null) return 'dup';
                    if (Promo.isPromo(cat) && cat !== 'General' && IRIS.PROMO_ONLY_POLICY === 'drop') { Store.promoSeen(key, { name: name }, cat); return 'skip'; }
                    Iris.log('Extracting ' + (Store.recs.size + 1) + ': ' + name.substring(0, 20) + '...', 'info');
                    var cardPrice = Adapter.cardPrice(card, ctx), cardAmount = cardPrice ? Price.parse(cardPrice).amount : null;
                    var rec = Rec.make({ name: name, price: cardPrice, image: Dom.image(Dom.q(card, Cfg.sel(d, s, 'Image')) || card) }, 'dom');
                    var it = JustEat.items.get('id:' + domId) || JustEat.items.get('n:' + Txt.key(name));
                    if (it) { JustEat.build(it, rec, cardAmount); Story.add('Website_API_JSON', 'All', name, 'Extracted relational fields from the CDN menu blueprint.'); }
                    else { QA.payloadMisses.push(name); Story.add('DOM_Visual_Fallback', 'All', name, 'Blueprint missing. Card DOM only.'); }
                    rec = await Calib.review(rec, card, null, ctx, Adapter.siblings(card, CARD));
                    Adapter.emit(ctx, key, rec, card, cat, false);
                    return 'new';
                };
                var tabSel = '[data-qa="menu-category-nav-categories-item"]';
                var tabs = Dom.qa(document, tabSel).map(Dom.text).filter(Boolean);
                var sectioned = Dom.qa(document, secOpts.containerSel).some(function(sec) { return sec.querySelector(CARD) && sec.querySelector(secOpts.headSel); });
                if (tabs.length && !sectioned) {
                    // Swiper tab navigation (the old condition made this branch unreachable on every JustEat domain)
                    Iris.log('Detected Swiper Category Nav: Processing ' + tabs.length + ' categories step-by-step.', 'phase');
                    for (var t = 0; t < tabs.length && !Iris.stop; t++) {
                        var tab = Dom.qa(document, tabSel).filter(function(el) { return Dom.text(el) === tabs[t]; })[0];
                        if (!tab) continue;
                        var sel = tab.hasAttribute('isselected') || tab.getAttribute('aria-selected') === 'true' || /selected/.test(tab.className);
                        if (!sel) { tab.scrollIntoView({ behavior: "auto", block: "center", inline: "center" }); await wait(250); Dom.click(tab, true); await wait(1200); }
                        window.scrollTo(0, 0);
                        await wait(400);
                        var visible = Dom.qa(document, CARD);
                        for (var v = 0; v < visible.length && !Iris.stop; v++) await handle(visible[v], tabs[t]);
                    }
                } else {
                    Iris.log("Running single-page section crawler...", 'info');
                    await Crawl.run({ cards: function() { return Dom.qa(document, CARD); }, handle: function(c) { return handle(c, null); }, step: 0.4, settleMs: 400, bottomIdle: 4, idleMax: 12 });
                }
            },
            // Old "PYSZNE CLEANUP": merge records that share a name, adopting missing price/image
            mergeByName: true
        };

        // =============================================================================
        // 24. ADAPTER - FOODY (catalog/product XHR, retry sweep, OOS catalog recovery)
        // =============================================================================
        var Foody = {
            OOS: { latitude: 34.672242, longitude: 33.003419, coreVersion: '2.112.11' },
            match: function(h) { return h.indexOf('foody') > -1; },
            structure: function() { return 'General'; },
            entry: function(p) {
                var desc = p.description || '', extra = '';
                if (p.food_labelling && typeof p.food_labelling === 'object') {
                    Object.keys(p.food_labelling).forEach(function(k) {
                        var v = p.food_labelling[k];
                        if (typeof v !== 'string' || !v.trim() || /^(html|render|url|link|uri|href|pdf|entry_id|id)$/i.test(k) || /^https?:\/\//i.test(v.trim())) return;
                        extra += "\n" + k.charAt(0).toUpperCase() + k.slice(1).replace(/_/g, ' ') + ": " + v.trim();
                    });
                }
                if (extra) desc += (desc ? "\n\n" : "") + "--- Nutritional Info ---" + extra;
                var img = p.images && p.images[0] && p.images[0].data && p.images[0].data.url ? p.images[0].data.url.split('?')[0] : '';
                if (/badge|icon/.test(img)) img = '';
                var opts = [];
                (p.tiers || []).forEach(function(t) {
                    var min = Number(t.min_choices !== undefined ? t.min_choices : (t.minChoices || 0)), max = Number(t.max_choices !== undefined ? t.max_choices : (t.maxChoices || 0));
                    (t.options || []).forEach(function(o) { opts.push({ group: t.name || 'Options', name: o.name || 'Unknown', price: Price.normalize(o.price !== undefined ? o.price : 0), group_type: 'multiselect', group_min: min, group_max: max, group_each_max: 1 }); });
                });
                return { ids: [p.code], names: [p.name], data: { name: p.name, price: p.price !== undefined ? parseFloat(p.price) : '', desc: desc, image: img, options: opts } };
            },
            install: function() {
                Net.route('foody', function(u) { return u.indexOf('foody.com.cy/v4/shops/catalog/product') > -1; }, function(json) {
                    if (json && json.data && json.data.code) Net.index('foody', Foody.entry(json.data));
                });
            },
            domOptions: function(modal, ctx) {
                var d = ctx.domain, s = ctx.structure, out = [];
                Dom.qa(modal, Cfg.sel(d, s, 'OptionGroup')).forEach(function(g) {
                    var gn = Dom.text(Dom.q(g, Cfg.sel(d, s, 'OptionGroupTitle'))) || 'Options';
                    Dom.qa(g, Cfg.sel(d, s, 'OptionItem')).forEach(function(it) {
                        var nm = Dom.text(Dom.q(it, Cfg.sel(d, s, 'OptionName')));
                        var pr = Dom.text(Dom.q(it, Cfg.sel(d, s, 'OptionPrice'))).replace('€', '').trim();
                        if (nm) out.push({ group: gn, name: nm, price: pr && pr !== '0.00' && pr !== '0' ? Price.normalize(pr) : '' });
                    });
                });
                return out;
            },
            fromModal: function(modal, rec, ctx, hadPayload) {
                if (!hadPayload) {
                    Rec.set(rec, 'desc', Field.text(modal, ctx, 'ModalDescription', Verify.el.desc), 'dom');
                    var mo = Foody.domOptions(modal, ctx);
                    if (!mo.length) mo = Opt.discover(modal);
                    Rec.set(rec, 'options', Opt.finalize(mo, rec), 'dom');
                }
                Rec.set(rec, 'price', Field.text(modal, ctx, 'ModalPrice', Verify.el.price), 'dom');
                if (!Rec.valid(rec, 'image')) Rec.set(rec, 'image', Dom.image((Field.get(modal, ctx, 'ModalImage', null) || {}).el), 'dom');
            },
            run: async function(ctx) {
                var d = ctx.domain, s = ctx.structure;
                Iris.log("Foody God Mode: XHR + Full DOM Fallback", 'phase');
                Pace.set({ base: 0, jitter: 0 });
                var CARD = Cfg.sel(d, s, 'Card', 'div[data-testid="menu-item-card"], div[class*="cc-contentWrapper"], div[class*="menu-item"]');
                var MODAL = Cfg.sel(d, s, 'Modal', 'div[role="dialog"]') + ', div[role="dialog"]';
                var CLOSE = 'div[class*="sn-modalClose"], button[class*="close"], [aria-label="Close"]';
                var catSel = Cfg.sel(d, s, 'CategoryTitle', 'h1, h2, h3').replace(/#[a-zA-Z0-9_-]+\s*>\s*/g, '');
                var openFor = async function(card, name) {
                    card.scrollIntoView({ behavior: "instant", block: "center" });
                    await wait(50);
                    var since = Date.now();
                    Dom.click(card, true);
                    var got = await Net.waitFor('foody', { name: name, since: since, timeoutMs: 1500 });
                    var modal = await Modal.await({ modalSel: MODAL, expect: name, timeoutMs: got ? 400 : 1200 });
                    return { got: got, modal: modal };
                };
                await Crawl.run({
                    cards: function() { return Dom.qa(document, CARD).filter(function(el) { return Dom.shown(el) && !el.closest('aside, nav, footer, [class*="cart"]'); }); },
                    handle: async function(card) {
                        var nameEl = Dom.q(card, 'h2, h3, [class*="name"], [data-testid*="name"]');
                        var name = nameEl ? Dom.text(nameEl) : (Txt.lines(Dom.raw(card))[0] || '');
                        var cat = 'General', sec = card.closest('section, div[id], [data-testid*="category"]');
                        if (sec) { var h = Dom.text(Dom.q(sec, catSel + ', h1, h2, h3')); if (h.length > 2 && !/IRIS ACTIVATED|cart/i.test(h)) cat = h; }
                        var key = Store.itemKey(name, cat, (Dom.raw(card).match(/(\d+[,.]\d{2})/) || [])[0]);
                        if (!key) return 'skip';
                        key = Store.slot(key, card); if (key === null) return 'dup';
                        if (Promo.isPromo(cat) && cat !== 'General' && IRIS.PROMO_ONLY_POLICY === 'drop') { Store.promoSeen(key, { name: name }, cat); return 'skip'; }
                        Iris.log('Scraping: ' + name.substring(0, 20) + '...', 'info');
                        var rec = Rec.make({ name: name }, 'dom');
                        var r = await openFor(card, name);
                        if (r.got) {
                            var p = r.got.entry.data;
                            Story.add('Website_API_JSON', 'All', p.name, 'Successfully extracted from API/JSON intercept (' + r.got.how + ').');
                            Rec.set(rec, 'name', p.name, 'api'); Rec.set(rec, 'price', p.price, 'api'); Rec.set(rec, 'desc', p.desc, 'api');
                            Rec.set(rec, 'image', p.image, 'api'); Rec.set(rec, 'options', Opt.finalize(p.options, rec), 'api');
                        } else QA.payloadMisses.push(name);
                        if (r.modal) Foody.fromModal(r.modal, rec, ctx, !!r.got);
                        if (!Rec.valid(rec, 'image')) { var ci = Dom.q(card, 'img'); if (ci && !/badge/.test(ci.src)) Rec.set(rec, 'image', ci.src, 'dom'); }
                        rec = await Calib.review(rec, card, r.modal, ctx, Adapter.siblings(card, CARD));
                        await Modal.close({ modalSel: MODAL, closeSel: CLOSE, graceMs: 120 });
                        Adapter.emit(ctx, key, rec, card, cat, true);
                        return 'new';
                    },
                    step: 0.4, settleMs: 600, bottomIdle: 10, idleMax: 10
                });

                Iris.log("Executing Targeted Retry Sweep for missing prices...", 'phase');
                var retry = Array.from(Store.recs.values()).filter(function(rr) { var n = Store.nodes.get(rr._key); return !Rec.valid(rr, 'price') && n && n.isConnected; });
                for (var i = 0; i < retry.length && !Iris.stop; i++) {
                    var rr = retry[i];
                    Iris.log("Retrying: " + rr.name.substring(0, 20), 'info');
                    await wait(800);
                    var res = await openFor(Store.nodes.get(rr._key), rr.name);
                    if (res.got) Rec.set(rr, 'price', res.got.entry.data.price, 'api');
                    else if (res.modal) Foody.fromModal(res.modal, rr, ctx, Rec.valid(rr, 'options'));
                    await Modal.close({ modalSel: MODAL, closeSel: CLOSE, graceMs: 120 });
                }

                try {
                    Iris.log("Scanning catalog for Out-of-Stock / Unavailable items...", 'phase');
                    var shopId = null;
                    performance.getEntriesByType("resource").some(function(r) {
                        var m = r.name.match(/shop_id=(\d+)/i) || r.name.match(/shop:(\d+):/i) || r.name.match(/\/shops\/(\d+)/i) || r.name.match(/vendor_id=(\d+)/i);
                        if (m) shopId = m[1];
                        return !!shopId;
                    });
                    if (!shopId) {
                        var nd = document.getElementById('__NEXT_DATA__') || document.getElementById('__NUXT__');
                        var tm = nd ? (nd.textContent.match(/"shop_id"\s*:\s*"?(\d+)"?/i) || nd.textContent.match(/"shopId"\s*:\s*"?(\d+)"?/i) || nd.textContent.match(/"vendor_id"\s*:\s*"?(\d+)"?/i)) : null;
                        if (tm) shopId = tm[1];
                    }
                    if (!shopId) Dom.qa(document, 'script').some(function(sc) { var m = (sc.textContent || '').match(/shop_id["']?\s*:\s*["']?(\d+)/i) || (sc.textContent || '').match(/\/shops\/catalog\?shop_id=(\d+)/i); if (m) shopId = m[1]; return !!shopId; });
                    if (!shopId) { var um = location.pathname.match(/-(\d+)$/) || location.href.match(/shop\/(\d+)/i); if (um) shopId = um[1]; }
                    if (shopId) {
                        var url = 'https://apinew.foody.com.cy/v3/shops/catalog?shop_id=' + shopId + '&version=3&latitude=' + Foody.OOS.latitude + '&longitude=' + Foody.OOS.longitude + '&category_slug=';
                        var rsp = await fetch(url, { headers: { "Accept": "application/json, text/plain, */*", "X-core-platform": "web", "X-core-version": Foody.OOS.coreVersion }, method: "GET" });
                        if (rsp.ok) {
                            var body = await rsp.json().catch(function() { return null; });
                            var categories = body && body.data && body.data.menu ? body.data.menu.categories || [] : [];
                            var added = 0;
                            categories.forEach(function(c) {
                                (c.items || []).forEach(function(it) {
                                    if (it.is_available !== false && it.shortage !== true) return;
                                    var k = 'oos:' + Txt.key(it.name) + '|' + Txt.key(c.name);
                                    if (Store.has(k) || Store.hasName(it.name)) return;
                                    var img = it.images ? (it.images.original || it.images.menu || it.images.featured || '') : '';
                                    var rec = Rec.make({ name: it.name, price: it.price || it.full_price || '', image: img ? img.split('?')[0] : '', desc: it.description || '', status: it.shortage ? "OUT_OF_STOCK" : "UNAVAILABLE" }, 'api');
                                    Store.add(k, rec, { category: c.name || 'General', multi: true });
                                    // Anchor right after the last scraped item of the same category
                                    var anchor = 0;
                                    Store.recs.forEach(function(x) { if (x !== rec && (x._cats || []).indexOf(c.name) > -1 && x._order > anchor) anchor = x._order; });
                                    if (anchor) rec._order = anchor + 0.001 * (++added);
                                    else added++;
                                });
                            });
                            if (added) Iris.log('Captured ' + added + ' OOS / Unavailable items in their categories!', 'info');
                        }
                    }
                } catch (e) { console.warn("⚠️ Integrated OOS Scan skipped:", e); }
            }
        };

        // =============================================================================
        // 25. ADAPTER - BOLT FOOD PARTNER EDITOR (silent tool panel, own CSV export)
        // =============================================================================
        var Bolt = {
            match: function(h) { return h.indexOf('bolt') > -1 || location.href.indexOf('foodpartner') > -1; },
            structure: function() { return 'Editor'; },
            run: async function() {
                if (Iris.overlay) { Iris.overlay.style.display = 'none'; try { Iris.restoreInput(); } catch (e) {} }
                var DB = window.BOLT_GLOBAL_DB || (window.BOLT_GLOBAL_DB = new Map());
                var old = document.getElementById('bolt-control-panel-v40');
                if (old) old.remove();
                var panel = document.createElement('div');
                panel.id = 'bolt-control-panel-v40';
                panel.style.cssText = "position:fixed; bottom:20px; right:20px; z-index:2147483647; background:#0d0d0d; border:2px solid #00FF00; border-radius:8px; padding:15px; font-family:'Segoe UI', sans-serif; color:white; min-width:360px; box-shadow:0 0 60px rgba(0,255,0,0.15);";
                panel.innerHTML = '<div style="border-bottom:1px solid #333;padding-bottom:10px;margin-bottom:15px;"><h3 style="margin:0;color:#0f0;font-size:16px;">⚡ BOLT PROCESSOR V42</h3><div style="font-size:10px;color:#888;">Auto-Expand Bot + Tags/Timetable</div></div>' +
                    '<div style="margin-bottom:15px;font-size:13px;background:#1a1a1a;padding:10px;border-radius:6px;border:1px solid #333;">' +
                    '<div style="display:flex;justify-content:space-between;"><span>1. Click <b>Items</b></span><span id="tick-1">⬜</span></div>' +
                    '<div style="display:flex;justify-content:space-between;"><span>2. Click <b>Modifiers</b> (Scroll to bottom)</span><span id="tick-2">⬜</span></div>' +
                    '<div style="display:flex;justify-content:space-between;"><span>3. <b>Run Auto-Bot</b></span><span id="tick-3">⬜</span></div></div>' +
                    '<button id="bolt-auto-btn" style="width:100%;padding:12px;background:#007bff;color:#fff;font-weight:bold;border:none;border-radius:4px;cursor:pointer;margin-bottom:5px;">🟢 START AUTO-EXPAND</button>' +
                    '<div id="bot-status" style="text-align:center;font-size:11px;color:#aaa;margin-bottom:15px;height:15px;">Ready</div>' +
                    '<div style="display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-bottom:15px;"><div style="background:#222;padding:8px;text-align:center;border-radius:4px;"><div style="font-size:10px;color:#aaa;">TOTAL OBJECTS</div><div id="s-count" style="font-size:16px;font-weight:bold;">0</div></div>' +
                    '<div style="background:#222;padding:8px;text-align:center;border-radius:4px;"><div style="font-size:10px;color:#aaa;">PRICED OPTIONS</div><div id="s-prices" style="color:#0ff;font-size:16px;font-weight:bold;">0</div></div></div>' +
                    '<div style="display:flex;gap:10px;"><button id="bolt-audit-btn" style="flex:1;padding:10px;background:#444;color:#fff;border:none;border-radius:4px;cursor:pointer;font-size:11px;">🔍 AUDIT</button><button id="bolt-export-btn" style="flex:2;padding:10px;background:#0a0;color:#fff;font-weight:bold;border:none;border-radius:4px;cursor:pointer;">⬇️ CSV</button></div>';
                document.body.appendChild(panel);

                var rid = function(r) { return (r && typeof r === 'object' && r.id) ? r.id : (typeof r === 'string' ? r : null); };
                var money = function(p) { if (!p) return null; if (p.price_str) return p.price_str; if (p.value !== undefined) return (p.value / 100).toFixed(2); return null; };
                var index = function(o) {
                    if (!o || typeof o !== 'object') return;
                    if (Array.isArray(o)) { o.forEach(index); return; }
                    if (o.id) {
                        var ex = DB.get(o.id);
                        if (ex) {
                            if (o.price && (o.price.price_str || o.price.value > 0)) ex.price = o.price;
                            if (o.name) ex.name = o.name;
                            if (o.children && o.children.length) ex.children = o.children;
                            if (o.type && !ex.type) ex.type = o.type;
                            if (o.tags) ex.tags = o.tags;
                            if (o.timetable) ex.timetable = o.timetable;
                        } else DB.set(o.id, o);
                    }
                    Object.keys(o).forEach(function(k) { if (k !== 'parents' && k !== 'index_by_parent_id') index(o[k]); });
                };
                var stats = function() {
                    var items = 0, groups = 0, priced = 0;
                    DB.forEach(function(v) {
                        if (v.type === 'item' || v.type === 'dish') items++;
                        if (v.type && String(v.type).indexOf('group') > -1) groups++;
                        if ((v.type === 'option' || v.type === 'modifier') && money(v.price) && money(v.price) !== "0.00") priced++;
                    });
                    document.getElementById('s-count').innerText = DB.size;
                    document.getElementById('s-prices').innerText = priced;
                    if (items) document.getElementById('tick-1').innerText = "✅";
                    if (groups) document.getElementById('tick-2').innerText = "✅";
                    if (priced) document.getElementById('tick-3').innerText = "✅";
                };
                Net.route('bolt', function(u) { return /bolt|foodpartner/.test(u); }, function(j) { index(j); stats(); });
                // Suffix lookup index built once (the old code scanned the whole DB for every unresolved id)
                var bySuffix = function(id, kind) {
                    var sfx = String(id).split('-').pop(), hit = null;
                    DB.forEach(function(v, k) { if (!hit && String(k).slice(-sfx.length) === sfx && (kind === 'group' ? v.type && String(v.type).indexOf('group') > -1 : (v.type === 'option' || v.type === 'modifier'))) hit = v; });
                    return hit;
                };
                var resolve = function(ref, kind) { var id = rid(ref), v = DB.get(id); return v || (typeof id === 'string' ? bySuffix(id, kind) : null); };
                var walkTree = function(cb) {
                    DB.forEach(function(item) {
                        if ((item.type === 'dish' || item.type === 'item') && item.children) item.children.forEach(function(gr) {
                            var g = resolve(gr, 'group');
                            if (g && g.children) g.children.forEach(function(or) { var o = resolve(or, 'option'); if (o) cb(o, g, item); });
                        });
                    });
                };
                document.getElementById('bolt-auto-btn').onclick = async function() {
                    var btn = this, st = document.getElementById('bot-status');
                    var buttons = Dom.qa(document, 'button[data-testid$="__expand_icon"]');
                    if (!buttons.length) { st.innerText = "No buttons found. Please scroll to load list."; return; }
                    btn.disabled = true; btn.innerText = "Running...";
                    for (var i = 0; i < buttons.length; i++) {
                        try { buttons[i].scrollIntoView({ behavior: 'auto', block: 'center' }); buttons[i].click(); st.innerText = 'Expanding ' + (i + 1) + '/' + buttons.length + '...'; await wait(800); } catch (e) {}
                    }
                    st.innerText = "Done! Prices Captured."; btn.innerText = "✅ COMPLETE"; stats();
                };
                document.getElementById('bolt-audit-btn').onclick = function() {
                    var rows = [], count = 0, seen = new Set();
                    walkTree(function(o, g) {
                        if (seen.has(o.id)) return;
                        seen.add(o.id);
                        var nm = o.name && o.name['en-US'] ? o.name['en-US'] : (o.name ? Object.values(o.name)[0] : 'Unknown'), pr = money(o.price), ok = pr && pr !== '0.00';
                        if (ok) count++;
                        rows.push('<div style="color:' + (ok ? '#0f0' : '#f44') + ';border-bottom:1px solid #333;padding:4px;">' + (ok ? '✅' : '❌') + ' ' + String(nm).padEnd(25) + ': ' + (pr || '0.00') + ' <span style="color:#555;font-size:10px">(' + (g.name ? Object.values(g.name)[0] : 'Grp') + ')</span></div>');
                    });
                    var m = document.createElement('div');
                    m.style.cssText = "position:fixed;top:50%;left:50%;transform:translate(-50%,-50%);width:600px;height:600px;background:#1a1a1a;border:2px solid #007bff;z-index:2147483647;display:flex;flex-direction:column;";
                    m.innerHTML = '<div style="padding:15px;background:#007bff;color:#fff;font-weight:bold;display:flex;justify-content:space-between;"><span>🔎 PRICE AUDIT</span><span style="cursor:pointer" id="bolt-audit-x">✖</span></div><div style="flex:1;overflow-y:auto;padding:15px;font-family:monospace;color:#ccc;white-space:pre;">' + (rows.join('') || 'No options found linked to items yet.') + '</div><div style="padding:10px;background:#222;color:#fff;text-align:center;font-size:12px;">Found ' + count + ' priced options.</div>';
                    document.body.appendChild(m);
                    m.querySelector('#bolt-audit-x').onclick = function() { m.remove(); };
                };
                document.getElementById('bolt-export-btn').onclick = function() {
                    var q = function(v) { return '"' + String(v == null ? '' : v).replace(/"/g, '""') + '"'; };
                    var lang = function(o, l) { return (o && o[l]) ? String(o[l]).replace(/(\r\n|\n|\r)/gm, " ") : ""; };
                    var sku = function(o) { return o && o.sku ? o.sku : "null"; };
                    var str = function(v) { return !v || (Array.isArray(v) && !v.length) ? '' : JSON.stringify(v).replace(/"/g, "'"); };
                    var http = function(o) { if (!o) return null; if (typeof o === 'string' && o.indexOf('http') === 0) return o; if (typeof o === 'object') { for (var k in o) { var f = http(o[k]); if (f) return f; } } return null; };
                    var items = [], langs = new Set();
                    DB.forEach(function(v) { if (v.type === 'dish' || v.type === 'item') items.push(v); });
                    items.forEach(function(it) { if (it.name) Object.keys(it.name).forEach(function(k) { if (k.length <= 6 && k.indexOf('_') === -1) langs.add(k); }); });
                    var ls = Array.from(langs).sort();
                    if (!ls.length) ls = ['en-US'];
                    var header = ["SKU", "Image", "Price", "Tags", "Timetable"];
                    ls.forEach(function(l) { header.push("Name [" + l + "]", "Desc [" + l + "]", "Category [" + l + "]", "Modifiers [" + l + "]"); });
                    var rows = [header.map(q).join(',')];
                    items.forEach(function(it) {
                        var img = http(it.images);
                        if (!img && it.images && it.images[0]) { var f = DB.get(rid(it.images[0])); if (f) img = http(f); }
                        var row = [sku(it), img || '', money(it.price) || '', str(it.tags), str(it.timetable)];
                        ls.forEach(function(l) { row.push(lang(it.name, l)); });
                        ls.forEach(function(l) { row.push(lang(it.description, l)); });
                        var par = it.parents && it.parents[0] ? it.parents[0] : null;
                        if (par && !par.name) par = DB.get(par.id);
                        ls.forEach(function(l, li) {
                            var cn = par && par.name ? lang(par.name, l) : '';
                            if (!cn && it.index_by_parent_id && li === 0) { var k = Object.keys(it.index_by_parent_id).filter(function(x) { return x.indexOf('category') > -1; })[0]; if (k) cn = k; }
                            row.push(cn);
                        });
                        ls.forEach(function(l) {
                            var lines = [];
                            (it.children || []).forEach(function(gr) {
                                var g = resolve(gr, 'group');
                                if (!g) return;
                                var gn = lang(g.name, l) || Object.values(g.name || {})[0] || "Extras", ol = [];
                                (g.children || []).forEach(function(or) {
                                    var o = resolve(or, 'option');
                                    var on = o ? lang(o.name, l) : '';
                                    if (!on) return;
                                    var p = money(o.price);
                                    ol.push('   - ' + on + ' [SKU: ' + sku(o) + ']' + (p && p.indexOf('0.00') !== 0 ? ' [+' + p + ']' : ''));
                                });
                                if (ol.length) { lines.push('[' + gn + ']'); lines = lines.concat(ol); }
                            });
                            row.push(lines.join("\n"));
                        });
                        rows.push(row.map(q).join(','));
                    });
                    // Blob + BOM (the old data: URI + encodeURI broke on '#' and lost UTF-8 in Excel)
                    var blob = new Blob(['\uFEFF' + rows.join('\n')], { type: 'text/csv;charset=utf-8' });
                    var a = document.createElement('a');
                    a.href = URL.createObjectURL(blob);
                    a.download = 'bolt_auto_v42.csv';
                    document.body.appendChild(a); a.click(); a.remove();
                    this.innerText = "Done!";
                    var b = this; setTimeout(function() { b.innerText = "⬇️ CSV"; }, 2000);
                };
            }
        };

        // =============================================================================
        // 25b. GEMMA 4 UNKNOWN-DOMAIN RECON ENGINE (Zero-Eval, Propose -> Test -> Refine)
        // Strictly gated to Unknown/Generic domains + Gemma 4 with JSON Schema.
        // Non-AI and legacy Nano users still benefit automatically from Nano_Brain cache.
        // =============================================================================
        var Recon = {
            netBlobs: [],
            modalRecipe: undefined,
            domRecipe: null,
            anchorCardHint: null,

            isReady: function() {
                return AI.mode !== 'off' && AI.tier === 'gemma4' && AI.hasSchema;
            },

            hostDomain: function(urlOverride) {
                if (urlOverride) {
                    try { return new URL(urlOverride).hostname.replace(/^www\./i, '').toLowerCase() || 'Unknown'; } catch (e) {}
                }
                return String(location.hostname || 'Unknown').replace(/^www\./i, '').toLowerCase() || 'Unknown';
            },

            // Passive XHR/fetch JSON sniffer installed BEFORE preScroll() on unknown domains only
            installNetTap: function() {
                Recon.netBlobs = [];
                var ignoreRe = /google-analytics|googletagmanager|gtag|doubleclick|facebook|connect\.facebook|hotjar|clarity|sentry|datadog|intercom|segment\.io|amplitude|mixpanel|recaptcha|stripe\.com|paypal|fonts\.|cookie|consent/i;
                Net.route('generic_json', function(url) {
                    return !!url && !ignoreRe.test(url);
                }, function(json, url) {
                    try {
                        if (!json || typeof json !== 'object') return;
                        var str = JSON.stringify(json);
                        if (!str || str.length < 1500 || str.length > 1600000) return;
                        var id = 'xhr_' + (Recon.netBlobs.length + 1);
                        // Dedupe by URL pathname
                        var shortUrl = String(url).split('?')[0].slice(-60);
                        if (Recon.netBlobs.some(function(b) { return b.url === shortUrl && Math.abs(b.size - str.length) < 80; })) return;
                        Recon.netBlobs.push({ id: id, url: shortUrl, size: str.length, data: json });
                        if (Recon.netBlobs.length > 10) {
                            Recon.netBlobs.sort(function(a, b) { return b.size - a.size; });
                            Recon.netBlobs = Recon.netBlobs.slice(0, 8);
                        }
                    } catch (e) {}
                });
            },

            // Safe dot / bracket path walker (ZERO eval)
            getPath: function(obj, pathStr) {
                if (!obj || !pathStr) return obj;
                var parts = String(pathStr).replace(/\[(\d+)\]/g, '.$1').split('.').filter(Boolean);
                var cur = obj;
                for (var i = 0; i < parts.length; i++) {
                    if (cur == null || typeof cur !== 'object') return undefined;
                    cur = cur[parts[i]];
                }
                return cur;
            },

            // Collapse huge JSON blobs into compact ~500-char schema skeletons for Gemma 4
            skeleton: function(val, depth) {
                depth = depth || 0;
                if (val === null || val === undefined) return null;
                if (typeof val === 'string') return val.length > 55 ? val.slice(0, 52) + '...' : val;
                if (typeof val === 'number' || typeof val === 'boolean') return val;
                if (depth >= 5) return Array.isArray(val) ? '[Array(' + val.length + ')]' : '{Object}';
                if (Array.isArray(val)) {
                    if (!val.length) return [];
                    return [Recon.skeleton(val[0], depth + 1), '...(' + val.length + ' items)'];
                }
                var out = {}, keys = Object.keys(val).slice(0, 12);
                for (var i = 0; i < keys.length; i++) {
                    out[keys[i]] = Recon.skeleton(val[keys[i]], depth + 1);
                }
                if (Object.keys(val).length > 12) out.__moreKeys = Object.keys(val).length - 12;
                return out;
            },

            // Harvest embedded script JSON, Inertia/data-page attributes, hydration window globals, and passive XHR blobs
            collectJsonSources: function(rootDoc) {
                var doc = rootDoc || document;
                var isLive = (doc === document);
                var sources = [];
                var seenSize = new Set();
                var pushSrc = function(id, label, obj) {
                    try {
                        if (!obj || typeof obj !== 'object') return;
                        var raw = JSON.stringify(obj);
                        if (!raw || raw.length < 1200 || raw.length > 2000000) return;
                        if (!/price|cost|amount|euro|lei|ron|usd|eur|menu|product|item|dish|category|title|name/i.test(raw)) return;
                        var sig = label + '|' + raw.length;
                        if (seenSize.has(sig)) return;
                        seenSize.add(sig);
                        sources.push({ id: id, label: label, size: raw.length, data: obj });
                    } catch (e) {}
                };

                // 1. Captured XHR/fetch responses (live page only)
                if (isLive) Recon.netBlobs.forEach(function(b) { pushSrc(b.id, 'XHR:' + b.url, b.data); });

                // 2. Hydration <script> JSON tags
                Dom.qa(doc, 'script#__NEXT_DATA__, script#__NUXT_DATA__, script[type="application/json"]').forEach(function(sc, i) {
                    try {
                        var t = sc.textContent || '';
                        if (t.length < 1200 || t.length > 2000000) return;
                        var parsed = JSON.parse(t);
                        pushSrc('script_' + (sc.id || i), 'SCRIPT:' + (sc.id || 'json_' + i), parsed);
                    } catch (e) {}
                });

                // 2b. Inertia.js / SSR data-page / data-props JSON attributes (Laravel, Rails, Astro, React SSR)
                Dom.qa(doc, '[data-page], [data-props], [data-initial-state]').slice(0, 8).forEach(function(el, i) {
                    ['data-page', 'data-props', 'data-initial-state'].forEach(function(attr) {
                        var rawAttr = el.getAttribute(attr);
                        if (!rawAttr || rawAttr.length < 1200 || rawAttr.length > 2000000) return;
                        try { pushSrc('attr_' + attr + '_' + i, 'ATTR:' + attr, JSON.parse(rawAttr)); } catch (e) {}
                    });
                });

                // 2c. Inline JS hydration assignments inside <script> (useful for Prefetched parsed docs where window globals don't execute)
                if (!isLive) {
                    Dom.qa(doc, 'script:not([src]):not([type="application/ld+json"])').slice(0, 25).forEach(function(sc, i) {
                        var txt = sc.textContent || '';
                        if (txt.length < 1200 || txt.length > 1500000) return;
                        var m = txt.match(/(?:window\.__INITIAL_STATE__|window\.__PRELOADED_STATE__|window\.__STATE__|window\.menuData|window\.initialMenu|window\.catalogData|window\.storeData|__INITIAL_DATA__)\s*=\s*([\[{][\s\S]*)/);
                        if (m && m[1]) {
                            var obj = Txt.json(m[1]);
                            if (obj) pushSrc('inline_' + i, 'INLINE_JS_' + i, obj);
                        }
                    });
                }

                // 3. Common window hydration globals (live page only)
                if (isLive) {
                    ['__NEXT_DATA__', '__NUXT__', '__INITIAL_STATE__', '__PRELOADED_STATE__', '__APOLLO_STATE__', 'ShopifyAnalytics', 'menuData', 'initialMenu', 'catalogData', 'storeData'].forEach(function(k) {
                        try {
                            if (window[k] && typeof window[k] === 'object') pushSrc('win_' + k, 'WINDOW:' + k, window[k]);
                        } catch (e) {}
                    });
                }

                sources.sort(function(a, b) { return b.size - a.size; });
                return sources.slice(0, 6);
            },

            // CAPABILITY #2: Universal JSON / Hydration / XHR Schema Mapper (supports live doc, parsed Prefetched doc, or explicit extraSources)
            tryJsonExtract: async function(ctx, rootDoc, extraSources) {
                if (!Recon.isReady()) return 0;
                var sources = Recon.collectJsonSources(rootDoc);
                if (Array.isArray(extraSources) && extraSources.length) {
                    sources = extraSources.concat(sources).slice(0, 6);
                }
                if (!sources.length) return 0;

                var summary = sources.slice(0, 4).map(function(s) {
                    return '=== sourceId="' + s.id + '" (' + s.label + ', ' + Math.round(s.size / 1024) + 'KB) ===\n' +
                        JSON.stringify(Recon.skeleton(s.data, 0)).slice(0, 1100);
                }).join('\n\n');

                Iris.log('🧭 [Recon · JSON]: Inspecting ' + Math.min(4, sources.length) + ' hidden JSON/XHR source(s)...', 'phase');
                var map = await AI.ask('recon_json_map', Prompts.reconJsonMap(summary), { json: true, schema: Prompts.SCHEMAS.reconJsonMap });
                if (!map || !map.found || !map.sourceId || !map.itemsPath || !map.nameKey) return 0;

                var src = sources.find(function(s) { return s.id === map.sourceId; });
                if (!src) return 0;

                var div = (typeof map.priceDivisor === 'number' && map.priceDivisor > 0) ? map.priceDivisor : 1;
                var extracted = [];

                var extractItem = function(it, catName) {
                    if (!it || typeof it !== 'object') return;
                    var rawName = Recon.getPath(it, map.nameKey);
                    var nm = Txt.clean(typeof rawName === 'object' && rawName ? (rawName.en || rawName.default || Object.values(rawName)[0] || '') : String(rawName || ''));
                    if (!Verify.name(nm)) return;

                    var rawPrice = map.priceKey ? Recon.getPath(it, map.priceKey) : '';
                    var pVal = '';
                    if (typeof rawPrice === 'number' && !isNaN(rawPrice)) {
                        pVal = Price.format(rawPrice / div);
                    } else if (typeof rawPrice === 'string') {
                        var parsedP = Price.parse(rawPrice);
                        if (parsedP) pVal = Price.format(div > 1 && parsedP.amount >= div ? parsedP.amount / div : parsedP.amount);
                    }

                    var rawDesc = map.descKey ? Recon.getPath(it, map.descKey) : '';
                    var desc = Txt.clean(typeof rawDesc === 'string' ? rawDesc : '');
                    var rawImg = map.imageKey ? Recon.getPath(it, map.imageKey) : '';
                    var img = Adapter.cleanImage(typeof rawImg === 'string' ? rawImg : '');

                    var opts = [];
                    if (map.optionGroupsKey && map.optionChoicesKey && map.optionNameKey) {
                        var ogs = Recon.getPath(it, map.optionGroupsKey);
                        if (Array.isArray(ogs)) {
                            ogs.forEach(function(g) {
                                var gName = Txt.clean(String((map.optionGroupNameKey ? Recon.getPath(g, map.optionGroupNameKey) : '') || g.name || g.title || 'Options'));
                                var choices = Recon.getPath(g, map.optionChoicesKey);
                                if (!Array.isArray(choices)) return;
                                choices.forEach(function(ch) {
                                    var cName = Txt.clean(String(Recon.getPath(ch, map.optionNameKey) || ''));
                                    if (!cName) return;
                                    var cRawP = map.optionPriceKey ? Recon.getPath(ch, map.optionPriceKey) : 0;
                                    var cP = '0';
                                    if (typeof cRawP === 'number' && !isNaN(cRawP)) cP = Price.format(cRawP / div);
                                    else if (typeof cRawP === 'string') { var cp = Price.parse(cRawP); if (cp) cP = Price.format(cp.amount); }
                                    opts.push(Opt.pack(gName, cName, cP, { type: 'multiselect', min: 0, max: 0, eachMax: 1 }));
                                });
                            });
                        }
                    }

                    var cat = catName || (map.categoryNameKey ? Txt.clean(String(Recon.getPath(it, map.categoryNameKey) || '')) : '') || 'General';
                    extracted.push({ name: nm, price: pVal, desc: desc, image: img, cat: cat, options: opts });
                };

                try {
                    if (map.categoriesPath) {
                        var cats = Recon.getPath(src.data, map.categoriesPath);
                        if (Array.isArray(cats)) {
                            cats.forEach(function(c) {
                                var cName = map.categoryNameKey ? Txt.clean(String(Recon.getPath(c, map.categoryNameKey) || '')) : '';
                                var items = Recon.getPath(c, map.itemsPath);
                                if (Array.isArray(items)) items.forEach(function(it) { extractItem(it, cName); });
                            });
                        }
                    } else {
                        var flatItems = Recon.getPath(src.data, map.itemsPath);
                        if (Array.isArray(flatItems)) flatItems.forEach(function(it) { extractItem(it, ''); });
                    }
                } catch (e) { return 0; }

                // Strict live validation: require >= 3 valid items AND >= 50% with valid prices
                var pricedCount = extracted.filter(function(x) { return Price.parse(x.price) && Price.parse(x.price).amount > 0; }).length;
                if (extracted.length < 3 || pricedCount / extracted.length < 0.5) {
                    Con.say('warn', '🧭 REJECTED · AI mapped only ' + extracted.length + ' item(s) (' + pricedCount + ' priced) from ' + src.label + ', not enough to trust → trying the visible page instead');
                    return 0;
                }

                extracted.forEach(function(x, idx) {
                    var rec = Rec.make({ name: x.name, price: x.price, desc: x.desc, image: x.image, options: x.options }, 'api');
                    Adapter.emit(ctx, 'rj:' + Txt.key(x.name) + '|' + (x.price || '') + '|' + idx, rec, null, x.cat, false);
                });
                Story.add('Website_API_JSON', 'All', '-', AI.modelName + ' JSON Mapper extracted ' + extracted.length + ' item(s) directly from ' + src.label + '.');
                Con.say('ok', '🚀 ACCEPTED · ' + AI.modelName + ' read ' + extracted.length + ' item(s) (' + pricedCount + ' priced) straight from ' + src.label + ' in 1 call');
                return extracted.length;
            },

            // Load previously learned Nano_Brain recipe for this unknown hostname (works for non-AI users too!)
            loadCachedRecipe: function(hostDomain, rootDoc) {
                if (!Cfg.has(hostDomain, 'General', 'Card')) return null;
                var rec = {
                    layout: 'cards',
                    cardSel: Cfg.sel(hostDomain, 'General', 'Card', ''),
                    nameSel: Cfg.sel(hostDomain, 'General', 'Name', ''),
                    priceSel: Cfg.sel(hostDomain, 'General', 'Price', ''),
                    descSel: Cfg.sel(hostDomain, 'General', 'Description', ''),
                    imageSel: Cfg.sel(hostDomain, 'General', 'Image', ''),
                    categoryHeadingSel: Cfg.sel(hostDomain, 'General', 'CategoryTitle', ''),
                    clickTargetSel: Cfg.sel(hostDomain, 'General', 'Clickable', ''),
                    modalSel: Cfg.sel(hostDomain, 'General', 'Modal', ''),
                    closeBtnSel: Cfg.sel(hostDomain, 'General', 'CloseButton', ''),
                    priceColumns: []
                };
                var score = Recon.scoreRecipe(rec, rootDoc || document);
                if (score.cardCount >= 3 && score.nameRate >= 0.65) {
                    Con.say('ok', '🧠 REUSED · Saved layout for "' + hostDomain + '" still works (' + score.cardCount + ' cards found) → no AI needed this time');
                    Story.add('Nano_Brain_Cache', 'Card', '-', 'Reused cached domain recipe for ' + hostDomain + ' (' + score.cardCount + ' cards).');
                    return rec;
                }
                return null;
            },

            isChromeNode: function(el) {
                if (!el || el.nodeType !== 1) return true;
                if (el.closest && el.closest('[role="dialog"], .modal-overlay, aside, nav, header, footer, #iris-widget, [class*="cart"], [class*="basket"], [class*="cookie"]')) return true;
                return false;
            },

            // Structural frequency clustering of price-bearing elements + table matrix detection
            clusterDom: function(rootDoc) {
                rootDoc = rootDoc || document;
                var priceRe = /\b\d+(?:[.,]\d{2})?\s*(?:€|\$|£|lei|ron|zł|zl|лв|kč|kc|грн|uah|bgn|eur|usd|azn|₼|ft|huf|kr)\b|(?:€|\$|£)\s*\d+(?:[.,]\d{2})?/i;
                var cands = Dom.qa(rootDoc, 'div, li, article, tr, a, section').filter(function(el) {
                    if (Recon.isChromeNode(el)) return false;
                    if (rootDoc === document && el.offsetParent === null) return false;
                    if (el.children.length > 18) return false;
                    var raw = Dom.raw(el);
                    if (raw.length < 6 || raw.length > 900) return false;
                    return priceRe.test(raw) || (Price.CURRENCY_RE.test(raw) && !!Price.parse(raw));
                });
                // Keep innermost candidates so outer list/grid wrappers don't pollute clusters
                cands = cands.filter(function(c) { return !cands.some(function(o) { return o !== c && c.contains(o); }); });

                var sigOf = function(el) {
                    var cls = Array.from(el.classList || []).filter(function(c) { return !Sel.isHashed(c) && c.length < 36; }).slice(0, 2);
                    var p = el.parentElement;
                    var pCls = p ? Array.from(p.classList || []).filter(function(c) { return !Sel.isHashed(c) && c.length < 36; }).slice(0, 1) : [];
                    var pTok = p ? p.tagName.toLowerCase() + (pCls.length ? '.' + pCls[0] : '') : '';
                    return (pTok ? pTok + ' > ' : '') + el.tagName.toLowerCase() + (cls.length ? '.' + cls.join('.') : '');
                };

                var buckets = new Map();
                cands.forEach(function(el) {
                    var s = sigOf(el);
                    if (!buckets.has(s)) buckets.set(s, []);
                    buckets.get(s).push(el);
                });

                var ranked = Array.from(buckets.entries())
                    .filter(function(kv) { return kv[1].length >= 2; })
                    .sort(function(a, b) { return b[1].length - a[1].length; })
                    .slice(0, 4);

                var parts = [];
                // U6: If Structured.cardGate already anchored onto a real product card, give it to Gemma 4 first!
                if (Recon.anchorCardHint && rootDoc === document && Recon.anchorCardHint.isConnected) {
                    parts.push('--- ANCHORED PRODUCT CARD HINT (verified via JSON-LD product name) ---');
                    parts.push(Dom.prune(Recon.anchorCardHint, 750));
                }
                ranked.forEach(function(kv, idx) {
                    var sig = kv[0], els = kv[1];
                    parts.push('--- CLUSTER #' + (idx + 1) + ': count=' + els.length + ' | pattern="' + sig + '" ---');
                    parts.push(Dom.prune(els[0], 750));
                    if (els.length > 1) parts.push('Sample 2: ' + Dom.prune(els[Math.min(1, els.length - 1)], 450));
                });

                // Detect multi-price <table> headers for Capability #5 (Price Matrix)
                var tables = Dom.qa(rootDoc, 'table').filter(function(t) { return !Recon.isChromeNode(t) && Dom.qa(t, 'tr').length >= 3; }).slice(0, 2);
                tables.forEach(function(tb, ti) {
                    var ths = Dom.qa(tb, 'thead th, tr:first-child th, tr:first-child td').map(function(x) { return Dom.text(x); }).filter(Boolean);
                    if (ths.length >= 2) {
                        parts.push('--- TABLE #' + (ti + 1) + ' HEADERS: ' + JSON.stringify(ths) + ' ---');
                        var sampleRow = Dom.qa(tb, 'tbody tr, tr')[1];
                        if (sampleRow) parts.push(Dom.prune(sampleRow, 450));
                    }
                });

                // Include top heading samples so Gemma 4 can synthesize categoryHeadingSel accurately
                var headings = Dom.qa(rootDoc, 'h1, h2, h3, [class*="category"], [class*="section-title"]').filter(function(h) {
                    return !Recon.isChromeNode(h) && Dom.text(h).length >= 2 && Dom.text(h).length <= 60;
                }).slice(0, 6);
                if (headings.length) {
                    parts.push('--- PAGE HEADING SAMPLES ---\n' + headings.map(function(h) {
                        return '<' + h.tagName.toLowerCase() + (h.className ? ' class="' + String(h.className).slice(0, 60) + '"' : '') + '>' + Dom.text(h) + '</' + h.tagName.toLowerCase() + '>';
                    }).join('\n'));
                }

                return parts.join('\n').slice(0, 4400);
            },

            // Live DOM benchmark of any proposed recipe
            scoreRecipe: function(recipe, rootDoc) {
                rootDoc = rootDoc || document;
                if (!recipe || !recipe.cardSel) return { cardCount: 0, nameRate: 0, priceRate: 0, descRate: 0, cards: [], failingHtml: '' };
                var cards = Dom.qa(rootDoc, recipe.cardSel).filter(function(el) {
                    if (Recon.isChromeNode(el)) return false;
                    if (rootDoc === document && el.offsetParent === null) return false;
                    return Dom.raw(el).length >= 5;
                });
                cards = cards.filter(function(c) { return !cards.some(function(o) { return o !== c && c.contains(o); }); });
                if (!cards.length) return { cardCount: 0, nameRate: 0, priceRate: 0, descRate: 0, cards: [], failingHtml: '' };

                var sample = cards.slice(0, 20), nameOk = 0, priceOk = 0, descOk = 0, failing = [];
                sample.forEach(function(c) {
                    var nEl = recipe.nameSel ? Dom.q(c, recipe.nameSel) : null;
                    var nTxt = nEl ? Txt.clean(Dom.text(nEl)) : '';
                    var okN = Verify.name(nTxt);
                    if (okN) nameOk++;

                    var pEl = recipe.priceSel ? Dom.q(c, recipe.priceSel) : null;
                    var pTxt = pEl ? Dom.text(pEl) : '';
                    var okP = !!(pTxt && Price.parse(pTxt));
                    if (okP) priceOk++;

                    var dEl = recipe.descSel ? Dom.q(c, recipe.descSel) : null;
                    if (dEl && Dom.text(dEl).length > 3) descOk++;

                    if ((!okN || !okP) && failing.length < 2) failing.push(Dom.prune(c, 800));
                });

                return {
                    cardCount: cards.length,
                    nameRate: sample.length ? nameOk / sample.length : 0,
                    priceRate: sample.length ? priceOk / sample.length : 0,
                    descRate: sample.length ? descOk / sample.length : 0,
                    cards: cards,
                    failingHtml: failing.join('\n---\n')
                };
            },

            // CAPABILITY #1 + #5: Propose -> Test -> Refine DOM Recipe Synthesizer (+ Auto Nano_Brain Writeback)
            synthesizeDomRecipe: async function(ctx, rootDoc, hostOverride) {
                rootDoc = rootDoc || document;
                var hostDomain = hostOverride || Recon.hostDomain();
                var cached = Recon.loadCachedRecipe(hostDomain, rootDoc);
                if (cached) { Recon.domRecipe = cached; return cached; }
                if (!Recon.isReady()) return null;

                var digest = Recon.clusterDom(rootDoc);
                if (!digest || digest.length < 40) return null;

                Iris.log('🧠 [Recon · DOM]: Synthesizing live CSS recipe via ' + AI.modelName + '...', 'phase');
                var proposal = await AI.ask('recon_dom_recipe', Prompts.reconDomRecipe(digest), { json: true, schema: Prompts.SCHEMAS.reconDomRecipe });
                if (!proposal || !proposal.cardSel) return null;

                var score = Recon.scoreRecipe(proposal, rootDoc);
                Con.say('info', '🧪 TEST #1 · AI proposed "' + proposal.cardSel + '" → ' + score.cardCount + ' cards | names ' + Math.round(score.nameRate * 100) + '% | prices ' + Math.round(score.priceRate * 100) + '% | layout ' + proposal.layout);

                // 1-Shot Targeted Refinement if coverage is weak
                if (score.cardCount < 2 || score.nameRate < 0.75 || score.priceRate < 0.70) {
                    var sampleForRefine = score.failingHtml || digest.slice(0, 2400);
                    var report = { cardCount: score.cardCount, nameHitPct: Math.round(score.nameRate * 100), priceHitPct: Math.round(score.priceRate * 100) };
                    var refined = await AI.ask('recon_dom_refine', Prompts.reconDomRefine(proposal, report, sampleForRefine), { json: true, schema: Prompts.SCHEMAS.reconDomRecipe });
                    if (refined && refined.cardSel) {
                        var score2 = Recon.scoreRecipe(refined, rootDoc);
                        Con.say('info', '🧪 TEST #2 · AI refined to "' + refined.cardSel + '" → ' + score2.cardCount + ' cards | names ' + Math.round(score2.nameRate * 100) + '% | prices ' + Math.round(score2.priceRate * 100) + '%');
                        var composite1 = (score.cardCount >= 2 ? 1 : 0) + score.nameRate + score.priceRate;
                        var composite2 = (score2.cardCount >= 2 ? 1 : 0) + score2.nameRate + score2.priceRate;
                        if (composite2 > composite1) { proposal = refined; score = score2; }
                    }
                }

                if (score.cardCount < 2 || (score.nameRate < 0.5 && score.priceRate < 0.5)) {
                    Con.say('warn', '🧭 REJECTED · AI layout scored too low (' + score.cardCount + ' cards) → using the built-in fallback rules instead');
                    return null;
                }

                Recon.domRecipe = proposal;
                Story.add('Gemini_Nano_Healed', 'Card', '-', AI.modelName + ' synthesized verified DOM recipe (' + score.cardCount + ' cards, ' + Math.round(score.nameRate * 100) + '% name, ' + Math.round(score.priceRate * 100) + '% price).');

                // Auto-teach Nano_Brain when recipe generalizes cleanly (>= 80% name, >= 75% price)
                if (score.cardCount >= 3 && score.nameRate >= 0.80 && score.priceRate >= 0.75) {
                    var saveField = function(fieldName, selVal) {
                        if (!selVal || /^[a-z0-9]+$/i.test(selVal.trim())) return;
                        var fp = { primarySelector: selVal, source: 'gemma4_recon', cards: score.cardCount, nameRate: score.nameRate, priceRate: score.priceRate };
                        Cfg.learn(hostDomain, 'General', fieldName, selVal, fp);
                        Heal.post(hostDomain, 'General', fieldName, selVal, fp, false);
                    };
                    saveField('Card', proposal.cardSel);
                    saveField('Name', proposal.nameSel);
                    saveField('Price', proposal.priceSel);
                    if (score.descRate >= 0.35) saveField('Description', proposal.descSel);
                    if (proposal.imageSel) saveField('Image', proposal.imageSel);
                    if (proposal.categoryHeadingSel) saveField('CategoryTitle', proposal.categoryHeadingSel);
                    Con.say('ok', '💾 SAVED · Layout for "' + hostDomain + '" will be stored on import, so the next scrape is faster');
                }
                return proposal;
            },

            // CAPABILITY #5: Multi-Column Price Matrix (S/M/L, 28cm/32cm/40cm, Glass/Bottle)
            extractPriceMatrix: function(card, recipe) {
                var priceMatches = [];
                var globalRe = /(?:€|\$|£)\s*\d+(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?\s*(?:€|\$|£|lei|ron|zł|zl|лв|kč|kc|грн|uah|bgn|eur|usd|azn|₼|ft|huf|kr)/gi;
                var cells = card.tagName === 'TR' ? Dom.qa(card, 'td') : Dom.qa(card, '[class*="price"], td, span, div');
                var leafCells = cells.filter(function(el) { return el.children.length <= 1; });

                leafCells.forEach(function(el) {
                    var t = Dom.text(el);
                    if (!t || t.length > 40) return;
                    var p = Price.parse(t);
                    if (p && p.amount > 0 && (Price.CURRENCY_RE.test(t) || (recipe && recipe.layout === 'price_matrix'))) {
                        if (!priceMatches.some(function(pm) { return pm.el === el; })) {
                            priceMatches.push({ el: el, amount: p.amount, raw: t });
                        }
                    }
                });
                if (priceMatches.length < 2) {
                    var rawAll = Dom.raw(card);
                    var mAll = rawAll.match(globalRe) || [];
                    if (mAll.length >= 2) {
                        priceMatches = mAll.map(function(m) { var p = Price.parse(m); return p && p.amount > 0 ? { amount: p.amount, raw: m } : null; }).filter(Boolean);
                    }
                }
                if (priceMatches.length < 2) return null;

                // Determine column labels from recipe.priceColumns or nearest table <thead>
                var colLabels = (recipe && Array.isArray(recipe.priceColumns) && recipe.priceColumns.length >= priceMatches.length)
                    ? recipe.priceColumns.slice()
                    : [];
                if (!colLabels.length && card.closest && card.closest('table')) {
                    var ths = Dom.qa(card.closest('table'), 'thead th, tr:first-child th')
                        .map(function(th) { return Dom.text(th); })
                        .filter(function(t) { return t && !/^(dish|item|name|produs|nume|descriere|description)$/i.test(t); });
                    if (ths.length >= priceMatches.length) colLabels = ths.slice(-priceMatches.length);
                }
                if (!colLabels.length && recipe && recipe.layout !== 'price_matrix') {
                    // Only treat as matrix when column headers OR explicit size markers exist (avoids old-price + discount-price false positives!)
                    var hasSizeHint = priceMatches.some(function(pm) { return /\b(\d+\s*(?:cm|ml|cl|l|g|gr|kg|pcs|buc)|small|medium|large|xl|xxl|mica|medie|mare|glass|bottle)\b/i.test(pm.raw); });
                    if (!hasSizeHint) return null;
                }

                var amounts = priceMatches.map(function(pm) { return pm.amount; });
                var minPrice = Math.min.apply(null, amounts);
                var opts = priceMatches.map(function(pm, idx) {
                    var lbl = colLabels[idx] || '';
                    if (!lbl) {
                        var cleaned = Txt.clean(pm.raw.replace(globalRe, '')).replace(/[()·•:\-\/]+/g, ' ').trim();
                        lbl = cleaned.length >= 2 ? cleaned : ('Size ' + (idx + 1));
                    }
                    return Opt.pack('Size', lbl, Price.format(Math.max(0, pm.amount - minPrice)), {
                        type: 'multiselect', min: 1, max: 1, eachMax: 1
                    });
                });
                return { basePrice: Price.format(minPrice), options: opts };
            },

            // CAPABILITY #3: Smart Navigation & Multi-Tab / Load-More / Category-Subpage Discovery
            discoverNavigation: async function(ctx, rootDoc, currentUrl) {
                if (!Recon.isReady()) return { navType: 'single_page' };
                var doc = rootDoc || document;
                var isLive = (doc === document);
                var navNodes = Dom.qa(doc, '[role="tablist"], nav, [class*="menu-nav"], [class*="category-nav"], [class*="categories"], [class*="tabs"], [class*="pagination"], button[class*="more"], a[class*="more"]')
                    .filter(function(el) { return !el.closest('#iris-widget, footer, [role="dialog"]') && (!isLive || el.offsetParent !== null); })
                    .slice(0, 6);
                if (!navNodes.length) return { navType: 'single_page' };

                var navHtml = navNodes.map(function(n) { return Dom.prune(n, 600); }).join('\n---\n').slice(0, 2400);
                if (navHtml.length < 40) return { navType: 'single_page' };

                var nav = await AI.ask('recon_nav', Prompts.reconNav(navHtml, currentUrl || location.href), { json: true, schema: Prompts.SCHEMAS.reconNav });
                if (!nav || !nav.navType) return { navType: 'single_page' };
                Con.say('info', '🧭 NAVIGATION · categories switch via "' + nav.navType + '"' + (nav.tabSelector ? ' (tabs: ' + nav.tabSelector + ')' : '') + (nav.loadMoreSelector ? ' (loadMore: ' + nav.loadMoreSelector + ')' : '') + (nav.categoryUrls && nav.categoryUrls.length ? ' (' + nav.categoryUrls.length + ' category URLs)' : ''));
                return nav;
            },

            // CAPABILITY #4: "Probe 1 Modal" Option-Group Recipe Synthesizer
            applyModalRecipe: function(container, recipe, basePriceNum) {
                if (!container || !recipe || !recipe.optionGroupSel || !recipe.optionRowSel) return [];
                var out = [];
                var groups = Dom.qa(container, recipe.optionGroupSel);
                groups.forEach(function(g) {
                    if (Opt.isCrossSell(g)) return;
                    var tEl = recipe.groupTitleSel ? Dom.q(g, recipe.groupTitleSel) : null;
                    var gName = Txt.clean((tEl && Dom.text(tEl)) || g.getAttribute('aria-label') || 'Options');
                    if (!gName || /cantitate|quantity|recenzii|review/i.test(gName)) return;

                    var isSingle = g.getAttribute('role') === 'radiogroup' || !!Dom.q(g, 'input[type="radio"], [role="radio"]');
                    var isReq = /obligatoriu|required|mandatory|1 din|alege 1|choose 1/i.test(Dom.text(g));
                    var rows = Dom.qa(g, recipe.optionRowSel);
                    var parsed = [];
                    rows.forEach(function(r) {
                        var pEl = recipe.optionPriceSel ? Dom.q(r, recipe.optionPriceSel) : null;
                        var nEl = recipe.optionNameSel ? Dom.q(r, recipe.optionNameSel) : null;
                        var pRaw = pEl ? Dom.text(pEl) : Dom.text(r);
                        var pObj = Price.parse(pRaw);
                        var hasCur = Price.CURRENCY_RE.test(pRaw) || !!pEl;
                        var amt = (pObj && hasCur) ? pObj.amount : 0;

                        var rawN = nEl ? Dom.text(nEl) : Dom.text(r);
                        if (!nEl && pObj && hasCur) rawN = rawN.replace(pObj.raw, '').replace(Price.CURRENCY_RE, '');
                        var cName = Txt.clean(rawN);
                        if (cName.length > 1 && !/^\d+$/.test(cName)) parsed.push({ name: cName, amt: amt });
                    });

                    parsed.forEach(function(c) {
                        var finalAmt = (recipe.pricingMode === 'replacement' && basePriceNum > 0 && c.amt >= basePriceNum)
                            ? Math.max(0, c.amt - basePriceNum)
                            : c.amt;
                        out.push(Opt.pack(gName, c.name, Price.format(finalAmt), {
                            type: 'multiselect',
                            min: (isSingle || isReq) ? 1 : 0,
                            max: isSingle ? 1 : 0,
                            eachMax: 1
                        }));
                    });
                });
                return Opt.dedupe(out);
            },

            probeAndLearnModalOptions: async function(container, itemName, basePriceNum, ctx) {
                if (!container) return [];
                // Fast deterministic path once modal recipe was already synthesized
                if (Recon.modalRecipe && Recon.modalRecipe !== null) {
                    var fast = Recon.applyModalRecipe(container, Recon.modalRecipe, basePriceNum);
                    if (fast.length) return fast;
                }
                if (Recon.modalRecipe === undefined && Recon.isReady()) {
                    Recon.modalRecipe = null; // Probe at most once per unknown domain
                    var html = Dom.prune(container, 4000);
                    if (html.length >= 60) {
                        Con.say('info', '🧪 PROBE · Opening the popup of "' + String(itemName || '').slice(0, 35) + '" to learn how option groups (size, extras…) are built…');
                        var res = await AI.ask('recon_modal_options', Prompts.reconModalOptions(html, itemName, basePriceNum), { json: true, schema: Prompts.SCHEMAS.reconModalOptions, item: itemName, preferNativeJson: true });
                        if (res && res.hasOptions) {
                            // Live-verify synthesized CSS selectors on this open modal right now
                            var tested = Recon.applyModalRecipe(container, res, basePriceNum);
                            if (tested.length > 0) {
                                Recon.modalRecipe = res;
                                var hostDomain = Recon.hostDomain();
                                if (res.optionGroupSel) { Cfg.learn(hostDomain, 'General', 'OptionGroup', res.optionGroupSel, { primarySelector: res.optionGroupSel, source: 'gemma4_modal_recon' }); Heal.post(hostDomain, 'General', 'OptionGroup', res.optionGroupSel, { primarySelector: res.optionGroupSel, source: 'gemma4_modal_recon' }, false); }
                                if (res.groupTitleSel) { Cfg.learn(hostDomain, 'General', 'OptionGroupTitle', res.groupTitleSel, { primarySelector: res.groupTitleSel, source: 'gemma4_modal_recon' }); Heal.post(hostDomain, 'General', 'OptionGroupTitle', res.groupTitleSel, { primarySelector: res.groupTitleSel, source: 'gemma4_modal_recon' }, false); }
                                if (res.optionNameSel) { Cfg.learn(hostDomain, 'General', 'OptionName', res.optionNameSel, { primarySelector: res.optionNameSel, source: 'gemma4_modal_recon' }); Heal.post(hostDomain, 'General', 'OptionName', res.optionNameSel, { primarySelector: res.optionNameSel, source: 'gemma4_modal_recon' }, false); }
                                if (res.optionPriceSel) { Cfg.learn(hostDomain, 'General', 'OptionPrice', res.optionPriceSel, { primarySelector: res.optionPriceSel, source: 'gemma4_modal_recon' }); Heal.post(hostDomain, 'General', 'OptionPrice', res.optionPriceSel, { primarySelector: res.optionPriceSel, source: 'gemma4_modal_recon' }, false); }
                                Con.say('ok', '✅ ACCEPTED · Option layout verified (' + tested.length + ' options, pricing: ' + res.pricingMode + ') → reused for all remaining products without more AI calls');
                                Story.add('Gemini_Nano_Healed', 'Options', itemName, AI.modelName + ' synthesized reusable option-group CSS recipe (' + tested.length + ' options).');
                                return tested;
                            }
                            // Fallback: DOM-verify sampleOptions for this item if CSS selectors didn't match
                            if (Array.isArray(res.sampleOptions) && res.sampleOptions.length) {
                                var hay = Txt.key(Dom.raw(container));
                                var verified = [];
                                res.sampleOptions.forEach(function(o) {
                                    if (!o || !o.name || hay.indexOf(Txt.key(o.name).slice(0, 18)) === -1) return;
                                    var p = Price.parse(o.price);
                                    var amt = p ? p.amount : 0;
                                    var finalAmt = (res.pricingMode === 'replacement' && basePriceNum > 0 && amt >= basePriceNum) ? Math.max(0, amt - basePriceNum) : amt;
                                    verified.push(Opt.pack(o.group || 'Options', Txt.clean(o.name), Price.format(finalAmt), {
                                        type: 'multiselect',
                                        min: (o.required || o.single) ? 1 : 0,
                                        max: o.single ? 1 : 0,
                                        eachMax: 1
                                    }));
                                });
                                if (verified.length) return Opt.dedupe(verified);
                            }
                        }
                    }
                }
                return [];
            },

            // CAPABILITY #6: Iframe Detector + 4-Step Bounded Agentic Recon Loop (Safe Read-Only Tool Belt)
            inspectIframes: function() {
                var ignoreRe = /google|doubleclick|facebook|recaptcha|youtube|vimeo|maps\.|hotjar|intercom|crisp|tawk|zendesk|stripe|cookie/i;
                var info = [];
                Dom.qa(document, 'iframe').forEach(function(fr) {
                    var r = fr.getBoundingClientRect();
                    var src = fr.getAttribute('src') || '';
                    if ((r.width < 260 || r.height < 180) && !/menu|order|food|gloria|flipdish|toast|square|olo|shop/i.test(src)) return;
                    if (src && ignoreRe.test(src)) return;
                    var sameOriginDoc = null;
                    try { if (fr.contentDocument && fr.contentDocument.body) sameOriginDoc = fr.contentDocument; } catch (e) {}
                    info.push({ src: src || '(inline)', w: Math.round(r.width), h: Math.round(r.height), sameOrigin: !!sameOriginDoc, doc: sameOriginDoc });
                });
                return info;
            },

            agenticFallback: async function(ctx, runWithRecipeFn) {
                if (!Recon.isReady()) return 0;

                // 1. Check for embedded menu iframes first!
                var iframes = Recon.inspectIframes();
                for (var fi = 0; fi < iframes.length; fi++) {
                    if (iframes[fi].sameOrigin && iframes[fi].doc) {
                        Con.say('info', '🧭 The menu lives inside an embedded frame (' + iframes[fi].w + 'x' + iframes[fi].h + ') → looking inside it');
                        var ifrRecipe = await Recon.synthesizeDomRecipe(ctx, iframes[fi].doc);
                        if (ifrRecipe) {
                            var added = await runWithRecipeFn(iframes[fi].doc, ifrRecipe, '');
                            if (added >= 3) return added;
                        }
                    }
                }
                var crossIframes = iframes.filter(function(x) { return !x.sameOrigin && x.src && x.src !== '(inline)'; });
                if (crossIframes.length) {
                    var msg = 'Menu may live inside a cross-origin embedded iframe: ' + crossIframes[0].src + ' — open that URL directly and run IRIS there.';
                    Con.say('warn', '🖼️ EMBEDDED FRAME · ' + msg);
                    QA.notes.push(msg);
                    Story.add('Recon_Iframe_Hint', 'All', '-', msg);
                }

                // 2. Bounded 4-Step Read-Only Tool-Calling Loop
                Iris.log('🤖 [Recon · Agent]: Entering 4-step interactive probe loop (' + AI.modelName + ')...', 'phase');
                var sources = Recon.collectJsonSources();
                var mainEl = document.querySelector('main') || document.body;
                var pageMeta = JSON.stringify({
                    url: location.href,
                    title: document.title,
                    textLen: (document.body.innerText || '').length,
                    iframes: iframes.map(function(f) { return { src: f.src.slice(0, 90), w: f.w, h: f.h, sameOrigin: f.sameOrigin }; }),
                    jsonSourceCount: sources.length,
                    mainSnippet: Dom.prune(mainEl, 1400)
                });

                var history = [];
                for (var step = 1; step <= 4 && !Iris.stop; step++) {
                    var decision = await AI.ask('recon_agent_' + step, Prompts.reconAgentStep(pageMeta, history), { json: true, schema: Prompts.SCHEMAS.reconAgentStep });
                    if (!decision || !decision.action) break;
                    Con.say('info', '🤖 EXPLORING (step ' + step + ' of 4) · AI chose to: ' + decision.action + (decision.css ? ' css="' + decision.css + '"' : '') + (decision.sourceId ? ' src=' + decision.sourceId : '') + (decision.reason ? ' (' + decision.reason.slice(0, 60) + ')' : ''));

                    if (decision.action === 'give_up') {
                        if (decision.reason) {
                            QA.notes.push(AI.modelName + ' Recon Agent: ' + decision.reason);
                            Story.add('Recon_Agent', 'All', '-', decision.reason);
                        }
                        break;
                    }
                    if (decision.action === 'finish_dom' && decision.cardSel) {
                        var agRecipe = {
                            layout: 'cards',
                            cardSel: decision.cardSel,
                            nameSel: decision.nameSel || '',
                            priceSel: decision.priceSel || '',
                            descSel: decision.descSel || '',
                            imageSel: 'img',
                            categoryHeadingSel: decision.categoryHeadingSel || '',
                            clickTargetSel: '',
                            modalSel: '',
                            closeBtnSel: '',
                            priceColumns: []
                        };
                        var sc = Recon.scoreRecipe(agRecipe, document);
                        if (sc.cardCount >= 2) {
                            Con.say('ok', '✅ ACCEPTED · Layout verified (' + sc.cardCount + ' cards | names ' + Math.round(sc.nameRate * 100) + '% | prices ' + Math.round(sc.priceRate * 100) + '%) → extracting products');
                            return await runWithRecipeFn(document, agRecipe, '');
                        }
                        history.push({ step: step, action: 'finish_dom', result: 'REJECTED: cardSel matched ' + sc.cardCount + ' cards (need >= 2).' });
                        continue;
                    }
                    if (decision.action === 'query_count' && decision.css) {
                        var matches = Dom.qa(document, decision.css).filter(function(el) { return !Recon.isChromeNode(el); });
                        history.push({
                            step: step, action: 'query_count', css: decision.css,
                            count: matches.length,
                            samples: matches.slice(0, 2).map(function(m) { return Dom.prune(m, 350); })
                        });
                    } else if (decision.action === 'inspect_element' && decision.css) {
                        var els = Dom.qa(document, decision.css);
                        var target = els[Math.max(0, Math.min(els.length - 1, decision.index || 0))];
                        history.push({
                            step: step, action: 'inspect_element', css: decision.css,
                            html: target ? Dom.prune(target, 1600) : '(not found)'
                        });
                    } else if (decision.action === 'list_json_sources') {
                        history.push({
                            step: step, action: 'list_json_sources',
                            sources: sources.map(function(s) { return { id: s.id, label: s.label, kb: Math.round(s.size / 1024), topKeys: Object.keys(s.data || {}).slice(0, 10) }; })
                        });
                    } else if (decision.action === 'peek_json' && decision.sourceId) {
                        var srcObj = sources.find(function(s) { return s.id === decision.sourceId; });
                        var val = srcObj ? Recon.getPath(srcObj.data, decision.path || '') : null;
                        history.push({
                            step: step, action: 'peek_json', sourceId: decision.sourceId, path: decision.path || '',
                            skeleton: val ? JSON.stringify(Recon.skeleton(val, 0)).slice(0, 1200) : '(empty/not found)'
                        });
                    } else if (decision.action === 'list_iframes') {
                        history.push({
                            step: step, action: 'list_iframes',
                            iframes: iframes.map(function(f) { return { src: f.src, w: f.w, h: f.h, sameOrigin: f.sameOrigin }; })
                        });
                    } else {
                        history.push({ step: step, action: decision.action, result: 'Missing required parameter.' });
                    }
                }
                return 0;
            }
        };

        // =============================================================================
        // 26. ADAPTER - GENERIC (universal card + modal + SSR detail-page engine)
        // =============================================================================
        // =============================================================================
        // STRUCTURED-LISTING TIER (unknown domains, flag-gated, deterministic, no AI needed)
        // Source ladder step: JSON-LD products on the page -> verify they ARE the visible cards ->
        // learn the site's own pagination from its links -> fetch the following pages (same-origin GET) ->
        // gate every page. Nothing is emitted until the page-1 gates pass; if they fail the caller
        // simply continues with the existing generic flow.
        // =============================================================================
        var Structured = {
            TOKEN_RE: /(?:^|[\/?&,._-])(page|strona|pagina|seite|pg|p)([=,\/_-]?)(\d+)(?=$|[\/?&,._-])/i,
            NEXT_RE: /pokaż więcej|więcej produkt|następn|nast\.|next|load more|show more|more products|›|»|weiter|siguiente|suivant/i,

            enabled: function() {
                if (typeof window.IRIS_STRUCTURED_TIER === 'boolean') return window.IRIS_STRUCTURED_TIER;
                return !!IRIS.STRUCTURED_TIER;
            },

            nodes: function(doc) {
                var out = [];
                Dom.qa(doc, 'script[type="application/ld+json"]').forEach(function(s) {
                    try {
                        (function walk(n, depth) {
                            if (depth > 8) return;
                            if (Array.isArray(n)) return n.forEach(function(x) { walk(x, depth + 1); });
                            if (!n || typeof n !== 'object') return;
                            out.push(n);
                            if (n['@graph']) walk(n['@graph'], depth + 1);
                            if (n.itemListElement) walk(n.itemListElement, depth + 1);
                            if (n.item) walk(n.item, depth + 1);
                        })(JSON.parse(s.textContent), 0);
                    } catch (e) {}
                });
                return out;
            },

            items: function(doc) {
                var first = function(x) { return Array.isArray(x) ? x[0] : x; };
                return Structured.nodes(doc).filter(function(n) {
                    return n.name && /Product/.test([].concat(n['@type'] || '').join(','));
                }).map(function(p) {
                    var o = first(p.offers) || {}, img = first(p.image), cat = p.category && (p.category.value || p.category.name || p.category);
                    var url = '';
                    try { var u = new URL(p.url || o.url || '', location.href); url = u.origin + u.pathname; } catch (e) {}
                    var price = o.price != null ? o.price : o.lowPrice;
                    return {
                        name: Txt.clean(p.name),
                        price: price != null && price !== '' ? Price.normalize(price) : '',
                        desc: Txt.clean(typeof p.description === 'string' ? p.description : '').slice(0, 400),
                        image: Adapter.cleanImage(typeof img === 'string' ? img : (img && (img.url || img.contentUrl)) || ''),
                        cat: typeof cat === 'string' ? Txt.clean(cat) : '',
                        sku: String(p.sku || p.mpn || p.gtin13 || p.gtin || ''),
                        url: url
                    };
                }).filter(function(it) { return Verify.name(it.name); });
            },

            keyOf: function(it) { return it.sku || it.url || Txt.key(it.name); },

            // Anchor on data: climb from a known product name until the ancestor holds >= 2 known names; the step below is the card
            findCard: function(name, doc, names, live) {
                var key = name.slice(0, 25), scope = doc.querySelector('main') || doc.body;
                if (!scope) return null;
                var tw = doc.createTreeWalker(scope, NodeFilter.SHOW_TEXT), n, el = null;
                while ((n = tw.nextNode())) {
                    var p = n.parentElement;
                    if (p && n.textContent.indexOf(key) > -1 && (!live || p.offsetParent !== null) && !p.closest('script,style,noscript,header,nav,footer,#iris-widget')) { el = p; break; }
                }
                if (!el) return null;
                var cur = el;
                while (cur.parentElement && cur.parentElement !== doc.body) {
                    var txt = cur.parentElement.textContent;
                    if (names.slice(0, 12).filter(function(x) { return txt.indexOf(x.slice(0, 25)) > -1; }).length >= 2) break;
                    cur = cur.parentElement;
                }
                return cur;
            },

            // Count gate: identical-looking sibling cards must equal the number of structured items
            cardGate: function(items) {
                var names = items.map(function(i) { return i.name; });
                var card = Structured.findCard(names[0], document, names, true);
                if (!card || !card.parentElement) return { ok: false, siblings: 0 };
                var sg = function(x) { return x.tagName + '.' + Array.prototype.join.call(x.classList, '.'); };
                var sibs = Array.prototype.filter.call(card.parentElement.children, function(x) { return sg(x) === sg(card); }).length;
                return { ok: sibs === items.length, siblings: sibs, card: card };
            },

            pageOf: function(href, baseUrl) {
                try { var u = new URL(href, baseUrl || location.href), m = (u.pathname + u.search).match(Structured.TOKEN_RE); return m ? +m[3] : null; } catch (e) { return null; }
            },
            // URL with the page token and extension removed: equal signature = same listing, only the page differs
            sig: function(href, baseUrl) {
                try { var u = new URL(href, baseUrl || location.href); return (u.pathname + u.search).replace(Structured.TOKEN_RE, '').replace(/\.[a-z0-9]+$/i, '').replace(/[,\/?&]+$/, ''); } catch (e) { return null; }
            },

            // Learn "page N" from the page's own links. Facet/refinement links never match: their signature differs.
            learnPagination: function(itemCount, rootDoc, baseUrl) {
                var doc = rootDoc || document;
                var curHref = baseUrl || location.href;
                var curOrigin;
                try { curOrigin = new URL(curHref).origin; } catch (e) { curOrigin = location.origin; }
                var curPage = Structured.pageOf(curHref, curHref) || 1, here = Structured.sig(curHref, curHref);
                var cands = [];
                Dom.qa(doc, 'a[href]').forEach(function(a) {
                    var rawHref = a.getAttribute('href') || a.href;
                    var u; try { u = new URL(rawHref, curHref); } catch (e) { return; }
                    if (u.origin !== curOrigin || u.href === curHref) return;
                    var pn = Structured.pageOf(u.href, curHref);
                    if (pn === null) return;
                    var txt = Txt.clean(a.textContent).slice(0, 40), s = 3;
                    if (Structured.sig(u.href, curHref) === here) s += 6; else s -= 8;
                    if (/next/i.test(a.getAttribute('rel') || '')) s += 5;
                    if (Structured.NEXT_RE.test(txt)) s += 3;
                    if (/^\d+$/.test(txt)) s += 2;
                    if (pn === curPage + 1) s += 3;
                    cands.push({ href: u.href, txt: txt, pn: pn, score: s });
                });
                cands = cands.filter(function(c) { return c.score >= 9; }).sort(function(a, b) { return b.score - a.score; });
                if (!cands.length) return null;
                var best = cands[0];
                var bodyTxt = (doc.body && (doc.body.innerText || doc.body.textContent)) || '';
                var tm = bodyTxt.match(/(\d[\d\s.]*)\s*(?:z|of|von|de|din)\s*(\d[\d\s.]*)\s*(?:produkt\w*|wynik\w*|items?|results?|artikel\w*|products?)/i);
                var total = tm ? +tm[2].replace(/[\s.]/g, '') : null;
                return {
                    curPage: curPage, link: best.href, linkText: best.txt, total: total,
                    expectedPages: total && itemCount ? Math.ceil(total / itemCount) : null,
                    mk: function(n) { var u = new URL(best.href), s = u.pathname + u.search; return u.origin + s.replace(Structured.TOKEN_RE, function(all) { return all.replace(/\d+$/, String(n)); }); }
                };
            },

            robotsRules: async function() {
                var rules = [];
                try {
                    var t = await (await fetch('/robots.txt', { credentials: 'same-origin' })).text(), applies = false;
                    t.split(/\r?\n/).forEach(function(line) {
                        var m = line.match(/^\s*(user-agent|disallow)\s*:\s*(.*?)\s*(#.*)?$/i);
                        if (!m) return;
                        if (m[1].toLowerCase() === 'user-agent') applies = m[2] === '*';
                        else if (applies && m[2]) rules.push(m[2]);
                    });
                } catch (e) {}
                return function(path) {
                    return rules.some(function(r) { try { return new RegExp('^' + r.replace(/[.+?^{}()|[\]\\]/g, '\\$&').replace(/\*/g, '.*')).test(path); } catch (e) { return false; } });
                };
            },

            // Returns how many products it emitted (0 = tier did not apply, caller continues with the normal flow)
            run: async function(ctx) {
                var emitted = 0;
                try {
                    var items1 = Structured.items(document);
                    if (items1.length < IRIS.STRUCTURED_MIN_ITEMS) { Con.dbg('skip', '   🔬 structured tier skipped: ' + items1.length + ' structured product(s) on the page'); return 0; }
                    // Defer to the normal flow for anything that looks like a menu / configurator / option-heavy page,
                    // or where the pre-scan sees clearly more products than the structured data describes.
                    var hasMenuLd = Structured.nodes(document).some(function(n) { return /Menu/.test([].concat(n['@type'] || '').join(',')); });
                    var hasOptionUi = Dom.qa(document, 'main fieldset, main [role="radiogroup"], section[data-menu-section], [data-mzc]').length > 0;
                    if (hasMenuLd || hasOptionUi) { Con.dbg('skip', '   🔬 structured tier skipped: menu / option-style page, the normal scraper handles it'); return 0; }
                    if (Structured.census && Structured.census.size > items1.length * 1.5) { Con.dbg('skip', '   🔬 structured tier skipped: pre-scan sees ' + Structured.census.size + ' products but the page data lists only ' + items1.length); return 0; }
                    var gate = Structured.cardGate(items1);
                    // U6: Save anchored card hint for Recon even when cardGate skips this tier
                    Recon.anchorCardHint = (gate && gate.card) ? gate.card : null;
                    if (!gate.ok) {
                        Con.dbg('skip', '   🔬 structured tier skipped: ' + gate.siblings + ' visible card(s) vs ' + items1.length + ' structured product(s), they do not describe the same list');
                        return 0;
                    }
                    Con.say('info', '🧱 STRUCTURED LIST · ' + items1.length + ' products found in the page data and ' + gate.siblings + ' matching cards on screen → reading the list directly (no AI needed)');

                    var heading = Txt.clean((Dom.q(document, 'main h1, h1') || {}).textContent || '');
                    var seen = new Set(), pageNo = 0;
                    var backfillSels = null;
                    var enrichFromDoc = function(items, pageDoc, isLiveDoc) {
                        if (!backfillSels || !pageDoc) return;
                        var pageNames = items.map(function(x) { return x.name; });
                        items.forEach(function(it) {
                            var needsDesc = backfillSels.descSel && !it.desc;
                            var needsImg = backfillSels.imageSel && !it.image;
                            var needsPrice = backfillSels.priceSel && (!it.price || backfillSels.fixPrice);
                            if (!needsDesc && !needsImg && !needsPrice) return;
                            var cardEl = Structured.findCard(it.name, pageDoc, pageNames, isLiveDoc);
                            if (!cardEl) return;
                            if (needsDesc) {
                                var dEl = Dom.q(cardEl, backfillSels.descSel);
                                var dt = dEl ? Txt.clean(Dom.text(dEl)).slice(0, 400) : '';
                                if (dt && dt.length > 3 && Txt.key(dt) !== Txt.key(it.name)) it.desc = dt;
                            }
                            if (needsImg) {
                                var iEl = Dom.q(cardEl, backfillSels.imageSel);
                                var iUrl = Adapter.cleanImage((iEl && (iEl.currentSrc || iEl.src || iEl.getAttribute('data-src'))) || Dom.image(cardEl));
                                if (iUrl) it.image = iUrl;
                            }
                            if (needsPrice) {
                                var pEl = Dom.q(cardEl, backfillSels.priceSel);
                                var pNorm = pEl ? Price.normalize(Dom.text(pEl)) : '';
                                if (pNorm) it.price = pNorm;
                            }
                        });
                    };

                    var add = function(items, node) {
                        var fresh = 0;
                        items.forEach(function(it) {
                            var k = Structured.keyOf(it);
                            if (seen.has(k)) return;
                            seen.add(k); fresh++;
                            var rec = Rec.make({ name: it.name, price: it.price, desc: it.desc, image: it.image, sku: it.sku || undefined }, 'hydration');
                            Adapter.emit(ctx, 'sl:' + k, rec, null, it.cat || heading || 'General', false);
                            emitted++;
                        });
                        return fresh;
                    };

                    // Price sanity on the live page: three outcomes. Only a card that shows a DIFFERENT price is a warning.
                    var verified = 0, unverifiable = 0, contradicted = 0, names1 = items1.map(function(i) { return i.name; });
                    items1.slice(0, 3).forEach(function(it) {
                        var p = Price.parse(it.price), c = Structured.findCard(it.name, document, names1, true);
                        if (!p || !c) return;
                        var txt = c.textContent;
                        if (!Price.CURRENCY_RE.test(txt) || !/\d/.test(txt)) { unverifiable++; return; }
                        if (txt.replace(/[\s\u00A0.]/g, '').indexOf(String(Math.floor(p.amount))) > -1) verified++; else contradicted++;
                    });
                    if (contradicted) Con.say('warn', '🧱 PRICE CHECK · ' + contradicted + ' of the first cards show a different price than the page data → checking DOM price backfill');
                    else Con.dbg('skip', '   🔬 price check on screen: ' + verified + ' verified, ' + unverifiable + ' not shown on the card');

                    // U4: 1-call Gemma 4 field backfill when JSON-LD omits descriptions/images (>= 40%) or contradicts live price
                    if (Recon.isReady()) {
                        var missDesc = items1.filter(function(x) { return !x.desc; }).length / items1.length;
                        var missImg = items1.filter(function(x) { return !x.image; }).length / items1.length;
                        var missingList = [];
                        if (missDesc >= 0.4) missingList.push('description');
                        if (missImg >= 0.4) missingList.push('image');
                        if (contradicted > 0) missingList.push('price');
                        if (missingList.length) {
                            var sampleCards = [];
                            for (var si = 0; si < items1.length && sampleCards.length < 2; si++) {
                                var scEl = Structured.findCard(items1[si].name, document, names1, true);
                                if (scEl && sampleCards.indexOf(scEl) === -1) sampleCards.push(scEl);
                            }
                            if (sampleCards.length) {
                                var bfHtml = sampleCards.map(function(c, ci) { return '--- CARD ' + (ci + 1) + ' ---\n' + Dom.prune(c, 700); }).join('\n');
                                var bfAns = await AI.ask('recon_structured_fields', Prompts.reconStructuredFields(bfHtml, missingList), { json: true, preferNativeJson: true });
                                if (bfAns && (bfAns.descSel || bfAns.imageSel || bfAns.priceSel)) {
                                    backfillSels = {
                                        descSel: bfAns.descSel || '',
                                        imageSel: bfAns.imageSel || '',
                                        priceSel: bfAns.priceSel || '',
                                        fixPrice: contradicted > 0
                                    };
                                    enrichFromDoc(items1, document, true);
                                    Con.say('ok', '🧱 [Structured + Gemma 4 Backfill]: Learned card selectors (' + missingList.join(', ') + ') in 1 call → reusing across all pages!');
                                }
                            }
                        }
                    }

                    pageNo = 1; add(items1);
                    var learned = Structured.learnPagination(items1.length), stop = '';
                    if (!learned) {
                        stop = 'no next-page link found';
                    } else {
                        Con.say('info', '🧱 PAGINATION · learned the site\'s own page link ("' + learned.linkText + '")' + (learned.expectedPages ? ' → about ' + learned.expectedPages + ' pages (' + learned.total + ' products announced)' : ' → total unknown, will read until the list ends'));
                        var isBlocked = await Structured.robotsRules(), lastMs = 800;
                        for (var n = learned.curPage + 1; !stop; n++) {
                            if (Iris.stop) { stop = 'stopped by the user'; break; }
                            if (pageNo >= IRIS.STRUCTURED_MAX_PAGES) { stop = 'page limit reached (' + IRIS.STRUCTURED_MAX_PAGES + ')'; break; }
                            if (learned.expectedPages && n > learned.expectedPages) { stop = 'all announced pages read'; break; }
                            var url = learned.mk(n), path = new URL(url).pathname;
                            if (isBlocked(path)) { stop = 'robots.txt does not allow ' + path; break; }
                            if (Date.now() < Pace.coolUntil) await wait(Pace.coolUntil - Date.now());
                            await wait(Math.max(IRIS.STRUCTURED_MIN_PACE_MS, lastMs * IRIS.STRUCTURED_PACE_FACTOR));
                            var t0 = Date.now(), res, html;
                            try { res = await fetch(url, { credentials: 'same-origin' }); Pace.status(res.status); html = res.status === 200 ? await res.text() : ''; } catch (e) { stop = 'network error on page ' + n; break; }
                            lastMs = Date.now() - t0;
                            if (res.status === 429 || res.status === 503) { stop = 'the website asked us to slow down (HTTP ' + res.status + ')'; break; }
                            if (res.status !== 200) { stop = 'HTTP ' + res.status + ' on page ' + n; break; }
                            var pageDoc = new DOMParser().parseFromString(html, 'text/html');
                            var items = Structured.items(pageDoc);
                            if (!items.length) { stop = 'page ' + n + ' is empty (end of list)'; break; }
                            var fresh = items.filter(function(it) { return !seen.has(Structured.keyOf(it)); }).length;
                            if (fresh / items.length < 0.9) { stop = 'page ' + n + ' only repeats earlier products (end of list)'; break; }
                            if (backfillSels) enrichFromDoc(items, pageDoc, false);
                            pageNo = n - learned.curPage + 1;
                            add(items);
                            Con.say('plain', '🧱 page ' + n + ' · ' + items.length + ' products (' + emitted + ' so far)');
                            if (items.length < items1.length * 0.5) { stop = 'short last page'; break; }
                        }
                    }
                    Con.say('ok', '🧱 STRUCTURED LIST DONE · ' + emitted + ' products from ' + pageNo + ' page(s)' + (learned && learned.total ? ' of ' + learned.total + ' announced' : '') + ' · stopped because: ' + (stop || 'done') + ' · prices come from the page data');
                    Story.add('Structured_List', 'All', '-', 'Read ' + emitted + ' product(s) from page data across ' + pageNo + ' page(s); stop reason: ' + stop);
                    return emitted;
                } catch (err) {
                    console.warn('[IRIS Structured]', err);
                    Con.say('warn', '🧱 STRUCTURED LIST · stopped early (' + String((err && err.message) || err).slice(0, 80) + ')' + (emitted ? ' → keeping the ' + emitted + ' products already read' : ' → using the normal scraper instead'));
                    return emitted;
                }
            }
        };

        var Generic = {
            parseDetailOptions: function(doc, basePriceNum) {
                var out = [], main = doc.querySelector('main') || doc.body;
                if (!main) return out;

                // 1. Fieldsets, radiogroups & structured option/variant containers
                var groups = Dom.qa(main, 'fieldset, [role="radiogroup"], [data-option-group], [class*="grupa"], [class*="variante"], [class*="option-group"]');
                groups.forEach(function(g) {
                    if (g.closest('nav, header, footer') || Opt.isCrossSell(g)) return;
                    var titleEl = Dom.q(g, 'legend, h2, h3, h4, [class*="title"], [class*="label"]');
                    var titleClone = titleEl ? titleEl.cloneNode(true) : null;
                    if (titleClone) Dom.qa(titleClone, '[class*="hint"], [class*="badge"]').forEach(function(x) { x.remove(); });
                    var gName = Txt.clean((titleClone && titleClone.textContent) || g.getAttribute('aria-label') || 'Options');
                    if (!gName || /cantitate|quantity|recenzii|review/i.test(gName)) return;

                    var isSingle = g.getAttribute('role') === 'radiogroup' || !!Dom.q(g, 'input[type="radio"], [role="radio"]');
                    var isReq = /obligatoriu|required|1 din/i.test(Dom.text(g));
                    var choices = Dom.qa(g, 'label, [role="radio"], [role="checkbox"], button[data-varianta], button[wire\\:click]')
                        .filter(function(el) { return !/adaug[aă]|comanda|înapoi|close/i.test(Dom.text(el)); });

                    var parsed = choices.map(function(ch) {
                        var raw = Dom.text(ch);
                        var p = Price.parse(raw);
                        var hasCur = Price.CURRENCY_RE.test(raw);
                        var amt = (p && hasCur) ? p.amount : 0;
                        var isDelta = p ? /^[+-]/.test(p.raw) : false;
                        var cName = Txt.clean(
                            (p && hasCur ? raw.replace(p.raw, '').replace(Price.CURRENCY_RE, '') : raw)
                                .replace(/\b\d+(?:\/\d+)*\s*(?:g|gr|ml|cl|l|buc|pcs)\b/gi, '')
                                .replace(/[·•()]/g, ' ')
                        );
                        return { name: cName, amt: amt, isDelta: isDelta };
                    }).filter(function(c) { return c.name.length > 1 && !/^\d+$/.test(c.name); });

                    if (!parsed.length) return;
                    var allFull = !parsed.some(function(c) { return c.isDelta; }) && parsed.every(function(c) { return c.amt >= basePriceNum && basePriceNum > 0; });

                    parsed.forEach(function(c) {
                        var finalPrice = allFull ? Math.max(0, c.amt - basePriceNum) : c.amt;
                        out.push(Opt.pack(gName, c.name, Price.format(finalPrice), {
                            type: 'multiselect',
                            min: (isSingle || isReq) ? 1 : 0,
                            max: isSingle ? 1 : 0,
                            eachMax: 1
                        }));
                    });
                });

                // 2. Fallback: standalone radio/checkbox inputs or <select> dropdowns
                if (!out.length) {
                    Dom.qa(main, 'input[type="radio"], input[type="checkbox"]').forEach(function(inp) {
                        if (inp.closest('nav, header, footer')) return;
                        var box = inp.closest('label') || inp.parentElement;
                        if (!box) return;
                        var raw = Dom.text(box);
                        var p = Price.parse(raw), hasCur = Price.CURRENCY_RE.test(raw);
                        var cName = Txt.clean(p && hasCur ? raw.replace(p.raw, '').replace(Price.CURRENCY_RE, '') : raw);
                        if (cName.length > 1) {
                            out.push(Opt.pack('Options', cName, p && hasCur ? Price.format(p.amount) : '0', {
                                type: 'multiselect',
                                min: inp.type === 'radio' ? 1 : 0,
                                max: inp.type === 'radio' ? 1 : 0,
                                eachMax: 1
                            }));
                        }
                    });
                }
                if (!out.length) {
                    Dom.qa(main, 'select').forEach(function(sel) {
                        if (sel.closest('nav, header, footer')) return;
                        var lbl = (sel.id && Dom.q(main, 'label[for="' + sel.id + '"]')) || sel.previousElementSibling;
                        var gName = Txt.clean(lbl ? lbl.textContent : (sel.getAttribute('aria-label') || 'Variant'));
                        Dom.qa(sel, 'option').forEach(function(opt) {
                            if (!opt.value || opt.disabled) return;
                            var raw = Dom.text(opt), p = Price.parse(raw), hasCur = Price.CURRENCY_RE.test(raw);
                            var cName = Txt.clean(p && hasCur ? raw.replace(p.raw, '').replace(Price.CURRENCY_RE, '') : raw);
                            if (cName.length > 1) out.push(Opt.pack(gName, cName, p && hasCur ? Price.format(p.amount) : '0', { type: 'multiselect', min: 1, max: 1, eachMax: 1 }));
                        });
                    });
                }
                return Opt.dedupe(out);
            },

            run: async function(ctx) {
                Iris.log("Generic Mode: Universal DOM, Recon & Detail-Page Engine", 'phase');

                // 0a. U1: Shopify Storefront /products.json fast-path (0 AI needed)
                if (Shopify.detect(document)) {
                    var shCount = await Shopify.run(ctx, location.href);
                    if (shCount >= 3) return;
                }

                // 0b. Structured-listing tier (flag-gated; returns 0 untouched when any gate fails -> normal flow continues)
                if (Structured.enabled()) {
                    var slCount = await Structured.run(ctx);
                    if (slCount >= IRIS.STRUCTURED_MIN_ITEMS) return;
                }

                // 0c. CAPABILITY #2: Fast-path Universal JSON / Hydration / XHR Schema Mapper (Gemma 4 only)
                if (Recon.isReady()) {
                    var jsonCount = await Recon.tryJsonExtract(ctx);
                    if (jsonCount >= 3) return;
                }

                // 1. Index Schema.org JSON-LD (@type: "Menu") for full descriptions, prices & categories
                var schemaMap = new Map();
                Dom.qa(document, 'script[type="application/ld+json"]').forEach(function(s) {
                    try {
                        var parsed = JSON.parse(s.textContent);
                        var nodes = Array.isArray(parsed) ? parsed : (parsed['@graph'] || [parsed]);
                        nodes.forEach(function(node) {
                            var menus = node && node['@type'] === 'Menu' ? [node] : (node && node.hasMenu ? [].concat(node.hasMenu) : []);
                            menus.forEach(function(menu) {
                                (menu.hasMenuSection || []).forEach(function(sec) {
                                    (sec.hasMenuItem || []).forEach(function(mi) {
                                        if (!mi.name) return;
                                        var offer = Array.isArray(mi.offers) ? mi.offers[0] : (mi.offers || {});
                                        var k = Txt.key(mi.name);
                                        var prev = schemaMap.get(k);
                                        if (!prev || (!prev.price && offer.price != null)) {
                                            schemaMap.set(k, {
                                                price: offer.price != null ? Price.normalize(offer.price) : '',
                                                desc: Txt.clean(mi.description || ''),
                                                cat: Txt.clean(sec.name || '')
                                            });
                                        }
                                    });
                                });
                            });
                        });
                    } catch (e) {}
                });

                // 2. Capture inline combo/builder sections (e.g. Daily Menu with <fieldset> choice groups)
                var handledSections = new Set();
                Dom.qa(document, 'section[data-menu-section], [data-mzc]').forEach(function(sec) {
                    var fieldsets = Dom.qa(sec, 'fieldset');
                    if (!fieldsets.length) return;
                    handledSections.add(sec);

                    var headClone = Dom.q(sec, 'h2, h3') ? Dom.q(sec, 'h2, h3').cloneNode(true) : null;
                    var eyebrow = Dom.q(sec, '[class*="eyebrow"]');
                    var rawComboTitle = eyebrow ? Dom.text(eyebrow).replace(/^\d+\s*/, '').split('·')[0].trim() : (headClone ? Dom.text(headClone) : 'Combo Menu');
                    var sCombo = schemaMap.get(Txt.key(rawComboTitle)) || {};
                    var comboName = sCombo.price ? rawComboTitle : (Dom.text(headClone) || rawComboTitle);

                    var comboOpts = [];
                    var varBtns = Dom.qa(sec, '[role="radiogroup"] [role="radio"], .mzc-comutator__opt');
                    var varPrices = varBtns.map(function(b) { var p = Price.parse(Dom.text(b)); return p ? p.amount : 0; }).filter(function(n) { return n > 0; });
                    var baseComboPrice = varPrices.length ? Math.min.apply(null, varPrices) : (sCombo.price ? parseFloat(sCombo.price) : 0);

                    var radioGrp = Dom.q(sec, '[role="radiogroup"]');
                    var radioGrpName = (radioGrp && radioGrp.getAttribute('aria-label')) || 'Variant';
                    varBtns.forEach(function(b) {
                        var raw = Dom.text(b), p = Price.parse(raw), hasCur = Price.CURRENCY_RE.test(raw);
                        var vAmt = (p && hasCur) ? p.amount : baseComboPrice;
                        var vName = Txt.clean(p && hasCur ? raw.replace(p.raw, '').replace(Price.CURRENCY_RE, '').replace(/·/g, '') : raw);
                        if (vName) comboOpts.push(Opt.pack(radioGrpName, vName, Price.format(Math.max(0, vAmt - baseComboPrice)), { type: 'multiselect', min: 1, max: 1, eachMax: 1 }));
                    });

                    fieldsets.forEach(function(fs) {
                        var leg = Dom.q(fs, 'legend');
                        var legClone = leg ? leg.cloneNode(true) : null;
                        if (legClone) Dom.qa(legClone, 'span[class*="hint"], span[class*="badge"]').forEach(function(sp) { sp.remove(); });
                        var gName = Txt.clean((legClone && legClone.textContent) || fs.getAttribute('data-mzc-grupa') || 'Options');
                        Dom.qa(fs, 'label, [role="radio"], [role="checkbox"]').forEach(function(lbl) {
                            var nm = Dom.text(Dom.q(lbl, '[class*="name"]') || lbl);
                            var portion = Dom.text(Dom.q(lbl, '[class*="portion"]'));
                            if (portion && nm.endsWith(portion)) nm = Txt.clean(nm.slice(0, -portion.length));
                            if (nm.length > 1) comboOpts.push(Opt.pack(gName, portion ? nm + ' (' + portion + ')' : nm, '0', { type: 'multiselect', min: 1, max: 1, eachMax: 1 }));
                        });
                    });

                    var comboRec = Rec.make({
                        name: comboName,
                        price: baseComboPrice > 0 ? Price.format(baseComboPrice) : (sCombo.price || ''),
                        desc: sCombo.desc || '',
                        options: comboOpts
                    }, 'dom');
                    Adapter.emit(ctx, 'g:combo:' + Txt.key(comboName), comboRec, sec, comboName, false);
                });

                // 2b. CAPABILITY #3: Smart Navigation Discovery (Load More / Tabs / Category Subpages)
                var navPlan = await Recon.discoverNavigation(ctx);
                if (navPlan.navType === 'load_more' && navPlan.loadMoreSelector) {
                    var prevBodyLen = (document.body.innerText || '').length;
                    for (var lm = 0; lm < 15 && !Iris.stop; lm++) {
                        var moreBtn = Dom.qa(document, navPlan.loadMoreSelector).find(function(b) { return b.offsetParent !== null && !b.disabled; });
                        if (!moreBtn) break;
                        Dom.click(moreBtn, true);
                        await wait(650);
                        var nextBodyLen = (document.body.innerText || '').length;
                        if (nextBodyLen <= prevBodyLen + 20) break;
                        prevBodyLen = nextBodyLen;
                    }
                }

                // 3. CAPABILITY #1 + #5: Synthesize (or load cached Nano_Brain) DOM Recipe
                var domRecipe = await Recon.synthesizeDomRecipe(ctx, document);
                var detailJobs = [];
                var seenKeys = new Set();
                var defaultCardSel = 'section[data-menu-section] a[href], .product-card, .x9_box, li[class*="item"], [class*="card"]:not([class*="carduri"]):not([class*="cards"]):not([class*="card-list"]):not([class*="card-grid"]):not([class*="card-body"]):not([class*="card-content"]):not([class*="card-header"]):not([class*="card-footer"])';

                var scrapeDocWithRecipe = async function(rootDoc, recipe, fallbackCat, allowModals) {
                    var isLiveDoc = (rootDoc === document);
                    var isExcluded = function(el) {
                        if (!el) return true;
                        if (isLiveDoc && el.offsetParent === null) return true;
                        if (el.closest && el.closest('[role="dialog"], .modal-overlay, aside, nav, footer, fieldset, label, #iris-widget')) return true;
                        var parentSec = el.closest ? el.closest('section[data-menu-section], [data-mzc]') : null;
                        return !!(parentSec && handledSections.has(parentSec));
                    };

                    var activeCardSel = (recipe && recipe.cardSel) ? recipe.cardSel : defaultCardSel;
                    var cards = [];
                    if (recipe && recipe.cardSel) {
                        cards = Dom.qa(rootDoc, recipe.cardSel).filter(function(el) { return !isExcluded(el) && Dom.raw(el).length >= 5; });
                    }
                    if (!cards.length) {
                        activeCardSel = defaultCardSel;
                        cards = Dom.qa(rootDoc, defaultCardSel).filter(function(el) {
                            if (isExcluded(el)) return false;
                            var raw = Dom.raw(el);
                            return (Price.CURRENCY_RE.test(raw) && !!Price.parse(raw)) || el.matches('.product-card, .x9_box');
                        });
                    }
                    if (!cards.length) {
                        cards = Dom.qa(rootDoc, 'div, li, article, a').filter(function(el) {
                            if (isExcluded(el) || el.children.length > 14) return false;
                            return Price.CURRENCY_RE.test(Dom.raw(el)) && !!Price.parse(Dom.raw(el)) && !!el.querySelector('h1, h2, h3, h4, strong, b, [class*="title"], [class*="name"]');
                        });
                    }
                    // Keep innermost matching cards only so outer grid wrappers never duplicate items
                    cards = cards.filter(function(c) { return !cards.some(function(o) { return o !== c && c.contains(o); }); });

                    var secOpts = {
                        cardSel: activeCardSel,
                        headSel: (recipe && recipe.categoryHeadingSel ? recipe.categoryHeadingSel + ', ' : '') + '.menu-category, .x9_title_sec, h2, h3, [class*="category"]',
                        containerSel: 'section[data-menu-section], section, [data-testid*="category"]',
                        chromeSel: '[role="dialog"], aside, nav, footer, #iris-widget'
                    };
                    var MODAL = (recipe && recipe.modalSel ? recipe.modalSel + ', ' : '') + '[role="dialog"], .modal-overlay, .modal-content, [class*="modal"]';
                    var CLOSE = (recipe && recipe.closeBtnSel) ? recipe.closeBtnSel : '';
                    var addedCount = 0;

                    for (var i = 0; i < cards.length && !Iris.stop; i++) {
                        var card = cards[i];
                        var nameEl = (recipe && recipe.nameSel ? Dom.q(card, recipe.nameSel) : null) ||
                            Dom.q(card, '.product-title, .x9_item_head, h3, h2, h4, strong, b, [class*="title"], [class*="name"]');
                        var nameClone = nameEl ? nameEl.cloneNode(true) : null;
                        if (nameClone) Dom.qa(nameClone, '.sr-only').forEach(function(sr) { sr.remove(); });
                        var name = Txt.clean((nameClone && nameClone.textContent) || '') || (Txt.lines(Dom.raw(card))[0] || '');
                        if (name.length < 2) continue;

                        // CAPABILITY #5: Multi-column price matrix (e.g. 28cm / 32cm / 40cm or Glass / Bottle)
                        var matrix = Recon.extractPriceMatrix(card, recipe);
                        var priceTxt = matrix ? matrix.basePrice : '';
                        if (!priceTxt) {
                            priceTxt = (recipe && recipe.priceSel ? Dom.text(Dom.q(card, recipe.priceSel)) : '') ||
                                Dom.text(Dom.q(card, '.product-price, .x9_price_tag, [class*="price"]'));
                            if (!priceTxt || !Price.parse(priceTxt)) {
                                var priceLeaf = Dom.qa(card, 'span, div, p, strong, b, td').find(function(el) {
                                    if (el.children.length > 0) return false;
                                    var t = Dom.text(el);
                                    return t.length > 0 && t.length <= 35 && Price.CURRENCY_RE.test(t) && !!Price.parse(t);
                                });
                                if (priceLeaf) priceTxt = Dom.text(priceLeaf);
                            }
                        }

                        var imgEl = (recipe && recipe.imageSel) ? Dom.q(card, recipe.imageSel) : null;
                        var imgUrl = Adapter.cleanImage((imgEl && (imgEl.currentSrc || imgEl.src || imgEl.getAttribute('data-src'))) || Dom.image(card));
                        var rec = Rec.make({ name: name, price: priceTxt, image: imgUrl, options: matrix ? matrix.options : [] }, 'dom');

                        // Description extraction (skipping rating lines & price tags) + Schema.org fallback
                        var descEl = (recipe && recipe.descSel ? Dom.q(card, recipe.descSel) : null) ||
                            Dom.q(card, '.product-desc, .x9_desc_block, [class*="desc"]') ||
                            Dom.qa(card, 'p').find(function(p) { var t = Dom.text(p); return t.length > 4 && !/★|din 5|recenzi/i.test(t); });
                        var domDesc = descEl ? Dom.text(descEl) : '';
                        var sInfo = schemaMap.get(Txt.key(name));
                        if (sInfo) {
                            if (!Rec.valid(rec, 'price') && sInfo.price) Rec.set(rec, 'price', sInfo.price, 'api');
                            if (!domDesc && sInfo.desc) domDesc = sInfo.desc;
                        }
                        Rec.set(rec, 'desc', domDesc, 'dom');

                        var cat = (isLiveDoc ? Sections.categoryOf(card, secOpts) : '') || (sInfo && sInfo.cat) || fallbackCat || 'General';
                        var dedupeKey = Txt.key(name) + '|' + (rec.price || '') + '|' + Txt.key(cat);
                        if (seenKeys.has(dedupeKey)) continue;
                        seenKeys.add(dedupeKey);

                        // Determine whether this card navigates to a product detail URL or opens an in-page modal
                        var anchor = card.tagName === 'A' ? card : Dom.q(card, 'a[href]');
                        var detailHref = '';
                        if (anchor && anchor.getAttribute('href')) {
                            try {
                                var u = new URL(anchor.getAttribute('href'), location.origin);
                                if (u.origin === location.origin && u.pathname !== location.pathname && !u.hash) detailHref = u.href;
                            } catch (e) {}
                        }

                        if (detailHref && !matrix) {
                            detailJobs.push({ url: detailHref, rec: rec });
                        } else if (allowModals && isLiveDoc && !matrix) {
                            var clickTarget = (recipe && recipe.clickTargetSel ? Dom.q(card, recipe.clickTargetSel) : null) || Dom.q(card, '[onclick], button');
                            if (clickTarget || card.getAttribute('onclick') || card.classList.contains('product-card')) {
                                var m = await Modal.open({ target: clickTarget || card, modalSel: MODAL, expect: name, timeoutMs: 800 });
                                if (m) {
                                    // CAPABILITY #4: Probe 1 Modal & reuse deterministic option recipe across all remaining items
                                    var baseNum = parseFloat(rec.price) || 0;
                                    var modalOpts = await Recon.probeAndLearnModalOptions(m, name, baseNum, ctx);
                                    if (!modalOpts.length) modalOpts = Opt.discover(m);
                                    if (modalOpts.length) Rec.set(rec, 'options', Opt.finalize(modalOpts, rec), Recon.modalRecipe ? 'dom' : 'heuristic');
                                    await Modal.close({ modalSel: MODAL, closeSel: CLOSE || undefined });
                                }
                            }
                        }

                        if (isLiveDoc) rec = await Calib.review(rec, card, null, ctx, cards.slice(Math.max(0, i - 4), i + 4));
                        Adapter.emit(ctx, 'g:' + dedupeKey + '|' + Store.order, rec, isLiveDoc ? card : null, cat, false);
                        addedCount++;
                        Iris.log('Scraped ' + Store.recs.size + ': ' + name.substring(0, 20) + '...', 'info');
                        Iris.updateProgress(i + 1, cards.length);
                    }
                    return addedCount;
                };

                // Scrape primary document
                var firstPageCount = await scrapeDocWithRecipe(document, domRecipe, '', true);

                // U3: Bridge Structured.learnPagination into Recon DOM scraping (60-page pagination on ANY unknown DOM site, 0 extra AI!)
                if (firstPageCount >= 3 && navPlan.navType === 'single_page' && !Iris.stop) {
                    var domPag = Structured.learnPagination(firstPageCount);
                    if (domPag) {
                        Con.say('info', '🧭 [Recon · DOM Pagination]: Learned page link ("' + domPag.linkText + '")' + (domPag.expectedPages ? ' → ~' + domPag.expectedPages + ' page(s)' : '') + ' — crawling remaining pages...');
                        var isDisallowed = await Structured.robotsRules(), lastMsDom = 800, domPageNo = 1;
                        for (var dp = domPag.curPage + 1; !Iris.stop; dp++) {
                            if (domPageNo >= IRIS.STRUCTURED_MAX_PAGES) break;
                            if (domPag.expectedPages && dp > domPag.expectedPages) break;
                            var pUrl = domPag.mk(dp), pPath = new URL(pUrl).pathname;
                            if (isDisallowed(pPath)) break;
                            if (Date.now() < Pace.coolUntil) await wait(Pace.coolUntil - Date.now());
                            await wait(Math.max(IRIS.STRUCTURED_MIN_PACE_MS, lastMsDom * IRIS.STRUCTURED_PACE_FACTOR));
                            var dt0 = Date.now(), dres, dhtml = '';
                            try { dres = await fetch(pUrl, { credentials: 'same-origin' }); Pace.status(dres.status); dhtml = dres.status === 200 ? await dres.text() : ''; } catch (e) { break; }
                            lastMsDom = Date.now() - dt0;
                            if (dres.status === 429 || dres.status === 503 || dres.status !== 200 || !dhtml) break;
                            var pDoc = new DOMParser().parseFromString(dhtml, 'text/html');
                            var pageH1 = Dom.text(Dom.q(pDoc, 'main h1, h1')) || '';
                            var addedPg = await scrapeDocWithRecipe(pDoc, domRecipe, pageH1, false);
                            if (addedPg === 0) break;
                            domPageNo++;
                            Con.say('plain', '🧭 [Recon · DOM Page ' + dp + ']: +' + addedPg + ' product(s) (' + Store.recs.size + ' total)');
                            if (addedPg < firstPageCount * 0.35) break;
                        }
                    }
                }

                // CAPABILITY #3 (cont.): Click remaining category tabs if tabbed menu detected
                if (navPlan.navType === 'tabs' && navPlan.tabSelector && !Iris.stop) {
                    var badTabRe = /cart|basket|checkout|login|sign\s*in|account|contact|about|privacy|terms|language|lang|search|close|back/i;
                    var tabs = Dom.qa(document, navPlan.tabSelector).filter(function(t) {
                        return t.offsetParent !== null && !t.closest('#iris-widget, footer, [role="dialog"]') && !badTabRe.test(Dom.text(t));
                    }).slice(0, 20);
                    if (tabs.length > 1) {
                        Iris.log('🗂️ [Recon · Tabs]: Switching across ' + tabs.length + ' category tab(s)...', 'phase');
                        for (var ti = 0; ti < tabs.length && !Iris.stop; ti++) {
                            var tabLbl = Txt.clean(Dom.text(tabs[ti]));
                            Dom.click(tabs[ti], true);
                            await wait(450);
                            await scrapeDocWithRecipe(document, domRecipe, tabLbl, true);
                        }
                    }
                }

                // CAPABILITY #3 (cont.): Fetch same-origin category subpages in parallel if multi-page menu detected
                if (navPlan.navType === 'category_subpages' && Array.isArray(navPlan.categoryUrls) && navPlan.categoryUrls.length && !Iris.stop) {
                    var badUrlRe = /cart|checkout|login|register|account|contact|about|privacy|terms|cookie|blog|career|reserv|book|table|gallery|review|faq|mailto:|tel:/i;
                    var cleanUrls = [];
                    var seenUrls = new Set([location.href]);
                    navPlan.categoryUrls.forEach(function(rawU) {
                        try {
                            var parsedU = new URL(rawU, location.origin);
                            if (parsedU.origin !== location.origin || badUrlRe.test(parsedU.pathname)) return;
                            var hrefClean = parsedU.href.split('#')[0];
                            if (!seenUrls.has(hrefClean)) { seenUrls.add(hrefClean); cleanUrls.push(hrefClean); }
                        } catch (e) {}
                    });
                    cleanUrls = cleanUrls.slice(0, 18);
                    if (cleanUrls.length) {
                        Iris.log('🌐 [Recon · Subpages]: Fetching ' + cleanUrls.length + ' same-origin category page(s)...', 'phase');
                        var SUB_BATCH = 4;
                        for (var sb = 0; sb < cleanUrls.length && !Iris.stop; sb += SUB_BATCH) {
                            var subSlice = cleanUrls.slice(sb, sb + SUB_BATCH);
                            await Promise.all(subSlice.map(async function(subUrl) {
                                try {
                                    var r = await fetch(subUrl, { credentials: 'same-origin' });
                                    if (!r.ok) return;
                                    var subDoc = new DOMParser().parseFromString(await r.text(), 'text/html');
                                    var subH1 = Dom.text(Dom.q(subDoc, 'h1')) || Txt.clean(decodeURIComponent(new URL(subUrl).pathname.split('/').filter(Boolean).pop() || '').replace(/[-_]+/g, ' '));
                                    await scrapeDocWithRecipe(subDoc, domRecipe, subH1, false);
                                } catch (e) {}
                            }));
                        }
                    }
                }

                // 4. Parallel hydration of Options/Variants from linked product detail pages
                if (detailJobs.length > 0 && !Iris.stop) {
                    Iris.log('Hydrating options from ' + detailJobs.length + ' product pages...', 'phase');
                    // Probe the FIRST detail page sequentially so Capability #4 can learn the reusable option recipe
                    if (Recon.modalRecipe === undefined && Recon.isReady() && detailJobs.length > 0) {
                        try {
                            var firstJob = detailJobs.shift();
                            var r0 = await fetch(firstJob.url, { credentials: 'same-origin' });
                            if (r0.ok) {
                                var d0 = new DOMParser().parseFromString(await r0.text(), 'text/html');
                                var bp0 = parseFloat(firstJob.rec.price) || 0;
                                var o0 = await Recon.probeAndLearnModalOptions(d0.querySelector('main') || d0.body, firstJob.rec.name, bp0, ctx);
                                if (!o0.length) o0 = Generic.parseDetailOptions(d0, bp0);
                                if (o0.length) Rec.set(firstJob.rec, 'options', Opt.finalize(o0, firstJob.rec), 'dom');
                            }
                        } catch (e) {}
                    }
                    var BATCH = 6;
                    for (var b = 0; b < detailJobs.length && !Iris.stop; b += BATCH) {
                        var slice = detailJobs.slice(b, b + BATCH);
                        await Promise.all(slice.map(async function(job) {
                            try {
                                var res = await fetch(job.url, { credentials: 'same-origin' });
                                if (!res.ok) return;
                                var doc = new DOMParser().parseFromString(await res.text(), 'text/html');
                                var bp = parseFloat(job.rec.price) || 0;
                                var opts = Recon.modalRecipe ? Recon.applyModalRecipe(doc.querySelector('main') || doc.body, Recon.modalRecipe, bp) : [];
                                if (!opts.length) opts = Generic.parseDetailOptions(doc, bp);
                                if (opts.length) Rec.set(job.rec, 'options', Opt.finalize(opts, job.rec), 'dom');
                            } catch (e) {}
                        }));
                    }
                }

                // 4b. U5: Census Gap Hunter — if pre-scan saw significantly more products than we scraped, synthesize a secondary layout recipe
                if (Recon.isReady() && !Iris.stop && Structured.census && Structured.census.size >= 8 && Store.recs.size >= 3 && Store.recs.size < Structured.census.size * 0.6) {
                    var capturedKeys = new Set(Array.from(Store.recs.values()).map(function(r) { return Txt.key(r.name); }));
                    var missedNames = Array.from(Structured.census).filter(function(nm) { return !capturedKeys.has(Txt.key(nm)); });
                    var missedSamples = [];
                    var allCensusArr = Array.from(Structured.census);
                    for (var mi = 0; mi < missedNames.length && missedSamples.length < 3; mi++) {
                        var mNode = Structured.findCard(missedNames[mi], document, allCensusArr, true);
                        if (mNode && !Recon.isChromeNode(mNode) && missedSamples.indexOf(mNode) === -1) missedSamples.push(mNode);
                    }
                    if (missedSamples.length >= 2) {
                        Con.say('info', '🔎 [Recon · Gap Hunter]: Captured ' + Store.recs.size + '/' + Structured.census.size + ' pre-scanned items → probing secondary layout...');
                        var gapHtml = missedSamples.map(function(n, idx) { return '--- MISSED #' + (idx + 1) + ' ---\n' + Dom.prune(n, 700); }).join('\n');
                        var gapRecipe = await AI.ask('recon_gap', Prompts.reconGap(domRecipe && domRecipe.cardSel, gapHtml), { json: true, preferNativeJson: true });
                        if (gapRecipe && gapRecipe.cardSel) {
                            var gapScore = Recon.scoreRecipe(gapRecipe, document);
                            if (gapScore.cardCount >= 2 && (gapScore.nameRate >= 0.5 || gapScore.priceRate >= 0.5)) {
                                var gapAdded = await scrapeDocWithRecipe(document, gapRecipe, '', true);
                                Con.say('ok', '✅ [Recon · Gap Hunter]: Secondary layout recovered +' + gapAdded + ' additional item(s)!');
                                Story.add('Gemini_Nano_Healed', 'Card', '-', AI.modelName + ' Gap Hunter recovered +' + gapAdded + ' item(s) from secondary layout.');
                            }
                        }
                    }
                }

                // 5. CAPABILITY #6: Iframe Detector + 4-Step Bounded Agentic Recon Loop (ONLY if < 3 items found)
                if (Store.recs.size < 3 && Recon.isReady() && !Iris.stop) {
                    await Recon.agenticFallback(ctx, function(d, r, fc) {
                        return scrapeDocWithRecipe(d, r, fc, true);
                    });
                }
            }
        };

        // =============================================================================
        // 27. FINALIZE (reconcile late payloads, verified AI rescue, categories)
        // =============================================================================
        var Finalize = {
            reconcile: function(recs) {
                Iris.log("Reconciling late API payloads...", 'phase');
                // Payloads are indexed by name, so for names shared by several cards a late payload could belong to a sibling: skip those.
                var nameCount = {};
                recs.forEach(function(r) { var k = Txt.key(r.name); nameCount[k] = (nameCount[k] || 0) + 1; });
                recs.forEach(function(r) {
                    if (nameCount[Txt.key(r.name)] > 1) return;
                    Object.keys(Net.dbs).forEach(function(route) {
                        var e = Net.lookup(route, [], r.name);
                        if (!e || !e.data) return;
                        var p = e.data;
                        // KERNEL PORT: the price is no longer back-filled by name (a late payload could carry another size's or a sale price)
                        ['desc', 'image'].forEach(function(f) {
                            if (Rec.valid(r, f)) return;
                            var v = f === 'desc' ? [p.desc, p.extra].filter(Boolean).join('\n\n') : p[f];
                            if (Rec.set(r, f, v, 'api')) Story.add('Late_API_Reconciliator', f, r.name, 'Recovered ' + f + ' from a delayed API payload.');
                        });
                        // KERNEL PORT: options too, when the scraper moved on before the network payload landed
                        if ((!r.options || r.options.length === 0) && p.options && p.options.length > 0) {
                            r.options = Opt.finalize(p.options, r);
                            Story.add('Late_API_Reconciliator', 'options', r.name, 'Recovered option groups from delayed API payload.');
                        }
                    });
                });
            },
            // Every AI value must be found in the item's own DOM before it is accepted
            rescue: async function(recs, ctx) {
                if (AI.mode === 'off') return;
                var todo = recs.filter(function(r) { var n = Store.nodes.get(r._key); return n && n.isConnected && Rec.missing(r).some(function(f) { return f !== 'image'; }); });
                if (!todo.length) return;
                Iris.log("[Rescue Sweep · " + AI.modelName + "]: Deep AI remediation for " + todo.length + " incomplete item(s)...", 'phase');
                var cardSel = Cfg.sel(ctx.domain, ctx.structure, 'Card');

                // GEMMA 4 FAST PATH: Batched schema-enforced rescue (4 cards per call, strict per-card DOM verification)
                // Non-AI and Gemini Nano / Bridge users skip straight to the unchanged per-field loop below.
                if (AI.tier === 'gemma4' && AI.hasSchema && todo.length >= 2) {
                    var BATCH_N = 4;
                    var batchCount = Math.ceil(todo.length / BATCH_N);
                    Con.say('ai', '🔧 REMEDIATION BATCH: ' + todo.length + ' product(s) have missing data → asking the AI in ' + batchCount + ' batch(es) of up to ' + BATCH_N);
                    for (var b = 0; b < todo.length && !Iris.stop && AI.mode !== 'off'; b += BATCH_N) {
                        var slice = todo.slice(b, b + BATCH_N);
                        var entries = [];
                        for (var k = 0; k < slice.length; k++) {
                            var rec0 = slice[k], node0 = Store.nodes.get(rec0._key);
                            if (!node0 || !node0.isConnected) continue;
                            var miss0 = Rec.missing(rec0).filter(function(f) { return f !== 'image'; });
                            if (!miss0.length) continue;
                            entries.push({ idx: k, rec: rec0, node: node0, hay: Dom.raw(node0), missing: miss0, html: Dom.prune(node0, 1100) });
                        }
                        if (!entries.length) continue;
                        var batchAns = await AI.ask('rescue_batch_' + (Math.floor(b / BATCH_N) + 1), Prompts.rescueBatch(entries), { json: true, schema: Prompts.SCHEMAS.rescueBatch, looking: 'the missing fields of ' + entries.length + ' product(s): ' + entries.map(function(e) { return String(e.rec.name).substring(0, 20); }).join(', ').substring(0, 90) });
                        var list = (batchAns && Array.isArray(batchAns.recoveries)) ? batchAns.recoveries : [];
                        for (var li = 0; li < list.length; li++) {
                            var itemAns = list[li];
                            if (!itemAns || typeof itemAns.idx !== 'number') continue;
                            var ent = entries.find(function(e) { return e.idx === itemAns.idx; });
                            if (!ent) continue;
                            var sib0 = cardSel ? Adapter.siblings(ent.node, cardSel) : [];
                            if (ent.missing.indexOf('price') > -1 && itemAns.price) {
                                var p0 = Price.parse(itemAns.price);
                                if (p0 && Price.spellings(p0.amount).some(function(sp) { return ent.hay.indexOf(sp) > -1; }) && Rec.set(ent.rec, 'price', p0.amount, 'ai')) {
                                    Story.add('Gemini_Nano_Healed', 'Price', ent.rec.name, AI.modelName + ' batched rescue recovered price ' + ent.rec.price + ' (verified in DOM).');
                                    Heal.learnFromValue(ctx, 'Price', ent.node, ent.rec.price, 'price', sib0, Verify.el.price);
                                }
                            }
                            if (ent.missing.indexOf('name') > -1 && itemAns.name) {
                                var vn = Txt.clean(itemAns.name);
                                if (vn && Txt.key(ent.hay).indexOf(Txt.key(vn).slice(0, 25)) > -1 && Rec.set(ent.rec, 'name', vn, 'ai')) {
                                    Story.add('Gemini_Nano_Healed', 'Name', ent.rec.name, AI.modelName + ' batched rescue recovered name (verified in DOM).');
                                    Heal.learnFromValue(ctx, 'Name', ent.node, vn.substring(0, 30), 'text', sib0, Verify.el.name);
                                }
                            }
                            if (ent.missing.indexOf('desc') > -1 && itemAns.desc) {
                                var vd = Txt.clean(itemAns.desc);
                                if (vd && Txt.key(ent.hay).indexOf(Txt.key(vd).slice(0, 25)) > -1 && Rec.set(ent.rec, 'desc', vd, 'ai')) {
                                    Story.add('Gemini_Nano_Healed', 'Description', ent.rec.name, AI.modelName + ' batched rescue recovered desc (verified in DOM).');
                                    Heal.learnFromValue(ctx, 'Description', ent.node, vd.substring(0, 30), 'text', sib0, Verify.el.desc);
                                }
                            }
                        }
                    }
                }

                // Standard per-field rescue loop (handles Gemini Nano / Bridge AND any remaining fields missed by a Gemma 4 batch)
                var rescueBudget = AI.tier === 'gemma4' ? 4500 : 2500;
                for (var i = 0; i < todo.length && !Iris.stop && AI.mode !== 'off'; i++) {
                    var r = todo[i], node = Store.nodes.get(r._key);
                    if (!node || !node.isConnected) continue;
                    var miss = Rec.missing(r).filter(function(f) { return f !== 'image'; });
                    if (!miss.length) continue;
                    var html = Dom.prune(node, rescueBudget), hay = Dom.raw(node);
                    var sib = cardSel ? Adapter.siblings(node, cardSel) : [];
                    for (var j = 0; j < miss.length; j++) {
                        var f = miss[j], ans = await AI.ask('rescue_' + f, Prompts.field(f, html), { item: r.name, looking: 'the missing ' + String(f).toUpperCase() });
                        if (!ans) continue;
                        if (f === 'price') {
                            var p = Price.parse(ans);
                            if (p && Price.spellings(p.amount).some(function(sp) { return hay.indexOf(sp) > -1; }) && Rec.set(r, 'price', p.amount, 'ai')) {
                                Story.add('Gemini_Nano_Healed', 'Price', r.name, AI.modelName + ' rescue sweep recovered price ' + r.price + ' (verified in DOM).');
                                Heal.learnFromValue(ctx, 'Price', node, r.price, 'price', sib, Verify.el.price);
                            }
                        } else {
                            var v = Txt.clean(ans);
                            if (v && Txt.key(hay).indexOf(Txt.key(v).slice(0, 25)) > -1 && Rec.set(r, f, v, 'ai')) {
                                Story.add('Gemini_Nano_Healed', f === 'name' ? 'Name' : 'Description', r.name, AI.modelName + ' rescue sweep recovered ' + f + ' (verified in DOM).');
                                Heal.learnFromValue(ctx, f === 'name' ? 'Name' : 'Description', node, v.substring(0, 30), 'text', sib, f === 'name' ? Verify.el.name : Verify.el.desc);
                            }
                        }
                    }
                }
            },
            categories: async function(recs, ctx) {
                // Drift guard: a category equal to the item's OWN name is a header-selector leak
                recs.forEach(function(r, i) {
                    if (i > 0 && Txt.key(r.cat) === Txt.key(r.name)) {
                        Story.add('Auto_Heal_Compliance', 'Category', r.name, 'Category equalled the item name; inherited "' + recs[i - 1].cat + '".');
                        r.cat = recs[i - 1].cat;
                    }
                });
                var general = recs.filter(function(r) { return r.cat === 'General'; }).length;
                if (recs.length < 5 || general / recs.length < IRIS.CATEGORY_COLLAPSE_RATIO) return;
                Iris.log('🧠 Category collapse detected (' + Math.round(general / recs.length * 100) + '% in General). Healing...', 'phase');
                var cardSel = Cfg.sel(ctx.domain, ctx.structure, 'Card');
                var names = new Set(recs.map(function(r) { return Txt.key(r.name); }));
                var apply = function(headSel) {
                    var n = 0;
                    recs.forEach(function(r) {
                        if (r.cat !== 'General') return;
                        var node = Store.nodes.get(r._key);
                        if (!node || !node.isConnected) return;
                        var c = Sections.categoryOf(node, { cardSel: cardSel || node.tagName.toLowerCase(), headSel: headSel, chromeSel: 'aside, nav, [role="dialog"], #iris-widget, header' });
                        if (c && !Promo.isPromo(c) && !names.has(Txt.key(c))) { r.cat = c; n++; }
                    });
                    return n;
                };
                // Deterministic first (old code went straight to AI, with a hardcoded "Glovo" writeback)
                var fixed = apply('h2, h3, [data-testid*="category"], [class*="category-title"], [class*="CategoryTitle"], [class*="section-title"]');
                if (!fixed && AI.mode !== 'off') {
                    var catBudget = AI.tier === 'gemma4' ? 5500 : 2500;
                    var ans = await AI.ask('category_selector', Prompts.categorySelector(Dom.prune(document.querySelector('main') || document.body, catBudget)), { json: true, schema: Prompts.SCHEMAS.categorySelector });
                    var sel = ans && ans.categorySelector;
                    var heads = sel ? Dom.qa(document, sel) : [];
                    var texts = new Set(heads.map(function(h) { return Txt.key(Dom.text(h)); }));
                    var overlap = heads.filter(function(h) { return names.has(Txt.key(Dom.text(h))); }).length;
                    if (texts.size >= 2 && overlap <= heads.length * 0.2) {
                        fixed = apply(sel);
                        if (fixed) { Cfg.learn(ctx.domain, ctx.structure, 'CategoryTitle', sel, { primarySelector: sel, source: 'ai_collapse' }); Heal.post(ctx.domain, ctx.structure, 'CategoryTitle', sel, { primarySelector: sel, source: 'ai_collapse', fixed: fixed }, false); }
                    } else if (sel) QA.notes.push('AI category selector rejected: ' + sel);
                }
                Story.add('Auto_Heal_Compliance', 'Category', '-', 'Category collapse: re-categorized ' + fixed + ' item(s).');
            },
            mergeByName: function(recs) {
                var m = new Map();
                recs.forEach(function(r) {
                    var k = Txt.key(r.name), ex = m.get(k);
                    if (!ex) { m.set(k, r); return; }
                    ['price', 'image', 'desc'].forEach(function(f) { if (!Rec.valid(ex, f) && Rec.valid(r, f)) { ex[f] = r[f]; ex._prov[f] = r._prov[f]; } });
                });
                return Array.from(m.values());
            }
        };

        async function preScroll() {
            Iris.log("Warming up page (Viewport synced)...", 'phase');
            Dom.qa(document, 'img').forEach(function(img) {
                img.removeAttribute('loading');
                var real = img.getAttribute('data-src') || img.getAttribute('data-lazy');
                if (real && img.src !== real) img.src = real;
            });
            var stuck = 0;
            for (var guard = 0; guard < 400 && stuck < 4; guard++) {
                var before = Crawl.position();
                Crawl.scrollBy(window.innerHeight * 0.6);
                await wait(100);
                stuck = Crawl.position() - before < 5 ? stuck + 1 : 0;
            }
            await wait(400);
            window.scrollTo(0, 0);
            Crawl.scrollers().forEach(function(d) { d.scrollTop = 0; });
            await wait(500);
        }

        // =============================================================================
        // 28. MAIN DISPATCH WITH PARACHUTE
        // =============================================================================
        try {
            await Iris.init();

            if (Prefetched.match()) {
                Con.say('warn', '🛡️ FIREWALL BYPASS · Corporate isolation (Zscaler) detected → using the pre-fetched copy of the page');
                Iris.startScrapingMode();
                await Prefetched.run();
                await Iris.finish(Store.finalize(), null, null);
                return;
            }

            var host = location.hostname.toLowerCase();
            var REG = [[Glovo, 'Glovo'], [Uber, 'Uber'], [Wolt, 'Wolt'], [Foodora, 'Foodora'], [JustEat, 'JustEatGroup'], [Bolt, 'Bolt'], [Foody, 'Foody']];
            var adapter = null, domain = 'Unknown';
            if (ChoiceQr.match()) { adapter = ChoiceQr; domain = 'ChoiceQR'; }
            else if (Woo.match()) { adapter = Woo; domain = 'WooCommerce'; }
            else REG.some(function(r) { if (r[0].match(host)) { adapter = r[0]; domain = r[1]; return true; } return false; });

            if (adapter === Bolt) { Net.install(); Ctx.set('Bolt', 'Editor'); await Bolt.run(); return; }

            Con.banner(['  IRIS SCRAPER  ·  ' + location.hostname]);
            Iris.log("Verifying Hardware Engine Connection...", 'phase', true);
            var mode = await AI.probe();
            window.IS_MULTI_AGENT_CAPABLE = mode !== 'off';
            window._irisGeminiActiveDisplayFlag = mode !== 'off' ? ("🟢 ACTIVE (" + AI.modelName + ")") : "🔴 INACTIVE";
            var aiDiagDetails = mode === 'off'
                ? "NOT FOUND (deterministic layers only)"
                : (AI.modelName + " ACTIVE (" + mode + " mode" + (AI.contextWindow ? " | contextWindow=" + AI.contextWindow : "") + (AI.hasSchema ? " | schema=ON" : "") + (AI.hasClone ? " | clone=ON" : "") + (AI.warmMs ? " | warm=" + AI.warmMs + "ms" : "") + ")");
            Iris.log(mode === 'off' ? "🔴 Local AI Engine: " + aiDiagDetails : "🟢 " + aiDiagDetails, mode === 'off' ? 'warn' : 'info', true);
            if (mode === 'off') Con.say('err', '🤖 AI ENGINE: not available → scraping with deterministic rules only (no AI checking or healing)');
            else Con.say('ok', '🤖 AI ENGINE: ' + AI.modelName + ' is READY (runs locally in this browser, nothing leaves the page)');
            Con.dbg('skip', '   🔬 debug: ' + aiDiagDetails);
            Con.step(1, 'Detect website type → ' + (adapter ? 'known platform "' + domain + '", using its dedicated scraper' : 'no known platform, using the generic scraper (the AI will learn the layout)'));

            // Traps go in BEFORE the warm-up scroll so payloads fired while scrolling are not lost
            Net.install();
            if (!adapter || adapter === Woo) Recon.installNetTap();
            var ctx = Ctx.set(adapter ? domain : Recon.hostDomain(), adapter && adapter.structure ? adapter.structure() : 'General');
            if (adapter && adapter.install) adapter.install();
            Iris.startScrapingMode();
            Ckpt.restore();
            await preScroll();
            Iris.log("Running Pre-Flight Census...", 'phase', true);
            var census = runCensus(ctx);
            Structured.census = census;
            Con.step(2, 'Pre-scan → found ' + census.size + ' product(s) on the page (used later to spot missed items)');
            Con.step(3, adapter ? 'Collect products with the ' + domain + ' scraper' : 'Learn the page layout and collect products');

            var ok = adapter ? await adapter.run(ctx) : false;
            if (!adapter || (adapter === Woo && ok === false)) {
                ctx = Ctx.set(Recon.hostDomain(), 'General');
                await Generic.run(ctx);
                census = new Set(Array.from(Store.recs.values()).map(function(r) { return r.name; }));
            }

            var recs = Store.finalize();
            // No name-based merge anymore: every card stays its own row; the user decides what is a duplicate (Index.html button).
            Con.step(4, 'Cleanup → cross-checking all ' + recs.length + ' product(s) against the page');
            Finalize.reconcile(recs);
            Con.say('info', '🧹 Cleanup · recovering any missing fields (price, name, description)');
            await Finalize.rescue(recs, ctx);
            Con.step(5, 'Cleanup → verifying categories');
            await Finalize.categories(recs, ctx);
            recs.forEach(function(r) { r.options = Opt.finalize(r.options, r); });
            var nCats = new Set(recs.map(function(r) { return r.cat; })).size;
            var nPriced = recs.filter(function(r) { return r.price; }).length, nOpts = recs.filter(function(r) { return (r.options || []).length; }).length;
            Con.closeCat();
            Con.say('phase', '✅ DONE in ' + Con.el() + ' · ' + recs.length + ' products · ' + nCats + ' categor' + (nCats === 1 ? 'y' : 'ies') + ' · ' + nPriced + ' priced · ' + nOpts + ' with options');
            Con.say('ai', AI.calls ? '🤖 AI used ' + AI.calls + ' time' + (AI.calls === 1 ? '' : 's') + ' (' + AI.modelName + ') → fixed/recovered ' + Con.fixes + ' value' + (Con.fixes === 1 ? '' : 's') + ', learned ' + QA.healed.length + ' selector' + (QA.healed.length === 1 ? '' : 's') : '🤖 AI was not needed in this run (' + (AI.mode === 'off' ? 'engine unavailable' : 'deterministic rules were enough') + ')');
            Con.say(QA.payloadMisses.length ? 'warn' : 'plain', '🔎 Items not found in the website API: ' + QA.payloadMisses.length + (QA.payloadMisses.length ? ' (read from visible page text instead)' : ''));
            Con.banner(['  RUN FINISHED · ' + recs.length + ' products ready to import']);
            await Iris.finish(recs, null, census);
        } catch (error) {
            console.error(error);
            Story.add('SYSTEM_CRASH', 'All', '-', String((error && error.message) || error));
            Ckpt.save();
            var recovered = [];
            try { recovered = Store.finalize(); } catch (e) {}
            await Iris.finish(recovered, error, null);
        }
    })();
}
