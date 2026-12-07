// ==========================================
// 🏢 MULTI-TENANT ROUTER (The Traffic Controller)
// ==========================================

function onOpen() {
  const ui = SpreadsheetApp.getUi();
  const userEmail = Session.getActiveUser().getEmail();
  
  // 🔒 SECURITY GATE: Only these emails will ever see the Admin Menu
  const admins = ["andre.homem@cognizant.com", "inesa.povar@cognizant.com", "vinesh.nair@cognizant.com"];
  
  if (admins.includes(userEmail.toLowerCase())) {
    const menu = ui.createMenu('🚀 SYSTEM ADMIN');
    
    menu.addItem('1. Install System (First Run)', 'installSystem')
        .addItem('2. Provision New User', 'provisionUserUI')
        .addItem('3. Setup Nano-AI Database', 'setupNanoDatabase')
        .addSeparator()
        .addItem('🔄 Sync Master Config to All Buffers', 'syncConfigToAll')
        .addSeparator()
        .addItem('🛑 Reset MASTER Template', 'adminResetMaster');

    menu.addToUi();
  }
}

/**
 * 🔑 BULLETPROOF MULTI-TENANT ROUTER
 * Strictly matches logged-in user without defaulting to script deployer.
 */
function getDb() {
  const masterSS = SpreadsheetApp.getActiveSpreadsheet();
  
  // 1. Direct Buffer Check: If operator is working directly inside their own Iris Buffer sheet
  if (masterSS) {
    const ssName = masterSS.getName();
    if (ssName.startsWith("Iris Buffer - ")) {
      console.log(`🟢 Direct Sheet Match: Operating inside user buffer "${ssName}" (${masterSS.getId()})`);
      return masterSS;
    }
  }

  // 2. Get Active User Email (DO NOT fallback to Effective/Deployer User)
  let activeEmail = Session.getActiveUser().getEmail();
  let userEmail = activeEmail ? activeEmail.trim().toLowerCase() : "";

  console.log(`🔍 [Router Identity Check] Active User Email: "${userEmail}"`);

  // 3. Routing Table Lookup in ADMIN_USERS
  const adminSheet = masterSS ? masterSS.getSheetByName('ADMIN_USERS') : null;
  if (!adminSheet) {
    console.warn("⚠️ ADMIN_USERS table missing. Fallback to active spreadsheet.");
    return masterSS;
  }

  // If active user email is available, search routing table
  if (userEmail) {
    const data = adminSheet.getDataRange().getValues();
    const userRow = data.find(r => String(r[0]).trim().toLowerCase() === userEmail);

    if (userRow && userRow[1]) {
      try {
        const targetSS = SpreadsheetApp.openById(String(userRow[1]).trim());
        console.log(`🟢 Router Match: Found assigned buffer "${userRow[2]}" (${userRow[1]}) for "${userEmail}"`);
        return targetSS;
      } catch (e) {
        throw new Error(`Your assigned Buffer Sheet (ID: ${userRow[1]}) could not be opened.`);
      }
    }
  }

  // 4. Fallback Guard: If active user email is blank, use active spreadsheet instead of cross-writing
  if (!userEmail) {
    console.warn("⚠️ Active user email is blank. Operating on active spreadsheet buffer.");
    return masterSS;
  }

  throw new Error(`⛔ ACCESS DENIED: User "${userEmail}" is not provisioned in ADMIN_USERS.`);
}

function showSidebar() {
  const html = HtmlService.createHtmlOutputFromFile('Sidebar')
    .setTitle('Menu Engineering Suite')
    .setWidth(450);
  SpreadsheetApp.getUi().showSidebar(html);
}

/**
 * 🛠️ NON-DESTRUCTIVE BUILDER: Preserves ADMIN_USERS & ALL PIM SHEETS
 * Creates CONFIG, Product_List, Categories, and Option_Group_with_options_list if missing.
 */
function buildFreshMirrorWorkspace(ss) {
  // 1. Ensure CONFIG exists (NEVER deleted; preserved if already present)
  let configSheet = ss.getSheetByName('CONFIG');
  if (!configSheet) {
    configSheet = ss.insertSheet('CONFIG');
    configSheet.getRange(1, 1, 4, 2).setValues([
      ['Language', 'en-US'],
      ['Market', 'GENERIC'],
      ['Case ID', ''],
      ['Provider ID', '']
    ]);
    configSheet.getRange("A1:A4").setFontWeight("bold").setBackground("#F1F5F9");
    configSheet.setColumnWidth(1, 120);
    configSheet.setColumnWidth(2, 160);
  } else if (configSheet.getLastRow() < 2) {
    configSheet.getRange(1, 1, 4, 2).setValues([
      ['Language', 'en-US'],
      ['Market', 'GENERIC'],
      ['Case ID', ''],
      ['Provider ID', '']
    ]);
    configSheet.getRange("A1:A4").setFontWeight("bold").setBackground("#F1F5F9");
  }

  // 2. Define exact CSV-mirror headers
  const pHeaders = ['SKU', 'Name en-US', 'Description en-US', 'Sub-category code', 'Provider IDs', 'Tags', 'Option groups', 'External image URL', 'Selling price'];
  const cHeaders = ['Category ID', 'Subcategory ID', 'Name en-US'];
  const oHeaders = [
    'Type: OPTION/OPTION_GROUP', 'Option SKU', 'Option Tags', 'Option Selling Price',
    'Option Group External IDs', 'Name en-US', 'Option Group External ID', 'Option Group Type',
    'Option Group Is Required', 'Option Group Min Quantity', 'Option Group Max Quantity',
    'Option Group Quantity Each', 'Option Skus'
  ];

  // 3. Create mirror sheets if missing, or ensure header row is clean
  const ensureTable = (tableName, headers) => {
    let sheet = ss.getSheetByName(tableName);
    if (!sheet) {
      sheet = ss.insertSheet(tableName);
      sheet.getRange(1, 1, 1, headers.length).setValues([headers]).setFontWeight('bold').setBackground('#E0F2FE');
      sheet.setFrozenRows(1);
      sheet.autoResizeColumns(1, headers.length);
    } else {
      sheet.clear();
      sheet.getRange(1, 1, 1, headers.length).setValues([headers]).setFontWeight('bold').setBackground('#E0F2FE');
      sheet.setFrozenRows(1);
      sheet.autoResizeColumns(1, headers.length);
    }
    return sheet;
  };

  ensureTable('Product_List', pHeaders);
  ensureTable('Categories', cHeaders);
  ensureTable('Option_Group_with_options_list', oHeaders);

  // 4. Delete ONLY obsolete legacy tabs (NEVER touches ADMIN_USERS or any PIM_ sheets)
  const obsoleteSheets = [
    '1_Products', '2_OptionGroups', '3_Options', '4_Tags', 'QA_Report', 'Source', 'Sheet1', 'temp_init'
  ];
  obsoleteSheets.forEach(name => {
    const s = ss.getSheetByName(name);
    if (s && ss.getSheets().length > 1) {
      try { ss.deleteSheet(s); } catch (e) {}
    }
  });

  // DO NOT call initPimBufferSheets(ss) here: doing so triggers a secondary wiper that removes mirror tabs.
}

/**
 * 🛠️ Backwards-compatible helper for other functions
 */
function initMirrorSheets(targetSS, market) {
  const ss = targetSS || getDb();
  buildFreshMirrorWorkspace(ss);
}

/**
 * ⚠️ USER RESET: Wipes the User's Buffer
 * Connected to the Web App "Danger Zone" button.
 */
function resetProject() {
  let ss;
  try {
    ss = getDb(); 
  } catch(e) {
    throw new Error("Could not find your project buffer to reset.");
  }

  buildFreshMirrorWorkspace(ss);
  return "✅ Your Project Buffer is ready with CONFIG, PIM sheets, and 3 Mirror Sheets.";
}

/**
 * 🛑 ADMIN RESET: Wipes and Rebuilds the MASTER Template
 * Preserves ADMIN_USERS and all PIM sheets, while ensuring CONFIG + 3 Mirror Sheets exist.
 */
function adminResetMaster() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const ui = SpreadsheetApp.getUi();
  const response = ui.alert(
    '⚠️ ADMIN WARNING ⚠️',
    `You are about to set up the MASTER TEMPLATE (ID: ${ss.getId()}).\n\n` +
    `• Preserves: ADMIN_USERS and all PIM sheets\n` +
    `• Creates/Refreshes: CONFIG, Product_List, Categories, Option_Group_with_options_list\n\nContinue?`,
    ui.ButtonSet.YES_NO
  );

  if (response !== ui.Button.YES) return;

  buildFreshMirrorWorkspace(ss);

  ui.alert("✅ Master Template Rebuilt!\n\nAll existing sheets (ADMIN_USERS & PIM) preserved.\nCONFIG, Product_List, Categories, and Option_Group_with_options_list confirmed.");
}

function getScriptUrl() {
  return ScriptApp.getService().getUrl();
}

function getHeaderLangCode(market) {
  const map = {
    'RO': 'ro-RO', 'CZ': 'cs-CZ', 'CY': 'el-GR', 'CY-EN': 'en-US',
    'SK': 'sk-SK', 'UA': 'uk-UA', 'PT': 'pt-PT', 'LV': 'lv-LV',
    'EE': 'et-EE', 'LT': 'lt-LT', 'BG': 'bg-BG', 'PL': 'pl-PL',
    'MT': 'en-US', 'KE': 'en-US', 'GH': 'en-US', 'GENERIC': 'en-US'
  };
  return map[market] || 'en-US';
}

/**
 * 📦 Include PIM Stores UI Fragment
 */
function includePimStoresHtml() {
  try {
    return HtmlService.createHtmlOutputFromFile('pim_Index').getContent();
  } catch (e) {
    return HtmlService.createHtmlOutputFromFile('pim_Index.html').getContent();
  }
}



// ==========================================
// 🌍 MARKET CONFIGURATION & SCHEMA
// ==========================================

const MARKET_CONFIG = {
  // BILINGUAL (Native + English)
  'PT': { code: 'pt-PT', hasEn: true, extra: [] },
  'AZ': { code: 'az-AZ', hasEn: true, extra: [] },
  'PL': { code: 'pl-PL', hasEn: true, extra: [] },
  'RO': { code: 'ro-RO', hasEn: true, extra: [] },
  'CZ': { code: 'cs-CZ', hasEn: true, extra: [] },
  'SK': { code: 'sk-SK', hasEn: true, extra: [] },
  'LT': { code: 'lt-LT', hasEn: true, extra: [] }, // Lithuania: No Russian
  'UA': { code: 'uk-UA', hasEn: false, extra: [] }, // UA guidelines state zero EN transformations pass allowed
  'BG': { code: 'bg-BG', hasEn: true, extra: [] },
  'CY': { code: 'el-CY', hasEn: true, extra: ['ru-RU'] }, // Cyprus: Has Russian
  'CY-EN': { code: 'en-US', hasEn: false, extra: ['el-GR', 'ru-RU'] }, // Cyprus (English): Greek + Russian
  'ES': { code: 'es-ES', hasEn: true, extra: [] },
  
  // TRILINGUAL (Native + English + Russian)
  'EE': { code: 'et-EE', hasEn: true, extra: ['ru-RU'] },
  'LV': { code: 'lv-LV', hasEn: true, extra: ['ru-RU'] }, // Latvia: Has Russian
  
  // ENGLISH ONLY
  'GH': { code: 'en-GH', hasEn: false, extra: [] },
  'KE': { code: 'en-KE', hasEn: false, extra: [] },
  'MT': { code: 'en-MT', hasEn: false, extra: [] },
  
  // FALLBACK
  'GENERIC': { code: 'en-US', hasEn: false, extra: [] }
};

/**
 * 🛠️ SCHEMA ENFORCER (Robust V2)
 */
function updateProjectMarket(newMarket) {
  const ss = getDb();
  let cSheet = ss.getSheetByName('CONFIG');
  const config = MARKET_CONFIG[newMarket] || MARKET_CONFIG['GENERIC'];
  
  if (!cSheet) {
    setupConfigSheet(ss, config.code, newMarket || 'GENERIC');
  } else {
    cSheet.getRange("B1").setValue(config.code);
    cSheet.getRange("B2").setValue(newMarket);
  }
  
  const mConfig = config;
  const marketHeaderCode = getHeaderLangCode(newMarket);
  const hasDistinctEn = mConfig.hasEn && (marketHeaderCode !== 'en-US');

  let pHeaders = ['SKU'];
  if (hasDistinctEn) pHeaders.push('Name en-US');
  pHeaders.push(`Name ${marketHeaderCode}`);
  if (mConfig.extra) mConfig.extra.forEach(lang => pHeaders.push(`Name ${lang}`));

  if (hasDistinctEn) pHeaders.push('Description en-US');
  pHeaders.push(`Description ${marketHeaderCode}`);
  if (mConfig.extra) mConfig.extra.forEach(lang => pHeaders.push(`Description ${lang}`));
  pHeaders.push('Sub-category code', 'Provider IDs', 'Tags', 'Option groups', 'External image URL', 'Selling price');

  let cHeaders = ['Category ID', 'Subcategory ID'];
  if (hasDistinctEn) cHeaders.push('Name en-US');
  cHeaders.push(`Name ${marketHeaderCode}`);
  if (mConfig.extra) mConfig.extra.forEach(lang => cHeaders.push(`Name ${lang}`));

  let oHeaders = [
    'Type: OPTION/OPTION_GROUP', 'Option SKU', 'Option Tags', 'Option Selling Price',
    'Option Group External IDs'
  ];
  if (hasDistinctEn) oHeaders.push('Name en-US');
  oHeaders.push(`Name ${marketHeaderCode}`);
  if (mConfig.extra) mConfig.extra.forEach(lang => oHeaders.push(`Name ${lang}`));
  oHeaders.push(
    'Option Group External ID', 'Option Group Type', 'Option Group Is Required',
    'Option Group Min Quantity', 'Option Group Max Quantity', 'Option Group Quantity Each', 'Option Skus'
  );

  setupSheet(ss, 'Product_List', pHeaders, false);
  setupSheet(ss, 'Categories', cHeaders, false);
  setupSheet(ss, 'Option_Group_with_options_list', oHeaders, false);

  return `✅ Re-engineered 3 Mirror tables for ${newMarket} [${config.code}]`;
}

/**
 * 📦 SMART DATA FETCH (Reads User Buffer & Config)
 */
/**
 * 🩹 AUTO-HEAL WORKSPACE DATABASE
 * Detects and automatically repairs swapped or corrupted UUID/Name columns in 2_OptionGroups and 3_Options.
 */
function healWorkspaceDatabase() {}

/**
 * 📦 SMART DATA FETCH (Updated V5.3 - Multi-Language Safe)
 * Header-first mapping with self-healing and flat extra language fields.
 */
function getAirtableData() {
  const ss = getDb();
  const cSheet = ss.getSheetByName('CONFIG');
  
  let market = 'GENERIC', langCode = 'en-US', caseId = '', providerId = '';
  if (cSheet) {
    market = String(cSheet.getRange("B2").getValue() || 'GENERIC').trim();
    langCode = String(cSheet.getRange("B1").getValue() || 'en-US').trim();
    caseId = cSheet.getRange("B3").getValue() || '';
    providerId = cSheet.getRange("B4").getValue() || '';
  }

  const mConfig = MARKET_CONFIG[market] || MARKET_CONFIG['GENERIC'];
  const marketHeaderCode = getHeaderLangCode(market);
  const hasDistinctEn = mConfig.hasEn && (marketHeaderCode !== 'en-US');
  
  try {
     updateProjectMarket(market);
  } catch(e){}

  const matchCol = (headers, target) => {
    if (!headers || !Array.isArray(headers)) return -1;
    const tgt = String(target).toLowerCase().trim();
    return headers.findIndex(h => String(h).toLowerCase().trim() === tgt);
  };

  // 1. Categories
  const catSheet = ss.getSheetByName('Categories');
  const catMap = new Map();
  if (catSheet && catSheet.getLastRow() > 1) {
    const cData = catSheet.getDataRange().getValues();
    const cH = cData.shift().map(c => String(c).trim());
    const cIdIdx = matchCol(cH, 'Category ID');
    
    let cNameIdx = matchCol(cH, `Name ${marketHeaderCode}`);
    if (cNameIdx === -1) cNameIdx = matchCol(cH, 'Name en-US');
    if (cNameIdx === -1) cNameIdx = cH.findIndex(h => h.startsWith('Name'));

    cData.forEach(row => {
      if (cIdIdx > -1 && row[cIdIdx]) {
        let catVal = cNameIdx > -1 ? String(row[cNameIdx] || '').trim() : '';
        if (!catVal) {
          const fallbackIdx = matchCol(cH, 'Name en-US');
          if (fallbackIdx > -1) catVal = String(row[fallbackIdx] || '').trim();
        }
        if (catVal) {
          catMap.set(String(row[cIdIdx]).trim(), catVal);
        }
      }
    });
  }

  // 2. Option Groups & Options
  const ogSheet = ss.getSheetByName('Option_Group_with_options_list');
  const groups = [];
  const options = [];
  const groupNameMap = new Map();
  const optNameMap = new Map();
  
  if (ogSheet && ogSheet.getLastRow() > 1) {
    const ogData = ogSheet.getDataRange().getValues();
    const h = ogData.shift().map(c => String(c).trim());

    const idxType = matchCol(h, 'Type: OPTION/OPTION_GROUP');
    const idxOptSku = matchCol(h, 'Option SKU');
    const idxOptPrice = matchCol(h, 'Option Selling Price');
    const idxOptGrpExtIds = matchCol(h, 'Option Group External IDs');
    const idxGrpExtId = matchCol(h, 'Option Group External ID');
    const idxGrpType = matchCol(h, 'Option Group Type');
    const idxGrpMin = matchCol(h, 'Option Group Min Quantity');
    const idxGrpMax = matchCol(h, 'Option Group Max Quantity');
    const idxGrpEach = matchCol(h, 'Option Group Quantity Each');
    const idxGrpOpts = matchCol(h, 'Option Skus');
    
    let idxNameMkt = matchCol(h, `Name ${marketHeaderCode}`);
    if (idxNameMkt === -1) idxNameMkt = matchCol(h, 'Name en-US');
    const idxNameEn = hasDistinctEn ? matchCol(h, 'Name en-US') : -1;
    const idxTags = matchCol(h, 'Option Tags');

    ogData.forEach((row, rIdx) => {
      const type = idxType > -1 ? String(row[idxType]).trim().toUpperCase() : '';
      let nameMkt = idxNameMkt > -1 ? String(row[idxNameMkt] || '').trim() : '';
      let nameEn = idxNameEn > -1 ? String(row[idxNameEn] || '').trim() : '';

      const extrasObj = {};
      if (mConfig.extra) {
        mConfig.extra.forEach(lang => {
          const lIdx = matchCol(h, `Name ${lang}`);
          extrasObj[lang] = { name: lIdx > -1 ? String(row[lIdx] || '').trim() : '' };
        });
      }

      // Fallback: if primary market name is empty, check Name en-US or extra languages
      if (!nameMkt) {
        const fbIdx = matchCol(h, 'Name en-US');
        if (fbIdx > -1) nameMkt = String(row[fbIdx] || '').trim();
      }
      if (!nameMkt && mConfig.extra) {
        for (let e = 0; e < mConfig.extra.length; e++) {
          const candidate = extrasObj[mConfig.extra[e]] ? extrasObj[mConfig.extra[e]].name : '';
          if (candidate) { nameMkt = candidate; break; }
        }
      }

      const nameRu = extrasObj['ru-RU'] ? extrasObj['ru-RU'].name : '';
      const nameEl = extrasObj['el-GR'] ? extrasObj['el-GR'].name : '';

      if (type === 'OPTION_GROUP') {
        const gId = String(row[idxGrpExtId] || ('GRP_' + rIdx)).trim();
        groupNameMap.set(gId, nameMkt);
        groups.push({
          group_uuid: gId,
          group_name_market: nameMkt,
          group_name_en: nameEn,
          group_name_ru: nameRu,
          group_name_elgr: nameEl,
          type: String(row[idxGrpType] || 'multiselect'),
          min: Number(row[idxGrpMin] || 0),
          max_total: Number(row[idxGrpMax] || 0),
          each_max: Number(row[idxGrpEach] || 1),
          _internal_linked_opts: String(row[idxGrpOpts] || '').split(',').map(s=>s.trim()).filter(Boolean),
          linked_options: [],
          extras: extrasObj
        });
      } else if (type === 'OPTION') {
        const oId = String(row[idxOptSku] || ('OPT_' + rIdx)).trim();
        const grpIds = String(row[idxOptGrpExtIds] || '').split(',').map(s=>s.trim()).filter(Boolean);
        optNameMap.set(oId, nameMkt);
        options.push({
          option_uuid: oId,
          sku: oId,
          option_name_market: nameMkt,
          option_name_en: nameEn,
          option_name_ru: nameRu,
          option_name_elgr: nameEl,
          price_mod: String(row[idxOptPrice] || '0'),
          tags: idxTags > -1 ? String(row[idxTags]) : '',
          _internal_linked_grps: grpIds,
          _internal_group_uuids: new Set(grpIds),
          linked_groups: [],
          extras: extrasObj
        });
      }
    });

    // Bidirectional Linking Enforcement
    groups.forEach(g => {
      g.linked_options = g._internal_linked_opts.map(id => optNameMap.get(id) || id);
      g._internal_linked_opts.forEach(optId => {
        const opt = options.find(o => o.option_uuid === optId || o.sku === optId);
        if (opt) {
          opt._internal_group_uuids.add(g.group_uuid);
          if (!opt._internal_linked_grps.includes(g.group_uuid)) opt._internal_linked_grps.push(g.group_uuid);
        }
      });
    });

    options.forEach(o => {
      o.linked_groups = o._internal_linked_grps.map(id => groupNameMap.get(id) || id);
      o._internal_linked_grps.forEach(gId => {
        const grp = groups.find(g => g.group_uuid === gId);
        if (grp) {
          if (!grp._internal_linked_opts.includes(o.option_uuid)) grp._internal_linked_opts.push(o.option_uuid);
        }
      });
    });
  }

  // 3. Products
  const pSheet = ss.getSheetByName('Product_List');
  const products = [];
  if (pSheet && pSheet.getLastRow() > 1) {
    const pData = pSheet.getDataRange().getValues();
    const h = pData.shift().map(c => String(c).trim());

    const idxSku = matchCol(h, 'SKU');
    
    let idxNameMkt = matchCol(h, `Name ${marketHeaderCode}`);
    if (idxNameMkt === -1) idxNameMkt = matchCol(h, 'Name en-US');
    const idxNameEn = hasDistinctEn ? matchCol(h, 'Name en-US') : -1;

    let idxDescMkt = matchCol(h, `Description ${marketHeaderCode}`);
    if (idxDescMkt === -1) idxDescMkt = matchCol(h, 'Description en-US');
    const idxDescEn = hasDistinctEn ? matchCol(h, 'Description en-US') : -1;

    const idxCatId = matchCol(h, 'Sub-category code');
    const idxTags = matchCol(h, 'Tags');
    const idxOptGrps = matchCol(h, 'Option groups');
    const idxImg = matchCol(h, 'External image URL');
    const idxPrice = matchCol(h, 'Selling price');

    pData.forEach((row, i) => {
      const sku = String(row[idxSku] || (i + 1)).trim();
      const catId = String(row[idxCatId] || '').trim();
      const catName = catMap.get(catId) || catId;
      const rawGrps = String(row[idxOptGrps] || '').split(',').map(s=>s.trim()).filter(Boolean);
      const groupNames = rawGrps.map(gId => groupNameMap.get(gId) || gId);

      let nameMkt = idxNameMkt > -1 ? String(row[idxNameMkt] || '').trim() : '';
      let nameEn = idxNameEn > -1 ? String(row[idxNameEn] || '').trim() : '';
      if (!nameMkt) {
        const fbIdx = matchCol(h, 'Name en-US');
        if (fbIdx > -1) nameMkt = String(row[fbIdx] || '').trim();
      }

      let descMkt = idxDescMkt > -1 ? String(row[idxDescMkt] || '').trim() : '';
      let descEn = idxDescEn > -1 ? String(row[idxDescEn] || '').trim() : '';
      if (!descMkt) {
        const fbDescIdx = matchCol(h, 'Description en-US');
        if (fbDescIdx > -1) descMkt = String(row[fbDescIdx] || '').trim();
      }

      const pExtras = {};
      if (mConfig.extra) {
        mConfig.extra.forEach(lang => {
          const nIdx = matchCol(h, `Name ${lang}`);
          const dIdx = matchCol(h, `Description ${lang}`);
          pExtras[lang] = {
            name: nIdx > -1 ? String(row[nIdx] || '').trim() : '',
            desc: dIdx > -1 ? String(row[dIdx] || '').trim() : ''
          };
        });
      }

      let imgUrl = idxImg > -1 ? String(row[idxImg] || '').trim() : '';
      products.push({
        product_uuid: sku,
        sku: sku,
        name_market: nameMkt,
        name_en: nameEn,
        name_ru: pExtras['ru-RU'] ? pExtras['ru-RU'].name : '',
        name_elgr: pExtras['el-GR'] ? pExtras['el-GR'].name : '',
        description_market: descMkt,
        description_en: descEn,
        description_ru: pExtras['ru-RU'] ? pExtras['ru-RU'].desc : '',
        description_elgr: pExtras['el-GR'] ? pExtras['el-GR'].desc : '',
        category: catName,
        tags: idxTags > -1 ? String(row[idxTags]) : '',
        option_groups: groupNames.join(', '),
        option_group_uuids: rawGrps,
        original_link: imgUrl,
        image: imgUrl ? `=IMAGE("${imgUrl}")` : '',
        price: idxPrice > -1 ? String(row[idxPrice]) : '0',
        extras: pExtras
      });
    });
  }

  return {
    config: { 
      market, 
      code: mConfig.code || langCode, 
      hasEn: mConfig.hasEn, 
      hasRu: mConfig.extra ? mConfig.extra.includes('ru-RU') : false,
      hasEl: mConfig.extra ? mConfig.extra.includes('el-GR') : false,
      caseId: String(caseId).trim(),
      providerId: String(providerId).trim()
    },
    marketRules: (typeof getMarketAuditConfig === 'function') ? getMarketAuditConfig(market) : null,
    products, 
    optionGroups: groups, 
    options,      
    tags: []
  };
}

/**
 * 🤖 AUTO TRANSLATE V6 (Mirror Schema Edition)
 * Translates directly inside Product_List, Categories, and Option_Group_with_options_list.
 */
function runAutoTranslate() {
  const ss = getDb();
  const cSheet = ss.getSheetByName('CONFIG');
  if (!cSheet) throw new Error("Config sheet missing. Please import data first.");

  const market = String(cSheet.getRange("B2").getValue()).trim();
  const mConfig = MARKET_CONFIG[market] || MARKET_CONFIG['GENERIC'];
  const sourceLangCode = String(mConfig.code || 'en-US').split('-')[0].toLowerCase();
  const marketHeaderCode = getHeaderLangCode(market);

  let totalTranslated = 0;

  const translateSheet = (sheetName, fieldBaseNames) => {
    const sheet = ss.getSheetByName(sheetName);
    if (!sheet || sheet.getLastRow() < 2) return;

    const range = sheet.getDataRange();
    const data = range.getValues();
    const headers = data[0].map(h => String(h).trim());

    fieldBaseNames.forEach(baseName => {
      // Find Source column: e.g. "Name pt-PT" or starts with "Name " and is not "Name en-US"
      let srcIdx = headers.indexOf(`${baseName} ${marketHeaderCode}`);
      if (srcIdx === -1) {
        srcIdx = headers.findIndex(h => h.startsWith(baseName) && !h.includes('en-US'));
      }
      if (srcIdx === -1) return;

      // Find Target columns: e.g. "Name en-US", "Name ru-RU", etc.
      const targets = [];
      headers.forEach((h, idx) => {
        if (idx !== srcIdx && h.startsWith(baseName)) {
          if (h.includes('en-US')) {
            targets.push({ idx: idx, lang: 'en', header: h });
          } else if (h.includes('ru-RU')) {
            targets.push({ idx: idx, lang: 'ru', header: h });
          } else if (h.includes('el-GR')) {
            targets.push({ idx: idx, lang: 'el', header: h });
          }
        }
      });

      targets.forEach(target => {
        let hasChanges = false;
        const colVals = [];

        for (let r = 1; r < data.length; r++) {
          const srcText = String(data[r][srcIdx] || '').trim();
          const curVal = String(data[r][target.idx] || '').trim();

          if (srcText && !curVal) {
            try {
              const translated = LanguageApp.translate(srcText, sourceLangCode, target.lang);
              colVals.push([translated]);
              hasChanges = true;
              totalTranslated++;
            } catch (e) {
              colVals.push([curVal]);
            }
          } else {
            colVals.push([curVal]);
          }
        }

        if (hasChanges) {
          sheet.getRange(2, target.idx + 1, colVals.length, 1).setValues(colVals);
        }
      });
    });
  };

  translateSheet('Product_List', ['Name', 'Description']);
  translateSheet('Categories', ['Name']);
  translateSheet('Option_Group_with_options_list', ['Name']);

  return `✅ Translation Complete: Translated ${totalTranslated} cell(s) for Market ${market}.`;
}
// ==========================================
// 📦 IMPORT ENGINE V4 (Relational / Deduplication)
// ==========================================

// ==========================================
// 📦 IMPORT ENGINE V5 (JSON + Telemetry + Images)
// ==========================================

/**
 * 📦 IMPORT ENGINE V5 (FIXED: Respects Market Selection & Config)
 */
/**
 * 📦 IMPORT ENGINE V5 (FIXED: Map-Based Backfill for Option Groups)
 */
/**
 * 📦 IMPORT ENGINE V5.3 (Complete & Dynamic)
 */
function processCSVImportV2(inputText, isAppend = false, selectedMarket = null, downloadImages = false, caseId = null, providerId = null) {
  const ss = getDb();

  if (!inputText || inputText.trim().length === 0) throw new Error("Input is empty!");

  // Store Case ID for later Export use
  if (caseId) {
      const cSheet = ss.getSheetByName('CONFIG');
      if (cSheet) {
          cSheet.getRange("A3").setValue("Case ID");
          cSheet.getRange("B3").setValue(caseId);
      }
  }

  // Store Provider ID for later Export use
  if (providerId) {
      const cSheet = ss.getSheetByName('CONFIG');
      if (cSheet) {
          cSheet.getRange("A4").setValue("Provider ID");
          cSheet.getRange("B4").setValue(providerId);
      }
  }

  // 1. MEMORY STORAGE (Changed Array to Map for ID lookups)
  const productMap = new Map();
  const globalGroups = new Map();
  const globalOptions = new Map();
  
  // Default to Generic if nothing else works
  let market = 'GENERIC'; 

  // 2. DETECT FORMAT (JSON vs CSV)
  let trimmedInput = inputText.trim();

  // Clean input: strip markdown code blocks if present
  if (trimmedInput.startsWith('```')) {
    trimmedInput = trimmedInput.replace(/^```(?:json|javascript|js)?/gi, '').replace(/```$/g, '').trim();
  }

  const isJson = trimmedInput.startsWith('{') || trimmedInput.startsWith('[');

  let telemetryResult = "";
  let imageResult = "";

  // 1. DETERMINE MARKET CONFIG EARLY (Crucial for correct column count)
  if (isAppend) {
      const cSheet = ss.getSheetByName('CONFIG');
      if (cSheet) market = cSheet.getRange("B2").getValue();
  } else {
      if (selectedMarket) { 
        market = selectedMarket; 
      } else if (!isJson) { 
        // For CSV, try to detect from header structure
        // This is a rough check, mainly we rely on selection for JSON
        const firstLine = trimmedInput.split('\n')[0];
        if (firstLine.includes('dish_name')) market = 'GENERIC'; 
        // Logic will refine later if headers found
      }
  }
  
  // Ensure we have a valid config for the row builder
  let conf = MARKET_CONFIG[market] || MARKET_CONFIG['GENERIC'];
  if (!isAppend) setupConfigSheet(ss, conf.code, market);
  let mConfig = MARKET_CONFIG[market] || MARKET_CONFIG['GENERIC'];

  // ================= JSON LOGIC =================
  if (isJson) {
    let jsonData;
    try {
      jsonData = JSON.parse(trimmedInput);
    } catch (e) {
      throw new Error("Invalid JSON format.");
    }

    const rawItems = jsonData.items || jsonData.products || jsonData.dishes || jsonData.menu || (Array.isArray(jsonData) ? jsonData : []);
    const sourceUrl = jsonData.sourceUrl || "unknown";
    const parseTime = jsonData.parseTime || "0";
    const scraperUser = jsonData.user || "unknown";

    // Pass the Map and mConfig for dynamic sizing
    rawItems.forEach(item => {
        parseIrisScraperJson(item, productMap, globalGroups, globalOptions, market, mConfig);
    });

    // 🧠 EXTENSION-FREE NANO_BRAIN SELF-HEAL WRITEBACK ON IMPORT
    // Commits any learned selectors or stale-selector penalties bundled by IrisLogic.gs
    // works for all users (regular GAS Index.html, IRIS_Local.html, Gemma 4, Nano, or heuristics)
    if (jsonData && jsonData.meta && Array.isArray(jsonData.meta.healWritebacks) && jsonData.meta.healWritebacks.length > 0) {
        try {
            let committedHeals = 0;
            const seenWb = new Set();
            jsonData.meta.healWritebacks.slice(0, 50).forEach(wb => {
                if (!wb || !wb.field || !wb.selector) return;
                const d = String(wb.domain || 'General').trim();
                const t = String(wb.structure || wb.typeParam || 'General').trim();
                const f = String(wb.field).trim();
                const s = String(wb.selector).trim();
                const p = !!wb.isFailurePenalty;
                const dk = d + '|' + t + '|' + f + '|' + s + '|' + (p ? 'P' : 'L');
                if (seenWb.has(dk)) return;
                seenWb.add(dk);
                try {
                    healSelector(d, t, f, s, wb.fingerprint || '{}', p);
                    committedHeals++;
                } catch (wbErr) {
                    console.warn("Nano_Brain writeback skipped for " + dk + ":", wbErr.message);
                }
            });
            if (committedHeals > 0) {
                console.log("🧠 Extension-free Nano_Brain writeback: committed " + committedHeals + " selector update(s) on import.");
            }
        } catch (brainErr) {
            console.warn("Nano_Brain import writeback skipped (non-fatal):", brainErr.message);
        }
    }

    // Telemetry
    try {
        const stats = { 
            total: rawItems.length, 
            categories: new Set(rawItems.map(i => i.cat)).size, 
            desc_count: rawItems.filter(i => i.desc && i.desc.length > 5).length, 
            price_count: rawItems.filter(i => i.price && i.price !== 'N/A').length, 
            success_img: rawItems.filter(i => i.image && i.image.length > 4).length,
            option_groups: globalGroups.size,
            unique_options: globalOptions.size
        };
        
        // CORRECTION 1: Format Date to MM/dd/yyyy HH:mm:ss
        const formattedStart = Utilities.formatDate(new Date(), Session.getScriptTimeZone(), "MM/dd/yyyy HH:mm:ss");

        // CORRECTION 2: Send formattedStart as Start Date, and an empty string "" as End Date
        sendIrisTelemetry(sourceUrl, scraperUser, parseTime, stats, caseId, formattedStart, ""); 

        // Log Case ID to Telemetry Sheet (Legacy support)
        if (caseId) {
             updateTelemetryWithCaseId(caseId);
        }
    } catch(e) {
        console.error("Telemetry Call Error:", e);
    }

    if (downloadImages) {
        try { imageResult = downloadImagesToDrive(rawItems, sourceUrl); } catch(e) { imageResult = "⚠️ Image Download Failed: " + e.message; }
    }
  }

  // ================= CSV LOGIC =================
  else {
    const csvText = inputText.replace(/^\uFEFF/, '').replace(/\r\n/g, '\n');
    const firstLine = csvText.split('\n')[0];
    const separator = (firstLine.match(/;/g) || []).length > (firstLine.match(/,/g) || []).length ? ';' : ',';
    
    let rawRows;
    try { rawRows = Utilities.parseCsv(csvText, separator); } 
    catch (e) { throw new Error(`CSV Error: ${e.message}`); }

    const map = findHeadersV3(rawRows);
    if (map.rowIdx === -1 && !map.type) throw new Error("Could not identify CSV format.");

    // Refine Market Detection for CSV
    if (!isAppend && !selectedMarket) {
        if (map.type === 'BOLT' && map.market) { 
             market = map.market; 
        } else { 
             market = detectMarketFromRows(rawRows); 
        }
        conf = MARKET_CONFIG[market] || MARKET_CONFIG['GENERIC'];
        setupConfigSheet(ss, conf.code, market);
        mConfig = MARKET_CONFIG[market] || MARKET_CONFIG['GENERIC'];
    }

    // PROCESS CSV ROWS
    if (map.type === 'BOLT') {
      for (let i = map.rowIdx + 1; i < rawRows.length; i++) {
        const row = rawRows[i];
        if (row.length < 2) continue;
        const pUUID = Utilities.getUuid();
        let pSku = map.sku > -1 ? String(row[map.sku]).trim() : "";
        if (pSku === 'null') pSku = ""; 

        const nameMkt = applyCasingRules((row[map.name_mkt] || "").trim(), market);
        const nameEn = applyCasingRules((row[map.name_en] || "").trim(), market, true);
        const descMkt = (row[map.desc_mkt] || "").trim();
        const descEn = (row[map.desc_en] || "").trim();
        const price = map.price > -1 ? parsePriceV3(row[map.price]) : 0;
        const imgUrl = map.image > -1 ? (row[map.image] || "").trim() : "";
        const imgVal = imgUrl ? `=IMAGE("${imgUrl}")` : "";
        const catMkt = map.cat_mkt > -1 ? (row[map.cat_mkt] || "").trim() : "";

        // DYNAMIC ROW CONSTRUCTION (Matching ParseJson Logic)
        let productRow = [];
        productRow.push(pUUID); // UUID
        productRow.push(pSku);  // SKU
        productRow.push(imgVal); // Image Formula
        productRow.push(price);
        productRow.push(catMkt);
        productRow.push(nameMkt); // Name Market
        
        if (mConfig.hasEn) productRow.push(nameEn);
        if (mConfig.extra) mConfig.extra.forEach(() => productRow.push('')); // Extra Names (e.g. RU)
        
        productRow.push(descMkt);
        if (mConfig.hasEn) productRow.push(descEn);
        if (mConfig.extra) mConfig.extra.forEach(() => productRow.push('')); // Extra Descs
        
        productRow.push(''); // Tags
        productRow.push(imgUrl); // Raw Link
        productRow.push(''); // Option Groups Placeholder

        productMap.set(pUUID, productRow);

        const rawModMkt = map.mod_mkt > -1 ? row[map.mod_mkt] : "";
        const rawModEn = map.mod_en > -1 ? row[map.mod_en] : "";
        if (rawModMkt || rawModEn) parseBoltModifiersRelational(rawModMkt, rawModEn, pUUID, globalGroups, globalOptions);
      }
    } else {
       // Scraper CSV Fallback
       for (let i = map.rowIdx + 1; i < rawRows.length; i++) {
        const row = rawRows[i];
        if (row.length < 2) continue;
        const dishName = applyCasingRules((row[map.dish_name] || "").trim(), market);
        if (!dishName) continue;
        const pUUID = Utilities.getUuid();
        const category = map.category > -1 ? (row[map.category] || "").trim() : "";
        const description = map.description > -1 ? (row[map.description] || "").trim() : "";
        const price = map.price > -1 ? parsePriceV3(row[map.price]) : 0;
        const sourceUrl = map.source_url > -1 ? (row[map.source_url] || "").trim() : "";
        const imgVal = sourceUrl.startsWith('http') ? `=IMAGE("${sourceUrl}")` : (map.image > -1 ? row[map.image] : "");
        
        // DYNAMIC ROW CONSTRUCTION
        let productRow = [];
        productRow.push(pUUID);
        productRow.push(''); // SKU
        productRow.push(imgVal);
        productRow.push(price);
        productRow.push(category);
        productRow.push(dishName);

        if (mConfig.hasEn) productRow.push('');
        if (mConfig.extra) mConfig.extra.forEach(() => productRow.push(''));
        
        productRow.push(description);
        if (mConfig.hasEn) productRow.push('');
        if (mConfig.extra) mConfig.extra.forEach(() => productRow.push(''));
        
        productRow.push(''); // Tags
        productRow.push(sourceUrl); // Raw Link
        productRow.push(''); // Option Groups Placeholder
        
        productMap.set(pUUID, productRow);

        if (map.json > -1 && row[map.json]) parseJsonOptionsRelational(row[map.json], pUUID, globalGroups, globalOptions);
        else if (map.readable > -1 && row[map.readable]) parseReadableOptionsRelational(row[map.readable], pUUID, globalGroups, globalOptions);
      }
    }
  }

  // --- STEP 3.5: BACKFILL OPTION GROUPS TO PRODUCTS ---
  // Save technical group UUID slugs to maintain referential integrity with the client website
  globalGroups.forEach((gData, gKey) => {
      gData.linkedProducts.forEach(pUUID => {
          if (productMap.has(pUUID)) {
              const product = productMap.get(pUUID);
              const groupSlug = gData.uuid;
              const lastIdx = product.length - 1;
              let current = product[lastIdx] ? String(product[lastIdx]) : "";
              let currentList = current ? current.split(',').map(s => s.trim()).filter(Boolean) : [];
              if (!currentList.includes(groupSlug)) {
                  currentList.push(groupSlug);
              }
              product[lastIdx] = currentList.join(',');
          }
      });
  });

  // CONVERT MAP BACK TO ARRAY FOR WRITING
  const products = Array.from(productMap.values());
  const natCode = mConfig.code; 

  // -- FETCH 3-SHEET MIRROR HEADERS --
  const { pHeaders, cHeaders, oHeaders } = getExpectedHeaders(market);

  const shouldClear = !isAppend;
  const pSheet = setupSheet(ss, 'Product_List', pHeaders, shouldClear);
  const cSheetT = setupSheet(ss, 'Categories', cHeaders, shouldClear);
  const ogSheet = setupSheet(ss, 'Option_Group_with_options_list', oHeaders, shouldClear);

  // --- 4. FORMAT FOR 3-SHEET MIRROR SCHEMA ---
  const marketHeaderCode = getHeaderLangCode(market);
  const isEnglishPrimary = (marketHeaderCode === 'en-US');

  // A. Categories (Matches exact length of cHeaders across all market configurations)
  const cRows = [];
  const categoryMap = new Map();
  products.forEach(p => {
    const catName = (p[4] || 'General').trim();
    if (!categoryMap.has(catName)) {
      const slug = generateSlugId(catName, '1');
      categoryMap.set(catName, slug);

      const cRow = new Array(cHeaders.length).fill('');
      cHeaders.forEach((h, col) => {
        if (h === 'Category ID') {
          cRow[col] = slug;
        } else if (h === `Name ${marketHeaderCode}`) {
          cRow[col] = catName;
        } else if (isEnglishPrimary && h === 'Name en-US') {
          cRow[col] = catName;
        } else {
          cRow[col] = '';
        }
      });
      cRows.push(cRow);
    }
    p[4] = categoryMap.get(catName);
  });
  if (cRows.length) cSheetT.getRange(cSheetT.getLastRow() + 1, 1, cRows.length, cRows[0].length).setValues(cRows);

  // B. Option Groups & Options
  const ogRows = [];
  
  // Options First
  globalOptions.forEach((data) => {
    const row = new Array(oHeaders.length).fill('');
    const oId = data.uuid || data.sku;
    const lGroups = Array.from(data.linkedGroups).join(',');
    
    oHeaders.forEach((h, col) => {
      if (h === 'Type: OPTION/OPTION_GROUP') row[col] = 'OPTION';
      else if (h === 'Option SKU') row[col] = oId;
      else if (h === 'Option Selling Price') row[col] = data.price;
      else if (h === 'Option Group External IDs') row[col] = lGroups;
      else if (h === `Name ${marketHeaderCode}`) row[col] = data.name;
      else if (isEnglishPrimary && h === 'Name en-US') row[col] = data.name;
      else if (h === 'Name en-US') row[col] = data.nameEn || '';
      else if (h.startsWith('Name ')) row[col] = '';
    });
    ogRows.push(row);
  });

  // Groups Second
  globalGroups.forEach((data, key) => {
    let finalNameMkt = key; 
    if (data.displayName && finalNameMkt.includes('__SIG__')) {
        finalNameMkt = String(data.displayName).split('__SIG__')[0].trim();
    }
    const finalNameEn = data.enName || '';
    const gId = data.uuid;
    
    const skusInGroup = [];
    globalOptions.forEach((o) => {
      if (o.linkedGroups && o.linkedGroups.has(gId)) {
        skusInGroup.push(o.uuid || o.sku);
      }
    });

    const row = new Array(oHeaders.length).fill('');
    oHeaders.forEach((h, col) => {
      if (h === 'Type: OPTION/OPTION_GROUP') row[col] = 'OPTION_GROUP';
      else if (h === 'Option Group External ID') row[col] = gId;
      else if (h === 'Option Group Type') row[col] = data.type || 'multiselect';
      else if (h === 'Option Group Is Required') row[col] = (Number(data.min) > 0) ? 'TRUE' : 'FALSE';
      else if (h === 'Option Group Min Quantity') row[col] = data.min || 0;
      else if (h === 'Option Group Max Quantity') row[col] = data.max_total || 0;
      else if (h === 'Option Group Quantity Each') row[col] = data.each_max || 1;
      else if (h === 'Option Skus') row[col] = skusInGroup.join(',');
      else if (h === `Name ${marketHeaderCode}`) row[col] = finalNameMkt;
      else if (isEnglishPrimary && h === 'Name en-US') row[col] = finalNameMkt;
      else if (h === 'Name en-US') row[col] = finalNameEn;
      else if (h.startsWith('Name ')) row[col] = '';
    });
    ogRows.push(row);
  });

  if (ogRows.length) ogSheet.getRange(ogSheet.getLastRow() + 1, 1, ogRows.length, ogRows[0].length).setValues(ogRows);

  // C. Products
  const pRows = products.map(p => {
    const row = new Array(pHeaders.length).fill('');

    // Dynamically calculate array indices based on how parseIrisScraperJson built p
    let descOffset = 6;
    if (mConfig.hasEn) descOffset += 1;
    if (mConfig.extra) descOffset += mConfig.extra.length;
    const idxDescMkt = descOffset;
    const idxDescEn = mConfig.hasEn ? descOffset + 1 : -1;
    const idxNameEn = mConfig.hasEn ? 6 : -1;

    pHeaders.forEach((h, col) => {
      if (h === 'SKU') {
        row[col] = p[0];
      } else if (h === 'Sub-category code') {
        row[col] = p[4];
      } else if (h === 'Selling price') {
        row[col] = p[3];
      } else if (h === 'Provider IDs') {
        row[col] = providerId || '';
      } else if (h === 'Option groups') {
        row[col] = p[p.length - 1];
      } else if (h === 'External image URL') {
        row[col] = p[p.length - 2];
      } else if (h === 'Tags') {
        row[col] = p[p.length - 3];
      }
      
      // Primary Market Name & Description
      else if (h === `Name ${marketHeaderCode}`) {
        row[col] = p[5] || '';
      } else if (h === `Description ${marketHeaderCode}`) {
        row[col] = p[idxDescMkt] || '';
      }

      // English-Primary fallback
      else if (isEnglishPrimary && h === 'Name en-US') {
        row[col] = p[5] || '';
      } else if (isEnglishPrimary && h === 'Description en-US') {
        row[col] = p[idxDescMkt] || '';
      }

      // Bilingual distinct English columns (left empty for translation unless Bolt CSV provided it)
      else if (h === 'Name en-US') {
        row[col] = (idxNameEn > -1 && p[idxNameEn]) ? p[idxNameEn] : '';
      } else if (h === 'Description en-US') {
        row[col] = (idxDescEn > -1 && p[idxDescEn]) ? p[idxDescEn] : '';
      }

      // Extra language columns
      else {
        row[col] = '';
      }
    });

    return row;
  });

  if (pRows.length) pSheet.getRange(pSheet.getLastRow() + 1, 1, pRows.length, pRows[0].length).setValues(pRows);

  return {
    success: true,
    market: market,
    natCode: natCode,
    imageResult: imageResult || "",
    summary: {
      products: products.length,
      groups: globalGroups.size,
      options: globalOptions.size
    }
  };
}

/**
 * 🛠️ BOLT MODIFIER PARSER (V6 - Fix for Newlines & Price)
 * Handles split by \r or \n to ensure options are detected.
 */
function parseBoltModifiersRelational(txtMkt, txtEn, pUUID, globalGroups, globalOptions) {
  
  // Helper to parse block
  const parseBlock = (text) => {
    if (!text) return [];
    
    // ⚠️ CRITICAL FIX: Split by ANY newline character combination (\r, \n, \r\n)
    const lines = text.split(/[\r\n]+/).map(l => l.trim()).filter(l => l);
    
    const groups = [];
    let currentGroup = null;

    lines.forEach(line => {
      // 1. Group Header: Starts with [ and NOT with -
      if (line.startsWith('[') && !line.startsWith('-')) {
        const gName = line.replace(/^\[|\]$/g, '').trim();
        currentGroup = { name: gName, options: [] };
        groups.push(currentGroup);
      } 
      // 2. Option Line: Starts with - (and we have a group to put it in)
      else if (line.startsWith('-') && currentGroup) {
        let rawLine = line.substring(1).trim(); // Remove leading "-"
        
        // A. Extract SKU
        let sku = "";
        const skuMatch = rawLine.match(/\[SKU:\s*(.*?)\]/);
        if (skuMatch) {
          const val = skuMatch[1].trim();
          if (val && val !== 'null') sku = val;
        }

        // B. Extract Price [+100.00 Kč]
        let price = 0;
        const priceMatch = rawLine.match(/\[\+([\d.,]+)\s*.*?\]/);
        if (priceMatch) {
          price = parsePriceV3(priceMatch[1]);
        }

        // C. Clean Name (Remove tags)
        let cleanName = rawLine
          .replace(/\[SKU:.*?\]/g, '') // Remove SKU tag
          .replace(/\[\+.*?\]/g, '')   // Remove Price tag
          .trim();

        if (cleanName) {
          currentGroup.options.push({ name: cleanName, sku: sku, price: price });
        }
      }
    });
    return groups;
  };

  const mktGroups = parseBlock(txtMkt);
  const enGroups = parseBlock(txtEn);

  // Link and Deduplicate
  mktGroups.forEach((gMkt, i) => {
    const gEn = enGroups[i] || {};
    const gNameMkt = gMkt.name;
    const gNameEn = gEn.name || '';

    // Group Key
    const gKey = gNameEn ? `${gNameMkt}|||${gNameEn}` : gNameMkt;

    let gUUID;
    if (globalGroups.has(gKey)) {
      const obj = globalGroups.get(gKey);
      obj.linkedProducts.add(pUUID);
      gUUID = obj.uuid;
      if (!obj.enName && gNameEn) obj.enName = gNameEn;
    } else {
      gUUID = generateSlugId(gNameMkt, '1');
      globalGroups.set(gKey, { 
        uuid: gUUID, 
        linkedProducts: new Set([pUUID]),
        enName: gNameEn 
      });
    }

    // Process Options
    gMkt.options.forEach((optObj, j) => {
      const oNameMkt = optObj.name;
      const oSku = optObj.sku;
      const oPrice = optObj.price; 
      
      const oNameEn = (gEn.options && gEn.options[j]) ? gEn.options[j].name : '';

      // Option Key: Name + Price
      const oKey = `${oNameMkt}__${oPrice}`;
      const optSlugId = generateSlugId(oNameMkt, String(oPrice).replace('.', '_'));

      if (globalOptions.has(oKey)) {
        const obj = globalOptions.get(oKey);
        obj.linkedGroups.add(gUUID);
        if (!obj.nameEn && oNameEn) obj.nameEn = oNameEn;
        if (!obj.sku && oSku) obj.sku = oSku;
      } else {
        globalOptions.set(oKey, {
          uuid: optSlugId,
          sku: oSku,
          name: oNameMkt,
          nameEn: oNameEn,
          price: oPrice,
          linkedGroups: new Set([gUUID])
        });
      }
    });
  });
}

// ==========================================
// 🛠️ RELATIONAL PARSERS (Deduplication Logic)
// ==========================================

function parseJsonOptionsRelational(rawJson, pUUID, globalGroups, globalOptions) {
    if (!rawJson || rawJson.length < 5) return false;
    try {
        let clean = rawJson;
        if (clean.startsWith('"') && clean.endsWith('"')) clean = clean.slice(1, -1);
        clean = clean.replace(/""/g, '"');
        
        const options = JSON.parse(clean);
        if (!Array.isArray(options)) return false;

        options.forEach(opt => {
            const oName = (opt.name || "").trim();
            if (!oName || oName === "Unknown") return;

            const gName = (opt.group || "General Modifiers").trim();
            const price = parsePriceV3(String(opt.price || "0"));

            // 1. HANDLE GROUP (Many-to-Many)
            // 🛡️ UNIVERSAL FIX: Extract unique context signature signature for relation mapping
            const gSig = opt.group_content_signature || "";
            const uniqueGroupKey = gSig ? `${gName}__SIG__${gSig}` : gName;

            let gUUID;
            if (globalGroups.has(uniqueGroupKey)) {
                const gObj = globalGroups.get(uniqueGroupKey);
                gObj.linkedProducts.add(pUUID);
                gUUID = gObj.uuid;
            } else {
                gUUID = generateSlugId(uniqueGroupKey, '1');
                globalGroups.set(uniqueGroupKey, { uuid: gUUID, linkedProducts: new Set([pUUID]), displayName: uniqueGroupKey });
            }

            // 2. HANDLE OPTION (Many-to-Many)
            // Composite Key: Name + Price (Because "Cheese 1.00" is diff from "Cheese 2.00")
            const oKey = `${oName}|${price}`;
            
            const optSlugId = generateSlugId(oName, String(price).replace('.', '_'));

            if (globalOptions.has(oKey)) {
                // Existing Option: Link to current Group
                const oObj = globalOptions.get(oKey);
                oObj.linkedGroups.add(gUUID);
            } else {
                // New Option
                globalOptions.set(oKey, { 
                    uuid: optSlugId, 
                    name: oName, 
                    price: price, 
                    linkedGroups: new Set([gUUID]) 
                });
            }
        });
        return true;
    } catch (e) { return false; }
}

function parseReadableOptionsRelational(text, pUUID, globalGroups, globalOptions) {
    if (!text || !text.includes('[')) return;
    const parts = text.split('||');
    
    parts.forEach(part => {
        const match = part.match(/^\s*\[(.*?)\]:\s*(.*)/);
        if (match) {
            const gName = match[1].trim();
            const content = match[2].trim();
            
            // 1. Group Logic
// 🛡️ UNIVERSAL ID FIX: Extract unique context signature for relation mapping
const gSig = ""; 
const uniqueGroupKey = gName;

            let gUUID;
            if (globalGroups.has(uniqueGroupKey)) {
                const gObj = globalGroups.get(uniqueGroupKey);
                gObj.linkedProducts.add(pUUID);
                gUUID = gObj.uuid;
            } else {
                // 🛡️ UNIVERSAL ID FIX: Generate slug via key instead of raw text name
                gUUID = generateSlugId(uniqueGroupKey, '1');
                globalGroups.set(uniqueGroupKey, { uuid: gUUID, linkedProducts: new Set([pUUID]), displayName: uniqueGroupKey });
            }

            // 2. Option Logic
            const opts = content.split(',');
            opts.forEach(raw => {
                let name = raw.trim();
                if (!name || name === 'Unknown') return;

                let price = 0;
                const pMatch = name.match(/\(\s*\(\+(.*?)\s*€\)\s*\)$/);
                if (pMatch) {
                    price = parsePriceV3(pMatch[1]);
                    name = name.replace(pMatch[0], '').trim();
                }

                const oKey = `${name}|${price}`;
                const optSlugId = generateSlugId(name, String(price).replace('.', '_'));

                if (globalOptions.has(oKey)) {
                    globalOptions.get(oKey).linkedGroups.add(gUUID);
                } else {
                    globalOptions.set(oKey, { 
                        uuid: optSlugId, 
                        name: name, 
                        price: price, 
                        linkedGroups: new Set([gUUID]) 
                    });
                }
            });
        }
    });
}

// ==========================================
// 🛠️ PARSING HELPERS (V3)
// ==========================================

/**
 * 🛠️ PARSING HELPERS (Stable V3 - Reverted Aggressive Remapping)
 * correctly identifies headers without forcing interleaved logic.
 */
function findHeadersV3(rows) {
  if (rows.length > 0) {
    const r0 = rows[0].map(c => String(c).toLowerCase().trim());
    
    if (r0.includes('sku') && r0.some(h => h.includes('name ['))) {
      
      // 1. Find Header Positions
      let nameMktIdx = r0.findIndex(h => h.startsWith('name [') && !h.includes('en-us'));
      let nameEnIdx = r0.findIndex(h => h.includes('name [en-us]'));
      
      // 2. Extract Market Code
      let detectedMarket = 'GENERIC';
      if (nameMktIdx > -1) {
        const match = rows[0][nameMktIdx].match(/\[[a-z]{2}-([a-z]{2})\]/i);
        if (match) detectedMarket = match[1].toUpperCase();
      }

      // 3. STANDARD MAPPING (Trust Headers)
      // We removed the "isHeadersGrouped" logic which was causing the data shift.
      let descMkt = r0.findIndex(h => h.startsWith('desc [') && !h.includes('en-us'));
      let catMkt  = r0.findIndex(h => h.startsWith('category [') && !h.includes('en-us'));
      let modMkt  = r0.findIndex(h => h.startsWith('modifiers [') && !h.includes('en-us'));
      
      let descEn = r0.findIndex(h => h.includes('desc [en-us]'));
      let catEn  = r0.findIndex(h => h.includes('category [en-us]'));
      let modEn  = r0.findIndex(h => h.includes('modifiers [en-us]'));

      return {
        type: 'BOLT',
        rowIdx: 0,
        market: detectedMarket,
        sku: r0.indexOf('sku'),
        image: r0.findIndex(c => c.includes('image')),
        price: r0.indexOf('price'),
        // Mapped Indices
        name_mkt: nameMktIdx,
        desc_mkt: descMkt,
        cat_mkt:  catMkt,
        mod_mkt:  modMkt,
        name_en:  nameEnIdx,
        desc_en:  descEn,
        cat_en:   catEn,
        mod_en:   modEn
      };
    }
  }

  // Fallback for Scraper / Simple CSV
  for (let i = 0; i < Math.min(rows.length, 5); i++) {
    const r = rows[i].map(c => String(c).toLowerCase().trim());
    if (r.includes('dish_name') || r.includes('name')) {
      return {
        type: 'SCRAPER',
        rowIdx: i,
        dish_name: r.indexOf('dish_name') > -1 ? r.indexOf('dish_name') : r.indexOf('name'),
        category: r.indexOf('category'),
        description: r.indexOf('description'),
        price: r.findIndex(c => c.includes('price') || c.includes('amount') || c.includes('raw')),
        image: r.findIndex(c => c.includes('image') || c.includes('img')),
        source_url: r.findIndex(c => c.includes('source') || c.includes('url')),
        json: r.findIndex(c => c.includes('json') || c.includes('options_data')),
        readable: r.findIndex(c => c.includes('readable') || c.includes('text'))
      };
    }
  }
  return { rowIdx: -1 };
}


function parseJsonOptions(rawJson, pUUID, gData, oData) {
    if (!rawJson || rawJson.length < 5) return false;
    
    try {
        // 1. Sanitize: Fix CSV double-escape artifacts (""key"")
        let clean = rawJson;
        // If wrapped in quotes, strip them (CSV parser usually does this, but just in case)
        if (clean.startsWith('"') && clean.endsWith('"')) clean = clean.slice(1, -1);
        // Replace "" with "
        clean = clean.replace(/""/g, '"');
        
        const options = JSON.parse(clean);
        if (!Array.isArray(options)) return false;

        const groupMap = new Map(); // Track groups for this product

        options.forEach(opt => {
            const oName = (opt.name || "").trim();
            if (!oName || oName === "Unknown") return; // Filter junk

            const gName = (opt.group || "Modifiers").trim();
            const price = parsePriceV3(String(opt.price || "0"));

            // Get/Create Group
            let gUUID;
            if (groupMap.has(gName)) {
                gUUID = groupMap.get(gName);
            } else {
                gUUID = Utilities.getUuid();
                groupMap.set(gName, gUUID);
                // [G_UUID, P_UUID, Type, Min, Max, EachMax, Name(Mkt), Name(En)]
                gData.push([gUUID, pUUID, 'Checkbox', 0, 0, 0, gName, '']);
            }

            // [O_UUID, G_UUID, Name(Mkt), Name(En), Price, Tags]
            oData.push([Utilities.getUuid(), gUUID, oName, '', price, '']);
        });
        return true;
    } catch (e) {
        return false;
    }
}

function parseReadableOptions(text, pUUID, gData, oData) {
    if (!text || !text.includes('[')) return;

    const parts = text.split('||'); // Split groups
    
    parts.forEach(part => {
        // Regex: [Group Name]: Option1, Option2...
        const match = part.match(/^\s*\[(.*?)\]:\s*(.*)/);
        if (match) {
            const gName = match[1].trim();
            const content = match[2].trim();
            
            const gUUID = Utilities.getUuid();
            // [G_UUID, P_UUID, Type, Min, Max, EachMax, Name(Mkt), Name(En)]
            gData.push([gUUID, pUUID, 'Checkbox', 0, 0, 0, gName, '']);

            // Split options by comma
            const opts = content.split(',');
            opts.forEach(raw => {
                let name = raw.trim();
                if (!name || name === 'Unknown') return;

                // Extract Price: "Cheese ( (+1.00 €))"
                let price = 0;
                const pMatch = name.match(/\(\s*\(\+(.*?)\s*€\)\s*\)$/);
                if (pMatch) {
                    price = parsePriceV3(pMatch[1]);
                    name = name.replace(pMatch[0], '').trim();
                }

                // [O_UUID, G_UUID, Name(Mkt), Name(En), Price, Tags]
                oData.push([Utilities.getUuid(), gUUID, name, '', price, '']);
            });
        }
    });
}

function parsePriceV3(str) {
    if (!str && str !== 0) return "0";
    let clean = String(str).replace(/[^\d.,-]/g, '');
    if (!clean) return "0";
    clean = clean.replace(',', '.');
    let num = parseFloat(clean);
    if (isNaN(num)) return "0";
    
    // Trims trailing zeros: 12.00 -> 12 | 12.50 -> 12.5 | 12.55 -> 12.55
    return Number(num.toFixed(2)).toString();
}

function detectMarketFromRows(rows) {
    // Check first 10 rows for language characters
    const text = rows.slice(0, 10).map(r => r.join('')).join('');
    if (/[ãõéêç]/.test(text)) return 'PT';
    if (/[łźżśąę]/.test(text)) return 'PL';
    if (/[ăâțșî]/.test(text)) return 'RO';
    return 'GENERIC';
}

// ==========================================
// LANGUAGE & QA
// ==========================================

function detectLanguage(rows, map) {
  let productSample = "";
  let optionGroupSample = "";

  // Check first 30 data rows to build samples
  for (let i = map.rowIdx + 1; i < Math.min(rows.length, map.rowIdx + 31); i++) {
    productSample += (rows[i][map.dish_name] || "") + " " + (rows[i][map.description] || "") + " ";

    const optionsJson = (rows[i][map.options_json] || "").trim();
    if (optionsJson) {
      try {
        const options = JSON.parse(optionsJson);
        if (Array.isArray(options)) {
          options.forEach(opt => {
            if (opt.group) {
              optionGroupSample += opt.group + " ";
            }
          });
        }
      } catch (e) {
        // Ignore JSON parsing errors during language detection
      }
    }
  }

  // Prioritize option group names for detection if available
  const textToTest = (optionGroupSample.trim().length > 0 ? optionGroupSample : productSample).toLowerCase();
  
  // 1. Lithuanian (Check first!)
  // Unique chars: ė, į, ų, ū. Also check for 'y' combined with other common endings if needed, but these 4 are strong indicators.
  if (/[ėįųū]/.test(textToTest)) return { lang: 'lt', market: 'LT' }; 

  // 2. Portuguese
  if (/[ãõéêçà]/.test(textToTest)) return { lang: 'pt', market: 'PT' }; 

  // 3. Polish
  // Only checks for ą/ę if it failed the Lithuanian check above.
  // Added 'ł', 'ź', 'ż', 'ś' which are uniquely Polish.
  if (/[łźżśąę]/.test(textToTest)) return { lang: 'pl', market: 'PL' }; 

  // 4. Romanian
  if (/[ăâțșî]/.test(textToTest)) return { lang: 'ro', market: 'RO' }; 

  // 5. Czech (Check for ř specifically as it is unique to Czech vs Slovak)
  if (/[ř]/.test(textToTest)) return { lang: 'cs', market: 'CZ' };
  
  // 6. Slovak (ľ, ť, ň, ô are strong indicators)
  if (/[ľťňô]/.test(textToTest)) return { lang: 'sk', market: 'SK' };
  
  // 7. Czech/Slovak shared (if specific chars missing, guess CZ based on š, č, ž)
  if (/[čšž]/.test(textToTest)) return { lang: 'cs', market: 'CZ' };

  return { lang: 'en', market: 'GENERIC' };
}

/**
 * 🕵️‍♀️ QUALITY ASSURANCE ENGINE V6 (Native 3-Sheet Mirror Edition)
 * Audits Product_List and Option_Group_with_options_list directly.
 */
function runQualityCheck() {
  const ss = getDb();
  const pSheet = ss.getSheetByName('Product_List');
  const ogSheet = ss.getSheetByName('Option_Group_with_options_list');
  const cSheet = ss.getSheetByName('CONFIG');

  if (!pSheet || !ogSheet) throw new Error("Missing 3-Sheet tables. Please import data first.");

  const market = (cSheet ? cSheet.getRange("B2").getValue() || 'GENERIC' : 'GENERIC').toUpperCase();
  const sentenceCaseMarkets = ['LT', 'RU', 'SK', 'PL', 'EE', 'UA', 'BG', 'CZ'];
  const isSentenceCase = sentenceCaseMarkets.includes(market);

  const issues = [];

  // ============================================================
  // 1️⃣ AUDIT Product_List
  // ============================================================
  if (pSheet.getLastRow() > 1) {
    const pData = pSheet.getDataRange().getValues();
    const pH = pData[0];
    const skuIdx = pH.indexOf('SKU');
    const nameIdx = pH.findIndex(h => String(h).startsWith('Name') && !String(h).includes('en-US'));
    const nameEnIdx = pH.indexOf('Name en-US');
    const descIdx = pH.findIndex(h => String(h).startsWith('Description') && !String(h).includes('en-US'));
    const tagsIdx = pH.indexOf('Tags');
    const priceIdx = pH.indexOf('Selling price');

    for (let i = 1; i < pData.length; i++) {
      const row = pData[i];
      const uuid = row[skuIdx];
      const name = nameIdx > -1 ? String(row[nameIdx]).trim() : "";
      const nameEn = nameEnIdx > -1 ? String(row[nameEnIdx]).trim() : "";
      const desc = descIdx > -1 ? String(row[descIdx]).trim() : "";
      const tags = tagsIdx > -1 ? String(row[tagsIdx]).toLowerCase() : "";
      const price = priceIdx > -1 ? Number(row[priceIdx]) : 0;
      const rowNum = i + 1; // 1-based sheet row index

      // Identical Name & Description
      if (name && desc && name.toLowerCase() === desc.toLowerCase()) {
        issues.push({ uuid, sheet: 'Product_List', row: rowNum, col: descIdx + 1, type: 'Content', msg: `[Products] Name and Description are identical for "${name}"`, fix: 'clear_desc' });
      }

      // Native Name Casing
      if (name) {
        if (isSentenceCase) {
          if (name[0] !== name[0].toUpperCase()) {
            issues.push({ uuid, sheet: 'Product_List', row: rowNum, col: nameIdx + 1, type: 'Casing', msg: `[Products] "${name}" should start with uppercase`, fix: 'sentence_case', val: name });
          }
        } else {
          const titleCased = toTitleCase(name);
          if (name !== titleCased) {
            issues.push({ uuid, sheet: 'Product_List', row: rowNum, col: nameIdx + 1, type: 'Casing', msg: `[Products] "${name}" should be Title Case`, fix: 'title_case', val: name });
          }
        }
      }

      // English Name Casing
      if (nameEn) {
        const titleCasedEn = toTitleCase(nameEn);
        if (nameEn !== titleCasedEn) {
          issues.push({ uuid, sheet: 'Product_List', row: rowNum, col: nameEnIdx + 1, type: 'Casing', msg: `[Products EN] "${nameEn}" should be Title Case`, fix: 'title_case', val: nameEn });
        }
      }

      // Alcohol Tagging
      const alcoTerms = ['alcohol', 'vol.', 'beer', 'wine', 'vodka', 'pivo', 'wino', 'vinho', '%', 'алкоголь', 'вино', 'бира'];
      const isAlco = alcoTerms.some(t => name.toLowerCase().includes(t) || desc.toLowerCase().includes(t)) && !name.toLowerCase().includes('free') && !desc.toLowerCase().includes('alcohol-free');
      if (isAlco && tagsIdx > -1 && !tags.includes('alco')) {
        issues.push({ uuid, sheet: 'Product_List', row: rowNum, col: tagsIdx + 1, type: 'Tag', msg: `[Products] Alcohol detected in "${name}", missing "alco" tag`, fix: 'add_tag', val: 'alco' });
      }

      // Zero or missing price
      if (isNaN(price) || price <= 0) {
        issues.push({ uuid, sheet: 'Product_List', row: rowNum, col: priceIdx + 1, type: 'Validation', msg: `[Products] "${name}" has zero or missing price`, fix: 'manual' });
      }
    }
  }

  // ============================================================
  // 2️⃣ AUDIT Option_Group_with_options_list
  // ============================================================
  if (ogSheet.getLastRow() > 1) {
    const ogData = ogSheet.getDataRange().getValues();
    const ogH = ogData[0];
    const typeIdx = ogH.indexOf('Type: OPTION/OPTION_GROUP');
    const optSkuIdx = ogH.indexOf('Option SKU');
    const grpExtIdIdx = ogH.indexOf('Option Group External ID');
    const nameIdx = ogH.findIndex(h => String(h).startsWith('Name') && !String(h).includes('en-US'));
    const nameEnIdx = ogH.indexOf('Name en-US');
    const optPriceIdx = ogH.indexOf('Option Selling Price');
    const grpOptsIdx = ogH.indexOf('Option Skus');
    const optGrpIdsIdx = ogH.indexOf('Option Group External IDs');
    const grpMinIdx = ogH.indexOf('Option Group Min Quantity');
    const grpMaxIdx = ogH.indexOf('Option Group Max Quantity');

    for (let i = 1; i < ogData.length; i++) {
      const row = ogData[i];
      const type = String(row[typeIdx]).trim();
      const rowNum = i + 1;
      const name = nameIdx > -1 ? String(row[nameIdx]).trim() : "";
      const nameEn = nameEnIdx > -1 ? String(row[nameEnIdx]).trim() : "";

      if (type === 'OPTION_GROUP') {
        const uuid = row[grpExtIdIdx];
        const skus = grpOptsIdx > -1 ? String(row[grpOptsIdx]).trim() : "";
        const minVal = grpMinIdx > -1 ? Number(row[grpMinIdx]) : 0;
        const maxVal = grpMaxIdx > -1 ? Number(row[grpMaxIdx]) : 0;

        if (!skus) {
          issues.push({ uuid, sheet: 'Option_Group_with_options_list', row: rowNum, col: grpOptsIdx + 1, type: 'Orphan', msg: `[Groups] Group "${name || uuid}" has no options attached`, fix: 'manual' });
        }
        if (maxVal > 0 && minVal > maxVal) {
          issues.push({ uuid, sheet: 'Option_Group_with_options_list', row: rowNum, col: grpMinIdx + 1, type: 'Validation', msg: `[Groups] "${name}" Min (${minVal}) exceeds Max (${maxVal})`, fix: 'manual' });
        }
        if (name && !isSentenceCase && name !== toTitleCase(name)) {
          issues.push({ uuid, sheet: 'Option_Group_with_options_list', row: rowNum, col: nameIdx + 1, type: 'Casing', msg: `[Groups] "${name}" should be Title Case`, fix: 'title_case', val: name });
        }
      } else if (type === 'OPTION') {
        const uuid = row[optSkuIdx];
        const grpIds = optGrpIdsIdx > -1 ? String(row[optGrpIdsIdx]).trim() : "";
        const price = optPriceIdx > -1 ? Number(row[optPriceIdx]) : 0;

        if (!grpIds) {
          issues.push({ uuid, sheet: 'Option_Group_with_options_list', row: rowNum, col: optGrpIdsIdx + 1, type: 'Orphan', msg: `[Options] Option "${name || uuid}" is not linked to any group`, fix: 'manual' });
        }
        if (price < 0) {
          issues.push({ uuid, sheet: 'Option_Group_with_options_list', row: rowNum, col: optPriceIdx + 1, type: 'Validation', msg: `[Options] "${name}" has negative price`, fix: 'manual' });
        }
        if (name && !isSentenceCase && name !== toTitleCase(name)) {
          issues.push({ uuid, sheet: 'Option_Group_with_options_list', row: rowNum, col: nameIdx + 1, type: 'Casing', msg: `[Options] "${name}" should be Title Case`, fix: 'title_case', val: name });
        }
      }
    }
  }

  // ============================================================
  // 3️⃣ AUDIT VULGAR / FORBIDDEN WORDS (Spider Integration)
  // ============================================================
  try {
    const vulgarList = getVulgarWordsDictionary(market);
    if (vulgarList && vulgarList.length > 0) {
      const checkTextForVulgarities = (text) => {
        if (!text) return null;
        const str = String(text);
        for (const item of vulgarList) {
          const w = (typeof item === 'object' && item.word ? item.word : String(item)).trim();
          if (!w) continue;
          const escaped = w.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
          const regex = new RegExp('(^|[^\\p{L}\\p{N}])' + escaped + '([^\\p{L}\\p{N}]|$)', 'iu');
          if (regex.test(str)) {
            return w;
          }
        }
        return null;
      };

      // Check Products
      if (pSheet.getLastRow() > 1) {
        const pData = pSheet.getDataRange().getValues();
        const pHeaders = pData[0].map(h => String(h).toLowerCase().trim());
        const pUUIDIdx = pHeaders.findIndex(h => h.includes('sku'));
        for (let i = 1; i < pData.length; i++) {
          const row = pData[i];
          const uuid = row[pUUIDIdx];
          const rowNum = i + 1;
          for (let c = 0; c < row.length; c++) {
            const h = pHeaders[c];
            if (h.includes('name') || h.includes('desc') || h.includes('cat') || h.includes('tags')) {
              const cellVal = String(row[c] || '').trim();
              const matchedWord = checkTextForVulgarities(cellVal);
              if (matchedWord) {
                issues.push({
                  uuid: uuid,
                  sheet: 'Product_List',
                  row: rowNum,
                  col: c + 1,
                  type: 'Vulgarity',
                  msg: `[Products] Vulgar word "${matchedWord}" detected in "${cellVal}"`,
                  fix: 'edit_cell',
                  val: cellVal,
                  word: matchedWord
                });
              }
            }
          }
        }
      }

      // Check Option Groups and Options
      if (ogSheet.getLastRow() > 1) {
        const ogData = ogSheet.getDataRange().getValues();
        const ogHeaders = ogData[0].map(h => String(h).toLowerCase().trim());
        const typeIdx = ogHeaders.indexOf('type: option/option_group');
        const optSkuIdx = ogHeaders.indexOf('option sku');
        const grpExtIdIdx = ogHeaders.indexOf('option group external id');
        for (let i = 1; i < ogData.length; i++) {
          const row = ogData[i];
          const rowType = String(row[typeIdx]).trim();
          const uuid = rowType === 'OPTION_GROUP' ? row[grpExtIdIdx] : row[optSkuIdx];
          const rowNum = i + 1;
          for (let c = 0; c < row.length; c++) {
            const h = ogHeaders[c];
            if (h.includes('name')) {
              const cellVal = String(row[c] || '').trim();
              const matchedWord = checkTextForVulgarities(cellVal);
              if (matchedWord) {
                issues.push({
                  uuid: uuid,
                  sheet: 'Option_Group_with_options_list',
                  row: rowNum,
                  col: c + 1,
                  type: 'Vulgarity',
                  msg: `[${rowType === 'OPTION_GROUP' ? 'Groups' : 'Options'}] Vulgar word "${matchedWord}" detected in "${cellVal}"`,
                  fix: 'edit_cell',
                  val: cellVal,
                  word: matchedWord
                });
              }
            }
          }
        }
      }
    }
  } catch (vErr) {
    console.warn("Vulgar words audit pass error:", vErr);
  }

  return { issues, stats: { count: issues.length } };
}

/**
 * 🕵️‍♀️ DUPLICATE CHECKER V6 (Mirror Schema Edition)
 */
function findDuplicates() {
  const ss = getDb();
  const duplicates = [];

  // 1. Check Product_List Duplicates
  const pSheet = ss.getSheetByName('Product_List');
  if (pSheet && pSheet.getLastRow() > 1) {
    const pData = pSheet.getDataRange().getValues();
    const pH = pData[0];
    const nameIdx = pH.findIndex(h => String(h).startsWith('Name') && !String(h).includes('en-US'));
    const skuIdx = pH.indexOf('SKU');

    const seen = new Map();
    for (let i = 1; i < pData.length; i++) {
      const val = String(pData[i][nameIdx] || '').trim();
      const uuid = pData[i][skuIdx];
      if (val) {
        if (!seen.has(val)) seen.set(val, []);
        seen.get(val).push({ rowIndex: i + 1, uuid, name: val });
      }
    }
    seen.forEach(list => {
      if (list.length > 1) {
        const orig = list[0].rowIndex;
        list.forEach(item => {
          duplicates.push({
            sheet: 'Product_List',
            row: item.rowIndex,
            uuid: item.uuid,
            name: item.name,
            originalRow: orig
          });
        });
      }
    });
  }

  // 2. Check Option_Group_with_options_list Duplicates
  const ogSheet = ss.getSheetByName('Option_Group_with_options_list');
  if (ogSheet && ogSheet.getLastRow() > 1) {
    const ogData = ogSheet.getDataRange().getValues();
    const ogH = ogData[0];
    const typeIdx = ogH.indexOf('Type: OPTION/OPTION_GROUP');
    const nameIdx = ogH.findIndex(h => String(h).startsWith('Name') && !String(h).includes('en-US'));
    const optSkuIdx = ogH.indexOf('Option SKU');
    const grpExtIdIdx = ogH.indexOf('Option Group External ID');
    const priceIdx = ogH.indexOf('Option Selling Price');

    const seenOpts = new Map();
    const seenGrps = new Map();

    for (let i = 1; i < ogData.length; i++) {
      const type = String(ogData[i][typeIdx]).trim();
      const name = String(ogData[i][nameIdx] || '').trim();

      if (type === 'OPTION' && name) {
        const price = parsePriceV3(ogData[i][priceIdx]);
        const key = name + '|||' + price;
        const uuid = ogData[i][optSkuIdx];
        if (!seenOpts.has(key)) seenOpts.set(key, []);
        seenOpts.get(key).push({ rowIndex: i + 1, uuid, name });
      } else if (type === 'OPTION_GROUP' && name) {
        const uuid = ogData[i][grpExtIdIdx];
        if (!seenGrps.has(name)) seenGrps.set(name, []);
        seenGrps.get(name).push({ rowIndex: i + 1, uuid, name });
      }
    }

    seenOpts.forEach(list => {
      if (list.length > 1) {
        const orig = list[0].rowIndex;
        list.forEach(item => duplicates.push({ sheet: 'Option_Group_with_options_list', row: item.rowIndex, uuid: item.uuid, name: item.name, originalRow: orig }));
      }
    });

    seenGrps.forEach(list => {
      if (list.length > 1) {
        const orig = list[0].rowIndex;
        list.forEach(item => duplicates.push({ sheet: 'Option_Group_with_options_list', row: item.rowIndex, uuid: item.uuid, name: item.name, originalRow: orig }));
      }
    });
  }

  return duplicates;
}

function applySingleFix(jsonIssue) {
  return applyFixes('[' + jsonIssue + ']');
}

function applyFixes(jsonIssues) {
  const issues = JSON.parse(jsonIssues);
  const ss = getDb();
  let appliedCount = 0;
  const cfgSheetOnce = ss.getSheetByName('CONFIG');
  const cachedMarket = cfgSheetOnce ? String(cfgSheetOnce.getRange("B2").getValue() || 'GENERIC').trim() : 'GENERIC';
  const cachedMCode = getHeaderLangCode(cachedMarket);
  const sheetLookupCache = {};

  const getSheetLookup = (sheetName, sheetObj) => {
    if (sheetLookupCache[sheetName]) return sheetLookupCache[sheetName];
    const data = sheetObj.getDataRange().getValues();
    const h = data.length ? data[0].map(x => String(x).trim()) : [];
    const skuIdx = h.indexOf('SKU');
    const grpIdx = h.indexOf('Option Group External ID');
    const optIdx = h.indexOf('Option SKU');
    const skuRows = {};
    const grpRows = {};
    const optRows = {};
    for (let r = 1; r < data.length; r++) {
      if (skuIdx > -1) { const k = String(data[r][skuIdx]).trim(); if (k && !skuRows[k]) skuRows[k] = r + 1; }
      if (grpIdx > -1) { const k = String(data[r][grpIdx]).trim(); if (k && !grpRows[k]) grpRows[k] = r + 1; }
      if (optIdx > -1) { const k = String(data[r][optIdx]).trim(); if (k && !optRows[k]) optRows[k] = r + 1; }
    }
    sheetLookupCache[sheetName] = { h, skuRows, grpRows, optRows };
    return sheetLookupCache[sheetName];
  };

  issues.forEach(iss => {
    if (iss.fix === 'create_bag_fee_pt') {
      createRow('Product_List', {
        name_market: 'Taxa regulatória sobre saco',
        name_en: 'Regulatory Bag Fee',
        description_market: 'Taxa regulatória aplicável a sacos de transporte.',
        description_en: 'Regulatory fee applied to carrier bags.',
        category: 'Taxas',
        price: iss.newVal || '0.37',
        tags: 'packaging_fee'
      });
      delete sheetLookupCache['Product_List'];
      appliedCount++;
      return;
    }

    if (iss.fix === 'ensure_age_gate_18' && iss.uuid) {
      const cSheet = ss.getSheetByName('CONFIG');
      const mkt = cSheet ? String(cSheet.getRange("B2").getValue() || 'GENERIC').toUpperCase().trim() : 'GENERIC';
      const ageTemplates = {
        'SK': {
          group: 'Overenie veku 18+',
          yes: 'Potvrdzujem, že mám viac ako 18 rokov',
          no: 'Mám menej ako 18 rokov'
        },
        'BG': {
          group: 'Потвърждение на възраст 18+',
          yes: 'Потвърждавам, че имам 18 години',
          no: 'Нямам навършени 18 години'
        },
        'UA': {
          group: 'Підтвердження віку 18+',
          yes: 'Підтверджую, що мені є 18 років',
          no: 'Мені менше 18 років'
        },
        'RO': {
          group: 'Verificare vârstă 18+',
          yes: 'Confirm că am cel puțin 18 ani',
          no: 'Am sub 18 ani'
        },
        'CZ': {
          group: 'Ověření věku 18+',
          yes: 'Potvrzuji, že je mi více než 18 let',
          no: 'Je mi méně než 18 let'
        },
        'AZ': {
          group: 'Yaş Yoxlanılması 18+',
          yes: 'Təsdiq Edildi (Mən 18 yaşdan böyüyəm)',
          no: 'Mən 18 yaşdan kiçiyəm'
        },
        'LV': {
          group: 'Vecuma pārbaude 18+',
          yes: 'Apstiprinu, ka man ir vismaz 18 gadi',
          no: 'Man ir mazāk par 18 gadiem'
        },
        'LT': {
          group: 'Amžiaus patvirtinimas 20+',
          yes: 'Patvirtinu, kad man yra ne mažiau kaip 20 metų',
          no: 'Man yra mažiau nei 20 metų'
        },
        'EE': {
          group: 'Vanuse kontroll 18+',
          yes: 'Kinnitan, et olen vähemalt 18-aastane',
          no: 'Olen alla 18-aastane'
        },
        'CY': {
          group: 'Age Verification 18+',
          yes: 'I confirm I am over 18 years old',
          no: 'I am under 18 years old'
        },
        'CY-EN': {
          group: 'Age Verification 18+',
          yes: 'I confirm I am over 18 years old',
          no: 'I am under 18 years old'
        },
        'MT': {
          group: 'Age Verification 17+',
          yes: 'I confirm I am over 17 years old',
          no: 'I am under 17 years old'
        }
      };
      const is18Override = String(iss.val || '').includes('18+');
      const tpl = is18Override ? {
        group: 'Age Verification 18+',
        yes: 'I confirm I am over 18 years old',
        no: 'I am under 18 years old'
      } : (ageTemplates[mkt] || {
        group: iss.val || 'Age Verification 18+',
        yes: 'I confirm I am over 18 years old',
        no: 'I am under 18 years old'
      });
      const grpName = iss.val || tpl.group;
      const ogSheet = ss.getSheetByName('Option_Group_with_options_list');
      if (ogSheet) {
        const ogData = ogSheet.getDataRange().getValues();
        const ogH = ogData[0].map(x => String(x).trim());
        const typeIdx = ogH.indexOf('Type: OPTION/OPTION_GROUP');
        const hasGroup = ogData.slice(1).some(r => String(r[typeIdx]).trim() === 'OPTION_GROUP' && r.some(c => String(c).trim().toLowerCase() === grpName.toLowerCase()));
        if (!hasGroup) {
          createRow('2_OptionGroups', {
            group_name_market: grpName,
            group_name_en: 'Age Verification 18+',
            type: 'multiselect',
            min: 1,
            max_total: 1,
            each_max: 1
          });
          createRow('3_Options', {
            option_name_market: tpl.yes,
            option_name_en: 'I confirm I am over 18 years old',
            price_mod: '0',
            linked_groups: grpName
          });
          createRow('3_Options', {
            option_name_market: tpl.no,
            option_name_en: 'I am under 18 years old',
            price_mod: '0',
            linked_groups: grpName
          });
        }
      }
      const pSheet = ss.getSheetByName('Product_List');
      if (pSheet && pSheet.getLastRow() > 1) {
        const pData = pSheet.getDataRange().getValues();
        const pH = pData[0].map(x => String(x).trim());
        const skuIdx = pH.indexOf('SKU');
        const ogColIdx = pH.indexOf('Option groups');
        for (let r = 1; r < pData.length; r++) {
          if (String(pData[r][skuIdx]).trim() === String(iss.uuid).trim()) {
            const cur = String(pData[r][ogColIdx] || '').split(',').map(s => s.trim()).filter(Boolean);
            if (!cur.includes(grpName)) cur.push(grpName);
            updateCellData('Product_List', iss.uuid, 'option_groups', cur.join(', '));
            break;
          }
        }
      }
      appliedCount++;
      return;
    }

    if (iss.fix === 'ensure_tobacco_handling_fee_cy' && iss.uuid) {
      const grpName = 'Tobacco Handling Fee';
      const ogSheet = ss.getSheetByName('Option_Group_with_options_list');
      if (ogSheet) {
        const ogData = ogSheet.getDataRange().getValues();
        const ogH = ogData[0].map(x => String(x).trim());
        const typeIdx = ogH.indexOf('Type: OPTION/OPTION_GROUP');
        const hasGroup = ogData.slice(1).some(r => String(r[typeIdx]).trim() === 'OPTION_GROUP' && r.some(c => String(c).trim().toLowerCase() === grpName.toLowerCase()));
        if (!hasGroup) {
          createRow('2_OptionGroups', {
            group_name_market: grpName,
            group_name_en: grpName,
            type: 'multiselect',
            min: 1,
            max_total: 1,
            each_max: 1
          });
          createRow('3_Options', {
            option_name_market: grpName,
            option_name_en: grpName,
            price_mod: '0.75',
            tags: 'no_discounts, no_targeted_discount',
            linked_groups: grpName
          });
        }
      }
      const pSheet = ss.getSheetByName('Product_List');
      if (pSheet && pSheet.getLastRow() > 1) {
        const pData = pSheet.getDataRange().getValues();
        const pH = pData[0].map(x => String(x).trim());
        const skuIdx = pH.indexOf('SKU');
        const ogColIdx = pH.indexOf('Option groups');
        for (let r = 1; r < pData.length; r++) {
          if (String(pData[r][skuIdx]).trim() === String(iss.uuid).trim()) {
            const cur = String(pData[r][ogColIdx] || '').split(',').map(s => s.trim()).filter(Boolean);
            if (!cur.some(g => g.toLowerCase() === grpName.toLowerCase())) cur.push(grpName);
            updateCellData('Product_List', iss.uuid, 'option_groups', cur.join(', '));
            break;
          }
        }
      }
      appliedCount++;
      return;
    }

    let targetSheetName = iss.sheet || 'Product_List';
    if (targetSheetName === '1_Products') targetSheetName = 'Product_List';
    if (targetSheetName === '2_OptionGroups' || targetSheetName === '3_Options') targetSheetName = 'Option_Group_with_options_list';

    const sheet = ss.getSheetByName(targetSheetName);
    if (!sheet) return;

    // Resolve row/col dynamically by UUID + fieldKey using cached sheet index (fast even for 150+ batched fixes)
    let rowNum = iss.row;
    let colNum = iss.col;
    if ((!rowNum || !colNum) && iss.uuid && iss.fieldKey) {
      const lookup = getSheetLookup(targetSheetName, sheet);
      const h = lookup.h;
      const mCode = cachedMCode;
      const uKey = String(iss.uuid).trim();

      if (!rowNum) {
        rowNum = targetSheetName === 'Product_List'
          ? lookup.skuRows[uKey]
          : (iss.sheet === '2_OptionGroups' ? lookup.grpRows[uKey] : lookup.optRows[uKey]);
      }

      const keyMap = {
        name_market: h.indexOf(`Name ${mCode}`) > -1 ? h.indexOf(`Name ${mCode}`) : h.indexOf('Name en-US'),
        name_en: h.indexOf('Name en-US'),
        description_market: h.indexOf(`Description ${mCode}`) > -1 ? h.indexOf(`Description ${mCode}`) : h.indexOf('Description en-US'),
        description_en: h.indexOf('Description en-US'),
        category: h.indexOf('Category') > -1 ? h.indexOf('Category') : h.indexOf('Category Name'),
        option_groups: h.indexOf('Option groups'),
        price: h.indexOf('Selling price'),
        tags: h.indexOf('Tags'),
        group_name_market: h.indexOf(`Name ${mCode}`) > -1 ? h.indexOf(`Name ${mCode}`) : h.indexOf('Name en-US'),
        option_name_market: h.indexOf(`Name ${mCode}`) > -1 ? h.indexOf(`Name ${mCode}`) : h.indexOf('Name en-US'),
        min: h.indexOf('Option Group Min Quantity'),
        max_total: h.indexOf('Option Group Max Quantity'),
        each_max: h.indexOf('Option Group Quantity Each')
      };
      if (keyMap[iss.fieldKey] > -1) colNum = keyMap[iss.fieldKey] + 1;
    }

    if (!rowNum || !colNum) return;
    const cell = sheet.getRange(rowNum, colNum);
    const curVal = String(cell.getValue() || '');

    if (iss.fix === 'title_case') {
      cell.setValue(toTitleCase(iss.val));
      appliedCount++;
    } else if (iss.fix === 'sentence_case') {
      cell.setValue(iss.val.charAt(0).toUpperCase() + iss.val.slice(1).toLowerCase());
      appliedCount++;
    } else if (iss.fix === 'clear_desc') {
      cell.setValue('');
      appliedCount++;
    } else if (iss.fix === 'add_tag') {
      const existing = curVal.split(',').map(t => t.trim()).filter(Boolean);
      String(iss.val || '').split(',').map(t => t.trim()).filter(Boolean).forEach(newTag => {
        if (!existing.some(t => t.toLowerCase() === newTag.toLowerCase())) existing.push(newTag);
      });
      cell.setValue(existing.join(', '));
      appliedCount++;
    } else if (iss.fix === 'remove_tag') {
      const removeList = String(iss.val || '').split(',').map(t => t.trim().toLowerCase()).filter(Boolean);
      const filtered = curVal.split(',').map(t => t.trim()).filter(t => t && !removeList.includes(t.toLowerCase()));
      cell.setValue(filtered.join(', '));
      appliedCount++;
    } else if (iss.fix === 'edit_cell' && iss.newVal !== undefined) {
      cell.setValue(iss.newVal);
      appliedCount++;
    }
  });

  return `✅ Applied ${appliedCount} fix(es).`;
}

// --- HELPERS ---

function toTitleCase(str) {
  if (!str || typeof str !== 'string') return str ? String(str) : "";
  // Expanded Small Words List (English, Portuguese, Spanish, French, Polish, etc.)
  const smallWords = /^(a|an|and|as|at|but|by|en|for|if|in|nor|of|on|or|per|the|to|v.?|vs.?|via|with|from|without|into|onto|than|over|off|out|de|da|do|das|dos|e|o|os|as|em|por|para|com|um|uma|uns|umas|la|le|les|un|une|et|ou|du|des|cu|în|pe|din|și|si|sau|fără|fara|pentru|sub|spre|către|catre|ai|ale|alor|cel|cea|cei|cele|və|ilə|ile|üçün|ucun|ya|ki|də|üzrə|uzre|ar|bez|un|vai|uz|pie|no|par|pēc|pec|pa|kā|ka|και|με|χωρίς|χωρις|για|σε|από|απο|του|της|των|το|τα|ο|η|οι|στη|στο|στην|στον|στα|στις|στους|z|do|w|na|ze|od|po|za|s|v|k|o|u)$/i;
  const knownAcronyms = /^(BBQ|BLT|IPA|XL|XXL|XXXL|KFC|DOP|DOC|BIO|USA|UK|ID|SKU|ALCO|ABV|CBD|THC|GF|VG|DF|NF|EF|SF)$/i;
  
  // 🚀 Unicode \p{L}\p{N} enables Title Case matching for Greek, Cyrillic, and Latin scripts!
  return String(str).replace(/[\p{L}\p{N}]+[^\s\-\/()]*/gu, function(match, index, title) {
    // 1. Skip words with digits (e.g. "330ml", "100g", "B52", "0.5L")
    if (/\d/.test(match)) {
      return match; 
    }

    // 2. Preserve known culinary / industry acronyms
    if (knownAcronyms.test(match)) {
      return match.toUpperCase();
    }

    // 3. Lowercase small words unless first word in title
    if (index > 0 && index + match.length !== title.length &&
      match.search(smallWords) > -1 && title.charAt(index - 2) !== ":" &&
      (title.charAt(index + match.length) !== '-' || title.charAt(index - 1) === '-') &&
      title.charAt(index - 1).search(/[^\s-]/) < 0) {
      return match.toLowerCase();
    }

    return match.charAt(0).toUpperCase() + match.substr(1).toLowerCase();
  });
}

function mapOptionGroupsToProducts(gData) {
  const map = new Map();
  // gData headers: Group UUID (0), Linked Product UUID (1), Name (6)
  for (let i = 1; i < gData.length; i++) {
    const pid = gData[i][1];
    const name = gData[i][6]; // Market Name
    if (!pid) continue;
    
    if (!map.has(pid)) map.set(pid, []);
    map.get(pid).push({ name: String(name) });
  }
  return map;
}



// ==========================================
// SHEET HELPERS
// ==========================================

function setupConfigSheet(ss, lang, market) {
  let s = ss.getSheetByName('CONFIG');
  if (s) s.clear(); else s = ss.insertSheet('CONFIG');
  s.getRange(1,1,2,2).setValues([['Language', lang], ['Market', market]]);
}

function setupSheet(ss, name, headers, shouldClear = true) {
  let s = ss.getSheetByName(name);
  if (!s) {
    s = ss.insertSheet(name);
    s.getRange(1, 1, 1, headers.length).setValues([headers]).setFontWeight('bold').setBackground('#d9ead3');
    s.setFrozenRows(1);
  } else {
    // If sheet exists, ensure all columns are present
    migrateSheetColumns(name, headers);
    
    // NEW: Only clear if NOT appending
    if (shouldClear) {
      s.clear(); 
      s.getRange(1, 1, 1, headers.length).setValues([headers]).setFontWeight('bold').setBackground('#d9ead3');
      s.setFrozenRows(1);
    }
  }
  return s;
}

function writeData(sheet, data, isProduct, isAppend = false) {
  // NEW: Determine where to start writing
  // If Append: Start at LastRow + 1
  // If Overwrite: Start at Row 2
  const startRow = isAppend ? sheet.getLastRow() + 1 : 2;

  sheet.getRange(startRow, 1, data.length, data[0].length).setValues(data);
  
  // Only resize columns if we are doing a fresh import (saves time on append)
  if (!isAppend) {
    sheet.autoResizeColumns(1, data[0].length);
  }

  if (isProduct) {
    sheet.setRowHeights(startRow, data.length, 60);
    sheet.getRange(startRow, 2, data.length, 1).setHorizontalAlignment('center').setVerticalAlignment('middle');
  }
}

// ==========================================
// AIRTABLE VIEW DATA LOADER
// ==========================================

function ensureSheetExists(ss, sheetName, headers) {
  let sheet = ss.getSheetByName(sheetName);
  if (!sheet) {
    sheet = ss.insertSheet(sheetName);
    sheet.getRange(1, 1, 1, headers.length).setValues([headers]).setFontWeight('bold');
    sheet.setFrozenRows(1);
  }
  return sheet;
}

/**
 * @description Finds existing tags or creates new ones if they don't exist.
 * @param {Array<string>} tagNames An array of tag names to find or create.
 */
function findOrCreateTags(tagNames) {
  if (!tagNames || tagNames.length === 0) return;

  const ss = getDb();
  const sheetT = ss.getSheetByName('4_Tags');
  if (!sheetT) {
    // This case should ideally be handled by ensureSheetExists, but as a fallback:
    throw new Error('"4_Tags" sheet not found.');
  }

  const existingTagsData = sheetT.getDataRange().getValues();
  const existingTags = new Set(existingTagsData.map(row => String(row[1]).trim().toLowerCase())); // Assuming tag names are in the second column (B)

  const newTagsToCreate = [];
  tagNames.forEach(tagName => {
    const trimmedTagName = tagName.trim();
    if (trimmedTagName && !existingTags.has(trimmedTagName.toLowerCase())) {
      newTagsToCreate.push([Utilities.getUuid(), trimmedTagName]);
      existingTags.add(trimmedTagName.toLowerCase()); // Add to set to handle duplicates in the input array
    }
  });

  if (newTagsToCreate.length > 0) {
    sheetT.getRange(sheetT.getLastRow() + 1, 1, newTagsToCreate.length, 2).setValues(newTagsToCreate);
    Logger.log(`Created new tags: ${newTagsToCreate.map(r => r[1]).join(', ')}`);
  }
}



/**
 * @description Updates a single cell, mapping legacy UI calls to the new 3-sheet mirror schema.
 */
function updateCellData(sheetName, uuid, header, value) {
  const ss = getDb();
  const cSheet = ss.getSheetByName('CONFIG');
  const market = cSheet ? String(cSheet.getRange("B2").getValue() || 'GENERIC').trim() : 'GENERIC';
  const marketHeaderCode = getHeaderLangCode(market);

  // 1. ROUTE TO MIRROR SCHEMA
  let targetSheetName = sheetName;
  if (sheetName === '1_Products' || sheetName === 'Product_List') targetSheetName = 'Product_List';
  else if (sheetName === '2_OptionGroups' || sheetName === '3_Options') targetSheetName = 'Option_Group_with_options_list';
  
  const sheet = ss.getSheetByName(targetSheetName);
  if (!sheet) throw new Error(`Sheet "${targetSheetName}" not found.`);

  const data = sheet.getDataRange().getValues();
  if (data.length < 1) return `⚠️ Sheet is empty.`;
  const rawHeaders = data[0].map(h => String(h).trim());

  const findPrimaryCol = (prefix) => {
    let idx = rawHeaders.indexOf(`${prefix} ${marketHeaderCode}`);
    if (idx === -1) idx = rawHeaders.indexOf(`${prefix} en-US`);
    if (idx === -1) idx = rawHeaders.findIndex(h => h.startsWith(prefix));
    return idx;
  };
  
  // 2. FIND THE CORRECT ROW
  let targetRow = -1;
  if (targetSheetName === 'Product_List') {
    const skuIdx = rawHeaders.indexOf('SKU');
    for (let i = 1; i < data.length; i++) {
      if (String(data[i][skuIdx]).trim() === String(uuid).trim()) {
        targetRow = i + 1;
        break;
      }
    }
  } else if (targetSheetName === 'Option_Group_with_options_list') {
    const typeIdx = rawHeaders.indexOf('Type: OPTION/OPTION_GROUP');
    const grpExtIdIdx = rawHeaders.indexOf('Option Group External ID');
    const optSkuIdx = rawHeaders.indexOf('Option SKU');
    const isGroupEdit = (sheetName === '2_OptionGroups');
    
    for (let i = 1; i < data.length; i++) {
      const rowType = String(data[i][typeIdx]).trim();
      if (isGroupEdit && rowType === 'OPTION_GROUP' && String(data[i][grpExtIdIdx]).trim() === String(uuid).trim()) {
        targetRow = i + 1; break;
      } else if (!isGroupEdit && rowType === 'OPTION' && String(data[i][optSkuIdx]).trim() === String(uuid).trim()) {
        targetRow = i + 1; break;
      }
    }
  }

  if (targetRow === -1) throw new Error(`Item with ID "${uuid}" not found in ${targetSheetName}.`);

  // 3. FIND THE CORRECT COLUMN
  let targetCol = -1;
  if (targetSheetName === 'Product_List') {
    if (header === 'name_market') targetCol = findPrimaryCol('Name');
    else if (header === 'name_en') targetCol = rawHeaders.indexOf('Name en-US');
    else if (header === 'name_ru') targetCol = rawHeaders.indexOf('Name ru-RU');
    else if (header === 'name_elgr') targetCol = rawHeaders.indexOf('Name el-GR');
    else if (header === 'description_market') targetCol = findPrimaryCol('Description');
    else if (header === 'description_en') targetCol = rawHeaders.indexOf('Description en-US');
    else if (header === 'description_ru') targetCol = rawHeaders.indexOf('Description ru-RU');
    else if (header === 'description_elgr') targetCol = rawHeaders.indexOf('Description el-GR');
    else if (header === 'price') targetCol = rawHeaders.indexOf('Selling price');
    else if (header === 'tags') targetCol = rawHeaders.indexOf('Tags');
    else if (header === 'image') { targetCol = rawHeaders.indexOf('External image URL'); value = convertDriveLink(value); }
    else if (header === 'category') {
      targetCol = rawHeaders.indexOf('Sub-category code');
      const catSheet = ss.getSheetByName('Categories');
      if (catSheet) {
        const cData = catSheet.getDataRange().getValues();
        const cHeaders = cData[0].map(h => String(h).trim());
        let cNameIdx = cHeaders.indexOf(`Name ${marketHeaderCode}`);
        if (cNameIdx === -1) cNameIdx = cHeaders.indexOf('Name en-US');
        let matched = cData.slice(1).find(r => String(r[cNameIdx]).trim().toLowerCase() === String(value).trim().toLowerCase());
        if (matched) value = matched[cHeaders.indexOf('Category ID')];
        else {
          const newSlug = generateSlugId(value, '1');
          const newRow = new Array(cHeaders.length).fill('');
          newRow[cHeaders.indexOf('Category ID')] = newSlug;
          newRow[cNameIdx] = value;
          catSheet.appendRow(newRow);
          value = newSlug;
        }
      }
    }
    else if (header === 'option_groups') {
      targetCol = rawHeaders.indexOf('Option groups');
      const ogSheet = ss.getSheetByName('Option_Group_with_options_list');
      if (ogSheet) {
        const ogData = ogSheet.getDataRange().getValues();
        const ogH = ogData[0].map(h => String(h).trim());
        let idxNameMkt = ogH.indexOf(`Name ${marketHeaderCode}`);
        if (idxNameMkt === -1) idxNameMkt = ogH.indexOf('Name en-US');
        const idxNameEn = ogH.indexOf('Name en-US');
        const targetNames = String(value).split(',').map(s => s.trim().toLowerCase()).filter(Boolean);
        const slugs = [];
        ogData.slice(1).forEach(r => {
          if (String(r[ogH.indexOf('Type: OPTION/OPTION_GROUP')]).trim() === 'OPTION_GROUP') {
            const gMkt = idxNameMkt > -1 ? String(r[idxNameMkt] || '').trim().toLowerCase() : '';
            const gEn = idxNameEn > -1 ? String(r[idxNameEn] || '').trim().toLowerCase() : '';
            const gId = String(r[ogH.indexOf('Option Group External ID')]).trim();
            if ((gMkt && targetNames.includes(gMkt)) || (gEn && targetNames.includes(gEn)) || targetNames.includes(gId.toLowerCase())) {
              slugs.push(gId);
            }
          }
        });
        value = slugs.join(',');
      }
    }
  } 
  else if (targetSheetName === 'Option_Group_with_options_list') {
    if (sheetName === '2_OptionGroups') {
      if (header === 'group_name_market' || header === 'name_market') targetCol = findPrimaryCol('Name');
      else if (header === 'group_name_en' || header === 'name_en') targetCol = rawHeaders.indexOf('Name en-US');
      else if (header === 'group_name_ru') targetCol = rawHeaders.indexOf('Name ru-RU');
      else if (header === 'group_name_elgr') targetCol = rawHeaders.indexOf('Name el-GR');
      else if (header === 'type') targetCol = rawHeaders.indexOf('Option Group Type');
      else if (header === 'min') { 
        targetCol = rawHeaders.indexOf('Option Group Min Quantity'); 
        const reqCol = rawHeaders.indexOf('Option Group Is Required'); 
        if (reqCol > -1) sheet.getRange(targetRow, reqCol + 1).setValue(Number(value) > 0 ? 'TRUE' : 'FALSE'); 
      }
      else if (header === 'max_total' || header === 'max') targetCol = rawHeaders.indexOf('Option Group Max Quantity');
      else if (header === 'each_max') targetCol = rawHeaders.indexOf('Option Group Quantity Each');
      else if (header === 'linked_options') {
        targetCol = rawHeaders.indexOf('Option Skus');

        // Resolve option names to Option SKUs and keep Option Group External IDs in sync
        const typeIdx = rawHeaders.indexOf('Type: OPTION/OPTION_GROUP');
        const optSkuIdx = rawHeaders.indexOf('Option SKU');
        const optGrpIdsIdx = rawHeaders.indexOf('Option Group External IDs');
        const nameMktIdx = findPrimaryCol('Name');
        const nameEnIdx = rawHeaders.indexOf('Name en-US');

        const targetNames = String(value).split(',').map(s => s.trim().toLowerCase()).filter(Boolean);
        const resolvedOptionSkus = [];

        for (let r = 1; r < data.length; r++) {
          if (String(data[r][typeIdx]).trim() === 'OPTION') {
            const oSku = String(data[r][optSkuIdx]).trim();
            const oMkt = nameMktIdx > -1 ? String(data[r][nameMktIdx] || '').trim().toLowerCase() : '';
            const oEn = nameEnIdx > -1 ? String(data[r][nameEnIdx] || '').trim().toLowerCase() : '';
            let currentGrps = String(data[r][optGrpIdsIdx] || '').split(',').map(s => s.trim()).filter(Boolean);

            if ((oMkt && targetNames.includes(oMkt)) || (oEn && targetNames.includes(oEn)) || targetNames.includes(oSku.toLowerCase())) {
              resolvedOptionSkus.push(oSku);
              if (!currentGrps.includes(uuid)) {
                currentGrps.push(uuid);
                sheet.getRange(r + 1, optGrpIdsIdx + 1).setValue(currentGrps.join(','));
              }
            } else {
              const filtered = currentGrps.filter(g => g !== uuid);
              if (filtered.length !== currentGrps.length) {
                sheet.getRange(r + 1, optGrpIdsIdx + 1).setValue(filtered.join(','));
              }
            }
          }
        }
        value = resolvedOptionSkus.join(',');
      }
    } else {
      // Option edits
      if (header === 'option_name_market' || header === 'name_market') targetCol = findPrimaryCol('Name');
      else if (header === 'option_name_en' || header === 'name_en') targetCol = rawHeaders.indexOf('Name en-US');
      else if (header === 'option_name_ru') targetCol = rawHeaders.indexOf('Name ru-RU');
      else if (header === 'option_name_elgr') targetCol = rawHeaders.indexOf('Name el-GR');
      else if (header === 'price_mod' || header === 'price') targetCol = rawHeaders.indexOf('Option Selling Price');
      else if (header === 'tags') targetCol = rawHeaders.indexOf('Option Tags');
      else if (header === 'linked_groups' || header === 'linked_group_uuid') {
        targetCol = rawHeaders.indexOf('Option Group External IDs');
        
        // Convert human group names to group external IDs & keep Option Skus in sync
        const typeIdx = rawHeaders.indexOf('Type: OPTION/OPTION_GROUP');
        const grpExtIdIdx = rawHeaders.indexOf('Option Group External ID');
        const grpNameMktIdx = findPrimaryCol('Name');
        const grpNameEnIdx = rawHeaders.indexOf('Name en-US');
        const grpOptSkusIdx = rawHeaders.indexOf('Option Skus');
        
        const targetNames = String(value).split(',').map(s => s.trim().toLowerCase()).filter(Boolean);
        const resolvedGroupIds = [];
        
        for (let r = 1; r < data.length; r++) {
          if (String(data[r][typeIdx]).trim() === 'OPTION_GROUP') {
            const gExtId = String(data[r][grpExtIdIdx]).trim();
            const gMkt = grpNameMktIdx > -1 ? String(data[r][grpNameMktIdx] || '').trim().toLowerCase() : '';
            const gEn = grpNameEnIdx > -1 ? String(data[r][grpNameEnIdx] || '').trim().toLowerCase() : '';
            let currentSkus = String(data[r][grpOptSkusIdx] || '').split(',').map(s => s.trim()).filter(Boolean);

            if ((gMkt && targetNames.includes(gMkt)) || (gEn && targetNames.includes(gEn)) || targetNames.includes(gExtId.toLowerCase())) {
              resolvedGroupIds.push(gExtId);
              if (!currentSkus.includes(uuid)) {
                currentSkus.push(uuid);
                sheet.getRange(r + 1, grpOptSkusIdx + 1).setValue(currentSkus.join(','));
              }
            } else {
              const filtered = currentSkus.filter(s => s !== uuid);
              if (filtered.length !== currentSkus.length) {
                sheet.getRange(r + 1, grpOptSkusIdx + 1).setValue(filtered.join(','));
              }
            }
          }
        }
        value = resolvedGroupIds.join(',');
      }
    }
  }

  if (targetCol > -1) {
    sheet.getRange(targetRow, targetCol + 1).setValue(value);
    return `✅ Updated.`;
  }
  return `⚠️ Field not mapped.`;
}

/**
 * Saves many single-cell edits in one call (used by the Iris Nano Assistant review window).
 * Each change still goes through updateCellData, so tag creation, links and market
 * compliance rules behave exactly like a manual edit.
 * @param {Array<{sheet:string, uuid:string, field:string, value:string}>} changes
 * @return {{saved:number, failed:Array<{index:number, uuid:string, field:string, error:string}>}}
 */
function applyCellUpdatesBatch(changes) {
  var saved = 0;
  var failed = [];
  (changes || []).forEach(function(c, i) {
    try {
      var res = updateCellData(c.sheet, c.uuid, c.field, c.value);
      if (typeof res === 'string' && res.indexOf('⚠️') === 0) {
        failed.push({ index: i, uuid: c.uuid, field: c.field, error: res });
      } else {
        saved++;
      }
    } catch (e) {
      failed.push({ index: i, uuid: c.uuid, field: c.field, error: e.message });
    }
  });
  return { saved: saved, failed: failed };
}

/**
 * Efficiently batch-updates products, option groups, and options in a single call.
 * Avoids concurrency and whole-sheet overwrite errors.
 * @param {{ products?: Array, optionGroups?: Array, options?: Array }} payload
 */
function batchUpdateWorkspaceData(payload) {
  if (!payload) return { success: true, count: 0 };
  let count = 0;

  if (payload.products) {
    payload.products.forEach(p => {
      Object.keys(p).forEach(k => {
        if (k !== 'product_uuid' && k !== 'sku') {
          try { updateCellData('Product_List', p.product_uuid || p.sku, k, p[k]); count++; } catch(e){}
        }
      });
    });
  }

  if (payload.optionGroups) {
    payload.optionGroups.forEach(g => {
      Object.keys(g).forEach(k => {
        if (k !== 'group_uuid') {
          try { updateCellData('2_OptionGroups', g.group_uuid, k, g[k]); count++; } catch(e){}
        }
      });
    });
  }

  if (payload.options) {
    payload.options.forEach(o => {
      Object.keys(o).forEach(k => {
        if (k !== 'option_uuid' && k !== 'sku') {
          try { updateCellData('3_Options', o.option_uuid || o.sku, k, o[k]); count++; } catch(e){}
        }
      });
    });
  }

  return { success: true, count };
}

/**
 * Backwards compatibility wrapper for product batch updates.
 */
function batchUpdateProductFields(updates) {
  return batchUpdateWorkspaceData({ products: updates });
}

// ==========================================
// 🔗 RELATIONAL TRANSLATORS (UUID Linking)
// ==========================================

function updateGroupProductLinks(productUuid, groupNamesString) {
    const ss = getDb();
    const gSheet = ss.getSheetByName('2_OptionGroups');
    if (!gSheet) return;
    
    const data = gSheet.getDataRange().getValues();
    const headers = data[0].map(h => String(h).trim().toLowerCase());
    
    const linkedProdIdx = headers.findIndex(h => h.includes('linked product'));
    const nameIdxMarket = headers.findIndex(h => h.startsWith('group name') && !h.includes('(en)'));
    const nameIdxEn = headers.findIndex(h => h.includes('group name (en)'));

    // Split "Group 1, Group 2," into a clean searchable array
    const targetGroupNames = groupNamesString.split(',').map(s => s.trim().toLowerCase()).filter(Boolean);

    for (let i = 1; i < data.length; i++) {
        const row = data[i];
        const gName1 = nameIdxMarket > -1 ? String(row[nameIdxMarket]).trim().toLowerCase() : "";
        const gName2 = nameIdxEn > -1 ? String(row[nameIdxEn]).trim().toLowerCase() : "";
        
        let linkedProducts = String(row[linkedProdIdx] || "").split(',').map(s => s.trim()).filter(Boolean);
        let changed = false;

        if (targetGroupNames.includes(gName1) || targetGroupNames.includes(gName2)) {
            if (!linkedProducts.includes(productUuid)) {
                linkedProducts.push(productUuid);
                changed = true;
            }
        } else {
            const idx = linkedProducts.indexOf(productUuid);
            if (idx > -1) {
                linkedProducts.splice(idx, 1);
                changed = true;
            }
        }

        if (changed) {
            gSheet.getRange(i + 1, linkedProdIdx + 1).setValue(linkedProducts.join(', '));
        }
    }
}


function updateGroupOptionLinks(groupUuid, optionNamesString) {
    const ss = getDb();
    const oSheet = ss.getSheetByName('3_Options');
    if (!oSheet) return;
    
    const data = oSheet.getDataRange().getValues();
    const headers = data[0].map(h => String(h).trim().toLowerCase());
    
    const linkedGroupIdx = headers.findIndex(h => h.includes('linked group'));
    const nameIdxMarket = headers.findIndex(h => h.startsWith('option name') && !h.includes('(en)'));
    const nameIdxEn = headers.findIndex(h => h.includes('option name (en)'));
    const priceIdx = headers.findIndex(h => h.includes('price mod') || h.includes('price'));

    // Support matching by "Name" OR "Name (Price)" if user edited in UI
    const targets = optionNamesString.split(',').map(s => s.trim()).filter(Boolean);

    for (let i = 1; i < data.length; i++) {
        const row = data[i];
        const oName1 = nameIdxMarket > -1 ? String(row[nameIdxMarket]).trim() : "";
        const oName2 = nameIdxEn > -1 ? String(row[nameIdxEn]).trim() : "";
        const oPrice = priceIdx > -1 ? String(row[priceIdx]).trim() : "";
        
        let linkedGroups = String(row[linkedGroupIdx] || "").split(',').map(s => s.trim()).filter(Boolean);
        let changed = false;

        // Check if target list matches either Name, or composite "Name (+Price)"
        const matchesOption = targets.some(target => {
            const cleanT = target.toLowerCase();
            const clean1 = oName1.toLowerCase();
            const clean2 = oName2.toLowerCase();
            
            if (cleanT === clean1 || cleanT === clean2) return true;
            if (target.includes(oName1) && target.includes(oPrice)) return true;
            return false;
        });

        if (matchesOption) {
            if (!linkedGroups.includes(groupUuid)) {
                linkedGroups.push(groupUuid);
                changed = true;
            }
        } else {
            const idx = linkedGroups.indexOf(groupUuid);
            if (idx > -1) {
                linkedGroups.splice(idx, 1);
                changed = true;
            }
        }

        if (changed) {
            oSheet.getRange(i + 1, linkedGroupIdx + 1).setValue(linkedGroups.join(', '));
        }
    }
}

function resolveGroupNamesToUuids(groupNamesString) {
    if (!groupNamesString) return "";
    const ss = getDb();
    const gSheet = ss.getSheetByName('2_OptionGroups');
    if (!gSheet) return "";
    
    const data = gSheet.getDataRange().getValues();
    const headers = data[0].map(h => String(h).trim().toLowerCase());
    
    const uuidIdx = headers.findIndex(h => h.includes('uuid') && !h.includes('product'));
    const nameIdxMarket = headers.findIndex(h => h.startsWith('group name') && !h.includes('(en)'));
    const nameIdxEn = headers.findIndex(h => h.includes('group name (en)'));

    const targetGroupNames = groupNamesString.split(',').map(s => s.trim().toLowerCase()).filter(Boolean);
    const matchedUuids = [];

    for (let i = 1; i < data.length; i++) {
        const gName1 = nameIdxMarket > -1 ? String(data[i][nameIdxMarket]).trim().toLowerCase() : "";
        const gName2 = nameIdxEn > -1 ? String(data[i][nameIdxEn]).trim().toLowerCase() : "";
        
        if (targetGroupNames.includes(gName1) || targetGroupNames.includes(gName2)) {
            matchedUuids.push(data[i][uuidIdx]);
        }
    }
    return matchedUuids.join(', ');
}


/**
 * @description The entry point. Handles routing between Index, Simulation, SSO Auth Popup, and External HTML Proxy.
 */
function doGet(e) {
  // ==========================================
  // 🧠 NANO_BRAIN SELF-HEAL WRITEBACK API ROUTE
  // ==========================================
  if (e && e.parameter && (e.parameter.action === 'healSelector' || e.parameter.action === 'IRIS_HEAL_WRITEBACK')) {
    const domain = e.parameter.domain || 'General';
    let type = e.parameter.structure || e.parameter.typeParam || e.parameter.type;
    if (!type || type === 'IRIS_HEAL_WRITEBACK') type = 'General';
    
    const field = e.parameter.field;
    const selector = e.parameter.selector;
    const fingerprint = e.parameter.fingerprint || '{}';
    const isFailurePenalty = e.parameter.isFailurePenalty === 'true' || e.parameter.penalty === 'true';

    const result = healSelector(domain, type, field, selector, fingerprint, isFailurePenalty);

    // Diagnostic: proves which code answered and what the sheet really holds right after the write.
    let readback = null;
    try {
      SpreadsheetApp.flush();
      const brain = SpreadsheetApp.openById('1U7T2HRxW6ZDVNC5_QS7HIqR1DgogmjunCgK50HF9iH8').getSheetByName('Nano_Brain');
      const rows = brain.getDataRange().getValues();
      for (let i = rows.length - 1; i >= 1; i--) {
        if (rows[i][0] === domain && rows[i][1] === type && rows[i][2] === field) {
          readback = { selector: String(rows[i][3]), fingerprint: String(rows[i][4]).substring(0, 120), confidence: rows[i][5] };
          break;
        }
      }
    } catch (rbErr) { readback = { error: String(rbErr) }; }

    return ContentService.createTextOutput(JSON.stringify({
      status: 'OK',
      message: result,
      build: 'heal-diag-2026-10-14',
      receivedFingerprintLength: String(e.parameter.fingerprint || '').length,
      readback: readback
    })).setMimeType(ContentService.MimeType.JSON);
  }
  
  // ==========================================
  // 🌐 CORS-FREE JSONP PROXY RELAY (For Non-Extension Wolt Scrapes)
  // ==========================================
  if (e && e.parameter && e.parameter.action === 'fetchExternal' && e.parameter.url) {
    var callback = e.parameter.callback || e.parameter.prefix;
    try {
      var response = UrlFetchApp.fetch(e.parameter.url, {
        muteHttpExceptions: true,
        headers: {
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
        }
      });
      var htmlText = response.getContentText();
      if (callback) {
        return ContentService.createTextOutput(callback + '(' + JSON.stringify({ status: 'OK', html: htmlText }) + ');')
          .setMimeType(ContentService.MimeType.JAVASCRIPT);
      }
      return ContentService.createTextOutput(htmlText).setMimeType(ContentService.MimeType.TEXT);
    } catch (err) {
      if (callback) {
        return ContentService.createTextOutput(callback + '(' + JSON.stringify({ status: 'ERROR', error: err.toString() }) + ');')
          .setMimeType(ContentService.MimeType.JAVASCRIPT);
      }
      return ContentService.createTextOutput("").setMimeType(ContentService.MimeType.TEXT);
    }
  }

  const page = e ? e.parameter.page : null;
  const origin = e ? e.parameter.origin : null; // Check if requested by the dumb bookmarklet

 // ==========================================
  // 🔒 THE VAULT: SSO Payload Injector Route (Base64 Safe)
  // ==========================================
  if (origin) {
    const userEmail = Session.getActiveUser().getEmail();
    const gasUrl = ScriptApp.getService().getUrl();
    const selectors = getSelectorConfig();

    

    // 🛡️ Zscaler Auto-Tunnel: Pre-fetch, extract structured menu/options & Base64 encode
    let rawTargetUrl = e.parameter.targetUrl || "";
    let preFetchedBase64 = "";
    let preFetchedApi = null;
    let preFetchedMeta = null;

    if (rawTargetUrl.includes('original_url=')) {
      let realUrl = "";
      try {
        let match = rawTargetUrl.match(/original_url=([^&]+)/);
        if (match && match[1]) {
          realUrl = decodeURIComponent(match[1]);
          preFetchedMeta = { isIsolated: true, realUrl: realUrl, statusCode: 0, contentType: '', bytes: 0, error: '' };
          console.log("🛡️ [Zscaler Cloud Bypass] Pre-fetching clean target site: " + realUrl);
          const fetchOpts = {
            muteHttpExceptions: true,
            followRedirects: true,
            headers: {
              'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
              'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
              'Accept-Language': 'en-US,en;q=0.9'
            }
          };

          let response = UrlFetchApp.fetch(realUrl, fetchOpts);
          // Retry canonical non-www if www fails
          if (response.getResponseCode() !== 200 && /^https?:\/\/www\./i.test(realUrl)) {
            realUrl = realUrl.replace(/^https?:\/\/www\./i, 'https://');
            response = UrlFetchApp.fetch(realUrl, fetchOpts);
          }

          const respCode = response.getResponseCode();
          const respHeaders = response.getAllHeaders ? response.getAllHeaders() : {};
          const contentType = String(respHeaders['Content-Type'] || respHeaders['content-type'] || '');
          preFetchedMeta.realUrl = realUrl;
          preFetchedMeta.statusCode = respCode;
          preFetchedMeta.contentType = contentType;

          if (respCode === 200) {
            let bytes = response.getBlob().getBytes();
            let htmlText = response.getContentText();
            preFetchedMeta.bytes = bytes.length;
            preFetchedBase64 = Utilities.base64Encode(bytes);
            try {
              preFetchedApi = irisBuildPreFetchedPayload_(realUrl, htmlText);
            } catch (apiErr) {
              console.warn("🛰️ Structured cloud extraction warning: " + apiErr.message);
            }
            console.log("✅ [Zscaler Cloud Bypass] Fetched " + bytes.length + " bytes" + (preFetchedApi ? " + structured payload (" + (preFetchedApi.items ? preFetchedApi.items.length : "API") + ")" : ""));
          } else {
            let bodySnippet = '';
            try { bodySnippet = String(response.getContentText() || '').slice(0, 600); } catch (se) {}
            preFetchedMeta.error = /cloudflare|cf-browser-verification|turnstile|captcha|perimeterx|access denied|attention required|datadome/i.test(bodySnippet)
              ? 'bot_gate'
              : ('http_' + respCode);
            console.warn("⚠️ [Zscaler Cloud Bypass] Server fetch returned HTTP " + respCode + " (" + preFetchedMeta.error + ") for " + realUrl);
          }
        }
      } catch (fetchErr) {
        if (!preFetchedMeta) preFetchedMeta = { isIsolated: true, realUrl: realUrl, statusCode: 0, contentType: '', bytes: 0, error: '' };
        preFetchedMeta.error = String(fetchErr.message || fetchErr).slice(0, 140);
        console.error("🔥 [Zscaler Cloud Bypass] Server fetch failed: " + fetchErr.message);
      }
    }

    // Safely embed Base64 payload string (prevents </script> tag collisions)
    const masterLogicString = "window._irisPreFetchedBase64 = " + JSON.stringify(preFetchedBase64) + ";" +
      "window._irisPreFetchedApi = " + JSON.stringify(preFetchedApi) + ";" +
      "window._irisPreFetchedMeta = " + JSON.stringify(preFetchedMeta) + ";" +
      "window._irisPreFetchedTargetUrl = " + JSON.stringify(preFetchedMeta ? preFetchedMeta.realUrl : "") + ";" +
      "(" + getMasterLogic.toString() + ")('" + userEmail + "', " + JSON.stringify(selectors) + ", '" + gasUrl + "');";

    const htmlTemplate = `<!DOCTYPE html>
      <html>
        <head>
          <title>Iris Auth</title>
          <meta name="viewport" content="width=device-width, initial-scale=1.0">
          <style>
            body { background: #0f172a; color: #22c55e; font-family: monospace; text-align: center; padding: 25px 15px; margin: 0; }
            .card { background: #1e293b; border: 1px solid #334155; border-radius: 12px; padding: 20px; box-shadow: 0 10px 25px rgba(0,0,0,0.5); }
            .btn { background: #22c55e; color: #0f172a; border: none; padding: 12px 20px; font-weight: bold; font-family: monospace; border-radius: 6px; cursor: pointer; margin-top: 12px; width: 100%; font-size: 13px; }
            .btn:hover { background: #16a34a; color: #fff; }
            .badge { background: #334155; color: #94a3b8; font-size: 10px; padding: 3px 8px; border-radius: 4px; display: inline-block; margin-bottom: 10px; }
            .warning { color: #f59e0b; font-size: 11px; margin-top: 10px; line-height: 1.4; }
          </style>
        </head>
        <body>
          <div class="card">
            <span class="badge">IRIS AUTHENTICATOR</span>
            <h3 style="margin: 5px 0 10px 0; color: #fff;">🔒 IDENTITY VERIFIED</h3>
            <p style="font-size: 12px; color: #cbd5e1; margin-bottom: 15px;">${userEmail}</p>
            
            <div id="status" style="font-size: 12px; color: #a855f7;">Deploying payload...</div>
            
            <div id="zscalerNotice" style="display:none;" class="warning">
              <b>🛡️ Zscaler Isolation Active</b><br>
              ${preFetchedBase64 ? '✅ Target HTML pre-fetched via Google Cloud!<br>' : ''}
              Click below to copy payload, then click Iris Bookmarklet again.
            </div>
            <button id="copyBtn" class="btn" style="display:none;" onclick="copyAndClose()">📋 COPY PAYLOAD & CLOSE</button>
            <button id="closeBtn" class="btn" style="display:none; background:#334155; color:#fff;" onclick="window.top.close()">✕ CLOSE WINDOW</button>
          </div>
          <script>
            const payload = ${JSON.stringify(masterLogicString)};
            
            function copyAndClose() {
              navigator.clipboard.writeText(payload).then(() => {
                alert("✅ Iris Payload copied! Click your Iris Bookmarklet on the target tab to execute.");
                window.top.close();
              }).catch(() => {
                const ta = document.createElement('textarea');
                ta.value = payload;
                document.body.appendChild(ta);
                ta.select();
                document.execCommand('copy');
                document.body.removeChild(ta);
                alert("✅ Iris Payload copied! Click your Iris Bookmarklet on the target tab to execute.");
                window.top.close();
              });
            }
            window.onload = function() {
              let sent = false;
              try {
                if (window.top && window.top.opener && !window.top.opener.closed) {
                  window.top.opener.postMessage({ irisScript: payload }, "*");
                  sent = true;
                  document.getElementById('status').innerText = "✅ Payload deployed successfully!";
                  document.getElementById('closeBtn').style.display = 'block';
                  setTimeout(() => { window.top.close(); }, 1200);
                }
              } catch(err) {
                console.warn("postMessage blocked by isolation:", err);
              }
              if (!sent) {
                document.getElementById('status').innerText = "⚡ Connection Isolated";
                document.getElementById('zscalerNotice').style.display = "block";
                document.getElementById('copyBtn').style.display = "block";
                
                if (navigator.clipboard && navigator.clipboard.writeText) {
                  navigator.clipboard.writeText(payload).catch(e => console.log("Auto-copy blocked without gesture", e));
                }
              }
            };
          </script>
        </body>
      </html>`;
    return HtmlService.createHtmlOutput(htmlTemplate);
  }

  // ==========================================
  // 🌍 STANDARD UI ROUTES
  // ==========================================
  if (page === 'simulation') {
    return HtmlService.createHtmlOutputFromFile('Simulation')
      .setTitle('Bolt Menu Simulation')
      .setXFrameOptionsMode(HtmlService.XFrameOptionsMode.DEFAULT)
      .addMetaTag('viewport', 'width=device-width, initial-scale=1');
  }

  return HtmlService.createTemplateFromFile('Index')
    .evaluate()
    .setTitle('Iris Table')
    .setXFrameOptionsMode(HtmlService.XFrameOptionsMode.ALLOWALL);
}

/**
 * @description Reorders rows mapped to the 3-sheet mirror schema.
 */
function reorderRows(sheetName, newUuidOrder) {
  const ss = getDb();
  let targetSheetName = sheetName;
  let idColName = 'UUID';

  if (sheetName === '1_Products' || sheetName === 'Product_List') {
    targetSheetName = 'Product_List'; idColName = 'SKU';
  } else if (sheetName === '2_OptionGroups') {
    targetSheetName = 'Option_Group_with_options_list'; idColName = 'Option Group External ID';
  } else if (sheetName === '3_Options') {
    targetSheetName = 'Option_Group_with_options_list'; idColName = 'Option SKU';
  }

  const sheet = ss.getSheetByName(targetSheetName);
  if (!sheet) throw new Error(`Sheet "${targetSheetName}" not found.`);

  const values = sheet.getDataRange().getValues();
  const formulas = sheet.getDataRange().getFormulas();
  const headers = values.shift();
  formulas.shift();
  
  const idIdx = headers.indexOf(idColName);
  const mergedRows = values.map((row, r) => row.map((cell, c) => (formulas[r][c] ? formulas[r][c] : cell)));

  const orderMap = new Map();
  const staticRows = [];

  mergedRows.forEach(row => {
    const k = String(row[idIdx]).trim();
    if (k && newUuidOrder.includes(k)) orderMap.set(k, row);
    else staticRows.push(row);
  });

  const sortedRows = newUuidOrder.map(uuid => orderMap.get(String(uuid))).filter(Boolean);
  const finalData = [...staticRows, ...sortedRows];

  sheet.getRange(2, 1, finalData.length, headers.length).setValues(finalData);
  return `✅ Reordered rows.`;
}

/**
 * @description Deletes a row from a sheet based on its UUID.
 * @param {string} sheetName The name of the sheet.
 * @param {string} uuid The UUID of the row to delete.
 */
function deleteRow(sheetName, uuid) {
  return deleteRows(sheetName, [uuid]);
}

/**
 * @description Deletes multiple rows mapped to the 3-sheet mirror schema.
 */
function deleteRows(sheetName, uuids) {
  const ss = getDb();
  let targetSheetName = sheetName;
  let idColName = 'UUID';
  let typeFilter = '';

  if (sheetName === '1_Products' || sheetName === 'Product_List') {
    targetSheetName = 'Product_List'; idColName = 'SKU';
  } else if (sheetName === '2_OptionGroups') {
    targetSheetName = 'Option_Group_with_options_list'; idColName = 'Option Group External ID'; typeFilter = 'OPTION_GROUP';
  } else if (sheetName === '3_Options') {
    targetSheetName = 'Option_Group_with_options_list'; idColName = 'Option SKU'; typeFilter = 'OPTION';
  }

  const sheet = ss.getSheetByName(targetSheetName);
  if (!sheet) throw new Error(`Sheet "${targetSheetName}" not found.`);

  const data = sheet.getDataRange().getValues();
  const headers = data[0];
  const idIdx = headers.indexOf(idColName);
  const typeIdx = headers.indexOf('Type: OPTION/OPTION_GROUP');
  const uuidSet = new Set(uuids.map(String));
  const rowsToDelete = [];

  for (let i = 1; i < data.length; i++) {
    const rowId = String(data[i][idIdx]).trim();
    const rowType = typeIdx > -1 ? String(data[i][typeIdx]).trim() : '';
    let match = targetSheetName === 'Product_List' ? uuidSet.has(rowId) : (uuidSet.has(rowId) && rowType === typeFilter);
    if (match) rowsToDelete.push(i + 1);
  }

  if (rowsToDelete.length === 0) return `⚠️ No matching rows found to delete.`;
  rowsToDelete.sort((a, b) => b - a).forEach(r => sheet.deleteRow(r));
  return `✅ Deleted ${rowsToDelete.length} rows from ${targetSheetName}.`;
}

function createRow(sheetName, rowDataObject) {
  const ss = getDb();
  const cSheet = ss.getSheetByName('CONFIG');
  const market = cSheet ? String(cSheet.getRange("B2").getValue() || 'GENERIC').trim() : 'GENERIC';
  const marketHeaderCode = getHeaderLangCode(market);
  const isEnglishPrimary = (marketHeaderCode === 'en-US');

  // 1. PRODUCTS (Product_List)
  if (sheetName === '1_Products' || sheetName === 'Product_List') {
    const sheet = ss.getSheetByName('Product_List');
    const headers = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0].map(h => String(h).trim());
    const newRow = new Array(headers.length).fill('');
    const newSku = Utilities.getUuid();

    // Resolve Category Slug
    let catSlug = rowDataObject.category || 'general';
    const catSheet = ss.getSheetByName('Categories');
    if (catSheet && catSheet.getLastRow() > 1) {
      const cData = catSheet.getDataRange().getValues();
      const cHeaders = cData[0].map(h => String(h).trim());
      const cIdIdx = cHeaders.indexOf('Category ID');
      let cNameIdx = cHeaders.indexOf(`Name ${marketHeaderCode}`);
      if (cNameIdx === -1) cNameIdx = cHeaders.indexOf('Name en-US');
      
      let matched = cData.slice(1).find(r => String(r[cNameIdx]).trim().toLowerCase() === String(catSlug).trim().toLowerCase() || String(r[cIdIdx]).trim().toLowerCase() === String(catSlug).trim().toLowerCase());
      if (matched) {
        catSlug = matched[cIdIdx];
      } else {
        const newCatSlug = generateSlugId(catSlug, '1');
        const newCatRow = new Array(cHeaders.length).fill('');
        newCatRow[cIdIdx] = newCatSlug;
        newCatRow[cNameIdx > -1 ? cNameIdx : 2] = rowDataObject.category;
        catSheet.appendRow(newCatRow);
        catSlug = newCatSlug;
      }
    }

    // Resolve Option Group Slugs
    let resolvedGroupSlugs = '';
    if (rowDataObject.option_groups) {
      const ogSheet = ss.getSheetByName('Option_Group_with_options_list');
      if (ogSheet && ogSheet.getLastRow() > 1) {
        const ogData = ogSheet.getDataRange().getValues();
        const ogH = ogData[0].map(h => String(h).trim());
        const typeIdx = ogH.indexOf('Type: OPTION/OPTION_GROUP');
        const grpExtIdIdx = ogH.indexOf('Option Group External ID');
        let nameIdx = ogH.indexOf(`Name ${marketHeaderCode}`);
        if (nameIdx === -1) nameIdx = ogH.indexOf('Name en-US');
        const nameEnIdx = ogH.indexOf('Name en-US');
        
        const targetNames = String(rowDataObject.option_groups).split(',').map(s => s.trim().toLowerCase()).filter(Boolean);
        const slugs = [];
        ogData.slice(1).forEach(r => {
          if (String(r[typeIdx]).trim() === 'OPTION_GROUP') {
            const gMkt = nameIdx > -1 ? String(r[nameIdx] || '').trim().toLowerCase() : '';
            const gEn = nameEnIdx > -1 ? String(r[nameEnIdx] || '').trim().toLowerCase() : '';
            const gId = String(r[grpExtIdIdx]).trim();
            if ((gMkt && targetNames.includes(gMkt)) || (gEn && targetNames.includes(gEn)) || targetNames.includes(gId.toLowerCase())) {
              slugs.push(gId);
            }
          }
        });
        resolvedGroupSlugs = slugs.join(',');
      }
    }

    const nameMktVal = rowDataObject.name_market || '';
    const nameEnVal = rowDataObject.name_en || '';
    const descMktVal = rowDataObject.description_market || '';
    const descEnVal = rowDataObject.description_en || '';

    headers.forEach((h, i) => {
      if (h === 'SKU') newRow[i] = newSku;
      else if (h === `Name ${marketHeaderCode}`) newRow[i] = nameMktVal;
      else if (h === 'Name en-US') newRow[i] = isEnglishPrimary ? (nameMktVal || nameEnVal) : nameEnVal;
      else if (h === 'Name ru-RU') newRow[i] = rowDataObject.name_ru || '';
      else if (h === 'Name el-GR') newRow[i] = rowDataObject.name_elgr || '';
      else if (h === `Description ${marketHeaderCode}`) newRow[i] = descMktVal;
      else if (h === 'Description en-US') newRow[i] = isEnglishPrimary ? (descMktVal || descEnVal) : descEnVal;
      else if (h === 'Description ru-RU') newRow[i] = rowDataObject.description_ru || '';
      else if (h === 'Description el-GR') newRow[i] = rowDataObject.description_elgr || '';
      else if (h === 'Selling price') newRow[i] = parsePriceV3(rowDataObject.price || '0');
      else if (h === 'Sub-category code') newRow[i] = catSlug;
      else if (h === 'Tags') newRow[i] = rowDataObject.tags || '';
      else if (h === 'Option groups') newRow[i] = resolvedGroupSlugs;
      else if (h === 'External image URL') newRow[i] = convertDriveLink(rowDataObject.image || '');
    });
    sheet.appendRow(newRow);
  } 

  // 2. OPTION GROUPS (Option_Group_with_options_list)
  else if (sheetName === '2_OptionGroups') {
    const sheet = ss.getSheetByName('Option_Group_with_options_list');
    const data = sheet.getDataRange().getValues();
    const headers = data[0].map(h => String(h).trim());
    const newRow = new Array(headers.length).fill('');
    
    const grpMktVal = (rowDataObject.group_name_market || '').trim();
    const grpEnVal = (rowDataObject.group_name_en || '').trim();
    const grpRuVal = (rowDataObject.group_name_ru || '').trim();
    const grpElVal = (rowDataObject.group_name_elgr || '').trim();
    const anyGroupName = grpMktVal || grpEnVal || grpRuVal || grpElVal || 'New Group';
    const newId = generateSlugId(anyGroupName, '1');

    // If user selected options in "Options in Group" while creating the group, link them bidirectionally
    let resolvedOptionSkus = [];
    if (rowDataObject.linked_options) {
      const typeIdx = headers.indexOf('Type: OPTION/OPTION_GROUP');
      const optSkuIdx = headers.indexOf('Option SKU');
      const optGrpIdsIdx = headers.indexOf('Option Group External IDs');
      let nameMktIdx = headers.indexOf(`Name ${marketHeaderCode}`);
      if (nameMktIdx === -1) nameMktIdx = headers.indexOf('Name en-US');
      const nameEnIdx = headers.indexOf('Name en-US');

      const targetOpts = String(rowDataObject.linked_options).split(',').map(s => s.trim().toLowerCase()).filter(Boolean);
      for (let r = 1; r < data.length; r++) {
        if (String(data[r][typeIdx]).trim() === 'OPTION') {
          const oSku = String(data[r][optSkuIdx]).trim();
          const oMkt = nameMktIdx > -1 ? String(data[r][nameMktIdx] || '').trim().toLowerCase() : '';
          const oEn = nameEnIdx > -1 ? String(data[r][nameEnIdx] || '').trim().toLowerCase() : '';
          if ((oMkt && targetOpts.includes(oMkt)) || (oEn && targetOpts.includes(oEn)) || targetOpts.includes(oSku.toLowerCase())) {
            resolvedOptionSkus.push(oSku);
            let currentGrps = String(data[r][optGrpIdsIdx] || '').split(',').map(s => s.trim()).filter(Boolean);
            if (!currentGrps.includes(newId)) {
              currentGrps.push(newId);
              sheet.getRange(r + 1, optGrpIdsIdx + 1).setValue(currentGrps.join(','));
            }
          }
        }
      }
    }

    const primaryGroupName = grpMktVal || (!grpEnVal && !grpRuVal && !grpElVal ? 'New Group' : '');

    headers.forEach((h, i) => {
      if (h === 'Type: OPTION/OPTION_GROUP') newRow[i] = 'OPTION_GROUP';
      else if (h === 'Option Group External ID') newRow[i] = newId;
      else if (h === `Name ${marketHeaderCode}`) newRow[i] = primaryGroupName;
      else if (h === 'Name en-US') newRow[i] = isEnglishPrimary ? (primaryGroupName || grpEnVal) : grpEnVal;
      else if (h === 'Name ru-RU') newRow[i] = grpRuVal;
      else if (h === 'Name el-GR') newRow[i] = grpElVal;
      else if (h === 'Option Group Type') newRow[i] = rowDataObject.type || 'multiselect';
      else if (h === 'Option Group Is Required') newRow[i] = Number(rowDataObject.min || 0) > 0 ? 'TRUE' : 'FALSE';
      else if (h === 'Option Group Min Quantity') newRow[i] = rowDataObject.min || 0;
      else if (h === 'Option Group Max Quantity') newRow[i] = rowDataObject.max_total || 0;
      else if (h === 'Option Group Quantity Each') newRow[i] = rowDataObject.each_max || 1;
      else if (h === 'Option Skus') newRow[i] = resolvedOptionSkus.join(',');
    });
    sheet.appendRow(newRow);
  }

  // 3. OPTIONS (Option_Group_with_options_list)
  else if (sheetName === '3_Options') {
    const sheet = ss.getSheetByName('Option_Group_with_options_list');
    const data = sheet.getDataRange().getValues();
    const headers = data[0].map(h => String(h).trim());
    const newRow = new Array(headers.length).fill('');

    const optMktVal = (rowDataObject.option_name_market || '').trim();
    const optEnVal = (rowDataObject.option_name_en || '').trim();
    const optRuVal = (rowDataObject.option_name_ru || '').trim();
    const optElVal = (rowDataObject.option_name_elgr || '').trim();
    const anyOptName = optMktVal || optEnVal || optRuVal || optElVal || 'New Option';
    const optPrice = parsePriceV3(rowDataObject.price_mod || '0');
    const newId = generateSlugId(anyOptName, String(optPrice).replace('.', '_'));

    // Resolve group selection to group external IDs & link bidirectionally
    let resolvedGroupIds = [];
    const grpExtIdIdx = headers.indexOf('Option Group External ID');
    let grpNameMktIdx = headers.indexOf(`Name ${marketHeaderCode}`);
    if (grpNameMktIdx === -1) grpNameMktIdx = headers.indexOf('Name en-US');
    const grpNameEnIdx = headers.indexOf('Name en-US');
    const grpOptSkusIdx = headers.indexOf('Option Skus');
    const typeIdx = headers.indexOf('Type: OPTION/OPTION_GROUP');

    const selectedGroupInput = rowDataObject.linked_groups || rowDataObject.option_groups || '';
    const targetGroups = String(selectedGroupInput).split(',').map(s => s.trim().toLowerCase()).filter(Boolean);

    for (let r = 1; r < data.length; r++) {
      if (String(data[r][typeIdx]).trim() === 'OPTION_GROUP') {
        const gExtId = String(data[r][grpExtIdIdx]).trim();
        const gMkt = grpNameMktIdx > -1 ? String(data[r][grpNameMktIdx] || '').trim().toLowerCase() : '';
        const gEn = grpNameEnIdx > -1 ? String(data[r][grpNameEnIdx] || '').trim().toLowerCase() : '';

        if ((gMkt && targetGroups.includes(gMkt)) || (gEn && targetGroups.includes(gEn)) || targetGroups.includes(gExtId.toLowerCase())) {
          resolvedGroupIds.push(gExtId);

          let currentSkus = String(data[r][grpOptSkusIdx] || '').split(',').map(s => s.trim()).filter(Boolean);
          if (!currentSkus.includes(newId)) {
            currentSkus.push(newId);
            sheet.getRange(r + 1, grpOptSkusIdx + 1).setValue(currentSkus.join(','));
          }
        }
      }
    }

    const primaryOptName = optMktVal || (!optEnVal && !optRuVal && !optElVal ? 'New Option' : '');

    headers.forEach((h, i) => {
      if (h === 'Type: OPTION/OPTION_GROUP') newRow[i] = 'OPTION';
      else if (h === 'Option SKU') newRow[i] = newId;
      else if (h === `Name ${marketHeaderCode}`) newRow[i] = primaryOptName;
      else if (h === 'Name en-US') newRow[i] = isEnglishPrimary ? (primaryOptName || optEnVal) : optEnVal;
      else if (h === 'Name ru-RU') newRow[i] = optRuVal;
      else if (h === 'Name el-GR') newRow[i] = optElVal;
      else if (h === 'Option Selling Price') newRow[i] = optPrice;
      else if (h === 'Option Tags') newRow[i] = rowDataObject.tags || '';
      else if (h === 'Option Group External IDs') newRow[i] = resolvedGroupIds.join(',');
    });
    sheet.appendRow(newRow);
  }

  return `✅ Created item.`;
}

// ==========================================
// MIGRATION & UTILITIES
// ==========================================

/**
 * @description Adds missing columns to a sheet if they don't exist.
 * @param {string} sheetName The name of the sheet to migrate.
 * @param {Array<string>} requiredHeaders The full list of headers that should be in the sheet.
 */
function migrateSheetColumns(sheetName, requiredHeaders) {
    const ss = getDb();
    const sheet = ss.getSheetByName(sheetName);
    if (!sheet) return;

    const currentHeaders = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0];
    const newHeaders = [];

    requiredHeaders.forEach(h => {
        if (!currentHeaders.includes(h)) {
            newHeaders.push(h);
        }
    });

    if (newHeaders.length > 0) {
        const lastColumn = sheet.getLastColumn();
        sheet.insertColumnsAfter(lastColumn, newHeaders.length);
        sheet.getRange(1, lastColumn + 1, 1, newHeaders.length).setValues([newHeaders]);
        Logger.log(`Added missing columns to ${sheetName}: ${newHeaders.join(', ')}`);
    }
}


function getHeaderLangCode(market) {
  const map = {
    'RO': 'ro-RO',
    'CZ': 'cs-CZ',
    'CY': 'el-GR',
    'CY-EN': 'en-US',
    'SK': 'sk-SK',
    'UA': 'uk-UA',
    'PT': 'pt-PT',
    'LV': 'lv-LV',
    'EE': 'et-EE',
    'LT': 'lt-LT',
    'BG': 'bg-BG',
    'PL': 'pl-PL',
    'MT': 'en-US',
    'KE': 'en-US',
    'GH': 'en-US',
    'GENERIC': 'en-US'
  };
  return map[market] || 'en-US';
}

function getExpectedHeaders(market) {
  const mConfig = MARKET_CONFIG[market] || MARKET_CONFIG['GENERIC'];
  const marketHeaderCode = getHeaderLangCode(market);
  const hasDistinctEn = mConfig.hasEn && (marketHeaderCode !== 'en-US');

  let pHeaders = ['SKU'];
  if (hasDistinctEn) pHeaders.push('Name en-US');
  pHeaders.push(`Name ${marketHeaderCode}`);
  if (mConfig.extra) mConfig.extra.forEach(lang => pHeaders.push(`Name ${lang}`));

  if (hasDistinctEn) pHeaders.push('Description en-US');
  pHeaders.push(`Description ${marketHeaderCode}`);
  if (mConfig.extra) mConfig.extra.forEach(lang => pHeaders.push(`Description ${lang}`));
  pHeaders.push('Sub-category code', 'Provider IDs', 'Tags', 'Option groups', 'External image URL', 'Selling price');

  let cHeaders = ['Category ID', 'Subcategory ID'];
  if (hasDistinctEn) cHeaders.push('Name en-US');
  cHeaders.push(`Name ${marketHeaderCode}`);
  if (mConfig.extra) mConfig.extra.forEach(lang => cHeaders.push(`Name ${lang}`));

  let oHeaders = [
    'Type: OPTION/OPTION_GROUP', 'Option SKU', 'Option Tags', 'Option Selling Price',
    'Option Group External IDs'
  ];
  if (hasDistinctEn) oHeaders.push('Name en-US');
  oHeaders.push(`Name ${marketHeaderCode}`);
  if (mConfig.extra) mConfig.extra.forEach(lang => oHeaders.push(`Name ${lang}`));
  oHeaders.push(
    'Option Group External ID', 'Option Group Type', 'Option Group Is Required',
    'Option Group Min Quantity', 'Option Group Max Quantity', 'Option Group Quantity Each', 'Option Skus'
  );

  return { pHeaders, cHeaders, oHeaders };
}

/**
 * @description Generates 3 CSV files with specific "Product List", "Categories", and "Option Groups Expanded" structure.
 */
// Updated to accept the clientCaseId
function generateAirtableExport(clientCaseId, clientProviderId) {
  console.log("🚀 START: generateAirtableExport");
  
  // 1. DATA GATHERING
  const data = getAirtableData();
  const ss = getDb();
  const cSheet = ss.getSheetByName('CONFIG');
  let activeExportMarketString = cSheet ? String(cSheet.getRange("B2").getValue()).toUpperCase().trim() : 'GENERIC';

  // === DYNAMIC SECURITY CHECKPOINT: PORTUGAL PARKING COMPLIANCE LEAD GATE ===
  if (activeExportMarketString === 'PT') {
      console.log("🛡️ Exporter evaluating Portugal data structures against relational validation constraints...");
      
      // Look for any existing packing or bag terms ("embalagem" or "saco")
      const hasPackagingProductItem = data.products.some(p => 
          String(p.name_market).toLowerCase().includes('embalagem') || 
          String(p.name_market).toLowerCase().includes('saco') || 
          String(p.category).toLowerCase().includes('embalagem')
      );
      const hasPackagingModifierGroup = data.optionGroups.some(g => 
          String(g.group_name_market).toLowerCase().includes('embalagem') || 
          String(g.tags).toLowerCase().includes('packaging_fee')
      );

      if (!hasPackagingProductItem && !hasPackagingModifierGroup) {
          console.log("🛡️ Compliance Trigger: Missing required Portuguese packaging metadata. Injecting compliant placeholder records...");
          
          // Synthesize a compliant Eco-Packaging product item row on the fly
          var syntheticPkgProduct = {
              product_uuid: "iris_embalagem_fee_pt",
              name_en: "Mandatory Packaging Fee",
              name_market: "Taxa de Embalagem Obrigatória",
              description_en: "Eco-friendly packaging for transport compliance rules.",
              description_market: "Embalagem ecológica para conformidade de transporte.",
              category: data.products[0] ? data.products[0].category : "General",
              tags: "packaging_fee",
              price: "0.37",
              original_link: "",
              image: "",
              option_groups: ["Taxa de Embalagem Obrigatória"],
              option_group_uuids: ["group_embalagem_fee_pt"]
          };
          data.products.push(syntheticPkgProduct);

          // Synthesize its corresponding Option Group entry on the fly
          var syntheticPkgGroup = {
              group_uuid: "group_embalagem_fee_pt",
              group_name_market: "Taxa de Embalagem Obrigatória",
              group_name_en: "Mandatory Packaging Fee",
              type: "Checkbox",
              min: "0",
              max_total: "1",
              each_max: "1",
              linkedProducts: new Set(["iris_embalagem_fee_pt"]),
              linked_options: ["Eco-Embalagem"]
          };
          data.optionGroups.push(syntheticPkgGroup);

          // Synthesize the option detail modifier on the fly
          var syntheticPkgOption = {
              option_uuid: "opt_embalagem_fee_pt",
              option_name_market: "Eco-Embalagem",
              option_name_en: "Eco-Packaging",
              price_mod: "0.37",
              tags: "packaging_fee",
              _internal_group_uuids: new Set(["group_embalagem_fee_pt"])
          };
          data.options.push(syntheticPkgOption);
      }
  }
  
  // 2. ID RESOLUTION LOGIC
  let caseId = clientCaseId;
  
  // Fallback if frontend sends empty (though frontend check should prevent this)
  if (!caseId || caseId.trim() === "") {
      console.warn("⚠️ No ID from frontend. Checking CONFIG sheet...");
      if (cSheet) {
          caseId = cSheet.getRange("B3").getValue();
      }
  }

  // FORCE STRING & TRIM (Crucial for matching)
  caseId = String(caseId || "").trim();
  
  console.log(`🆔 FINAL PROCESSING CASE ID: "${caseId}"`);

  // Provider ID Resolution
  let providerId = clientProviderId;
  if (!providerId || providerId.trim() === "") {
      console.warn("⚠️ No Provider ID from frontend. Checking CONFIG sheet...");
      if (cSheet) {
          providerId = cSheet.getRange("B4").getValue();
      }
  }
  providerId = String(providerId || "").trim();

  // Save Provider ID to CONFIG sheet if we have it
  if (providerId && cSheet) {
      cSheet.getRange("A4").setValue("Provider ID");
      cSheet.getRange("B4").setValue(providerId);
  }

  console.log(`🆔 FINAL PROCESSING PROVIDER ID: "${providerId}"`);

  // 3. CONFIG & MARKET SETUP
  const config = data.config;
  const market = config.market;
  const marketHeaderCode = getHeaderLangCode(market);
  const mConfig = MARKET_CONFIG[market] || MARKET_CONFIG['GENERIC'];

  const clean = (val) => {
    if (!val) return '';
    return String(val).replace(/[\r\n\t]+/g, ' ').trim();
  };

  const esc = (val) => {
    if (!val) return '';
    const str = String(val);
    if (str.search(/("|,)/g) >= 0) return `"${str.replace(/"/g, '""')}"`;
    return str;
  };

  const BOM = '\uFEFF'; 

// Check if en-US is distinct from the primary market locale code AND market requires English
  const hasDistinctEn = mConfig.hasEn && (marketHeaderCode !== 'en-US');

  // --- 1. PRODUCT LIST CSV ---
  let pHeaders = ['SKU'];
  if (hasDistinctEn) pHeaders.push('Name en-US');
  pHeaders.push(`Name ${marketHeaderCode}`);
  if (mConfig.extra) mConfig.extra.forEach(lang => pHeaders.push(`Name ${lang}`));

  if (hasDistinctEn) pHeaders.push('Description en-US');
  pHeaders.push(`Description ${marketHeaderCode}`);
  if (mConfig.extra) mConfig.extra.forEach(lang => pHeaders.push(`Description ${lang}`));

  pHeaders.push('Sub-category code', 'Provider IDs', 'Tags', 'Option groups', 'External image URL', 'Selling price');

  let productListCsv = BOM + pHeaders.map(esc).join(",") + "\n";
  
  // Build Category, Product, Group and Option Slug ID Maps (one category per product; the name is never split on commas)
  const categoryUuidMap = new Map();
  data.products.forEach(p => {
      const catClean = clean(p.category);
      if (catClean && !categoryUuidMap.has(catClean)) {
          categoryUuidMap.set(catClean, generateSlugId(catClean, '1'));
      }
  });

  const productUuidToSlugMap = new Map();
  data.products.forEach(p => {
      const pName = p.name_market || p.name_en || "product";
      productUuidToSlugMap.set(p.product_uuid, generateSlugId(pName, '1'));
  });

  const groupUuidToSlugMap = new Map();
  data.optionGroups.forEach(g => {
      groupUuidToSlugMap.set(g.group_uuid, g.group_uuid);
  });

  const optionUuidToSlugMap = new Map();
  data.options.forEach(o => {
      const skuVal = (o.sku && String(o.sku).trim() !== '' && String(o.sku).trim() !== 'null') ? String(o.sku).trim() : o.option_uuid;
      optionUuidToSlugMap.set(o.option_uuid, skuVal);
  });
  let skuCounter = 1;
  data.products.forEach(p => {
      let row = [];
      row.push(String(skuCounter++));
      if (hasDistinctEn) row.push(clean(p.name_en));
      row.push(clean(p.name_market));

      if (mConfig.extra) {
          mConfig.extra.forEach(lang => {
              row.push(clean(p.extras && p.extras[lang] ? p.extras[lang].name : ''));
          });
      }

      if (hasDistinctEn) row.push(clean(p.description_en));
      row.push(clean(p.description_market));

      if (mConfig.extra) {
          mConfig.extra.forEach(lang => {
              row.push(clean(p.extras && p.extras[lang] ? p.extras[lang].desc : ''));
          });
      }

      row.push(categoryUuidMap.get(clean(p.category)) || '');

      row.push(clean(providerId));
      row.push(clean(p.tags));

      const uniqueGroupUuids = [...new Set(p.option_group_uuids || [])];
      const uniqueGroupSlugs = uniqueGroupUuids.map(uuid => groupUuidToSlugMap.get(uuid) || uuid);
      row.push(clean(uniqueGroupSlugs.join(',')));

      let img = p.original_link || '';
      if (!img && p.image && !p.image.startsWith('=IMAGE')) img = p.image;
      if (!img && p.image && p.image.startsWith('=IMAGE')) {
          const match = p.image.match(/"([^"]+)"/);
          if (match) img = match[1];
      }
      row.push(clean(img));

      row.push(clean(p.price));

      productListCsv += row.map(esc).join(",") + "\n";
  });

  // --- 2. CATEGORIES CSV ---
  let cHeaders = ['Category ID', 'Subcategory ID'];
  if (hasDistinctEn) cHeaders.push('Name en-US');
  cHeaders.push(`Name ${marketHeaderCode}`);
  if (mConfig.extra) mConfig.extra.forEach(lang => cHeaders.push(`Name ${lang}`));

  let categoriesCsv = BOM + cHeaders.map(esc).join(",") + "\n";

  categoryUuidMap.forEach((catId, catName) => {
      let row = [];
      row.push(catId);
      row.push('');
      if (hasDistinctEn) row.push('');
      row.push(clean(catName));

      if (mConfig.extra) mConfig.extra.forEach(() => row.push(''));

      categoriesCsv += row.map(esc).join(",") + "\n";
  });

  // --- 3. OPTION GROUP WITH OPTIONS LIST CSV ---
  let oHeaders = [
      'Type: OPTION/OPTION_GROUP', 'Option SKU', 'Option Tags', 'Option Selling Price',
      'Option Group External IDs'
  ];
  if (hasDistinctEn) oHeaders.push('Name en-US');
  oHeaders.push(`Name ${marketHeaderCode}`);
  if (mConfig.extra) mConfig.extra.forEach(lang => oHeaders.push(`Name ${lang}`));

  oHeaders.push(
      'Option Group External ID', 'Option Group Type', 'Option Group Is Required',
      'Option Group Min Quantity', 'Option Group Max Quantity', 'Option Group Quantity Each', 'Option Skus'
  );

  let ogExpandedCsv = BOM + oHeaders.map(esc).join(",") + "\n";

  let optionRowsData = [];
  let groupRowsData = [];
  let processedOptionSkus = new Set();

  data.optionGroups.forEach(g => {
      let gRow = [];
      gRow.push('OPTION_GROUP');
      gRow.push('');
      gRow.push('');
      gRow.push('');
      gRow.push('');
      
      let csvCleanGroupNameEn = g.group_name_en ? String(g.group_name_en).split('__SIG__')[0].trim() : '';
      let csvCleanGroupNameMkt = g.group_name_market ? String(g.group_name_market).split('__SIG__')[0].trim() : 'Options';
      
      if (hasDistinctEn) gRow.push(clean(csvCleanGroupNameEn));
      gRow.push(clean(csvCleanGroupNameMkt));

      if (mConfig.extra) {
          mConfig.extra.forEach(lang => {
              gRow.push(clean(g.extras && g.extras[lang] ? g.extras[lang].name : ''));
          });
      }

      gRow.push(clean(groupUuidToSlugMap.get(g.group_uuid) || g.group_uuid));
      gRow.push(clean(g.type || 'multiselect'));
      const required = (parseInt(g.min) > 0) ? 'TRUE' : 'FALSE';
      gRow.push(required);
      gRow.push(g.min !== undefined && g.min !== "" ? String(g.min) : "0");
      gRow.push(g.max_total !== undefined && g.max_total !== "" ? String(g.max_total) : "0");
      gRow.push(g.each_max !== undefined && g.each_max !== "" ? String(g.each_max) : "1");

      const optsInGroup = data.options.filter(o => o._internal_group_uuids && o._internal_group_uuids.has(g.group_uuid));
      const skuList = optsInGroup.map(o => optionUuidToSlugMap.get(o.option_uuid) || o.option_uuid).filter(Boolean).join(',');
      gRow.push(clean(skuList));

      groupRowsData.push(gRow.map(esc).join(","));

      optsInGroup.forEach(o => {
          const optionSku = optionUuidToSlugMap.get(o.option_uuid) || o.option_uuid;
          
          if (processedOptionSkus.has(optionSku)) return;
          processedOptionSkus.add(optionSku);

          let associatedGroupSlugs = [];
          if (o._internal_group_uuids) {
              associatedGroupSlugs = Array.from(o._internal_group_uuids).map(gUuid => {
                  return groupUuidToSlugMap.get(gUuid) || gUuid;
              }).filter(Boolean);
          }

          let oRow = [];
          oRow.push('OPTION');
          oRow.push(clean(optionSku)); 
          oRow.push(clean(o.tags));
          let priceVal = clean(o.price_mod);
          if (priceVal === '') priceVal = '0'; 
          oRow.push(priceVal);
          
          oRow.push(clean(associatedGroupSlugs.join(','))); 
          
          if (hasDistinctEn) oRow.push(clean(o.option_name_en));
          oRow.push(clean(o.option_name_market));

          if (mConfig.extra) {
              mConfig.extra.forEach(lang => {
                  oRow.push(clean(o.extras && o.extras[lang] ? o.extras[lang].name : ''));
              });
          }

          oRow.push('');
          oRow.push('');
          oRow.push('');
          oRow.push('');
          oRow.push('');
          oRow.push('');
          oRow.push('');

          optionRowsData.push(oRow.map(esc).join(","));
      });
  });

  // COMPILE FINAL CSV: Options First, Groups Second
  if (optionRowsData.length > 0) {
      ogExpandedCsv += optionRowsData.join("\n") + "\n";
  }
  if (groupRowsData.length > 0) {
      ogExpandedCsv += groupRowsData.join("\n") + "\n";
  }


  // --- 4. TELEMETRY & BACKUP TRIGGER ---
  // Only run if we actually have a Case ID
  if (caseId && caseId !== "") {
      console.log(`✅ Triggering Telemetry End for ID: ${caseId}`);
      updateTelemetryEnd(caseId);

      const csvFiles = [
          { name: 'Product_List.csv', content: productListCsv },
          { name: 'Categories.csv', content: categoriesCsv },
          { name: 'Option_Group_with_options_list.csv', content: ogExpandedCsv }
      ];

      // The Drive backup is optional. Set Script Property EXPORT_BACKUP_ENABLED to "false" to skip it for everyone.
      if (irisIsExportBackupEnabled_()) {
          try {
              backupToDrive(caseId, csvFiles);
          } catch (e) {
              console.warn("Backup failed: " + e.message);
          }
      } else {
          console.log("ℹ️ CSV Drive backup is switched off (EXPORT_BACKUP_ENABLED=false). Skipped.");
      }
  } else {
      console.error("❌ Case ID is EMPTY. Skipping Timestamp.");
  }

  return {
    product_list: productListCsv,
    categories: categoriesCsv,
    option_groups_expanded: ogExpandedCsv
  };
}


// ==========================================
// 📡 NEW: TELEMETRY, IMAGES & JSON PARSER
// ==========================================

// ==========================================
// 📡 NEW: TELEMETRY, IMAGES & JSON PARSER
// ==========================================

// Updated arguments to include caseId, startDate, and endDate
function sendIrisTelemetry(domain, user, parseTimeStr, stats, caseId, startDate, endDate) {
  const formId = "1FAIpQLSeGmAb44GXA1WQTz5-IAhDrfifVzCyZDc6JP7nr4OkLX1bvGg"; 
  const entryUserEmail = "entry.1122438260";
  
  const formatDuration = (seconds) => {
    const h = Math.floor(seconds / 3600).toString().padStart(2, '0');
    const m = Math.floor((seconds % 3600) / 60).toString().padStart(2, '0');
    const s = (seconds % 60).toString().padStart(2, '0');
    return `${h}:${m}:${s}`;
  };

  const scrapeDuration = parseFloat(parseTimeStr || "0") / 1000;
  const totalDuration = Math.round(scrapeDuration + 5); 

  // Optional: Added new fields to JSON payload for debugging consistency
  const logPayload = {
     v: 3, timestamp: new Date().toISOString(), domain: domain,
     stats: stats,
     case_id: caseId, 
     perf: { scrape_s: Math.round(scrapeDuration), process_s: 5, total_duration_s: totalDuration }
  };

  let params = `&entry.72913222=${stats.total}`;
  params += `&entry.655370885=${stats.success_img}`;
  params += `&entry.58194352=${stats.categories}`;
  params += `&entry.1871610000=${stats.desc_count}`;
  params += `&entry.68335769=${stats.price_count}`;
  params += `&entry.721760051=${formatDuration(totalDuration)}`;
  params += `&entry.827981393=${encodeURIComponent(domain)}`;
  params += `&${entryUserEmail}=${encodeURIComponent(user)}`;
  
  // --- NEW FIELDS ADDED BELOW ---
  params += `&entry.1969738844=${encodeURIComponent(caseId || "")}`;      // Case ID
  params += `&entry.1816336337=${encodeURIComponent(startDate || "")}`;   // Start Date
  params += `&entry.1678124217=${encodeURIComponent(endDate || "")}`;     // End Date
  // ------------------------------

  params += `&entry.486827650=${encodeURIComponent(JSON.stringify(logPayload))}`;

  try {
     UrlFetchApp.fetch(`https://docs.google.com/forms/d/e/${formId}/formResponse?${params}`, {muteHttpExceptions: true});
  } catch(e) {
     console.error("Telemetry fetch failed", e);
  }
}
function downloadImagesToDrive(items, sourceUrl) {
  const dateStr = Utilities.formatDate(new Date(), Session.getScriptTimeZone(), "yyyy-MM-dd_HHmm");
  const storeName = sourceUrl.split('stores/')[1]?.split('?')[0] || "Unknown_Store";
  const folderName = `📸 Iris_Images_${storeName}_${dateStr}`;
  
  const folder = DriveApp.createFolder(folderName);
  const blobs = [];
  let success = 0;
  const maxImages = 400; 
  let processed = 0;
  
  // 1. TRACKER: Object to store how many times a name has appeared
  const nameTracker = {}; 

  for (const item of items) {
    if (processed >= maxImages) break;
    if (!item.image || item.image.length < 5 || item.image.includes('.svg')) continue;

   try {
      let blob;
      // Check if it's a Google Drive link
      const driveMatch = item.image.match(/drive\.google\.com\/(?:file\/d\/|open\?id=|thumbnail\?id=|uc\?.*?id=)([a-zA-Z0-9_-]+)/);
      
      if (driveMatch && driveMatch[1]) {
         // 🚀 NATIVE DRIVE BYPASS: Ask Google Drive directly for the raw file bytes!
         blob = DriveApp.getFileById(driveMatch[1]).getBlob();
      } else {
         // Standard website image fetch
         const response = UrlFetchApp.fetch(item.image, {muteHttpExceptions: true});
         if (response.getResponseCode() === 200) {
            blob = response.getBlob();
         }
      }

      if (blob) {
         // 2. SANITIZE: Create the base name without extension
         let baseName = (item.name || "item").replace(/[^a-z0-9]/gi, '_').substring(0, 50);
         
         // 3. CHECK DUPLICATES:
         if (nameTracker[baseName]) {
             nameTracker[baseName]++; 
             baseName = baseName + "_" + nameTracker[baseName];
         } else {
             nameTracker[baseName] = 1;
         }

         // 4. SET NAME: Add extension
         const finalName = baseName + ".jpg";
         blob.setName(finalName);
         
         blobs.push(blob);
         success++;
         processed++;
      }
    } catch(e) {
      console.warn("Failed to download: " + item.name + " | Error: " + e.message);
    }
  }

  if (blobs.length > 0) {
    // Now safe to zip because all names are unique
    const zipBlob = Utilities.zip(blobs, `${folderName}.zip`);
    folder.createFile(zipBlob);
    return `📦 Saved ${success} images to Drive Folder: "${folderName}"`;
  }
  return "⚠️ No images found to download.";
}

/**
 * 🛠️ PROMOTIONAL CATEGORY DETECTOR & DIACRITIC SANITIZER
 * Multilingual support: EN, PT, RO, PL, CZ, SK, BG, UA, GR, LT, LV, EE
 */
function isPromoCategory(catName) {
    if (!catName) return false;
    
    const clean = String(catName)
        .normalize("NFD")
        .replace(/[\u0300-\u036f]/g, "")
        .toLowerCase()
        .trim();

    // Includes Latin, Cyrillic (BG/UA/RU), and Greek (GR) keywords
    const promoRegex = /\b(deal|deals|promo|promos|promotii|promotie|promotion|promotions|offer|offers|oferta|oferte|sale|sales|discount|discounts|reducere|reduceri|campaign|campaigns|special|specials|akcija|akcije|akcijos|promocja|promocje|top|best|bestseller|bestsellers|best seller|best sellers|featured|banner|good deals|super deals|combos|popust|desconto|descontos|novidades|novidade|noutati|noutate|new menu|meniu nou|new|cele mai vandute|cele mai vandut|top vandute|top sales|most ordered|artigos em destaque|destaque|buy 1 get 1|buy 1|z mysla o tobie|good one|mostly very good|vsechny polozky|най-продавани|най продавани|най-поръчвани|най поръчвани|популярни|популярни ястия|хіт продажів|хіт продажив|хит продаж|δημοφιλη|δημοφιλή)\b/i;

    return promoRegex.test(clean);
}

/**
 * 🛠️ NORMALIZE STRINGS FOR DUPLICATE & MULTI-CATEGORY LOOKUPS
 * Strips trademark symbols (®, ™) and non-breaking spaces.
 */
function normalizeForComparison(str) {
    if (!str) return "";
    return String(str)
        .replace(/[\u00A0\r\n\t]/g, " ")
        .replace(/[®™]/g, "")
        .replace(/\s+/g, " ")
        .trim()
        .toLowerCase();
}

/**
 * 📦 PARSE SCRAPER JSON WITH DYNAMIC MULTI-CATEGORY & PROMO ISOLATION
 */
function parseIrisScraperJson(item, productMap, globalGroups, globalOptions, market, mConfig) {
    const rawName = item.name || item.dish_name || item.title || "Unknown";
    const name = applyCasingRules(rawName, market);
    const desc = (item.desc || item.description || "").trim();
    const price = parsePriceV3(item.price || item.amount || "0");
    const cat = (item.cat || item.category || item.section || "General").trim();
    const imgUrl = item.image || item.image_url || item.img || "";
    const imgVal = (imgUrl && imgUrl.startsWith('http')) ? `=IMAGE("${imgUrl}")` : "";
    const itemSku = (item.sku && String(item.sku).trim() !== "null") ? String(item.sku).trim() : "";

    const cleanItemName = normalizeForComparison(name);

    // Helper: a single category goes to Primary Category, or to Tags when it is a promo category.
    const separateCategories = (catString) => {
        const c = String(catString || '').trim();
        if (!c || c === "General") return { real: "", promo: "" };
        return isPromoCategory(c) ? { real: "", promo: c } : { real: c, promo: "" };
    };

    let pUUID;

    {
        // --- NEW PRODUCT REGISTRATION (always) ---
        pUUID = Utilities.getUuid();
        
        const separated = separateCategories(cat);
        let primaryCat = separated.real;
        let initialTag = separated.promo;
        
        // Preserve explicit dietary tags from Gemini if provided
        const explicitTags = (item.tags || "").trim();
        if (explicitTags) {
            initialTag = initialTag ? `${initialTag}, ${explicitTags}` : explicitTags;
        }

        let row = [];
        row.push(pUUID);      // 0: Product UUID
        row.push(itemSku);    // 1: SKU
        row.push(imgVal);     // 2: Image Formula
        row.push(price);      // 3: Price
        row.push(primaryCat); // 4: Primary Category (Real food categories)
        row.push(name);       // 5: Name (Market)

        if (mConfig.hasEn) row.push('');
        if (mConfig.extra) mConfig.extra.forEach(() => row.push(''));

        row.push(desc);    
        if (mConfig.hasEn) row.push('');
        if (mConfig.extra) mConfig.extra.forEach(() => row.push(''));

        row.push(initialTag); // Tags (Stores promo categories + explicit tags)
        row.push(imgUrl);     // Original Link
        row.push('');         // Option Groups Placeholder

        productMap.set(pUUID, row);
    }

    // --- OPTION PARSING LOGIC (Connects modifiers to pUUID) ---
    const rawOptions = item.options || item.modifiers || item.option_groups || [];
    if (rawOptions && Array.isArray(rawOptions)) {
        rawOptions.forEach(opt => {
            const oName = (opt.name || opt.option_name || "").trim();
            const oPrice = parsePriceV3(String(opt.price || opt.price_mod || "0"));
            
            if (!oName && oPrice === 0) return;

            const gName = (opt.group || opt.group_name || opt.category || "Modifiers").trim();
            
            // Fallback signature for PDF/Image document scrapes where Gemini omitted hash
            let gSig = opt.group_content_signature || opt.signature || "";
            if (!gSig) {
                let h = 0;
                for (let i = 0; i < gName.length; i++) {
                    h = ((h << 5) - h) + gName.charCodeAt(i);
                    h = h & 0xFFFFFFFF;
                }
                gSig = "sig_" + Math.abs(h);
            }
            const uniqueGroupKey = `${gName}__SIG__${gSig}`;

            const gMin = (opt.group_min !== undefined && opt.group_min !== null) ? Number(opt.group_min) : 0;
            const gMax = (opt.group_max !== undefined && opt.group_max !== null) ? Number(opt.group_max) : 0;
            const gEachMax = (opt.group_each_max !== undefined && opt.group_each_max !== null) ? Number(opt.group_each_max) : 1;
            const gType = opt.group_type || ((gEachMax > 1) ? 'counter' : 'multiselect');

            let gUUID;
            if (globalGroups.has(uniqueGroupKey)) {
                const gObj = globalGroups.get(uniqueGroupKey);
                gObj.linkedProducts.add(pUUID);
                
                if (gMin > 0 && gObj.min === 0) gObj.min = gMin;
                if (gMax > 0 && gObj.max_total === 0) gObj.max_total = gMax;
                if (gEachMax > 1 && gObj.each_max === 1) {
                    gObj.each_max = gEachMax;
                    gObj.type = 'counter';
                }
                gUUID = gObj.uuid;
            } else {
                gUUID = generateSlugId(uniqueGroupKey, '1');
                globalGroups.set(uniqueGroupKey, { 
                    uuid: gUUID, 
                    linkedProducts: new Set([pUUID]), 
                    displayName: gName,
                    type: gType,
                    min: gMin,
                    max_total: gMax,
                    each_max: gEachMax
                });
            }

            const oKey = `${oName}|${oPrice}`;
            const optSlugId = generateSlugId(oName, String(oPrice).replace('.', '_'));

            if (globalOptions.has(oKey)) {
                globalOptions.get(oKey).linkedGroups.add(gUUID);
            } else {
                globalOptions.set(oKey, { 
                    uuid: optSlugId, 
                    name: oName || "Unnamed Option", 
                    price: oPrice, 
                    linkedGroups: new Set([gUUID]) 
                });
            }
        });
    }
}

function authorizeDriveAccess() {
  DriveApp.getRootFolder(); // This line forces the permission prompt
  console.log("Drive Access Authorized! ✅");
}

// ==========================================
// 🛠️ ADMIN SYSTEM PROVISIONING
// ==========================================

function installSystem() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const ui = SpreadsheetApp.getUi();
  
  // 1. Create ADMIN_USERS Sheet
  let adminSheet = ss.getSheetByName('ADMIN_USERS');
  if (!adminSheet) {
    adminSheet = ss.insertSheet('ADMIN_USERS');
    adminSheet.appendRow(['User Email', 'Buffer ID', 'Buffer Name', 'Date Created']);
    adminSheet.setFrozenRows(1);
    adminSheet.getRange("A1:D1").setFontWeight("bold").setBackground("#ddd");
    // Protect this sheet so only you can edit it
    const protection = adminSheet.protect().setDescription('Admin Routing Table');
    protection.removeEditors(protection.getEditors());
    protection.addEditor(Session.getEffectiveUser());
  }

  // 2. Create Drive Folder
  const props = PropertiesService.getScriptProperties();
  let folderId = props.getProperty('BUFFER_FOLDER_ID');
  let folder;
  
  if (folderId) {
    try { folder = DriveApp.getFolderById(folderId); } catch(e) {}
  }
  
  if (!folder) {
    folder = DriveApp.createFolder("📂 Iris Buffers (DO NOT DELETE)");
    props.setProperty('BUFFER_FOLDER_ID', folder.getId());
  }

  ui.alert("✅ System Installed!\n\n1. 'ADMIN_USERS' sheet created.\n2. Drive Folder created.\n\nYou can now use 'Provision New User'.");
}

function provisionUserUI() {
  const ui = SpreadsheetApp.getUi();
  const response = ui.prompt('Add New Agent', 'Enter the agent\'s Google Email:', ui.ButtonSet.OK_CANCEL);
  
  if (response.getSelectedButton() == ui.Button.OK) {
    const email = response.getResponseText().trim();
    if(email) irisProvisionFromMenu_(email);
  }
}

function createBufferForUser(email) {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const adminSheet = ss.getSheetByName('ADMIN_USERS');
  
  // Check duplicates
  const data = adminSheet.getDataRange().getValues();
  if (data.some(r => r[0].toString().toLowerCase() === email.toLowerCase())) {
    SpreadsheetApp.getUi().alert('⚠️ This user already has a buffer assigned.');
    return;
  }

  // Get Folder
  const folderId = PropertiesService.getScriptProperties().getProperty('BUFFER_FOLDER_ID');
  if(!folderId) return SpreadsheetApp.getUi().alert('Please run "Install System" first.');
  const folder = DriveApp.getFolderById(folderId);

  // 1. Make a Copy of the Master (This preserves Config, structure, etc.)
  // We name it specifically for them
  const newFileName = `Iris Buffer - ${email}`;
  const newFile = DriveApp.getFileById(ss.getId()).makeCopy(newFileName, folder);
  
  // 2. Share it with them (Editor access is required for the script to write to it as them)
  newFile.addEditor(email);

  // 3. Clean the new sheet (Remove Admin tabs from their view if desired)
  const newSS = SpreadsheetApp.openById(newFile.getId());
  const sheetAdmin = newSS.getSheetByName('ADMIN_USERS');
  if(sheetAdmin) newSS.deleteSheet(sheetAdmin); // They don't need the routing table in their buffer
  
  // 4. Log to Database
  adminSheet.appendRow([email, newFile.getId(), newFileName, new Date()]);
  
  SpreadsheetApp.getUi().alert(`✅ User Provisioned!\n\nUser: ${email}\nBuffer Created: ${newFileName}\n\nThey can now access the Web App.`);
}



/**
 * 🛠️ CASING ENFORCER
 * Applies market-specific casing rules automatically.
 */
function applyCasingRules(text, market, isEnglish = false) {
  if (!text) return "";
  
  // 1. English is ALWAYS Title Case
  if (isEnglish) return toTitleCase(text);

  // 2. Define Sentence Case Markets (First letter Big, rest small)
  const sentenceMarkets = ['LT', 'RU', 'SK', 'PL', 'EE', 'UA', 'BG', 'CZ'];
  
  if (sentenceMarkets.includes(market)) {
    // Logic: "BURGER KING" -> "Burger king"
    return text.charAt(0).toUpperCase() + text.slice(1).toLowerCase();
  } else {
    // 3. Title Case for everyone else (PT, RO, ES, etc.)
    return toTitleCase(text);
  }
}

// ==========================================
// 🧠 NANO-AI TRAINING & HEALING SYSTEM
// ==========================================

function getUserEmail() {
  return Session.getActiveUser().getEmail();
}

/**
 * Initializes the Nano-AI Database Structure
 */
function setupNanoDatabase() {
  var sheetId = '1U7T2HRxW6ZDVNC5_QS7HIqR1DgogmjunCgK50HF9iH8';
  var ss = SpreadsheetApp.openById(sheetId);

  var sheetName = 'Nano_Brain';
  var sheet = ss.getSheetByName(sheetName);

  if (!sheet) {
    sheet = ss.insertSheet(sheetName);
    // Headers: Domain, Type, Field, Selector, Fingerprint, Confidence, LastUpdated
    sheet.appendRow(['Domain', 'Type', 'Field', 'Selector', 'Fingerprint', 'Confidence', 'LastUpdated']);
    sheet.setFrozenRows(1);
    sheet.getRange(1, 1, 1, 7).setFontWeight('bold').setBackground('#E6E6FA');
    SpreadsheetApp.getUi().alert("✅ Nano_Brain initialized successfully!");
  } else {
    SpreadsheetApp.getUi().alert("⚠️ Nano_Brain already exists.");
  }
}

/**
 * Saves Training Data (Fingerprints) to Nano_Brain
 */
function saveTrainingConfig(jsonString) {
  var sheetId = '1U7T2HRxW6ZDVNC5_QS7HIqR1DgogmjunCgK50HF9iH8';
  var ss = SpreadsheetApp.openById(sheetId);
  var sheet = ss.getSheetByName('Nano_Brain');

  if (!sheet) return "Error: Nano_Brain not initialized. Run Setup first.";

  var newConfig = JSON.parse(jsonString);
  if (!Array.isArray(newConfig)) newConfig = [newConfig];

  var data = sheet.getDataRange().getValues();
  // Multi-map to check domain configuration pairings safely
  var existingRecords = data.slice(1).map((row, idx) => ({
    rowNum: idx + 2,
    key: row[0] + '|' + row[1] + '|' + row[2],
    selector: String(row[3]).trim()
  }));

  var timestamp = new Date();

  newConfig.forEach(function(item) {
    var domain = item.domain || 'General';
    var type = item.type || 'General';
    var field = item.field;
    var selector = String(item.selector || "").trim();
    var fingerprint = JSON.stringify(item.fingerprint || {});

    var key = domain + '|' + type + '|' + field;

    // Find if the exact same selector configuration exists under this key
    var perfectMatch = existingRecords.find(r => r.key === key && r.selector === selector);

    if (perfectMatch) {
      // If it exists exactly, just update metrics/fingerprint parameters safely
      sheet.getRange(perfectMatch.rowNum, 5).setValue(fingerprint);
      sheet.getRange(perfectMatch.rowNum, 6).setValue(100);
      sheet.getRange(perfectMatch.rowNum, 7).setValue(timestamp);
    } else {
      // If the selector is different, append it to allow concurrent tracking!
      sheet.appendRow([domain, type, field, selector, fingerprint, 100, timestamp]);
      // Update local memory map array layout to prevent duplicating within the same batch pass
      existingRecords.push({ rowNum: sheet.getLastRow(), key: key, selector: selector });
    }
  });

  return "✅ Training Data Saved to Brain!";
}

/**
 * Updates a selector when the client self-heals (Confidence Decay & Auto-Eviction Edition)
 */
function healSelector(domain, type, field, newSelector, fingerprint, isFailurePenalty) {
  var sheetId = '1U7T2HRxW6ZDVNC5_QS7HIqR1DgogmjunCgK50HF9iH8';
  var ss = SpreadsheetApp.openById(sheetId);
  var sheet = ss.getSheetByName('Nano_Brain');

  if (!sheet) return "Error: Brain not found.";

  var timestamp = new Date();
  var data = sheet.getDataRange().getValues();
  var fpString = fingerprint || '{}';

  for (var i = 1; i < data.length; i++) {
    if (data[i][0] === domain && data[i][1] === type && data[i][2] === field) {
      var currentConfidence = Number(data[i][5]) || 100;

      if (isFailurePenalty) {
        currentConfidence -= 25; // Penalty when Layer 5 AI healing is forced
      } else {
        currentConfidence = Math.min(100, currentConfidence + 5); // Reward for valid extraction
      }

      if (currentConfidence < 30) {
        sheet.deleteRow(i + 1);
        Logger.log("🗑️ AUTO-EVICTED DEAD SELECTOR: " + domain + " > " + field + " (Confidence < 30)");
        return "🗑️ Selector Evicted (Confidence < 30): " + domain + " -> " + field;
      } else {
        sheet.getRange(i + 1, 4).setValue(newSelector);
        sheet.getRange(i + 1, 5).setValue(fpString);
        sheet.getRange(i + 1, 6).setValue(currentConfidence);
        sheet.getRange(i + 1, 7).setValue(timestamp);
        return "✅ Selector Healed (Confidence: " + currentConfidence + "): " + domain + " -> " + field;
      }
    }
  }

  if (!isFailurePenalty) {
    // If not found and not a penalty, append with initial 100 Confidence
    sheet.appendRow([domain, type, field, newSelector, fpString, 100, timestamp]);
    return "✅ New Selector Learned: " + domain + " -> " + field;
  }

  return "⚠️ Penalty ignored for unrecorded selector.";
}

// ==========================================
// 📡 TELEMETRY HELPERS & BACKUP
// ==========================================



function updateTelemetryEnd(caseId) {
  try {
    // 1. SETUP
    const sheetId = '13wZKsVVWwfG2dC8FS8hJ8rIOSdhU4BarPOcLhN1Ut78';
    const ss = SpreadsheetApp.openById(sheetId);
    const sheet = ss.getSheetByName('Form Responses 1');
    if (!sheet) {
      console.error("❌ Sheet 'Form Responses 1' not found.");
      return;
    }

    // 2. DETECT COLUMNS (Smart Mode)
    const headers = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0];
    
    // Look for headers containing "case" and "end"
    let colCaseId = headers.findIndex(h => String(h).toLowerCase().includes("case")) + 1;
    let colEndDate = headers.findIndex(h => String(h).toLowerCase().includes("end")) + 1;

    // 3. FALLBACK (If headers not found, use K=11 and M=13)
    if (colCaseId === 0) {
       console.warn("⚠️ Header 'Case ID' not found. Defaulting to Column 11 (K).");
       colCaseId = 11;
    }
    if (colEndDate === 0) {
       console.warn("⚠️ Header 'End Date' not found. Defaulting to Column 13 (M).");
       colEndDate = 13;
    }

    console.log(`🔍 Searching for Case ID: "${caseId}" in Column ${colCaseId}. Writing to Column ${colEndDate}.`);

    // 4. FIND AND UPDATE
    const lastRow = sheet.getLastRow();
    const startRow = Math.max(1, lastRow - 500); // Search last 500 rows
    const data = sheet.getRange(startRow, colCaseId, lastRow - startRow + 1, 1).getValues();

    let targetRow = -1;
    const searchId = String(caseId).trim().toLowerCase();

    // Loop backwards
    for (let i = data.length - 1; i >= 0; i--) {
       const cellValue = String(data[i][0]).trim().toLowerCase();
       if (cellValue === searchId) {
           targetRow = startRow + i;
           break;
       }
    }

    if (targetRow > -1) {
       const timestamp = Utilities.formatDate(new Date(), Session.getScriptTimeZone(), "MM/dd/yyyy HH:mm:ss");
       sheet.getRange(targetRow, colEndDate).setValue(timestamp);
       // Apps Script commits sheet writes when the function ends, which is AFTER this try/catch has closed.
       // flush() commits it here, so a missing permission on the telemetry sheet is caught below and never breaks the export.
       SpreadsheetApp.flush();
       console.log(`✅ SUCCESS: Stamped "${timestamp}" on Row ${targetRow}`);
    } else {
       console.warn(`❌ FAILURE: Case ID "${searchId}" not found in the last 500 rows.`);
    }

  } catch (e) {
    console.error("🔥 SYSTEM ERROR in updateTelemetryEnd: " + e.message);
  }
}

function irisIsExportBackupEnabled_() {
  return String(PropertiesService.getScriptProperties().getProperty('EXPORT_BACKUP_ENABLED') || 'true').toLowerCase() !== 'false';
}

function backupToDrive(caseId, files) {
   const parentFolderId = irisGetExportFolderId_();
   const parentFolder = DriveApp.getFolderById(parentFolderId);

   const folderName = String(caseId).trim();
   let caseFolder;

   const iter = parentFolder.getFoldersByName(folderName);
   if (iter.hasNext()) {
       caseFolder = iter.next();
   } else {
       caseFolder = parentFolder.createFolder(folderName);
   }

   files.forEach(f => {
       caseFolder.createFile(f.name, f.content, MimeType.CSV);
   });
}


// ==========================================
// 🕷️ VULGAR WORDS SPIDER ENGINE & CONFIGURATION
// ==========================================
// 💡 PASTE YOUR VULGAR WORDS GOOGLE SPREADSHEET ID HERE:
const VULGAR_WORDS_SPREADSHEET_ID = '1hAiiMhSApTAYQT9H1Ck2_xNyyu45ngoPsjn3vdfyjsA';

/**
 * Maps market country codes to full country names and vice-versa for spreadsheet tab lookups.
 */
function resolveMarketToSheetName(marketCode) {
  if (!marketCode) return 'GENERIC';
  const m = String(marketCode).toUpperCase().trim();
  const map = {
    'PT': 'Portugal',
    'PL': 'Poland',
    'RO': 'Romania',
    'CZ': 'Czech Republic',
    'SK': 'Slovakia',
    'LT': 'Lithuania',
    'EE': 'Estonia',
    'LV': 'Latvia',
    'UA': 'Ukraine',
    'BG': 'Bulgaria',
    'CY': 'Cyprus',
    'CY-EN': 'Cyprus',
    'ES': 'Spain',
    'AZ': 'Azerbaijan',
    'MT': 'Malta',
    'GH': 'Ghana',
    'KE': 'Kenya',
    'EN': 'English',
    'GENERIC': 'Generic'
  };
  return map[m] || m;
}

/**
 * 🕷️ Retrieves vulgar / prohibited words for a given market from the dedicated Google Sheet.
 * @param {string} market Market code (e.g., "PT", "PL", "RO", "CZ", etc.)
 * @param {boolean} forceRefresh If true, bypasses script cache and reloads live from the spreadsheet.
 * @return {Array<Object>} List of { word }
 */
function getVulgarWordsDictionary(market, forceRefresh) {
  const normalizedMarket = String(market || 'GENERIC').toUpperCase().trim();
  const cacheKey = 'iris_vulgar_words_' + normalizedMarket;
  const cache = CacheService.getScriptCache();
  
  if (!forceRefresh) {
    const cached = cache.get(cacheKey);
    if (cached) {
      try {
        const parsed = JSON.parse(cached);
        if (Array.isArray(parsed) && parsed.length > 0) {
          return parsed;
        }
      } catch(e) {
        console.warn("Failed to parse cached vulgar words:", e);
      }
    }
  }

  const results = [];
  if (!VULGAR_WORDS_SPREADSHEET_ID || VULGAR_WORDS_SPREADSHEET_ID.trim() === '' || VULGAR_WORDS_SPREADSHEET_ID.includes('YOUR_SPREADSHEET')) {
    console.warn("⚠️ VULGAR_WORDS_SPREADSHEET_ID not set or using placeholder.");
    return results;
  }

  try {
    const ss = SpreadsheetApp.openById(VULGAR_WORDS_SPREADSHEET_ID.trim());
    const resolvedName = typeof resolveMarketToSheetName === 'function' ? resolveMarketToSheetName(normalizedMarket) : null;
    
    // Find target sheet tab by exact code, name, or case-insensitive match
    const sheets = ss.getSheets();
    let targetSheet = sheets.find(s => {
      const sName = s.getName().trim().toUpperCase();
      return sName === normalizedMarket || (resolvedName && sName === resolvedName.toUpperCase().trim());
    });

    // Helper to read words from a sheet (all columns, row 1 onwards)
    const parseSheetWords = (sheet) => {
      if (!sheet) return;
      const data = sheet.getDataRange().getValues();
      if (!data || data.length === 0) return;
      
      for (let r = 0; r < data.length; r++) {
        for (let c = 0; c < data[r].length; c++) {
          const rawCell = String(data[r][c] || '').trim();
          if (!rawCell) continue;
          
          // Skip header row keywords
          if (r === 0) {
            const low = rawCell.toLowerCase();
            if (low === 'word' || low === 'words' || low.includes('forbidden') || low.includes('vulgar') || low.includes('palavra') || low === 'category' || low === 'notes') {
              continue;
            }
          }

          // Add clean word
          results.push({ word: rawCell });
        }
      }
    };

    if (targetSheet) {
      parseSheetWords(targetSheet);
    }

    // Also include generic / EN global profanities if different from current target
    if (normalizedMarket !== 'EN' && normalizedMarket !== 'GENERIC') {
      const genericSheet = sheets.find(s => {
        const sName = s.getName().trim().toUpperCase();
        return sName === 'EN' || sName === 'GENERIC' || sName === 'GENERAL' || sName === 'ENGLISH';
      });
      if (genericSheet && genericSheet.getName() !== (targetSheet ? targetSheet.getName() : '')) {
        parseSheetWords(genericSheet);
      }
    }

    // Cache ONLY if words were loaded
    if (results.length > 0) {
      try {
        cache.put(cacheKey, JSON.stringify(results), 600);
      } catch(cErr) {}
    } else {
      try {
        cache.remove(cacheKey);
      } catch(cErr) {}
    }

  } catch(e) {
    console.error(`[Vulgar Word Spider] Error loading words for market "${normalizedMarket}": ` + e.message);
  }

  return results;
}

/**
 * 🕷️ WORKSPACE WORD SPIDER SCANNER (Native 3-Sheet Mirror Edition)
 * Scans Product_List, Option_Group_with_options_list, and Categories directly.
 */
function runWorkspaceSpiderScan(market) {
  const ss = getDb();
  const cSheet = ss.getSheetByName('CONFIG');
  const activeMarket = market || (cSheet ? cSheet.getRange("B2").getValue() : 'GENERIC') || 'GENERIC';
  const vulgarList = getVulgarWordsDictionary(activeMarket, true);

  if (!vulgarList || vulgarList.length === 0) {
    return {
      success: false,
      market: activeMarket,
      count: 0,
      matches: [],
      error: `⚠️ Word Spider dictionary for market "${activeMarket}" returned 0 words. Please verify the Google Sheet has a tab for this market with words in Column A.`
    };
  }

  const checkText = (text) => {
    if (!text) return null;
    const str = String(text);
    for (const item of vulgarList) {
      const w = (typeof item === 'object' && item.word ? item.word : String(item)).trim();
      if (!w) continue;
      const escaped = w.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
      const regex = new RegExp('(^|[^\\p{L}\\p{N}])' + escaped + '([^\\p{L}\\p{N}]|$)', 'iu');
      if (regex.test(str)) {
        return w;
      }
    }
    return null;
  };

  const matches = [];

  // 1. Scan Product_List
  const pSheet = ss.getSheetByName('Product_List');
  if (pSheet && pSheet.getLastRow() > 1) {
    const pData = pSheet.getDataRange().getValues();
    const headers = pData[0];
    const skuIdx = headers.indexOf('SKU');
    const nameIdx = headers.findIndex(h => String(h).startsWith('Name') && !String(h).includes('en-US'));

    // Scan columns containing human text: Name, Description, Tags
    const scanCols = [];
    headers.forEach((h, idx) => {
      const strH = String(h).trim();
      if (strH.startsWith('Name') || strH.startsWith('Description') || strH === 'Tags') {
        scanCols.push(idx);
      }
    });

    for (let r = 1; r < pData.length; r++) {
      const row = pData[r];
      const uuid = skuIdx > -1 ? String(row[skuIdx] || '') : `PROD_${r}`;
      const itemTitle = nameIdx > -1 && row[nameIdx] ? String(row[nameIdx]) : `Product Row ${r + 1}`;

      for (const c of scanCols) {
        const cellVal = String(row[c] || '').trim();
        const matched = checkText(cellVal);
        if (matched) {
          matches.push({
            table: 'Product_List',
            entityBadge: '📦 Product',
            uuid: uuid,
            rowNum: r + 1,
            colNum: c + 1,
            fieldLabel: headers[c] || `Column ${c + 1}`,
            itemTitle: itemTitle,
            cellVal: cellVal,
            matchedWord: matched
          });
        }
      }
    }
  }

  // 2. Scan Option_Group_with_options_list
  const ogSheet = ss.getSheetByName('Option_Group_with_options_list');
  if (ogSheet && ogSheet.getLastRow() > 1) {
    const ogData = ogSheet.getDataRange().getValues();
    const headers = ogData[0];
    const typeIdx = headers.indexOf('Type: OPTION/OPTION_GROUP');
    const grpExtIdIdx = headers.indexOf('Option Group External ID');
    const optSkuIdx = headers.indexOf('Option SKU');
    const nameIdx = headers.findIndex(h => String(h).startsWith('Name') && !String(h).includes('en-US'));

    // Scan Name columns and Option Tags
    const scanCols = [];
    headers.forEach((h, idx) => {
      const strH = String(h).trim();
      if (strH.startsWith('Name') || strH === 'Option Tags') {
        scanCols.push(idx);
      }
    });

    for (let r = 1; r < ogData.length; r++) {
      const row = ogData[r];
      const type = String(row[typeIdx]).trim();
      const isGroup = (type === 'OPTION_GROUP');
      const uuid = isGroup
        ? (grpExtIdIdx > -1 ? String(row[grpExtIdIdx] || '') : `GRP_${r}`)
        : (optSkuIdx > -1 ? String(row[optSkuIdx] || '') : `OPT_${r}`);
      const itemTitle = nameIdx > -1 && row[nameIdx] ? String(row[nameIdx]) : `${isGroup ? 'Group' : 'Option'} Row ${r + 1}`;
      const entityBadge = isGroup ? '📑 Option Group' : '🔘 Option';

      for (const c of scanCols) {
        if (isGroup && headers[c] === 'Option Tags') continue; // Groups don't have option tags

        const cellVal = String(row[c] || '').trim();
        const matched = checkText(cellVal);
        if (matched) {
          matches.push({
            table: 'Option_Group_with_options_list',
            entityBadge: entityBadge,
            uuid: uuid,
            rowNum: r + 1,
            colNum: c + 1,
            fieldLabel: headers[c] || `Column ${c + 1}`,
            itemTitle: itemTitle,
            cellVal: cellVal,
            matchedWord: matched
          });
        }
      }
    }
  }

  // 3. Scan Categories
  const cSheetT = ss.getSheetByName('Categories');
  if (cSheetT && cSheetT.getLastRow() > 1) {
    const cData = cSheetT.getDataRange().getValues();
    const headers = cData[0];
    const catIdIdx = headers.indexOf('Category ID');
    const nameIdx = headers.findIndex(h => String(h).startsWith('Name') && !String(h).includes('en-US'));

    const scanCols = [];
    headers.forEach((h, idx) => {
      const strH = String(h).trim();
      if (strH.startsWith('Name')) {
        scanCols.push(idx);
      }
    });

    for (let r = 1; r < cData.length; r++) {
      const row = cData[r];
      const uuid = catIdIdx > -1 ? String(row[catIdIdx] || '') : `CAT_${r}`;
      const itemTitle = nameIdx > -1 && row[nameIdx] ? String(row[nameIdx]) : `Category Row ${r + 1}`;

      for (const c of scanCols) {
        const cellVal = String(row[c] || '').trim();
        const matched = checkText(cellVal);
        if (matched) {
          matches.push({
            table: 'Categories',
            entityBadge: '📁 Category',
            uuid: uuid,
            rowNum: r + 1,
            colNum: c + 1,
            fieldLabel: headers[c] || `Column ${c + 1}`,
            itemTitle: itemTitle,
            cellVal: cellVal,
            matchedWord: matched
          });
        }
      }
    }
  }

  return {
    success: true,
    market: activeMarket,
    count: matches.length,
    dictionaryWordCount: vulgarList.length,
    matches: matches
  };
}

/**
 * 💾 Batch applies cell updates from Word Spider directly to Google Sheets buffer.
 */
function batchApplySpiderFixes(fixes) {
  if (!fixes || !Array.isArray(fixes) || fixes.length === 0) return 0;
  const ss = getDb();
  let count = 0;

  fixes.forEach(f => {
    if (!f.table || !f.rowNum || !f.colNum || f.newVal === undefined) return;
    const sheet = ss.getSheetByName(f.table);
    if (sheet) {
      sheet.getRange(f.rowNum, f.colNum).setValue(f.newVal);
      count++;
    }
  });

  return count;
}

// ==========================================
// 📝 FEEDBACK SYSTEM ENGINE
// ==========================================

const TELEMETRY_SHEET_ID = '13wZKsVVWwfG2dC8FS8hJ8rIOSdhU4BarPOcLhN1Ut78';

/**
 * 🛠️ Run this ONCE from the Apps Script Editor to create the headers
 */
function createFeedbackHeaders() {
  const ss = SpreadsheetApp.openById(TELEMETRY_SHEET_ID);
  let sheet = ss.getSheetByName('Feedback');
  
  // If it doesn't exist, create it. If it does, just keep going!
  if (!sheet) {
    sheet = ss.insertSheet('Feedback');
  }

  const headers = [
    'Timestamp', 'Case ID', 'User Email', 'Accuracy (1-5)',
    'Names Status', 'Names Comment',
    'Categories Status', 'Categories Comment',
    'Prices Status', 'Prices Comment',
    'Descriptions Status', 'Descriptions Comment',
    'Images Status', 'Images Comment',
    'Option Groups Status', 'Option Groups Comment',
    'Options Status', 'Options Comment',
    'Option Names Status', 'Option Names Comment',
    'Option Prices Status', 'Option Prices Comment',
    'Sorting Status', 'Sorting Comment',
    'Categories to Avoid'
  ];

  // Clear the first row just in case there's old data, then write the headers
  sheet.getRange("A1:Y1").clear();
  sheet.getRange(1, 1, 1, headers.length).setValues([headers]).setFontWeight('bold').setBackground('#E0F2FE');
  sheet.setFrozenRows(1);
  
  return "✅ Feedback headers created successfully!";
}

/**
 * 🔍 Checks if a specific Case ID already has feedback submitted
 */
function hasFeedbackBeenGiven(caseId) {
  if (!caseId) return false;
  
  try {
    const ss = SpreadsheetApp.openById(TELEMETRY_SHEET_ID);
    const sheet = ss.getSheetByName('Feedback');
    if (!sheet) return false;

    const data = sheet.getRange(2, 2, Math.max(1, sheet.getLastRow() - 1), 1).getValues(); // Column B is Case ID
    const searchId = String(caseId).trim().toLowerCase();
    
    // Returns true if the Case ID is found in the Feedback sheet
    return data.some(row => String(row[0]).trim().toLowerCase() === searchId);
  } catch(e) {
    console.error("Error checking feedback: " + e.message);
    return false; // Fail open/closed depending on preference, defaulting to asking for feedback
  }
}

/**
 * 🚀 SUBMIT FEEDBACK TO EXTERNAL TELEMETRY SPREADSHEET
 */
function submitFeedbackData(payload) {
  try {
    // 📝 PASTE YOUR TELEMETRY GOOGLE SPREADSHEET ID HERE (From its browser URL):
    const TELEMETRY_SHEET_ID = "13wZKsVVWwfG2dC8FS8hJ8rIOSdhU4BarPOcLhN1Ut78"; 
    
    const ss = SpreadsheetApp.openById(TELEMETRY_SHEET_ID);
    let sheet = ss.getSheetByName("Feedback");
    if (!sheet) {
      throw new Error("Sheet 'Feedback' not found in Telemetry Spreadsheet.");
    }

    const data = sheet.getDataRange().getValues();
    const headers = data[0];
    const numColumns = headers.length > 29 ? headers.length : 29;

    // Create an empty row array padded to match the 29-column layout
    let rowArray = new Array(numColumns).fill("");

    // Helper: Find column index by header name
    const getColIdx = (headerName) => {
      const target = headerName.toString().trim().toLowerCase();
      return headers.findIndex(h => h.toString().trim().toLowerCase() === target);
    };

    // Helper: Set value safely in rowArray if column header exists
    const setVal = (possibleHeaders, value) => {
      for (let name of possibleHeaders) {
        let idx = getColIdx(name);
        if (idx !== -1) {
          rowArray[idx] = value;
          return;
        }
      }
    };

    // Map payload fields directly to Row 1 header text
    setVal(["Timestamp"], payload.timestamp || new Date().toLocaleString());
    setVal(["Case ID"], payload.caseId || "");
    setVal(["User Email"], payload.userEmail || Session.getActiveUser().getEmail() || "");
    setVal(["Accuracy (1-5)", "Rating (1-5)"], payload.rating || "N/A");
    setVal(["Categories to Avoid", "General Comments", "Comments"], payload.comment || "");
    setVal(["Market", "Country"], payload.market || "");
    setVal(["Provider"], payload.providerId || payload.domain || "");
    setVal(["AHT"], payload.scrapeDuration || "");
    setVal(["url", "URL", "Menu Link"], payload.targetUrl || "");

    // Append the padded row to the external Telemetry sheet
    sheet.appendRow(rowArray);

    return "✅ Feedback submitted successfully for Case ID: " + payload.caseId;
  } catch (err) {
    Logger.log("Error in submitFeedbackData: " + err.message);
    throw new Error("Failed to record feedback: " + err.message);
  }
}

/**
 * 🪄 MAGIC DRIVE LINK CONVERTER
 * Slices out the File ID and rebuilds it for raw byte export.
 */
function convertDriveLink(url) {
  if (!url) return "";
  const str = String(url).trim();
  // Catches /file/d/, /open?id=, or even already converted links
  const match = str.match(/drive\.google\.com\/(?:file\/d\/|open\?id=|thumbnail\?id=|uc\?.*?id=)([a-zA-Z0-9_-]+)/);
  if (match && match[1]) {
    // Uses Google's native secure embedding endpoint, sizing it to 1000px
    return "https://drive.google.com/thumbnail?id=" + match[1] + "&sz=w1000";
  }
  return str;
}

// ==========================================
// 🔄 NATIVE EXCEL TO CSV CONVERTER (Drive API v3)
// ==========================================
function convertExcelToCsvServer(base64Data, fileName) {
  try {
    // 1. Decode the base64 string back into a binary blob
    const blob = Utilities.newBlob(Utilities.base64Decode(base64Data), MimeType.MICROSOFT_EXCEL, fileName);
    
    // 2. Create a temporary Google Sheet from the Excel blob
    const resource = {
      name: "TEMP_IRIS_CONVERT_" + fileName, // v3 uses 'name' instead of 'title'
      mimeType: MimeType.GOOGLE_SHEETS
    };
    
    // v3 uses .create() instead of .insert()
    const tempFile = Drive.Files.create(resource, blob);
    const tempSs = SpreadsheetApp.openById(tempFile.id);
    const sheet = tempSs.getSheets()[0]; 
    
    // 3. Extract the data (using getDisplayValues to preserve date/currency formatting)
    const data = sheet.getDataRange().getDisplayValues();
    
    // 4. Convert 2D array to a CSV string natively
    let csvString = "";
    for (let i = 0; i < data.length; i++) {
      let row = data[i].map(cell => {
        let cellStr = String(cell).replace(/"/g, '""'); // Escape existing quotes
        // Wrap in quotes if it contains a comma, quote, or newline
        if (cellStr.search(/("|,|\n)/g) >= 0) {
          cellStr = `"${cellStr}"`;
        }
        return cellStr;
      });
      csvString += row.join(",") + "\n";
    }
    
    // 5. Clean up: Delete the temporary file so we don't clutter Drive
    Drive.Files.remove(tempFile.id);
    
    return csvString;
    
  } catch (e) {
    throw new Error("Could not convert Excel file. Details: " + e.message);
  }
}

/**
 * 🏷️ GENERATE SLUG-BASED READABLE ID WITH SIGNATURE
 * Example output: iris_cream_25f_1
 */
function generateSlugId(name, suffix) {
  if (!suffix) suffix = '1';
  if (!name) return 'id_' + suffix;
  
  // 1. Slugify: keep lowercase alphanumeric, convert spaces/accents to underscores
  let slug = String(name)
    .toLowerCase()
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "") // strip accents
    .replace(/[^a-z0-9\s-]/g, '') // remove special chars
    .trim()
    .replace(/[\s-]+/g, '_'); // replace spaces/dashes with underscores
  
  if (!slug) slug = 'id';

  // 2. Compute a simple hash of the name
  let hash = 0;
  for (let i = 0; i < name.length; i++) {
    hash = (hash * 33) ^ name.charCodeAt(i);
  }
  let hashHex = (hash >>> 0).toString(16);
  while (hashHex.length < 4) {
    hashHex = '0' + hashHex;
  }
  const signature = hashHex.substring(0, 4);

  return `${slug}_${signature}_${suffix}`;
}

/**
 * UI Service Access Tunnel Bridge
 * Pulls rules out of spreadsheet tabs and delivers them as a JSON structure to the browser frame
 */
function pullLiveMarketConstraints(marketCode) {
  const sheetName = resolveMarketToSheetName(marketCode);
  if (!sheetName) return null;
  return getDynamicMarketRules(sheetName);
}

/**
 * 🛠️ SAFE ROW INJECTOR
 * Maps keys dynamically to spreadsheet headers, preventing visual bugs and column shifts.
 */
function safeInsertRow(sheet, dataObject) {
  const lastCol = Math.max(1, sheet.getLastColumn());
  const rawHeaders = sheet.getRange(1, 1, 1, lastCol).getValues()[0];
  const cleanHeaders = rawHeaders.map(h => String(h).toLowerCase().trim().replace(/\s+/g, '_').replace(/[^a-z0-9_]/g, ''));
  
  const rowValues = new Array(rawHeaders.length).fill('');
  
  const sheetName = sheet.getName();
  const namePrefix = sheetName.includes('Option') ? (sheetName.includes('Group') ? 'group_name' : 'option_name') : 'name';
  
  for (let key in dataObject) {
    let val = dataObject[key];
    let index = cleanHeaders.indexOf(key);
    
    if (index === -1) {
      if (key === 'group_name') {
        index = cleanHeaders.findIndex(h => h.startsWith('group_name') && !h.endsWith('_en') && !h.endsWith('_ru') && !h.endsWith('_rus'));
      } else if (key === 'option_name') {
        index = cleanHeaders.findIndex(h => h.startsWith('option_name') && !h.endsWith('_en') && !h.endsWith('_ru') && !h.endsWith('_rus'));
      } else {
        index = cleanHeaders.findIndex(h => h.includes(key));
      }
    }
    
    if (index > -1) {
      rowValues[index] = val;
    }
  }
  
  sheet.appendRow(rowValues);
}

/**
 * 🛠️ RELATIONAL BACKFILL CONTROLLER
 * Universally creates relational Option Groups and Options entries for PT, SK, and AZ.
 */
function executeRelationalBackfill(market, uuid, value) {
  const targetSS = getDb();
  const gSheet = targetSS.getSheetByName('2_OptionGroups');
  const oSheet = targetSS.getSheetByName('3_Options');
  if (!gSheet || !oSheet) return;

  market = String(market).toUpperCase().trim();
  const mConfig = MARKET_CONFIG[market] || MARKET_CONFIG['GENERIC'];
  const hasEn = mConfig.hasEn;

  if (value === 'Taxa de Embalagem Obrigatória') {
    const groupUuid = generateSlugId('Taxa de Embalagem Obrigatória', uuid);
    const optionUuid = generateSlugId('Eco-Embalagem (Caixa/Vasilhame)', uuid);

    const gData = gSheet.getDataRange().getValues();
    const groupExists = gData.some(r => String(r[0]) === groupUuid);

    if (!groupExists) {
      const groupData = {
        'group_uuid': groupUuid,
        'linked_product_uuid': uuid,
        'type': 'Checkbox',
        'min': 0,
        'max_total': 0,
        'each_max': 0,
        'group_name': 'Taxa de Embalagem Obrigatória'
      };
      if (hasEn) groupData['group_name_en'] = 'Mandatory Packaging Fee';
      safeInsertRow(gSheet, groupData);

      const optionData = {
        'option_uuid': optionUuid,
        'sku': 'PKG-ECO',
        'linked_group_uuid': groupUuid,
        'option_name': 'Eco-Embalagem (Caixa/Vasilhame)',
        'price_mod': 0.37,
        'tags': 'packaging_fee'
      };
      if (hasEn) optionData['option_name_en'] = 'Eco-Packaging (Box/Vessel)';
      safeInsertRow(oSheet, optionData);
      
      console.log("🚀 Portugal Packaging Fee backfilled for product: " + uuid);
    }
  }

  else if (value === 'Overenie veku 18+') {
    const groupUuid = generateSlugId('Overenie veku 18+', uuid);
    const optConfirmUuid = generateSlugId('Potvrdzujem', uuid);
    const optDenyUuid = generateSlugId('Mám menej', uuid);

    const gData = gSheet.getDataRange().getValues();
    const groupExists = gData.some(r => String(r[0]) === groupUuid);

    if (!groupExists) {
      const groupData = {
        'group_uuid': groupUuid,
        'linked_product_uuid': uuid,
        'type': 'Radio',
        'min': 1,
        'max_total': 1,
        'each_max': 1,
        'group_name': 'Overenie veku 18+'
      };
      if (hasEn) groupData['group_name_en'] = 'Age Verification 18+';
      safeInsertRow(gSheet, groupData);

      const optConfirmData = {
        'option_uuid': optConfirmUuid,
        'sku': 'SK-AGE-YES',
        'linked_group_uuid': groupUuid,
        'option_name': 'Potvrdzujem, že mám viac ako 18 rokov',
        'price_mod': 0.00,
        'tags': 'alco_verified'
      };
      if (hasEn) optConfirmData['option_name_en'] = 'I confirm I am over 18 years old';
      safeInsertRow(oSheet, optConfirmData);

      const optDenyData = {
        'option_uuid': optDenyUuid,
        'sku': 'SK-AGE-NO',
        'linked_group_uuid': groupUuid,
        'option_name': 'Mám menej ako 18 rokov (Zrušiť položku)',
        'price_mod': 0.00,
        'tags': 'restricted_drop'
      };
      if (hasEn) optDenyData['option_name_en'] = 'I am under 18 years old';
      safeInsertRow(oSheet, optDenyData);

      console.log("🚀 Slovakia Age Gate backfilled for product: " + uuid);
    }
  }

  else if (value === 'Yaş Yoxlanılması 18+') {
    const groupUuid = generateSlugId('Yaş Yoxlanılması 18+', uuid);
    const optionUuid = generateSlugId('Təsdiq Edildi', uuid);

    const gData = gSheet.getDataRange().getValues();
    const groupExists = gData.some(r => String(r[0]) === groupUuid);

    if (!groupExists) {
      const groupData = {
        'group_uuid': groupUuid,
        'linked_product_uuid': uuid,
        'type': 'Radio',
        'min': 1,
        'max_total': 1,
        'each_max': 1,
        'group_name': 'Yaş Yoxlanılması 18+ (Təsdiqləndi)'
      };
      if (hasEn) groupData['group_name_en'] = 'Age Verification 18+ (Confirmed)';
      safeInsertRow(gSheet, groupData);

      const optionData = {
        'option_uuid': optionUuid,
        'sku': 'AZ-AGE-LOCK',
        'linked_group_uuid': groupUuid,
        'option_name': 'Təsdiq Edildi (Mən 18 yaşdan böyükəm)',
        'price_mod': 0.00,
        'tags': 'alco'
      };
      if (hasEn) optionData['option_name_en'] = 'Confirmed (I am over 18 years old)';
      safeInsertRow(oSheet, optionData);

      console.log("🚀 Azerbaijan Age Gate backfilled for product: " + uuid);
    }
  }

  else if (value === 'Vanuse kontroll 18+') {
    const groupUuid = generateSlugId('Vanuse kontroll 18+', uuid);
    const optConfirmUuid = generateSlugId('Kinnitan', uuid);
    const optDenyUuid = generateSlugId('Olen alla', uuid);

    const gData = gSheet.getDataRange().getValues();
    const groupExists = gData.some(r => String(r[0]) === groupUuid);

    if (!groupExists) {
      const groupData = {
        'group_uuid': groupUuid,
        'linked_product_uuid': uuid,
        'type': 'Radio',
        'min': 1,
        'max_total': 1,
        'each_max': 1,
        'group_name': 'Vanuse kontroll 18+'
      };
      if (hasEn) groupData['group_name_en'] = 'Age Verification 18+';
      safeInsertRow(gSheet, groupData);

      const optConfirmData = {
        'option_uuid': optConfirmUuid,
        'sku': 'EE-AGE-YES',
        'linked_group_uuid': groupUuid,
        'option_name': 'Kinnitan, et olen vähemalt 18-aastane',
        'price_mod': 0.00,
        'tags': 'alco_verified'
      };
      if (hasEn) optConfirmData['option_name_en'] = 'I confirm I am over 18 years old';
      safeInsertRow(oSheet, optConfirmData);

      const optDenyData = {
        'option_uuid': optDenyUuid,
        'sku': 'EE-AGE-NO',
        'linked_group_uuid': groupUuid,
        'option_name': 'Olen alla 18-aastane',
        'price_mod': 0.00,
        'tags': 'restricted_drop'
      };
      if (hasEn) optDenyData['option_name_en'] = 'I am under 18 years old';
      safeInsertRow(oSheet, optDenyData);

      console.log("🚀 Estonia Age Gate backfilled for product: " + uuid);
    }
  }

  else if (value === 'Verificare vârstă 18+') {
    const groupUuid = generateSlugId('Verificare vârstă 18+', uuid);
    const optConfirmUuid = generateSlugId('Confirm că', uuid);
    const optDenyUuid = generateSlugId('Am sub 18', uuid);

    const gData = gSheet.getDataRange().getValues();
    const groupExists = gData.some(r => String(r[0]) === groupUuid);

    if (!groupExists) {
      const groupData = {
        'group_uuid': groupUuid,
        'linked_product_uuid': uuid,
        'type': 'Radio',
        'min': 1,
        'max_total': 1,
        'each_max': 1,
        'group_name': 'Verificare vârstă 18+'
      };
      if (hasEn) groupData['group_name_en'] = 'Age Verification 18+';
      safeInsertRow(gSheet, groupData);

      const optConfirmData = {
        'option_uuid': optConfirmUuid,
        'sku': 'RO-AGE-YES',
        'linked_group_uuid': groupUuid,
        'option_name': 'Confirm că am cel puțin 18 ani',
        'price_mod': 0.00,
        'tags': 'alco_verified'
      };
      if (hasEn) optConfirmData['option_name_en'] = 'I confirm I am over 18 years old';
      safeInsertRow(oSheet, optConfirmData);

      const optDenyData = {
        'option_uuid': optDenyUuid,
        'sku': 'RO-AGE-NO',
        'linked_group_uuid': groupUuid,
        'option_name': 'Am sub 18 ani',
        'price_mod': 0.00,
        'tags': 'restricted_drop'
      };
      if (hasEn) optDenyData['option_name_en'] = 'I am under 18 years old';
      safeInsertRow(oSheet, optDenyData);

      console.log("🚀 Romania Age Gate backfilled for product: " + uuid);
    }
  }

  else if (value === 'Підтвердження віку 18+') {
    const groupUuid = generateSlugId('Підтвердження віку 18+', uuid);
    const optConfirmUuid = generateSlugId('Підтверджую', uuid);
    const optDenyUuid = generateSlugId('Мені менше', uuid);

    const gData = gSheet.getDataRange().getValues();
    const groupExists = gData.some(r => String(r[0]) === groupUuid);

    if (!groupExists) {
      const groupData = {
        'group_uuid': groupUuid,
        'linked_product_uuid': uuid,
        'type': 'Radio',
        'min': 1,
        'max_total': 1,
        'each_max': 1,
        'group_name': 'Підтвердження віку 18+'
      };
      if (hasEn) groupData['group_name_en'] = 'Age Verification 18+';
      safeInsertRow(gSheet, groupData);

      const optConfirmData = {
        'option_uuid': optConfirmUuid,
        'sku': 'UA-AGE-YES',
        'linked_group_uuid': groupUuid,
        'option_name': 'Підтверджую, що мені є 18 років',
        'price_mod': 0.00,
        'tags': 'alco_verified'
      };
      if (hasEn) optConfirmData['option_name_en'] = 'I confirm I am over 18 years old';
      safeInsertRow(oSheet, optConfirmData);

      const optDenyData = {
        'option_uuid': optDenyUuid,
        'sku': 'UA-AGE-NO',
        'linked_group_uuid': groupUuid,
        'option_name': 'Мені менше 18 років',
        'price_mod': 0.00,
        'tags': 'restricted_drop'
      };
      if (hasEn) optDenyData['option_name_en'] = 'I am under 18 years old';
      safeInsertRow(oSheet, optDenyData);

      console.log("🚀 Ukraine Age Gate backfilled for product: " + uuid);
    }
  }

  else if (value === 'Age Verification 18+') {
    const groupUuid = generateSlugId('Age Verification 18+', uuid);
    const optConfirmUuid = generateSlugId('I confirm', uuid);
    const optDenyUuid = generateSlugId('I am under', uuid);

    const gData = gSheet.getDataRange().getValues();
    const groupExists = gData.some(r => String(r[0]) === groupUuid);

    if (!groupExists) {
      const groupData = {
        'group_uuid': groupUuid,
        'linked_product_uuid': uuid,
        'type': 'Radio',
        'min': 1,
        'max_total': 1,
        'each_max': 1,
        'group_name': 'Age Verification 18+'
      };
      if (hasEn) groupData['group_name_en'] = 'Age Verification 18+';
      safeInsertRow(gSheet, groupData);

      const optConfirmData = {
        'option_uuid': optConfirmUuid,
        'sku': 'MT-AGE-YES',
        'linked_group_uuid': groupUuid,
        'option_name': 'I confirm I am over 18 years old',
        'price_mod': 0.00,
        'tags': 'alco_verified'
      };
      if (hasEn) optConfirmData['option_name_en'] = 'I confirm I am over 18 years old';
      safeInsertRow(oSheet, optConfirmData);

      const optDenyData = {
        'option_uuid': optDenyUuid,
        'sku': 'MT-AGE-NO',
        'linked_group_uuid': groupUuid,
        'option_name': 'I am under 18 years old',
        'price_mod': 0.00,
        'tags': 'restricted_drop'
      };
      if (hasEn) optDenyData['option_name_en'] = 'I am under 18 years old';
      safeInsertRow(oSheet, optDenyData);

      console.log("🚀 Malta Age Gate backfilled for product: " + uuid);
    }
  }
}


/**
 * 🔄 SYNC MASTER CONFIG & PIM BUFFERS TO ALL USER BUFFERS
 * Loops through all provisioned user spreadsheets listed in ADMIN_USERS
 * and initializes/creates the required PIM buffer sheets in each one.
 */
function syncConfigToAll() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const adminSheet = ss.getSheetByName('ADMIN_USERS');
  const ui = SpreadsheetApp.getUi();

  if (!adminSheet) {
    ui.alert("⚠️ ADMIN_USERS sheet not found. Please run '1. Install System' first.");
    return;
  }

  const data = adminSheet.getDataRange().getValues();
  if (data.length <= 1) {
    ui.alert("ℹ️ No provisioned users found in ADMIN_USERS table.");
    return;
  }

  let successCount = 0;
  let failCount = 0;

  for (let i = 1; i < data.length; i++) {
    const email = data[i][0];
    const bufferId = data[i][1];

    if (!bufferId) continue;

    try {
      const userSS = SpreadsheetApp.openById(bufferId);

      // Sync & Enforce PIM Buffer Sheets (PIM_Partner_Input, PIM_Upload, PIM_Audit_Results)
      if (typeof initPimBufferSheets === 'function') {
        initPimBufferSheets(userSS);
      }

      successCount++;
    } catch (e) {
      console.error(`Failed to sync buffer for ${email} (ID: ${bufferId}): ${e.message}`);
      failCount++;
    }
  }

  ui.alert(`✅ Sync Complete!\n\n• Updated User Buffers: ${successCount}\n• Synced Tabs: PIM_Partner_Input, PIM_Upload, PIM_Audit_Results\n• Failed/Inaccessible: ${failCount}`);
}

/**
 * 🛰️ MENU API DISCOVERY for JavaScript-rendered shops (React/Vue shells whose menu is loaded from an API).
 * Runs on Google's servers (the isolated browser page cannot load scripts from Google, so it cannot do this itself):
 * reads the shell's own script files, finds "api.<site>" hosts and "/api/...menu..." paths, fetches the first one that
 * answers with menu-like JSON, and returns it base64-encoded for the payload. Public GET requests only.
 * @return {{url:string, b64:string}|null}
 */
function irisFetchMenuApi_(pageUrl, html) {
  var origin = (String(pageUrl).match(/^(https?:\/\/[^\/]+)/i) || [])[1];
  if (!origin) return null;
  var HDR = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
    'Accept': 'application/json, text/plain, */*', 'Referer': pageUrl, 'Origin': origin
  };
  var srcs = [], hosts = [], paths = [];
  (html.match(/<script[^>]+src=["'][^"']+["']/gi) || []).forEach(function (t) {
    var u = (t.match(/src=["']([^"']+)/i) || [])[1];
    if (!u) return;
    if (u.indexOf('//') === 0) u = 'https:' + u;
    else if (!/^https?:/i.test(u)) u = origin + (u.charAt(0) === '/' ? '' : '/') + u.replace(/^\.\//, '');
    srcs.push(u);
  });
  srcs = srcs.slice(0, 6);
  if (srcs.length) {
    UrlFetchApp.fetchAll(srcs.map(function (u) { return { url: u, muteHttpExceptions: true, headers: HDR }; })).forEach(function (r) {
      var js = '';
      try { js = r.getContentText(); } catch (e) {}
      (js.match(/["'`](?:https?:\/\/)?(api\.[a-z0-9-]+(?:\.[a-z0-9-]+)+)["'`]/gi) || []).forEach(function (m) { hosts.push(m.replace(/["'`]/g, '').replace(/^https?:\/\//, '')); });
      (js.match(/["'`](\/api\/[a-z0-9\/_-]*(?:menu|catalog|products?)[a-z0-9\/_-]*)["'`]/gi) || []).forEach(function (m) {
        if (!/order|pay|track|coupon|feedback/i.test(m)) paths.push(m.replace(/["'`]/g, ''));
      });
    });
  }
  var root = origin.replace(/^https?:\/\//, '').split('.').slice(-2).join('.');
  var uniq = function (a) { var s = {}; return a.filter(function (x) { return x && !s[x] && (s[x] = 1); }); };
  var apiHosts = uniq(hosts.concat(['api.' + root])).map(function (h) { return 'https://' + h; }).concat([origin]).slice(0, 5);
  var apiPaths = uniq(paths.concat(['/api/menu/'])).slice(0, 4);
  for (var h = 0; h < apiHosts.length; h++) {
    for (var p = 0; p < apiPaths.length; p++) {
      var url = apiHosts[h] + apiPaths[p];
      try {   // an unknown host throws (DNS error): skip it, never abort the whole bookmarklet
        var r = UrlFetchApp.fetch(url, { muteHttpExceptions: true, followRedirects: true, headers: HDR });
        var txt = r.getContentText();
        if (r.getResponseCode() !== 200 || !txt || (txt.charAt(0) !== '[' && txt.charAt(0) !== '{')) continue;
        JSON.parse(txt);
        if (!/"(?:dishes|items|products|base_price|price)"/.test(txt.slice(0, 200000))) continue;
        console.log('🛰️ [Zscaler Cloud Bypass] Menu API found: ' + url + ' (' + txt.length + ' chars)');
        return { url: url, b64: Utilities.base64Encode(Utilities.newBlob(txt).getBytes()) };
      } catch (e) {}
    }
  }
  return null;
}

/**
 * 🌐 SERVER-SIDE TARGET FETCH (Bypasses Zscaler Canvas Isolation)
 */
function fetchCleanTargetSite(targetUrl) {
  if (!targetUrl || !targetUrl.match(/^https?:\/\//i)) {
    return { success: false, error: "Invalid target URL" };
  }

  try {
    const response = UrlFetchApp.fetch(targetUrl, {
      muteHttpExceptions: true,
      headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
        'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
        'Accept-Language': 'en-US,en;q=0.9'
      }
    });

    return {
      success: true,
      statusCode: response.getResponseCode(),
      html: response.getContentText(),
      url: targetUrl
    };
  } catch (e) {
    return { success: false, error: e.message };
  }
}

// ==========================================
// ACCESS CONTROL CENTER (admin only)
// One page to see and fix who can reach which file, and where buffers live.
// Settings are kept in Script Properties: BUFFER_FOLDER_ID, EXPORT_BACKUP_FOLDER_ID, IRIS_ADMINS.
// ==========================================
const IRIS_DEFAULT_ADMINS = ['andre.homem@cognizant.com'];
const IRIS_NANO_SHEET_ID = '1U7T2HRxW6ZDVNC5_QS7HIqR1DgogmjunCgK50HF9iH8';
const IRIS_DEFAULT_EXPORT_FOLDER_ID = '1Y16DgGxOfsqhgUJ82IMZYCB7AeXVC3hz';
const IRIS_RANK = { NONE: 0, VIEW: 1, COMMENT: 1, EDIT: 2, FILE_ORGANIZER: 2, ORGANIZER: 2, OWNER: 3 };

function irisGetAdmins_() {
  const raw = PropertiesService.getScriptProperties().getProperty('IRIS_ADMINS') || '';
  const extra = raw.split(/[,;\s]+/).map(function (s) { return s.trim().toLowerCase(); }).filter(Boolean);
  return IRIS_DEFAULT_ADMINS.map(function (s) { return s.toLowerCase(); }).concat(extra);
}

function isIrisAdmin() {
  const email = String(Session.getActiveUser().getEmail() || '').toLowerCase();
  return !!email && irisGetAdmins_().indexOf(email) > -1;
}

function irisRequireAdmin_() {
  if (!isIrisAdmin()) throw new Error('Admin only.');
}

function irisParseDriveId_(value) {
  const m = String(value || '').trim().match(/[-\w]{25,}/);
  return m ? m[0] : '';
}

function irisGetBufferFolder_() {
  const id = PropertiesService.getScriptProperties().getProperty('BUFFER_FOLDER_ID');
  if (!id) return null;
  try { return DriveApp.getFolderById(id); } catch (e) { return null; }
}

function irisGetExportFolderId_() {
  return PropertiesService.getScriptProperties().getProperty('EXPORT_BACKUP_FOLDER_ID') || IRIS_DEFAULT_EXPORT_FOLDER_ID;
}

// Everything a provisioned user's session touches besides their own buffer.
function irisAccessResources_() {
  const out = [];
  const master = SpreadsheetApp.getActiveSpreadsheet();
  if (master) out.push({ key: 'master', label: 'Master sheet (routing table)', id: master.getId(), need: 'VIEW' });
  out.push({ key: 'nano', label: 'Selectors and Nano_Brain sheet', id: IRIS_NANO_SHEET_ID, need: 'EDIT' });
  out.push({ key: 'telemetry', label: 'Telemetry and feedback sheet', id: TELEMETRY_SHEET_ID, need: 'EDIT' });
  out.push({ key: 'vulgar', label: 'Vulgar words sheet', id: VULGAR_WORDS_SPREADSHEET_ID, need: 'VIEW' });
  out.push({ key: 'export', label: 'CSV export backup folder', id: irisGetExportFolderId_(), need: 'EDIT' });
  return out;
}

function irisGetDriveItem_(id) {
  if (!id) return null;
  try { return DriveApp.getFileById(id); } catch (e) {}
  try { return DriveApp.getFolderById(id); } catch (e2) {}
  return null;
}

function irisCheckUser_(email, bufferId) {
  const resources = irisAccessResources_();
  if (bufferId) resources.push({ key: 'buffer', label: 'Own buffer sheet', id: bufferId, need: 'EDIT' });
  return resources.map(function (r) {
    const row = { key: r.key, label: r.label, id: r.id, need: r.need, have: 'NONE', ok: false, via: '', note: '' };
    const item = irisGetDriveItem_(r.id);
    if (!item) {
      row.have = 'UNREACHABLE';
      row.note = 'You (admin) cannot open this item, so it cannot be checked or fixed from here.';
      return row;
    }
    try { row.have = String(item.getAccess(email)); } catch (e) { row.have = 'UNKNOWN'; row.note = e.message; }
    row.via = 'shared directly';
    try {
      const sa = String(item.getSharingAccess());
      const sp = String(item.getSharingPermission());
      if (sa !== 'PRIVATE' && (IRIS_RANK[sp] || 0) > (IRIS_RANK[row.have] || 0)) {
        row.have = sp;
        row.via = 'link or domain sharing (' + sa + ')';
      }
    } catch (e) {}
    row.ok = (IRIS_RANK[row.have] || 0) >= (IRIS_RANK[r.need] || 0);
    return row;
  });
}

function irisGrantMissing_(email, bufferId) {
  const rows = irisCheckUser_(email, bufferId);
  const done = [];
  rows.forEach(function (row) {
    if (row.ok) return;
    const item = irisGetDriveItem_(row.id);
    if (!item) { done.push({ label: row.label, ok: false, error: 'admin cannot open it' }); return; }
    try {
      if (row.need === 'EDIT') item.addEditor(email); else item.addViewer(email);
      done.push({ label: row.label, ok: true, granted: row.need });
    } catch (e) {
      done.push({ label: row.label, ok: false, error: e.message });
    }
  });
  return done;
}

function irisAdminUsers_() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const sheet = ss ? ss.getSheetByName('ADMIN_USERS') : null;
  if (!sheet) return [];
  return sheet.getDataRange().getValues().slice(1).filter(function (r) { return r[0]; }).map(function (r) {
    return { email: String(r[0]).trim().toLowerCase(), bufferId: String(r[1] || '').trim(), bufferName: String(r[2] || ''), created: r[3] ? String(r[3]) : '' };
  });
}

function irisFolderInfo_(id) {
  if (!id) return { id: '', name: '', ok: false };
  try { const f = DriveApp.getFolderById(id); return { id: id, name: f.getName(), ok: true }; } catch (e) { return { id: id, name: '', ok: false }; }
}

function getAccessCenterData() {
  irisRequireAdmin_();
  const props = PropertiesService.getScriptProperties();
  const bufferFolder = irisFolderInfo_(props.getProperty('BUFFER_FOLDER_ID'));
  const users = irisAdminUsers_().map(function (u) {
    let inFolder = false, parent = '';
    try {
      const it = DriveApp.getFileById(u.bufferId).getParents();
      while (it.hasNext()) {
        const p = it.next();
        parent = p.getName();
        if (bufferFolder.ok && p.getId() === bufferFolder.id) inFolder = true;
      }
    } catch (e) { parent = '(cannot open buffer)'; }
    u.inFolder = inFolder;
    u.parent = parent;
    return u;
  });
  return {
    me: String(Session.getActiveUser().getEmail() || ''),
    bufferFolder: bufferFolder,
    exportFolder: irisFolderInfo_(irisGetExportFolderId_()),
    admins: irisGetAdmins_(),
    extraAdmins: props.getProperty('IRIS_ADMINS') || '',
    users: users,
    resources: irisAccessResources_().map(function (r) { return { label: r.label, need: r.need }; })
  };
}

function saveAccessSettingsAdmin(settings) {
  irisRequireAdmin_();
  const props = PropertiesService.getScriptProperties();
  const out = [];
  if (settings.bufferFolder !== undefined && String(settings.bufferFolder).trim()) {
    const id = irisParseDriveId_(settings.bufferFolder);
    const f = DriveApp.getFolderById(id);
    props.setProperty('BUFFER_FOLDER_ID', id);
    out.push('Buffers folder: ' + f.getName());
  }
  if (settings.exportFolder !== undefined && String(settings.exportFolder).trim()) {
    const id = irisParseDriveId_(settings.exportFolder);
    const f = DriveApp.getFolderById(id);
    props.setProperty('EXPORT_BACKUP_FOLDER_ID', id);
    out.push('CSV backup folder: ' + f.getName());
  }
  if (settings.extraAdmins !== undefined) {
    props.setProperty('IRIS_ADMINS', String(settings.extraAdmins || '').trim());
    out.push('Extra admins saved');
  }
  return out.length ? out.join('. ') : 'Nothing to save.';
}

function checkUserAccessAdmin(email) {
  irisRequireAdmin_();
  email = String(email || '').trim().toLowerCase();
  const u = irisAdminUsers_().filter(function (x) { return x.email === email; })[0];
  return irisCheckUser_(email, u ? u.bufferId : '');
}

function fixUserAccessAdmin(email) {
  irisRequireAdmin_();
  email = String(email || '').trim().toLowerCase();
  const u = irisAdminUsers_().filter(function (x) { return x.email === email; })[0];
  const granted = irisGrantMissing_(email, u ? u.bufferId : '');
  return { granted: granted, after: irisCheckUser_(email, u ? u.bufferId : '') };
}

// Checks every provisioned user and returns one line per user with what is missing.
function checkAllUsersAccessAdmin() {
  irisRequireAdmin_();
  return irisAdminUsers_().map(function (u) {
    const rows = irisCheckUser_(u.email, u.bufferId);
    return { email: u.email, missing: rows.filter(function (r) { return !r.ok; }).map(function (r) { return r.label + ' (needs ' + r.need + ', has ' + r.have + ')'; }) };
  });
}

function fixAllUsersAccessAdmin() {
  irisRequireAdmin_();
  return irisAdminUsers_().map(function (u) {
    const granted = irisGrantMissing_(u.email, u.bufferId);
    return { email: u.email, changes: granted.length, failed: granted.filter(function (g) { return !g.ok; }).map(function (g) { return g.label + ': ' + g.error; }) };
  });
}

function moveBuffersToFolderAdmin() {
  irisRequireAdmin_();
  const folder = irisGetBufferFolder_();
  if (!folder) throw new Error('Set the Buffers folder first.');
  let moved = 0, already = 0;
  const failed = [];
  irisAdminUsers_().forEach(function (u) {
    try {
      const file = DriveApp.getFileById(u.bufferId);
      let inside = false;
      const it = file.getParents();
      while (it.hasNext()) { if (it.next().getId() === folder.getId()) inside = true; }
      if (inside) { already++; return; }
      file.moveTo(folder);
      moved++;
    } catch (e) {
      failed.push(u.email + ': ' + e.message);
    }
  });
  return { moved: moved, already: already, failed: failed, folder: folder.getName() };
}

// Creates the buffer inside the configured Buffers folder (never in the admin's My Drive) and grants the standard access.
function irisProvisionBuffer_(email) {
  email = String(email || '').trim().toLowerCase();
  if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) throw new Error('Invalid email.');
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const adminSheet = ss.getSheetByName('ADMIN_USERS');
  if (!adminSheet) throw new Error('ADMIN_USERS sheet is missing. Run Install System first.');
  if (irisAdminUsers_().some(function (u) { return u.email === email; })) throw new Error('This user already has a buffer.');
  const folder = irisGetBufferFolder_();
  if (!folder) throw new Error('Set the Buffers folder first (Access Control Center > Settings).');

  const name = 'Iris Buffer - ' + email;
  const file = DriveApp.getFileById(ss.getId()).makeCopy(name, folder);
  let shareError = '';
  try { file.addEditor(email); } catch (e) { shareError = e.message; }
  try {
    const copy = SpreadsheetApp.openById(file.getId());
    const routing = copy.getSheetByName('ADMIN_USERS');
    if (routing) copy.deleteSheet(routing);
  } catch (e) {}
  adminSheet.appendRow([email, file.getId(), name, new Date()]);
  const granted = irisGrantMissing_(email, file.getId());
  return { email: email, bufferId: file.getId(), name: name, folder: folder.getName(), shareError: shareError, granted: granted };
}

function provisionUserAdmin(email) {
  irisRequireAdmin_();
  return irisProvisionBuffer_(email);
}

// Used by the spreadsheet menu "Provision New User".
function irisProvisionFromMenu_(email) {
  const ui = SpreadsheetApp.getUi();
  try {
    const r = irisProvisionBuffer_(email);
    const bad = r.granted.filter(function (g) { return !g.ok; });
    ui.alert('User provisioned\n\nUser: ' + r.email + '\nBuffer: ' + r.name + '\nFolder: ' + r.folder +
      (bad.length ? '\n\nCould not grant: ' + bad.map(function (g) { return g.label; }).join(', ') : ''));
  } catch (e) {
    ui.alert('Could not provision: ' + e.message);
  }
}

// Any signed-in user can run this on themselves: it tries every file the app needs, as that user, and says which one fails.
function runSelfDiagnostics() {
  var out = { active: String(Session.getActiveUser().getEmail() || ""), effective: String(Session.getEffectiveUser().getEmail() || ""), rows: [] };
  var test = function (label, fn) {
    try { out.rows.push({ label: label, ok: true, detail: String(fn() || "") }); }
    catch (e) { out.rows.push({ label: label, ok: false, detail: String(e.message || e) }); }
  };
  var bufferId = "";
  test("Open master sheet", function () { return SpreadsheetApp.getActiveSpreadsheet().getName(); });
  test("Find you in ADMIN_USERS", function () {
    var sheet = SpreadsheetApp.getActiveSpreadsheet().getSheetByName("ADMIN_USERS");
    var me = out.active.toLowerCase();
    var row = sheet.getDataRange().getValues().filter(function (r) { return String(r[0]).trim().toLowerCase() === me; })[0];
    if (!row) throw new Error("No row for " + (me || "(empty email)"));
    bufferId = String(row[1]).trim();
    return row[2];
  });
  test("Open your buffer (read)", function () { return SpreadsheetApp.openById(bufferId).getName(); });
  test("Write to your buffer", function () {
    var cfg = SpreadsheetApp.openById(bufferId).getSheetByName("CONFIG");
    var cell = cfg.getRange("B2"); cell.setValue(cell.getValue()); return "ok";
  });
  test("Open Nano_Brain sheet", function () { return SpreadsheetApp.openById(IRIS_NANO_SHEET_ID).getName(); });
  test("Open telemetry sheet", function () { return SpreadsheetApp.openById(TELEMETRY_SHEET_ID).getName(); });
  test("Open vulgar words sheet", function () { return SpreadsheetApp.openById(VULGAR_WORDS_SPREADSHEET_ID).getName(); });
  test("Open CSV backup folder", function () { return DriveApp.getFolderById(irisGetExportFolderId_()).getName(); });
  return out;
}


// One diagnostic step per server call, so a failure names the exact resource instead of hiding the whole result.
function runSelfDiagnosticsStep(i) {
  var labels = ["Who am I", "Open master sheet", "Find you in ADMIN_USERS", "Open your buffer (read)", "Write to your buffer", "Open Nano_Brain sheet", "Open telemetry sheet", "Open vulgar words sheet", "Open CSV backup folder", "Your role on the telemetry sheet", "Your role on the Nano_Brain sheet", "Your role on the CSV backup folder"];
  var roleOf = function (id) {
    var me = String(Session.getEffectiveUser().getEmail() || "");
    var item;
    try { item = DriveApp.getFileById(id); } catch (e) { item = DriveApp.getFolderById(id); }
    return String(item.getAccess(me));
  };
  var lookup = function () {
    var sheet = SpreadsheetApp.getActiveSpreadsheet().getSheetByName("ADMIN_USERS");
    var me = String(Session.getActiveUser().getEmail() || "").toLowerCase();
    var row = sheet.getDataRange().getValues().filter(function (r) { return String(r[0]).trim().toLowerCase() === me; })[0];
    if (!row) throw new Error("No row for " + (me || "(empty email)"));
    return String(row[1]).trim();
  };
  var steps = [
    function () { return "signed in as " + (Session.getActiveUser().getEmail() || "EMPTY") + ", script runs as " + (Session.getEffectiveUser().getEmail() || "unknown"); },
    function () { return SpreadsheetApp.getActiveSpreadsheet().getName(); },
    function () { return lookup(); },
    function () { return SpreadsheetApp.openById(lookup()).getName(); },
    function () { var c = SpreadsheetApp.openById(lookup()).getSheetByName("CONFIG").getRange("B2"); c.setValue(c.getValue()); return "ok"; },
    function () { return SpreadsheetApp.openById(IRIS_NANO_SHEET_ID).getName(); },
    function () { return SpreadsheetApp.openById(TELEMETRY_SHEET_ID).getName(); },
    function () { return SpreadsheetApp.openById(VULGAR_WORDS_SPREADSHEET_ID).getName(); },
    function () { return DriveApp.getFolderById(irisGetExportFolderId_()).getName(); },
    function () { return roleOf(TELEMETRY_SHEET_ID); },
    function () { return roleOf(IRIS_NANO_SHEET_ID); },
    function () { return roleOf(irisGetExportFolderId_()); }
  ];
  try { return { label: labels[i], ok: true, detail: String(steps[i]() || ""), count: labels.length }; }
  catch (e) { return { label: labels[i], ok: false, detail: String(e.message || e), count: labels.length }; }
}

/**
 * 🛑 HARD RESET FOR APPS SCRIPT EDITOR ONLY
 * Select this function in the top toolbar of the Apps Script Editor and click "Run".
 * It bypasses all UI alerts and forces the creation of the Mirror Schema.
 */
function runHardResetFromEditor() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  if (!ss) {
    throw new Error("Cannot find Active Spreadsheet. Make sure this script is bound to your Google Sheet.");
  }

  Logger.log("Starting hard reset on: " + ss.getName());

  // 1. Ensure CONFIG exists (Preserves it if it's already there)
  let configSheet = ss.getSheetByName('CONFIG');
  if (!configSheet) {
    configSheet = ss.insertSheet('CONFIG');
    Logger.log("Created CONFIG sheet.");
  } else {
    configSheet.clear();
    Logger.log("Cleared existing CONFIG sheet.");
  }
  
  configSheet.getRange(1, 1, 4, 2).setValues([
    ['Language', 'en-US'],
    ['Market', 'GENERIC'],
    ['Case ID', ''],
    ['Provider ID', '']
  ]);
  configSheet.getRange("A1:A4").setFontWeight("bold").setBackground("#F1F5F9");
  configSheet.setColumnWidth(1, 120);
  configSheet.setColumnWidth(2, 160);

  // 2. Define Mirror Schema Headers
  const pHeaders = ['SKU', 'Name en-US', 'Description en-US', 'Sub-category code', 'Provider IDs', 'Tags', 'Option groups', 'External image URL', 'Selling price'];
  const cHeaders = ['Category ID', 'Subcategory ID', 'Name en-US'];
  const oHeaders = [
    'Type: OPTION/OPTION_GROUP', 'Option SKU', 'Option Tags', 'Option Selling Price',
    'Option Group External IDs', 'Name en-US', 'Option Group External ID', 'Option Group Type',
    'Option Group Is Required', 'Option Group Min Quantity', 'Option Group Max Quantity',
    'Option Group Quantity Each', 'Option Skus'
  ];

  // 3. Create or Reset Mirror Sheets
  const ensureTable = (tableName, headers) => {
    let sheet = ss.getSheetByName(tableName);
    if (!sheet) {
      sheet = ss.insertSheet(tableName);
      Logger.log(`Created new sheet: ${tableName}`);
    } else {
      sheet.clear();
      Logger.log(`Cleared and refreshed existing sheet: ${tableName}`);
    }
    sheet.getRange(1, 1, 1, headers.length).setValues([headers]).setFontWeight('bold').setBackground('#E0F2FE');
    sheet.setFrozenRows(1);
    sheet.autoResizeColumns(1, headers.length);
  };

  ensureTable('Product_List', pHeaders);
  ensureTable('Categories', cHeaders);
  ensureTable('Option_Group_with_options_list', oHeaders);

  // 4. Delete ONLY obsolete legacy tabs (NEVER touches ADMIN_USERS or PIM)
  const obsoleteSheets = [
    '1_Products', '2_OptionGroups', '3_Options', '4_Tags', 'QA_Report', 'Source', 'Sheet1', 'temp_init'
  ];
  obsoleteSheets.forEach(name => {
    const s = ss.getSheetByName(name);
    if (s && ss.getSheets().length > 1) {
      try { 
        ss.deleteSheet(s); 
        Logger.log(`Deleted legacy sheet: ${name}`);
      } catch (e) {
        Logger.log(`Failed to delete legacy sheet ${name}: ${e.message}`);
      }
    }
  });

  Logger.log("✅ Hard Reset Complete! Check your spreadsheet tabs.");
}

// ==========================================
// 🛡️ UNIVERSAL ZSCALER CLOUD EXTRACTOR (SSR, Nuxt 3, JSON-LD, Next.js, SPA APIs)
// Runs automatically on Google's servers when the bookmarklet is triggered inside Zscaler.
// ==========================================

function irisBuildPreFetchedPayload_(pageUrl, html) {
  // 1. NUXT 3 SSR (__NUXT_DATA__) — OlaClick & modern Vue/Nuxt storefronts (with parallel option group hydration)
  const nuxtItems = irisExtractNuxt3Menu_(pageUrl, html);
  if (nuxtItems && nuxtItems.length > 0) {
    console.log("🛰️ [Zscaler Cloud Bypass] Nuxt 3 SSR extracted " + nuxtItems.length + " items with options.");
    return irisEncodePrefetchedPayload_(pageUrl, 'nuxt3_ssr', nuxtItems);
  }

  // 2. SCHEMA.ORG JSON-LD (@type: "Menu" / Restaurant / ItemList / Product)
  const schemaItems = irisExtractSchemaOrgMenu_(pageUrl, html);
  if (schemaItems && schemaItems.length > 0) {
    console.log("🛰️ [Zscaler Cloud Bypass] Schema.org JSON-LD extracted " + schemaItems.length + " items.");
    return irisEncodePrefetchedPayload_(pageUrl, 'schema_ld_json', schemaItems);
  }

  // 3. NEXT.JS (__NEXT_DATA__) HYDRATION
  const nextItems = irisExtractNextDataMenu_(pageUrl, html);
  if (nextItems && nextItems.length > 0) {
    console.log("🛰️ [Zscaler Cloud Bypass] __NEXT_DATA__ extracted " + nextItems.length + " items.");
    return irisEncodePrefetchedPayload_(pageUrl, 'next_data', nextItems);
  }

  // 4. SPA JSON API DISCOVERY (Works for any JS shell regardless of byte size)
  return irisFetchMenuApi_(pageUrl, html);
}

function irisEncodePrefetchedPayload_(url, source, items) {
  const payload = JSON.stringify({ url: url, source: source, items: items });
  return {
    url: url,
    b64: Utilities.base64Encode(Utilities.newBlob(payload).getBytes())
  };
}

/**
 * Unpacks Nuxt 3 devalue __NUXT_DATA__ array into standard JS objects
 */
function irisUnpackNuxtData_(html) {
  const m = html.match(/<script[^>]*id=["']__NUXT_DATA__["'][^>]*>([\s\S]*?)<\/script>/i);
  if (!m) return null;
  try {
    const arr = JSON.parse(m[1].trim());
    if (!Array.isArray(arr)) return arr;
    const memo = new Map();

    const hydrate = (idx) => {
      if (typeof idx !== 'number' || idx < 0 || idx >= arr.length) return idx;
      if (memo.has(idx)) return memo.get(idx);

      const val = arr[idx];
      if (val === null || typeof val !== 'object') return val;

      if (Array.isArray(val)) {
        const tag = val[0];
        if (val.length === 2 && ['ShallowReactive', 'Reactive', 'Ref', 'ShallowRef'].indexOf(tag) > -1) {
          const placeholder = {};
          memo.set(idx, placeholder);
          const resolved = hydrate(val[1]);
          if (resolved && typeof resolved === 'object' && !Array.isArray(resolved)) {
            Object.assign(placeholder, resolved);
            return placeholder;
          }
          memo.set(idx, resolved);
          return resolved;
        }
        if (tag === 'EmptyRef' || tag === 'EmptyShallowRef') return null;
        if (tag === 'Set' || tag === 'Map') return hydrate(val[1]);

        const outArr = [];
        memo.set(idx, outArr);
        for (let i = 0; i < val.length; i++) outArr.push(hydrate(val[i]));
        return outArr;
      }

      const outObj = {};
      memo.set(idx, outObj);
      Object.keys(val).forEach(k => {
        outObj[k] = hydrate(val[k]);
      });
      return outObj;
    };

    return hydrate(0);
  } catch (e) {
    return null;
  }
}

/**
 * Extracts categories, products, and full option groups/options from Nuxt 3 SSR storefronts (e.g. OlaClick)
 */
/**
 * Extracts categories, products, and full option groups/options from Nuxt 3 SSR storefronts (e.g. OlaClick)
 */
function irisExtractNuxt3Menu_(pageUrl, html) {
  const root = irisUnpackNuxtData_(html);
  if (!root || typeof root !== 'object') return [];

  const origin = (String(pageUrl).match(/^(https?:\/\/[^\/]+)/i) || [])[1] || '';
  const pinia = root.pinia || {};
  const assetBase = (html.match(/awsS3BaseUrl\s*:\s*["']([^"']+)["']/i) || [])[1] || 'https://assets.olaclick.app';

  // Index Schema.org JSON-LD items as a reliable baseline for price, image, description, and detail URL
  const schemaMap = new Map();
  const schemaItems = irisExtractSchemaOrgMenu_(pageUrl, html);
  schemaItems.forEach(si => {
    if (si.name) schemaMap.set(si.name.toLowerCase().trim(), si);
  });

  // Locate category array in Pinia (OlaClick: pinia.productsCategories.productsCategories)
  let rawCats = null;
  const pcNode = pinia.productsCategories;
  if (Array.isArray(pcNode)) {
    rawCats = pcNode;
  } else if (pcNode && typeof pcNode === 'object') {
    if (Array.isArray(pcNode.productsCategories) && pcNode.productsCategories.length > 0) {
      rawCats = pcNode.productsCategories;
    } else if (Array.isArray(pcNode.originalProductsCategories) && pcNode.originalProductsCategories.length > 0) {
      rawCats = pcNode.originalProductsCategories;
    }
  }

  if (!rawCats) {
    Object.keys(pinia).some(k => {
      const val = pinia[k];
      if (Array.isArray(val) && val.length > 0 && val[0] && (Array.isArray(val[0].products) || Array.isArray(val[0].items))) {
        rawCats = val;
        return true;
      }
      return false;
    });
  }
  if (!rawCats || !rawCats.length) return [];

  const resolveImg = (p) => {
    if (!p || typeof p !== 'object') return '';
    let img = p.image || p.image_url || p.main_image || p.photo || p.thumbnail || '';
    if (img && typeof img === 'object') {
      img = img.url || img.path || img.src || img.original || '';
    }
    if (!img && Array.isArray(p.images) && p.images[0]) {
      const first = p.images[0];
      img = typeof first === 'string' ? first : (first.url || first.path || first.src || first.image || first.original || '');
    }
    if (img && !/^https?:\/\//i.test(img)) {
      img = assetBase.replace(/\/$/, '') + '/' + String(img).replace(/^\//, '');
    }
    return img;
  };

  const items = [];
  const detailRequests = [];
  const detailItemRefs = [];

  rawCats.forEach(cat => {
    if (!cat || cat.visible === false || cat.is_active === false) return;
    const catName = String(cat.name || cat.title || 'Menu').trim();
    const catSlug = cat.slug || '';
    const prods = cat.products || cat.items || [];

    prods.forEach(p => {
      if (!p || p.visible === false || p.is_active === false) return;
      const name = String(p.name || p.title || '').trim();
      if (!name) return;

      const sInfo = schemaMap.get(name.toLowerCase()) || {};

      let rawPrice = p.original_price != null && Number(p.original_price) > Number(p.price || 0)
        ? Number(p.original_price)
        : (p.price != null ? Number(p.price) : (p.base_price != null ? Number(p.base_price) : 0));
      if ((!rawPrice || rawPrice <= 0) && p.min_price != null) {
        rawPrice = Number(p.min_price) || 0;
      }
      if ((!rawPrice || rawPrice <= 0) && sInfo.price) {
        rawPrice = Number(sInfo.price) || 0;
      }

      let options = irisExtractModifiersFromProduct_(p, rawPrice);

      // Resolve product detail URL for parallel option-group & variant hydration
      let detailUrl = p.url || sInfo._detailUrl || '';
      if (!detailUrl && origin && catSlug && p.slug) {
        detailUrl = `${origin}/${catSlug}/${p.slug}`;
      } else if (detailUrl && detailUrl.charAt(0) === '/' && origin) {
        detailUrl = origin + detailUrl;
      }

      const itemObj = {
        name: name,
        price: rawPrice > 0 ? String(rawPrice) : '0',
        desc: String(p.description || p.short_description || sInfo.desc || '').trim(),
        image: resolveImg(p) || sInfo.image || '',
        cat: catName,
        options: options,
        status: (p.in_stock === false || p.is_available === false || p.out_of_stock === true) ? 'OUT_OF_STOCK' : undefined,
        sku: p.sku || p.code || undefined
      };

      items.push(itemObj);

      if (options.length === 0 && detailUrl && detailRequests.length < 60) {
        detailRequests.push({
          url: detailUrl,
          muteHttpExceptions: true,
          followRedirects: true,
          headers: {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
            'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8'
          }
        });
        detailItemRefs.push(itemObj);
      }
    });
  });

  // Fetch all product detail pages in parallel to hydrate Option Groups, Variants & Base Prices
  if (detailRequests.length > 0) {
    try {
      const responses = UrlFetchApp.fetchAll(detailRequests);
      responses.forEach((res, idx) => {
        if (res.getResponseCode() !== 200) return;
        const dRoot = irisUnpackNuxtData_(res.getContentText());
        if (!dRoot) return;

        const dData = dRoot.data || {};
        const prodKey = Object.keys(dData).find(k => k.startsWith('product-') && !k.startsWith('product-category-'));
        const curProd = (prodKey && dData[prodKey]) || (dRoot.pinia && (dRoot.pinia.currentProduct || dRoot.pinia.product)) || null;
        if (!curProd || typeof curProd !== 'object') return;

        const itemRef = detailItemRefs[idx];

        // Resolve base price from product_variants BEFORE computing variant price deltas
        if ((!itemRef.price || Number(itemRef.price) <= 0) && Array.isArray(curProd.product_variants) && curProd.product_variants.length > 0) {
          const vPrices = curProd.product_variants
            .map(v => {
              const pVal = Number(v.price) || 0;
              const oVal = Number(v.original_price) || 0;
              return oVal > pVal ? oVal : pVal;
            })
            .filter(n => n > 0);
          if (vPrices.length > 0) {
            itemRef.price = String(Math.min.apply(null, vPrices));
          }
        }

        const hydratedOpts = irisExtractModifiersFromProduct_(curProd, Number(itemRef.price) || 0);
        if (hydratedOpts.length > 0) {
          itemRef.options = hydratedOpts;
        }
        if (!itemRef.desc && curProd.description) {
          itemRef.desc = String(curProd.description).trim();
        }
        if (!itemRef.image) {
          const betterImg = resolveImg(curProd);
          if (betterImg) itemRef.image = betterImg;
        }
      });
    } catch (batchErr) {
      console.warn("⚠️ Parallel product detail hydration warning: " + batchErr.message);
    }
  }

  return items;
}

/**
 * Normalizes variants, option groups & options from OlaClick / Nuxt / JSON product objects
 */
function irisExtractModifiersFromProduct_(prod, baseProductPrice) {
  if (!prod || typeof prod !== 'object') return [];
  const options = [];

  // 1. OLACLICK PRODUCT VARIANTS (e.g. Small / Medium / Large, Classic / Loaded)
  if (Array.isArray(prod.product_variants) && prod.product_variants.length > 0) {
    const validVariants = prod.product_variants.filter(v => v && v.visible !== false && v.manual_available !== false);
    const hasNamedVariants = validVariants.length > 1 || (validVariants.length === 1 && validVariants[0].name && String(validVariants[0].name).trim() !== '');

    if (hasNamedVariants) {
      const variantPrices = validVariants
        .map(v => Number(v.original_price > v.price ? v.original_price : v.price) || 0)
        .filter(n => n > 0);
      const basePrice = (baseProductPrice && baseProductPrice > 0)
        ? baseProductPrice
        : (variantPrices.length > 0 ? Math.min.apply(null, variantPrices) : 0);

      validVariants.forEach(v => {
        const vName = String(v.name || 'Standard').trim();
        const vFullPrice = Number(v.original_price > v.price ? v.original_price : v.price) || 0;
        const deltaPrice = vFullPrice > 0 ? Math.max(0, vFullPrice - basePrice) : 0;

        options.push({
          group: 'Size / Variant',
          name: vName,
          price: String(deltaPrice),
          group_type: 'multiselect',
          group_min: 1,
          group_max: 1,
          group_each_max: 1
        });
      });
    }
  }

  // 2. OLACLICK MODIFIER CATEGORIES & GENERIC OPTION GROUPS
  const groupKeys = [
    'modifier_categories', 'option_groups', 'optionGroups', 'modifier_groups', 'modifierGroups',
    'modifiers', 'variants', 'complements', 'complement_groups',
    'extras', 'additions', 'groups', 'attribute_groups', 'attributes', 'selections'
  ];

  let groups = [];
  for (let i = 0; i < groupKeys.length; i++) {
    const candidate = prod[groupKeys[i]];
    if (Array.isArray(candidate) && candidate.length > 0) {
      groups = groups.concat(candidate);
    }
  }

  groups.forEach(g => {
    if (!g || typeof g !== 'object' || g.visible === false || g.active === false || g.is_active === false) return;
    const gName = String(g.name || g.title || g.label || g.group_name || 'Options').trim();

    const optList = g.modifiers || g.options || g.items || g.values || g.choices || g.products || g.elements || g.sub_options || [];
    if (!Array.isArray(optList) || optList.length === 0) return;

    const visibleOpts = optList.filter(o => o && typeof o === 'object' && o.visible !== false && o.active !== false && o.is_available !== false);
    if (visibleOpts.length === 0) return;

    const isRequired = Boolean(g.required || g.is_required || g.mandatory);
    let min = isRequired
      ? (g.min_modifiers != null ? Math.max(1, Number(g.min_modifiers))
        : (g.min != null ? Math.max(1, Number(g.min))
        : (g.min_selection != null ? Math.max(1, Number(g.min_selection))
        : (g.min_choices != null ? Math.max(1, Number(g.min_choices)) : 1))))
      : 0;

    const isSingle = (g.type === 'one' || g.multiple === false || g.is_multiple === false || g.allow_multiple === false || g.type === 'radio' || g.selection_type === 'single');
    let max = g.max_modifiers != null ? Number(g.max_modifiers)
      : (g.max != null ? Number(g.max)
      : (g.max_selection != null ? Number(g.max_selection)
      : (g.max_selections != null ? Number(g.max_selections)
      : (g.max_quantity != null ? Number(g.max_quantity)
      : (g.max_choices != null ? Number(g.max_choices) : (isSingle ? 1 : 0))))));

    let maxOptionLimit = 1;
    visibleOpts.forEach(o => {
      if (o.max_limit != null && Number(o.max_limit) > maxOptionLimit) {
        maxOptionLimit = Number(o.max_limit);
      }
    });

    let eachMax = g.each_max != null ? Number(g.each_max)
      : (g.max_per_option != null ? Number(g.max_per_option)
      : (g.max_quantity_per_option != null ? Number(g.max_quantity_per_option)
      : (maxOptionLimit > 1 ? maxOptionLimit : ((g.allow_quantity || g.is_counter || g.type === 'counter') ? 5 : 1))));

    const groupType = (eachMax > 1 || g.allow_quantity || g.is_counter || g.type === 'counter') ? 'counter' : 'multiselect';
    if (max > 0 && min > max) min = max;

    visibleOpts.forEach(o => {
      const oName = String(o.name || o.title || o.label || '').trim();
      if (!oName) return;

      let rawPrice = (o.original_price != null && Number(o.original_price) > Number(o.price || 0))
        ? o.original_price
        : (o.price != null ? o.price
        : (o.extra_price != null ? o.extra_price
        : (o.additional_price != null ? o.additional_price
        : (o.price_delta != null ? o.price_delta : 0))));
      if (rawPrice && typeof rawPrice === 'object') {
        rawPrice = rawPrice.amount != null ? rawPrice.amount : (rawPrice.value != null ? rawPrice.value : 0);
      }

      options.push({
        group: gName,
        name: oName,
        price: String(Number(rawPrice) || 0),
        group_type: groupType,
        group_min: min,
        group_max: max,
        group_each_max: eachMax
      });
    });
  });

  return options;
}
/**
 * Extracts menus from Schema.org JSON-LD (@type: "Menu", Restaurant, ItemList, Product)
 * and hydrates options/variants from linked product detail pages when available.
 */
function irisExtractSchemaOrgMenu_(pageUrl, html) {
  const ldRegex = /<script\b[^>]*type=["']application\/ld\+json["'][^>]*>([\s\S]*?)<\/script>/gi;
  let match;
  const rawItems = [];

  while ((match = ldRegex.exec(html)) !== null) {
    try {
      const parsed = JSON.parse(match[1].trim());
      const nodes = Array.isArray(parsed) ? parsed : (parsed['@graph'] || [parsed]);

      nodes.forEach(node => {
        if (!node || typeof node !== 'object') return;
        const menus = node['@type'] === 'Menu' ? [node]
          : (node.hasMenu ? (Array.isArray(node.hasMenu) ? node.hasMenu : [node.hasMenu]) : []);

        menus.forEach(menu => {
          (menu.hasMenuSection || []).forEach(sec => {
            const catName = String(sec.name || 'Menu').trim();
            (sec.hasMenuItem || []).forEach(mi => {
              const name = String(mi.name || '').trim();
              if (!name) return;
              const offer = Array.isArray(mi.offers) ? mi.offers[0] : (mi.offers || {});
              const opts = [];
              (mi.hasMenuOption || []).forEach(mo => {
                const mOffer = Array.isArray(mo.offers) ? mo.offers[0] : (mo.offers || {});
                if (mo.name) {
                  opts.push({
                    group: String(mo.category || 'Options').trim(),
                    name: String(mo.name).trim(),
                    price: mOffer.price != null ? String(mOffer.price) : '0',
                    group_type: 'multiselect',
                    group_min: 0,
                    group_max: 0,
                    group_each_max: 1
                  });
                }
              });

              rawItems.push({
                name: name,
                price: offer.price != null ? String(offer.price) : '',
                desc: String(mi.description || '').trim(),
                image: typeof mi.image === 'string' ? mi.image : (Array.isArray(mi.image) ? mi.image[0] : ''),
                cat: catName,
                options: opts,
                _detailUrl: mi.url || ''
              });
            });
          });
        });
      });
    } catch (e) {}
  }

  // If the page has priced items, drop unpriced combo sub-items (which lack offers/urls)
  const hasPriced = rawItems.some(it => it.price && Number(it.price) > 0);
  const items = hasPriced ? rawItems.filter(it => (it.price && Number(it.price) > 0) || it._detailUrl) : rawItems;

  // Hydrate options from linked product detail pages in parallel (skip when called internally by Nuxt3)
  const isNuxt = html.indexOf('id="__NUXT_DATA__"') > -1;
  if (!isNuxt && items.length > 0) {
    const reqs = [], refs = [];
    items.forEach(it => {
      if (it.options.length === 0 && it._detailUrl && /^https?:\/\//i.test(it._detailUrl) && reqs.length < 60) {
        reqs.push({
          url: it._detailUrl,
          muteHttpExceptions: true,
          followRedirects: true,
          headers: { 'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36' }
        });
        refs.push(it);
      }
    });

    if (reqs.length > 0) {
      try {
        const resps = UrlFetchApp.fetchAll(reqs);
        resps.forEach((res, idx) => {
          if (res.getResponseCode() !== 200) return;
          const dHtml = res.getContentText();
          const baseP = parseFloat(refs[idx].price) || 0;
          const fsRegex = /<fieldset\b[^>]*>([\s\S]*?)<\/fieldset>/gi;
          let fm;
          while ((fm = fsRegex.exec(dHtml)) !== null) {
            const block = fm[1];
            const legM = block.match(/<legend\b[^>]*>([\s\S]*?)<\/legend>/i);
            const gName = legM ? legM[1].replace(/<span[^>]*>[\s\S]*?<\/span>/gi, '').replace(/<[^>]+>/g, '').trim() : 'Options';
            const isRadio = /type=["']radio["']/i.test(block);
            const lblRegex = /<label\b[^>]*>([\s\S]*?)<\/label>/gi;
            let lm;
            while ((lm = lblRegex.exec(block)) !== null) {
              const rawLbl = lm[1].replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ').trim();
              const pm = rawLbl.match(/([+-]?\s*\d+(?:[.,]\d{1,2})?)\s*(?:lei|ron|€|\$|£|zł|лв)/i);
              const amt = pm ? parseFloat(pm[1].replace(/\s+/g, '').replace(',', '.')) : 0;
              const isDelta = pm ? /^[+-]/.test(pm[1].trim()) : false;
              const oName = rawLbl.replace(/[+-]?\s*\d+(?:[.,]\d{1,2})?\s*(?:lei|ron|€|\$|£|zł|лв)/gi, '').trim();
              if (oName.length > 1) {
                const finalP = (!isDelta && amt >= baseP && baseP > 0) ? Math.max(0, amt - baseP) : amt;
                refs[idx].options.push({
                  group: gName || 'Options',
                  name: oName,
                  price: String(Number(finalP.toFixed(2))),
                  group_type: 'multiselect',
                  group_min: isRadio ? 1 : 0,
                  group_max: isRadio ? 1 : 0,
                  group_each_max: 1
                });
              }
            }
          }
        });
      } catch (e) {}
    }
  }

  return items;
}

/**
 * Extracts menus from Next.js __NEXT_DATA__ payloads
 */
function irisExtractNextDataMenu_(pageUrl, html) {
  const m = html.match(/<script[^>]*id=["']__NEXT_DATA__["'][^>]*>([\s\S]*?)<\/script>/i);
  if (!m) return [];
  try {
    const json = JSON.parse(m[1].trim());
    const app = (json.props && json.props.app) || null;
    if (app && Array.isArray(app.menu)) {
      const catMap = {};
      (app.categories || []).forEach(c => { catMap[c._id] = c.name || 'Menu'; });
      return app.menu.filter(it => it && it.name).map(it => ({
        name: it.name,
        price: it.price != null ? String(Number(it.price) / 100) : '',
        desc: it.description || '',
        image: it.media && it.media[0] && it.media[0].url ? it.media[0].url : '',
        cat: catMap[it.category] || 'Menu',
        options: irisExtractModifiersFromProduct_(it)
      }));
    }
  } catch (e) {}
  return [];
}




function inspectOlaClickProductData() {
  const headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
    'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8'
  };

  const mainHtml = UrlFetchApp.fetch('https://pebblescafeanddiner.com/products', { headers, muteHttpExceptions: true }).getContentText();
  const mainRoot = irisUnpackNuxtData_(mainHtml);

  // 1. Inspect the exact Pinia store structure on /products
  const pcStore = (mainRoot && mainRoot.pinia && mainRoot.pinia.productsCategories) || {};
  console.log('pinia.productsCategories keys: ' + JSON.stringify(Object.keys(pcStore)));
  Object.keys(pcStore).forEach(k => {
    if (Array.isArray(pcStore[k])) {
      console.log(`  pcStore.${k} is Array(${pcStore[k].length}) -> sample keys: ${pcStore[k][0] ? JSON.stringify(Object.keys(pcStore[k][0])) : 'empty'}`);
    }
  });

  // 2. Fetch all product detail URLs in parallel using Schema.org URLs
  const schemaItems = irisExtractSchemaOrgMenu_('https://pebblescafeanddiner.com/products', mainHtml);
  const requests = schemaItems
    .filter(it => it._detailUrl)
    .map(it => ({ url: it._detailUrl, muteHttpExceptions: true, followRedirects: true, headers }));

  console.log('Fetching ' + requests.length + ' product detail pages in parallel...');
  const responses = UrlFetchApp.fetchAll(requests);

  responses.forEach((res, idx) => {
    if (res.getResponseCode() !== 200) return;
    const dRoot = irisUnpackNuxtData_(res.getContentText());
    const dData = (dRoot && dRoot.data) || {};
    const prodKey = Object.keys(dData).find(k => k.startsWith('product-') && !k.startsWith('product-category-'));
    if (!prodKey) return;

    const prod = dData[prodKey];
    if (idx === 0) {
      console.log('Sample full product keys: ' + JSON.stringify(Object.keys(prod)));
    }

    Object.keys(prod).forEach(k => {
      const val = prod[k];
      if (Array.isArray(val) && val.length > 0 && !['images', 'tags', 'categories'].includes(k)) {
        console.log(`✅ [${prod.name}] prod.${k} (${val.length}): ` + JSON.stringify(val).slice(0, 2000));
      } else if (val && typeof val === 'object' && !Array.isArray(val) && Object.keys(val).length > 0 && !['category', 'company', 'price_info'].includes(k)) {
        console.log(`✅ [${prod.name}] prod.${k} (obj): ` + JSON.stringify(val).slice(0, 1500));
      }
    });
  });
}
