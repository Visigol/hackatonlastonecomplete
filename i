<!DOCTYPE html>
<html>
<head>
  <!-- 100% INTERNAL INLINE ZIP BUILDER -->
  <script>
    window.InternalZipBuilder = function() {
      var files = [];
      return {
        addFile: function(filename, base64Data) {
          var binary = atob(base64Data);
          var bytes = new Uint8Array(binary.length);
          for (var i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
          files.push({ name: filename, data: bytes });
        },
        buildBlob: function() {
          var parts = [], centralDir = [], offset = 0;
          for (var i = 0; i < files.length; i++) {
            var f = files[i], nameBytes = new TextEncoder().encode(f.name);
            var header = new Uint8Array(30 + nameBytes.length);
            var view = new DataView(header.buffer);
            view.setUint32(0, 0x04034b50, true);
            view.setUint16(4, 20, true);
            view.setUint16(8, 0, true);
            view.setUint32(18, f.data.length, true);
            view.setUint32(22, f.data.length, true);
            view.setUint16(26, nameBytes.length, true);
            header.set(nameBytes, 30);
            parts.push(header, f.data);

            var dirHeader = new Uint8Array(46 + nameBytes.length);
            var dirView = new DataView(dirHeader.buffer);
            dirView.setUint32(0, 0x02014b50, true);
            dirView.setUint16(4, 20, true);
            dirView.setUint16(6, 20, true);
            dirView.setUint32(20, f.data.length, true);
            dirView.setUint32(24, f.data.length, true);
            dirView.setUint16(28, nameBytes.length, true);
            dirView.setUint32(42, offset, true);
            dirHeader.set(nameBytes, 46);
            centralDir.push(dirHeader);
            offset += header.length + f.data.length;
          }
          var dirOffset = offset, dirSize = 0;
          for (var j = 0; j < centralDir.length; j++) {
            parts.push(centralDir[j]);
            dirSize += centralDir[j].length;
          }
          var endRecord = new Uint8Array(22);
          var endView = new DataView(endRecord.buffer);
          endView.setUint32(0, 0x06054b50, true);
          endView.setUint16(8, files.length, true);
          endView.setUint16(10, files.length, true);
          endView.setUint32(12, dirSize, true);
          endView.setUint32(16, dirOffset, true);
          parts.push(endRecord);
          return new Blob(parts, { type: 'application/zip' });
        }
      };
    };
  </script>
  <base target="_top">
  <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
  <script src="https://cdnjs.cloudflare.com/ajax/libs/Sortable/1.15.0/Sortable.min.js"></script>
  <script src="https://cdn.jsdelivr.net/npm/xlsx@0.18.5/dist/xlsx.full.min.js"></script>
  <script src="https://cdn.tailwindcss.com"></script>
  <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/@tarekraafat/autocomplete.js@10.2.7/dist/css/autoComplete.min.css">
  <style>
    :root {
      --primary-color: #00B14F;
      --table-border-color: #e5e7eb;
      --table-header-bg: #f9fafb;
      --table-row-hover-bg: #F0F8F5;
      --font-family: 'Inter', sans-serif;
      --text-color: #111827;
      --text-color-muted: #6b7280;
      --focus-ring-color: #00B14F;
      --tag-bg: #E6F7F0;
      --tag-color: #007A3E;
    }
    body {
      font-family: var(--font-family);
    }
    .tag-pill {
      display: inline-block;
      padding: 4px 10px;
      border-radius: 12px;
      background-color: var(--tag-bg);
      color: var(--tag-color);
      font-size: 12px;
      font-weight: 500;
      margin: 2px;
    }

    /* NEW: Blue Tag for relational links */
    .tag-pill-blue {
      display: inline-block;
      padding: 4px 10px;
      border-radius: 12px;
      background-color: #E0F2FE; /* Light Blue */
      color: #0284C7;          /* Strong Blue */
      font-size: 12px;
      font-weight: 500;
      margin: 2px;
    }
    .thumbnail {
      width: 48px;
      height: 48px;
      object-fit: cover;
      border-radius: 8px;
    }
    .tab-button {
      padding: 8px 16px;
      cursor: pointer;
      background: none;
      border: none;
      font-size: 14px;
      font-weight: 600;
      color: var(--text-color-muted);
      border-bottom: 3px solid transparent;
      transition: all 0.2s ease;
    }
    .tab-button.active {
      color: var(--primary-color);
      border-bottom-color: var(--primary-color);
    }
    .table-container {
      overflow-x: auto;
    }
    table {
      width: 100%;
      border-collapse: collapse;
      font-size: 14px;
    }
    tbody tr {
      cursor: grab;
    }
    .sortable-ghost {
      background-color: #dbeafe;
      opacity: 0.7;
    }
    th, td {
      /* ... existing styles ... */
      min-height: 60px; /* Allow growth */
      height: auto;
    }
    
    /* NEW CLASS for array columns */
    .wrap-content {
      white-space: normal !important;
      overflow: visible !important;
      text-overflow: clip !important;
      max-width: none !important; /* Allow expanding width if needed, or keep max-width but allow wrap */
    }
    th {
      background-color: var(--table-header-bg);
      font-weight: 700;
      color: var(--text-color-muted);
      text-transform: uppercase;
      font-size: 11px;
      letter-spacing: 0.5px;
    }
    tr:hover {
      background-color: var(--table-row-hover-bg);
    }
    .loader {
      text-align: center;
      font-size: 16px;
      color: var(--text-color-muted);
    }
    [contenteditable="true"]:focus {
      outline: 2px solid var(--focus-ring-color);
      box-shadow: 0 0 0 3px rgba(0, 177, 79, 0.2);
      border-radius: 4px;
    }
    /* Add vertical borders to table cells */
    th, td {
      border-right: 1px solid var(--table-border-color);
      height: 60px; /* Force taller rows */
    }
    /* Remove border from the last column */
    th:last-child, td:last-child {
      border-right: none;
    }
    
    /* Drag Handle Styles */
    .drag-handle {
      cursor: grab;
      color: #9ca3af;
      margin-right: 8px;
      padding: 4px;
      font-size: 18px;
    }
    .drag-handle:hover {
      color: #374151;
      background-color: #e5e7eb;
      border-radius: 4px;
    }

    /* --- IRIS HEADER STYLES --- */
    .iris-header-container {
      background-color: #ffffff;
      border-bottom: 1px solid #e5e7eb;
      padding: 10px 24px;
      display: flex;
      justify-content: space-between;
      align-items: center;
      box-shadow: 0 2px 4px rgba(0,0,0,0.02);
      position: sticky;
      top: 0;
      z-index: 50;
    }

    /* The Draggable Bookmarklet Button */
    .bookmark-btn {
      display: inline-flex; align-items: center; justify-content: center;
      padding: 8px 20px; border: none; border-radius: 20px;
      background: linear-gradient(90deg, #32BB78 0%, #2ca86a 100%);
      color: white; font-size: 14px; font-weight: 600; cursor: grab;
      text-decoration: none; transition: transform .2s ease, box-shadow .2s ease;
      box-shadow: 0 4px 6px rgba(50, 187, 120, 0.2);
    }
    .bookmark-btn:hover {
      transform: translateY(-1px);
      box-shadow: 0 6px 12px rgba(50, 187, 120, 0.3);
    }
    .bookmark-btn.disabled {
      background: #F3F4F6; color: #9CA3AF;
      cursor: not-allowed; pointer-events: none; box-shadow: none;
    }

    .status-dot { 
      height: 8px; width: 8px; background-color: #ccc; border-radius: 50%; 
      display: inline-block; margin-right: 8px;
    }
    .status-dot.active { background-color: #bbf7d0; box-shadow: 0 0 0 2px #32BB78; }
    
   /* Remove the default grab cursor from the row since we now use a handle */
    tbody tr {
      cursor: default;
    }

    /* =====================================================================
       UI REFRESH v1 (look-only: no IDs / handlers / hook classes changed)
       Phase 1 = design tokens | Phase 2 = data table
       To roll back, delete everything from here to the end of this style block.
       ===================================================================== */
    :root {
      /* brand + neutrals */
      --primary-color: #00B14F;
      --primary-hover: #009443;
      --primary-soft: #E8F7EF;
      --ink-900: #0f172a;
      --ink-700: #334155;
      --ink-500: #64748b;
      --ink-400: #94a3b8;
      --line: #e8ecf1;
      --line-strong: #d5dbe3;
      --surface: #ffffff;
      --surface-2: #f8fafc;
      /* semantic */
      --success: #059669; --warning: #d97706; --danger: #dc2626; --info: #2563eb;
      /* table */
      --table-border-color: var(--line);
      --table-header-bg: var(--surface-2);
      --table-row-hover-bg: #f1f8f4;
      --row-selected: #e8f0fe;
      --text-color: var(--ink-900);
      --text-color-muted: var(--ink-500);
      --cell-pad-y: 12px;
      --cell-pad-x: 14px;
      /* shape + depth */
      --radius-sm: 6px; --radius-md: 10px; --radius-lg: 14px;
      --shadow-sm: 0 1px 2px rgba(15,23,42,.05);
      --shadow-md: 0 4px 14px rgba(15,23,42,.08);
      --ease: cubic-bezier(.2,.7,.2,1);
    }
    body {
      font-family: var(--font-family);
      color: var(--text-color);
      background-color: #f4f6f9;
      -webkit-font-smoothing: antialiased;
      font-feature-settings: "tnum" 1, "cv11" 1;   /* aligned digits for prices/counts */
    }
    ::selection { background: rgba(0,177,79,.18); }
    :focus-visible { outline: 2px solid var(--primary-color); outline-offset: 2px; }
    @media (prefers-reduced-motion: reduce) { * { transition-duration: .01ms !important; animation-duration: .01ms !important; } }

    /* ---- header polish (colour unification only) ---- */
    #header { box-shadow: var(--shadow-sm); border-bottom-color: var(--line); }
    #header .bg-indigo-600 { background-color: var(--primary-color); }
    #header .bg-indigo-600:hover { background-color: var(--primary-hover); }
    #header button { transition: background-color .15s var(--ease), border-color .15s var(--ease), transform .1s var(--ease); }
    #tabs { background: #eef1f5; border-color: var(--line); }
    #tabs .tab-button { border-bottom: 0; color: var(--ink-500); }
    #tabs .tab-button:hover:not(.active) { color: var(--ink-900); }
    #tabs .tab-button.active { background: var(--surface); color: var(--ink-900); box-shadow: var(--shadow-sm); }


    /* =====================  PHASE 2: DATA TABLE  ===================== */
    /* the table gets its own scroll area so the header can stay pinned */
    #table-container {
      flex: 1 1 auto; min-height: 360px; overflow: auto;
      background: var(--surface); border: 1px solid var(--line);
      border-radius: var(--radius-lg); box-shadow: var(--shadow-sm);
      scrollbar-width: thin; scrollbar-color: var(--line-strong) transparent;
    }
    #table-container::-webkit-scrollbar { height: 10px; width: 10px; }
    #table-container::-webkit-scrollbar-thumb { background: var(--line-strong); border-radius: 8px; border: 2px solid var(--surface); }

    /* title bar stays pinned above the column headers */
    #table-container > div.border-b:first-child {
      position: sticky; top: 0; left: 0; z-index: 31;
      min-height: 56px; box-sizing: border-box; border-bottom-color: var(--line);
      background: rgba(255,255,255,.96); backdrop-filter: blur(6px);
    }

    #table-container table { border-collapse: separate; border-spacing: 0; font-size: 13.5px; }
    #table-container th,
    #table-container td { border-right: none; height: auto; }

    #table-container thead th {
      position: sticky; top: 56px; z-index: 20;
      background: var(--table-header-bg);
      color: var(--ink-500); font-size: 11.5px; font-weight: 600;
      letter-spacing: .04em; text-transform: uppercase; text-align: left;
      padding: 10px var(--cell-pad-x);
      border-bottom: 1px solid var(--line-strong);
      white-space: nowrap;
    }
    #table-container thead th:hover { color: var(--ink-900); }

    #table-container tbody tr { --row-bg: var(--surface); background: var(--row-bg); transition: background-color .12s var(--ease); }
    #table-container tbody tr:nth-child(even) { --row-bg: #fbfcfd; }
    #table-container tbody tr:hover { --row-bg: var(--table-row-hover-bg); }
    #table-container tbody tr.bg-blue-50 { --row-bg: var(--row-selected); }
    #table-container tbody tr.new-row-editing { --row-bg: #fffbeb; }

    /* cells inherit the row colour (Tailwind bg-white on <td> used to hide hover/selection) */
    #table-container tbody td {
      background-color: transparent;
      padding: var(--cell-pad-y) var(--cell-pad-x);
      border-bottom: 1px solid var(--line);
      vertical-align: middle; color: var(--ink-900);
    }
    #table-container tbody tr:last-child td { border-bottom: 0; }

    /* editable cells: spreadsheet-style focus instead of the old yellow flash */
    #table-container tbody td[contenteditable="true"],
    #table-container tbody td.cursor-text { cursor: text; }
    #table-container tbody td[contenteditable="true"]:hover,
    #table-container tbody td.cursor-text:hover { box-shadow: inset 0 0 0 1px var(--line-strong); }
    #table-container tbody td[contenteditable="true"]:focus,
    #table-container tbody td.cursor-text:focus-within {
      background-color: #fff; outline: none; border-radius: 0;
      box-shadow: inset 0 0 0 2px var(--primary-color), 0 0 0 3px rgba(0,177,79,.15);
      position: relative; z-index: 2;
    }

    /* pinned actions column (drag / delete) */
    #table-container thead th:first-child,
    #table-container tbody td:first-child {
      position: sticky; left: 0; z-index: 25;
      padding-left: 8px; padding-right: 8px;
      border-right: 1px solid var(--line);
    }
    #table-container thead th:first-child { z-index: 35; background: var(--table-header-bg); }
    #table-container tbody td:first-child { background-color: var(--row-bg); }
    #table-container .drag-handle { margin-right: 0; border-radius: var(--radius-sm); line-height: 1; }

    /* thumbnails */
    #table-container .thumbnail {
      width: 48px; height: 48px; border-radius: var(--radius-md);
      border: 1px solid var(--line); background: var(--surface-2);
      transition: transform .18s var(--ease), box-shadow .18s var(--ease);
    }
    #table-container .thumbnail:hover { transform: scale(2.4); position: relative; z-index: 40; box-shadow: var(--shadow-md); }

    /* pills / tags */
    #table-container .pill-bubble { font-weight: 500; line-height: 1.35; box-shadow: none; }
    .tag-pill, .tag-pill-blue { border-radius: 999px; padding: 3px 10px; }

    /* comfortable (default) vs compact density */
    #table-container.density-compact { --cell-pad-y: 5px; --cell-pad-x: 10px; }
    #table-container.density-compact table { font-size: 12.5px; }
    #table-container.density-compact .thumbnail { width: 32px; height: 32px; border-radius: var(--radius-sm); }
    #table-container.density-compact .thumbnail:hover { transform: scale(3.4); }
    #densityBtn { border: 1px solid var(--line-strong); background: var(--surface); color: var(--ink-700); }
    #densityBtn:hover { background: var(--surface-2); }

    /* loading / empty states */
    .loader { color: var(--ink-500); }
    #table-container td.text-center.text-gray-500 { color: var(--ink-400); font-size: 14px; padding: 48px 16px; }

    /* =====================  REDESIGN v3: left nav + top bar + case panel  ===================== */
    :root { --nav-w: 240px; --brand-50: #ebf9f1; --danger-50: #fef2f2; --warn: #b45309; --warn-50: #fffbeb; }
    body { background: #f5f6f8; }
    .iris-sprite { position: absolute; width: 0; height: 0; overflow: hidden; }
    svg.ic { display: inline-block; width: 16px; height: 16px; flex: none; fill: none; stroke: currentColor; stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; }
    svg.ic.sm { width: 14px; height: 14px; }

    /* shell */
    /* own stacking context so pinned table headers never float above the backdrop / modals */
    #iris-shell {
      position: relative;
      z-index: 0;
      display: grid;
      grid-template-columns: var(--nav-w) minmax(0, 1fr);
      height: 100vh;
      transition: grid-template-columns 0.22s cubic-bezier(0.2, 0.7, 0.2, 1);
    }
    #iris-main { display: flex; flex-direction: column; min-width: 0; min-height: 0; }
    body #iris-copilot-container { flex: 1 1 auto; height: auto; min-height: 0; }
    body #iris-main-dashboard-pane { padding: 20px 24px 12px; }

    /* --- COLLAPSIBLE SIDEBAR: ICON-ONLY VIEW --- */
    #iris-shell.nav-collapsed {
      grid-template-columns: 64px minmax(0, 1fr) !important;
    }
    #iris-shell.nav-collapsed #iris-nav .iris-brand {
      align-items: center;
      padding: 16px 8px 8px;
      justify-content: center;
    }
    #iris-shell.nav-collapsed #iris-nav .iris-logo {
      display: none !important;
    }
    #iris-shell.nav-collapsed #iris-nav .iris-mark {
      display: grid !important;
      cursor: pointer;
    }
    #iris-shell.nav-collapsed #iris-nav .iris-brand-text,
    #iris-shell.nav-collapsed #iris-nav .iris-lbl,
    #iris-shell.nav-collapsed #iris-nav .iris-count,
    #iris-shell.nav-collapsed #iris-nav .iris-nav-label,
    #iris-shell.nav-collapsed #iris-nav .iris-install-title,
    #iris-shell.nav-collapsed #iris-nav .iris-install-sub,
    #iris-shell.nav-collapsed #iris-nav .iris-version,
    #iris-shell.nav-collapsed #iris-nav .iris-sync-text,
    #iris-shell.nav-collapsed #iris-nav .bookmark-btn .ic,
    #iris-shell.nav-collapsed #iris-nav #iris-diag-btn {
      display: none !important;
    }
    #iris-shell.nav-collapsed #iris-nav .iris-nav-scroll {
      padding: 4px 8px;
    }
    #iris-shell.nav-collapsed #iris-nav .iris-nav-item {
      justify-content: center;
      padding: 0;
      margin: 4px 0;
    }
    #iris-shell.nav-collapsed #iris-nav .iris-nav-item.active::before {
      left: -8px;
    }
    #iris-shell.nav-collapsed #iris-nav .iris-nav-foot {
      padding: 8px;
    }
    #iris-shell.nav-collapsed #iris-nav .iris-install {
      padding: 0;
      border: 0;
      background: transparent;
    }
    #iris-shell.nav-collapsed #iris-nav .bookmark-btn {
      padding: 0 4px;
      font-size: 11px;
      gap: 4px;
    }
    #iris-shell.nav-collapsed #iris-nav .iris-meta {
      justify-content: center;
    }
    #iris-shell.nav-collapsed #iris-nav .iris-update-badge {
      padding: 4px 2px;
      font-size: 0;
    }
    #iris-shell.nav-collapsed #iris-nav .iris-update-badge::after {
      content: "!";
      font-size: 11px;
    }

    /* Sidebar Toggle Button */
    .nav-toggle-btn {
      display: inline-flex;
      align-items: center;
      justify-content: center;
      width: 26px;
      height: 26px;
      border: 1px solid var(--line);
      border-radius: 6px;
      background: #fff;
      color: var(--ink-500);
      cursor: pointer;
      transition: all 0.15s ease;
      flex-shrink: 0;
    }
    .nav-toggle-btn:hover {
      background: #eef1f5;
      color: var(--ink-900);
    }

    /* --- HIDEABLE HEADER FUNCTIONS & FILTERS (FULL TABLE EXPANSION) --- */
    #iris-filters {
      display: flex !important;
      flex-direction: column;
      gap: 12px;
      flex-shrink: 0 !important;  /* Prevents the flex container from squishing the filter rows */
      min-height: fit-content;     /* Guarantees full room for Title, Pills, and the Cleaning row */
      overflow: visible !important;/* Ensures buttons, tooltips, and dropdowns are never clipped */
      position: relative;
      z-index: 5;
    }

    /* Maximize Table State: Completely removes filters & header tools to give full height to the table */
    body.table-maximized #iris-filters {
      display: none !important;
    }
    body.table-maximized #iris-main-dashboard-pane {
      padding-top: 8px !important;
    }
    body.table-maximized #header .iris-top-right .hb:not(#btnToggleHeaderControls):not(.hb-primary),
    body.table-maximized #header .iris-top-right .iris-vsep {
      display: none !important;
    }

    /* left navigation */
    #iris-nav { display: flex; flex-direction: column; min-height: 0; background: #fbfbfc; border-right: 1px solid var(--line); }
    #iris-nav .iris-brand { display: flex; align-items: center; gap: 10px; padding: 18px 18px 12px; }
    #iris-nav .iris-mark { flex: none; display: grid; place-items: center; width: 32px; height: 32px; border-radius: 9px; background: linear-gradient(135deg, #00c95a, #008c3f); color: #fff; font-size: 13px; font-weight: 700; box-shadow: 0 2px 6px rgba(0,177,79,.3); }
    #iris-nav .iris-brand-name { font-size: 15px; font-weight: 700; color: var(--ink-900); line-height: 1.2; }
    #iris-nav .iris-brand-sub { font-size: 11px; color: var(--ink-500); white-space: nowrap; }
    /* original logo (Google Drawing) on top, tagline underneath; the "IR" mark is only the collapsed fallback */
    #iris-nav .iris-brand { flex-direction: column; align-items: flex-start; gap: 6px; }
    #iris-nav .iris-logo { display: block; height: 36px; width: auto; max-width: 100%; }
    #iris-nav .iris-mark { display: none; }
    #iris-nav .iris-nav-scroll { flex: 1; overflow: auto; padding: 4px 10px 12px; }
    #iris-nav .iris-nav-label { padding: 14px 10px 6px; font-size: 10.5px; font-weight: 600; letter-spacing: .07em; text-transform: uppercase; color: var(--ink-400); }
    #iris-nav .iris-nav-item {
      position: relative; display: flex; align-items: center; gap: 10px; width: 100%; height: 34px; margin: 1px 0; padding: 0 10px;
      border: 0; border-radius: 8px; background: transparent; color: var(--ink-700); font-size: 13px; font-weight: 500; text-align: left; cursor: pointer;
      transition: background-color .12s var(--ease), color .12s var(--ease);
    }
    #iris-nav .iris-nav-item:hover { background: #eef1f5; color: var(--ink-900); }
    #iris-nav .iris-nav-item.active { background: #fff; color: var(--ink-900); font-weight: 600; box-shadow: 0 1px 2px rgba(15,23,42,.05), 0 0 0 1px var(--line); }
    #iris-nav .iris-nav-item.active::before { content: ""; position: absolute; left: -10px; top: 8px; bottom: 8px; width: 3px; border-radius: 0 3px 3px 0; background: var(--primary-color); }
    #iris-nav .iris-lbl { flex: 1; min-width: 0; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
    #iris-nav .iris-count { margin-left: auto; padding: 1px 7px; border-radius: 999px; background: #eef1f5; color: var(--ink-500); font-size: 11px; font-weight: 600; }
    #iris-nav .iris-nav-item.active .iris-count { background: var(--brand-50); color: var(--primary-hover); }
    #iris-nav .iris-nav-foot { padding: 12px; border-top: 1px solid var(--line); }
    #iris-nav .iris-install { padding: 12px; border: 1px solid var(--line); border-radius: 12px; background: #fff; }
    #iris-nav .iris-install-title { font-size: 12px; font-weight: 600; color: var(--ink-900); }
    #iris-nav .iris-install-sub { margin: 2px 0 10px; font-size: 11px; color: var(--ink-500); }
    #iris-nav .bookmark-btn {
      display: flex; align-items: center; justify-content: center; gap: 8px; width: 100%; height: 34px; padding: 0 12px;
      border-radius: 8px; background: var(--primary-color); color: #fff; font-size: 13px; font-weight: 600; text-decoration: none; box-shadow: none; transform: none; cursor: grab;
    }
    #iris-nav .bookmark-btn:hover { background: var(--primary-hover); }
    #iris-nav .bookmark-btn.disabled { background: #f1f3f6; color: var(--ink-400); }
    #iris-nav .bookmark-btn.ring-2 { box-shadow: 0 0 0 2px #fff, 0 0 0 4px var(--danger); }
    #iris-nav .bookmark-btn .status-dot { margin-right: 0; }
    #iris-nav .iris-update-badge { margin-top: 8px; padding: 5px 8px; border-radius: 6px; background: var(--danger-50); color: var(--danger); font-size: 11px; font-weight: 600; text-align: center; }
    #iris-nav .iris-meta { display: flex; align-items: center; justify-content: space-between; gap: 8px; margin-top: 10px; font-size: 11px; color: var(--ink-500); }
    #iris-nav .iris-sync { display: inline-flex; align-items: center; gap: 6px; white-space: nowrap; }
    #iris-nav .iris-version { min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font: 500 10.5px/1.2 ui-monospace, SFMono-Regular, Menlo, Consolas, monospace; color: var(--ink-400); }

    /* top bar */
    #header.iris-topbar {
      position: relative; z-index: 20; flex: none; display: flex; align-items: center; justify-content: space-between; gap: 16px;
      height: 56px; padding: 0 24px; background: #fff; border-bottom: 1px solid var(--line); box-shadow: none;
    }
    #header .iris-top-left, #header .iris-top-right { display: flex; align-items: center; gap: 8px; min-width: 0; }
    #header .iris-case-pill {
      display: inline-flex; align-items: center; gap: 8px; min-width: 0; height: 32px; padding: 0 11px; overflow: hidden;
      border: 1px solid var(--line); border-radius: 8px; background: #fff; color: var(--ink-500); font-size: 12.5px; font-weight: 500; white-space: nowrap; cursor: pointer;
    }
    #header .iris-case-pill:hover { border-color: var(--line-strong); background: #fafbfc; }
    #header .iris-case-pill b { color: var(--ink-900); font-weight: 600; }
    #header .iris-case-pill.empty b.iris-need { color: var(--danger); }
    #header .iris-case-pill .sep { width: 1px; height: 14px; background: var(--line-strong); }
    #header #stat-qa-chip { height: 32px; padding: 0 10px; font-size: 12px; white-space: nowrap; }
    #header .iris-vsep { width: 1px; height: 22px; margin: 0 4px; background: var(--line); }
    #header .hb {
      display: inline-flex; align-items: center; justify-content: center; gap: 7px; height: 32px; padding: 0 12px;
      border: 1px solid var(--line-strong); border-radius: 8px; background: #fff; color: var(--ink-700);
      font-size: 12.5px; font-weight: 500; line-height: 1; white-space: nowrap; cursor: pointer; box-shadow: 0 1px 2px rgba(15,23,42,.04);
      transition: background-color .12s var(--ease), border-color .12s var(--ease), color .12s var(--ease);
    }
    #header .hb:hover { background: #f8fafc; border-color: #c4ccd7; color: var(--ink-900); }
    #header .hb:disabled { opacity: .55; cursor: progress; }
    #header .hb-primary { background: var(--primary-color); border-color: var(--primary-color); color: #fff; font-weight: 600; }
    #header .hb-primary:hover { background: var(--primary-hover); border-color: var(--primary-hover); color: #fff; }
    #header .hb-badge { padding: 1px 6px; border-radius: 999px; background: var(--danger-50); color: var(--danger); font-size: 11px; font-weight: 600; }

    /* page header + filters */
    #iris-filters { display: flex; flex-direction: column; gap: 12px; }
    #iris-filters .iris-page-head { display: flex; align-items: flex-end; justify-content: space-between; gap: 16px; flex-wrap: wrap; }
    #iris-filters .iris-page-title { margin: 0; font-size: 20px; font-weight: 700; letter-spacing: -.015em; line-height: 1.2; color: var(--ink-900); }
    #iris-filters .iris-page-sub { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; margin-top: 4px; font-size: 12.5px; color: var(--ink-500); }
    #iris-filters .iris-search { position: relative; width: 340px; max-width: 100%; }
    #iris-filters .iris-search input {
      width: 100%; height: 36px; padding: 0 34px; border: 1px solid var(--line-strong); border-radius: 8px; background: #fff;
      font-size: 13px; color: var(--ink-900); outline: none; box-shadow: 0 1px 2px rgba(15,23,42,.04);
    }
    #iris-filters .iris-search input:focus { border-color: var(--primary-color); box-shadow: 0 0 0 3px rgba(0,177,79,.15); }
    #iris-filters .iris-search > .ic { position: absolute; left: 11px; top: 10px; color: var(--ink-400); pointer-events: none; }
    #iris-filters .iris-search-clear { position: absolute; right: 6px; top: 6px; display: grid; place-items: center; width: 24px; height: 24px; border: 0; border-radius: 6px; background: transparent; color: var(--ink-400); cursor: pointer; }
    #iris-filters .iris-search-clear:hover { background: #f1f3f6; color: var(--ink-900); }
    #category-pills-bar { display: flex; gap: 6px; overflow-x: auto; padding-bottom: 2px; scrollbar-width: thin; }
    #category-pills-bar .category-pill {
      display: inline-flex; align-items: center; height: 28px; padding: 0 12px; border: 1px solid var(--line); border-radius: 999px;
      background: #fff; color: var(--ink-700); font-size: 12.5px; font-weight: 500; white-space: nowrap; box-shadow: none; cursor: pointer;
    }
    #category-pills-bar .category-pill:hover { border-color: var(--line-strong); background: #fff; }
    #category-pills-bar .category-pill.active { background: var(--ink-900); border-color: var(--ink-900); color: #fff; font-weight: 600; }
    #iris-filters .iris-toolrow { display: flex; align-items: center; justify-content: space-between; gap: 10px 16px; flex-wrap: wrap; }
    #iris-filters .iris-group { display: flex; align-items: center; gap: 6px; flex-wrap: wrap; }
    #iris-filters .iris-group-label { margin-right: 2px; font-size: 12px; font-weight: 500; color: var(--ink-500); }
    #iris-filters .quick-filter-btn {
      display: inline-flex; align-items: center; height: 28px; padding: 0 10px; border: 1px dashed var(--line-strong); border-radius: 8px;
      background: transparent; color: var(--ink-700); font-size: 12px; font-weight: 500; white-space: nowrap; cursor: pointer;
    }
    #iris-filters .quick-filter-btn:hover { border-style: solid; background: #fff; }
    #iris-filters .quick-filter-btn.bg-green-600 { border-style: solid; border-color: #f3c98b; background: var(--warn-50); color: var(--warn); font-weight: 600; }
    #iris-filters .iris-seg { display: inline-flex; overflow: hidden; border: 1px solid var(--line-strong); border-radius: 8px; background: #fff; box-shadow: 0 1px 2px rgba(15,23,42,.04); }
    #iris-filters .iris-seg button {
      display: inline-flex; align-items: center; gap: 6px; height: 28px; padding: 0 10px; border: 0; border-right: 1px solid var(--line);
      background: transparent; color: var(--ink-700); font-size: 12px; font-weight: 500; white-space: nowrap; cursor: pointer;
    }
    #iris-filters .iris-seg button:last-child { border-right: 0; }
    #iris-filters .iris-seg button:hover { background: #f8fafc; color: var(--ink-900); }
    #iris-filters .iris-seg button:disabled { opacity: .6; cursor: progress; }
    #iris-filters .iris-seg .accent { color: var(--primary-hover); font-weight: 600; }
    #iris-filters .iris-seg .danger, #iris-filters .iris-seg .danger:hover { color: var(--danger); }

    /* table card: the page title replaces the in-table title */
    #table-container > div.border-b:first-child h2 { display: none; }

    /* case panel (the old accordion sidebar) */
    #sidebar-backdrop { background: rgba(15,23,42,.32); backdrop-filter: blur(2px); }
    #sidebar.iris-case { width: 480px; max-width: 100vw; background: #fff; border-left: 1px solid var(--line); box-shadow: 0 24px 64px rgba(15,23,42,.18); font-family: var(--font-family); }
    #sidebar .iris-case-head { flex: none; padding: 18px 20px 0; border-bottom: 1px solid var(--line); }
    #sidebar .iris-case-title { display: flex; align-items: flex-start; justify-content: space-between; gap: 12px; }
    #sidebar .iris-case-title h2 { margin: 0; font-size: 16px; font-weight: 700; color: var(--ink-900); }
    #sidebar .iris-case-title p { margin: 2px 0 0; font-size: 12px; color: var(--ink-500); }
    #sidebar .iris-icon-btn { display: grid; place-items: center; width: 32px; height: 32px; border: 0; border-radius: 8px; background: transparent; color: var(--ink-500); cursor: pointer; }
    #sidebar .iris-icon-btn:hover { background: #f1f3f6; color: var(--ink-900); }
    #sidebar .iris-case-tabs { display: flex; gap: 2px; margin-top: 14px; }
    #sidebar .iris-case-tab {
      position: relative; display: inline-flex; align-items: center; gap: 7px; height: 40px; padding: 0 10px;
      border: 0; background: transparent; color: var(--ink-500); font-size: 13px; font-weight: 500; white-space: nowrap; cursor: pointer;
    }
    #sidebar .iris-case-tab:hover { color: var(--ink-900); }
    #sidebar .iris-case-tab.active { color: var(--ink-900); font-weight: 600; }
    #sidebar .iris-case-tab.active::after { content: ""; position: absolute; left: 8px; right: 8px; bottom: -1px; height: 2px; border-radius: 2px; background: var(--primary-color); }
    #sidebar .iris-case-tab .step { display: grid; place-items: center; width: 18px; height: 18px; border-radius: 50%; background: #eef1f5; color: var(--ink-500); font-size: 10.5px; font-weight: 700; }
    #sidebar .iris-case-tab.active .step { background: var(--primary-color); color: #fff; }
    #sidebar .iris-case-body { flex: 1; overflow: auto; padding: 20px; }
    #sidebar .iris-intro { margin: 0 0 14px; font-size: 12.5px; color: var(--ink-500); }
    #sidebar .iris-field { margin-bottom: 14px; }
    #sidebar .iris-label { display: flex; align-items: center; justify-content: space-between; margin-bottom: 6px; font-size: 12px; font-weight: 600; color: var(--ink-700); }
    #sidebar .iris-label .req { color: var(--danger); }
    #sidebar .iris-input {
      width: 100%; height: 36px; padding: 0 11px; border: 1px solid var(--line-strong); border-radius: 8px;
      background: #fff; font-size: 13px; color: var(--ink-900); outline: none;
    }
    #sidebar textarea.iris-input { height: auto; min-height: 96px; padding: 10px 11px; resize: vertical; font: 12px/1.5 ui-monospace, SFMono-Regular, Menlo, Consolas, monospace; }
    #sidebar .iris-input:focus { border-color: var(--primary-color); box-shadow: 0 0 0 3px rgba(0,177,79,.15); }
    #sidebar .iris-grid2 { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
    #sidebar .iris-drop {
      position: relative; padding: 18px; border: 1.5px dashed var(--line-strong); border-radius: 12px; background: #fafbfc;
      color: var(--ink-500); font-size: 12px; text-align: center; transition: border-color .12s, background-color .12s;
    }
    #sidebar .iris-drop:hover { border-color: var(--primary-color); background: var(--brand-50); }
    #sidebar .iris-drop .ic { width: 20px; height: 20px; margin: 0 auto; color: var(--ink-400); }
    #sidebar .iris-drop-title { display: block; margin: 6px 0 2px; font-size: 13px; font-weight: 600; color: var(--ink-900); }
    #sidebar .iris-drop input[type="file"] { position: absolute; inset: 0; width: 100%; height: 100%; opacity: 0; cursor: pointer; }
    #sidebar .iris-checks { display: flex; flex-direction: column; gap: 8px; margin-bottom: 14px; padding: 12px; border: 1px solid var(--line); border-radius: 8px; background: #fafbfc; }
    #sidebar .iris-checks label { display: flex; align-items: center; gap: 8px; font-size: 12.5px; font-weight: 500; color: var(--ink-700); cursor: pointer; }
    #sidebar input[type="checkbox"] { width: 16px; height: 16px; accent-color: var(--primary-color); }
    #sidebar .iris-btn {
      display: inline-flex; align-items: center; justify-content: center; gap: 7px; height: 32px; padding: 0 12px;
      border: 1px solid var(--line-strong); border-radius: 8px; background: #fff; color: var(--ink-700);
      font-size: 12.5px; font-weight: 500; white-space: nowrap; cursor: pointer; box-shadow: 0 1px 2px rgba(15,23,42,.04);
    }
    #sidebar .iris-btn:hover { background: #f8fafc; border-color: #c4ccd7; color: var(--ink-900); }
    #sidebar .iris-btn:disabled { opacity: .6; cursor: progress; }
    #sidebar .iris-btn-block { width: 100%; height: 38px; margin-bottom: 8px; }
    #sidebar .iris-btn-primary { background: var(--primary-color); border-color: var(--primary-color); color: #fff; font-weight: 600; }
    #sidebar .iris-btn-primary:hover { background: var(--primary-hover); border-color: var(--primary-hover); color: #fff; }
    #sidebar .iris-btn-ghost { height: 26px; padding: 0 8px; border-color: transparent; background: transparent; box-shadow: none; color: var(--ink-500); font-size: 12px; }
    #sidebar .iris-btn-ghost:hover { background: #f1f3f6; border-color: transparent; }
    #sidebar .iris-btn-danger { color: var(--danger); }
    #sidebar .iris-row { display: flex; align-items: center; justify-content: space-between; gap: 8px; margin-bottom: 10px; }
    #sidebar .iris-row-title { font-size: 13px; font-weight: 600; color: var(--ink-900); }
    #sidebar .iris-tile {
      display: flex; align-items: center; gap: 12px; width: 100%; margin-bottom: 8px; padding: 12px;
      border: 1px solid var(--line); border-radius: 12px; background: #fff; text-align: left; cursor: pointer; transition: border-color .12s, box-shadow .12s;
    }
    #sidebar .iris-tile:hover { border-color: var(--line-strong); box-shadow: 0 1px 2px rgba(15,23,42,.05); }
    #sidebar .iris-tile-ic { flex: none; display: grid; place-items: center; width: 34px; height: 34px; border-radius: 8px; background: #f1f3f6; color: var(--ink-700); }
    #sidebar .iris-tile-ic.brand { background: var(--brand-50); color: var(--primary-hover); }
    #sidebar .iris-tile b { display: block; font-size: 13px; font-weight: 600; color: var(--ink-900); }
    #sidebar .iris-tile small { display: block; font-size: 12px; color: var(--ink-500); }
    #sidebar .iris-tile.danger .iris-tile-ic { background: var(--danger-50); color: var(--danger); }
    #sidebar .iris-tile.danger b { color: var(--danger); }
    #sidebar .iris-case-foot { flex: none; border-top: 1px solid var(--line); background: #fcfcfd; }
    #sidebar #sidebar-status { display: flex; align-items: center; gap: 8px; padding: 12px 20px; font-size: 12px; color: var(--ink-500); }
    #sidebar #sidebar-status::before { content: ""; flex: none; width: 7px; height: 7px; border-radius: 50%; background: var(--primary-color); }
    #sidebar #sidebar-status.text-red-600 { color: var(--danger); }
    #sidebar #sidebar-status.text-red-600::before { background: var(--danger); }

    /* audit results modal */
    #audit-modal .iris-audit-backdrop { background: rgba(15,23,42,.45); backdrop-filter: blur(2px); }
    #audit-modal .iris-audit-card {
      position: absolute; top: 5vh; left: 50%; transform: translateX(-50%); display: flex; flex-direction: column;
      width: 780px; max-width: 95vw; max-height: 90vh; overflow: hidden; background: #fff;
      border: 1px solid var(--line); border-radius: 14px; box-shadow: 0 24px 64px rgba(15,23,42,.25); font-family: var(--font-family);
    }
    #audit-modal .iris-audit-head { flex: none; display: flex; align-items: flex-start; justify-content: space-between; gap: 12px; padding: 16px 20px; border-bottom: 1px solid var(--line); }
    #audit-modal .iris-audit-head h3 { margin: 0; font-size: 16px; font-weight: 700; color: var(--ink-900); }
    #audit-modal .iris-audit-head p { margin: 2px 0 0; font-size: 12.5px; color: var(--ink-500); }
    #audit-modal .iris-audit-actions { display: flex; align-items: center; gap: 6px; flex: none; }
    #audit-modal .iris-abtn {
      display: inline-flex; align-items: center; justify-content: center; gap: 6px; height: 32px; padding: 0 12px;
      border: 1px solid var(--line-strong); border-radius: 8px; background: #fff; color: var(--ink-700);
      font-size: 12.5px; font-weight: 500; white-space: nowrap; cursor: pointer; box-shadow: 0 1px 2px rgba(15,23,42,.04);
    }
    #audit-modal .iris-abtn:hover { background: #f8fafc; border-color: #c4ccd7; color: var(--ink-900); }
    #audit-modal .iris-abtn-icon { width: 32px; padding: 0; border-color: transparent; background: transparent; box-shadow: none; color: var(--ink-500); }
    #audit-modal .iris-audit-body { flex: 1; min-height: 0; overflow: auto; padding: 16px 20px 20px; background: #f8fafc; }
    #audit-modal .iris-audit-section { margin: 18px 0 8px; font-size: 11px; font-weight: 700; letter-spacing: .06em; text-transform: uppercase; color: var(--ink-500); }
    #audit-modal .iris-audit-empty { display: flex; flex-direction: column; align-items: center; gap: 6px; padding: 40px 16px; text-align: center; color: var(--ink-500); font-size: 13px; }
    #audit-modal .iris-audit-empty.hidden { display: none; }
    #audit-modal .iris-audit-empty .ic { width: 28px; height: 28px; color: var(--primary-color); }
    #audit-modal .iris-audit-empty b { color: var(--ink-900); font-size: 14px; }

    /* narrower screens: icon-only navigation */
    @media (max-width: 1180px) {
      :root { --nav-w: 64px; }
      #iris-nav .iris-brand { align-items: center; padding: 16px 8px 8px; }
      #iris-nav .iris-logo { display: none; }
      #iris-nav .iris-mark { display: grid; }
      #iris-nav .iris-brand-text, #iris-nav .iris-lbl, #iris-nav .iris-count, #iris-nav .iris-nav-label,
      #iris-nav .iris-install-title, #iris-nav .iris-install-sub, #iris-nav .iris-version, #iris-nav .iris-sync-text,
      #iris-nav .bookmark-btn .ic { display: none; }
      #iris-nav .iris-nav-scroll { padding: 4px 8px; }
      #iris-nav .iris-nav-item { justify-content: center; padding: 0; margin: 4px 0; }
      #iris-nav .iris-nav-item.active::before { left: -8px; }
      #iris-nav .iris-nav-foot { padding: 8px; }
      #iris-nav .iris-install { padding: 0; border: 0; background: transparent; }
      #iris-nav .bookmark-btn { padding: 0 4px; font-size: 11px; gap: 4px; }
      #iris-nav .iris-meta { justify-content: center; }
      #iris-nav .iris-update-badge { padding: 4px 2px; font-size: 0; }
      #iris-nav .iris-update-badge::after { content: "Update"; font-size: 10px; }
    }
    /* top bar: secondary tools become icon-only (tooltips keep their names) before anything gets clipped */
    @media (max-width: 1360px) {
      #header .hb:not(.hb-primary):not(#btnHeaderQA) span.lg\:inline { display: none; }
      #header .hb:not(.hb-primary):not(#btnHeaderQA) { width: 32px; padding: 0; }
    }
    @media (max-width: 760px) {
      #header.iris-topbar { padding: 0 12px; }
      #iris-filters .iris-search { width: 100%; }
      body #iris-main-dashboard-pane { padding: 14px 12px 8px; }
    }

    /* =====================  MODERN AI AUTOMATION EFFECTS  ===================== */
    @keyframes iris-ai-shimmer {
      0%   { background-position: 200% 0; }
      100% { background-position: -200% 0; }
    }
    @keyframes iris-card-enter {
      from { opacity: 0; transform: translateY(8px) scale(0.985); }
      to   { opacity: 1; transform: translateY(0) scale(1); }
    }
    @keyframes iris-cell-spotlight {
      0%   { box-shadow: inset 0 0 0 2px #7c3aed, 0 0 0 4px rgba(124, 58, 237, 0.25); background-color: #f5f3ff; }
      65%  { box-shadow: inset 0 0 0 2px #7c3aed, 0 0 0 2px rgba(124, 58, 237, 0.10); background-color: #f5f3ff; }
      100% { box-shadow: none; background-color: transparent; }
    }
    @keyframes iris-cell-fixed {
      0%   { box-shadow: inset 0 0 0 2px #00B14F; background-color: #bbf7d0; }
      70%  { box-shadow: inset 0 0 0 1px #4ade80; background-color: #dcfce7; }
      100% { box-shadow: none; background-color: transparent; }
    }

    #stat-qa-chip.is-ai-scanning {
      background: linear-gradient(110deg, #f3e8ff 28%, #ffffff 48%, #e0e7ff 68%) !important;
      background-size: 200% 100% !important;
      border-color: #c4b5fd !important;
      color: #5b21b6 !important;
      animation: iris-ai-shimmer 1.6s linear infinite;
    }

    #iris-ai-progress-line {
      position: absolute;
      left: 0;
      bottom: -1px;
      height: 2.5px;
      width: 0%;
      background: linear-gradient(90deg, #00B14F, #7c3aed, #2563eb);
      transition: width 0.35s var(--ease), opacity 0.3s ease;
      pointer-events: none;
      z-index: 40;
    }

    .iris-ai-card-enter {
      animation: iris-card-enter 0.28s var(--ease) both;
    }
    .iris-ai-card-resolved {
      background-color: #ecfdf5 !important;
      border-color: #6ee7b7 !important;
      opacity: 0;
      transform: translateX(12px);
      max-height: 0 !important;
      margin-top: 0 !important;
      margin-bottom: 0 !important;
      padding-top: 0 !important;
      padding-bottom: 0 !important;
      overflow: hidden;
      transition: all 0.3s var(--ease);
    }

    #table-container td.iris-hint-ai,
    #table-container td.iris-hint-rule {
      position: relative;
    }
    #table-container td.iris-hint-ai::after,
    #table-container td.iris-hint-rule::after {
      content: "";
      position: absolute;
      top: 6px;
      right: 6px;
      width: 7px;
      height: 7px;
      border-radius: 999px;
      box-shadow: 0 0 0 2px #fff;
      pointer-events: none;
    }
    #table-container td.iris-hint-ai::after { background: #7c3aed; }
    #table-container td.iris-hint-rule::after { background: #d97706; }

    #table-container td.iris-cell-spotlight {
      animation: iris-cell-spotlight 1.9s var(--ease) forwards;
      z-index: 5;
    }
    #table-container td.iris-cell-fixed {
      animation: iris-cell-fixed 1.6s var(--ease) forwards;
    }

    /* =====================  IRIS SWARM MESH LIVE AUDIT HUD (LIGHT THEME)  ===================== */
    @keyframes iris-mesh-dash {
      to { stroke-dashoffset: -24; }
    }
    @keyframes iris-node-breathe {
      0%, 100% { transform: translate(-50%, -50%) scale(1); }
      50%      { transform: translate(-50%, -50%) scale(1.04); }
    }
    #iris-swarm-mesh-hud {
      position: fixed;
      inset: 0;
      z-index: 999998;
      display: flex;
      align-items: center;
      justify-content: center;
      background: rgba(15, 23, 42, 0.36);
      backdrop-filter: blur(3px);
      opacity: 0;
      pointer-events: none;
      transition: opacity 0.22s var(--ease);
    }
    #iris-swarm-mesh-hud.is-visible {
      opacity: 1;
      pointer-events: auto;
    }
    .iris-mesh-card {
      width: 620px;
      max-width: 94vw;
      background: var(--surface, #ffffff);
      border: 1px solid var(--line, #e8ecf1);
      border-radius: 16px;
      box-shadow: 0 24px 64px rgba(15, 23, 42, 0.18), 0 0 0 1px rgba(0, 177, 79, 0.12);
      color: var(--ink-900, #0f172a);
      padding: 18px 20px;
      font-family: var(--font-family);
    }
    .iris-mesh-stage {
      position: relative;
      height: 230px;
      margin: 12px 0;
      border-radius: 12px;
      background:
        radial-gradient(#cbd5e1 1px, transparent 1px),
        linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);
      background-size: 18px 18px, 100% 100%;
      border: 1px solid var(--line, #e8ecf1);
      overflow: hidden;
    }
    .iris-mesh-svg {
      position: absolute;
      inset: 0;
      width: 100%;
      height: 100%;
      pointer-events: none;
    }
    .iris-mesh-edge {
      stroke: #cbd5e1;
      stroke-width: 1.75;
      fill: none;
      transition: stroke 0.25s ease, stroke-width 0.25s ease;
    }
    .iris-mesh-edge.is-active {
      stroke: var(--edge-color, #00B14F);
      stroke-width: 2.5;
      stroke-dasharray: 6 6;
      animation: iris-mesh-dash 0.7s linear infinite;
    }
    .iris-mesh-edge.is-done {
      stroke: #6ee7b7;
      stroke-width: 2;
    }
    .iris-mesh-node {
      position: absolute;
      transform: translate(-50%, -50%);
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 3px;
      min-width: 112px;
      padding: 7px 11px;
      border-radius: 11px;
      background: #ffffff;
      border: 1.5px solid var(--line-strong, #d5dbe3);
      box-shadow: 0 2px 8px rgba(15, 23, 42, 0.06);
      transition: all 0.22s var(--ease);
    }
    .iris-mesh-node .node-pill {
      display: inline-flex;
      align-items: center;
      gap: 5px;
      font-size: 11.5px;
      font-weight: 700;
      letter-spacing: -0.01em;
      color: var(--ink-700, #334155);
    }
    .iris-mesh-node .node-sub {
      font-size: 9.5px;
      font-weight: 600;
      color: var(--ink-400, #94a3b8);
      text-transform: uppercase;
      letter-spacing: 0.04em;
    }
    .iris-mesh-node.is-active {
      border-color: var(--node-color, #00B14F);
      background: #ffffff;
      box-shadow: 0 0 0 4px color-mix(in srgb, var(--node-color, #00B14F) 15%, transparent), 0 8px 20px rgba(15, 23, 42, 0.08);
      animation: iris-node-breathe 1.1s ease-in-out infinite;
    }
    .iris-mesh-node.is-active .node-pill { color: var(--ink-900, #0f172a); }
    .iris-mesh-node.is-active .node-sub  { color: var(--node-color, #009443); }
    .iris-mesh-node.is-done {
      background: #f0fdf4;
      border-color: #86efac;
    }
    .iris-mesh-node.is-done .node-pill {
      color: #166534;
    }
    .iris-mesh-node.is-done .node-sub {
      color: #059669;
    }
    .iris-mesh-node.is-offline {
      background: #f8fafc;
      opacity: 0.65;
      border-style: dashed;
      border-color: #cbd5e1;
    }
  </style>

  

</head>
<body class="bg-gray-50 overflow-hidden">
  <script src="https://cdn.jsdelivr.net/npm/@tarekraafat/autocomplete.js@10.2.7/dist/autoComplete.min.js"></script>
  
  <!-- ICON SPRITE (redesign v3) -->
  <svg class="iris-sprite" aria-hidden="true" focusable="false">
    <symbol id="ic-box" viewBox="0 0 24 24"><path d="M21 8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16Z"/><path d="m3.3 7 8.7 5 8.7-5"/><path d="M12 22V12"/></symbol>
    <symbol id="ic-layers" viewBox="0 0 24 24"><path d="m12 2 9 5-9 5-9-5 9-5Z"/><path d="m3 12 9 5 9-5"/><path d="m3 17 9 5 9-5"/></symbol>
    <symbol id="ic-list" viewBox="0 0 24 24"><path d="M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01"/></symbol>
    <symbol id="ic-tag" viewBox="0 0 24 24"><path d="M12.6 2.6A2 2 0 0 0 11.2 2H4a2 2 0 0 0-2 2v7.2a2 2 0 0 0 .6 1.4l8.7 8.7a2.4 2.4 0 0 0 3.4 0l6.6-6.6a2.4 2.4 0 0 0 0-3.4Z"/><circle cx="7.5" cy="7.5" r="1"/></symbol>
    <symbol id="ic-store" viewBox="0 0 24 24"><path d="M3 9h18l-1.5-5h-15Z"/><path d="M4 9v11h16V9"/><path d="M9 20v-6h6v6"/></symbol>
    <symbol id="ic-inbox" viewBox="0 0 24 24"><path d="M22 12h-6l-2 3h-4l-2-3H2"/><path d="M5.5 5.1 2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6l-3.5-6.9A2 2 0 0 0 16.8 4H7.2a2 2 0 0 0-1.7 1.1Z"/></symbol>
    <symbol id="ic-shield" viewBox="0 0 24 24"><path d="M20 13c0 5-3.5 7.5-7.7 9a1 1 0 0 1-.6 0C7.5 20.5 4 18 4 13V6a1 1 0 0 1 1-1c2 0 4.5-1.2 6.2-2.7a1.2 1.2 0 0 1 1.6 0C14.5 3.8 17 5 19 5a1 1 0 0 1 1 1Z"/><path d="m9 12 2 2 4-4"/></symbol>
    <symbol id="ic-bug" viewBox="0 0 24 24"><path d="M8 2l1.9 1.9M16 2l-1.9 1.9M9 7.1V6a3 3 0 1 1 6 0v1.1"/><path d="M12 20c-3.3 0-6-2.7-6-6v-3a4 4 0 0 1 4-4h4a4 4 0 0 1 4 4v3c0 3.3-2.7 6-6 6Z"/><path d="M12 20v-9M6.5 13H3M21 13h-3.5M6 18l-3 2M18 18l3 2"/></symbol>
    <symbol id="ic-send" viewBox="0 0 24 24"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><path d="m7 10 5 5 5-5"/><path d="M12 15V3"/></symbol>
    <symbol id="ic-lang" viewBox="0 0 24 24"><path d="m5 8 6 6"/><path d="m4 14 6-6 2-3"/><path d="M2 5h12"/><path d="M7 2h1"/><path d="m22 22-5-10-5 10"/><path d="M14 18h6"/></symbol>
    <symbol id="ic-phone" viewBox="0 0 24 24"><rect width="14" height="20" x="5" y="2" rx="2"/><path d="M12 18h.01"/></symbol>
    <symbol id="ic-image" viewBox="0 0 24 24"><rect width="18" height="18" x="3" y="3" rx="2"/><circle cx="9" cy="9" r="2"/><path d="m21 15-3.1-3.1a2 2 0 0 0-2.8 0L6 21"/></symbol>
    <symbol id="ic-search" viewBox="0 0 24 24"><circle cx="11" cy="11" r="7"/><path d="m21 21-4.3-4.3"/></symbol>
    <symbol id="ic-spark" viewBox="0 0 24 24"><path d="m12 3-1.9 5.8a2 2 0 0 1-1.3 1.3L3 12l5.8 1.9a2 2 0 0 1 1.3 1.3L12 21l1.9-5.8a2 2 0 0 1 1.3-1.3L21 12l-5.8-1.9a2 2 0 0 1-1.3-1.3Z"/></symbol>
    <symbol id="ic-x" viewBox="0 0 24 24"><path d="M18 6 6 18M6 6l12 12"/></symbol>
    <symbol id="ic-briefcase" viewBox="0 0 24 24"><rect width="20" height="14" x="2" y="7" rx="2"/><path d="M16 21V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16"/></symbol>
    <symbol id="ic-up" viewBox="0 0 24 24"><path d="m5 12 7-7 7 7M12 19V5"/></symbol>
    <symbol id="ic-file" viewBox="0 0 24 24"><path d="M15 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V7Z"/><path d="M14 2v5h6"/></symbol>
    <symbol id="ic-msg" viewBox="0 0 24 24"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2Z"/></symbol>
    <symbol id="ic-star" viewBox="0 0 24 24"><path d="m12 2 3.1 6.3 6.9 1-5 4.9 1.2 6.8L12 17.8 5.8 21l1.2-6.8-5-4.9 6.9-1Z"/></symbol>
    <symbol id="ic-reset" viewBox="0 0 24 24"><path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/></symbol>
    <symbol id="ic-clip" viewBox="0 0 24 24"><rect width="8" height="4" x="8" y="2" rx="1"/><path d="M16 4h2a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h2"/></symbol>
  </svg>

  <!-- APP SHELL: left navigation + main column (redesign v3) -->
  <div id="iris-shell">
    <aside id="iris-nav" aria-label="Iris navigation">
      <div class="iris-brand">
        <div style="display: flex; align-items: center; justify-content: space-between; width: 100%;">
          <img src="https://docs.google.com/drawings/d/e/2PACX-1vR3x57OnSxsJarfFMfIzZuNqf6DfLi79x9_ex4TcG-xI6mzYjKTd7K343utCbuFVhj9dgpPX5mDk3sA/pub?w=152&h=50" alt="Iris Logo" class="iris-logo">
          <div class="iris-mark" onclick="toggleSidebarCollapse()" title="Click to Expand Sidebar">IR</div>
          <button type="button" id="btnToggleNav" onclick="toggleSidebarCollapse()" class="nav-toggle-btn" title="Toggle Sidebar (Collapse to Icons / Expand)">
            <svg id="navToggleIcon" class="ic sm" viewBox="0 0 24 24">
              <path d="M15 18l-6-6 6-6" stroke="currentColor" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
            </svg>
          </button>
        </div>
        <div class="iris-brand-text">
          <div class="iris-brand-sub">Where Vision meets Data</div>
        </div>
      </div>

      <nav class="iris-nav-scroll">
        <div class="iris-nav-label">Menu data</div>
        <button type="button" class="tab-button iris-nav-item active" onclick="openTab('products')" title="Products"><svg class="ic" aria-hidden="true"><use href="#ic-box"/></svg><span class="iris-lbl">Products</span><span id="stat-products-count" class="iris-count">0</span></button>
        <button type="button" class="tab-button iris-nav-item" onclick="openTab('option-groups')" title="Option groups"><svg class="ic" aria-hidden="true"><use href="#ic-layers"/></svg><span class="iris-lbl">Option groups</span><span id="stat-groups-count" class="iris-count">0</span></button>
        <button type="button" class="tab-button iris-nav-item" onclick="openTab('options')" title="Options"><svg class="ic" aria-hidden="true"><use href="#ic-list"/></svg><span class="iris-lbl">Options</span><span id="stat-options-count" class="iris-count">0</span></button>
        <button type="button" class="tab-button iris-nav-item" onclick="openTab('tags')" title="Tags"><svg class="ic" aria-hidden="true"><use href="#ic-tag"/></svg><span class="iris-lbl">Tags</span><span id="nav-tags-count" class="iris-count">0</span></button>

        <div class="iris-nav-label">Stores</div>
        <button type="button" class="iris-nav-item" onclick="openPimStoresWorkspace()" title="PIM stores"><svg class="ic" aria-hidden="true"><use href="#ic-store"/></svg><span class="iris-lbl">PIM stores</span></button>

        <div class="iris-nav-label">Case</div>
        <button type="button" class="iris-nav-item" onclick="irisOpenCase('acc-ingest')" title="Import data"><svg class="ic" aria-hidden="true"><use href="#ic-inbox"/></svg><span class="iris-lbl">Import data</span></button>
        <button type="button" class="iris-nav-item" onclick="irisOpenCase('acc-qa')" title="Quality &amp; audits"><svg class="ic" aria-hidden="true"><use href="#ic-shield"/></svg><span class="iris-lbl">Quality &amp; audits</span></button>
        <button type="button" class="iris-nav-item" onclick="irisOpenCase('acc-spider')" title="Word spider (files)"><svg class="ic" aria-hidden="true"><use href="#ic-bug"/></svg><span class="iris-lbl">Word spider (files)</span></button>
        <button type="button" class="iris-nav-item" onclick="irisOpenCase('acc-export')" title="Export &amp; finish"><svg class="ic" aria-hidden="true"><use href="#ic-send"/></svg><span class="iris-lbl">Export &amp; finish</span></button>
        <button type="button" id="iris-nav-access" class="iris-nav-item" style="display:none" onclick="irisOpenAccessCenter()" title="Access control center"><svg class="ic" aria-hidden="true"><use href="#ic-shield"/></svg><span class="iris-lbl">Access control</span></button>
      </nav>

      <div class="iris-nav-foot">
        <div class="iris-install">
          <div class="iris-install-title">Scraper bookmarklet</div>
          <div class="iris-install-sub">Drag the button to your bookmarks bar.</div>
          <a id="irisBookmark" class="bookmark-btn disabled" href="#" title="Drag to Bookmarks Bar" draggable="true">
            <span id="statusDot" class="status-dot"></span><span id="btnText">Loading...</span><svg class="ic sm" aria-hidden="true"><use href="#ic-up"/></svg>
          </a>
          <div id="updateBadge" class="hidden iris-update-badge">New version &middot; drag it again</div>
        </div>
        <button type="button" id="iris-diag-btn" onclick="irisRunDiagnostics()" title="Tries every file the app needs, as you, and shows which one is blocked" style="width:100%;margin-top:8px;height:28px;border:1px solid var(--line-strong);border-radius:8px;background:#fff;color:var(--ink-700);font-size:12px;font-weight:500;cursor:pointer">Check my access</button>
        <div class="iris-meta">
          <!-- CLOUD SYNC STATUS INDICATOR -->
          <div id="cloud-sync-status" class="iris-sync" title="Automatic write-back status to your Google Sheet buffer">
            <span id="sync-dot" class="w-1.5 h-1.5 rounded-full bg-emerald-500"></span>
            <span id="sync-text" class="iris-sync-text">Cloud Synced</span>
          </div>
          <span id="versionDisplay" class="iris-version">Loading...</span>
        </div>
      </div>
    </aside>

    <div id="iris-main">
      <header id="header" class="iris-topbar">
        <div class="iris-top-left">
          <button type="button" id="iris-case-pill" class="iris-case-pill empty" onclick="irisOpenCase('acc-ingest')" title="Open the case workspace">
            <svg class="ic sm" aria-hidden="true"><use href="#ic-briefcase"/></svg>Case <b id="iris-case-id" class="iris-need">Not set</b><span class="sep"></span>Provider <b id="iris-provider-id" class="iris-need">Not set</b><span class="sep"></span><b id="iris-case-market">PT</b>
          </button>
          <button type="button" onclick="irisOpenAuditResults()" id="stat-qa-chip" class="bg-emerald-50 text-emerald-700 px-2.5 py-1 rounded-md font-bold flex items-center gap-1 border border-emerald-200 hover:bg-emerald-100 cursor-pointer transition-colors" title="Open the audit results">
            &#9989; 0 Issues
          </button>
        </div>
        <div class="iris-top-right">
          <!-- Toggle Header Controls & Filter Functions -->
          <button id="btnToggleHeaderControls" type="button" onclick="toggleHeaderControlsCollapse()" class="hb" title="Maximize Table / Toggle Header Controls & Filters">
            <svg id="headerToggleIcon" class="ic sm" viewBox="0 0 24 24">
              <path d="M4 8V4m0 0h4M4 4l5 5m11-1V4m0 0h-4m4 0l-5 5M4 16v4m0 0h4m-4 0l5-5m11 5l-5-5m5 5v-4m0 4h-4" stroke="currentColor" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
            </svg>
            <span class="hidden lg:inline" id="btnToggleHeaderText">Maximize Table</span>
          </button>
          <span class="iris-vsep" aria-hidden="true"></span>

          <button id="saveOrderBtn" onclick="saveOrder()" class="hidden px-3 py-1 bg-blue-600 text-white rounded text-xs font-bold animate-pulse">Save Order</button>
          <button id="btnHeaderQA" onclick="runQualityCheck()" class="hb" title="Audit entire menu for quality &amp; layout issues">
            <svg class="ic" aria-hidden="true"><use href="#ic-shield"/></svg><span class="hidden lg:inline" id="btnHeaderQAText">Run Audit</span>
            <span id="header-qa-badge" class="hidden hb-badge">0</span>
          </button>
          <button id="btnHeaderTranslate" onclick="runTranslation()" class="hb" title="Translate dish names and descriptions to English">
            <svg class="ic" aria-hidden="true"><use href="#ic-lang"/></svg><span class="hidden lg:inline" id="btnHeaderTransText">Translate</span>
          </button>
          <button id="btnHeaderSimulation" onclick="openSimulation()" class="hb" title="Preview interactive app layout simulation">
            <svg class="ic" aria-hidden="true"><use href="#ic-phone"/></svg><span class="hidden lg:inline" id="btnHeaderSimText">Simulation</span>
          </button>
          <button onclick="openWatermarkStudioModal()" class="hb" title="Batch watermark images with custom scale and ZIP export">
            <svg class="ic" aria-hidden="true"><use href="#ic-image"/></svg><span class="hidden lg:inline">Watermark</span>
          </button>
          <span class="iris-vsep" aria-hidden="true"></span>
          <button onclick="openExportModal('airtable')" class="hb hb-primary" title="Extract and download final 3 CSV files">
            <svg class="ic" aria-hidden="true"><use href="#ic-send"/></svg><span>Export CSVs</span>
          </button>
        </div>
      </header>

  <!-- HYBRID INTEGRATED WORKSPACE CONTAINER GRID -->
  <div id="iris-copilot-container">
      
      <!-- LEFT WORKSPACE: DATA OVERVIEW MONITORING GRID -->
      <div id="iris-main-dashboard-pane" class="space-y-3">
          
          <!-- PAGE HEADER, SEARCH, CATEGORY PILLS, QUICK FILTERS & CLEAN-UP TOOLS -->
          <div id="iris-filters">
            <div class="iris-page-head">
              <div>
                <h1 id="iris-page-title" class="iris-page-title">Products</h1>
                <div class="iris-page-sub">
                  <span id="filter-row-counter">Showing All Items</span>
                  <div id="active-filter-chips" class="flex items-center gap-1.5 flex-wrap"></div>
                </div>
              </div>
              <div class="iris-search">
                <svg class="ic" aria-hidden="true"><use href="#ic-search"/></svg>
                <input type="text" id="tableSearchInput" oninput="applyTableSearchFilter(this.value)" placeholder="Search products, descriptions, prices..." autocomplete="off">
                <button type="button" class="iris-search-clear" onclick="clearTableSearchFilter()" title="Clear Search" aria-label="Clear search"><svg class="ic sm" aria-hidden="true"><use href="#ic-x"/></svg></button>
              </div>
            </div>

            <!-- Category Filter Pills -->
            <div id="category-pills-bar">
              <button onclick="applyTableCategoryFilter('ALL')" class="category-pill active">All</button>
            </div>

            <div class="iris-toolrow">
              <!-- Quick Missing Attribute Filters -->
              <div class="iris-group">
                <span class="iris-group-label">Show only missing:</span>
                <button onclick="applyQuickFieldFilter('missing_image')" class="quick-filter-btn">Image</button>
                <button onclick="applyQuickFieldFilter('missing_price')" class="quick-filter-btn">Price</button>
                <button onclick="applyQuickFieldFilter('missing_desc')" class="quick-filter-btn">Description</button>
                <button onclick="applyQuickFieldFilter('missing_groups')" class="quick-filter-btn">Option groups</button>
              </div>

              <!-- 1-CLICK TEXT HYGIENE & WORD SPIDER -->
              <div class="iris-group">
                <span class="iris-group-label">Clean up:</span>
                <div class="iris-seg">
                  <button onclick="runTextHygiene('all')" class="accent" title="Run all cleanups: strip price bleeds, move weights to desc, normalize ALL-CAPS, and clean HTML"><svg class="ic sm" aria-hidden="true"><use href="#ic-spark"/></svg>Clean all</button>
                  <button onclick="runTextHygiene('prices')" title="Remove price patterns (e.g. 12.50€, $10, 15 zł) from dish names and descriptions">Price bleeds</button>
                  <button onclick="runTextHygiene('weights')" title="Extract weights (e.g. 250g, 330ml) from titles and move them into descriptions">Weights &rarr; desc</button>
                  <button onclick="runTextHygiene('case')" title="Convert ALL-CAPS names to Title Case">Title Case</button>
                  <button onclick="runTextHygiene('html')" title="Strip &amp;amp;, &amp;nbsp;, double spaces, and dangling hyphens">HTML &amp; spaces</button>
                </div>
                <div class="iris-seg">
                  <button onclick="runWordSpiderWorkspaceScan()" id="btnWordSpider" class="danger" title="Scan all Products, Option Groups, and Options across all rows and columns against the market vulgar/forbidden words dictionary before exporting to CSV">Word spider</button>
                </div>
              </div>
            </div>
          </div>

          <div id="table-container" class="table-container bg-white shadow-sm border border-gray-200 rounded-xl">
              <div class="loader p-12">Loading Workspace Dataset...</div>
          </div>
      </div>

      
  </div>
    </div><!-- /#iris-main -->
  </div><!-- /#iris-shell -->

  <script>

// Generates a consistent, pastel UI color based on a string
function getColorForString(str) {
    let hash = 0;
    for (let i = 0; i < str.length; i++) {
        hash = str.charCodeAt(i) + ((hash << 5) - hash);
    }
    const h = Math.abs(hash) % 360;
    return {
        bg: `hsl(${h}, 75%, 90%)`,
        text: `hsl(${h}, 80%, 30%)`,
        border: `hsl(${h}, 75%, 75%)`
    };
}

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
    // 🖼️ NATIVE IMAGE PRE-PROCESSING (Canvas API)
    // GPU-Accelerated Grayscale + Dilation + Smart Magnification + Auto-Invert
    // ==========================================
    function applyGrayscaleAndContrast(blob) {
      return new Promise((resolve, reject) => {
        const canvas = document.getElementById('procCanvas');
        const ctx = canvas.getContext('2d');
        const img = new Image();
        
        const fileReader = new FileReader();
        fileReader.onload = function() {
          img.onload = function() {
            
            // 💡 1. SMART LUMINANCE SAMPLING (Dark Mode Detection)
            // We draw a tiny 50x50 version of the image to check overall brightness
            // without lagging the browser by looping through millions of pixels.
            const sampleCanvas = document.createElement('canvas');
            sampleCanvas.width = 50;
            sampleCanvas.height = 50;
            const sampleCtx = sampleCanvas.getContext('2d');
            sampleCtx.drawImage(img, 0, 0, 50, 50);
            const sampleData = sampleCtx.getImageData(0, 0, 50, 50).data;

            let totalLuminance = 0;
            for (let i = 0; i < sampleData.length; i += 4) {
                // Standard relative luminance formula (how human eyes perceive brightness)
                totalLuminance += (0.299 * sampleData[i] + 0.587 * sampleData[i+1] + 0.114 * sampleData[i+2]);
            }
            const avgLuminance = totalLuminance / (50 * 50);
            
            // 128 is the exact middle of the 0-255 spectrum. We use 120 to be safe.
            const isDarkMode = avgLuminance < 120; 
            console.log(`💡 Image Luminance: ${avgLuminance.toFixed(2)} -> Dark Mode Detected: ${isDarkMode}`);

            // 🔍 2. SMART MAGNIFICATION
            let scaleFactor = 2.0; 
            if (img.width > 2000) scaleFactor = 1.0; 
            if (img.width < 800) scaleFactor = 2.5;  
            
            canvas.width = img.width * scaleFactor;
            canvas.height = img.height * scaleFactor;
            console.log(`📸 Image Processor: Original ${img.width}x${img.height}px -> Magnified to ${canvas.width}x${canvas.height}px`);
            
            // ⚡ 3. NATIVE GPU FILTERS (Inversion + Dilation + Contrast)
            let filterChain = '';
            
            // If it's a dark menu, mathematically flip the pixels BEFORE making it grayscale
            if (isDarkMode) {
                filterChain += 'invert(100%) ';
            }
            
            // Apply our standard OpenCV simulation
            filterChain += 'grayscale(100%) blur(0.5px) contrast(200%) brightness(110%)';
            
            ctx.filter = filterChain;
            ctx.imageSmoothingEnabled = true;
            ctx.imageSmoothingQuality = "high";
            
            // Draw to apply the filters natively via the browser's graphics engine
            ctx.drawImage(img, 0, 0, canvas.width, canvas.height);
            
            // 4. Convert to a clean JPEG blob for downloading
            canvas.toBlob((processedBlob) => {
                if (processedBlob) resolve(processedBlob);
                else reject(new Error("Canvas toBlob failed."));
            }, 'image/jpeg', 0.90);
          };
          
          img.onerror = () => reject(new Error("Failed to load image."));
          img.src = fileReader.result;
        };
        
        fileReader.onerror = () => reject(new Error("Failed to read file."));
        fileReader.readAsDataURL(blob);
      });
    }


    // --- VERSION & BOOKMARK TRACKING ---
    let serverVersion = "";

    function checkVersion() {
       google.script.run
        .withSuccessHandler(ver => {
           serverVersion = ver;
           document.getElementById('versionDisplay').innerText = "Version:" + ver;

           // Compare with local storage
           const installedVer = localStorage.getItem('iris_installed_version');
           const badge = document.getElementById('updateBadge');
           const btn = document.getElementById('irisBookmark');

           if (installedVer !== ver) {
              // Version mismatch: Show Warning
              badge.classList.remove('hidden');
              document.getElementById('btnText').innerText = "UPDATE ME";
              // Add red ring
              btn.classList.add('ring-2', 'ring-red-500', 'ring-offset-2');
           } else {
              // Up to date
              badge.classList.add('hidden');
              btn.classList.remove('ring-2', 'ring-red-500', 'ring-offset-2');
           }
        })
        .getScraperVersion();
    }

    function setupBookmarkTracking() {
       const btn = document.getElementById('irisBookmark');

       // Detect when user STARTS dragging the button
       btn.addEventListener('dragstart', () => {
          if(!serverVersion) return;
          console.log("User is installing version:", serverVersion);

          // Save this version as "Installed"
          localStorage.setItem('iris_installed_version', serverVersion);

          // Instant Feedback: Hide the warning
          document.getElementById('updateBadge').classList.add('hidden');
          document.getElementById('btnText').innerText = "Iris";
          btn.classList.remove('ring-2', 'ring-red-500', 'ring-offset-2');
       });
    }

    function setupMarketDropdown() {
        const select = document.getElementById('importMarket');
        if (!select) return;
        select.addEventListener('change', function(e) {
           const market = e.target.value;
           console.log("Country dropdown changed to:", market);
           setStatus("Synchronizing spreadsheet market columns...");
           google.script.run
              .withSuccessHandler(() => {
                 setStatus("Spreadsheet Market Updated.");
                 loadData();
              })
              .withFailureHandler(err => {
                 setStatus("Failed to update market columns: " + err.message, 'error');
                 alert("Failed to change spreadsheet market: " + err.message);
              })
              .updateProjectMarket(market);
        });
     }

    // UPDATE INITIALIZATION
    window.addEventListener('load', function() {
       loadData();
       setupMarketDropdown();
       fetchIrisLogic();
       checkVersion();       // <--- Calls backend to get version
       setupBookmarkTracking(); // <--- Sets up the drag listener
       checkUser();
    });

    function checkUser() {
    const allowedUsers = [
        'andre.homem@cognizant.com',
        'inesa.povar@cognizant.com', 
        'vinesh.nair@cognizant.com'
    ];

    google.script.run.withSuccessHandler(email => {
        // --- NEW: Save the email globally so the Gemini Prompt can use it! ---
        if (email) {
            userEmailAddress = email; 
        }

        // Check if the current email exists in your allowed list for Training mode
        if (email && allowedUsers.includes(email.toLowerCase())) {
            const trSection = document.getElementById('training-section');
            if (trSection) trSection.classList.remove('hidden');
            const trHr = document.getElementById('training-hr');
            if (trHr) trHr.classList.remove('hidden');
        }
    }).getUserEmail();
}

    function saveTrainingData() {
       const input = document.getElementById('trainingInput').value;
       if (!input) return;
       const btn = document.getElementById('btnSaveTraining');
       btn.innerText = "Saving...";
       btn.disabled = true;

       google.script.run
         .withSuccessHandler(res => {
            alert(res);
            btn.innerText = "Save Config";
            btn.disabled = false;
            document.getElementById('trainingInput').value = '';
         })
         .withFailureHandler(err => {
            alert("Error: " + err.message);
            btn.innerText = "Save Config";
            btn.disabled = false;
         })
         .saveTrainingConfig(input);
    }

    let appData = {}; // Global variable to hold all fetched data
    let currentTab = 'products'; // Default tab
    let selectedUUIDs = new Set(); // Track selected rows

    // --- WORKFLOW & FILTER STATE VARIABLES ---
    let _activeSearchQuery = "";
    let _activeCategoryFilter = "ALL";
    let _activeQuickFilter = null;

    // Copilot schema blueprints variables memory caches
    let originalDatasetBackupPayloadSnapshot = null;
    let activeFrontendDynamicColumnSchemaMap = null;

    // --- NEW: Global variable to store URL even after input is cleared ---
    let lastDetectedUrl = "URL_NOT_FOUND";

    // Add this immediately to listen for pastes
    window.addEventListener('DOMContentLoaded', () => {
      const inputArea = document.getElementById('csvInput');
      if (inputArea) {
        inputArea.addEventListener('input', (e) => {
          const text = e.target.value.trim();
          if (text.startsWith('{')) {
            try {
              const data = JSON.parse(text);
              if (data.sourceUrl) {
                lastDetectedUrl = data.sourceUrl;
                console.log("URL Captured:", lastDetectedUrl);
              }
            } catch (err) { /* ignore partial JSON */ }
          }
        });
      }
    });

  // --- DYNAMIC HEADER CONFIG ---
    function getHeaders() {
      // Layout styles for full-height table container
      if (!document.getElementById("iris-copilot-styles-patch")) {
          var stylePatchNode = document.createElement("style");
          stylePatchNode.id = "iris-copilot-styles-patch";
          stylePatchNode.textContent = `
            #iris-copilot-container { display: flex; flex-direction: column; width: 100%; height: calc(100vh - 56px); overflow: hidden; position: relative; box-sizing: border-box; }
            #iris-main-dashboard-pane { flex: 1 1 auto; min-height: 0; display: flex; flex-direction: column; overflow: hidden; padding: 16px 24px 12px; box-sizing: border-box; }
          `;
          document.head.appendChild(stylePatchNode);
      }

      // Defaults if config not yet loaded
      const marketCode = (appData.config && appData.config.code) ? appData.config.code : '??';
      const hasEn = (appData.config && appData.config.hasEn);
      const hasRu = (appData.config && appData.config.hasRu);
      const hasEl = (appData.config && appData.config.hasEl);

      const headers = {
        'products': [
          { key: 'select', title: 'Select', width: '45px' },
          { key: 'row_num', title: '#', width: '40px' },
          { key: 'product_uuid', title: 'UUID / SKU', width: '100px' },
          { key: 'image', title: 'Image', width: '220px' },
          { key: 'category', title: 'Category', editable: true },
          { key: 'price', title: 'Price', editable: true },
          { key: 'name_market', title: `Name (${marketCode})`, editable: true },
          ...(hasEn ? [{ key: 'name_en', title: 'Name (EN)', editable: true }] : []),
          ...(hasRu ? [{ key: 'name_ru', title: 'Name (ru-RU)', editable: true }] : []),
          ...(hasEl ? [{ key: 'name_elgr', title: 'Name (el-GR)', editable: true }] : []),
          { key: 'description_market', title: `Desc (${marketCode})`, editable: true },
          ...(hasEn ? [{ key: 'description_en', title: 'Desc (EN)', editable: true }] : []),
          ...(hasRu ? [{ key: 'description_ru', title: 'Desc (ru-RU)', editable: true }] : []),
          ...(hasEl ? [{ key: 'description_elgr', title: 'Desc (el-GR)', editable: true }] : []),
          { key: 'option_groups', title: 'Option Groups', width: '350px' },
          { key: 'tags', title: 'Tags', editable: true }
        ],
        
        'option-groups': [
          { key: 'select', title: 'Select', width: '45px' },
          { key: 'row_num', title: '#', width: '40px' },
          { key: 'group_uuid', title: 'Group External ID', width: '160px' },
          { key: 'group_name_market', title: `Name (${marketCode})`, editable: true },
          ...(hasEn ? [{ key: 'group_name_en', title: 'Name (EN)', editable: true }] : []),
          ...(hasRu ? [{ key: 'group_name_ru', title: 'Name (ru-RU)', editable: true }] : []),
          ...(hasEl ? [{ key: 'group_name_elgr', title: 'Name (el-GR)', editable: true }] : []),
          { key: 'linked_options', title: 'Options in Group', width: '350px' },
          { key: 'type', title: 'Type', editable: true },
          { key: 'min', title: 'Min', editable: true },
          { key: 'max_total', title: 'Max', editable: true },
          { key: 'each_max', title: 'Each Max', editable: true }
        ],
        
        'options': [
          { key: 'select', title: 'Select', width: '45px' },
          { key: 'row_num', title: '#', width: '40px' },
          { key: 'option_uuid', title: 'Option SKU', width: '160px' },
          { key: 'option_name_market', title: `Name (${marketCode})`, editable: true },
          ...(hasEn ? [{ key: 'option_name_en', title: 'Name (EN)', editable: true }] : []),
          ...(hasRu ? [{ key: 'option_name_ru', title: 'Name (ru-RU)', editable: true }] : []),
          ...(hasEl ? [{ key: 'option_name_elgr', title: 'Name (el-GR)', editable: true }] : []),
          { key: 'price_mod', title: 'Price Mod', editable: true },
          { key: 'linked_groups', title: 'Belongs to Groups', width: '350px' },
          { key: 'tags', title: 'Tags', editable: true }
        ],
        
        'tags': [
          { key: 'select', title: 'Select', width: '45px' },
          { key: 'row_num', title: '#', width: '40px' },
          { key: 'tag_uuid', title: 'UUID', width: '100px' },
          { key: 'tag_name', title: 'Tag Name', editable: true },
          { key: 'products', title: 'Products' },
          { key: 'options', title: 'Options' }
        ]
      };
      
      return headers[currentTab] || headers['products'];
    }

    // --- IRIS LOGIC FETCHER ---
    function fetchIrisLogic() {
      // Calls the function we added to the top of IrisLogic.gs
      google.script.run
        .withSuccessHandler(bookmarkletCode => {
           const btn = document.getElementById('irisBookmark');
           const dot = document.getElementById('statusDot');
           const txt = document.getElementById('btnText');
           
           // Inject the logic into the button
           btn.href = bookmarkletCode;
           
           // Make it look active
           btn.classList.remove('disabled');
           dot.classList.add('active');
           txt.innerText = "Iris";
        })
        .withFailureHandler(err => {
           console.error("Iris Load Error:", err);
           document.getElementById('btnText').innerText = "Auth Error";
        })
        .getScraperBookmarklet();
    }

    // UPDATE YOUR EXISTING WINDOW LOAD EVENT
    window.addEventListener('load', function() {
       loadData();       // Loads your table data
       fetchIrisLogic(); // Loads the scraper button logic
    });







    // --- EXPORT LOGIC WITH PRE-EXPORT QUALITY SUMMARY ---
  function openExportModal(type) {
  if (type !== 'airtable') return;

  const drawer = document.getElementById('iris-copilot-drawer');
  if (drawer) drawer.classList.add('hidden');

  const caseIdInput = document.getElementById('caseIdInput');
  const currentCaseId = caseIdInput ? caseIdInput.value.trim() : "";

  if (!currentCaseId) {
      alert("⚠️ Case ID is missing! Please enter a Case ID in the sidebar before exporting.");
      return; 
  }

  const providerIdInput = document.getElementById('providerIdInput');
  const currentProviderId = providerIdInput ? providerIdInput.value.trim() : "";

  if (!currentProviderId) {
      showToast("⚠️ Provider ID is missing! Please enter a Provider ID in the sidebar before exporting.", "error");
      return;
  }

  document.getElementById('export-modal').classList.remove('hidden');
  const container = document.getElementById('export-buttons-container');

  // Pre-Export Quality Check Stats
  const products = appData.products || [];
  const groups = appData.optionGroups || [];
  const options = appData.options || [];
  const missingPrices = products.filter(p => !p.price || p.price === '0' || p.price === '' || parseFloat(p.price) === 0).length;
  const missingNames = products.filter(p => !p.name_market || p.name_market.trim() === '').length;

  container.innerHTML = `
    <!-- Quality Summary Card -->
    <div class="bg-slate-50 border border-slate-200 p-3 rounded-lg space-y-2 mb-3">
      <div class="flex justify-between items-center text-xs font-bold text-slate-800">
        <span>📋 Pre-Export Quality Summary</span>
        <span class="text-[10px] bg-slate-200 text-slate-700 px-2 py-0.5 rounded">Case: ${currentCaseId}</span>
      </div>
      <div class="grid grid-cols-3 gap-2 text-center text-xs">
        <div class="bg-white p-1.5 rounded border border-slate-200 font-bold text-slate-800">${products.length} <span class="block text-[10px] font-normal text-slate-500">Products</span></div>
        <div class="bg-white p-1.5 rounded border border-slate-200 font-bold text-slate-800">${groups.length} <span class="block text-[10px] font-normal text-slate-500">Groups</span></div>
        <div class="bg-white p-1.5 rounded border border-slate-200 font-bold text-slate-800">${options.length} <span class="block text-[10px] font-normal text-slate-500">Choices</span></div>
      </div>
      ${missingPrices > 0 || missingNames > 0 ? `
        <div class="p-2 bg-amber-50 border border-amber-200 text-amber-800 rounded text-[11px] font-medium flex items-center gap-1.5">
          <span>⚠️</span> <span>Warning: ${missingPrices} missing price(s), ${missingNames} missing name(s).</span>
        </div>
      ` : `
        <div class="p-2 bg-emerald-50 border border-emerald-200 text-emerald-800 rounded text-[11px] font-medium flex items-center gap-1.5">
          <span>✅</span> <span>All mandatory names & prices validated!</span>
        </div>
      `}
    </div>
    <div class="flex flex-col items-center justify-center p-3 space-y-2">
      <span class="text-xs text-gray-500 animate-pulse">Generating CSV deliverables...</span>
    </div>
  `;

  google.script.run
    .withSuccessHandler(data => {
      // Keep summary card and replace loader with download buttons
      const summaryNode = container.querySelector('.bg-slate-50');
      container.innerHTML = '';
      if (summaryNode) container.appendChild(summaryNode);

      const createBtn = (label, content, filename, colorClass = "bg-blue-50 border-blue-100 text-blue-700 hover:bg-blue-100") => {
        const btn = document.createElement('button');
        btn.className = `w-full py-2 ${colorClass} border rounded text-xs font-semibold mb-2 flex justify-between px-3 items-center transition-all`;
        btn.innerHTML = `<span>${label}</span> <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>`;

        btn.onclick = () => {
          const blob = new Blob([content], { type: 'text/csv;charset=utf-8;' });
          const url = URL.createObjectURL(blob);
          const link = document.createElement("a");
          link.setAttribute("href", url);
          link.setAttribute("download", filename);
          document.body.appendChild(link);
          link.click();
          document.body.removeChild(link);
        };
        return btn;
      };

      container.appendChild(createBtn('1. Download Product_List.csv', data.product_list, 'Product_List.csv'));
      container.appendChild(createBtn('2. Download Categories.csv', data.categories, 'Categories.csv'));
      container.appendChild(createBtn('3. Download Option_Group_with_options_list.csv', data.option_groups_expanded, 'Option_Group_with_options_list.csv'));
    })
    .withFailureHandler(err => {
      alert("Export Failed: " + err.message);
      closeExportModal();
    })
    .generateAirtableExport(currentCaseId, currentProviderId);
}

function closeExportModal() {
  document.getElementById('export-modal').classList.add('hidden');
  
  // Restore assistant drawer
  const drawer = document.getElementById('iris-copilot-drawer');
  if (drawer && typeof originalDatasetBackupPayloadSnapshot !== 'undefined' && originalDatasetBackupPayloadSnapshot) {
    drawer.classList.remove('hidden');
  }
}





    // UI refresh: comfortable / compact row density (view-only, remembered per browser)
    function toggleTableDensity() {
      var c = document.getElementById('table-container');
      if (!c) return;
      var compact = c.classList.toggle('density-compact');
      try { localStorage.setItem('iris_table_density', compact ? 'compact' : 'comfortable'); } catch (e) {}
    }
    (function applySavedDensity() {
      try {
        var c = document.getElementById('table-container');
        if (c && localStorage.getItem('iris_table_density') === 'compact') c.classList.add('density-compact');
      } catch (e) {}
    })();

    // --- SIDEBAR COLLAPSE / EXPAND CONTROLLER (SLIDE IN/OUT TO ICONS) ---
    function toggleSidebarCollapse() {
      var shell = document.getElementById('iris-shell');
      if (!shell) return;

      var isCollapsed = shell.classList.toggle('nav-collapsed');
      var icon = document.getElementById('navToggleIcon');

      if (icon) {
        icon.innerHTML = isCollapsed
          ? '<path d="M9 18l6-6-6-6" stroke="currentColor" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
          : '<path d="M15 18l-6-6 6-6" stroke="currentColor" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>';
      }

      try {
        localStorage.setItem('iris_sidebar_collapsed', isCollapsed ? 'true' : 'false');
      } catch (e) {}
    }

    // --- HEADER BUTTONS & FUNCTION CONTROLS COLLAPSE (MAXIMIZE TABLE) ---
    function toggleHeaderControlsCollapse() {
      var isMaximized = document.body.classList.toggle('table-maximized');
      var btnText = document.getElementById('btnToggleHeaderText');
      var icon = document.getElementById('headerToggleIcon');

      if (btnText) {
        btnText.textContent = isMaximized ? 'Show Controls' : 'Maximize Table';
      }

      if (icon) {
        icon.innerHTML = isMaximized
          ? '<path d="M4 14h6m0 0v6m0-6L3 21m17-7h-6m0 0v6m0-6l7 7M10 4v6m0 0H4m6 0L3 3m10 7h6m-6 0V4m0 6l7-7" stroke="currentColor" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
          : '<path d="M4 8V4m0 0h4M4 4l5 5m11-1V4m0 0h-4m4 0l-5 5M4 16v4m0 0h4m-4 0l5-5m11 5l-5-5m5 5v-4m0 4h-4" stroke="currentColor" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>';
      }

      try {
        localStorage.setItem('iris_table_maximized', isMaximized ? 'true' : 'false');
      } catch (e) {}

      // Trigger table redraw to cleanly recalculate container dimensions
      if (typeof renderCurrentTable === 'function') {
        renderCurrentTable();
      }
    }

    // --- RESTORE COLLAPSE PREFERENCES AUTOMATICALLY ON PAGE LOAD ---
    (function restoreLayoutPreferences() {
      try {
        if (localStorage.getItem('iris_sidebar_collapsed') === 'true') {
          var shell = document.getElementById('iris-shell');
          if (shell) shell.classList.add('nav-collapsed');
          var icon = document.getElementById('navToggleIcon');
          if (icon) {
            icon.innerHTML = '<path d="M9 18l6-6-6-6" stroke="currentColor" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>';
          }
        }
        if (localStorage.getItem('iris_table_maximized') === 'true') {
          document.body.classList.add('table-maximized');
          var btnText = document.getElementById('btnToggleHeaderText');
          if (btnText) btnText.textContent = 'Show Controls';
          var hIcon = document.getElementById('headerToggleIcon');
          if (hIcon) {
            hIcon.innerHTML = '<path d="M4 14h6m0 0v6m0-6L3 21m17-7h-6m0 0v6m0-6l7 7M10 4v6m0 0H4m6 0L3 3m10 7h6m-6 0V4m0 6l7-7" stroke="currentColor" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>';
          }
        }
      } catch (e) {}
    })();

    // Redesign v3: the case panel shows one step at a time (replaces the stacked accordions)
    function irisShowCaseStep(stepId) {
      document.querySelectorAll('#sidebar .iris-case-step').forEach(function (sec) { sec.classList.toggle('hidden', sec.id !== stepId); });
      document.querySelectorAll('#sidebar .iris-case-tab').forEach(function (tab) { tab.classList.toggle('active', tab.getAttribute('data-step') === stepId); });
      var body = document.querySelector('#sidebar .iris-case-body');
      if (body) body.scrollTop = 0;
    }

    function irisOpenCase(stepId) {
      irisShowCaseStep(stepId || 'acc-ingest');
      var sidebar = document.getElementById('sidebar');
      if (sidebar && sidebar.classList.contains('translate-x-full')) toggleSidebar();
    }

    // Top-bar case chip mirrors the Case ID / Provider ID / market fields
    function irisUpdateCasePill() {
      var pill = document.getElementById('iris-case-pill');
      if (!pill) return;
      var caseEl = document.getElementById('caseIdInput');
      var provEl = document.getElementById('providerIdInput');
      var mktEl = document.getElementById('importMarket');
      var caseVal = caseEl ? caseEl.value.trim() : '';
      var provVal = provEl ? provEl.value.trim() : '';
      document.getElementById('iris-case-id').textContent = caseVal || 'Not set';
      document.getElementById('iris-provider-id').textContent = provVal || 'Not set';
      document.getElementById('iris-case-market').textContent = mktEl ? mktEl.value : '';
      pill.classList.toggle('empty', !caseVal || !provVal);
    }

    // =====================================================================
    // Audit results modal (redesign v3)
    // =====================================================================
    window._auditBusy = false;       // true while an audit is running (suppresses count flicker)
    window._auditHasResult = false;  // true once at least one audit finished in this session

    var IRIS_AUDIT_CARDS = '#qa-results > div[id^="legacy-card-"], #qa-results > div[id^="compliance-card-"]';
    // Fixes the backend can apply to one cell: these must never be re-routed to a market "structure" fix.
    var IRIS_CELL_FIXES = ['title_case', 'sentence_case', 'clear_desc', 'add_tag', 'add_dot', 'edit_cell',
                           'fix_desc_lv_alco', 'fix_desc_ee_alco', 'fix_desc_sk_depo'];

    // Add a value to what a product already has (option groups / tags). The backend REPLACES the whole
    // list on write, so sending just the new value would unlink everything else.
    function irisMergeProductField(productUuid, field, valueToAdd) {
      var product = (appData.products || []).find(function (p) { return p.product_uuid === productUuid; });
      var current = product ? product[field] : '';
      var list = Array.isArray(current) ? current.slice() : (current ? String(current).split(',') : []);
      list = list.map(function (v) { return String(v).trim(); }).filter(Boolean);
      var wanted = String(valueToAdd).toLowerCase();
      if (!list.some(function (v) { return v.toLowerCase() === wanted; })) list.push(valueToAdd);
      return list.join(', ');
    }

    function irisSetAuditChip(n) {
      var chip = document.getElementById('stat-qa-chip');
      if (chip) {
        if (n === 0) {
          chip.className = "bg-emerald-50 text-emerald-700 px-2.5 py-1 rounded-md font-bold flex items-center gap-1 border border-emerald-200 hover:bg-emerald-100 cursor-pointer transition-colors";
          chip.innerHTML = "&#9989; 0 Issues";
        } else {
          chip.className = "bg-red-50 text-red-700 px-2.5 py-1 rounded-md font-bold flex items-center gap-1 border border-red-200 hover:bg-red-100 cursor-pointer transition-colors";
          chip.innerHTML = "&#9888;&#65039; " + n + " Issues";
        }
      }
      var hBadge = document.getElementById('header-qa-badge');
      if (hBadge) { hBadge.textContent = n; hBadge.classList.toggle('hidden', n === 0); }
      var sBadge = document.getElementById('sidebar-qa-badge');
      if (sBadge) { sBadge.textContent = n; sBadge.classList.toggle('hidden', n === 0); }
      var qBadge = document.getElementById('qa-badge');
      if (qBadge) {
        qBadge.textContent = n + " Issues";
        qBadge.className = (n === 0 ? "px-2 py-0.5 bg-green-100 text-green-700" : "px-2 py-0.5 bg-red-100 text-red-700") + " text-[10px] rounded-full font-bold";
        qBadge.classList.toggle('hidden', !window._auditHasResult);
      }
    }

    // Recount what is actually on screen so every number always matches the list.
    function irisRefreshAuditUi() {
      if (window._auditBusy) return;
      var n = document.querySelectorAll(IRIS_AUDIT_CARDS).length;
      var dups = document.querySelectorAll('#dup-results > div[id^="dup-card-"]').length;

      if (window._auditHasResult) irisSetAuditChip(n);

      var results = document.getElementById('qa-results');
      if (results) results.classList.toggle('hidden', n === 0);
      var dupWrap = document.getElementById('dup-wrap');
      if (dupWrap) dupWrap.classList.toggle('hidden', dups === 0);
      var empty = document.getElementById('audit-empty');
      if (empty) empty.classList.toggle('hidden', !(n === 0 && dups === 0 && window._auditHasResult));

      var title = document.getElementById('audit-modal-title');
      var sub = document.getElementById('audit-modal-sub');
      if (title) title.textContent = window._auditHasResult ? ("Audit results \u00b7 " + n + (n === 1 ? " issue" : " issues")) : "Audit results";
      if (sub) sub.textContent = !window._auditHasResult ? "Run an audit to see the issues."
        : (n === 0 ? "Nothing left to review." : "Use Auto Fix, Edit or Ignore on each card. Re-run the audit at any time.");

      var summary = document.getElementById('audit-open-summary');
      if (summary) summary.textContent = !window._auditHasResult ? "Run a check to see the issues"
        : (n === 0 ? "No open issues" : (n + (n === 1 ? " issue to review" : " issues to review")));

      if (typeof irisRefreshAuditFilterBar === 'function') irisRefreshAuditFilterBar();
    }

    function irisOpenAuditModal() {
      var modal = document.getElementById('audit-modal');
      if (!modal) return;
      var sidebar = document.getElementById('sidebar');
      if (sidebar && !sidebar.classList.contains('translate-x-full')) toggleSidebar();
      irisRefreshAuditUi();
      modal.classList.remove('hidden');
    }

    function irisCloseAuditModal() {
      var modal = document.getElementById('audit-modal');
      if (modal) modal.classList.add('hidden');
    }

    // Header chip: show the existing list, or run the first audit if there is none yet
    function irisOpenAuditResults() {
      if (window._auditHasResult) irisOpenAuditModal();
      else runQualityCheck();
    }

    function irisAuditFailed(err) {
      window._auditBusy = false;
      if (typeof IrisSwarmMesh !== 'undefined') IrisSwarmMesh.close(0);
      var msg = (err && err.message) ? err.message : String(err || 'Unknown error');
      var btn = document.getElementById('btnQA');
      var topBtn = document.getElementById('btnHeaderQA');
      var topText = document.getElementById('btnHeaderQAText');
      if (btn) { btn.innerText = "Run Check"; btn.disabled = false; }
      if (topBtn) topBtn.disabled = false;
      if (topText) topText.textContent = "Run Audit";
      setCloudSyncStatus('error');
      setStatus("Audit failed: " + msg, 'error');
      alert("Audit failed: " + msg);
    }

    window.addEventListener('DOMContentLoaded', function () {
      ['qa-results', 'dup-results'].forEach(function (id) {
        var el = document.getElementById(id);
        if (el && window.MutationObserver) new MutationObserver(function () { irisRefreshAuditUi(); }).observe(el, { childList: true });
      });
      irisRefreshAuditUi();
    });

    var IRIS_TAB_TITLES = { 'products': 'Products', 'option-groups': 'Option groups', 'options': 'Options', 'tags': 'Tags' };

    window.addEventListener('DOMContentLoaded', function () {
      ['caseIdInput', 'providerIdInput', 'importMarket'].forEach(function (id) {
        var el = document.getElementById(id);
        if (el) {
          el.addEventListener('input', irisUpdateCasePill);
          el.addEventListener('change', irisUpdateCasePill);
        }
      });
      irisUpdateCasePill();
      document.addEventListener('keydown', function (e) {
        if (e.key !== 'Escape') return;
        var audit = document.getElementById('audit-modal');
        if (audit && !audit.classList.contains('hidden')) { irisCloseAuditModal(); return; }
        var sidebar = document.getElementById('sidebar');
        if (sidebar && !sidebar.classList.contains('translate-x-full')) toggleSidebar();
      });
    });

    function openTab(tabName) {
      currentTab = tabName;

      var pageTitle = document.getElementById('iris-page-title');
      if (pageTitle) pageTitle.textContent = IRIS_TAB_TITLES[tabName] || tabName;

      // Deactivate all tab buttons
      document.querySelectorAll('.tab-button').forEach(btn => btn.classList.remove('active'));
      
      // Activate the selected tab button
      const allTabBtns = Array.from(document.querySelectorAll('.tab-button'));
      const activeBtn = allTabBtns.find(b => b.getAttribute('onclick') && b.getAttribute('onclick').includes(tabName));
      if (activeBtn) activeBtn.classList.add('active');

      // Toggle category pills visibility (only relevant for products)
      const catBar = document.getElementById('category-pills-bar');
      if (catBar) {
        catBar.style.display = (tabName === 'products') ? 'flex' : 'none';
      }

      // Re-render the table for the new tab
      renderCurrentTable();
    }

    function handleDelete(uuid) {
      if (!confirm('Are you sure you want to delete this row?')) return;

      let sheetName;
      if (currentTab === 'products') sheetName = 'Product_List';
      else if (currentTab === 'option-groups') sheetName = '2_OptionGroups';
      else if (currentTab === 'options') sheetName = '3_Options';
      else if (currentTab === 'tags') sheetName = '4_Tags';
      else return;

      google.script.run
        .withSuccessHandler(response => {
          console.log(response);
          loadData(); // Refresh data after deletion
        })
        .withFailureHandler(error => {
          console.error('Delete failed:', error);
          alert('Delete failed: ' + error.message);
        })
        .deleteRow(sheetName, uuid);
    }

 function addNewRow() {
      const addNewBtn = document.getElementById('addNewBtn');
      if (addNewBtn.disabled) return;
      addNewBtn.disabled = true;

      const tbody = document.querySelector('#table-container table tbody') || document.querySelector('#table-container tbody');
      if (!tbody) {
        addNewBtn.disabled = false;
        return;
      }

      if (tbody.querySelector('td') && tbody.querySelector('td').textContent.includes("No data found")) {
        tbody.innerHTML = '';
      }

      const headers = getHeaders();
      const newRow = document.createElement('tr');
      newRow.classList.add('new-row-editing', 'bg-yellow-50'); 

      // --- 1. Create the Actions Cell ---
      const actionsCell = document.createElement('td');
      actionsCell.classList.add('flex', 'items-center', 'space-x-2', 'p-2');

      const saveButton = document.createElement('button');
      saveButton.innerHTML = `<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="text-green-500 hover:text-green-700"><path d="M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2z"></path><polyline points="17 21 17 13 7 13 7 21"></polyline><polyline points="7 3 7 8 15 8"></polyline></svg>`;
      saveButton.onclick = () => saveNewRow(newRow);

      const cancelButton = document.createElement('button');
      cancelButton.innerHTML = `<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="text-red-500 hover:text-red-700"><line x1="18" y1="6" x2="6" y2="18"></line><line x1="6" y1="6" x2="18" y2="18"></line></svg>`;
      cancelButton.onclick = () => {
        newRow.remove();
        addNewBtn.disabled = false; 
      };

      actionsCell.appendChild(saveButton);
      actionsCell.appendChild(cancelButton);
      newRow.appendChild(actionsCell);

      // --- 2. Create Data Cells ---
      let firstEditableCell = null;
      
      headers.forEach(header => {
        const cell = document.createElement('td');
        // Force overflow visible so our custom dropdown can pop out!
        cell.style.overflow = 'visible'; 
        
        const forceEditable = ['image', 'option_groups', 'linked_groups', 'linked_options'].includes(header.key);
        
        if (header.editable || forceEditable) {
          cell.classList.add('bg-white', 'focus-within:bg-yellow-100');
          
          const isDropdownField = ['tags', 'option_groups', 'linked_groups', 'linked_options'].includes(header.key);
          
          if (isDropdownField) {
            // 🌟 NATIVE CUSTOM DROPDOWN SYSTEM
            const wrapper = document.createElement('div');
            wrapper.classList.add('relative', 'w-full', 'h-full');
            
            const inputEl = document.createElement('input');
            inputEl.type = 'text';
            inputEl.dataset.key = header.key;
            inputEl.placeholder = 'Click to select...';
            inputEl.classList.add('w-full', 'h-full', 'min-h-[40px]', 'outline-none', 'px-2', 'bg-transparent', 'text-sm');
            
            // The Dropdown Menu Container (Pops UPWARDS)
            const dropdown = document.createElement('div');
            dropdown.classList.add('absolute', 'z-[9999]', 'bottom-full', 'left-0', 'mb-1', 'w-64', 'max-h-48', 'overflow-y-auto', 'bg-white', 'border', 'border-gray-300', 'shadow-2xl', 'rounded-md', 'hidden');

            wrapper.appendChild(inputEl);
            wrapper.appendChild(dropdown);
            cell.appendChild(wrapper);
            
            if (!firstEditableCell) firstEditableCell = inputEl;

            // Gather Data
            let suggestions = [];
            if (header.key === 'tags') suggestions = (appData.tags || []).map(t => t.tag_name);
            else if (header.key === 'option_groups' || header.key === 'linked_groups') suggestions = (appData.optionGroups || []).map(g => g.group_name_market || g.group_name_en || g.group_name_ru || g.group_name_elgr);
            else if (header.key === 'linked_options') suggestions = (appData.options || []).map(o => o.option_name_market || o.option_name_en || o.option_name_ru || o.option_name_elgr);
            
            suggestions = [...new Set(suggestions.filter(Boolean))];

            // 🧠 Custom Dropdown Logic
            const renderSuggestions = () => {
                // Get the current word being typed (after the last comma)
                const parts = inputEl.value.split(',');
                const currentSearch = parts[parts.length - 1].trim().toLowerCase();
                
                dropdown.innerHTML = ''; // Clear old list
                
                // Filter matches
                const matches = suggestions.filter(s => s.toLowerCase().includes(currentSearch));
                
                // Hide if no matches or if exact match already typed
                if (matches.length === 0 || (matches.length === 1 && matches[0].toLowerCase() === currentSearch)) {
                    dropdown.classList.add('hidden');
                    return;
                }

                // Render list
                matches.forEach(match => {
                    const item = document.createElement('div');
                    item.className = 'p-2 hover:bg-green-100 cursor-pointer border-b border-gray-100 text-sm transition-colors text-gray-800';
                    item.textContent = match;
                    
                    // mousedown fires BEFORE blur, crucial for clicking!
                    item.onmousedown = (e) => { 
                        e.preventDefault(); 
                        parts[parts.length - 1] = ' ' + match; // Replace current word with selection
                        inputEl.value = parts.join(',').trim() + ', '; // Stitch commas back together
                        dropdown.classList.add('hidden');
                        inputEl.focus(); // Keep cursor active
                    };
                    dropdown.appendChild(item);
                });
                dropdown.classList.remove('hidden');
            };

            // Event Listeners
            inputEl.addEventListener('focus', renderSuggestions);
            inputEl.addEventListener('input', renderSuggestions);
            inputEl.addEventListener('blur', () => dropdown.classList.add('hidden'));

          } else {
            // Standard Text Field
            const innerDiv = document.createElement('div');
            innerDiv.setAttribute('contenteditable', 'true');
            innerDiv.dataset.key = header.key;
            innerDiv.classList.add('w-full', 'h-full', 'min-h-[40px]', 'outline-none', 'px-2', 'py-2');
            cell.appendChild(innerDiv);
            if (!firstEditableCell) firstEditableCell = innerDiv;
          }

        } else {
          cell.textContent = '–'; 
          cell.classList.add('text-gray-400', 'text-center');
        }
        newRow.appendChild(cell);
      });

      tbody.appendChild(newRow);

      if (firstEditableCell) firstEditableCell.focus();
    }

    function saveNewRow(rowElement) {
      const newData = {};
      const cells = rowElement.querySelectorAll('input[type="text"], [contenteditable="true"]');

      cells.forEach(cell => {
        newData[cell.dataset.key] = cell.tagName === 'INPUT' ? cell.value.trim() : cell.textContent.trim();
      });

      let sheetName;
      if (currentTab === 'products') sheetName = 'Product_List';
      else if (currentTab === 'option-groups') sheetName = '2_OptionGroups';
      else if (currentTab === 'options') sheetName = '3_Options';
      else if (currentTab === 'tags') sheetName = '4_Tags';
      else return;

      rowElement.style.opacity = '0.5';
      const saveButton = rowElement.querySelector('button');
      if (saveButton) saveButton.innerHTML = 'Saving...'; 

      google.script.run
        .withSuccessHandler(response => {
          // Re-fetch database to recalculate all group-option bidirectional links
          loadData();
          document.getElementById('addNewBtn').disabled = false;
        })
        .withFailureHandler(error => {
          alert('Failed to save new row: ' + error.message);
          rowElement.style.opacity = '1';
          if (saveButton) saveButton.innerHTML = `Save`; 
          document.getElementById('addNewBtn').disabled = false;
        })
        .createRow(sheetName, newData);
    }

    function copyToClipboard(text) {
      navigator.clipboard.writeText(text).then(() => {
        // Optional: Show a toast or notification
        console.log('Copied to clipboard:', text);
      }).catch(err => {
        console.error('Failed to copy:', err);
      });
    }

   function renderTable(containerId, data, headers) {
      const container = document.getElementById(containerId);
      const isDataEmpty = !data || data.length === 0;

      const tableInfo = {
        'products': { title: 'Products', icon: '📦' },
        'option-groups': { title: 'Option Groups', icon: '🧩' },
        'options': { title: 'Options', icon: '🏷️' },
        'tags': { title: 'Tags', icon: '🔖' }
      };
      const info = tableInfo[currentTab] || { title: 'Data', icon: '📄' };

      let tableHtml = `
        <div class="p-3 border-b border-gray-200 flex justify-between items-center sticky left-0 bg-white z-10">
          <div class="flex items-center space-x-3">
             <h2 class="text-base font-bold text-gray-800 flex items-center">
                <span class="mr-1.5">${info.icon}</span>
                <span>${info.title}</span>
             </h2>
             <div id="bulkActions" class="hidden flex items-center space-x-2 bg-indigo-50/90 px-3 py-1 rounded-lg border border-indigo-200">
                <span class="text-xs font-bold text-indigo-900" id="selectedCount">0 selected</span>
                <span class="text-gray-300">|</span>
                <button onclick="openBulkCategoryModal()" class="text-xs text-indigo-700 font-bold hover:text-indigo-900 hover:underline flex items-center gap-1">📁 Set Category</button>
                <span class="text-gray-300">|</span>
                <button onclick="openBulkTagModal()" class="text-xs text-indigo-700 font-bold hover:text-indigo-900 hover:underline flex items-center gap-1">🏷️ Add Tag</button>
                <span class="text-gray-300">|</span>
                <button onclick="deleteSelected()" class="text-xs text-red-600 font-bold hover:underline flex items-center gap-1">🗑️ Delete</button>
             </div>
          </div>
          <div class="flex space-x-2">
            <button type="button" id="densityBtn" onclick="toggleTableDensity()" class="px-3 py-1 rounded-md text-xs font-semibold" title="Switch between comfortable and compact rows">↕ Density</button>
            <button id="addNewBtn" onclick="addNewRow()" class="px-3 py-1 bg-green-600 text-white rounded-md text-xs font-semibold hover:bg-green-700 disabled:bg-gray-400">Add New</button>
          </div>
        </div>
      `;

      const table = document.createElement('table');
      const tbody = document.createElement('tbody');

      if (isDataEmpty) {
        container.innerHTML = tableHtml; 
        const emptyTable = document.createElement('table');
        const thead = document.createElement('thead');
        const headerRow = document.createElement('tr');
        const th = document.createElement('th');
        th.textContent = 'Actions';
        headerRow.appendChild(th);
        
        headers.forEach(headerInfo => {
          const th = document.createElement('th');
          th.textContent = headerInfo.title;
          if (headerInfo.width) {
             th.style.minWidth = headerInfo.width;
             th.style.width = headerInfo.width;
          }
          headerRow.appendChild(th);
        });
        thead.appendChild(headerRow);
        emptyTable.appendChild(thead);

        const emptyTbody = document.createElement('tbody');
        const emptyRow = document.createElement('tr');
        const emptyCell = document.createElement('td');
        emptyCell.colSpan = headers.length + 1;
        emptyCell.className = "p-8 text-center text-gray-500";
        emptyCell.textContent = "No data found. Start by creating an item.";
        emptyRow.appendChild(emptyCell);
        emptyTbody.appendChild(emptyRow);
        emptyTable.appendChild(emptyTbody);

        container.appendChild(emptyTable);
        return; 
      }

      const thead = document.createElement('thead');
      const headerRow = document.createElement('tr');
      
      const thAction = document.createElement('th');
      thAction.textContent = 'Actions';
      thAction.style.width = '80px';
      thAction.style.minWidth = '80px';
      thAction.style.textAlign = 'center';
      headerRow.appendChild(thAction);
      
      headers.forEach(headerInfo => {
        const th = document.createElement('th');
        
        if (headerInfo.key === 'select') {
            th.innerHTML = `<div class="px-2 py-1 flex justify-center"><input type="checkbox" onclick="toggleSelectAll(this)" class="cursor-pointer w-4 h-4 rounded text-green-600 focus:ring-green-500"></div>`;
            th.style.width = '45px';
            th.style.minWidth = '45px';
            headerRow.appendChild(th);
            return;
        }

        const headerContainer = document.createElement('div');
        headerContainer.className = "flex items-center justify-between space-x-2";
        
        const titleSpan = document.createElement('span');
        titleSpan.textContent = headerInfo.title;
        headerContainer.appendChild(titleSpan);

        if (headerInfo.key !== 'row_num') {
           const copyBtn = document.createElement('button');
           copyBtn.className = "text-gray-400 hover:text-green-600 transition p-1 rounded hover:bg-gray-100";
           copyBtn.title = "Copy entire column for Airtable";
           copyBtn.innerHTML = `<svg xmlns="http://www.w3.org/2000/svg" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="9" y="9" width="13" height="13" rx="2" ry="2"></rect><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"></path></svg>`;
           
           copyBtn.onclick = (e) => {
             e.stopPropagation(); 
             copyColumnToClipboard(headerInfo.key);
           };
           headerContainer.appendChild(copyBtn);
        }

        th.appendChild(headerContainer);
        if (headerInfo.width) {
          th.style.minWidth = headerInfo.width;
          th.style.width = headerInfo.width;
        }
        headerRow.appendChild(th);
      });
      thead.appendChild(headerRow);
      table.appendChild(thead);

      // --- CREATE TABLE BODY ---
      data.forEach((rowData, index) => {
        const row = document.createElement('tr');
        const uuid = rowData[Object.keys(rowData).find(k => k.includes('uuid'))];
        row.dataset.uuid = uuid; 
        
        const tdActions = document.createElement('td');
        tdActions.className = "px-3 py-2 text-center"; 
        tdActions.innerHTML = `
          <div class="inline-flex items-center justify-center space-x-3">
            <span class="drag-handle text-gray-400 hover:text-gray-600 cursor-grab select-none px-1" title="Drag to reorder">⋮⋮</span>
            <button type="button" onclick="handleDelete('${uuid}')" title="Delete Row" class="text-gray-300 hover:text-red-600 hover:bg-red-50 p-1 rounded-md transition-colors">
              <svg xmlns="http://www.w3.org/2000/svg" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <polyline points="3 6 5 6 21 6"></polyline>
                <path d="M19 6v14a2 2 0 0 1-2-2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"></path>
              </svg>
            </button>
          </div>
        `;
        row.appendChild(tdActions);

        headers.forEach(headerInfo => {
          const td = document.createElement('td');
          // Bind the matching layout configuration keys to cell nodes for real-time target identification passes
          td.dataset.fieldKey = headerInfo.key;
          const cellValue = rowData[headerInfo.key];

          // Apply subtle corner pip when active audit hints target this cell
          if (uuid && window._irisCellHintsMap && window._irisCellHintsMap.has(uuid + '|' + headerInfo.key)) {
            const hintInfo = window._irisCellHintsMap.get(uuid + '|' + headerInfo.key);
            td.classList.add(hintInfo.engine === 'ai' ? 'iris-hint-ai' : 'iris-hint-rule');
            td.title = hintInfo.title;
          }

          if (headerInfo.key === 'select') {
             const isSelected = selectedUUIDs.has(uuid);
             td.innerHTML = `<div class="px-2 py-1 flex justify-center"><input type="checkbox" class="row-checkbox cursor-pointer w-4 h-4 rounded text-green-600 focus:ring-green-500" ${isSelected ? 'checked' : ''} onclick="toggleSelection('${uuid}', this)"></div>`;
             if (isSelected) row.classList.add('bg-blue-50');
             td.style.textAlign = 'center';
          }
          else if (headerInfo.key === 'row_num') {
             td.textContent = index + 1;
             td.style.color = '#9ca3af';
             td.style.fontWeight = 'bold';
             td.style.textAlign = 'center';
          } 
          else if (headerInfo.key.includes('uuid')) {
            td.innerHTML = `
              <div class="flex items-center space-x-2">
                <span>${cellValue ? cellValue.substring(0, 8) : ''}...</span>
                <svg onclick="copyToClipboard('${cellValue}')" xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="cursor-pointer text-gray-400 hover:text-gray-700">
                  <rect x="9" y="9" width="13" height="13" rx="2" ry="2"></rect>
                  <path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"></path>
                </svg>
              </div>
            `;
          } 
          else if (headerInfo.key === 'image') {
            td.style.overflow = 'visible';
            td.classList.add('p-2', 'align-top');

            let originalUrl = rowData['original_link'];
            if (!originalUrl && rowData['image']) {
                const match = String(rowData['image']).match(/"([^"]+)"/);
                if (match) originalUrl = match[1];
                else if (String(rowData['image']).startsWith('http')) originalUrl = rowData['image'];
            }
            
            // Run Drive conversion for UI rendering
            originalUrl = convertDriveLink(originalUrl);

            const wrapper = document.createElement('div');
            wrapper.classList.add('relative', 'w-full', 'h-full', 'min-h-[48px]', 'flex', 'items-center');

            // --- READ MODE ---
            const readUI = document.createElement('div');
            readUI.classList.add('flex', 'items-center', 'space-x-3', 'w-full', 'cursor-pointer', 'hover:bg-gray-50', 'p-1', 'rounded', 'transition-colors');
            
            // SAFE HTML CONCATENATION (No nested backticks)
            const updateReadUI = (url) => {
              const imgHtml = url ? '<img src="' + url + '" class="thumbnail" alt="Image">' : '<div class="thumbnail bg-gray-100 flex items-center justify-center text-[10px] text-gray-400">No Img</div>';
              const linkHtml = url ? '<a href="' + url + '" target="_blank" class="text-blue-600 hover:underline text-xs" onclick="event.stopPropagation()">Open Link</a>' : '<span class="text-xs text-gray-400 font-medium">Click to add URL</span>';
              readUI.innerHTML = imgHtml + linkHtml;
            };
            
            updateReadUI(originalUrl);

            // --- EDIT MODE ---
            const editUI = document.createElement('input');
            editUI.type = 'text';
            editUI.dataset.key = headerInfo.key;
            editUI.value = originalUrl || '';
            editUI.placeholder = 'Paste Image URL...';
            editUI.classList.add('hidden', 'w-full', 'h-full', 'min-h-[40px]', 'outline-none', 'px-2', 'text-sm', 'border', 'border-green-400', 'rounded', 'shadow-sm');

            wrapper.appendChild(readUI);
            wrapper.appendChild(editUI);
            td.appendChild(wrapper);

            // Toggle to Edit Mode
            readUI.onclick = () => {
              readUI.classList.add('hidden');
              editUI.classList.remove('hidden');
              editUI.focus();
            };

            // Toggle to Read Mode and Save
            editUI.onblur = (e) => {
              const newUrl = convertDriveLink(e.target.value.trim());
              e.target.value = newUrl; 
              
              updateReadUI(newUrl); 

              editUI.classList.add('hidden');
              readUI.classList.remove('hidden');

              // Trigger backend save if changed
              if (newUrl !== originalUrl) {
                originalUrl = newUrl; 
                handleCellEdit({ target: editUI }, containerId, rowData, headerInfo.key);
              }
            };
          } 
          else if (headerInfo.key.includes('name')) {
            td.textContent = cellValue || '';
            if (headerInfo.editable) {
                td.setAttribute('contenteditable', 'true');
                td.classList.add('bg-white', 'focus:bg-yellow-100', 'px-2', 'py-2');
                td.addEventListener('blur', (e) => handleCellEdit(e, containerId, rowData, headerInfo.key));
            }
          }  
          // 🌟 THE HYBRID BUBBLE SYSTEM FOR OPTION GROUPS / TAGS
          else {
            td.style.overflow = 'visible'; 

            const isRelational = ['tags', 'option_groups', 'linked_groups', 'linked_options', 'products', 'options'].includes(headerInfo.key);
            const isEditable = headerInfo.editable || isRelational;

            let bubblesData = [];
            if (Array.isArray(cellValue)) {
                bubblesData = cellValue.map(item => {
                    if (typeof item === 'string') return item;
                    // 🧠 WOLT/IRIS NESTED RELATION OVERRIDE
                    // Automatically intercept structured options data maps and stitch them into a clean string label
                    if (item.group && item.name) {
                        let pricePart = item.price && item.price !== "0.00" ? ` (+${item.price})` : '';
                        return `${item.group} ➔ ${item.name}${pricePart}`;
                    }
                    return item.group_name_market || item.option_name_market || item.tag_name || item.name || 'Unnamed';
                }).filter(Boolean);
            } else if (cellValue && typeof cellValue === 'string') {
                bubblesData = cellValue.split(',').map(s => s.trim()).filter(Boolean);
            }

            if (isRelational) {
              const wrapper = document.createElement('div');
              wrapper.classList.add('flex', 'flex-wrap', 'gap-1.5', 'min-h-[40px]', 'align-top', 'relative');
              
              if (isEditable) {
                td.classList.add('bg-white', 'focus-within:bg-yellow-100', 'cursor-text', 'p-2');
                td.onclick = (e) => {
                    if (e.target.tagName !== 'INPUT' && e.target.tagName !== 'SPAN' && e.target.tagName !== 'SVG' && e.target.tagName !== 'line') {
                        const inp = wrapper.querySelector('input');
                        if (inp) inp.focus();
                    }
                };
              } else {
                td.classList.add('p-2');
              }

              let currentItems = [...bubblesData];

              const inputEl = document.createElement('input');
              inputEl.type = 'text';
              inputEl.dataset.key = headerInfo.key;
              inputEl.value = ''; 
              inputEl.placeholder = isEditable ? 'Type to add...' : '';
              inputEl.classList.add('text-sm', 'outline-none', 'flex-grow', 'bg-transparent', 'p-0', 'min-w-[100px]');
              if (!isEditable) inputEl.classList.add('hidden');

              const renderBubbles = () => {
                  Array.from(wrapper.querySelectorAll('.pill-bubble')).forEach(el => el.remove());
                  
                  currentItems.forEach(label => {
                    const pill = document.createElement('span');
                    const isOptionGroup = (headerInfo.key === 'option_groups' || headerInfo.key === 'linked_groups');
                    pill.className = `pill-bubble inline-flex items-center gap-1 px-2.5 py-1 rounded-full text-xs font-medium border ${isOptionGroup ? 'cursor-pointer hover:shadow-xs hover:scale-102 transition-transform' : ''}`;

                    const dynamicColors = getColorForString(label);
                    pill.style.backgroundColor = dynamicColors.bg;
                    pill.style.color = dynamicColors.text;
                    pill.style.borderColor = dynamicColors.border;

                    const textSpan = document.createElement('span');
                    textSpan.textContent = label;
                    if (isOptionGroup) {
                      textSpan.title = "Click to inspect choices & pricing";
                      textSpan.onclick = (e) => {
                        e.stopPropagation();
                        openOptionGroupPopover(label, pill, e);
                      };
                    }
                    pill.appendChild(textSpan);
                    
                    if (isEditable) {
                        const deleteBtn = document.createElement('span');
                        deleteBtn.className = 'ml-1 cursor-pointer hover:text-red-600 transition-colors flex items-center';
                        deleteBtn.innerHTML = `<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="6" x2="6" y2="18"></line><line x1="6" y1="6" x2="18" y2="18"></line></svg>`;
                        deleteBtn.onclick = (e) => {
                            e.stopPropagation(); 
                            currentItems = currentItems.filter(p => p !== label);
                            renderBubbles(); 
                            handleCellEdit({ target: { tagName: 'INPUT', value: currentItems.join(', ') } }, containerId, rowData, headerInfo.key);
                        };
                        pill.appendChild(deleteBtn);
                    }
                    wrapper.insertBefore(pill, inputEl);
                  });
              };

              const dropdown = document.createElement('div');
              dropdown.classList.add('absolute', 'z-[9999]', 'top-full', 'left-0', 'mt-1', 'w-64', 'max-h-48', 'overflow-y-auto', 'bg-white', 'border', 'border-gray-300', 'shadow-2xl', 'rounded-md', 'hidden');

              wrapper.appendChild(inputEl);
              wrapper.appendChild(dropdown);
              renderBubbles(); 

              if (isEditable) {
                  let suggestions = [];
                  if (headerInfo.key === 'tags') suggestions = (appData.tags || []).map(t => t.tag_name);
                  else if (headerInfo.key === 'option_groups' || headerInfo.key === 'linked_groups') suggestions = (appData.optionGroups || []).map(g => g.group_name_market || g.group_name_en || g.group_name_ru || g.group_name_elgr);
                  else if (headerInfo.key === 'linked_options') suggestions = (appData.options || []).map(o => o.option_name_market || o.option_name_en || o.option_name_ru || o.option_name_elgr);
                  suggestions = [...new Set(suggestions.filter(Boolean))];

                  const renderSuggestions = () => {
                      const currentSearch = inputEl.value.trim().toLowerCase();
                      dropdown.innerHTML = ''; 
                      
                      const matches = suggestions.filter(s => s.toLowerCase().includes(currentSearch) && !currentItems.includes(s));
                      
                      if (matches.length === 0) {
                          dropdown.classList.add('hidden');
                          return;
                      }

                      matches.forEach(match => {
                          const item = document.createElement('div');
                          item.className = 'p-2 hover:bg-green-100 cursor-pointer border-b border-gray-100 text-sm transition-colors text-gray-800';
                          item.textContent = match;
                          
                          item.onmousedown = (e) => { 
                              e.preventDefault(); e.stopPropagation();
                              currentItems.push(match); 
                              inputEl.value = ''; 
                              dropdown.classList.add('hidden');
                              inputEl.focus(); 
                              renderBubbles(); 
                              handleCellEdit({ target: { tagName: 'INPUT', value: currentItems.join(', ') } }, containerId, rowData, headerInfo.key);
                          };
                          dropdown.appendChild(item);
                      });
                      dropdown.classList.remove('hidden');
                  };

                  inputEl.addEventListener('focus', renderSuggestions);
                  inputEl.addEventListener('input', renderSuggestions);
                  inputEl.addEventListener('blur', (e) => {
                      dropdown.classList.add('hidden');
                      if (inputEl.value.trim() !== '') {
                          currentItems.push(inputEl.value.trim());
                          inputEl.value = '';
                          renderBubbles();
                          handleCellEdit({ target: { tagName: 'INPUT', value: currentItems.join(', ') } }, containerId, rowData, headerInfo.key);
                      }
                  });
              }
              td.appendChild(wrapper);

            } else {
              // Standard Text/Editable Fields - Secure check to preserve numerical 0
              const textValue = Array.isArray(cellValue) ? bubblesData.join(', ') : ((cellValue === 0 || cellValue === "0") ? "0" : (cellValue || ''));
              if (isEditable) {
                  td.classList.add('bg-white', 'focus-within:bg-yellow-100', 'align-top', 'px-2', 'py-2');
                  const innerDiv = document.createElement('div');
                  innerDiv.setAttribute('contenteditable', 'true');
                  innerDiv.dataset.key = headerInfo.key;
                  innerDiv.textContent = textValue;
                  innerDiv.classList.add('w-full', 'h-full', 'min-h-[40px]', 'outline-none');
                  td.appendChild(innerDiv);
                  innerDiv.addEventListener('blur', (e) => handleCellEdit(e, containerId, rowData, headerInfo.key));
              } else {
                  td.textContent = (textValue === "0" || textValue !== "") ? textValue : '–';
                  td.classList.add('text-gray-400', 'text-center', 'px-2', 'py-2');
              }
            }
          }
          row.appendChild(td);
        });
        tbody.appendChild(row);
      });
      table.appendChild(tbody);

      container.innerHTML = tableHtml;
      container.appendChild(table);
    }

    // --- HELPER FUNCTIONS FOR COPYING (REQUIRED) ---

    function copyColumnToClipboard(key) {
      // 1. Map Tab to Data
      const dataMap = {
        'products': appData.products,
        'option-groups': appData.optionGroups,
        'options': appData.options,
        'tags': appData.tags
      };

      const data = dataMap[currentTab];

      if (!data || data.length === 0) {
        alert("No data available to copy.");
        return;
      }
      
      // 2. Extract and Format Data
      const textToCopy = data.map(row => {
        let val;

        // --- NEW LOGIC: If copying Image column, grab the Source URL instead ---
        if (key === 'image') {
           val = row['original_link']; 
        } else {
           val = row[key];
        }
        // -----------------------------------------------------------------------

        // Handle Array Data (Option Groups, Tags)
        if (Array.isArray(val)) {
           return val.map(item => {
             if (typeof item === 'string') return item;
             if (item.group && item.name) return `${item.group}: ${item.name}`;
             return item.group_name_market || item.option_name_market || item.tag_name || item.name || '';
           }).join(', '); 
        }
        
        if (val === null || val === undefined) return "";
        
        // Clean up common issues
        let strVal = String(val).trim();
        
        // If it looks like a formula =IMAGE("url"), try to extract url as fallback
        if (strVal.startsWith('=IMAGE')) {
            const match = strVal.match(/"([^"]+)"/);
            if (match) return match[1];
        }

        return strVal;
      }).join('\n');

      // 3. Write to Clipboard
      navigator.clipboard.writeText(textToCopy).then(() => {
        showToast(`Column copied!`);
      }).catch(err => {
        console.error('Failed to copy: ', err);
        const textArea = document.createElement("textarea");
        textArea.value = textToCopy;
        document.body.appendChild(textArea);
        textArea.select();
        document.execCommand("Copy");
        textArea.remove();
        showToast(`Column copied!`);
      });
    }

    function showToast(message, type = 'info') {
      // Remove existing toast if any
      const existing = document.getElementById('toast-notification');
      if (existing) existing.remove();

      const toast = document.createElement('div');
      toast.id = 'toast-notification';
      
      let bgClass = "bg-gray-800";
      let icon = "📋";
      if (type === 'error' || type === 'warning') {
        bgClass = "bg-red-600";
        icon = "⚠️";
      }
      
      toast.className = `fixed bottom-5 right-5 ${bgClass} text-white px-6 py-3 rounded-lg shadow-xl z-50 text-sm font-medium animate-bounce flex items-center`;
      toast.innerHTML = `<span class="mr-2">${icon}</span> ${message}`;
      
      document.body.appendChild(toast);
      
      // Auto remove after 3 seconds
      setTimeout(() => {
        toast.style.opacity = '0';
        toast.style.transition = 'opacity 0.5s';
        setTimeout(() => toast.remove(), 500);
      }, 3000);
    }

    // --- 🪄 1-CLICK TEXT HYGIENE & SANITIZE ENGINE WITH DETAILED LOGGING ---
    function toTitleCase(str) {
      if (!str || typeof str !== 'string') return str ? String(str) : "";
      const smallWords = /^(a|an|and|as|at|but|by|en|for|if|in|nor|of|on|or|per|the|to|v.?|vs.?|via|with|from|without|into|onto|than|over|off|out|de|da|do|das|dos|e|o|os|as|em|por|para|com|um|uma|uns|umas|la|le|les|un|une|et|ou|du|des|cu|în|pe|din|și|si|sau|fără|fara|pentru|sub|spre|către|catre|ai|ale|alor|cel|cea|cei|cele|və|ilə|ile|üçün|ucun|ya|ki|də|üzrə|uzre|ar|bez|un|vai|uz|pie|no|par|pēc|pec|pa|kā|ka|και|με|χωρίς|χωρις|για|σε|από|απο|του|της|των|το|τα|ο|η|οι|στη|στο|στην|στον|στα|στις|στους|z|do|w|na|ze|od|po|za|s|v|k|o|u)$/i;
      const knownAcronyms = /^(BBQ|BLT|IPA|XL|XXL|XXXL|KFC|DOP|DOC|BIO|USA|UK|ID|SKU|ALCO|ABV|CBD|THC|GF|VG|DF|NF|EF|SF)$/i;
      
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

    function applyMarketCasing(str, market, isEnglish = false) {
      if (!str) return "";
      str = String(str).trim();
      if (!str) return "";
      if (isEnglish) return toTitleCase(str);

      const sentenceMarkets = ['LT', 'RU', 'SK', 'PL', 'EE', 'UA', 'BG', 'CZ'];
      if (sentenceMarkets.includes(market)) {
        return str.charAt(0).toUpperCase() + str.slice(1);
      } else {
        return toTitleCase(str);
      }
    }

    // --- Clean all helpers: a unit or currency glued to a word is not a weight or a price ---
    // "2 Gambas" is not "2 g", "4 Lamb Chops" is not "4 l", "1/2 Leitao" is not a price in lei.
    function irisIsWordChar(ch) {
      return !!ch && /[\p{L}\p{N}]/u.test(ch);
    }

    // Removes every match of the global regex `re`, except matches touching a letter or digit.
    // Each removed match leaves one space behind, so neighbouring words never get glued together.
    function irisStripSafe(str, re) {
      var s = String(str);
      var copy = new RegExp(re.source, re.flags.indexOf('g') > -1 ? re.flags : re.flags + 'g');
      return s.replace(copy, function (m) {
        var offset = arguments[arguments.length - 2];
        var whole = arguments[arguments.length - 1];
        var firstDigit = m.search(/\d/);
        var before = firstDigit > -1 ? whole.charAt(offset + firstDigit - 1) : '';
        var core = m.replace(/[\s)]+$/, '');
        var after = whole.charAt(offset + core.length);
        if (irisIsWordChar(before) || irisIsWordChar(after)) return m;
        return ' ';
      });
    }

    function irisHasMatch(str, re) {
      var s = String(str);
      return irisStripSafe(s, re) !== s;
    }

    // The weights found in a name, or null when there are none or when the name is nothing but a weight
    // (cleaning it would leave the name blank).
    function irisFindWeights(str, re) {
      var s = String(str);
      var found = [];
      var copy = new RegExp(re.source, re.flags.indexOf('g') > -1 ? re.flags : re.flags + 'g');
      s.replace(copy, function (m) {
        var offset = arguments[arguments.length - 2];
        var firstDigit = m.search(/\d/);
        var before = firstDigit > -1 ? s.charAt(offset + firstDigit - 1) : '';
        var after = s.charAt(offset + m.replace(/[\s)]+$/, '').length);
        if (!irisIsWordChar(before) && !irisIsWordChar(after)) found.push(m);
        return m;
      });
      if (!found.length) return null;
      var left = irisStripSafe(s, re).replace(/\s{2,}/g, ' ').trim();
      return left ? found : null;
    }

    function runTextHygiene(mode = 'all') {
      const hasProducts = appData.products && appData.products.length > 0;
      const hasGroups = appData.optionGroups && appData.optionGroups.length > 0;
      const hasOptions = appData.options && appData.options.length > 0;

      if (!hasProducts && !hasGroups && !hasOptions) {
        showToast("No data in workspace to clean!", "warning");
        return;
      }

      const market = (document.getElementById('importMarket') ? document.getElementById('importMarket').value : 'PT') || 'PT';
      
      // 🇺🇦 Updated price pattern with Unicode/Cyrillic currency support and safe boundary matching
      const pricePatterns = /(?:(?:\d+(?:[.,]\d{1,2})?\s*(?:€|\$|£|zł|lei|kč|лв|₴|грн|₸|₼|gh₵|ksh|eur|pln|ron|czk|bgn|uah|azn))|(?:(?:€|\$|£|₴)\s*\d+(?:[.,]\d{1,2})?)|(?:\(\s*\d+(?:[.,]\d{1,2})?\s*(?:€|\$|£|zł|lei|kč|eur|₴|грн|uah)\s*\)))/gi;
      
      // 🇺🇦 Updated weight pattern: Removed strict \b to correctly match Cyrillic units attached to digits like "550г" or "(550г)"
      const weightPatterns = /(?:\(?\s*(\d+(?:[.,]\d+)?\s*(?:kg|g|gr|gram|grams|ml|cl|l|liters|л|г|кг|мл|шт|pcs|szt|vnt|gabal))\s*\)?)/gi;

      const batchProducts = [];
      const batchOptionGroups = [];
      const batchOptions = [];
      const changeLogs = [];

      // =============================================================
      // A. PRODUCTS HYGIENE
      // =============================================================
      (appData.products || []).forEach(p => {
        let modified = false;
        const prodTitle = String(p.name_market || p.name_en || 'Product');

        // 1. Clean Price Bleeds from Name & Description
        if (mode === 'all' || mode === 'prices') {
          if (p.name_market && typeof p.name_market === 'string' && irisHasMatch(p.name_market, pricePatterns)) {
            const oldVal = p.name_market;
            const cleaned = irisStripSafe(p.name_market, pricePatterns).replace(/\s*[-–—]\s*$/, '').replace(/\s{2,}/g, ' ').trim();
            if (cleaned && cleaned !== oldVal) {
              p.name_market = cleaned;
              changeLogs.push({ entityBadge: '📦 Product', uuid: p.product_uuid, name: prodTitle, field: 'Title (Market)', rule: '🧹 Stripped Price Bleed', oldVal, newVal: cleaned });
              modified = true;
            }
          }
          if (p.name_en && typeof p.name_en === 'string' && irisHasMatch(p.name_en, pricePatterns)) {
            const oldVal = p.name_en;
            const cleaned = irisStripSafe(p.name_en, pricePatterns).replace(/\s*[-–—]\s*$/, '').replace(/\s{2,}/g, ' ').trim();
            if (cleaned && cleaned !== oldVal) {
              p.name_en = cleaned;
              changeLogs.push({ entityBadge: '📦 Product', uuid: p.product_uuid, name: prodTitle, field: 'Title (EN)', rule: '🧹 Stripped Price Bleed', oldVal, newVal: cleaned });
              modified = true;
            }
          }
          if (p.description_market && typeof p.description_market === 'string' && irisHasMatch(p.description_market, pricePatterns)) {
            const oldVal = p.description_market;
            const cleaned = irisStripSafe(p.description_market, pricePatterns).replace(/\s{2,}/g, ' ').trim();
            if (cleaned && cleaned !== oldVal) {
              p.description_market = cleaned;
              changeLogs.push({ entityBadge: '📦 Product', uuid: p.product_uuid, name: prodTitle, field: 'Description (Market)', rule: '🧹 Stripped Price Bleed', oldVal, newVal: cleaned });
              modified = true;
            }
          }
          if (p.description_en && typeof p.description_en === 'string' && irisHasMatch(p.description_en, pricePatterns)) {
            const oldVal = p.description_en;
            const cleaned = irisStripSafe(p.description_en, pricePatterns).replace(/\s{2,}/g, ' ').trim();
            if (cleaned && cleaned !== oldVal) {
              p.description_en = cleaned;
              changeLogs.push({ entityBadge: '📦 Product', uuid: p.product_uuid, name: prodTitle, field: 'Description (EN)', rule: '🧹 Stripped Price Bleed', oldVal, newVal: cleaned });
              modified = true;
            }
          }
        }

        // 2. Trim Weights from Titles & Move to Description
        if (mode === 'all' || mode === 'weights') {
          if (p.name_market && typeof p.name_market === 'string') {
            let match = irisFindWeights(p.name_market, weightPatterns);
            if (match) {
              let extractedWeight = match[0].replace(/[()]/g, '').trim();
              const oldTitle = p.name_market;
              const oldDesc = String(p.description_market || '');
              p.name_market = irisStripSafe(p.name_market, weightPatterns).replace(/\s*[-–—]\s*$/, '').replace(/\s{2,}/g, ' ').trim();
              if (p.description_market && !String(p.description_market).includes(extractedWeight)) {
                p.description_market = (p.description_market + ' (' + extractedWeight + ')').trim();
              } else if (!p.description_market) {
                p.description_market = extractedWeight;
              }
              changeLogs.push({ entityBadge: '📦 Product', uuid: p.product_uuid, name: prodTitle, field: 'Title ➔ Description', rule: `⚖️ Moved Weight (${extractedWeight})`, oldVal: `${oldTitle} | "${oldDesc}"`, newVal: `${p.name_market} | "${p.description_market}"` });
              modified = true;
            }
          }
          if (p.name_en && typeof p.name_en === 'string') {
            let matchEn = irisFindWeights(p.name_en, weightPatterns);
            if (matchEn) {
              let extractedWeightEn = matchEn[0].replace(/[()]/g, '').trim();
              const oldTitleEn = p.name_en;
              const oldDescEn = String(p.description_en || '');
              p.name_en = irisStripSafe(p.name_en, weightPatterns).replace(/\s*[-–—]\s*$/, '').replace(/\s{2,}/g, ' ').trim();
              if (p.description_en && !String(p.description_en).includes(extractedWeightEn)) {
                p.description_en = (p.description_en + ' (' + extractedWeightEn + ')').trim();
              } else if (!p.description_en) {
                p.description_en = extractedWeightEn;
              }
              changeLogs.push({ entityBadge: '📦 Product', uuid: p.product_uuid, name: prodTitle, field: 'Title (EN) ➔ Description (EN)', rule: `⚖️ Moved Weight (${extractedWeightEn})`, oldVal: `${oldTitleEn} | "${oldDescEn}"`, newVal: `${p.name_en} | "${p.description_en}"` });
              modified = true;
            }
          }
        }

        // 3. Fix Text Case (Market & English Translations)
        if (mode === 'all' || mode === 'case') {
          if (p.name_market) {
            const oldVal = String(p.name_market);
            const targetMkt = applyMarketCasing(oldVal, market, false);
            if (targetMkt !== oldVal) {
              p.name_market = targetMkt;
              changeLogs.push({ entityBadge: '📦 Product', uuid: p.product_uuid, name: prodTitle, field: 'Title (Market)', rule: `🔤 Casing Normalization (${market})`, oldVal, newVal: targetMkt });
              modified = true;
            }
          }
          if (p.name_en) {
            const oldVal = String(p.name_en);
            const targetEn = applyMarketCasing(oldVal, market, true);
            if (targetEn !== oldVal) {
              p.name_en = targetEn;
              changeLogs.push({ entityBadge: '📦 Product', uuid: p.product_uuid, name: prodTitle, field: 'Title (EN)', rule: '🔤 Title Case Normalization (EN)', oldVal, newVal: targetEn });
              modified = true;
            }
          }
        }

        // 4. Strip HTML & Double Whitespace
        if (mode === 'all' || mode === 'html') {
          ['name_market', 'name_en', 'description_market', 'description_en'].forEach(f => {
            if (p[f] !== undefined && p[f] !== null) {
              let oldVal = String(p[f]);
              let cleaned = oldVal
                .replace(/&amp;/g, '&')
                .replace(/&nbsp;/g, ' ')
                .replace(/&quot;/g, '"')
                .replace(/&#39;/g, "'")
                .replace(/<[^>]*>/g, '')
                .replace(/\s{2,}/g, ' ')
                .trim();
              if (cleaned && cleaned !== oldVal) {
                p[f] = cleaned;
                changeLogs.push({ entityBadge: '📦 Product', uuid: p.product_uuid, name: prodTitle, field: f.replace('_', ' ').toUpperCase(), rule: '🧼 Cleaned HTML / Spaces', oldVal, newVal: cleaned });
                modified = true;
              }
            }
          });
        }

        if (modified) {
          batchProducts.push({
            product_uuid: p.product_uuid,
            name_market: p.name_market,
            description_market: p.description_market,
            name_en: p.name_en,
            description_en: p.description_en
          });
        }
      });

      // =============================================================
      // B. OPTION GROUPS HYGIENE
      // =============================================================
      (appData.optionGroups || []).forEach(g => {
        let modified = false;
        const groupTitle = String(g.group_name_market || g.group_name_en || g.name_market || g.name_en || 'Option Group');

        // 1. Clean Price Bleeds
        if (mode === 'all' || mode === 'prices') {
          ['group_name_market', 'group_name_en', 'name_market', 'name_en'].forEach(f => {
            if (g[f] && typeof g[f] === 'string' && irisHasMatch(g[f], pricePatterns)) {
              const oldVal = g[f];
              const cleaned = irisStripSafe(g[f], pricePatterns).replace(/\s*[-–—]\s*$/, '').replace(/\s{2,}/g, ' ').trim();
              if (cleaned && cleaned !== oldVal) {
                g[f] = cleaned;
                if (f.includes('market')) { g.group_name_market = cleaned; g.name_market = cleaned; }
                if (f.includes('en')) { g.group_name_en = cleaned; g.name_en = cleaned; }
                changeLogs.push({ entityBadge: '📑 Group', uuid: g.group_uuid, name: groupTitle, field: `Group ${f.includes('en') ? 'EN' : 'Market'}`, rule: '🧹 Stripped Price Bleed', oldVal, newVal: cleaned });
                modified = true;
              }
            }
          });
        }

        // 3. Fix Text Case
        if (mode === 'all' || mode === 'case') {
          const mktVal = g.group_name_market || g.name_market;
          if (mktVal) {
            const oldVal = String(mktVal);
            const targetMkt = applyMarketCasing(oldVal, market, false);
            if (targetMkt !== oldVal) {
              g.group_name_market = targetMkt;
              g.name_market = targetMkt;
              changeLogs.push({ entityBadge: '📑 Group', uuid: g.group_uuid, name: groupTitle, field: 'Group (Market)', rule: `🔤 Casing Normalization (${market})`, oldVal, newVal: targetMkt });
              modified = true;
            }
          }
          const enVal = g.group_name_en || g.name_en;
          if (enVal) {
            const oldVal = String(enVal);
            const targetEn = applyMarketCasing(oldVal, market, true);
            if (targetEn !== oldVal) {
              g.group_name_en = targetEn;
              g.name_en = targetEn;
              changeLogs.push({ entityBadge: '📑 Group', uuid: g.group_uuid, name: groupTitle, field: 'Group (EN)', rule: '🔤 Title Case Normalization (EN)', oldVal, newVal: targetEn });
              modified = true;
            }
          }
        }

        // 4. Strip HTML
        if (mode === 'all' || mode === 'html') {
          ['group_name_market', 'group_name_en'].forEach(f => {
            if (g[f] !== undefined && g[f] !== null) {
              let oldVal = String(g[f]);
              let cleaned = oldVal
                .replace(/&amp;/g, '&')
                .replace(/&nbsp;/g, ' ')
                .replace(/&quot;/g, '"')
                .replace(/&#39;/g, "'")
                .replace(/<[^>]*>/g, '')
                .replace(/\s{2,}/g, ' ')
                .trim();
              if (cleaned && cleaned !== oldVal) {
                g[f] = cleaned;
                if (f === 'group_name_market') g.name_market = cleaned;
                if (f === 'group_name_en') g.name_en = cleaned;
                changeLogs.push({ entityBadge: '📑 Group', uuid: g.group_uuid, name: groupTitle, field: `Group ${f.includes('en') ? 'EN' : 'Market'}`, rule: '🧼 Cleaned HTML / Spaces', oldVal, newVal: cleaned });
                modified = true;
              }
            }
          });
        }

        if (modified) {
          batchOptionGroups.push({
            group_uuid: g.group_uuid,
            group_name_market: g.group_name_market,
            group_name_en: g.group_name_en
          });
        }
      });

      // =============================================================
      // C. OPTIONS HYGIENE
      // =============================================================
      (appData.options || []).forEach(o => {
        let modified = false;
        const optTitle = String(o.option_name_market || o.option_name_en || o.name_market || o.name_en || 'Option');

        // 1. Clean Price Bleeds
        if (mode === 'all' || mode === 'prices') {
          ['option_name_market', 'option_name_en', 'name_market', 'name_en'].forEach(f => {
            if (o[f] && typeof o[f] === 'string' && irisHasMatch(o[f], pricePatterns)) {
              const oldVal = o[f];
              const cleaned = irisStripSafe(o[f], pricePatterns).replace(/\s*[-–—]\s*$/, '').replace(/\s{2,}/g, ' ').trim();
              if (cleaned && cleaned !== oldVal) {
                o[f] = cleaned;
                if (f.includes('market')) { o.option_name_market = cleaned; o.name_market = cleaned; }
                if (f.includes('en')) { o.option_name_en = cleaned; o.name_en = cleaned; }
                changeLogs.push({ entityBadge: '🔘 Option', uuid: o.option_uuid, name: optTitle, field: `Option ${f.includes('en') ? 'EN' : 'Market'}`, rule: '🧹 Stripped Price Bleed', oldVal, newVal: cleaned });
                modified = true;
              }
            }
          });
        }

        // 3. Fix Text Case
        if (mode === 'all' || mode === 'case') {
          const mktVal = o.option_name_market || o.name_market;
          if (mktVal) {
            const oldVal = String(mktVal);
            const targetMkt = applyMarketCasing(oldVal, market, false);
            if (targetMkt !== oldVal) {
              o.option_name_market = targetMkt;
              o.name_market = targetMkt;
              changeLogs.push({ entityBadge: '🔘 Option', uuid: o.option_uuid, name: optTitle, field: 'Option (Market)', rule: `🔤 Casing Normalization (${market})`, oldVal, newVal: targetMkt });
              modified = true;
            }
          }
          const enVal = o.option_name_en || o.name_en;
          if (enVal) {
            const oldVal = String(enVal);
            const targetEn = applyMarketCasing(oldVal, market, true);
            if (targetEn !== oldVal) {
              o.option_name_en = targetEn;
              o.name_en = targetEn;
              changeLogs.push({ entityBadge: '🔘 Option', uuid: o.option_uuid, name: optTitle, field: 'Option (EN)', rule: '🔤 Title Case Normalization (EN)', oldVal, newVal: targetEn });
              modified = true;
            }
          }
        }

        // 4. Strip HTML
        if (mode === 'all' || mode === 'html') {
          ['option_name_market', 'option_name_en'].forEach(f => {
            if (o[f] !== undefined && o[f] !== null) {
              let oldVal = String(o[f]);
              let cleaned = oldVal
                .replace(/&amp;/g, '&')
                .replace(/&nbsp;/g, ' ')
                .replace(/&quot;/g, '"')
                .replace(/&#39;/g, "'")
                .replace(/<[^>]*>/g, '')
                .replace(/\s{2,}/g, ' ')
                .trim();
              if (cleaned && cleaned !== oldVal) {
                o[f] = cleaned;
                if (f === 'option_name_market') o.name_market = cleaned;
                if (f === 'option_name_en') o.name_en = cleaned;
                changeLogs.push({ entityBadge: '🔘 Option', uuid: o.option_uuid, name: optTitle, field: `Option ${f.includes('en') ? 'EN' : 'Market'}`, rule: '🧼 Cleaned HTML / Spaces', oldVal, newVal: cleaned });
                modified = true;
              }
            }
          });
        }

        if (modified) {
          batchOptions.push({
            option_uuid: o.option_uuid,
            option_name_market: o.option_name_market,
            option_name_en: o.option_name_en
          });
        }
      });

      renderCurrentTable();

      const totalModifiedEntities = batchProducts.length + batchOptionGroups.length + batchOptions.length;

      if (totalModifiedEntities > 0) {
        setCloudSyncStatus('saving');
        google.script.run
          .withSuccessHandler(res => {
            setCloudSyncStatus('saved');
            console.log("Workspace Batch Hygiene Success:", res);
          })
          .withFailureHandler(err => {
            setCloudSyncStatus('error');
            console.error("Batch Hygiene Save Error:", err);
            showToast("Hygiene saved locally but cloud sync failed: " + err.message, "error");
          })
          .batchUpdateWorkspaceData({
            products: batchProducts,
            optionGroups: batchOptionGroups,
            options: batchOptions
          });

        openHygieneLogModal(changeLogs, totalModifiedEntities);
      } else {
        showToast("All Products, Groups & Options are already clean! No changes needed.");
      }
    }

    function openHygieneLogModal(logs, modifiedCount) {
      const modal = document.getElementById('hygiene-log-modal');
      const container = document.getElementById('hygiene-log-container');
      const countBadge = document.getElementById('hygiene-log-count-badge');
      if (!modal || !container) return;

      if (countBadge) {
        countBadge.textContent = `${modifiedCount} item(s) modified · ${logs.length} total field corrections across Products, Groups & Options`;
      }

      container.innerHTML = logs.map(log => `
        <div class="p-3 bg-white rounded-lg border border-gray-200 shadow-2xs space-y-1.5">
          <div class="flex justify-between items-center text-xs">
            <span class="font-bold text-gray-900 flex items-center gap-1.5">
              <span class="text-xs">${log.entityBadge || '📦 Item'}</span>
              <span>${log.name}</span>
            </span>
            <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-indigo-50 text-indigo-700 border border-indigo-200">${log.rule}</span>
          </div>
          <div class="text-[11px] text-gray-500 font-medium">Field: <span class="text-gray-700 font-semibold">${log.field}</span></div>
          <div class="grid grid-cols-2 gap-2 text-xs bg-slate-50 p-2 rounded border border-slate-200 font-mono">
            <div class="text-red-600 break-words"><span class="block text-[9px] font-sans font-bold text-red-400 uppercase">Before</span>${log.oldVal || '<i class="text-gray-400 font-sans">empty</i>'}</div>
            <div class="text-emerald-700 font-bold break-words"><span class="block text-[9px] font-sans font-bold text-emerald-500 uppercase">After</span>${log.newVal || '<i class="text-gray-400 font-sans">empty</i>'}</div>
          </div>
        </div>
      `).join('');

      modal.classList.remove('hidden');
    }

    function closeHygieneLogModal() {
      const modal = document.getElementById('hygiene-log-modal');
      if (modal) modal.classList.add('hidden');
    }

    // --- 🧩 OPTION GROUP QUICK-VIEW POPOVER LOGIC ---
    function openOptionGroupPopover(groupLabel, pillElement, event) {
      const popover = document.getElementById('option-group-popover');
      if (!popover) return;

      const groupCleanName = groupLabel.split('➔')[0].trim();
      const groups = appData.optionGroups || [];
      const options = appData.options || [];

      // Find matching group
      const matchedGroup = groups.find(g => {
        const mktName = (g.group_name_market || '').toLowerCase().trim();
        const enName = (g.group_name_en || '').toLowerCase().trim();
        const target = groupCleanName.toLowerCase().trim();
        return mktName === target || enName === target;
      });

      let optionsList = [];
      if (matchedGroup) {
        const gUuid = matchedGroup.group_uuid;
        const gNameMkt = (matchedGroup.group_name_market || '').toLowerCase().trim();
        const gNameEn = (matchedGroup.group_name_en || '').toLowerCase().trim();

        optionsList = options.filter(o => {
          if (o._linkedGroupIds && String(o._linkedGroupIds).includes(gUuid)) return true;
          if (o.group_uuid && o.group_uuid === gUuid) return true;
          if (o.linked_groups && Array.isArray(o.linked_groups)) {
            return o.linked_groups.some(lg => {
              const lower = String(lg).toLowerCase().trim();
              return lower === gNameMkt || lower === gNameEn;
            });
          }
          if (matchedGroup.linked_options && Array.isArray(matchedGroup.linked_options)) {
            return matchedGroup.linked_options.some(lo => {
              const lower = String(lo).toLowerCase().trim();
              return lower === (o.option_name_market || '').toLowerCase().trim() || lower === (o.option_name_en || '').toLowerCase().trim();
            });
          }
          return false;
        });
      }

      const titleEl = document.getElementById('og-popover-title');
      const metaEl = document.getElementById('og-popover-meta');
      const listEl = document.getElementById('og-popover-options');

      titleEl.textContent = matchedGroup ? (matchedGroup.group_name_market || matchedGroup.group_name_en) : groupCleanName;
      metaEl.textContent = matchedGroup ? `Min: ${matchedGroup.min || 0} · Max: ${matchedGroup.max_total || 'Unlimited'} · Type: ${matchedGroup.type || 'Normal'}` : 'Option Group';

      if (optionsList.length > 0) {
        listEl.innerHTML = optionsList.map(o => {
          const rawPrice = o.price_mod;
          const numPrice = parseFloat(rawPrice);
          let priceBadge = `<span class="text-emerald-700 font-medium text-[11px] bg-emerald-50 px-2 py-0.5 rounded border border-emerald-200">Included</span>`;
          
          if (!isNaN(numPrice) && numPrice > 0) {
            priceBadge = `<span class="text-indigo-700 font-mono font-bold text-[11px] bg-indigo-50 px-2 py-0.5 rounded border border-indigo-200">+${numPrice.toFixed(2)}</span>`;
          } else if (rawPrice && rawPrice !== '0' && rawPrice !== 0 && rawPrice !== '0.00') {
            priceBadge = `<span class="text-indigo-700 font-mono font-bold text-[11px] bg-indigo-50 px-2 py-0.5 rounded border border-indigo-200">+${rawPrice}</span>`;
          }

          return `
            <li class="flex justify-between items-center py-1.5 border-b border-gray-100 last:border-none text-xs">
              <span class="text-gray-800 font-medium">${o.option_name_market || o.option_name_en || 'Option'}</span>
              ${priceBadge}
            </li>
          `;
        }).join('');
      } else {
        listEl.innerHTML = `<li class="text-xs text-gray-400 italic py-2 text-center">No options linked to this group</li>`;
      }

      // Anchor popover position
      const rect = pillElement.getBoundingClientRect();
      popover.style.top = `${Math.min(window.innerHeight - 300, rect.bottom + 8)}px`;
      popover.style.left = `${Math.min(window.innerWidth - 320, Math.max(10, rect.left))}px`;
      popover.classList.remove('hidden');
    }

    function closeOptionGroupPopover() {
      const popover = document.getElementById('option-group-popover');
      if (popover) popover.classList.add('hidden');
    }

    // --- 📁 BULK CATEGORY & TAG MODAL LOGIC ---
    function openBulkCategoryModal() {
      if (selectedUUIDs.size === 0) return;
      document.getElementById('bulk-cat-count-badge').textContent = `${selectedUUIDs.size} items selected`;
      document.getElementById('bulk-category-modal').classList.remove('hidden');
    }

    function closeBulkCategoryModal() {
      document.getElementById('bulk-category-modal').classList.add('hidden');
    }

    function applyBulkCategory() {
      const newCategory = document.getElementById('bulk_category_input').value.trim();
      if (!newCategory) {
        alert("Please enter a category name.");
        return;
      }

      const uuids = Array.from(selectedUUIDs);
      uuids.forEach(uuid => {
        const prod = (appData.products || []).find(p => p.product_uuid === uuid);
        if (prod) {
          prod.category = newCategory;
          google.script.run.updateCellData('Product_List', uuid, 'category', newCategory);
        }
      });

      closeBulkCategoryModal();
      renderCurrentTable();
      updateCategoryPillsBar();
      showToast(`📁 Updated category for ${uuids.length} products!`);
    }

    function openBulkTagModal() {
      if (selectedUUIDs.size === 0) return;
      document.getElementById('bulk-tag-count-badge').textContent = `${selectedUUIDs.size} items selected`;
      document.getElementById('bulk-tag-modal').classList.remove('hidden');
    }

    function closeBulkTagModal() {
      document.getElementById('bulk-tag-modal').classList.add('hidden');
    }

    function applyBulkTag() {
      const newTag = document.getElementById('bulk_tag_input').value.trim();
      if (!newTag) {
        alert("Please enter a tag name.");
        return;
      }

      const uuids = Array.from(selectedUUIDs);
      uuids.forEach(uuid => {
        const prod = (appData.products || []).find(p => p.product_uuid === uuid);
        if (prod) {
          let currentTags = prod.tags ? prod.tags.split(',').map(t => t.trim()) : [];
          if (!currentTags.includes(newTag)) {
            currentTags.push(newTag);
            prod.tags = currentTags.join(', ');
            google.script.run.updateCellData('Product_List', uuid, 'tags', prod.tags);
          }
        }
      });

      closeBulkTagModal();
      renderCurrentTable();
      syncAndRenderTagsTable();
      showToast(`🏷️ Appended tag "${newTag}" to ${uuids.length} products!`);
    }

    function setCloudSyncStatus(status) {
      const dot = document.getElementById('sync-dot');
      const text = document.getElementById('sync-text');
      if (!dot || !text) return;

      if (status === 'saving') {
        dot.className = "w-1.5 h-1.5 rounded-full bg-amber-500 animate-ping";
        text.textContent = "Saving...";
      } else if (status === 'saved') {
        dot.className = "w-1.5 h-1.5 rounded-full bg-emerald-500";
        text.textContent = "Cloud Synced";
      } else if (status === 'error') {
        dot.className = "w-1.5 h-1.5 rounded-full bg-red-500";
        text.textContent = "Sync Error";
      }
    }

    // Kept for compatibility: the case panel now shows one step at a time
    function openSidebarToSection(sectionId) {
      irisOpenCase(sectionId);
    }

    function toggleSidebarAccordion(accordionId) {
      irisShowCaseStep(accordionId);
    }

    async function pasteFromClipboardToInput() {
      try {
        const text = await navigator.clipboard.readText();
        if (!text || !text.trim()) {
          showToast("Clipboard is empty!", "warning");
          return;
        }
        const inputEl = document.getElementById('csvInput');
        inputEl.value = text;
        inputEl.dispatchEvent(new Event('input'));
        showToast("📋 Pasted from clipboard!");
      } catch (err) {
        showToast("Could not read clipboard: " + err.message, "error");
      }
    }

    function updateWorkflowAndStatsChips() {
      const prodCount = (appData.products || []).length;
      const grpCount = (appData.optionGroups || []).length;
      const optCount = (appData.options || []).length;

      const pStat = document.getElementById('stat-products-count');
      const gStat = document.getElementById('stat-groups-count');
      const oStat = document.getElementById('stat-options-count');

      if (pStat) pStat.textContent = prodCount;
      if (gStat) gStat.textContent = grpCount;
      if (oStat) oStat.textContent = optCount;
    }

    function updateCategoryPillsBar() {
      const bar = document.getElementById('category-pills-bar');
      if (!bar) return;

      const products = appData.products || [];
      const catCounts = {};
      products.forEach(p => {
        const cat = (p.category || 'Uncategorized').trim();
        if (cat) catCounts[cat] = (catCounts[cat] || 0) + 1;
      });

      let html = `<button onclick="applyTableCategoryFilter('ALL')" class="category-pill ${_activeCategoryFilter === 'ALL' ? 'active bg-green-600 text-white font-bold' : 'bg-gray-100 text-gray-700 hover:bg-gray-200'} px-3 py-1 rounded-full text-xs whitespace-nowrap transition-colors">All (${products.length})</button>`;

      Object.keys(catCounts).sort().forEach(cat => {
        const isActive = _activeCategoryFilter === cat;
        const cls = isActive ? 'active bg-green-600 text-white font-bold' : 'bg-gray-100 text-gray-700 hover:bg-gray-200';
        html += `<button onclick="applyTableCategoryFilter('${cat.replace(/'/g, "\\'")}')" class="category-pill ${cls} px-3 py-1 rounded-full text-xs whitespace-nowrap transition-colors">${cat} (${catCounts[cat]})</button>`;
      });

      bar.innerHTML = html;
    }

    function applyTableSearchFilter(query) {
      _activeSearchQuery = (query || "").toLowerCase().trim();
      renderCurrentTable();
    }

    function clearTableSearchFilter() {
      _activeSearchQuery = "";
      const searchInput = document.getElementById('tableSearchInput');
      if (searchInput) searchInput.value = "";
      renderCurrentTable();
    }

    function applyTableCategoryFilter(catName) {
      _activeCategoryFilter = catName;
      updateCategoryPillsBar();
      renderCurrentTable();
    }

    function applyQuickFieldFilter(filterType) {
      if (_activeQuickFilter === filterType) {
        _activeQuickFilter = null;
      } else {
        _activeQuickFilter = filterType;
      }

      document.querySelectorAll('.quick-filter-btn').forEach(btn => {
        btn.classList.remove('bg-green-600', 'text-white', 'font-bold');
        btn.classList.add('bg-gray-100', 'text-gray-600');
      });

      if (_activeQuickFilter) {
        const activeBtn = Array.from(document.querySelectorAll('.quick-filter-btn')).find(b => b.getAttribute('onclick') && b.getAttribute('onclick').includes(_activeQuickFilter));
        if (activeBtn) {
          activeBtn.classList.remove('bg-gray-100', 'text-gray-600');
          activeBtn.classList.add('bg-green-600', 'text-white', 'font-bold');
        }
      }

      renderCurrentTable();
    }

    function clearActiveFilter(type) {
      if (type === 'search') clearTableSearchFilter();
      else if (type === 'category') applyTableCategoryFilter('ALL');
      else if (type === 'quick') applyQuickFieldFilter(_activeQuickFilter);
    }

    function renderCurrentTable() {
      if (!appData || Object.keys(appData).length === 0) return;

      const containerId = 'table-container';
      
      let rawList = [];
      if (currentTab === 'products') rawList = appData.products || [];
      else if (currentTab === 'option-groups') rawList = appData.optionGroups || [];
      else if (currentTab === 'options') rawList = appData.options || [];
      else if (currentTab === 'tags') rawList = appData.tags || [];

      const totalOriginal = rawList.length;

      // 1. Apply AI Copilot Row Filter if set
      if (currentTab === 'products' && typeof window._activeProductRowFilter === 'function' && window._activeProductRowFilter) {
        rawList = rawList.filter(window._activeProductRowFilter);
      }

      // 2. Apply Category Pill Filter
      if (currentTab === 'products' && _activeCategoryFilter && _activeCategoryFilter !== 'ALL') {
        rawList = rawList.filter(p => (p.category || 'Uncategorized').trim() === _activeCategoryFilter);
      }

      // 3. Apply Quick Missing Attribute Filter
      if (currentTab === 'products' && _activeQuickFilter) {
        if (_activeQuickFilter === 'missing_image') {
          rawList = rawList.filter(p => !p.image || p.image === '' || p.image === '–');
        } else if (_activeQuickFilter === 'missing_price') {
          rawList = rawList.filter(p => !p.price || p.price === '0' || p.price === '' || parseFloat(p.price) === 0);
        } else if (_activeQuickFilter === 'missing_desc') {
          rawList = rawList.filter(p => !p.description_market || p.description_market.trim() === '');
        } else if (_activeQuickFilter === 'missing_groups') {
          rawList = rawList.filter(p => !p.option_groups || (Array.isArray(p.option_groups) && p.option_groups.length === 0) || p.option_groups === '');
        }
      }

      // 4. Apply Text Search Query
      if (_activeSearchQuery) {
        rawList = rawList.filter(row => {
          return Object.values(row).some(val => {
            if (val === null || val === undefined) return false;
            if (Array.isArray(val)) return val.some(v => String(v).toLowerCase().includes(_activeSearchQuery));
            return String(val).toLowerCase().includes(_activeSearchQuery);
          });
        });
      }

      // Update Filter Counter & Active Chips in UI
      const counterEl = document.getElementById('filter-row-counter');
      if (counterEl) {
        counterEl.textContent = `Showing ${rawList.length} of ${totalOriginal} items`;
      }

      const chipsContainer = document.getElementById('active-filter-chips');
      if (chipsContainer) {
        let chipsHtml = '';
        if (_activeCategoryFilter && _activeCategoryFilter !== 'ALL') {
          chipsHtml += `<span class="inline-flex items-center gap-1 bg-green-100 text-green-800 text-[11px] font-bold px-2 py-0.5 rounded-full">📁 ${_activeCategoryFilter} <button onclick="clearActiveFilter('category')" class="hover:text-red-600 font-bold">&times;</button></span>`;
        }
        if (_activeQuickFilter) {
          chipsHtml += `<span class="inline-flex items-center gap-1 bg-amber-100 text-amber-800 text-[11px] font-bold px-2 py-0.5 rounded-full">⚡ ${_activeQuickFilter.replace('_', ' ')} <button onclick="clearActiveFilter('quick')" class="hover:text-red-600 font-bold">&times;</button></span>`;
        }
        if (_activeSearchQuery) {
          chipsHtml += `<span class="inline-flex items-center gap-1 bg-blue-100 text-blue-800 text-[11px] font-bold px-2 py-0.5 rounded-full">🔍 "${_activeSearchQuery}" <button onclick="clearActiveFilter('search')" class="hover:text-red-600 font-bold">&times;</button></span>`;
        }
        chipsContainer.innerHTML = chipsHtml;
      }

      // GET DYNAMIC HEADERS & RENDER TABLE
      const headers = getHeaders();
      renderTable(containerId, rawList, headers);

      // Initialize Sortable
      const tbody = document.querySelector(`#${containerId} table tbody`);
      if (tbody) {
        new Sortable(tbody, {
            handle: '.drag-handle',
            animation: 150,
            onEnd: function (evt) {
                const draggedRow = evt.item;
                const draggedUuid = draggedRow.dataset.uuid;
                if (selectedUUIDs.has(draggedUuid)) {
                    const allRows = Array.from(tbody.querySelectorAll('tr'));
                    const selectedRows = allRows.filter(r => selectedUUIDs.has(r.dataset.uuid) && r !== draggedRow);
                    if (selectedRows.length > 0) {
                        selectedRows.forEach(row => { draggedRow.after(row); });
                    }
                }
                document.getElementById('saveOrderBtn').classList.remove('hidden');
            }
        });
      }
    }

    function toggleSelection(uuid, checkbox) {
        const row = checkbox.closest('tr');
        if (checkbox.checked) {
            selectedUUIDs.add(uuid);
            row.classList.add('bg-blue-50');
        } else {
            selectedUUIDs.delete(uuid);
            row.classList.remove('bg-blue-50');
        }
        updateBulkActions();
    }

    function toggleSelectAll(headerCheckbox) {
        const tbody = document.querySelector('#table-container tbody');
        if (!tbody) return;

        const checkboxes = tbody.querySelectorAll('.row-checkbox');
        const rows = tbody.querySelectorAll('tr');

        checkboxes.forEach((cb, idx) => {
            cb.checked = headerCheckbox.checked;
            const uuid = rows[idx].dataset.uuid;
            if(headerCheckbox.checked) {
                selectedUUIDs.add(uuid);
                rows[idx].classList.add('bg-blue-50');
            } else {
                selectedUUIDs.delete(uuid);
                rows[idx].classList.remove('bg-blue-50');
            }
        });
        updateBulkActions();
    }

    function updateBulkActions() {
        const container = document.getElementById('bulkActions');
        const countSpan = document.getElementById('selectedCount');

        if (selectedUUIDs.size > 0) {
            container.classList.remove('hidden');
            countSpan.textContent = `${selectedUUIDs.size} selected`;
        } else {
            container.classList.add('hidden');
        }
    }

    function deleteSelected() {
        if (selectedUUIDs.size === 0) return;
        if (!confirm(`Are you sure you want to delete ${selectedUUIDs.size} items?`)) return;

        let sheetName;
        if (currentTab === 'products') sheetName = 'Product_List';
        else if (currentTab === 'option-groups') sheetName = '2_OptionGroups';
        else if (currentTab === 'options') sheetName = '3_Options';
        else if (currentTab === 'tags') sheetName = '4_Tags';

        const uuidsToDelete = Array.from(selectedUUIDs);

        google.script.run
            .withSuccessHandler(res => {
                alert(res);
                selectedUUIDs.clear();
                updateBulkActions();
                loadData();
            })
            .withFailureHandler(err => {
                alert("Bulk delete failed: " + err.message);
            })
            .deleteRows(sheetName, uuidsToDelete);
    }

    function saveOrder() {
        const tbody = document.querySelector('#table-container table tbody');
        if (!tbody) return;

        const btn = document.getElementById('saveOrderBtn');
        btn.innerHTML = 'Saving...';
        btn.disabled = true;

        const newOrder = Array.from(tbody.querySelectorAll('tr')).map(tr => tr.dataset.uuid);

        let sheetName;
        if (currentTab === 'products') sheetName = 'Product_List';
        else if (currentTab === 'option-groups') sheetName = '2_OptionGroups';
        else if (currentTab === 'options') sheetName = '3_Options';
        else if (currentTab === 'tags') sheetName = '4_Tags';

        if (sheetName && newOrder.length > 0) {
            google.script.run
                .withSuccessHandler(() => {
                    console.log('Reorder saved');
                    btn.innerHTML = `<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" class="mr-2"><path d="M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2z"></path><polyline points="17 21 17 13 7 13 7 21"></polyline><polyline points="7 3 7 8 15 8"></polyline></svg> Save Order`;
                    btn.disabled = false;
                    btn.classList.add('hidden');
                    alert('✅ New order saved!');
                    loadData();
                })
                .withFailureHandler(err => {
                    alert('Reorder failed: ' + err.message);
                    btn.innerHTML = 'Save Order';
                    btn.disabled = false;
                })
                .reorderRows(sheetName, newOrder);
        }
    }

    // Persist & retrieve raw SOURCE 2 dataset per Case ID for cross-checking against edited SOURCE 1
    function irisSaveSource2Dataset(caseId, rawInput) {
      if (!rawInput) return;
      try {
        let items = [];
        const trimmed = String(rawInput).trim();
        if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
          const parsed = JSON.parse(trimmed);
          items = parsed.items || parsed.products || parsed.dishes || parsed.menu || (Array.isArray(parsed) ? parsed : []);
        }
        if (Array.isArray(items) && items.length > 0) {
          window._irisSource2Items = items;
          if (caseId) localStorage.setItem('iris_src2_' + caseId, JSON.stringify(items));
        }
      } catch (e) {}
    }

    function irisLoadSource2Dataset(caseId) {
      if (Array.isArray(window._irisSource2Items) && window._irisSource2Items.length > 0) return window._irisSource2Items;
      if (!caseId) return [];
      try {
        const stored = JSON.parse(localStorage.getItem('iris_src2_' + caseId) || '[]');
        if (Array.isArray(stored)) {
          window._irisSource2Items = stored;
          return stored;
        }
      } catch (e) {}
      return [];
    }

    // Main function to load and render all data (single-flight coalesced to prevent GAS 30-invocation storms)
    let _irisLoadDataInFlight = false;
    let _irisLoadDataQueuedOpts = null;

    function loadData(opts) {
      opts = opts || {};
      if (_irisLoadDataInFlight) {
        _irisLoadDataQueuedOpts = {
          autoAudit: !!((_irisLoadDataQueuedOpts && _irisLoadDataQueuedOpts.autoAudit) || opts.autoAudit)
        };
        return;
      }
      _irisLoadDataInFlight = true;
      const finishLoad = () => {
        _irisLoadDataInFlight = false;
        if (_irisLoadDataQueuedOpts) {
          const nextOpts = _irisLoadDataQueuedOpts;
          _irisLoadDataQueuedOpts = null;
          setTimeout(() => loadData(nextOpts), 120);
        }
      };

      google.script.run
        .withSuccessHandler(data => {
          finishLoad();
          appData = data;
          activeFrontendDynamicColumnSchemaMap = null;
          
          if (data && data.products && !originalDatasetBackupPayloadSnapshot) {
              originalDatasetBackupPayloadSnapshot = JSON.parse(JSON.stringify(data.products));
          }

          if (data && data.config) {
            const caseIdEl = document.getElementById('caseIdInput');
            if (caseIdEl && !caseIdEl.value.trim() && data.config.caseId) {
              caseIdEl.value = data.config.caseId;
            }
            const providerIdEl = document.getElementById('providerIdInput');
            if (providerIdEl && !providerIdEl.value.trim() && data.config.providerId) {
              providerIdEl.value = data.config.providerId;
            }
            const marketSelect = document.getElementById('importMarket');
            if (marketSelect && data.config.market) {
              marketSelect.value = data.config.market.toUpperCase().trim();
            }
            irisLoadSource2Dataset(data.config.caseId || (caseIdEl && caseIdEl.value.trim()));
            irisUpdateCasePill();
          }

          updateWorkflowAndStatsChips();
          updateCategoryPillsBar();
          renderCurrentTable();
          syncAndRenderTagsTable();

          // Automatically run background audit with Swarm Mesh HUD ONLY on fresh data import (not on page refresh)
          if (opts.autoAudit && data && data.products && data.products.length > 0) {
            setTimeout(() => runQualityCheck({ silent: true, autoAudit: true }), 250);
          }
        })
        .withFailureHandler(error => {
          finishLoad();
          console.error('Failed to load data:', error);
          document.getElementById('table-container').innerHTML = `<div class="loader p-8" style="color:red;">Error: ${error.message}</div>`;
        })
        .getAirtableData();
    }

 function handleCellEdit(e, containerId, rowData, headerKey) {
    const newValue = e.target.tagName === 'INPUT' ? e.target.value.trim() : e.target.textContent.trim();
    
    const uuidHeader = Object.keys(rowData).find(k => k.includes('uuid'));
    const uuid = rowData[uuidHeader];

    let sheetName;
    if (currentTab === 'products') sheetName = 'Product_List';
    else if (currentTab === 'option-groups') sheetName = '2_OptionGroups';
    else if (currentTab === 'options') sheetName = '3_Options';
    else if (currentTab === 'tags') sheetName = '4_Tags';
    else return;

    // --- NEW VISUAL FEEDBACK LOGIC ---
    // Safely target the parent <td> even if the event came from a mock object (pill bubbles)
    let visualEl = null;
    const rowEl = document.querySelector(`tr[data-uuid="${uuid}"]`);
    
    if (rowEl) {
      const fieldEl = rowEl.querySelector(`[data-key="${headerKey}"]`);
      if (fieldEl) {
          visualEl = fieldEl.closest('td');
      }
    }
    
    // Fallback if data-key isn't found but we have a real DOM node
    if (!visualEl && e.target && typeof e.target.closest === 'function') {
      visualEl = e.target.closest('td');
    }

    // Apply Yellow "Saving" state
    if (visualEl) visualEl.style.backgroundColor = '#fef3c7';
    setCloudSyncStatus('saving');

    google.script.run
      .withSuccessHandler(response => {
        // Apply Green "Success" state
        if (visualEl) {
            visualEl.style.backgroundColor = '#dcfce7'; 
            setTimeout(() => { visualEl.style.backgroundColor = ''; }, 2000);
        }
        setCloudSyncStatus('saved');
        
        // Re-sync local product memory and baseline snapshot
        if (sheetName === 'Product_List' && appData.products) {
          let p = appData.products.find(item => item.product_uuid === uuid);
          if (p) p[headerKey] = newValue;
        } else if (sheetName === '2_OptionGroups' && appData.optionGroups) {
          let g = appData.optionGroups.find(item => item.group_uuid === uuid);
          if (g) g[headerKey] = newValue;
        } else if (sheetName === '3_Options' && appData.options) {
          let o = appData.options.find(item => item.option_uuid === uuid);
          if (o) o[headerKey] = newValue;
        }

        if (currentTab === 'products' && typeof originalDatasetBackupPayloadSnapshot !== 'undefined' && originalDatasetBackupPayloadSnapshot) {
          let targetRowItemIndex = originalDatasetBackupPayloadSnapshot.findIndex(p => p.product_uuid === uuid);
          if (targetRowItemIndex > -1) {
            originalDatasetBackupPayloadSnapshot[targetRowItemIndex][headerKey] = newValue;
          }
        }

        // Re-sync local product memory and Tags UI table instantly
        if (headerKey === 'tags') {
          syncAndRenderTagsTable();
        }

        // Reload data for ALL relational columns so backend relationships sync
        if (['tags', 'option_groups', 'linked_groups', 'linked_options'].includes(headerKey)) {
          loadData();
        }
      })
      .withFailureHandler(error => {
        console.error('Update failed:', error);
        // Apply Red "Error" state
        if (visualEl) visualEl.style.backgroundColor = '#fee2e2'; 
        alert('Update failed: ' + error.message);
      })
      .updateCellData(sheetName, uuid, headerKey, newValue);
  }


// ==========================================
    // 🤖 AI EXCEL/CSV WORKFLOW LOGIC
    // ==========================================

    let userEmailAddress = "unknown_user@cognizant.com"; // Will be overwritten by the active user

  // ==========================================
    // 🤖 UNIVERSAL AI EXCEL/CSV/IMAGE/PDF WORKFLOW
    // ==========================================

   async function handleUniversalFileUpload(event) {
      const file = event.target.files[0];
      if (!file) return;

      const statusText = document.getElementById('uploadStatusText');
      const originalText = statusText.innerText;
      const fName = file.name.toLowerCase();

      // --- SCENARIO A: Image (Pre-process, Download, and Copy Text!) ---
      if (fName.match(/\.(jpg|jpeg|png)$/)) {
        statusText.innerText = "⏳ Enhancing Image Natively...";
        
        try {
          const enhancedBlob = await applyGrayscaleAndContrast(file);
          // Launch Image Workflow with the new Blob
          launchAiWorkflow_Image(enhancedBlob);
        } catch (err) {
          alert("Image Pre-Processing Failed: " + err.message);
        } finally {
          statusText.innerText = originalText;
          event.target.value = ""; 
        }
      } 
      // --- SCENARIO B: CSV (Read text natively) ---
      else if (fName.endsWith('.csv')) {
        const reader = new FileReader();
        reader.onload = function(e) {
          launchAiWorkflow_Csv(e.target.result);
          event.target.value = ""; 
        };
        reader.readAsText(file);
      } 
      // --- SCENARIO C: Excel (Send to Backend) ---
      else if (fName.match(/\.xlsx?$/)) {
        statusText.innerText = "⏳ Converting Excel in Backend...";
        const reader = new FileReader();
        reader.onload = function(e) {
          const base64Data = e.target.result.split(',')[1]; 
          google.script.run
            .withSuccessHandler(csvStr => {
              statusText.innerText = originalText;
              launchAiWorkflow_Csv(csvStr);
              event.target.value = ""; 
            })
            .withFailureHandler(err => {
              statusText.innerText = originalText;
              alert("Excel Conversion Failed: " + err.message);
              event.target.value = ""; 
            })
            .convertExcelToCsvServer(base64Data, file.name);
        };
        reader.readAsDataURL(file);
      } 
      // --- SCENARIO D: JSON File (Direct Import) ---
      else if (fName.endsWith('.json')) {
        statusText.innerText = "⏳ Reading JSON File...";
        const reader = new FileReader();
        reader.onload = function(e) {
          const content = e.target.result;
          document.getElementById('csvInput').value = content;
          statusText.innerText = originalText;
          event.target.value = "";
          showToast("📄 JSON loaded into input!");
          runImport();
        };
        reader.readAsText(file);
      }
      else {
        alert("Unsupported file type. Use JSON, CSV, Excel, JPG, or PNG. Use the button for PDFs.");
        event.target.value = "";
      }
    }
   function showAiWaitingModal(step2Text) {
      const uiStd = document.getElementById('import-ui-standard');
      if (uiStd) uiStd.style.display = 'none';

      const aiModal = document.getElementById('ai-guide-modal');
      if (aiModal) aiModal.classList.remove('hidden');

      const aiStep2 = document.getElementById('ai-step-2');
      if (aiStep2) aiStep2.innerHTML = step2Text;

      // Safe notification and prompt guidance
      const cleanText = step2Text.replace(/<[^>]*>/g, '');
      showToast("📋 Prompt copied to clipboard!");
      alert("📋 Prompt copied to clipboard!\n\n" + cleanText);

      window.open('https://gemini.google.com/app', '_blank');
    }



    // ---------------------------------------------------------
    // 📋 SAFE ASYNC CLIPBOARD HELPER
    // ---------------------------------------------------------
    function safeCopyPromptToClipboard(promptText, successModalMessage) {
      const showModal = () => showAiWaitingModal(successModalMessage);

      const fallbackCopy = (text) => {
        try {
          const textArea = document.createElement("textarea");
          textArea.value = text;
          textArea.style.position = "fixed";
          textArea.style.left = "-9999px";
          textArea.style.top = "0";
          document.body.appendChild(textArea);
          textArea.focus();
          textArea.select();
          document.execCommand("copy");
          document.body.removeChild(textArea);
        } catch (e) {
          console.warn("Clipboard fallback copy failed:", e);
        }
      };

      if (navigator.clipboard && window.isSecureContext) {
        navigator.clipboard.writeText(promptText)
          .then(showModal)
          .catch(() => {
            fallbackCopy(promptText);
            showModal();
          });
      } else {
        fallbackCopy(promptText);
        showModal();
      }
    }

    // ---------------------------------------------------------
    // 📊 WORKFLOW: CSV / EXCEL (Copies Prompt + Raw CSV Data)
    // ---------------------------------------------------------
    function launchAiWorkflow_Csv(rawCsvText) {
      const promptTemplate = `Role: You are an expert JavaScript Developer, Data Engineer, and Food Menu Analyst.
Task: I have provided the raw text of a CSV/Excel file containing a restaurant menu at the very end of this prompt. Because the resulting JSON is too large for you to output directly, your task is to read the provided CSV text and generate a self-executing JavaScript snippet (IIFE) that I can paste into my browser console.
CRITICAL INSTRUCTIONS REGARDING THE CSV DATA:
Read the Full Text: You MUST read and process the entire block of CSV text provided at the bottom of this prompt.
No Truncation: Store the extracted text content exactly as it is inside a const rawCsv = \`[EXTRACTED_CSV]\`; variable. DO NOT truncate, summarize, or shorten the CSV data. DO NOT use ellipses (...). You must include every single item.
Handling Token Limits (Splitting Strategy): If the full CSV data makes the script too large for a single response output, you must split it.
First, output Part 1: A fully complete, perfectly valid, self-executing JavaScript snippet containing as much of the CSV data as possible in the rawCsv variable.
At the very end of your response, ask me: "Output reached size limits. Would you like Part 2 with the remaining items?"
If I ask for Part 2, you will output an exact replica of the script, but the rawCsv variable will contain only the remaining items that were left out of Part 1.
Both Part 1 and Part 2 scripts must be independently valid and executable so my AppScript can append the resulting JSONs later.
This script must:
Store the exact CSV string in the rawCsv variable (as instructed above).
Store the user email provided below in a variable.
Contain a custom JS function to parse the CSV rows.
Contain a custom parseOptions(optStr) function. You must analyze the options format in the provided CSV text and write custom logic/regex to extract the Group Name, Option Name, and Option Price.
Format everything into a strict JSON schema.
Trigger an automatic download of menu_export.json.
Strict JSON Schema Rules:
For every product, the resulting JSON objects must match this EXACT key order and format:
JSON
{
  "items": [
    {
      "name": "Product Name",
      "price": "Base price (numbers only, dot for decimals. Default '0')",
      "image": "",
      "desc": "Description",
      "cat": "Category/Section",
      "options": [
        {
          "group": "Group Name",
          "name": "Option Name",
          "price": "Option price (numbers only, default '0')",
          "group_content_signature": "Must be generated by the hash function below"
        }
      ],
      "left": 280
    }
  ],
  "sourceUrl": "excel_import",
  "parseTime": "0",
  "user": "INSERT_THE_PROVIDED_EMAIL_HERE"
}
${getModifierRulesPrompt()}
Required Hashing Function:
Include this exact function in your script to generate the group_content_signature for options:
JavaScript
function calcSignature(groupName, options) {
    let optsSorted = [...options].sort((a,b) => {
        if(a.name === b.name) return parseFloat(a.price) - parseFloat(b.price);
        return a.name.localeCompare(b.name);
    });
    let sigStr = groupName + "|";
    for(let o of optsSorted) sigStr += o.name.trim() + ":" + o.price + "|";
    let h = 0;
    for(let i=0; i<sigStr.length; i++) {
        h = ((h << 5) - h) + sigStr.charCodeAt(i);
        h = h & 0xFFFFFFFF;
    }
    return "sig_" + h;
}
Download Trigger Logic:
End the script with this to force the download:
JavaScript
const dataStr = "data:text/json;charset=utf-8," + encodeURIComponent(JSON.stringify(finalJson, null, 2));
const dlAnchorElem = document.createElement('a');
dlAnchorElem.setAttribute("href", dataStr);
dlAnchorElem.setAttribute("download", "menu_export.json");
document.body.appendChild(dlAnchorElem);
dlAnchorElem.click();
dlAnchorElem.remove();
Output ONLY valid JavaScript code wrapped in a \`\`\`javascript block (unless you need to ask me about Part 2 at the very end). Do not include conversational text before the code. User Email: ${userEmailAddress}
--- RAW CSV DATA BELOW ---
${rawCsvText}`;

      safeCopyPromptToClipboard(promptTemplate, "Wait for Gemini, then click CTRL+V in the input box to paste the prompt and CSV data.");
    }

  // ---------------------------------------------------------
    // 🖼️ WORKFLOW: IMAGE (Copies Prompt & Downloads Enhanced Image)
    // ---------------------------------------------------------
    function launchAiWorkflow_Image(processedImageBlob) {
      const promptTemplate = `Role: You are an expert JavaScript Developer, Data Engineer, and Food Menu Analyst.
Task: Read the ENHANCED, HIGH-CONTRAST menu image I am uploading with this prompt. For every single item, output a perfectly valid IIFE JavaScript snippet. Because the resulting JSON is too large, split it into valid Parts if needed.
ANALYSIS RULE (HIGHLY MESSY MENUS):
This image has been natively processed with grayscale and high-contrast filters to maximize visibility. You must extract prices, descriptions, and categories, specifically navigating complex grids, columns, and overlapping text.
This script must:
Store the user email provided below in a variable.
Format everything into a strict JSON schema.
Trigger an automatic download of menu_export.json.
Strict JSON Schema Rules:
For every product, the resulting JSON objects must match this EXACT key order and format:
JSON
{
  "items": [
    {
      "name": "Product Name",
      "price": "Base price (numbers only, dot for decimals. Default '0')",
      "image": "",
      "desc": "Description",
      "cat": "Category/Section",
      "options": [
        {
          "group": "Group Name",
          "name": "Option Name",
          "price": "Option price (numbers only, default '0')",
          "group_content_signature": "Must be generated by the hash function below"
        }
      ],
      "left": 280
    }
  ],
  "sourceUrl": "image_import",
  "parseTime": "0",
  "user": "INSERT_THE_PROVIDED_EMAIL_HERE"
}
${getModifierRulesPrompt()}
Required Hashing Function:
Include this exact function in your script to generate the group_content_signature for options:
JavaScript
function calcSignature(groupName, options) {
    let optsSorted = [...options].sort((a,b) => {
        if(a.name === b.name) return parseFloat(a.price) - parseFloat(b.price);
        return a.name.localeCompare(b.name);
    });
    let sigStr = groupName + "|";
    for(let o of optsSorted) sigStr += o.name.trim() + ":" + o.price + "|";
    let h = 0;
    for(let i=0; i<sigStr.length; i++) {
        h = ((h << 5) - h) + sigStr.charCodeAt(i);
        h = h & 0xFFFFFFFF;
    }
    return "sig_" + h;
}
Download Trigger Logic:
End the script with this to force the download:
JavaScript
const dataStr = "data:text/json;charset=utf-8," + encodeURIComponent(JSON.stringify(finalJson, null, 2));
const dlAnchorElem = document.createElement('a');
dlAnchorElem.setAttribute("href", dataStr);
dlAnchorElem.setAttribute("download", "menu_export.json");
document.body.appendChild(dlAnchorElem);
dlAnchorElem.click();
dlAnchorElem.remove();
Output ONLY valid JavaScript code wrapped in a \`\`\`javascript block. Do not include conversational text before the code. User Email: ${userEmailAddress}`;

      // 1. Create an Object URL from the Blob and download it
      const imageUrl = URL.createObjectURL(processedImageBlob);
      const dlAnchor = document.createElement('a');
      dlAnchor.setAttribute("href", imageUrl);
      dlAnchor.setAttribute("download", "iris_enhanced_menu.jpg");
      document.body.appendChild(dlAnchor);
      dlAnchor.click();
      dlAnchor.remove();
      
      // Clean up memory
      setTimeout(() => URL.revokeObjectURL(imageUrl), 5000);

      // 2. Copy only the text prompt to the clipboard
      safeCopyPromptToClipboard(promptTemplate, "Image downloaded! Click the <b>+</b> icon in Gemini to upload <b>iris_enhanced_menu.jpg</b>, then press CTRL+V to paste the instructions.");
    }

   // ---------------------------------------------------------
    // 📕 WORKFLOW: PDF (Copies Prompt Only, user uploads PDF)
    // ---------------------------------------------------------
    function launchAiPdfWorkflow() {
      const promptTemplate = `Role: You are an expert JavaScript Developer, Data Engineer, and Food Menu Analyst.
Task: I am about to upload a restaurant menu PDF file in this chat. Once I provide the file, analyze it and generate a perfectly valid IIFE JavaScript snippet that can parse the menu contents into the strict JSON schema provided below. 
Because the resulting JSON is too large, you MUST split it into valid Parts (Part 1, Part 2, etc.) using the exact splitting strategy requested.
🚨 THE ANTI-LAZINESS MANDATE (CRITICAL) 🚨
You are acting as a data extraction engine. You MUST extract and hardcode EVERY SINGLE ITEM found in the PDF into your script. 
- DO NOT summarize. 
- DO NOT provide a "sample" or "representative" array. 
- DO NOT use ellipses (...) to skip items. 
If the menu has 120 items, your final combined scripts must contain exactly 120 item objects. Failure to include every item will break my database.
🧩 SHATTERED TEXT RECONSTRUCTION RULE 🧩
PDF text extraction is visually shattered. You must logically reconstruct the items:
1. Prices often float on separate lines (e.g., "35" or "45/79") near the item name.
2. Descriptions often float below the price or name (e.g., "LOSOS, SEREK PHILADELPHIA...").
3. Categories are usually CAPITALIZED headers (e.g., "URAMAKI 8 SZT.", "PRZYSTAWKI", "ZESTAWY SUSHI"). You must assign every item to the last seen Category Header.
Look closely at the context to stitch the Name, Price, and Description back together before formatting it into JSON.
This script must:
Store the user email provided below in a variable.
Format everything into a strict JSON schema.
Trigger an automatic download of menu_export.json.
Strict JSON Schema Rules:
For every product, the resulting JSON objects must match this EXACT key order and format:
JSON
{
  "items": [
    {
      "name": "Product Name",
      "price": "Base price (numbers only, dot for decimals. Default '0')",
      "image": "",
      "desc": "Description",
      "cat": "Category/Section",
      "options": [
        {
          "group": "Group Name",
          "name": "Option Name",
          "price": "Option price (numbers only, default '0')",
          "group_content_signature": "Must be generated by the hash function below"
        }
      ],
      "left": 280
    }
  ],
  "sourceUrl": "pdf_import",
  "parseTime": "0",
  "user": "INSERT_THE_PROVIDED_EMAIL_HERE"
}
${getModifierRulesPrompt()}
Required Hashing Function:
Include this exact function in your script to generate the group_content_signature for options:
JavaScript
function calcSignature(groupName, options) {
    let optsSorted = [...options].sort((a,b) => {
        if(a.name === b.name) return parseFloat(a.price) - parseFloat(b.price);
        return a.name.localeCompare(b.name);
    });
    let sigStr = groupName + "|";
    for(let o of optsSorted) sigStr += o.name.trim() + ":" + o.price + "|";
    let h = 0;
    for(let i=0; i<sigStr.length; i++) {
        h = ((h << 5) - h) + sigStr.charCodeAt(i);
        h = h & 0xFFFFFFFF;
    }
    return "sig_" + h;
}
Download Trigger Logic:
End the script with this to force the download:
JavaScript
const dataStr = "data:text/json;charset=utf-8," + encodeURIComponent(JSON.stringify(finalJson, null, 2));
const dlAnchorElem = document.createElement('a');
dlAnchorElem.setAttribute("href", dataStr);
dlAnchorElem.setAttribute("download", "menu_export.json");
document.body.appendChild(dlAnchorElem);
dlAnchorElem.click();
dlAnchorElem.remove();
Your final output must trigger a JSON download once executed in my browser. Do not output conversational text. Output ONLY valid JavaScript code wrapped in a \`\`\`javascript block. 
User Email: ${userEmailAddress}
Awaiting your instructions... (I will now upload the PDF).`;

      safeCopyPromptToClipboard(promptTemplate, "Click the <b>+</b> icon in Gemini to upload your PDF, then press CTRL+V to paste instructions.");
    }
    

   function cancelAiMode() {
      const uiStd = document.getElementById('import-ui-standard');
      if (uiStd) uiStd.style.display = 'block';

      const aiModal = document.getElementById('ai-guide-modal');
      if (aiModal) aiModal.classList.add('hidden');
    }

    async function absorbAiResult() {
      const btn = document.getElementById('btnAbsorb');
      btn.innerText = "⏳ Absorbing...";
      btn.classList.remove('animate-pulse');
      
      try {
        const clipboardText = await navigator.clipboard.readText();
        
        if (!clipboardText.includes('const rawCsv') && !clipboardText.includes('JSON.stringify')) {
          throw new Error("Clipboard does not contain valid AI script. Did you use the bookmarklet in the Gemini tab?");
        }

        // 💡 THE INTERCEPTOR: Rewrite the Gemini script to route JSON directly to Iris
        let safeScript = clipboardText;
        
        // Strip markdown
        safeScript = safeScript.replace(/```javascript/gi, '').replace(/```/g, '');
        
        // Kill the download logic and intercept the JSON string
        safeScript = safeScript.replace("document.body.appendChild(dlAnchorElem);", "/* intercepted */");
        safeScript = safeScript.replace(/dlAnchorElem\.click\(\);?/gi, "window.processInterceptedJson(JSON.stringify(finalJson));");
        safeScript = safeScript.replace("dlAnchorElem.remove();", "/* intercepted */");

        // Execute the modified AI script in the browser memory
        const runner = new Function(safeScript);
        runner(); // This instantly triggers window.processInterceptedJson()

      } catch (err) {
        alert(err.message);
        btn.innerText = "📥 Absorb AI Result";
        btn.classList.add('animate-pulse');
      }
    }

    // Callback that receives the final JSON from the executed AI script
    window.processInterceptedJson = function(jsonString) {
      // Feed it into the standard import text box
      document.getElementById('csvInput').value = jsonString;
      
      // Close the AI Modal
      cancelAiMode();
      
      // Instantly click "Run Smart Import" for the user
      runImport();
    };


    // --- SIDEBAR LOGIC ---

    function toggleSidebar() {
      const sidebar = document.getElementById('sidebar');
      const backdrop = document.getElementById('sidebar-backdrop');
      const isOpen = !sidebar.classList.contains('translate-x-full');

      if (isOpen) {
        sidebar.classList.add('translate-x-full');
        backdrop.classList.add('hidden');
      } else {
        sidebar.classList.remove('translate-x-full');
        backdrop.classList.remove('hidden');
      }
    }

    function setStatus(msg, type = 'normal') {
      const el = document.getElementById('sidebar-status');
      el.textContent = msg;
      if(type === 'error') el.classList.add('text-red-600');
      else el.classList.remove('text-red-600');
    }

    let _activeImportParams = null;
    let _pendingImportAfterFeedback = false;

    async function runImport() {
      const caseId = document.getElementById('caseIdInput').value.trim();
      if (!caseId) {
        alert("Please enter the Case ID.");
        return;
      }

      const inputEl = document.getElementById('csvInput');
      let input = inputEl.value ? inputEl.value.trim() : ""; 
      if (!input) { alert("Please paste Data first."); return; }

      // 💡 AUTOMATIC JS IIFE SCRIPT INTERCEPTOR
      // If user pasted Gemini's JS snippet (starts with (function or contains rawCsv / calcSignature)
      if (input.includes('const rawCsv') || input.startsWith('(function') || input.includes('calcSignature') || input.includes('const finalJson')) {
        try {
          let safeScript = input.replace(/^```(?:json|javascript|js)?/gi, '').replace(/```$/g, '').trim();
          window._lastInterceptedAiJson = null;

          // Resilient override: intercept finalJson directly at the download trigger
          safeScript = safeScript.replace(/dlAnchorElem\.click\(\);?/gi, " try { window._lastInterceptedAiJson = JSON.stringify(finalJson); } catch(e){} /* click intercepted */ ");

          // Execute script locally in browser
          const runner = new Function(safeScript);
          runner();

          if (window._lastInterceptedAiJson) {
            input = window._lastInterceptedAiJson;
            inputEl.value = input;
            showToast("✨ JS Script executed & JSON extracted!");
          }
        } catch (err) {
          alert("Error executing JS Script from Gemini: " + err.message);
          return;
        }
      } else if (input.startsWith('```')) {
        input = input.replace(/^```(?:json|javascript|js)?/gi, '').replace(/```$/g, '').trim();
        inputEl.value = input;
      }

      const providerId = document.getElementById('providerIdInput').value.trim();
      const market = document.getElementById('importMarket').value;
      const isAppend = document.getElementById('chkAppend').checked;
      const downloadImages = document.getElementById('chkImages').checked; 

      _activeImportParams = {
        caseId: caseId,
        providerId: providerId,
        input: input,
        market: market,
        isAppend: isAppend,
        downloadImages: downloadImages
      };

      // 🛡️ FEEDBACK GATE ENFORCEMENT ON IMPORT
      // If table already has active data and user is NOT appending, require feedback for current case first
      const hasActiveData = (appData.products && appData.products.length > 0) || (appData.optionGroups && appData.optionGroups.length > 0);
      
      if (hasActiveData && !isAppend) {
        setStatus("Checking feedback status for active case...");
        google.script.run
          .withSuccessHandler(hasFeedback => {
            if (hasFeedback) {
              executeActualImport();
            } else {
              setStatus("Feedback required for previous case before starting a new one.", "error");
              alert("⚠️ Active case data detected in the table!\n\nTo import a new dataset without 'Append Data', you must first submit feedback for the current case (or check 'Append Data' to merge into this case).");
              _pendingImportAfterFeedback = true;
              openFeedbackModal();
            }
          })
          .withFailureHandler(err => {
            console.warn("Feedback verification fallback: " + err.message);
            executeActualImport();
          })
          .hasFeedbackBeenGiven(caseId);
        return;
      }

      executeActualImport();
    }

    function executeActualImport() {
      if (!_activeImportParams) return;
      const { caseId, providerId, input, market, isAppend, downloadImages } = _activeImportParams;

      window._dataImportStartTime = Date.now();
      if (input && input.trim().startsWith('{')) {
        try {
          const json = JSON.parse(input);
          if (json.sourceUrl) {
            lastDetectedUrl = json.sourceUrl;
            console.log("URL Captured for Report:", lastDetectedUrl);
          }
          if (json.parseTime || json.duration) {
            window._lastScrapeDuration = parseFloat(json.parseTime || json.duration) || 0;
          }
        } catch (e) {
          console.warn("Could not extract URL/duration during import");
        }
      }

      const btn = document.getElementById('btnImport');
      const originalText = btn.innerText;
      
      btn.innerText = "Evaluating Market Compliance...";
      btn.disabled = true;
      setStatus("Querying dynamic layout guidelines from spreadsheet tabs...");

      // Step 1: Fetch compliance data array from background spreadsheet sheets
      google.script.run
        .withSuccessHandler(async (activeGuidelinesPayload) => {
          window._activeSheetConstraints = activeGuidelinesPayload;
          
          setStatus(downloadImages ? "Downloading images to Drive..." : "Parsing layout items...");
          btn.innerText = downloadImages ? "Downloading & Importing..." : "Importing...";

          // ✅ MANAGEMENT REQUEST: Import raw data directly without structural alterations
          google.script.run
            .withSuccessHandler(res => {
              setStatus("Complete!");
              btn.innerText = originalText;
              btn.disabled = false;
              irisSaveSource2Dataset(caseId, input);
              document.getElementById('csvInput').value = ''; 
              loadData({ autoAudit: true }); 
              
              if (res && res.success) {
                window._lastImportSummary = res.summary;
                window._lastImportImageResult = res.imageResult;
                showToast("✨ Import Complete! Running automatic AI & market audit...");
              }
            })
            .withFailureHandler(err => {
              setStatus("Error: " + err.message, 'error');
              alert("Failed: " + err.message);
              btn.innerText = originalText;
              btn.disabled = false;
            })
            .processCSVImportV2(input, isAppend, market, downloadImages, caseId, providerId);
        })
        .withFailureHandler(err => {
          console.warn("Guideline synchronization failed, using client fallbacks: " + err.message);
          window._activeSheetConstraints = null;
          
          // ✅ MANAGEMENT REQUEST: Emergency Fallback also imports raw text directly
          google.script.run
            .withSuccessHandler(res => {
              setStatus("Complete!");
              btn.innerText = originalText;
              btn.disabled = false;
              document.getElementById('csvInput').value = ''; 
              loadData(); 
              if (res && res.success) {
                window._lastImportSummary = res.summary;
                window._lastImportImageResult = res.imageResult;
                showToast("Raw Import Complete (Fallback)! Click 'Run Check' to execute market audits.");
              }
            })
            .withFailureHandler(xhrErr => {
              setStatus("Error: " + xhrErr.message, 'error');
              alert("Failed: " + xhrErr.message);
              btn.innerText = originalText;
              btn.disabled = false;
            })
            .processCSVImportV2(input, isAppend, market, downloadImages, caseId, providerId);
        })
        .pullLiveMarketConstraints(market); // Triggers backend tab analyzer parameters pass
    }

    // ============================================================
    // 🧠 PARENT-FRAME NANO-AI PROXY ORCHESTRATOR
    // ============================================================
    window.addEventListener('message', async function(event) {
      if (event.data && event.data.type === 'IRIS_ASYNC_AI_HEAL_REQUEST') {
        const targetField = event.data.field;
        const htmlSnippet = event.data.html;
        const itemKey = event.data.key;
        
        console.log("⚙️ Parent UI received AI remediation query for: " + targetField);
        
        try {
          const prompt = "Analyze this restaurant item card HTML element:\n\n" + htmlSnippet + 
                         "\n\nTask: Extract the text string value corresponding to the '" + targetField + "' attribute. Output ONLY the raw extracted value.";
          
          const aiCorrection = await askGeminiBridge(prompt);
          
          if (aiCorrection && aiCorrection.startsWith("ERROR:")) {
            throw new Error(aiCorrection);
          }
          
          event.source.postMessage({
            type: 'IRIS_ASYNC_AI_HEAL_RESPONSE',
            key: itemKey,
            field: targetField,
            value: aiCorrection ? aiCorrection.trim() : null
          }, event.origin);
          
        } catch (aiErr) {
          console.error("🔴 Parent UI AI Orchestration failure:", aiErr);
          event.source.postMessage({ type: 'IRIS_ASYNC_AI_HEAL_RESPONSE', key: itemKey, field: targetField, value: null }, event.origin);
        }
      }
    });

    // ============================================================
    // 🧠 UNIVERSAL COMPLIANCE ENGINE & AUTOMATED CHANGE LOG LOGIC
    // ============================================================
   window.runUniversalComplianceProcessor = async function(rawDataPayload, selectedMarketCountry) {
    // ✅ UNIFICATION FIX: Force both variables to match to prevent rule engine bypasses
    let market = (selectedMarketCountry || "PT").toUpperCase().trim();
    let marketCountry = market; 
    window._activeMarketStringCode = market; 
    console.log(`%c🔍 INITIALIZING HYBRID COMPLIANCE ENGINE FOR MARKET: ${market}`, "color: #007bff; font-weight: bold;");

    let items = [];
    try {
        let unpacked = typeof rawDataPayload === "string" ? JSON.parse(rawDataPayload) : rawDataPayload;
        items = unpacked.items || (Array.isArray(unpacked) ? unpacked : []);
    } catch(e) {
        console.error("❌ Compliance Engine: Critical JSON validation failure.", e);
        return rawDataPayload;
    }

    let localComplianceTimeline = [];
    let filteredItems = []; // Reverted back to match your loop pushes!

    // Safety Initialization for local runtime infrastructure hooks
    let isAiAvailable = await verifyChromeGeminiNanoHandshakeChannel();
    let aiSession = null;

    if (isAiAvailable) {
        aiSession = {
            prompt: async (text) => {
                let res = await askGeminiBridge("System: You are an isolated data validation and structural mapping node. You inspect item parameters and output strict semantic tags without altering structural integrity.\n\nPrompt: " + text);
                if (res && res.startsWith("ERROR:")) throw new Error(res);
                return res;
            }
        };
        console.log("%c🧠 Layer 5: Extension Bridge AI session active for Compliance Engine.", "color: #9c27b0; font-weight: bold;");
    } else {
        console.log("ℹ️ Compliance Engine running in fast logic fallback mode (No AI extension detected).");
    }

    // Global Regex Pattern Definitions (Pure Logic Fallbacks)
    let depositKeywords = /(dep[oó]sito|garrafa|botella|pfand|flasche|glass|vidro|кaуция|kauc|бутилка|каса)/i;
    let energyKeywords = /(energy|energetic|red bull|monster|burn|vulkan|енергийна)/i;
    let alcoholKeywords = /(вино|бира|шардоне|мерло|розе|сира|каберне|алкохол|wine|beer|vodka|whiskey|champagne|pivo|wino|vinho|alkohol|pivə|alkoqolsuz|slivovica|%)/i;
    let tobaccoKeywords = /(tobacco|vape|nicotine|cigarett|e-cig|поучове|тютюн|вейп|електронна цигара|snus|kratom|poppers)/i;
    let cannabisKeywords = /(cannabis|thc|cbd|коноп|марихуана)/i;

    for (let index = 0; index < items.length; index++) {
        let item = items[index];
        let name = item.name || item.name_market || "";
        let itemUuid = item.product_uuid || "";
        let desc = item.desc || "";
        let cat = item.cat || "";
        let tags = Array.isArray(item.tags) ? item.tags : (item.tags ? item.tags.split(',').map(t => t.trim()) : []);

        let lowerName = name.toLowerCase();
        let lowerDesc = desc.toLowerCase();
        let lowerCat = cat.toLowerCase();
        
        // 🛡️ STATE AWARENESS FIX: Check what is already attached to this item!
        let linkedGroupsString = (Array.isArray(item.option_groups) ? item.option_groups.join(" ") : String(item.option_groups || "")).toLowerCase();

       // --------------------------------------------------------
        // 🚨 GLOBAL PARACHUTE GUARDS & QUARANTINES (Runs on all browsers)
        // --------------------------------------------------------
        let isCyprusPrepaid = (market === 'CY' || market === 'CY-EN') && (lowerName.includes('prepaid') || lowerName.includes('mobile card') || lowerName.includes('voda') || lowerCat.includes('prepaid'));
        let isCyprusVape = (market === 'CY' || market === 'CY-EN') && (lowerName.includes('vape') || lowerName.includes('nicotine') || lowerName.includes('e-shisha'));

        if (tobaccoKeywords.test(lowerName) || tobaccoKeywords.test(lowerDesc) || tobaccoKeywords.test(lowerCat) ||
            cannabisKeywords.test(lowerName) || cannabisKeywords.test(lowerDesc) || cannabisKeywords.test(lowerCat) ||
            isCyprusPrepaid || isCyprusVape) {
            
            localComplianceTimeline.push({ 
                uuid: itemUuid, item: name, type: 'Quarantine', isQuarantined: true, itemIndex: index, 
                details: isCyprusPrepaid ? "Prepaid Mobile Cards are prohibited in Cyprus. Removed from dataset pass." : "Tobacco/Vape item intercepted based on Cyprus framework parameters." 
            });
            continue; 
        }

        if (lowerName.includes('pizza') || lowerCat.includes('pizza')) {
            let sizeMatch = name.match(/(\d+)\s*cm/i);
            if (sizeMatch && parseInt(sizeMatch[1]) > 40 && !lowerDesc.includes('own delivery') && !lowerDesc.includes('restauracja dostarcza')) {
                localComplianceTimeline.push({ uuid: itemUuid, item: name, type: 'Quarantine', isQuarantined: true, itemIndex: index, details: "Transportation size bound limit breached (>40cm courier bag threshold boundary)." });
                continue; 
            }
        }

        // --------------------------------------------------------
        // 🇵🇹 PORTUGAL CONTRACT RULES
        // --------------------------------------------------------
        if (market === 'PT') {
            let packagingFormat = "STANDALONE"; 
            if (aiSession) {
                try {
                    let prompt = `Analyze this food item title. Is it representing a general delivery BAG (saco) or a dish-specific BOX/CONTAINER (caixa)? Name: "${name}". Description: "${desc}". Output ONLY 'BAG' or 'BOX'.`;
                    let answer = await aiSession.prompt(prompt);
                    if (answer && answer.trim().toUpperCase() === 'BOX') packagingFormat = "MODIFIER";
                } catch(e) {}
            } else {
                let boxKeywords = /(caixa|box|vasilhame|container|embalagem)/i;
                if (boxKeywords.test(lowerName) || boxKeywords.test(lowerCat)) packagingFormat = "MODIFIER";
            }

            // ONLY flag if the option group "Taxa de Embalagem" is NOT already attached
            if (packagingFormat === "MODIFIER" && !lowerCat.includes('embalagem') && !linkedGroupsString.includes('embalagem') && !linkedGroupsString.includes('taxa')) {
                if (!item.options) item.options = [];
                item.options.push({
                    group: "Taxa de Embalagem Obrigatória",
                    name: "Eco-Embalagem (Caixa/Vasilhame)",
                    price: "0.37",
                    group_content_signature: "sig_pt_eco_packaging_lock"
                });
                localComplianceTimeline.push({ uuid: itemUuid, item: name, type: 'Structure', itemIndex: index, details: "Standalone packaging element converted into a dynamic required product option group modifier matrix." });
                continue; 
            }
        }

        // --------------------------------------------------------
        // 🇷🇴 ROMANIA CONTRACT RULES
        // --------------------------------------------------------
        if (market === 'RO') {
            if (alcoholKeywords.test(lowerName) && (lowerName.includes('0%') || lowerName.includes('fără alcool') || lowerDesc.includes('alcohol-free'))) {
                item._skipAgeGateLogic = true; 
                localComplianceTimeline.push({ uuid: itemUuid, item: name, type: 'Compliance', itemIndex: index, details: "Bypassed age verification tag for verified non-alcoholic beverage." });
            }
        }

        // --------------------------------------------------------
        // 🇨🇿 CZECHIA CONTRACT RULES
        // --------------------------------------------------------
        if (market === 'CZ') {
            if (item.cat) {
                item.cat = item.cat.replace(/[\u1F600-\u1F64F\u1F300-\u1F5FF\u1F680-\u1F6FF\u2600-\u26FF\u2700-\u27BF]/g, '').trim();
            }
        }

        // --------------------------------------------------------
        // 🇺🇦 UKRAINE CONTRACT RULES
        // --------------------------------------------------------
        if (market === 'UA') {
            if (item.name) item.name = item.name.replace(/(\d+)\s*(г|см|кг|мл|шт)/gi, '$1$2');
            if (item.desc) item.desc = item.desc.replace(/(\d+)\s*(г|см|кг|мл|шт)/gi, '$1$2');
        }

        // --------------------------------------------------------
        // 🇸🇰 SLOVAKIA CONTRACT RULES
        // --------------------------------------------------------
        if (market === 'SK') {
            let portionMatch = name.match(/(\d+)\s*(ml|cl|л)/i);
            if (portionMatch && alcoholKeywords.test(lowerName)) {
                let volumeInMl = portionMatch[2].toLowerCase() === 'cl' ? parseInt(portionMatch[1]) * 10 : parseInt(portionMatch[1]);
                if (volumeInMl <= 100 && !lowerCat.includes('bottle') && !lowerName.includes('fľaša')) {
                    localComplianceTimeline.push({ uuid: itemUuid, item: name, type: 'Quarantine', isQuarantined: true, itemIndex: index, details: "Isolated liquor small portion scale dropped from standard delivery profiles (<=100ml constraint)." });
                    continue;
                }
            }
        }

        // --------------------------------------------------------
        // 🇱🇹 LITHUANIA CONTRACT RULES
        // --------------------------------------------------------
        if (market === 'LT') {
            let isBulky = false;
            let hasBulkyTag = tags.includes('bulky');

            // ONLY check if the tag is not already attached
            if (!hasBulkyTag) {
                if (aiSession && (lowerCat.includes('sushi') || lowerName.includes('sushi'))) {
                    try {
                        let prompt = `Does this sushi platter entry name or text context indicate a total piece size of 24 pieces or more? Name: "${name}". Description: "${desc}". Output ONLY 'TRUE' or 'FALSE'.`;
                        let decision = await aiSession.prompt(prompt);
                        if (decision && decision.trim().toUpperCase() === 'TRUE') isBulky = true;
                    } catch(e) {}
                } else {
                    let pieceMatch = name.match(/(\d+)\s*(szt|pcs|vnt|gabal)/i);
                    if (pieceMatch && parseInt(pieceMatch[1]) >= 24) isBulky = true;
                }

                if (isBulky) {
                    tags.push('bulky');
                    item.tags = tags.join(', ');
                    localComplianceTimeline.push({ uuid: itemUuid, item: name, type: 'Tags', itemIndex: index, details: "Appended logistics optimization 'bulky' code flag into structural tags." });
                }
            }
        }

        // --------------------------------------------------------
        // 🇦🇿 AZERBAIJAN CONTRACT RULES
        // --------------------------------------------------------
        if (market === 'AZ') {
            if (alcoholKeywords.test(lowerName) && (lowerName.includes('0%') || lowerName.includes('alkoqolsuz') || lowerDesc.includes('alcohol-free'))) {
                // ONLY flag if the Age Gate is not already attached
                if (!linkedGroupsString.includes('yoxlanılması') && !linkedGroupsString.includes('18+')) {
                    item._forceAzerbaijanAgeGate = true;
                    localComplianceTimeline.push({ uuid: itemUuid, item: name, type: 'Compliance', itemIndex: index, details: "Enforced mandatory non-alcoholic beverage structural age barrier mapping." });
                }
            }
        }

        filteredItems.push(item); // Corrected to push to the top-level matching variable
    }

    if (aiSession) { try { aiSession.destroy(); } catch(e){} }

    // ✅ FIXED: Save the timeline array data cleanly to global memory for the QA cards panel
    window._lastComplianceTimeline = localComplianceTimeline;
    window._lastFinalCount = filteredItems.length;

    return JSON.stringify({ items: filteredItems });
};

    // Global tracker references to enable interactive background operations
    window._lastComplianceTimeline = null;
    window._lastFinalCount = 0;
    window._lastImportSummary = null;
    window._lastImportImageResult = "";

    // Helper to close report modal and restore assistant drawer cleanly
    window.closeComplianceReportModal = function(modalId) {
        let el = document.getElementById(modalId);
        if (el) el.remove();
        const drawer = document.getElementById('iris-copilot-drawer');
        if (drawer && typeof originalDatasetBackupPayloadSnapshot !== 'undefined' && originalDatasetBackupPayloadSnapshot) {
            drawer.classList.remove('hidden');
        }
    };

    window.renderComplianceReportModal = function(timelineArray, finalCount) {
        window._lastComplianceTimeline = timelineArray;
        window._lastFinalCount = finalCount;

        // Hide assistant drawer while report modal is open
        const drawer = document.getElementById('iris-copilot-drawer');
        if (drawer) drawer.classList.add('hidden');

        let modalId = "iris-compliance-report-modal";
        let existing = document.getElementById(modalId);
        if (existing) existing.remove();

        let container = document.createElement('div');
        container.id = modalId;
        container.style.cssText = "position:fixed; top:0; left:0; width:100vw; height:100vh; background:rgba(15,23,42,0.6); backdrop-filter:blur(8px); z-index:9999999; display:flex; align-items:center; justify-content:center; font-family:'Inter', sans-serif;";

        let card = document.createElement('div');
        card.style.cssText = "background:white; width:640px; max-width:95vw; max-height:85vh; border-radius:16px; display:flex; flex-direction:column; box-shadow:0 25px 50px -12px rgba(0,0,0,0.25); border:1px solid #e2e8f0; overflow:hidden;";

        let header = `
            <div style="background:#f8fafc; padding:18px 24px; border-bottom:1px solid #e2e8f0; display:flex; justify-content:space-between; align-items:center;">
                <div style="display:flex; flex-direction:column;">
                    <h3 style="margin:0; color:#0f172a; font-size:16px; font-weight:700; display:flex; align-items:center; gap:8px;">⚖️ Market Compliance Audit</h3>
                    <span style="font-size:11px; color:#64748b; margin-top:2px;">Active Workspace Country Country Code: ${window._activeMarketStringCode || 'PT'}</span>
                </div>
                <span style="cursor:pointer; color:#94a3b8; font-size:24px; font-weight:bold; transition:color 0.2s;" onmouseover="this.style.color='#475569'" onmouseout="this.style.color='#94a3b8'" onclick="window.closeComplianceReportModal('${modalId}')">×</span>
            </div>
        `;

        // Check if database summary array was injected via background worker pass loops
        let summaryHtml = "";
        if (window._lastImportSummary) {
            summaryHtml = `
                <div style="background:#f0fdf4; border:1px solid #bbf7d0; padding:16px; border-radius:12px; margin-bottom:20px;">
                    <h4 style="margin:0 0 10px 0; color:#166534; font-size:13px; font-weight:700;">✅ Transaction Complete (Import Spreadsheet Stats)</h4>
                    <div style="display:grid; grid-template-columns:repeat(3, 1fr); gap:12px; text-align:center;">
                        <div style="background:white; padding:8px; border-radius:6px; border:1px solid #dcfce7;"><div style="font-size:10px; color:#16a34a; font-weight:600;">PRODUCTS</div><div style="font-size:16px; font-weight:700; color:#14532d;">${window._lastImportSummary.products}</div></div>
                        <div style="background:white; padding:8px; border-radius:6px; border:1px solid #dcfce7;"><div style="font-size:10px; color:#16a34a; font-weight:600;">GROUPS</div><div style="font-size:16px; font-weight:700; color:#14532d;">${window._lastImportSummary.groups}</div></div>
                        <div style="background:white; padding:8px; border-radius:6px; border:1px solid #dcfce7;"><div style="font-size:10px; color:#16a34a; font-weight:600;">OPTIONS</div><div style="font-size:16px; font-weight:700; color:#14532d;">${window._lastImportSummary.options}</div></div>
                    </div>
                    ${window._lastImportImageResult ? `<div style="font-size:11px; color:#15803d; margin-top:8px; font-family:monospace;">${window._lastImportImageResult}</div>` : ""}
                </div>
            `;
        } else {
            summaryHtml = `
                <div style="background:#f0fdf4; border:1px solid #bbf7d0; color:#166534; padding:12px; border-radius:8px; font-size:13px; margin-bottom:20px; font-weight:600;">
                    🟢 Validation Run Complete. Unpacked Elements Stack Count: ${finalCount}
                </div>
            `;
        }

        let bodyLines = "";
        if (timelineArray.length === 0) {
            bodyLines = '<div style="text-align:center; padding:40px 20px; color:#64748b; font-style:italic; font-size:13px;">No compliance adjustments were required for this menu dataset run.</div>';
        } else {
            timelineArray.forEach(ev => {
                if (ev.isQuarantined) {
                    // Render interactive human-in-the-loop sandbox controls inside the layout structure card
                    bodyLines += `
                        <div id="quarantine-card-${ev.itemIndex}" style="background:#fef2f2; border:1px solid #fca5a5; padding:14px; border-radius:10px; margin-bottom:12px; box-shadow:0 2px 4px rgba(0,0,0,0.02);">
                            <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:6px;">
                                <span style="font-size:11px; background:#ef4444; color:white; font-weight:bold; padding:2px 8px; border-radius:4px; text-transform:uppercase; tracking-wide">⚠️ QUARANTINED</span>
                                <span style="font-size:11px; color:#991b1b; font-weight:500;">Staging Item Index: ${ev.itemIndex}</span>
                            </div>
                            <b style="color:#991b1b; font-size:14px; display:block; margin-bottom:4px;">${ev.item}</b>
                            <div style="color:#7f1d1d; font-size:12px; margin-bottom:12px; line-height:1.4;">${ev.details}</div>
                            
                            <div style="display:flex; gap:8px; justify-content:flex-end;">
                                <button style="background:#ffffff; color:#334155; border:1px solid #cbd5e1; padding:6px 12px; border-radius:6px; font-size:12px; font-weight:600; cursor:pointer;" onclick="window.overrideQuarantineRelease(${ev.itemIndex}, 'reject')">❌ Discard Row</button>
                                <button style="background:#ef4444; color:white; border:none; padding:6px 12px; border-radius:6px; font-size:12px; font-weight:600; cursor:pointer; box-shadow:0 1px 2px rgba(239,68,68,0.2);" onclick="window.overrideQuarantineRelease(${ev.itemIndex}, 'bypass')">🔓 Bypass Guardrail</button>
                                ${window._activeMarketStringCode === 'RO' ? `<button style="background:#2563eb; color:white; border:none; padding:6px 12px; border-radius:6px; font-size:12px; font-weight:600; cursor:pointer; box-shadow:0 1px 2px rgba(37,99,235,0.2);" onclick="window.overrideQuarantineRelease(${ev.itemIndex}, 'patch_ro')">✨ Patch & Release</button>` : ""}
                            </div>
                        </div>
                    `;
                } else {
                    let badgeColor = ev.type === 'Structural' ? '#10b981' : (ev.type === 'Structure' ? '#8b5cf6' : '#2563eb');
                    bodyLines += `
                        <div style="background:#f8fafc; border:1px solid #e2e8f0; padding:12px; border-radius:8px; margin-bottom:8px; font-size:12px; line-height:1.4;">
                            <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:4px;">
                                <b style="color:#334155; font-size:13px;">${ev.item}</b>
                                <span style="background:${badgeColor}; color:white; font-size:9px; font-weight:bold; padding:2px 6px; border-radius:4px; text-transform:uppercase;">${ev.type}</span>
                            </div>
                            <div style="color:#64748b; padding-left:2px;">${ev.details}</div>
                        </div>
                    `;
                }
            });
        }

        let content = `
            <div style="flex:1; overflow-y:auto; padding:24px;">
                ${summaryHtml}
                <h4 style="margin:0 0 12px 0; color:#475569; font-size:11px; text-transform:uppercase; letter-spacing:0.5px; font-weight:700;">Modification & Quarantine Trace Timeline</h4>
                <div style="max-height:45vh; overflow-y:auto; padding-right:4px;">${bodyLines}</div>
            </div>
            <div style="padding:16px 24px; background:#f8fafc; border-top:1px solid #e2e8f0; text-align:right;">
                <button style="background:#0f172a; color:white; border:none; padding:10px 20px; border-radius:8px; font-weight:600; font-size:13px; cursor:pointer; box-shadow:0 1px 2px rgba(0,0,0,0.05); transition:background 0.2s;" onmouseover="this.style.background='#1e293b'" onmouseout="this.style.background='#0f172a'" onclick="window.closeComplianceReportModal('${modalId}')">Continue to Sheet</button>
            </div>
        `;

        card.innerHTML = header + content;
        container.appendChild(card);
        document.body.appendChild(container);
    };

    // Human-in-the-loop manual override callback execution script engine
    window.overrideQuarantineRelease = function(itemIndex, actionableDirective) {
        let cardEl = document.getElementById(`quarantine-card-${itemIndex}`);
        if (!cardEl) return;

        let targetRawRowData = window._rawComplianceItemsInput[itemIndex];
        if (!targetRawRowData) return;

        if (actionableDirective === 'reject') {
            cardEl.style.opacity = '0.4';
            cardEl.innerHTML = `<div style="color:#64748b; font-style:italic; font-size:12px; text-align:center; padding:10px;">❌ Item purged from stack array sequence.</div>`;
            setTimeout(() => cardEl.remove(), 1200);
            return;
        }

        if (actionableDirective === 'patch_ro') {
            // Reconstruct own delivery strings parameters to pass boundary conditions
            targetRawRowData.desc = (targetRawRowData.desc || "") + " [Restaurant Own Delivery]";
            localComplianceTimeline = window._lastComplianceTimeline.filter(ev => !(ev.itemIndex === itemIndex));
            localComplianceTimeline.push({ item: targetRawRowData.name, type: 'Structure', details: "Appended missing 'Restaurant Own Delivery' wrapper text token parameter." });
            window._lastComplianceTimeline = localComplianceTimeline;
        }

        cardEl.style.opacity = '0.5';
        cardEl.querySelectorAll('button').forEach(b => b.disabled = true);
        
        let market = window._activeMarketStringCode;
        let isAppend = document.getElementById('chkAppend').checked;
        let downloadImages = document.getElementById('chkImages').checked;
        let caseId = document.getElementById('caseIdInput').value.trim();
        let providerId = document.getElementById('providerIdInput').value.trim();

        // Safe push single validated items directly back into live backfill operations strings
        google.script.run
            .withSuccessHandler(res => {
                cardEl.style.background = '#f0fdf4';
                cardEl.style.borderColor = '#bbf7d0';
                cardEl.innerHTML = `<div style="color:#166534; font-weight:600; font-size:12px; text-align:center; padding:10px;">🔓 Item successfully patched and released into spreadsheet rows!</div>`;
                loadData();
                setTimeout(() => {
                    cardEl.remove();
                    // Sync up existing counters dynamically inside the open window workspace frame
                    if (window._lastImportSummary) {
                        window._lastImportSummary.products += 1;
                        window.renderComplianceReportModal(window._lastComplianceTimeline, window._lastFinalCount);
                    }
                }, 1500);
            })
            .withFailureHandler(err => {
                alert("Release operation failed: " + err.message);
                cardEl.style.opacity = '1';
                cardEl.querySelectorAll('button').forEach(b => b.disabled = false);
            })
            .processCSVImportV2(JSON.stringify({ items: [targetRawRowData] }), true, market, downloadImages, caseId, providerId);
    };

    function openSimulation() {
      // Get the URL of the script
      google.script.run
        .withSuccessHandler(url => {
           // Open the simulation page in a new tab
           window.open(url + '?page=simulation', '_blank');
        })
        .withFailureHandler(err => {
           alert("Could not launch simulation: " + err.message);
        })
        .getScriptUrl(); // We need a helper in backend to get the URL
    }

    let pendingReset = false;

    function runReset() {
       const caseId = document.getElementById('caseIdInput').value.trim();
       
       if(!caseId) {
          alert("⚠️ Please enter the Case ID in the sidebar to proceed. Feedback is required before resetting.");
          document.getElementById('caseIdInput').focus();
          return;
       }

       if(!confirm("⚠️ WARNING: This will delete ALL data in YOUR buffer.\n\nAre you sure?")) return;

       setStatus("Checking feedback status...");
       
       google.script.run
         .withSuccessHandler(hasFeedback => {
            if (hasFeedback) {
               proceedWithActualReset();
            } else {
               setStatus("Feedback required before reset.", "error");
               pendingReset = true; 
               openFeedbackModal();
            }
         })
         .withFailureHandler(err => {
            alert("Error checking feedback status: " + err.message);
            setStatus("Ready");
         })
         .hasFeedbackBeenGiven(caseId);
    }

    function proceedWithActualReset() {
       setStatus("Resetting project...");
       google.script.run
         .withSuccessHandler(res => {
           setStatus("Project Reset.");
           alert(res); 
           loadData(); 
           fetchIrisLogic();
           checkVersion();
           document.getElementById('caseIdInput').value = ''; 
           document.getElementById('providerIdInput').value = ''; 
           irisUpdateCasePill();
         })
         .withFailureHandler(err => {
           alert("Reset Failed: " + err.message);
           setStatus("Reset Failed", 'error');
         })
         .resetProject();
    }

    function runTranslation() {
      const btn = document.getElementById('btnTrans');
      const topBtn = document.getElementById('btnHeaderTranslate');
      const topText = document.getElementById('btnHeaderTransText');
      
      if (btn) { btn.innerText = "Translating..."; btn.disabled = true; }
      if (topBtn) topBtn.disabled = true;
      if (topText) topText.textContent = "Translating...";
      setCloudSyncStatus('saving');
      setStatus("Translating content to English...");

      google.script.run
        .withSuccessHandler(res => {
          setCloudSyncStatus('saved');
          setStatus("Translation Complete.");
          alert(res);
          if (btn) { btn.innerText = "Translate to English"; btn.disabled = false; }
          if (topBtn) topBtn.disabled = false;
          if (topText) topText.textContent = "Translate";
          loadData();
        })
        .withFailureHandler(err => {
          setCloudSyncStatus('error');
          alert("Error: " + err.message);
          if (btn) { btn.innerText = "Translate to English"; btn.disabled = false; }
          if (topBtn) topBtn.disabled = false;
          if (topText) topText.textContent = "Translate";
        })
        .runAutoTranslate();
    }

    // --- QA LOGIC ---

    // Visual Swarm Mesh HUD Controller (visualizes active reasoning agents & characteristics during audit)
    const IrisSwarmMesh = {
      _healerModel: 'Local AI',
      _healerChannel: '',
      agents: [
        { id: 'orchestrator', name: '@Orchestrator', icon: '👑', role: 'Rulebook Dispatch', color: '#00B14F', x: 50, y: 20 },
        { id: 'extractor',    name: '@Extractor',    icon: '🕷️', role: 'Source & Price Math', color: '#10b981', x: 18, y: 56 },
        { id: 'auditor',      name: '@Auditor',      icon: '⚖️', role: 'Restrictions & Gates', color: '#14b8a6', x: 50, y: 58 },
        { id: 'brain',        name: '@Brain',        icon: '🧠', role: 'Orthography & SOPs', color: '#6366f1', x: 82, y: 56 },
        { id: 'healer',       name: '@Healer',       icon: '🪄', role: 'Local AI Engine',     color: '#ec4899', x: 50, y: 88 }
      ],
      edges: [
        ['orchestrator', 'extractor'],
        ['orchestrator', 'auditor'],
        ['orchestrator', 'brain'],
        ['extractor', 'healer'],
        ['auditor', 'healer'],
        ['brain', 'healer']
      ],
      ensureDom: function () {
        let hud = document.getElementById('iris-swarm-mesh-hud');
        if (hud) return hud;
        hud = document.createElement('div');
        hud.id = 'iris-swarm-mesh-hud';

        const linesSvg = this.edges.map(([fromId, toId]) => {
          const a = this.agents.find(x => x.id === fromId);
          const b = this.agents.find(x => x.id === toId);
          return `<line id="mesh-edge-${fromId}-${toId}" class="iris-mesh-edge" x1="${a.x}%" y1="${a.y}%" x2="${b.x}%" y2="${b.y}%" />`;
        }).join('');

        const nodesHtml = this.agents.map(a => `
          <div id="mesh-node-${a.id}" class="iris-mesh-node" style="left:${a.x}%; top:${a.y}%; --node-color:${a.color};">
            <span class="node-pill"><span>${a.icon}</span><span>${a.name}</span></span>
            <span class="node-sub" id="mesh-sub-${a.id}">${a.role}</span>
          </div>
        `).join('');

        hud.innerHTML = `
          <div class="iris-mesh-card">
            <div style="display:flex; justify-content:space-between; align-items:center; gap:10px;">
              <div style="display:flex; align-items:center; gap:8px;">
                <span style="width:9px; height:9px; border-radius:999px; background:#00B14F; box-shadow:0 0 0 3px #dcfce7;"></span>
                <span style="font-size:13.5px; font-weight:700; letter-spacing:-0.01em; color:var(--ink-900, #0f172a);">Iris Swarm Mesh · Live Audit</span>
                <span id="iris-mesh-market-pill" style="font-size:11px; font-weight:700; background:var(--brand-50, #ebf9f1); color:var(--primary-hover, #009443); border:1px solid #bbf7d0; padding:1px 9px; border-radius:999px;">PT</span>
              </div>
              <span id="iris-mesh-found-badge" style="font-size:11px; font-weight:600; color:var(--warn, #b45309); background:var(--warn-50, #fffbeb); border:1px solid #fde68a; padding:2px 9px; border-radius:999px;">0 findings</span>
            </div>

            <div class="iris-mesh-stage">
              <svg class="iris-mesh-svg" viewBox="0 0 100 100" preserveAspectRatio="none">${linesSvg}</svg>
              ${nodesHtml}
            </div>

            <div style="background:var(--surface-2, #f8fafc); border:1px solid var(--line, #e8ecf1); border-radius:10px; padding:10px 12px; display:flex; flex-direction:column; gap:7px;">
              <div style="display:flex; justify-content:space-between; align-items:center; gap:8px; font-size:11.5px;">
                <span id="iris-mesh-characteristic" style="color:var(--ink-700, #334155); font-family:ui-monospace, SFMono-Regular, Menlo, monospace; white-space:nowrap; overflow:hidden; text-overflow:ellipsis;">Initializing swarm topology...</span>
                <span id="iris-mesh-pct" style="color:var(--primary-hover, #009443); font-weight:700; font-family:monospace; flex-shrink:0;">0%</span>
              </div>
              <div style="width:100%; height:5px; background:#e2e8f0; border-radius:999px; overflow:hidden;">
                <div id="iris-mesh-bar" style="width:0%; height:100%; background:linear-gradient(90deg, #00B14F, #14b8a6, #6366f1, #ec4899); transition:width 0.28s var(--ease);"></div>
              </div>
            </div>
          </div>
        `;
        document.body.appendChild(hud);
        return hud;
      },
      open: function (market) {
        const hud = this.ensureDom();
        const mPill = document.getElementById('iris-mesh-market-pill');
        if (mPill) mPill.textContent = market || 'PT';
        const fBadge = document.getElementById('iris-mesh-found-badge');
        if (fBadge) fBadge.textContent = '0 findings';

        this.agents.forEach(a => {
          const el = document.getElementById(`mesh-node-${a.id}`);
          const sub = document.getElementById(`mesh-sub-${a.id}`);
          if (el) el.classList.remove('is-active', 'is-done', 'is-offline');
          if (sub) sub.textContent = a.role;
        });
        this.edges.forEach(([f, t]) => {
          const edge = document.getElementById(`mesh-edge-${f}-${t}`);
          if (edge) edge.classList.remove('is-active', 'is-done');
        });
        this.step('orchestrator', 10, `Loading ${market} rulebook & menu matrix...`, 0);
        requestAnimationFrame(() => hud.classList.add('is-visible'));
      },
      step: function (activeId, pct, characteristicText, foundCount) {
        const activeIdx = this.agents.findIndex(a => a.id === activeId);
        const activeAgent = this.agents[activeIdx];

        this.agents.forEach((a, idx) => {
          const el = document.getElementById(`mesh-node-${a.id}`);
          const sub = document.getElementById(`mesh-sub-${a.id}`);
          if (!el) return;
          el.classList.remove('is-active', 'is-done');
          if (idx < activeIdx) {
            el.classList.add('is-done');
            if (sub && !el.classList.contains('is-offline')) sub.textContent = '✓ Verified';
          } else if (idx === activeIdx) {
            el.classList.add('is-active');
            if (sub) sub.textContent = (a.id === 'healer' && this._healerModel) ? `${this._healerModel} · Scanning...` : 'Scanning...';
          }
        });

        this.edges.forEach(([f, t]) => {
          const edge = document.getElementById(`mesh-edge-${f}-${t}`);
          if (!edge) return;
          edge.classList.remove('is-active', 'is-done');
          if (t === activeId || f === activeId) {
            edge.classList.add('is-active');
            if (activeAgent) edge.style.setProperty('--edge-color', activeAgent.color);
          } else {
            const fIdx = this.agents.findIndex(a => a.id === f);
            const tIdx = this.agents.findIndex(a => a.id === t);
            if (fIdx < activeIdx && tIdx < activeIdx) edge.classList.add('is-done');
          }
        });

        const charEl = document.getElementById('iris-mesh-characteristic');
        const pctEl = document.getElementById('iris-mesh-pct');
        const barEl = document.getElementById('iris-mesh-bar');
        const fBadge = document.getElementById('iris-mesh-found-badge');
        if (charEl && characteristicText) charEl.textContent = `${activeAgent ? activeAgent.icon + ' ' + activeAgent.name + ' › ' : ''}${characteristicText}`;
        if (pctEl && typeof pct === 'number') pctEl.textContent = `${pct}%`;
        if (barEl && typeof pct === 'number') barEl.style.width = `${pct}%`;
        if (fBadge && typeof foundCount === 'number') fBadge.textContent = `${foundCount} finding${foundCount === 1 ? '' : 's'}`;
      },
      setHealerModel: function (modelName, channel) {
        this._healerModel = modelName || 'Local AI';
        this._healerChannel = channel || '';
        const sub = document.getElementById('mesh-sub-healer');
        const el = document.getElementById('mesh-node-healer');
        if (el) el.classList.remove('is-offline');
        if (sub) {
          const chTag = channel === 'LOCAL_HOST' ? 'Local' : (channel === 'IN_PAGE_DIRECT' ? 'Direct' : (channel === 'EXTENSION_BRIDGE' ? 'Bridge' : ''));
          sub.textContent = chTag ? `${this._healerModel} · ${chTag}` : this._healerModel;
        }
      },
      setHealerOffline: function () {
        this._healerModel = 'Offline';
        this._healerChannel = 'OFFLINE';
        const el = document.getElementById('mesh-node-healer');
        const sub = document.getElementById('mesh-sub-healer');
        if (el) {
          el.classList.remove('is-active');
          el.classList.add('is-offline');
        }
        if (sub) sub.textContent = 'Offline · Rules Only';
      },
      close: function (foundCount) {
        const hud = document.getElementById('iris-swarm-mesh-hud');
        if (!hud) return;
        this.agents.forEach(a => {
          const el = document.getElementById(`mesh-node-${a.id}`);
          const sub = document.getElementById(`mesh-sub-${a.id}`);
          if (el && !el.classList.contains('is-offline')) {
            el.classList.remove('is-active');
            el.classList.add('is-done');
            if (sub) sub.textContent = (a.id === 'healer' && this._healerModel) ? `✓ ${this._healerModel}` : '✓ Complete';
          }
        });
        this.edges.forEach(([f, t]) => {
          const edge = document.getElementById(`mesh-edge-${f}-${t}`);
          if (edge) { edge.classList.remove('is-active'); edge.classList.add('is-done'); }
        });
        const charEl = document.getElementById('iris-mesh-characteristic');
        const pctEl = document.getElementById('iris-mesh-pct');
        const barEl = document.getElementById('iris-mesh-bar');
        const fBadge = document.getElementById('iris-mesh-found-badge');
        if (charEl) charEl.textContent = '✅ Swarm audit complete — preparing action cards...';
        if (pctEl) pctEl.textContent = '100%';
        if (barEl) barEl.style.width = '100%';
        if (fBadge && typeof foundCount === 'number') fBadge.textContent = `${foundCount} finding${foundCount === 1 ? '' : 's'}`;
        setTimeout(() => hud.classList.remove('is-visible'), 360);
      }
    };

    // Visual AI progress bar & pill controller
    function setAiScanProgress(pct, label) {
      const header = document.getElementById('header');
      const chip = document.getElementById('stat-qa-chip');
      if (!header || !chip) return;

      let bar = document.getElementById('iris-ai-progress-line');
      if (!bar) {
        bar = document.createElement('div');
        bar.id = 'iris-ai-progress-line';
        header.appendChild(bar);
      }

      if (pct >= 0 && pct < 100) {
        chip.classList.add('is-ai-scanning');
        chip.innerHTML = `✨ ${label || 'AI Auditing...'}`;
        bar.style.opacity = '1';
        bar.style.width = `${pct}%`;
      } else {
        chip.classList.remove('is-ai-scanning');
        bar.style.width = '100%';
        setTimeout(() => { bar.style.opacity = '0'; bar.style.width = '0%'; }, 380);
      }
    }

    // Smoothly scroll to a flagged cell and pulse a violet spotlight ring
    function spotlightCellInTable(uuid, fieldKey) {
      irisCloseAuditModal();
      const groupKeys = ['group_name_market', 'min', 'max_total', 'each_max', 'linked_options'];
      const optionKeys = ['option_name_market', 'price_mod', 'linked_groups'];
      const targetTab = groupKeys.includes(fieldKey)
        ? 'option-groups'
        : (optionKeys.includes(fieldKey) ? 'options' : 'products');

      if (_activeCategoryFilter !== 'ALL' || _activeSearchQuery || _activeQuickFilter) {
        _activeCategoryFilter = 'ALL';
        _activeSearchQuery = '';
        _activeQuickFilter = null;
        const searchInput = document.getElementById('tableSearchInput');
        if (searchInput) searchInput.value = '';
        updateCategoryPillsBar();
      }

      openTab(targetTab);

      setTimeout(() => {
        const cell = document.querySelector(`tr[data-uuid="${uuid}"] td[data-field-key="${fieldKey}"]`);
        if (!cell) return;
        cell.scrollIntoView({ behavior: 'smooth', block: 'center', inline: 'center' });
        cell.classList.remove('iris-cell-spotlight');
        void cell.offsetWidth;
        cell.classList.add('iris-cell-spotlight');
      }, 80);
    }

    // Enrich legacy server issues from code.gs with fieldKey, beforeVal, and afterVal so Locate & Diffs always render
    function enrichLegacyServerIssues(rawIssues, liveData) {
      const products = (liveData && liveData.products) || [];
      const groups = (liveData && liveData.optionGroups) || [];
      const options = (liveData && liveData.options) || [];

      return (rawIssues || []).map(raw => {
        const iss = Object.assign({ engine: 'rule' }, raw);
        if (!iss.uuid) return iss;

        const prod = products.find(p => p.product_uuid === iss.uuid);
        const grp = !prod ? groups.find(g => g.group_uuid === iss.uuid) : null;
        const opt = (!prod && !grp) ? options.find(o => o.option_uuid === iss.uuid) : null;
        const rec = prod || grp || opt;
        if (!rec) return iss;

        if (!iss.item) {
          iss.item = rec.name_market || rec.name_en || rec.group_name_market || rec.group_name_en || rec.option_name_market || rec.option_name_en || 'Item';
        }

        if (!iss.fieldKey) {
          const hint = `${iss.type || ''} ${iss.msg || ''} ${iss.fix || ''}`.toLowerCase();
          if (grp) {
            iss.fieldKey = /\b(min|max)\b/.test(hint) ? 'min' : 'group_name_market';
          } else if (opt) {
            iss.fieldKey = /price/.test(hint) ? 'price_mod' : 'option_name_market';
          } else if (prod) {
            if (iss.fix === 'add_tag' || /\btag\b/.test(hint)) iss.fieldKey = 'tags';
            else if (iss.fix === 'add_dot' || iss.fix === 'clear_desc' || /desc|dot|repeat/.test(hint)) iss.fieldKey = 'description_market';
            else if (/price/.test(hint)) iss.fieldKey = 'price';
            else if (/option group|age|packaging|overenie|verificare|vanuse|yaş|віку/.test(hint)) iss.fieldKey = 'option_groups';
            else if (/image|photo/.test(hint)) iss.fieldKey = 'image';
            else if (/category/.test(hint)) iss.fieldKey = 'category';
            else iss.fieldKey = 'name_market';
          }
        }

        if (iss.beforeVal === undefined && iss.fieldKey && rec[iss.fieldKey] !== undefined) {
          iss.beforeVal = Array.isArray(rec[iss.fieldKey]) ? rec[iss.fieldKey].join(', ') : String(rec[iss.fieldKey] || '(empty)');
        }

        if (iss.afterVal === undefined) {
          if (iss.newVal !== undefined && iss.newVal !== '') {
            iss.afterVal = String(iss.newVal);
          } else if (iss.fix === 'add_tag' && iss.val) {
            iss.afterVal = String(iss.val);
          } else if (iss.fix === 'add_dot' && iss.beforeVal && iss.beforeVal !== '(empty)') {
            iss.afterVal = iss.beforeVal.replace(/\.?$/, '.');
          } else if (iss.fix === 'clear_desc') {
            iss.afterVal = '(clear description)';
          } else if (iss.fix === 'title_case' && iss.beforeVal && iss.beforeVal !== '(empty)') {
            iss.afterVal = toTitleCase(iss.beforeVal);
          } else if (iss.fix === 'sentence_case' && iss.beforeVal && iss.beforeVal !== '(empty)') {
            iss.afterVal = iss.beforeVal.charAt(0).toUpperCase() + iss.beforeVal.slice(1);
          }
        }

        return iss;
      });
    }

    // Pulse emerald confirmation on a cell after a fix is applied
    function flashFixedCellInTable(uuid, fieldKey) {
      const cell = document.querySelector(`tr[data-uuid="${uuid}"] td[data-field-key="${fieldKey}"]`);
      if (!cell) return;
      cell.classList.remove('iris-hint-ai', 'iris-hint-rule', 'iris-cell-fixed');
      void cell.offsetWidth;
      cell.classList.add('iris-cell-fixed');
    }

    // Rebuild cell corner pips map from active audit issues
    function syncCellHintsFromIssues(allIssues) {
      window._irisCellHintsMap = new Map();
      (allIssues || []).forEach(iss => {
        if (iss.uuid && iss.fieldKey) {
          window._irisCellHintsMap.set(`${iss.uuid}|${iss.fieldKey}`, {
            engine: iss.engine || 'rule',
            title: iss.msg || iss.details || 'Audit hint'
          });
        }
      });
      renderCurrentTable();
    }

// Context resolvers for markets with Restaurant vs Retail/Grocery & Own Delivery rules (PL, CZ & LV)
    function getAuditEstablishmentType() {
      if (window._irisEstablishmentType) return window._irisEstablishmentType;
      const u = String(lastDetectedUrl || '').toLowerCase();
      if (/\/(stores|retail|supermercado|supermarket|grocery|shop|express)\//.test(u)) return 'Retail/Grocery';
      return 'Restaurant';
    }

    function toggleAuditEstablishmentType() {
      const cur = getAuditEstablishmentType();
      window._irisEstablishmentType = (cur === 'Restaurant') ? 'Retail/Grocery' : 'Restaurant';
      showToast(`Switched Establishment Type to: ${window._irisEstablishmentType}`);
      runQualityCheck();
    }

    function getAuditOwnDelivery() {
      return window._irisOwnDelivery === true;
    }

    function toggleAuditOwnDelivery() {
      window._irisOwnDelivery = !getAuditOwnDelivery();
      showToast(`Restaurant Own Delivery: ${window._irisOwnDelivery ? 'Yes' : 'No'}`);
      runQualityCheck();
    }

 // Stage 1: Fast Deterministic Market Audit (All 16 Markets: PT, UA, BG, SK, RO, PL, GH, CZ, AZ, LV, LT, EE, CY, CY-EN, KE, MT & Universal)
    function runDeterministicMarketAudit(liveData, market) {
      const rules = (liveData && liveData.marketRules) || { market };
      const products = (liveData && liveData.products) || [];
      const groups = (liveData && liveData.optionGroups) || [];
      const options = (liveData && liveData.options) || [];
      const caseId = (liveData && liveData.config && liveData.config.caseId) || (document.getElementById('caseIdInput') && document.getElementById('caseIdInput').value.trim()) || '';
      const source2 = irisLoadSource2Dataset(caseId);
      const establishmentType = getAuditEstablishmentType();
      const hasOwnDelivery = getAuditOwnDelivery();
      const out = [];
      const norm = (s) => String(s || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/\s+/g, ' ').trim();

      const drinkCatRe = /\b(bebidas|drinks|beverages|băuturi|bauturi|răcoritoare|racoritoare|içkilər|ickiler|spirtli içkilər|spirtli ickiler|alkoqolsuz|dzērieni|dzerieni|alkoholiskie dzērieni|bezalkoholiskie dzērieni|gėrimai|gerimai|alkoholiniai gėrimai|nealkoholiniai gėrimai|joogid|alkohoolsed joogid|karastusjoogid|ποτά|ποτα|ροφήματα|ροφηματα|αλκοολούχα|αλκοολουχα|αναψυκτικά|αναψυκτικα|напої|алкоголь|безалкогольні|напитки|безалкохолни|алкохолни|nápoje|napoje|nealko|nealkoholické|alkoholické|alkohole|napoje bezalkoholowe|napoje alkoholowe|cervejas|vinhos|sumos|águas|refrigerantes|cafetaria|vinho|beer|wine|alcohol|bere|vin|pivə|pive|şərab|serab|alus|vīns|vins|vynas|sultys|vanduo|õlu|olu|vein|μπύρα|μπυρα|κρασί|κρασι|пиво|вино|бира|pivo|víno|piwo|wino)\b/i;
      const nonMainRe = /\b(bebidas|drinks|beverages|sobremesas|desserts|molhos|sauces|acompanhamentos|sides|extras|add-ons|adicionais|sumo|água|agua|refrigerante|coca|pepsi|fanta|sprite|cerveja|vinho|café|cafe|juice|water|soda|tea|coffee|ice cream|cake|ποτά|ποτα|ροφήματα|ροφηματα|επιδόρπια|επιδορπια|γλυκά|γλυκα|σάλτσες|σαλτσες|συνοδευτικά|συνοδευτικα|έξτρα|εξτρα|χυμός|χυμος|νερό|νερο|τσάι|τσαι|καφές|καφες|μπύρα|μπυρα|κρασί|κρασι|παγωτό|παγωτο|κέικ|κεικ|σάλτσα|σαλτσα|πατάτες|πατατες|joogid|magustoidud|kastmed|lisandid|mahl|vesi|tee|kohv|õlu|olu|vein|jäätis|jaatis|kook|kaste|kartulid|gėrimai|gerimai|desertai|saldumynai|padažai|padazai|garnyrai|priedai|sultys|vanduo|arbata|kava|alus|vynas|ledai|pyragas|tortas|padažas|bulvytės|dzērieni|dzerieni|deserti|saldumi|mērces|merces|piedevas|ekstras|sula|ūdens|udens|tēja|teja|kafija|vīns|saldējums|kūka|mērce|kartupeļi|içkilər|ickiler|desertlər|desertler|şirniyyat|sirniyyat|souslar|qarnirlər|qarnirler|əlavələr|elaveler|su|çay|cay|qəhvə|qehve|şirə|sire|pivə|pive|şərab|serab|sous|kartof|băuturi|bauturi|deserturi|sosuri|garnituri|extra|adaos|suc|apă|apa|bere|vin|cafea|sos|cartofi|напої|десерти|соуси|гарніри|додатки|сік|вода|лимонад|чай|кава|пиво|вино|морозиво|торт|чізкейк|соус|кетчуп|майонез|напитки|десерти|сосове|гарнитури|добавки|екстри|сок|кафе|бира|сладолед|сос|nápoje|napoje|dezerty|omáčky|přílohy|prilohy|přídavky|džús|voda|limonáda|čaj|káva|pivo|víno|zmrzlina|koláč|torta|desery|sosy|dodatki|sok|woda|herbata|kawa|piwo|wino|lody|ciasto|sos|frytki)\b/i;
      const alcoRe = /\b(alcohol|alcoholic|álcool|alcool|cerveja|vinho|vodka|whisky|whiskey|gin|rum|brandy|tequila|liquor|cider|licor|sangria|espumante|champagne|beer|wine|bere|vin|vodcă|rom|lichior|șampanie|prosecco|pălincă|țuică|pivə|pive|şərab|serab|araq|konyak|spirtli|alkoqollu|şampan|sampan|likör|likor|alus|vīns|vins|degvīns|viskijs|džins|rums|sidrs|šampanietis|alkoholisk|vynas|degtinė|degtine|viskis|džinas|romas|sidras|šampanas|likeris|alkoholinis|alkoholiniai|õlu|olu|vein|viin|viski|džinn|rumm|siider|šampanja|liköör|alkohol|alkohoolne|μπύρα|μπυρα|κρασί|κρασι|βότκα|βοτκα|ουίσκι|ουισκι|τζιν|ρούμι|ρουμι|ούζο|ουζο|ζιβανία|ζιβανια|αλκοόλ|αλκοολ|вино|пиво|горілка|алкоголь|бира|алкохол|уиски|водка|джин|ром|pivo|víno|alkohol|slivovica|borovička|becherovka|fernet|piwo|wino|wódka|wodka|likier|szampan|%)\b/i;
      const alcoFreeRe = /\b(0%|0\.0%|sem álcool|sem alcool|fără alcool|fara alcool|alcohol-free|non-alcoholic|alkoqolsuz|bezalkoholisk[as]|nealkoholinis|nealkoholiniai|nealkoholinė|nealkoholine|alkoholivaba|χωρίς αλκοόλ|χωρις αλκοολ|άνευ αλκοόλ|безалкогольн|безалкохолн|б\/а|nealko|nealkoholické|nealkoholický|birell|bezalkoholow[ey]|0\.0)\b/i;
      const ageGateRe = /(17\+|18\+|20\+|вік|підтверд|потвърждение|възраст|overenie\s*veku|ověření\s*věku|overeni\s*veku|verificare\s*v[aâ]rst[aă]|yaş\s*yoxlan|yas\s*yoxlan|vecuma\s*pārbaud|vecuma\s*parbaud|amžiaus\s*patvirtin|amziaus\s*patvirtin|vanuse\s*kontroll|επιβεβαίωση\s*ηλικίας|ηλικίας|age\s*verification)/i;

      // Common Cyrillic transliterations of international drinks that must remain in Latin script (UA & BG)
      const latinDrinkBrands = [
        [/кока[\s-]?кола/gi, 'Coca-Cola'],
        [/пепсі[\s-]?кола|пепсі|пепси[\s-]?кола|пепси/gi, 'Pepsi'],
        [/фанта/gi, 'Fanta'],
        [/спрайт/gi, 'Sprite'],
        [/швепс/gi, 'Schweppes'],
        [/ред\s?бул{1,2}/gi, 'Red Bull'],
        [/монстр|монстър/gi, 'Monster'],
        [/бонаква/gi, 'BonAqua'],
        [/боржомі|боржоми/gi, 'Borjomi'],
        [/хайнекен/gi, 'Heineken'],
        [/стелла\s?артуа|стела\s?артуа/gi, 'Stella Artois'],
        [/корона/gi, 'Corona'],
        [/джак\s?даниелс|джек\s?деніелс/gi, "Jack Daniel's"],
        [/джеймсън|джемесон/gi, 'Jameson'],
        [/апероль/gi, 'Aperol'],
        [/йегермейстер|єгермейстер/gi, 'Jägermeister'],
        [/бейлис/gi, 'Baileys'],
        [/мартини/gi, 'Martini'],
        [/кампари/gi, 'Campari'],
        [/абсолют/gi, 'Absolut'],
        [/финландия/gi, 'Finlandia']
      ];

      // Proper-noun drink brands / acronyms preserved during Latin sentence-case checks (SK, PL, CZ, LT, EE)
      const allowedCapitalizedBrands = new Set([
        'coca-cola', 'pepsi', 'fanta', 'sprite', 'schweppes', 'red', 'bull', 'monster', 'burn', 'tiger',
        'kofola', 'vinea', 'birell', 'rajec', 'budiš', 'mattoni', 'heineken', 'corona', 'tymbark',
        'żywiec', 'cisowianka', 'nałęczowianka', 'muszynianka', 'lech', 'tyskie', 'żubr', 'okocim', 'warka',
        'jameson', 'jack', "daniel's", 'aperol', 'baileys', 'martini', 'campari', 'absolut',
        'finlandia', 'zlatý', 'bažant', 'šariš', 'urpiner', 'plzeň', 'pilsner', 'urquell', 'radler',
        'staropramen', 'gambrinus', 'kozel', 'budvar', 'budweiser', 'becherovka', 'fernet', 'stock', 'kinley',
        'vytautas', 'akvilė', 'neptūnas', 'švyturys', 'kalnapilis', 'utenos', 'volfas', 'engelman', 'gubernija', 'selita',
        'a.', 'le', 'coq', 'saku', 'värska', 'aura', 'limonaad', 'kelluke'
      ]);

      // Helper for PL bottle deposit calculation (0.50 zl for PET/cans, 1.00 zl for reusable glass)
      const detectPlDepositAmount = (text) => {
        if (!/\b(kaucj|deposit|zwrotna|butelka\s+zwrotna|bottle_deposit)\b/i.test(text)) return 0;
        if (/\b(szkł|szklan|zwrotna|glass)\b/i.test(text)) return 1.00;
        return 0.50;
      };

      // Helper for LV, LT, EE & MT multipack unit count detection (e.g. "4-pack", "6 pack", "6 vnt.", "6 tk.", "4x0.5l", "6x330ml")
      const detectMultipackCount = (text) => {
        const m = String(text || '').match(/\b(\d+)\s*(?:-\s*pack|pack|vnt\.?|tk\.?|x\s*\d+(?:[.,]\d+)?\s*(?:ml|l|cl))\b/i);
        if (m) {
          const n = parseInt(m[1], 10);
          if (n > 1 && n <= 48) return n;
        }
        return 1;
      };

      // 0. Category Emoji Check (CZ: ALL category names must have a relevant emoji at the very end)
      if (rules.requireCategoryEmojiAtEnd && products.length > 0) {
        const seenCats = new Set();
        const endsWithEmojiRe = /(?:\p{Extended_Pictographic}|\uFE0F|\u200D)\s*$/u;
        products.forEach(p => {
          const cat = String(p.category || '').trim();
          if (!cat || cat === 'General' || seenCats.has(cat)) return;
          seenCats.add(cat);
          if (!endsWithEmojiRe.test(cat)) {
            out.push({
              engine: 'rule', severity: 'medium', type: 'Category Missing Emoji',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'category',
              item: `Category: ${cat}`,
              beforeVal: cat, afterVal: `${cat} 🍽️`,
              msg: `Category "${cat}" must end with a relevant emoji (e.g. "Hlavní chody 🍛", "Nápoje 🥤").`,
              fix: 'manual'
            });
          }
        });
      }

      // 0b. LV Option Group Friendly Tone ("Izvēlies..." instead of formal plural "Izvēlieties...")
      if (rules.requireFriendlyOgToneLv && groups.length > 0) {
        groups.forEach(g => {
          const gName = String(g.group_name_market || '').trim();
          if (/\bIzvēlieties\b/i.test(gName)) {
            const friendly = gName.replace(/\bIzvēlieties\b/g, 'Izvēlies').replace(/\bizvēlieties\b/g, 'izvēlies');
            out.push({
              engine: 'rule', severity: 'medium', type: 'LV Friendly OG Tone',
              uuid: g.group_uuid, sheet: '2_OptionGroups', fieldKey: 'group_name_market',
              item: gName, beforeVal: gName, afterVal: friendly,
              msg: `Option Group names in Latvia should address the customer informally (e.g. "Izvēlies..." instead of "Izvēlieties...").`,
              fix: 'edit_cell', newVal: friendly
            });
          }
        });
      }

      // 1. SOURCE 1 Duplicate Check (exact same dish/drink name in Source 1)
      if (rules.checkSource1Duplicates) {
        const s1Counts = new Map();
        products.forEach(p => {
          const k = norm(p.name_market || p.name_en);
          if (!k) return;
          s1Counts.set(k, (s1Counts.get(k) || 0) + 1);
        });
        const flaggedS1Dups = new Set();
        products.forEach(p => {
          const name = p.name_market || p.name_en || '';
          const k = norm(name);
          if (k && (s1Counts.get(k) || 0) > 1 && !flaggedS1Dups.has(k)) {
            flaggedS1Dups.add(k);
            out.push({
              engine: 'rule', severity: 'medium', type: 'Duplicate (Source 1)',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
              item: name,
              msg: `Exact item name "${name}" appears ${s1Counts.get(k)} times in Source 1.`,
              fix: 'manual'
            });
          }
        });
      }

      // 2. SOURCE 2 vs SOURCE 1 (Missing items, duplicates, base prices, deposits, packaging OGs, numbering, nutrition, soda split, tags)
      const s2ByNorm = new Map();
      const s2ByNormNoNum = new Map();
      if (source2.length > 0) {
        const s2Counts = new Map();
        source2.forEach(s2 => {
          const rawN = String(s2.name || s2.dish_name || s2.title || '').trim();
          const k = norm(rawN);
          if (!k) return;
          s2Counts.set(k, (s2Counts.get(k) || 0) + 1);
          if (!s2ByNorm.has(k)) s2ByNorm.set(k, s2);
          const kNoNum = norm(rawN.replace(/^\d+[.)]\s+/, ''));
          if (kNoNum && !s2ByNormNoNum.has(kNoNum)) s2ByNormNoNum.set(kNoNum, s2);
        });

        s2Counts.forEach((cnt, k) => {
          if (cnt > 1) {
            const sample = s2ByNorm.get(k);
            out.push({
              engine: 'rule', severity: 'medium', type: 'Duplicate (Source 2)',
              item: sample.name || k,
              msg: `Exact dish name "${sample.name || k}" appears ${cnt} times in raw Source 2.`,
              fix: 'manual'
            });
          }
        });

        const s1NormSet = new Set(products.map(p => norm(p.name_market || p.name_en)));
        const s1NormNoNumSet = new Set(products.map(p => norm(String(p.name_market || p.name_en || '').replace(/^\d+[.)]\s+/, ''))));
        s2ByNorm.forEach((s2, k) => {
          const s2Name = s2.name || s2.dish_name || s2.title || k;
          const kNoNum = norm(String(s2Name).replace(/^\d+[.)]\s+/, ''));
          const isGenericSodaSplit = rules.requireGenericSodaSplit && k === 'soda' &&
            s1NormSet.has('cocacola') && s1NormSet.has('fanta') && s1NormSet.has('sprite');
          const isProhibited = (rules.prohibitedKeywords || []).some(kw => k.includes(kw)) ||
                               (rules.prohibitedAlcoGlassKeywords || []).some(kw => k.includes(kw)) ||
                               (rules.forbidEnergyDrinks && (rules.energyDrinkKeywords || []).some(kw => k.includes(kw))) ||
                               (rules.forbidAlcohol && alcoRe.test(k) && !alcoFreeRe.test(k));
          if (!isGenericSodaSplit && !isProhibited && !s1NormSet.has(k) && !s1NormNoNumSet.has(kNoNum)) {
            out.push({
              engine: 'rule', severity: 'high', type: 'Missing Item',
              item: s2Name,
              msg: `Present in raw Source 2 (${s2.price || '0'}) but missing in Source 1.`,
              fix: 'manual'
            });
          }
        });

        products.forEach(p => {
          const pName = String(p.name_market || p.name_en || '').trim();
          const pNorm = norm(pName);
          const pNormNoNum = norm(pName.replace(/^\d+[.)]\s+/, ''));
          const s2 = s2ByNorm.get(pNorm) || s2ByNormNoNum.get(pNormNoNum);
          if (!s2) return;

          const s2RawName = String(s2.name || s2.dish_name || s2.title || '').trim();
          const s2Desc = String(s2.desc || s2.description || '').trim();
          const s2OptsStr = JSON.stringify(s2.options || '');
          const s2FullText = `${s2RawName} ${s2Desc} ${s2.cat || ''} ${s2OptsStr}`;

          // Preserve dish numbering from Source 2
          if (rules.preserveSource2Numbering) {
            const numMatch = s2RawName.match(/^(\d+)[.)]\s+/);
            if (numMatch && !new RegExp(`^${numMatch[1]}[.)\\s]`).test(pName)) {
              const fixedNumName = `${numMatch[1]}. ${pName}`;
              out.push({
                engine: 'rule', severity: 'medium', type: 'Missing Dish Number',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
                item: pName, beforeVal: pName, afterVal: fixedNumName,
                msg: `Dish is numbered "${numMatch[1]}." in Source 2 — keep the number in Source 1.`,
                fix: 'edit_cell', newVal: fixedNumName
              });
            }
          }

          // Base price & bottle deposit math check
          const s2Price = parseFloat(String(s2.price || '0').replace(',', '.'));
          const s1Price = parseFloat(String(p.price || '0').replace(',', '.'));
          const bgnRate = rules.bgnToEurRate || 0;
          const s2InEur = bgnRate > 0 ? Number((s2Price / bgnRate).toFixed(2)) : s2Price;
          const matchesDirect = Math.abs(s2Price - s1Price) <= 0.01;
          const matchesConvertedEur = bgnRate > 0 && Math.abs(s2InEur - s1Price) <= 0.02;
          const depAmt = rules.depositAmount || 0.15;
          const s2HasDepositMention = /\b(užstat|uzstat|pant|pandipakend|deposit|dep\.|kaucj|zaloh)\b/i.test(s2FullText) || String(p.tags || '').toLowerCase().includes('bottle_deposit');

          if ((rules.lvDepositMathRule || rules.mtDepositMathRule || ((rules.ltDepositMathRule || rules.eeDepositMathRule) && s2HasDepositMention)) && s2Price > 0) {
            const packCount = detectMultipackCount(`${pName} ${s2RawName} ${s2Desc}`);
            const expectedPackPrice = packCount > 1
              ? Number((s2Price + (packCount - 1) * depAmt).toFixed(2))
              : Number(s2Price.toFixed(2));
            if (Math.abs(s1Price - expectedPackPrice) > 0.015) {
              out.push({
                engine: 'rule', severity: 'high',
                type: packCount > 1 ? `${market} Multipack (${packCount}-pack) Deposit Math` : `${market} Single Drink Base Price`,
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'price',
                item: pName,
                beforeVal: String(p.price), afterVal: expectedPackPrice.toFixed(2),
                msg: packCount > 1
                  ? `Multipack (${packCount} containers) requires base price (${s2Price.toFixed(2)}) + (${packCount}-1) × ${depAmt.toFixed(2)} = ${expectedPackPrice.toFixed(2)} EUR.`
                  : `Single drink price (${p.price}) must display pure base price (${expectedPackPrice.toFixed(2)} EUR) without deposit.`,
                fix: 'edit_cell', newVal: expectedPackPrice.toFixed(2)
              });
            }
          } else if (rules.depositInPriceAndNoteFromSource2) {
            const plDep = detectPlDepositAmount(s2FullText);
            const expectedPlPrice = Number((s2Price + plDep).toFixed(2));
            if (s2Price > 0 && Math.abs(s1Price - expectedPlPrice) > 0.015) {
              out.push({
                engine: 'rule', severity: 'high', type: plDep > 0 ? 'PL Price + Deposit Math' : 'Base Price',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'price',
                item: pName,
                beforeVal: String(p.price), afterVal: expectedPlPrice.toFixed(2),
                msg: plDep > 0
                  ? `Poland requires base price (${s2Price.toFixed(2)}) + ${plDep.toFixed(2)} zł deposit = ${expectedPlPrice.toFixed(2)}.`
                  : `Base price mismatch: Source 1 has ${p.price}, Source 2 base price is ${s2Price}.`,
                fix: 'edit_cell', newVal: expectedPlPrice.toFixed(2)
              });
            }
          } else if (rules.forbidDepositInPrice && s2Price > 0 && Math.abs((s1Price - s2Price) - depAmt) <= 0.015) {
            out.push({
              engine: 'rule', severity: 'high', type: 'Deposit Included in Price',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'price',
              item: pName,
              beforeVal: String(p.price), afterVal: String(s2Price),
              msg: `Selling price (${p.price}) includes the ${depAmt} bottle deposit — price must exclude the deposit.`,
              fix: 'edit_cell', newVal: String(s2Price)
            });
          } else if (s2Price > 0 && !matchesDirect && !matchesConvertedEur) {
            const suggestedEur = (bgnRate > 0 && s2Price > s1Price * 1.6) ? String(s2InEur) : String(s2Price);
            out.push({
              engine: 'rule', severity: 'high', type: 'Base Price',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'price',
              item: pName,
              beforeVal: String(p.price), afterVal: suggestedEur,
              msg: `Base price mismatch: Source 1 has ${p.price}, Source 2 base price is ${s2Price}${bgnRate > 0 ? ` (~${s2InEur} EUR)` : ''}.`,
              fix: 'edit_cell', newVal: suggestedEur
            });
          }

          // LV: Nutritional info present in Source 2 must also be present in Source 1
          const s1Desc = String(p.description_market || '').trim();
          if (rules.requireNutritionFromSource2 && /\b(kcal|uzturvērtība|olbaltumvielas|ogļhidrāti|tauki|nutritional)\b/i.test(s2Desc)) {
            if (!/\b(kcal|uzturvērtība|olbaltumvielas|ogļhidrāti|tauki|nutritional)\b/i.test(s1Desc)) {
              out.push({
                engine: 'rule', severity: 'medium', type: 'Missing Nutritional Info',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
                item: pName,
                beforeVal: s1Desc || '(empty)', afterVal: 'Include nutritional info from Source 2',
                msg: `Nutritional information present in Source 2 is missing from Source 1 description.`,
                fix: 'manual'
              });
            }
          }

          // RO, LT & EE: Packaging fee mentioned in Source 2 must be a mandatory Option Group (not baked into base price)
          if (rules.checkPackagingOgFromSource2 && /\b(ambalaj|taxa\s+ambalaj|packaging\s+fee|pakuot[ėe]|pakuot[ėe]s\s+mokestis|pakavimo\s+mokestis|pakend|pakenditasu|karbitasu)\b/i.test(`${s2Desc} ${s2OptsStr}`)) {
            if (!/\b(ambalaj|packaging|pakuot|pakend)\b/i.test(String(p.option_groups || ''))) {
              out.push({
                engine: 'rule', severity: 'high', type: 'Missing Packaging OG',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'option_groups',
                item: pName,
                beforeVal: p.option_groups || '(none)',
                afterVal: market === 'EE' ? 'Pakenditasu (Mandatory OG)' : (market === 'LT' ? 'Pakuotės mokestis (Mandatory OG)' : 'Ambalaj (Mandatory OG)'),
                msg: `Source 2 mentions a packaging fee — verify a mandatory Option Group with the packaging price is attached (not included in base price).`,
                fix: 'manual'
              });
            }
          }

          // generated_description check
          const tagsLow = String(p.tags || '').toLowerCase();
          const s2WasMissingOrRepeated = !s2Desc || (rules.checkGeneratedDescOnRepeatedS2 && norm(s2Desc) === norm(s2RawName));
          if (rules.checkGeneratedDescTag && s2WasMissingOrRepeated && s1Desc.length > 10 && norm(s1Desc) !== norm(pName) && !tagsLow.includes('generated_description')) {
            out.push({
              engine: 'rule', severity: 'medium', type: 'Tag',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
              item: pName,
              beforeVal: p.tags || '(none)', afterVal: 'generated_description',
              msg: `Description was missing in Source 2 and created in Source 1 — add "generated_description" tag.`,
              fix: 'add_tag', val: 'generated_description'
            });
          }

          // Explicit-only tags validation (halal, lactose-free, gluten-free, children, bottle_deposit)
          const s2Text = norm(`${s2RawName} ${s2Desc} ${s2.cat || ''}`);
          const explicitMap = {
            'halal': /\b(halal|халал|халяль)\b/i,
            'lactose-free': /\b(sem lactose|fara lactoza|bez laktozy|laktozasiz|bez laktozes|be laktozes|laktoosivaba|χωρίς λακτόζη|lactose[- ]?free|без лактози|без лактоза)\b/i,
            'gluten-free': /\b(sem gl[uú]ten|fara gluten|bez glutenu|qlutensiz|bez glutena|be glitimo|gluteenivaba|χωρίς γλουτένη|gluten[- ]?free|без глютену|без глутен|bez lepku)\b/i,
            'children': /\b(infantil|crian[cç]a|pentru copii|meniu copii|menu dla dzieci|dla dzieci|kids menu|for children|for kids|usaq menyusu|usaqlar ucun|bernu edienkarte|berniem|vaiku meniu|vaikams|lastemenuu|lastele|παιδικό|παιδικο|kids|children|дитяч|детско меню|за деца|detske menu|pre deti|detske)\b/i,
            'bottle_deposit': /\b(tara|dep[oó]sito|garantie|sgr|returo|kaucj|zwrotna|deposit|zaloha|vratna|depozit|uzstat|pant|pandipakend|застава|депозит)\b/i
          };
          (rules.explicitOnlyTags || []).forEach(tag => {
            const rx = explicitMap[tag];
            if (!rx) return;
            const inS2 = rx.test(s2Text);
            const inS1 = tagsLow.includes(tag);
            if (inS1 && !inS2) {
              out.push({
                engine: 'rule', severity: 'high', type: 'Explicit Tag',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
                item: pName,
                beforeVal: p.tags, afterVal: `Remove "${tag}"`,
                msg: `Tag "${tag}" must ONLY be applied when explicitly stated in Source 2.`,
                fix: 'remove_tag', val: tag
              });
            } else if (!inS1 && inS2) {
              out.push({
                engine: 'rule', severity: 'medium', type: 'Explicit Tag',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
                item: pName,
                beforeVal: p.tags || '(none)', afterVal: tag,
                msg: `Source 2 explicitly mentions "${tag}" — add "${tag}" tag.`,
                fix: 'add_tag', val: tag
              });
            }
          });
        });
      }

      // 3. PT Mandatory Bag Fee Item ("Taxa regulatória sobre saco")
      if (rules.bagFeeItem && rules.bagFeeItem.required) {
        const bagItem = products.find(p => String(p.name_market || '').trim() === rules.bagFeeItem.exactName);
        const s2Bag = source2.find(s => /\b(saco|bag|taxa.*saco)\b/i.test(String(s.name || '')));
        const expectedPrice = (s2Bag && parseFloat(s2Bag.price) > 0) ? String(parseFloat(s2Bag.price)) : rules.bagFeeItem.defaultPrice;

        if (!bagItem) {
          out.push({
            engine: 'rule', severity: 'high', type: 'PT Packaging Fee',
            item: rules.bagFeeItem.exactName,
            beforeVal: '(Missing)', afterVal: `${rules.bagFeeItem.exactName} (${expectedPrice})`,
            msg: `Mandatory item "${rules.bagFeeItem.exactName}" (${expectedPrice}) is missing from Source 1.`,
            fix: 'create_bag_fee_pt', newVal: expectedPrice
          });
        } else if (Math.abs(parseFloat(bagItem.price || '0') - parseFloat(expectedPrice)) > 0.009) {
          out.push({
            engine: 'rule', severity: 'high', type: 'PT Packaging Fee',
            uuid: bagItem.product_uuid, sheet: 'Product_List', fieldKey: 'price',
            item: bagItem.name_market,
            beforeVal: String(bagItem.price), afterVal: expectedPrice,
            msg: `"${rules.bagFeeItem.exactName}" price should be ${expectedPrice}.`,
            fix: 'edit_cell', newVal: expectedPrice
          });
        }
      }

      // 4. PT Single-Use Packaging ("Embalagem de Utilização Única") 1-1-1 structure & exclusions
      if (rules.singleUsePackaging) {
        const pkgGroup = groups.find(g => norm(g.group_name_market) === norm(rules.singleUsePackaging.exactGroupName));
        if (pkgGroup) {
          if (Number(pkgGroup.min) !== 1 || Number(pkgGroup.max_total) !== 1 || Number(pkgGroup.each_max) !== 1) {
            out.push({
              engine: 'rule', severity: 'high', type: 'Packaging 1-1-1',
              uuid: pkgGroup.group_uuid, sheet: '2_OptionGroups', fieldKey: 'min',
              item: pkgGroup.group_name_market,
              beforeVal: `Min:${pkgGroup.min}, Max:${pkgGroup.max_total}, Each:${pkgGroup.each_max}`,
              afterVal: 'Min:1, Max:1, Each:1',
              msg: `"${pkgGroup.group_name_market}" must be configured with a 1-1-1 structure (Min: 1, Max: 1, Each: 1).`,
              fix: 'manual'
            });
          }
          products.forEach(p => {
            const hasPkg = String(p.option_groups || '').toLowerCase().includes(norm(rules.singleUsePackaging.exactGroupName));
            const isExcluded = nonMainRe.test(`${p.category || ''} ${p.name_market || ''}`);
            if (hasPkg && isExcluded) {
              out.push({
                engine: 'rule', severity: 'high', type: 'Packaging Exclusion',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'option_groups',
                item: p.name_market || p.name_en,
                beforeVal: p.option_groups, afterVal: 'Remove packaging OG',
                msg: `"${rules.singleUsePackaging.exactGroupName}" must NOT be attached to beverages, sauces, or pre-packaged items.`,
                fix: 'manual'
              });
            }
          });
        }
      }

      // 5. CZ Default Drinks OG & Default Sides OG (Counter 1-20-20 + 1st opt-out option at 0)
      if (rules.requireDefaultDrinksAndSidesOg && products.length > 0) {
        const hasNonAlcoDrinks = products.some(p => drinkCatRe.test(p.category || '') && !alcoRe.test(`${p.name_market || ''} ${p.category || ''}`));
        const hasSideDishes = products.some(p => /\b(přílohy|prilohy|sides)\b/i.test(p.category || ''));

        const inspectDefaultOg = (groupObj, label, optOutName, targetItems) => {
          if (!groupObj) {
            if (targetItems.length > 0) {
              out.push({
                engine: 'rule', severity: 'high', type: `CZ Missing ${label}`,
                item: `${label} (${targetItems.length} dishes)`,
                beforeVal: '(Missing)', afterVal: `${label} (Counter 1-20-20, 1st: "${optOutName}" = 0)`,
                msg: `Mandatory "${label}" Option Group is missing from the menu.`,
                fix: 'manual'
              });
            }
            return;
          }
          if (String(groupObj.type || '').toLowerCase() !== 'counter' || Number(groupObj.min) !== 1 || Number(groupObj.max_total) !== 20 || Number(groupObj.each_max) !== 20) {
            out.push({
              engine: 'rule', severity: 'high', type: `CZ ${label} Limits`,
              uuid: groupObj.group_uuid, sheet: '2_OptionGroups', fieldKey: 'min',
              item: groupObj.group_name_market,
              beforeVal: `${groupObj.type} (${groupObj.min}-${groupObj.max_total}-${groupObj.each_max})`,
              afterVal: 'counter (Min: 1, Max: 20, Each: 20)',
              msg: `"${groupObj.group_name_market}" must be a Counter OG with Min: 1, Max: 20, Each: 20.`,
              fix: 'manual'
            });
          }
          const linkedOpts = options.filter(o =>
            (o._internal_linked_grps && o._internal_linked_grps.includes(groupObj.group_uuid)) ||
            (o.linked_groups && o.linked_groups.some(lg => norm(lg) === norm(groupObj.group_name_market)))
          );
          const firstOpt = linkedOpts[0];
          const firstOptName = firstOpt ? String(firstOpt.option_name_market || firstOpt.option_name_en || '').trim() : ((groupObj.linked_options || [])[0] || '');
          const firstOptPrice = firstOpt ? parseFloat(String(firstOpt.price_mod || '0').replace(',', '.')) : 0;
          if (!firstOptName || norm(firstOptName) !== norm(optOutName) || firstOptPrice !== 0) {
            out.push({
              engine: 'rule', severity: 'high', type: `CZ ${label} 1st Option`,
              uuid: groupObj.group_uuid, sheet: '2_OptionGroups', fieldKey: 'linked_options',
              item: groupObj.group_name_market,
              beforeVal: firstOptName ? `${firstOptName} (${firstOptPrice})` : '(empty)',
              afterVal: `${optOutName} (0)`,
              msg: `1st option in "${groupObj.group_name_market}" must be "${optOutName}" with price 0.`,
              fix: 'manual'
            });
          }
          targetItems.forEach(p => {
            const pOgs = norm(p.option_groups || '');
            if (!pOgs.includes(norm(groupObj.group_name_market))) {
              out.push({
                engine: 'rule', severity: 'high', type: `Missing ${label}`,
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'option_groups',
                item: p.name_market || p.name_en,
                beforeVal: p.option_groups || '(none)', afterVal: groupObj.group_name_market,
                msg: `"${p.name_market || p.name_en}" is missing mandatory "${groupObj.group_name_market}".`,
                fix: 'manual'
              });
            }
          });
        };

        const mainDishes = products.filter(p => !nonMainRe.test(p.category || '') && !/\b(polévk|polevk|soup|předkrm|predkrm|starter|snídan|snidan|breakfast|promo|akce)\b/i.test(p.category || ''));
        const sideDishes = products.filter(p => /\b(přílohy|prilohy|sides)\b/i.test(p.category || ''));

        if (hasNonAlcoDrinks) {
          const defaultDrinksGroup = groups.find(g => {
            const gText = norm(`${g.group_name_market || ''} ${g.group_name_en || ''} ${(g.linked_options || []).join(' ')}`);
            return gText.includes('no additional drink') || /\b(nápoje|napoje|drinks)\b/.test(gText);
          });
          inspectDefaultOg(defaultDrinksGroup, 'Default Drinks OG', 'No Additional Drinks', [...mainDishes, ...sideDishes]);
        }
        if (hasSideDishes) {
          const defaultSidesGroup = groups.find(g => {
            const gText = norm(`${g.group_name_market || ''} ${g.group_name_en || ''} ${(g.linked_options || []).join(' ')}`);
            return gText.includes('no additional side') || /\b(přílohy|prilohy|sides)\b/.test(gText);
          });
          inspectDefaultOg(defaultSidesGroup, 'Default Sides OG', 'No Additional Side Dish', mainDishes);
        }
      }

      // 5b. CY & CY-EN Coffee OGs (White vs Black Coffee Milk/Preference & Sugar OGs)
      if (rules.checkCyprusCoffeeOgs && products.length > 0) {
        const coffeeIncludeRe = /\b(coffee|espresso|americano|cappuccino|latte|flat\s*white|cortado|macchiato|mocha|freddo|frappe|frappé|nescafe|nescafé|filter\s*coffee|greek\s*coffee|cyprus\s*coffee|καφές|καφες|εσπρέσο|εσπρεσο|καπουτσίνο|καπουτσινο|λάτε|λατε|φρέντο|φρεντο|φραπέ|φραπε|ελληνικός|ελληνικος|κυπριακός|κυπριακος)\b/i;
        const coffeeExcludeRe = /\b(cake|tiramisu|ice\s*cream|liqueur|dessert|κέικ|κεικ|τιραμισού|παγωτό)\b/i;
        const whiteCoffeeRe = /\b(latte|flat\s*white|cappuccino|cortado|macchiato|mocha|freddo\s*cappuccino|with\s*milk|γάλα|γαλα|λάτε|λατε|καπουτσίνο|καπουτσινο|φρέντο\s*καπουτσίνο)\b/i;

        groups.forEach(g => {
          const gn = norm(g.group_name_market || g.group_name_en || '');
          if (gn === 'milk' || gn === 'sugar' || gn === 'γάλα' || gn === 'ζάχαρη') {
            if (Number(g.min) !== 1 || Number(g.max_total) !== 1) {
              out.push({
                engine: 'rule', severity: 'medium', type: `CY "${g.group_name_market}" OG Limits`,
                uuid: g.group_uuid, sheet: '2_OptionGroups', fieldKey: 'min',
                item: g.group_name_market,
                beforeVal: `Min:${g.min}, Max:${g.max_total}`, afterVal: 'Min:1, Max:1',
                msg: `"${g.group_name_market}" Option Group must be Multiselect with Min Total: 1, Max Total: 1.`,
                fix: 'manual'
              });
            }
          } else if (gn === 'milk preference' || gn === 'sugar preference') {
            if (Number(g.min) !== 0 || Number(g.max_total) !== 1) {
              out.push({
                engine: 'rule', severity: 'medium', type: `CY "${g.group_name_market}" OG Limits`,
                uuid: g.group_uuid, sheet: '2_OptionGroups', fieldKey: 'min',
                item: g.group_name_market,
                beforeVal: `Min:${g.min}, Max:${g.max_total}`, afterVal: 'Min:0, Max:1',
                msg: `"${g.group_name_market}" Option Group must be Multiselect with Min Total: 0, Max Total: 1.`,
                fix: 'manual'
              });
            }
          }
        });

        products.forEach(p => {
          const pName = String(p.name_market || p.name_en || '').trim();
          const pDesc = String(p.description_market || '').trim();
          const pCat = String(p.category || '').trim();
          const text = `${pName} ${pDesc} ${pCat}`;
          if (!coffeeIncludeRe.test(text) || coffeeExcludeRe.test(text)) return;

          const s2Match = s2ByNorm.get(norm(pName)) || s2ByNormNoNum.get(norm(pName.replace(/^\d+[.)]\s+/, '')));
          const s2HasCoffeeOgs = s2Match && Array.isArray(s2Match.options) && s2Match.options.length > 0;
          if (s2HasCoffeeOgs) return;

          const ogList = String(p.option_groups || '').split(',').map(s => norm(s)).filter(Boolean);
          const hasMilkOg = ogList.some(g => g === 'milk' || g === 'γάλα' || g === 'γαλα');
          const hasMilkPrefOg = ogList.some(g => g === 'milk preference' || g === 'επιλογή γάλακτος' || g === 'επιλογη γαλακτος');
          const hasSugarOg = ogList.some(g => g === 'sugar' || g === 'ζάχαρη' || g === 'ζαχαρη');
          const hasSugarPrefOg = ogList.some(g => g === 'sugar preference' || g === 'επιλογή ζάχαρης' || g === 'επιλογη ζαχαρης');
          const isWhiteCoffee = whiteCoffeeRe.test(`${pName} ${pDesc}`);

          if (isWhiteCoffee && hasMilkOg) {
            out.push({
              engine: 'rule', severity: 'high', type: 'CY White Coffee "Milk" OG',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'option_groups',
              item: pName,
              beforeVal: p.option_groups, afterVal: 'Remove "Milk" OG',
              msg: `Verify if the restaurant has "Milk" Option Group added to these white coffees`,
              fix: 'manual'
            });
          } else if (!isWhiteCoffee && (!hasMilkOg || !hasMilkPrefOg)) {
            out.push({
              engine: 'rule', severity: 'high', type: 'CY Black Coffee Milk OGs',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'option_groups',
              item: pName,
              beforeVal: p.option_groups || '(none)', afterVal: 'Milk, Milk Preference',
              msg: `Verify if the restaurant has "Milk" and "Milk Preference" Option Groups added to these black coffees`,
              fix: 'manual'
            });
          }

          if (!hasSugarOg || !hasSugarPrefOg) {
            out.push({
              engine: 'rule', severity: 'medium', type: 'CY Coffee Sugar OGs',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'option_groups',
              item: pName,
              beforeVal: p.option_groups || '(none)', afterVal: 'Sugar, Sugar Preference',
              msg: `Coffees in Cyprus require "Sugar" (Min:1, Max:1) and "Sugar Preference" (Min:0, Max:1) Option Groups.`,
              fix: 'manual'
            });
          }
        });
      }

      // 6. Per-Product Checks (Restrictions, Age Gates, Brands, Orthography, Quotes, Disclaimers, Formatting, Tags)
      products.forEach(p => {
        const name = String(p.name_market || '').trim();
        const desc = String(p.description_market || '').trim();
        const cat = String(p.category || '').trim();
        const rawPriceStr = String(p.price || '').trim();
        const tagsLow = String(p.tags || '').toLowerCase();
        const tagsArr = tagsLow.split(',').map(t => t.trim()).filter(Boolean);
        const ogsStr = String(p.option_groups || '');
        const combined = `${name} ${desc} ${cat}`.toLowerCase();

        // KE: Generic "Soda" must be split into 3 separate items: "Coca-Cola", "Fanta", "Sprite"
        if (rules.requireGenericSodaSplit && /^soda$/i.test(norm(name))) {
          out.push({
            engine: 'rule', severity: 'high', type: 'KE Generic Soda Split',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
            item: name,
            beforeVal: name, afterVal: 'Coca-Cola / Fanta / Sprite (3 items)',
            msg: `Generic "Soda" in Kenya MUST be split into 3 separate items: "Coca-Cola", "Fanta", and "Sprite".`,
            fix: 'manual'
          });
        }

        // Numerical-only price check (GH, AZ, LV, LT, EE, CY, KE, MT)
        if (rules.requireNumericPriceOnly && rawPriceStr && /[a-zA-Z₵€$£₼]/.test(rawPriceStr)) {
          const cleanNum = rawPriceStr.replace(/[^\d.,]/g, '').replace(',', '.');
          if (cleanNum) {
            out.push({
              engine: 'rule', severity: 'high', type: 'Non-Numeric Price',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'price',
              item: name, beforeVal: rawPriceStr, afterVal: cleanNum,
              msg: `Selling price must display ONLY the numerical base price (${cleanNum}) without currency symbols/codes.`,
              fix: 'edit_cell', newVal: cleanNum
            });
          }
        }

        // KE: Decimal values in prices (e.g. 399.50) are prohibited
        if (rules.forbidDecimalPrices && rawPriceStr) {
          const numVal = parseFloat(rawPriceStr.replace(/[^\d.,]/g, '').replace(',', '.'));
          if (!isNaN(numVal) && (Math.abs(numVal % 1) > 0.0001 || /[.,]\d+/.test(rawPriceStr))) {
            const roundedInt = String(Math.round(numVal));
            out.push({
              engine: 'rule', severity: 'high', type: 'KE Decimal Price Prohibited',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'price',
              item: name, beforeVal: rawPriceStr, afterVal: roundedInt,
              msg: `Prices with decimal values (${rawPriceStr}) are prohibited in Kenya — must be a whole integer in KES.`,
              fix: 'edit_cell', newVal: roundedInt
            });
          }
        }

        // Flag literal "DUPLICATE" left in Source 1 item names
        if (rules.flagDuplicateWordInName && /\bduplicate\b/i.test(name)) {
          const cleanDupName = name.replace(/\bduplicate\b\s*[-:]*\s*/gi, '').trim();
          out.push({
            engine: 'rule', severity: 'high', type: 'Literal "DUPLICATE" in Name',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
            item: name, beforeVal: name, afterVal: cleanDupName,
            msg: `"DUPLICATE" marker was left inside the Source 1 item name.`,
            fix: 'edit_cell', newVal: cleanDupName
          });
        }

        // Prohibited substances (PT, UA, BG, SK, RO, PL, GH, CZ, AZ, LV, LT, EE, CY, KE)
        if ((rules.prohibitedKeywords || []).some(kw => combined.includes(kw))) {
          out.push({
            engine: 'rule', severity: 'high', type: 'Restricted Item',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
            item: name,
            msg: `Prohibited product detected — must be removed from Source 1.`,
            fix: 'manual'
          });
        }

        // MT: Cannabis / THC / CBD excluded UNLESS THC < 0.2% is explicitly stated
        if (rules.allowCbdUnder02Pct && /\b(cannabis|thc|cbd|hemp|marijuana)\b/i.test(combined)) {
          const s2Match = s2ByNorm.get(norm(name)) || s2ByNormNoNum.get(norm(name.replace(/^\d+[.)]\s+/, '')));
          const fullCbdContext = `${combined} ${s2Match ? (s2Match.name || '') + ' ' + (s2Match.desc || s2Match.description || '') : ''}`;
          const validLowThc = /(?:thc\s*<\s*0[.,]2\s*%|<\s*0[.,]2\s*%\s*thc|\b0[.,][01]\d*\s*%\s*thc\b)/i.test(fullCbdContext);
          if (!validLowThc) {
            out.push({
              engine: 'rule', severity: 'high', type: 'MT Prohibited Cannabis / CBD',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
              item: name,
              msg: `Cannabis/THC/CBD products in Malta are prohibited unless THC level < 0.2% is explicitly stated.`,
              fix: 'manual'
            });
          }
        }

        // LT: Weighted items sold without weight specifications
        if (rules.forbidWeightedWithoutSpec && /\b(sveriam[ao]|pagal\s+svorį|pagal\s+svori|kaina\s+už\s+kg|\/100\s*g|\/kg|by\s+weight)\b/i.test(combined)) {
          const hasWeightSpec = /\b\d+(?:[.,]\d+)?\s*(?:g|kg|ml|cl|l|vnt|pcs)\b/i.test(`${name} ${desc}`);
          if (!hasWeightSpec) {
            out.push({
              engine: 'rule', severity: 'high', type: 'LT Weighted Item Without Spec',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
              item: name,
              msg: `Weighted items without explicit weight specifications are prohibited in Lithuania.`,
              fix: 'manual'
            });
          }
        }

        const isTobacco = tagsArr.includes('tobacco') || (rules.tobaccoKeywords || []).some(kw => combined.includes(kw));
        const isNonAlcoBeer = /\b(beer|pivə|pive|alus|õlu|olu|μπύρα|μπυρα|пиво|pivo|piwo|bere)\b/i.test(combined) && alcoFreeRe.test(combined);
        // Alcohol detection is name/category-driven. The description alone is NOT enough (it often lists
        // cooking ingredients such as "vin", "rom", "bere" in dishes) unless the category is a drink category.
        const nameCatLow = `${name} ${cat}`.toLowerCase();
        const drinkCatHint = /\b(alcohol|alcool|alkohol|alko|beer|bere|vin|wine|vino|spirit|spirits|liqueur|licor|cocktail|cocktails|bar|drinks?|bauturi|băuturi|bere|cider|whisk(?:e)?y|vodka|gin|rum|champagne|sampanie|șampanie|prosecco|lager|ale|pivo|vyn|alus|õlu|vein|viin|ποτ[αά]|κρασ[ιί]|μπ[υύ]ρα|вино|пиво)\b/i.test(cat);
        const foodNameHint = /\b(past[ae]|pappardelle|spaghetti|tagliatelle|penne|ravioli|risotto|pizza|burger|salad|salată|salata|soup|supă|supa|ciorbă|ciorba|steak|friptur[aăi]|muschi|piept|pui|chicken|beef|pork|fish|pește|peste|somon|salmon|sandwich|wrap|dessert|desert|tort|cake|prăjitur[aăi]|inghetata|înghețată|ice cream|sauce|sos)\b/i.test(name);
        const alcoByText = alcoRe.test(nameCatLow) || (drinkCatHint && alcoRe.test(combined));
        const isAlcoItem = !isTobacco && !isNonAlcoBeer && !alcoFreeRe.test(combined) &&
          (tagsArr.includes('alco') || (alcoByText && !(foodNameHint && !drinkCatHint)));
        const isEnergyDrink = (rules.energyDrinkKeywords || []).some(kw => combined.includes(kw));

        // KE: Alcohol is banned
        if (rules.forbidAlcohol && isAlcoItem) {
          out.push({
            engine: 'rule', severity: 'high', type: 'KE Prohibited Alcohol',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
            item: name,
            msg: `Alcohol is banned in Kenya — remove alcoholic item from Source 1.`,
            fix: 'manual'
          });
        }

        // LT: Energy drinks are PROHIBITED
        if (rules.forbidEnergyDrinks && isEnergyDrink) {
          out.push({
            engine: 'rule', severity: 'high', type: 'LT Prohibited Energy Drink',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
            item: name,
            msg: `Energy drinks are PROHIBITED in Lithuania — must be removed from Source 1.`,
            fix: 'manual'
          });
        }

        // LT: Alcohol License Note + Required Tags (alco, no_discounts)
        if (rules.alcoLicenseNote && isAlcoItem) {
          out.push({
            engine: 'rule', severity: 'high', type: 'LT Alcohol License Check',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
            item: name,
            msg: `Alcoholic item included in Source 1. ${rules.alcoLicenseNote}`,
            fix: 'manual'
          });
          if (rules.alcoRequiredTags) {
            const missingLtAlcoTags = rules.alcoRequiredTags.filter(t => !tagsArr.includes(t));
            if (missingLtAlcoTags.length > 0) {
              out.push({
                engine: 'rule', severity: 'high', type: 'LT Alcohol Tags',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
                item: name,
                beforeVal: p.tags || '(none)', afterVal: missingLtAlcoTags.join(', '),
                msg: `Alcoholic drinks in Lithuania require BOTH tags: "alco" and "no_discounts".`,
                fix: 'add_tag', val: missingLtAlcoTags.join(', ')
              });
            }
          }
        }

        // EE: Alcoholic items must include mandatory Estonian health & age disclaimer
        if (rules.eeAlcoDisclaimer && isAlcoItem && !desc.includes('Tegemist on alkoholiga')) {
          const allergenSplit = desc.split(/(Allergeenid\s*:|Alergeni\s*:|Allergens\s*:)/i);
          let bodyPart = allergenSplit[0].trim();
          const allergenPart = allergenSplit.length > 1 ? allergenSplit.slice(1).join('').trim() : '';
          if (bodyPart && !bodyPart.endsWith('.')) bodyPart += '.';
          const fixedEeDesc = [bodyPart, rules.eeAlcoDisclaimer, allergenPart].filter(Boolean).join(' ');
          out.push({
            engine: 'rule', severity: 'high', type: 'EE Alcohol Legal Note',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
            item: name,
            beforeVal: desc || '(empty)', afterVal: fixedEeDesc,
            msg: `Alcoholic items in Estonia must include the mandatory health & age warning in description.`,
            fix: 'edit_cell', newVal: fixedEeDesc
          });
        }

        // MT: Tobacco disclaimers (Cigarettes vs Vapes)
        if (rules.requireMaltaTobaccoDisclaimers && isTobacco) {
          const isVape = /\b(vape|vapes|e-cigarette|e-cig|iqos|glo|nicotine\s*pouch|snus)\b/i.test(combined);
          const reqDisclaimer = isVape ? rules.mtVapeDisclaimer : rules.mtCigaretteDisclaimer;
          const markerPhrase = isVape ? 'This product contains nicotine' : 'Smoking kills.';
          if (!desc.includes(markerPhrase)) {
            const allergenSplit = desc.split(/(Allergens\s*:)/i);
            let bodyPart = allergenSplit[0].trim();
            const allergenPart = allergenSplit.length > 1 ? allergenSplit.slice(1).join('').trim() : '';
            if (bodyPart && !bodyPart.endsWith('.')) bodyPart += '.';
            const fixedMtTobDesc = [bodyPart, reqDisclaimer, allergenPart].filter(Boolean).join(' ');
            out.push({
              engine: 'rule', severity: 'high', type: isVape ? 'MT Vape Legal Disclaimer' : 'MT Cigarette Legal Disclaimer',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
              item: name,
              beforeVal: desc || '(empty)', afterVal: fixedMtTobDesc,
              msg: `Mandatory Maltese/English health warning missing for ${isVape ? 'vape/nicotine product' : 'tobacco/cigarette item'}.`,
              fix: 'edit_cell', newVal: fixedMtTobDesc
            });
          }
        }

        // LV: Alcohol excluded unless Is a Retail Store = Yes; when Retail Store = Yes, requires alco + no_discounts + legal note + 18+ OG + timetable
        if (rules.alcoOnlyInRetail && isAlcoItem) {
          if (establishmentType !== 'Retail/Grocery') {
            out.push({
              engine: 'rule', severity: 'high', type: 'LV Alcohol Restriction',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
              item: name,
              msg: `Alcoholic items in Latvia must be excluded unless Is a Retail Store = Yes. ${rules.alcoRestaurantNote}`,
              fix: 'manual'
            });
          } else {
            const missingLvAlcoTags = (rules.alcoRetailRequiredTags || []).filter(t => !tagsArr.includes(t));
            if (missingLvAlcoTags.length > 0) {
              out.push({
                engine: 'rule', severity: 'high', type: 'LV Retail Alcohol Tags',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
                item: name,
                beforeVal: p.tags || '(none)', afterVal: missingLvAlcoTags.join(', '),
                msg: `Alcoholic drinks in Latvian Retail Stores require BOTH tags: "alco" and "no_discounts".`,
                fix: 'add_tag', val: missingLvAlcoTags.join(', ')
              });
            }
            if (rules.lvAlcoDisclaimer && !desc.includes('Alkoholisko dzērienu pārdošana')) {
              const allergenSplit = desc.split(/(Allergens\s*:|Alergēni\s*:)/i);
              let bodyPart = allergenSplit[0].trim();
              const allergenPart = allergenSplit.length > 1 ? allergenSplit.slice(1).join('').trim() : '';
              if (bodyPart && !bodyPart.endsWith('.')) bodyPart += '.';
              const fixedLvDesc = [bodyPart, rules.lvAlcoDisclaimer, allergenPart].filter(Boolean).join(' ');
              out.push({
                engine: 'rule', severity: 'high', type: 'LV Alcohol Legal Note',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
                item: name,
                beforeVal: desc || '(empty)', afterVal: fixedLvDesc,
                msg: `Alcoholic items in Latvia must include the mandatory ID & health disclaimer in description.`,
                fix: 'edit_cell', newVal: fixedLvDesc
              });
            }
          }
        }

        // LV: Energy drinks require "energy" tag
        if (rules.requireEnergyTag && isEnergyDrink && !tagsArr.includes('energy')) {
          out.push({
            engine: 'rule', severity: 'medium', type: 'LV Energy Tag',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
            item: name,
            beforeVal: p.tags || '(none)', afterVal: 'energy',
            msg: `Energy drinks in Latvia require the "energy" tag.`,
            fix: 'add_tag', val: 'energy'
          });
        }

        // CZ: Vapes / tobacco should NOT carry the "alco" tag
        if (market === 'CZ' && isTobacco && tagsArr.includes('alco')) {
          out.push({
            engine: 'rule', severity: 'medium', type: 'Wrong "alco" Tag on Vape/Tobacco',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
            item: name, beforeVal: p.tags, afterVal: 'Remove "alco"',
            msg: `Tobacco / vape items should use the "tobacco" tag, not "alco".`,
            fix: 'remove_tag', val: 'alco'
          });
        }

        // AZ: Non-alcoholic beer must NOT have "alco" tag, EVEN THOUGH it requires the 18+ OG
        if (rules.forbidAlcoTagOnNonAlcoBeer && isNonAlcoBeer && tagsArr.includes('alco')) {
          out.push({
            engine: 'rule', severity: 'high', type: 'AZ Non-Alco Beer No "alco" Tag',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
            item: name, beforeVal: p.tags, afterVal: 'Remove "alco"',
            msg: `Strict Azerbaijan rule: Do NOT apply the "alco" tag to non-alcoholic beer (even though it requires an 18+ OG).`,
            fix: 'remove_tag', val: 'alco'
          });
        }

        if (market === 'PL') {
          if (establishmentType === 'Restaurant') {
            if (isAlcoItem || isEnergyDrink) {
              out.push({
                engine: 'rule', severity: 'high', type: 'PL Restaurant Restriction',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
                item: name,
                msg: `${isEnergyDrink ? 'Energy drinks' : 'Alcoholic drinks'} are PROHIBITED for Restaurants in Poland (allowed only for Retail/Grocery).`,
                fix: 'manual'
              });
            }
          } else if (establishmentType === 'Retail/Grocery' && isAlcoItem && rules.retailAlcoTags) {
            const missingPlAlcoTags = rules.retailAlcoTags.filter(t => !tagsArr.includes(t));
            if (missingPlAlcoTags.length > 0) {
              out.push({
                engine: 'rule', severity: 'high', type: 'PL Retail Alcohol Tags',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
                item: name,
                beforeVal: p.tags || '(none)', afterVal: missingPlAlcoTags.join(', '),
                msg: `Alcohol in Polish Retail/Grocery menus requires BOTH tags: "alco" and "age_restriction_alcohol_pl".`,
                fix: 'add_tag', val: missingPlAlcoTags.join(', ')
              });
            }
          }
        }

        // UA, BG, SK, RO, EE & CZ (Restaurant): Prohibited alcohol cocktails, shots & small portions
        if ((rules.prohibitedAlcoGlassKeywords || []).some(kw => combined.includes(kw))) {
          if (market !== 'CZ' || establishmentType === 'Restaurant') {
            out.push({
              engine: 'rule', severity: 'high', type: 'Prohibited Alco (Cocktail/Shot/Glass)',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
              item: name,
              msg: `Prohibited alcoholic drink format (shot / 4cl / cocktail / by-the-glass) in ${market} — must be removed.`,
              fix: 'manual'
            });
          }
        }

        const maxAlcoMl = rules.maxAlcoholPortionMlWithoutBottle || (rules.maxAlcoholPortionMlInRestaurant && establishmentType === 'Restaurant' ? rules.maxAlcoholPortionMlInRestaurant : 0);
        if (maxAlcoMl > 0 && isAlcoItem) {
          const isBottle = /\b(бутилка|bottle|бут\.|fľaša|flasa|celá fľaša|láhev|lahev|celá láhev|pudel)\b/i.test(combined);
          const volMatch = combined.match(/(\d+(?:[.,]\d+)?)\s*(ml|мл|cl|l|л)(?![а-яА-Яa-zA-Z])/i);
          if (!isBottle && volMatch) {
            const num = parseFloat(volMatch[1].replace(',', '.'));
            const unit = volMatch[2].toLowerCase();
            const ml = (unit === 'l' || unit === 'л') ? num * 1000 : (unit === 'cl' ? num * 10 : num);
            if (ml > 0 && ml <= maxAlcoMl) {
              out.push({
                engine: 'rule', severity: 'high', type: 'Prohibited Small Alco Portion',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
                item: name,
                msg: `Alcoholic drinks in portions of ${maxAlcoMl}ml (${maxAlcoMl / 10}cl) or less (${ml}ml) are prohibited unless sold as a whole bottle.`,
                fix: 'manual'
              });
            }
          }
        }

        // Pizza > 40cm (or > 42cm for PL/LT; CZ requires "bulky" tag; LV, CY & MT respect Has Restaurant-Own Delivery)
        if (/\bpizza\b|піца|пица|pica|pitsa|πίτσα|πιτσα/i.test(combined)) {
          const sz = combined.match(/(\d+)\s*(?:cm|см|εκ\.?)/i);
          const maxCm = rules.maxPizzaSizeCm || 40;
          if (sz) {
            const cmVal = parseInt(sz[1], 10);
            if (cmVal > maxCm) {
              if (rules.pizzaOver40Action === 'bulky_tag') {
                if (!tagsArr.includes('bulky')) {
                  out.push({
                    engine: 'rule', severity: 'high', type: 'CZ Large Pizza Bulky Tag',
                    uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
                    item: name,
                    beforeVal: p.tags || '(none)', afterVal: 'bulky',
                    msg: `Pizzas over ${maxCm}cm (${cmVal}cm) in Czechia must carry the "bulky" tag.`,
                    fix: 'add_tag', val: 'bulky'
                  });
                }
              } else if (!(rules.respectOwnDeliveryForPizza && hasOwnDelivery)) {
                out.push({
                  engine: 'rule', severity: 'high', type: `Pizza > ${maxCm}cm`,
                  uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
                  item: name,
                  msg: `Pizza exceeds ${maxCm}cm (${cmVal}cm). ${rules.pizzaNote}`,
                  fix: 'manual'
                });
              }
            }
            // LT: Pizzas from 35cm to 42cm MUST have "bulky" tag
            if (rules.requireLtBulkyTag && cmVal >= 35 && cmVal <= 42 && !tagsArr.includes('bulky')) {
              out.push({
                engine: 'rule', severity: 'high', type: 'LT Bulky Tag (35–42cm Pizza)',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
                item: name,
                beforeVal: p.tags || '(none)', afterVal: 'bulky',
                msg: `Pizzas from 35cm to 42cm (${cmVal}cm) in Lithuania require the "bulky" tag.`,
                fix: 'add_tag', val: 'bulky'
              });
            }
          }
        }

        // LT: Bulky tag check for Sushi sets >= 24 pieces, Electronics, Clothing, Ceramics, Big retail items
        if (rules.requireLtBulkyTag && !tagsArr.includes('bulky')) {
          const sushiPieceMatch = /\b(sushi|suši|sušiai|rinkinys|set)\b/i.test(combined) ? combined.match(/(\d+)\s*(?:vnt|pcs|szt|gabal|pieces)/i) : null;
          const isLargeSushi = sushiPieceMatch && parseInt(sushiPieceMatch[1], 10) >= 24;
          const isBulkyRetail = /\b(elektronika|drabužiai|drabuziai|keramika|indai|servizas|buitinė technika|electronics|clothing|ceramics|vase|appliance)\b/i.test(combined);
          if (isLargeSushi || isBulkyRetail) {
            out.push({
              engine: 'rule', severity: 'high', type: 'LT Missing "bulky" Tag',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
              item: name,
              beforeVal: p.tags || '(none)', afterVal: 'bulky',
              msg: isLargeSushi
                ? `Sushi sets of 24 pieces or more (${sushiPieceMatch[1]} pcs) require the "bulky" tag.`
                : `Electronics, clothing, ceramics, and big retail items in Lithuania require the "bulky" tag.`,
              fix: 'add_tag', val: 'bulky'
            });
          }
        }

        // Forbidden tags check (e.g., RO prohibits generated_description & ai_photo; CY & MT prohibit ai_photo; KE prohibits alco)
        if (rules.forbidTags && rules.forbidTags.length > 0) {
          const presentForbidden = rules.forbidTags.filter(ft => tagsArr.includes(ft));
          if (presentForbidden.length > 0) {
            out.push({
              engine: 'rule', severity: 'high', type: 'Prohibited Tag',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
              item: name,
              beforeVal: p.tags, afterVal: `Remove ${presentForbidden.join(', ')}`,
              msg: `Strict ${market} rule: "${presentForbidden.join(', ')}" tag(s) must NEVER be used.`,
              fix: 'remove_tag', val: presentForbidden.join(', ')
            });
          }
        }

        // MT: stock_photo tag requires "Picture is illustrative" in description
        if (rules.stockPhotoDisclaimerText && tagsArr.includes('stock_photo') && !desc.includes(rules.stockPhotoDisclaimerText)) {
          const fixedStockDesc = desc ? `${desc.replace(/\s+$/, '')} ${rules.stockPhotoDisclaimerText}.` : `${rules.stockPhotoDisclaimerText}.`;
          out.push({
            engine: 'rule', severity: 'high', type: 'MT Stock Photo Disclaimer',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
            item: name,
            beforeVal: desc || '(empty)', afterVal: fixedStockDesc,
            msg: `Items with "stock_photo" in Malta must include "${rules.stockPhotoDisclaimerText}" in the description.`,
            fix: 'edit_cell', newVal: fixedStockDesc
          });
        }

        // UA: Zero English columns allowed
        if (rules.forbidEnglishColumns && (String(p.name_en || '').trim() || String(p.description_en || '').trim())) {
          out.push({
            engine: 'rule', severity: 'high', type: 'UA No-English Rule',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_en',
            item: name,
            beforeVal: p.name_en || p.description_en, afterVal: '(empty)',
            msg: `Ukraine guidelines prohibit English translations in Name/Description en-US.`,
            fix: 'edit_cell', newVal: ''
          });
        }

        // UA & BG: International drinks must be in Latin script (not Cyrillic transliterations)
        if (rules.requireLatinDrinkBrands) {
          let fixedLatinName = name;
          latinDrinkBrands.forEach(([rx, latin]) => { fixedLatinName = fixedLatinName.replace(rx, latin); });
          if (fixedLatinName !== name) {
            out.push({
              engine: 'rule', severity: 'high', type: 'Latin Brand Name',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
              item: name, beforeVal: name, afterVal: fixedLatinName,
              msg: `International drink brands in ${market} must use Latin script (e.g. "Coca-Cola", "Pepsi").`,
              fix: 'edit_cell', newVal: fixedLatinName
            });
          }
        }

        // BG: Proper Bulgarian Quotes („“) instead of straight English quotes ("")
        if (rules.requireBulgarianQuotes) {
          if (/"[^"]+"/.test(name)) {
            const fixedQuotesName = name.replace(/"([^"]+)"/g, '„$1“');
            out.push({
              engine: 'rule', severity: 'medium', type: 'BG Quotes („“)',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
              item: name, beforeVal: name, afterVal: fixedQuotesName,
              msg: `Use proper Bulgarian quotation marks („“) instead of straight English quotes ("").`,
              fix: 'edit_cell', newVal: fixedQuotesName
            });
          }
          if (/"[^"]+"/.test(desc)) {
            const fixedQuotesDesc = desc.replace(/"([^"]+)"/g, '„$1“');
            out.push({
              engine: 'rule', severity: 'medium', type: 'BG Quotes („“)',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
              item: name, beforeVal: desc, afterVal: fixedQuotesDesc,
              msg: `Use proper Bulgarian quotation marks („“) in description instead of English quotes ("").`,
              fix: 'edit_cell', newVal: fixedQuotesDesc
            });
          }
        }

        // UA, BG, SK, PL, CZ, LT & EE: Sentence-Case Orthography (no English-style Capital Casing)
        if (rules.casingMode === 'sentence' && name) {
          const words = name.split(/\s+/);
          let hasCapitalizedNonFirst = false;
          const isLatinScript = rules.casingScript === 'latin';
          const fixedSentence = words.map((w, idx) => {
            if (idx === 0) return w;
            if (/^\d+[.)]$/.test(w)) return w;
            if (/^[А-ЯІЇЄҐA-ZÁÄČĎÉÍĹĽŇÓÔŔŠŤÚÝŽĄĆĘŁŃÓŚŹŻĚŘŮĄČĘĖĮŠŲŪŽÄÖÕÜ]{2,}$/.test(w) || /^["«„]/.test(w)) return w;
            if (isLatinScript) {
              const cleanW = w.replace(/^[^a-zA-ZáčďéíĺľňóôŕšťúýžÁÄČĎÉÍĹĽŇÓÔŔŠŤÚÝŽąćęłńóśźżĄĆĘŁŃÓŚŹŻěřeůĚŘŮąčęėįšųūžĄČĘĖĮŠŲŪŽäöõüÄÖÕÜ]+|[^a-zA-ZáčďéíĺľňóôŕšťúýžÁÄČĎÉÍĹĽŇÓÔŔŠŤÚÝŽąćęłńóśźżĄĆĘŁŃÓŚŹŻěřeůĚŘŮąčęėįšųūžĄČĘĖĮŠŲŪŽäöõüÄÖÕÜ'-]+$/g, '');
              if (allowedCapitalizedBrands.has(cleanW.toLowerCase())) return w;
              if (/^[A-ZÁÄČĎÉÍĹĽŇÓÔŔŠŤÚÝŽĄĆĘŁŃÓŚŹŻĚŘŮĄČĘĖĮŠŲŪŽÄÖÕÜ][a-záäčďéíĺľňóôŕšťúýžąćęłńóśźżěřeůąčęėįšųūžäöõü']+/.test(w)) {
                hasCapitalizedNonFirst = true;
                return w.charAt(0).toLowerCase() + w.slice(1);
              }
            } else if (/^[А-ЯІЇЄҐ][а-яіїєґ']+/.test(w)) {
              hasCapitalizedNonFirst = true;
              return w.charAt(0).toLowerCase() + w.slice(1);
            }
            return w;
          }).join(' ');
          if (hasCapitalizedNonFirst && fixedSentence !== name) {
            out.push({
              engine: 'rule', severity: 'medium', type: `${market} Orthography (Casing)`,
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
              item: name, beforeVal: name, afterVal: fixedSentence,
              msg: `Names must follow sentence casing (no English-style Title Case on every word).`,
              fix: 'edit_cell', newVal: fixedSentence
            });
          }
        }

        // Track running description so multiple description fixes on the same item compose cleanly without overwriting each other
        let curDesc = desc;

        // RO, PL, AZ, LV, LT, EE, CY & MT: Description must be in sentence casing
        if (rules.requireDescSentenceCase && curDesc) {
          const leadMatch = curDesc.match(/^([\s"'«„(\[]*)(\p{Ll})/u);
          if (leadMatch) {
            const fixedSentenceDesc = leadMatch[1] + leadMatch[2].toUpperCase() + curDesc.slice(leadMatch[0].length);
            if (fixedSentenceDesc !== curDesc) {
              curDesc = fixedSentenceDesc;
              out.push({
                engine: 'rule', severity: 'medium', type: `${market} Description Casing`,
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
                item: name, beforeVal: desc, afterVal: curDesc,
                msg: `Descriptions in ${market} must start with a capital letter (sentence casing).`,
                fix: 'edit_cell', newVal: curDesc, _chainedEdit: true
              });
            }
          }
        }

        // UA: No space between digits and Cyrillic units (550г, 30см, 500мл, 2шт)
        if (rules.weightFormat === 'ua_no_space') {
          const spacedUaRx = /(\d+)\s+(г|см|кг|мл|шт)(?![а-яА-ЯіІїЇєЄґҐa-zA-Z])/gi;
          if (spacedUaRx.test(name)) {
            const fixedName = name.replace(spacedUaRx, '$1$2');
            out.push({
              engine: 'rule', severity: 'medium', type: 'UA Unit Spacing',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'name_market',
              item: name, beforeVal: name, afterVal: fixedName,
              msg: `Remove space between number and Ukrainian unit (e.g. 550г).`,
              fix: 'edit_cell', newVal: fixedName
            });
          }
          if (spacedUaRx.test(curDesc)) {
            curDesc = curDesc.replace(spacedUaRx, '$1$2');
            out.push({
              engine: 'rule', severity: 'medium', type: 'UA Unit Spacing',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
              item: name, beforeVal: desc, afterVal: curDesc,
              msg: `Remove space between number and Ukrainian unit in description.`,
              fix: 'edit_cell', newVal: curDesc, _chainedEdit: true
            });
          }
        }

        // UA, PL & EE: Photo Disclaimer check when ai_photo or stock_photo tag is present
        if (rules.photoDisclaimerTags && rules.photoDisclaimerText) {
          const hasPhotoTag = rules.photoDisclaimerTags.some(t => tagsArr.includes(t));
          if (hasPhotoTag && !curDesc.includes(rules.photoDisclaimerText)) {
            curDesc = curDesc ? `${curDesc.replace(/\s+$/, '')} ${rules.photoDisclaimerText}` : rules.photoDisclaimerText;
            out.push({
              engine: 'rule', severity: 'high', type: 'Photo Disclaimer',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
              item: name,
              beforeVal: desc || '(empty)', afterVal: curDesc,
              msg: `Items with "ai_photo" or "stock_photo" must include the exact phrase "${rules.photoDisclaimerText}".`,
              fix: 'edit_cell', newVal: curDesc, _chainedEdit: true
            });
          }
        }

        // PL: Mandatory Bottle Deposit Note ("Cena zawiera kaucję w wysokości X.XX zł.")
        if (rules.depositInPriceAndNoteFromSource2 && tagsArr.includes('bottle_deposit')) {
          const plDepAmt = detectPlDepositAmount(`${name} ${desc} ${tagsLow}`);
          const requiredNote = `Cena zawiera kaucję w wysokości ${plDepAmt.toFixed(2)} zł.`;
          if (!curDesc.includes(requiredNote)) {
            const allergenSplit = curDesc.split(/(Alergeny\s*:)/i);
            let bodyPart = allergenSplit[0].trim();
            const allergenPart = allergenSplit.length > 1 ? allergenSplit.slice(1).join('').trim() : '';
            if (bodyPart && !bodyPart.endsWith('.')) bodyPart += '.';
            curDesc = [bodyPart, requiredNote, allergenPart].filter(Boolean).join(' ');
            out.push({
              engine: 'rule', severity: 'high', type: 'PL Bottle Deposit Note',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
              item: name,
              beforeVal: desc || '(empty)', afterVal: curDesc,
              msg: `Items with a bottle deposit in Poland must end with "${requiredNote}" before any allergens note.`,
              fix: 'edit_cell', newVal: curDesc, _chainedEdit: true
            });
          }
        }

        // BG, SK, RO, PL, GH, CZ, AZ, LV, LT, EE, CY, KE & MT: Description must not simply repeat the item name
        if (rules.forbidDescEqualsName && desc && norm(desc.replace(/\.$/, '')) === norm(name)) {
          out.push({
            engine: 'rule', severity: 'medium', type: 'Repeated Name in Desc',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
            item: name, beforeVal: desc, afterVal: '(clear description)',
            msg: `Description must not simply repeat the item's name.`,
            fix: 'clear_desc'
          });
        }

        // SK: Descriptions must not contain manual text about bottle deposits
        if (rules.forbidManualDepositNotes && curDesc) {
          const depositNoteRx = /(?:[+(]?\s*(?:vrátny\s+obal|zálohovan[ýéá]\s+obal|záloha(?:\s+za\s+obal|\s+za\s+fľašu|\s+za\s+plechovku)?)\s*[:\-]?\s*(?:0[.,]15\s*€?)?\s*\)?\.?)/gi;
          if (depositNoteRx.test(curDesc)) {
            curDesc = curDesc.replace(depositNoteRx, '').replace(/\s{2,}/g, ' ').trim();
            out.push({
              engine: 'rule', severity: 'high', type: 'Manual Deposit Note',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
              item: name, beforeVal: desc, afterVal: curDesc || '(empty)',
              msg: `Descriptions must NOT contain manual text about bottle deposits (use the "bottle_deposit" tag instead).`,
              fix: 'edit_cell', newVal: curDesc, _chainedEdit: true
            });
          }
        }

        // BG & SK: Allergens must be at the very end of description
        if (rules.requireAllergensAtEnd && curDesc) {
          const allergenIdx = curDesc.search(/(?:Alergény|Алергени|Allergens)\s*:/i);
          if (allergenIdx > -1) {
            const afterAllergens = curDesc.slice(allergenIdx);
            const linesAfter = afterAllergens.split(/\r?\n/).map(l => l.trim()).filter(Boolean);
            if (linesAfter.length > 1) {
              const allergenLine = linesAfter[0];
              const bodyWithoutAllergen = (curDesc.slice(0, allergenIdx) + '\n' + linesAfter.slice(1).join('\n')).trim();
              curDesc = `${bodyWithoutAllergen.replace(/\.?$/, '.')} ${allergenLine}`;
              out.push({
                engine: 'rule', severity: 'medium', type: 'Allergens Placement',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
                item: name,
                beforeVal: desc, afterVal: curDesc,
                msg: `Allergens must be placed at the very end of the description.`,
                fix: 'edit_cell', newVal: curDesc, _chainedEdit: true
              });
            }
          }
        }

        // PT, BG, SK, RO, PL, GH, CZ, AZ, LV, LT, EE, CY, KE & MT: Description trailing dot & weight format before Allergens
        if (rules.requireTrailingDot && curDesc) {
          const allergenSplit = curDesc.split(/(Al[ée]rgenos\s*:|Алергени\s*:|Alergény\s*:|Alergeni\s*:|Alergeny\s*:|Allergens\s*:|Allergenlər\s*:|Alergēni\s*:|Alergenai\s*:|Allergeenid\s*:|Αλλεργιογόνα\s*:)/i);
          let mainDesc = allergenSplit[0].trim();
          const allergenTail = allergenSplit.length > 1 ? allergenSplit.slice(1).join('').trim() : '';
          let suggestedDesc = curDesc;

          if (rules.weightFormat === 'cz_parens_space_dot') {
            const badWeightMatch = mainDesc.match(/(?:^|\s|\()(\d+(?:[.,]\d+)?)\s*(g|gr|kg|ml|cl|l|ks\.?)\)?\.?$/i);
            const goodWeightMatch = mainDesc.match(/\(\d+(?:[.,]\d+)?\s(?:g|kg|ml|cl|l|ks)\)\.$/);
            if (badWeightMatch && !goodWeightMatch) {
              const num = badWeightMatch[1].replace(',', '.');
              let unit = badWeightMatch[2].toLowerCase().replace(/\.$/, '');
              if (unit === 'gr') unit = 'g';
              mainDesc = mainDesc.replace(/(?:^|\s|\()(\d+(?:[.,]\d+)?)\s*(g|gr|kg|ml|cl|l|ks\.?)\)?\.?$/i, '').trim();
              mainDesc = `${mainDesc} (${num} ${unit}).`.trim();
              suggestedDesc = allergenTail ? `${mainDesc} ${allergenTail}` : mainDesc;
            } else if (!mainDesc.endsWith('.')) {
              mainDesc = `${mainDesc}.`;
              suggestedDesc = allergenTail ? `${mainDesc} ${allergenTail}` : mainDesc;
            }
          } else if (['pt_parens_dot', 'ro_parens_dot', 'pl_parens_dot', 'en_parens_dot', 'az_parens_dot', 'lt_parens_dot', 'ee_parens_dot'].includes(rules.weightFormat)) {
            const badWeightMatch = mainDesc.match(/(?:^|\s|\()(\d+(?:[.,]\d+)?)\s*(g|gr|q|kg|ml|cl|l|un\.?|buc\.?|szt\.?|pcs\.?|əd\.?|gab\.?|vnt\.?|tk\.?)\)?\.?$/i);
            const goodWeightMatch = mainDesc.match(/\(\d+(?:[.,]\d+)?(?:g|q|kg|ml|cl|l|un\.|buc\.|szt\.|pcs\.|əd\.|gab\.|vnt\.|tk\.)\)\.$/);
            if (badWeightMatch && !goodWeightMatch) {
              const num = badWeightMatch[1].replace(',', '.');
              let unit = badWeightMatch[2].toLowerCase();
              if (unit === 'gr') unit = rules.weightFormat === 'az_parens_dot' ? 'q' : 'g';
              if (unit === 'un') unit = 'un.';
              if (unit === 'buc') unit = 'buc.';
              if (unit === 'szt') unit = 'szt.';
              if (unit === 'pcs') unit = 'pcs.';
              if (unit === 'əd') unit = 'əd.';
              if (unit === 'gab') unit = 'gab.';
              if (unit === 'vnt') unit = 'vnt.';
              if (unit === 'tk') unit = 'tk.';
              mainDesc = mainDesc.replace(/(?:^|\s|\()(\d+(?:[.,]\d+)?)\s*(g|gr|q|kg|ml|cl|l|un\.?|buc\.?|szt\.?|pcs\.?|əd\.?|gab\.?|vnt\.?|tk\.?)\)?\.?$/i, '').trim();
              mainDesc = `${mainDesc} (${num}${unit}).`.trim();
              suggestedDesc = allergenTail ? `${mainDesc} ${allergenTail}` : mainDesc;
            } else if (!mainDesc.endsWith('.')) {
              mainDesc = `${mainDesc}.`;
              suggestedDesc = allergenTail ? `${mainDesc} ${allergenTail}` : mainDesc;
            }
          } else if (!curDesc.endsWith('.')) {
            suggestedDesc = `${curDesc}.`;
          }

          const normSpace = (s) => String(s || '').replace(/\s+/g, ' ').trim();
          if (normSpace(suggestedDesc) !== normSpace(curDesc)) {
            curDesc = suggestedDesc;
            out.push({
              engine: 'rule', severity: 'medium', type: `${market} Description Punctuation`,
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'description_market',
              item: name,
              beforeVal: desc, afterVal: curDesc,
              msg: `Every description block must end with a dot (.) with weights in parentheses before any allergens note.`,
              fix: 'edit_cell', newVal: curDesc, _chainedEdit: true
            });
          }
        }

        // PT, UA, BG, SK, RO, PL, GH, CZ, AZ, LV, LT, EE, CY, KE & MT: Forbid vegetarian/vegan on drinks, desserts, sauces, sides, extras
        if (rules.forbidVegOnNonMains && (tagsArr.includes('vegetarian') || tagsArr.includes('vegan')) && nonMainRe.test(`${cat} ${name}`)) {
          out.push({
            engine: 'rule', severity: 'high', type: 'Prohibited Veg Tag',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
            item: name,
            beforeVal: p.tags, afterVal: 'Remove vegetarian/vegan',
            msg: `Strict rule: "vegetarian" / "vegan" tags must NOT be applied to drinks, desserts, sauces, sides, or extras.`,
            fix: 'remove_tag', val: 'vegetarian, vegan'
          });
        }

        // MT: bottle_deposit required on packaged bottles/cans, STRICTLY EXCLUDED on wine & spirits
        if (rules.mtBottleDepositRule) {
          const isWineOrSpirits = /\b(wine|vino|inbid|whisky|whiskey|vodka|gin|rum|brandy|tequila|cognac|liqueur|spirits|prosecco|champagne)\b/i.test(combined);
          const isDraftOrHot = /\b(draught|draft|coffee|tea|espresso|cappuccino|latte|hot\s+chocolate|fresh\s+juice)\b/i.test(combined);
          const isPackagedDrink = !isDraftOrHot && (
            /\b(pet|can|bottle|0[.,]25\s*l|0[.,]33\s*l|0[.,]5\s*l|0[.,]75\s*l|1[.,]5\s*l|2\s*l|250\s*ml|330\s*ml|500\s*ml|coca-cola|pepsi|fanta|sprite|kinnie|cisk|red bull|monster)\b/i.test(combined) ||
            (drinkCatRe.test(cat) && /\b(0[.,]\d+\s*l|\d{3}\s*ml|beer)\b/i.test(combined))
          );
          if (tagsArr.includes('bottle_deposit') && isWineOrSpirits) {
            out.push({
              engine: 'rule', severity: 'high', type: 'MT Invalid bottle_deposit on Wine/Spirits',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
              item: name, beforeVal: p.tags, afterVal: 'Remove "bottle_deposit"',
              msg: `Strict Malta exclusion: "bottle_deposit" must NOT be applied to wine and spirits.`,
              fix: 'remove_tag', val: 'bottle_deposit'
            });
          } else if (!tagsArr.includes('bottle_deposit') && isPackagedDrink && !isWineOrSpirits) {
            out.push({
              engine: 'rule', severity: 'high', type: 'MT Missing bottle_deposit Tag',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
              item: name, beforeVal: p.tags || '(none)', afterVal: 'bottle_deposit',
              msg: `All packaged drinks (plastic/glass bottles and cans, excluding wine & spirits) in Malta require the "bottle_deposit" tag.`,
              fix: 'add_tag', val: 'bottle_deposit'
            });
          }
        }

        // LV: Packaged drinks (plastic/glass bottles + cans) require "bottle_deposit" tag
        if (rules.requireBottleDepositOnAllPackagedDrinks && !tagsArr.includes('bottle_deposit')) {
          const isDraftOrHot = /\b(lejams|lejamais|kafija|tēja|teja|espresso|cappuccino|latte|karsts|mājas\s+limonāde)\b/i.test(combined);
          const isPackagedDrink = !isDraftOrHot && (
            /\b(pet|skārdene|skardene|can|pudele|stikla|0[.,]25\s*l|0[.,]33\s*l|0[.,]5\s*l|0[.,]75\s*l|1[.,]5\s*l|2\s*l|250\s*ml|330\s*ml|500\s*ml|coca-cola|pepsi|fanta|sprite|red bull|monster|burn|dynamit|mangaļi|vendens|cēsu|aldaris)\b/i.test(combined) ||
            (drinkCatRe.test(cat) && /\b(0[.,]\d+\s*l|\d{3}\s*ml|alus|beer)\b/i.test(combined))
          );
          if (isPackagedDrink) {
            out.push({
              engine: 'rule', severity: 'high', type: 'LV Bottle Deposit Tag',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
              item: name,
              beforeVal: p.tags || '(none)', afterVal: 'bottle_deposit',
              msg: `All packaged drinks (plastic/glass bottles and cans) in Latvia require the "bottle_deposit" tag.`,
              fix: 'add_tag', val: 'bottle_deposit'
            });
          }
        }

        // CZ Strict bottle_deposit Guard: Glass bottles ONLY in Retail/Grocery when explicitly mentioned in Source 2
        if (rules.strictCzBottleDeposit) {
          const isGlassBottle = /\b(sklo|skleněn|sklenen|glass)\b/i.test(combined);
          const isPlasticOrCan = /\b(pet|plast|plech|plechovk|can)\b/i.test(combined);
          const s2Match = s2ByNorm.get(norm(name)) || s2ByNormNoNum.get(norm(name.replace(/^\d+[.)]\s+/, '')));
          const s2HasDeposit = s2Match ? /\b(záloh|zaloh|vratn|deposit)\b/i.test(`${s2Match.name || ''} ${s2Match.desc || s2Match.description || ''}`) : false;

          if (tagsArr.includes('bottle_deposit')) {
            if (establishmentType !== 'Retail/Grocery' || isPlasticOrCan || !isGlassBottle || (source2.length > 0 && !s2HasDeposit)) {
              out.push({
                engine: 'rule', severity: 'high', type: 'CZ Invalid bottle_deposit Tag',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
                item: name, beforeVal: p.tags, afterVal: 'Remove "bottle_deposit"',
                msg: `In Czechia, "bottle_deposit" is ONLY valid on glass bottles in Retail/Grocery when explicitly mentioned in Source 2.`,
                fix: 'remove_tag', val: 'bottle_deposit'
              });
            }
          } else if (establishmentType === 'Retail/Grocery' && isGlassBottle && s2HasDeposit) {
            out.push({
              engine: 'rule', severity: 'medium', type: 'CZ Missing bottle_deposit Tag',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
              item: name, beforeVal: p.tags || '(none)', afterVal: 'bottle_deposit',
              msg: `Glass bottle with explicit deposit in Source 2 (Retail/Grocery) requires the "bottle_deposit" tag.`,
              fix: 'add_tag', val: 'bottle_deposit'
            });
          }
        }

        // SK: Packaged drinks (plastic bottles and cans) require "bottle_deposit" tag
        if (rules.requireBottleDepositOnPackagedDrinks && !tagsArr.includes('bottle_deposit')) {
          const isTapOrHot = /\b(čapovan|točen|káva|čaj|espresso|cappuccino|latte|horúca|limonáda\s+domáca)\b/i.test(combined);
          const isPackagedDrink = !isTapOrHot && (
            /\b(pet|plech|plechovka|can|fľaša|flasa|0[.,]25\s*l|0[.,]33\s*l|0[.,]5\s*l|0[.,]75\s*l|1[.,]5\s*l|2\s*l|250\s*ml|330\s*ml|500\s*ml|coca-cola|pepsi|fanta|sprite|kofola|vinea|rajec|budiš|mattoni|red bull|monster|birell|radler)\b/i.test(combined) ||
            (drinkCatRe.test(cat) && /\b(0[.,]\d+\s*l|\d{3}\s*ml|pivo|beer)\b/i.test(combined))
          );
          if (isPackagedDrink) {
            out.push({
              engine: 'rule', severity: 'high', type: 'SK Bottle Deposit Tag',
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
              item: name,
              beforeVal: p.tags || '(none)', afterVal: 'bottle_deposit',
              msg: `All packaged drinks (plastic bottles and cans) in Slovakia require the "bottle_deposit" tag.`,
              fix: 'add_tag', val: 'bottle_deposit'
            });
          }
        }

        // UA & SK: Non-alcoholic beer must have "alco" tag
        if (rules.requireAlcoOnNonAlcoBeer && isNonAlcoBeer && !tagsArr.includes('alco')) {
          out.push({
            engine: 'rule', severity: 'high', type: `${market} Non-Alco Beer Tag`,
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
            item: name,
            beforeVal: p.tags || '(none)', afterVal: 'alco',
            msg: `Non-alcoholic beers in ${market} must carry the "alco" tag.`,
            fix: 'add_tag', val: 'alco'
          });
        }

        // RO: 0% / Non-Alcoholic beer must NOT have an age verification Option Group
        if (rules.forbidAgeGateOnNonAlcoBeer && isNonAlcoBeer && ageGateRe.test(ogsStr)) {
          out.push({
            engine: 'rule', severity: 'high', type: 'RO 0% Beer No 18+ OG',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'option_groups',
            item: name,
            beforeVal: ogsStr, afterVal: 'Remove 18+ age verification OG',
            msg: `Non-alcoholic beer (0% beer) in Romania must NOT have an age verification requirement.`,
            fix: 'manual'
          });
        }

        // AZ: Non-Alcoholic beer MUST also have the 18+ Option Group attached
        if (rules.requiresNonAlcoBeerAgeGate && isNonAlcoBeer && !ageGateRe.test(ogsStr)) {
          out.push({
            engine: 'rule', severity: 'high', type: 'AZ Non-Alco Beer 18+ OG',
            uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'option_groups',
            item: name,
            beforeVal: ogsStr || '(none)', afterVal: rules.ageGateGroupName,
            msg: `Non-alcoholic beer in Azerbaijan MUST have the "${rules.ageGateGroupName}" Option Group attached.`,
            fix: 'ensure_age_gate_18', val: rules.ageGateGroupName
          });
        }

        // BG, RO & AZ: Energy Drinks require 18+ OG
        if (rules.requiresEnergyAgeGate && isEnergyDrink) {
          if (!ageGateRe.test(ogsStr)) {
            out.push({
              engine: 'rule', severity: 'high', type: `${market} Energy Drink 18+ OG`,
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'option_groups',
              item: name,
              beforeVal: ogsStr || '(none)', afterVal: rules.ageGateGroupName,
              msg: `Energy drinks in ${market} require an age verification Option Group ("18+ OG" / "${rules.ageGateGroupName}").`,
              fix: 'ensure_age_gate_18', val: rules.ageGateGroupName
            });
          }
        }

        // UA, BG, SK, RO, CZ, AZ, LV (Retail), LT (20+), EE (18+), CY (18+) & MT (17+): Alcohol requires Age Verification OG (+ timetable note)
        if (rules.requiresAlcoAgeGate && isAlcoItem && (!rules.alcoOnlyInRetail || establishmentType === 'Retail/Grocery')) {
          const minAge = rules.minAgeGateYears || 18;
          const hasValidAgeGate = minAge === 20
            ? /20\+|amžiaus\s*patvirtin|amziaus\s*patvirtin/i.test(ogsStr)
            : (minAge === 17 ? /17\+|18\+|age\s*verification/i.test(ogsStr) : ageGateRe.test(ogsStr));
          if (!hasValidAgeGate) {
            const tt = rules.eeAlcoTimetable || rules.ltAlcoTimetable || rules.lvAlcoTimetable;
            const ttNote = tt ? ` + Timetable (${tt})` : '';
            out.push({
              engine: 'rule', severity: 'high', type: `${market} Age Gate ${minAge}+`,
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'option_groups',
              item: name,
              beforeVal: ogsStr || '(none)', afterVal: `${rules.ageGateGroupName}${ttNote}`,
              msg: `Alcoholic item in ${market} requires an age verification Option Group ("${minAge}+ OG" / "${rules.ageGateGroupName}")${ttNote}.`,
              fix: ['BG', 'SK', 'RO', 'CZ', 'AZ', 'LV', 'LT', 'EE', 'CY', 'CY-EN', 'MT'].includes(market) ? 'ensure_age_gate_18' : 'manual',
              val: rules.ageGateGroupName
            });
          }
        }

        // UA, SK, RO, CZ, AZ, CY & MT: Tobacco & Vape items require required tags + 18+ age verification OG / Tobacco Handling Fee OG
        if (isTobacco && (rules.requiresTobaccoAgeGate || rules.requireTobaccoHandlingFeeOg)) {
          const reqTobaccoTags = rules.tobaccoRequiredTags || ['tobacco'];
          const missingTobTags = reqTobaccoTags.filter(rt => !tagsArr.includes(rt));
          if (missingTobTags.length > 0) {
            out.push({
              engine: 'rule', severity: 'high', type: `${market} Tobacco Tag(s)`,
              uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'tags',
              item: name,
              beforeVal: p.tags || '(none)', afterVal: missingTobTags.join(', '),
              msg: `Tobacco / smoking item in ${market} requires tag(s): ${missingTobTags.map(t => `"${t}"`).join(', ')}.`,
              fix: 'add_tag', val: missingTobTags.join(', ')
            });
          }
          if (rules.requiresTobaccoAgeGate) {
            const tobOgName = rules.tobaccoAgeGateGroupName || rules.ageGateGroupName;
            if (!/18\+|вік|підтверд|overenie|verificare|yaş|age\s*verification/i.test(ogsStr)) {
              out.push({
                engine: 'rule', severity: 'high', type: `${market} Tobacco Age Gate 18+`,
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'option_groups',
                item: name,
                beforeVal: ogsStr || '(none)', afterVal: tobOgName,
                msg: `Tobacco / vape item in ${market} requires an age verification Option Group ("18+ OG" / "${tobOgName}").`,
                fix: ['SK', 'RO', 'CZ', 'AZ', 'MT'].includes(market) ? 'ensure_age_gate_18' : 'manual',
                val: tobOgName
              });
            }
          }
          if (rules.requireTobaccoHandlingFeeOg) {
            const hasHandlingFeeOg = /tobacco\s*handling\s*fee/i.test(ogsStr);
            if (!hasHandlingFeeOg) {
              out.push({
                engine: 'rule', severity: 'high', type: 'CY Tobacco Handling Fee OG',
                uuid: p.product_uuid, sheet: 'Product_List', fieldKey: 'option_groups',
                item: name,
                beforeVal: ogsStr || '(none)', afterVal: 'Tobacco Handling Fee (€0.75)',
                msg: `Tobacco / smoking items in Cyprus require the mandatory "Tobacco Handling Fee" Option Group (Min: 1, Max: 1, €0.75 with no_discounts & no_targeted_discount tags).`,
                fix: 'ensure_tobacco_handling_fee_cy'
              });
            }
          }
        }
      });

      // 6b. CY: Validate Tobacco Handling Fee Option Group & Modifier configuration if present
      if (rules.requireTobaccoHandlingFeeOg) {
        const feeGroup = groups.find(g => norm(g.group_name_market || g.group_name_en) === 'tobacco handling fee');
        if (feeGroup && (Number(feeGroup.min) !== 1 || Number(feeGroup.max_total) !== 1)) {
          out.push({
            engine: 'rule', severity: 'high', type: 'CY Tobacco Handling Fee Limits',
            uuid: feeGroup.group_uuid, sheet: '2_OptionGroups', fieldKey: 'min',
            item: feeGroup.group_name_market,
            beforeVal: `Min:${feeGroup.min}, Max:${feeGroup.max_total}`, afterVal: 'Min:1, Max:1',
            msg: `"Tobacco Handling Fee" Option Group must have Min Total: 1, Max Total: 1.`,
            fix: 'manual'
          });
        }
        const feeOpt = options.find(o => norm(o.option_name_market || o.option_name_en) === 'tobacco handling fee');
        if (feeOpt) {
          const optPrice = parseFloat(String(feeOpt.price_mod || '0').replace(',', '.'));
          const optTags = String(feeOpt.tags || '').toLowerCase().split(',').map(t => t.trim());
          if (Math.abs(optPrice - 0.75) > 0.005 || !optTags.includes('no_discounts') || !optTags.includes('no_targeted_discount')) {
            out.push({
              engine: 'rule', severity: 'high', type: 'CY Tobacco Handling Fee Option',
              uuid: feeOpt.option_uuid, sheet: '3_Options', fieldKey: 'price_mod',
              item: feeOpt.option_name_market,
              beforeVal: `Price: ${feeOpt.price_mod}, Tags: ${feeOpt.tags || '(none)'}`,
              afterVal: 'Price: 0.75, Tags: no_discounts, no_targeted_discount',
              msg: `"Tobacco Handling Fee" modifier must be priced at €0.75 and carry "no_discounts" and "no_targeted_discount" tags.`,
              fix: 'manual'
            });
          }
        }
      }

      // 7. Lazy Binary Options Check ("Yes", "No", etc.)
      if (rules.forbidBinaryOptions) {
        const binaryRe = /^(sim|n[aã]o|yes|no|yes,?\s*please|no,?\s*thank\s*you|так|ні|да|не|[aá]no|nie|da|nu|tak|ne|bəli|beli|xeyr|j[aā]|n[eē]|taip|jah|ei|ναι|[όο]χι)$/i;
        options.forEach(o => {
          const oName = String(o.option_name_market || o.option_name_en || '').trim();
          if (binaryRe.test(oName)) {
            out.push({
              engine: 'rule', severity: 'medium', type: 'Binary Modifier',
              uuid: o.option_uuid, sheet: '3_Options', fieldKey: 'option_name_market',
              item: `${oName} (${(o.linked_groups || [])[0] || 'Option'})`,
              beforeVal: oName, afterVal: 'Explicit modifier name (e.g. "Add egg" / "Without onion")',
              msg: `Lazy binary modifier "${oName}" detected — modifiers must be explicitly named.`,
              fix: 'manual'
            });
          }
        });
      }

      // 8. Category Ordering Check (All 16 Markets: Beverages & Alcohol must be at the very end)
      if (rules.drinksAtEnd && products.length > 0) {
        const orderedCats = [];
        products.forEach(p => {
          const c = String(p.category || '').trim();
          if (c && orderedCats[orderedCats.length - 1] !== c) orderedCats.push(c);
        });
        let seenDrinkCat = null;
        orderedCats.forEach(c => {
          if (drinkCatRe.test(c)) {
            seenDrinkCat = c;
          } else if (seenDrinkCat) {
            out.push({
              engine: 'rule', severity: 'medium', type: 'Category Order',
              item: `Category "${c}" after "${seenDrinkCat}"`,
              msg: `Beverage/Alcohol categories ("${seenDrinkCat}") must be placed at the very end of the menu.`,
              fix: 'manual'
            });
            seenDrinkCat = null;
          }
        });
      }

      return out;
    }

    // =========================================================================
    // 🧠 UNIFIED IRIS AI GATEWAY (Gemma 4 / Gemini Nano · Text-Only & Crash-Safe)
    // Priority: 1. In-Page Direct LanguageModel -> 2. Local HTML Host (window.top)
    //           3. Extension Bridge (fallback)  -> 4. Offline (Deterministic Rules)
    // =========================================================================
    window.IrisAI = (function () {
      let cachedInfo = null;
      let directBaseSession = null;

      function log(kind, msg, extra) {
        const styles = {
          gemma4: 'color:#059669;font-weight:bold;',
          nano: 'color:#7c3aed;font-weight:bold;',
          info: 'color:#2563eb;font-weight:bold;',
          warn: 'color:#d97706;font-weight:bold;',
          off: 'color:#64748b;font-weight:bold;'
        };
        const fn = kind === 'warn' ? console.warn : console.log;
        if (extra !== undefined) fn.call(console, `%c[IRIS AI] ${msg}`, styles[kind] || styles.info, extra);
        else fn.call(console, `%c[IRIS AI] ${msg}`, styles[kind] || styles.info);
      }

      function pingLocalHost(timeoutMs) {
        return new Promise((resolve) => {
          if (!window.top || window.top === window) { resolve(null); return; }
          const token = 'lhost_' + Date.now() + '_' + Math.random();
          let settled = false;
          const timer = setTimeout(() => {
            if (settled) return;
            settled = true;
            window.removeEventListener('message', handler);
            resolve(null);
          }, timeoutMs || 1000);

          function handler(event) {
            if (!event.data || event.data.type !== 'IRIS_LOCAL_AI_PONG' || event.data.token !== token) return;
            if (settled) return;
            settled = true;
            clearTimeout(timer);
            window.removeEventListener('message', handler);
            resolve(event.data);
          }

          window.addEventListener('message', handler);
          try {
            window.top.postMessage({ type: 'IRIS_LOCAL_AI_PING', token }, '*');
          } catch (e) {
            clearTimeout(timer);
            window.removeEventListener('message', handler);
            resolve(null);
          }
        });
      }

      function promptLocalHost(opts) {
        return new Promise((resolve, reject) => {
          if (!window.top || window.top === window) {
            reject(new Error('No top-level local host frame'));
            return;
          }
          const token = 'lprompt_' + Date.now() + '_' + Math.random();
          const timeoutMs = opts.timeoutMs || 65000;
          let settled = false;
          const timer = setTimeout(() => {
            if (settled) return;
            settled = true;
            window.removeEventListener('message', handler);
            try { window.top.postMessage({ type: 'IRIS_LOCAL_AI_ABORT', token }, '*'); } catch (e) {}
            reject(new Error('Local host AI timeout after ' + timeoutMs + 'ms'));
          }, timeoutMs);

          function handler(event) {
            if (!event.data || event.data.type !== 'IRIS_LOCAL_AI_RESULT' || event.data.token !== token) return;
            if (settled) return;
            settled = true;
            clearTimeout(timer);
            window.removeEventListener('message', handler);
            if (event.data.ok) resolve(event.data);
            else reject(new Error(event.data.error || 'Local host AI error'));
          }

          window.addEventListener('message', handler);
          try {
            window.top.postMessage({
              type: 'IRIS_LOCAL_AI_PROMPT',
              token,
              task: opts.task || 'IRIS_TASK',
              prompt: opts.prompt,
              systemPrompt: opts.systemPrompt || null,
              responseConstraint: opts.responseConstraint || null,
              timeoutMs: timeoutMs,
              skipMeasure: !!opts.skipMeasure
            }, '*');
          } catch (e) {
            clearTimeout(timer);
            window.removeEventListener('message', handler);
            reject(e);
          }
        });
      }

      function measureLocalHostTokens(opts) {
        return new Promise((resolve) => {
          if (!window.top || window.top === window) { resolve(null); return; }
          const token = 'lmeas_' + Date.now() + '_' + Math.random();
          let settled = false;
          const timer = setTimeout(() => {
            if (settled) return;
            settled = true;
            window.removeEventListener('message', handler);
            resolve(null);
          }, (opts && opts.timeoutMs) || 2500);

          function handler(event) {
            if (!event.data || event.data.type !== 'IRIS_LOCAL_AI_MEASURE_RESULT' || event.data.token !== token) return;
            if (settled) return;
            settled = true;
            clearTimeout(timer);
            window.removeEventListener('message', handler);
            resolve(event.data);
          }

          window.addEventListener('message', handler);
          try {
            window.top.postMessage({
              type: 'IRIS_LOCAL_AI_MEASURE',
              token,
              prompt: (opts && opts.prompt) || '',
              responseConstraint: (opts && opts.responseConstraint) || null
            }, '*');
          } catch (e) {
            clearTimeout(timer);
            window.removeEventListener('message', handler);
            resolve(null);
          }
        });
      }

      async function probeInPageDirect() {
        const lm = (typeof LanguageModel !== 'undefined' ? LanguageModel : null)
          || window.LanguageModel
          || (window.ai && window.ai.languageModel ? window.ai.languageModel : null);
        if (!lm || typeof lm.create !== 'function') return null;

        const apiStyle = (typeof LanguageModel !== 'undefined' || window.LanguageModel) ? 'modern' : 'legacy';
        const textOut = [{ type: 'text', languages: ['en'] }];
        let avail = 'unavailable';
        try {
          if (typeof lm.availability === 'function') {
            try { avail = await lm.availability({ expectedOutputs: textOut }); }
            catch (e1) { avail = await lm.availability(); }
          } else if (typeof lm.capabilities === 'function') {
            avail = (await lm.capabilities()).available;
          }
        } catch (e) {
          return null;
        }
        if (!avail || avail === 'no' || avail === 'unavailable') return null;

        try {
          if (!directBaseSession) {
            try {
              directBaseSession = await lm.create({
                initialPrompts: [{ role: 'system', content: 'You are an expert food-delivery and retail catalog QA auditor. Never invent data. Return ONLY valid JSON when requested.' }],
                expectedOutputs: textOut
              });
            } catch (e1) {
              try { directBaseSession = await lm.create({ expectedOutputs: textOut }); }
              catch (e2) { directBaseSession = await lm.create(); }
            }
          }
          const contextWindow = Number(directBaseSession.contextWindow || directBaseSession.inputQuota || directBaseSession.maxTokens || 0);
          const hasMeasureContextUsage = typeof directBaseSession.measureContextUsage === 'function';
          const isGemma4 = apiStyle === 'modern' && (contextWindow >= 8192 || hasMeasureContextUsage);
          return {
            ok: true,
            channel: 'IN_PAGE_DIRECT',
            modelName: isGemma4 ? 'Gemma 4' : 'Gemini Nano',
            tier: isGemma4 ? 'gemma4' : 'nano',
            contextWindow: contextWindow || 9216,
            hasClone: typeof directBaseSession.clone === 'function',
            hasMeasureContextUsage,
            hasSchema: apiStyle === 'modern',
            availability: avail
          };
        } catch (e) {
          return null;
        }
      }

      async function detect(opts) {
        opts = opts || {};
        if (cachedInfo && !opts.force) return cachedInfo;

        const isIframe = window.top !== window;
        let info = null;

        // 1. Direct In-Page Chrome Built-in AI (text-only, zero Vision probing)
        const directInfo = await probeInPageDirect();
        if (directInfo && directInfo.ok) {
          info = directInfo;
        }

        // 2. Local HTML Wrapper Host (IRIS_Local.html at window.top — zero extension)
        if (!info && isIframe) {
          const hostPong = await pingLocalHost(1000);
          if (hostPong && hostPong.ok) {
            info = {
              ok: true,
              channel: 'LOCAL_HOST',
              modelName: hostPong.modelName || 'Gemma 4',
              tier: hostPong.tier || 'gemma4',
              contextWindow: Number(hostPong.contextWindow) || 9216,
              hasClone: hostPong.hasClone !== false,
              hasMeasureContextUsage: !!hostPong.hasMeasureContextUsage,
              hasSchema: hostPong.hasSchema !== false,
              availability: hostPong.availability || 'available'
            };
          }
        }

        // 3. Legacy Chrome Extension Bridge Fallback (preserves existing 1500ms handshake)
        if (!info && !opts.skipExtensionBridge) {
          const bridgeReady = await verifyChromeGeminiNanoHandshakeChannel();
          if (bridgeReady) {
            info = {
              ok: true,
              channel: 'EXTENSION_BRIDGE',
              modelName: 'Gemini Nano',
              tier: 'nano',
              contextWindow: 4096,
              hasClone: false,
              hasMeasureContextUsage: false,
              hasSchema: false,
              availability: 'bridge'
            };
          }
        }

        // 4. Offline (Deterministic Rules Only — non-AI users)
        if (!info) {
          info = {
            ok: false,
            channel: 'OFFLINE',
            modelName: 'Offline',
            tier: 'off',
            contextWindow: 0,
            hasClone: false,
            hasMeasureContextUsage: false,
            hasSchema: false,
            availability: isIframe ? 'blocked-in-iframe-no-host' : 'unavailable'
          };
        }

        cachedInfo = info;
        if (!opts.silent) {
          if (info.ok) {
            const style = info.tier === 'gemma4' ? 'gemma4' : 'nano';
            log(
              style,
              `Engine Detected: ${info.modelName} | Channel: ${info.channel} | Context: ${info.contextWindow} tokens | JSON Schema: ${info.hasSchema ? 'ON' : 'OFF'} | Frame: ${isIframe ? 'GAS iframe' : 'top-level'}`
            );
          } else {
            log(
              'off',
              `Engine Status: OFFLINE (${info.availability}) | Running in deterministic rules-only mode (no local AI / host / extension detected).`
            );
          }
        }
        return info;
      }

      async function prompt(opts) {
        const info = await detect({ silent: true });
        if (!info.ok) throw new Error('IRIS AI is offline');

        const task = opts.task || 'IRIS_TASK';
        const t0 = performance.now();
        const style = info.tier === 'gemma4' ? 'gemma4' : 'nano';

        log(style, `[${info.modelName} · ${info.channel}] Starting "${task}"${opts.responseConstraint ? ' (JSON Schema enforced)' : ''}...`);

        if (info.channel === 'LOCAL_HOST') {
          const res = await promptLocalHost(opts);
          if (res.modelName) {
            cachedInfo.modelName = res.modelName;
            cachedInfo.tier = res.tier || cachedInfo.tier;
            if (res.contextWindow) cachedInfo.contextWindow = res.contextWindow;
          }
          log(
            (res.tier === 'gemma4' || info.tier === 'gemma4') ? 'gemma4' : 'nano',
            `[${res.modelName || info.modelName} · LOCAL_HOST] Completed "${task}" in ${res.ms || Math.round(performance.now() - t0)}ms | Tokens: ${res.contextUsage || '?'}/${res.contextWindow || info.contextWindow} | Schema: ${res.schemaUsed ? 'ENFORCED' : 'TEXT'}`
          );
          return res;
        }

        if (info.channel === 'IN_PAGE_DIRECT') {
          let s = null;
          let shouldDestroy = false;
          try {
            if (directBaseSession && typeof directBaseSession.clone === 'function') {
              s = await directBaseSession.clone();
              shouldDestroy = true;
            } else {
              s = directBaseSession;
            }
            let estTokens = null;
            if (s && typeof s.measureContextUsage === 'function') {
              try {
                estTokens = opts.responseConstraint
                  ? await s.measureContextUsage(opts.prompt, { responseConstraint: opts.responseConstraint })
                  : await s.measureContextUsage(opts.prompt);
              } catch (me) {}
            }
            let raw = null;
            let schemaUsed = false;
            if (opts.responseConstraint) {
              try {
                raw = await s.prompt(opts.prompt, { responseConstraint: opts.responseConstraint });
                schemaUsed = true;
              } catch (scErr) {
                raw = await s.prompt(opts.prompt);
              }
            } else {
              raw = await s.prompt(opts.prompt);
            }
            const ms = Math.round(performance.now() - t0);
            const usage = Number((s && (s.contextUsage || s.inputUsage)) || estTokens || 0);
            log(
              style,
              `[${info.modelName} · IN_PAGE_DIRECT] Completed "${task}" in ${ms}ms | Tokens: ${usage || '?'}/${info.contextWindow} | Schema: ${schemaUsed ? 'ENFORCED' : 'TEXT'}`
            );
            return {
              ok: true,
              value: raw,
              channel: 'IN_PAGE_DIRECT',
              modelName: info.modelName,
              tier: info.tier,
              contextWindow: info.contextWindow,
              contextUsage: usage,
              schemaUsed,
              ms
            };
          } finally {
            if (shouldDestroy && s && typeof s.destroy === 'function') { try { s.destroy(); } catch (e) {} }
          }
        }

        // EXTENSION_BRIDGE fallback
        const raw = await askGeminiBridge(opts.prompt, task, opts.timeoutMs || 25000);
        const ms = Math.round(performance.now() - t0);
        log('nano', `[Gemini Nano · EXTENSION_BRIDGE] Completed "${task}" in ${ms}ms`);
        return {
          ok: !!(raw && typeof raw === 'string' && !raw.startsWith('ERROR:')),
          value: raw,
          channel: 'EXTENSION_BRIDGE',
          modelName: 'Gemini Nano',
          tier: 'nano',
          contextWindow: info.contextWindow,
          contextUsage: 0,
          schemaUsed: false,
          ms
        };
      }

      async function measureTokens(opts) {
        const info = cachedInfo || await detect({ silent: true, skipExtensionBridge: true });
        if (!info || !info.ok) return null;
        if (info.channel === 'LOCAL_HOST') {
          return await measureLocalHostTokens(opts);
        }
        if (info.channel === 'IN_PAGE_DIRECT' && directBaseSession && typeof directBaseSession.measureContextUsage === 'function') {
          try {
            const p = String((opts && opts.prompt) || '');
            const sc = (opts && opts.responseConstraint) || null;
            let tokens = null;
            if (sc) {
              try { tokens = await directBaseSession.measureContextUsage(p, { responseConstraint: sc }); }
              catch (e1) { tokens = await directBaseSession.measureContextUsage(p); }
            } else {
              tokens = await directBaseSession.measureContextUsage(p);
            }
            return { ok: typeof tokens === 'number' && !isNaN(tokens), tokens: Number(tokens), contextWindow: info.contextWindow || 9216 };
          } catch (e) {
            return null;
          }
        }
        return null;
      }

      // Resilient 3-layer JSON array parser for fast native Gemma 4 output:
      // Handles markdown fences, trailing/missing commas, truncated tails, AND unescaped double quotes inside "reason"/"suggested".
      function parseJsonList(raw, arrayKey, knownKeys) {
        const cleaned = String(raw || '').replace(/```json/gi, '').replace(/```/g, '').trim();
        if (!cleaned) return { items: [], repaired: false };

        const extractCandidate = (txt) => {
          const objStart = txt.indexOf('{');
          const arrStart = txt.indexOf('[');
          if (objStart === -1 && arrStart === -1) return '';
          if (arrStart !== -1 && (objStart === -1 || arrStart < objStart)) {
            const arrEnd = txt.lastIndexOf(']');
            return arrEnd > arrStart ? txt.slice(arrStart, arrEnd + 1) : txt.slice(arrStart);
          }
          const objEnd = txt.lastIndexOf('}');
          return objEnd > objStart ? txt.slice(objStart, objEnd + 1) : txt.slice(objStart);
        };

        const unwrap = (val) => {
          if (Array.isArray(val)) return val;
          if (val && typeof val === 'object') {
            if (arrayKey && Array.isArray(val[arrayKey])) return val[arrayKey];
            const firstArr = Object.values(val).find(v => Array.isArray(v));
            if (firstArr) return firstArr;
          }
          return null;
        };

        const cand = extractCandidate(cleaned);
        if (!cand) return { items: [], repaired: false };

        // Layer 1: Direct strict JSON.parse
        try {
          const parsed = JSON.parse(cand);
          const list = unwrap(parsed);
          if (list) return { items: list, repaired: false };
        } catch (e1) {}

        // Layer 2: Lightweight structural repair (trailing commas, missing object commas, truncated tail)
        try {
          let fixed = cand
            .replace(/,\s*([}\]])/g, '$1')
            .replace(/\}\s*\{/g, '},{')
            .replace(/[\x01-\x1F]+/g, ' ');
          try {
            const parsed2 = JSON.parse(fixed);
            const list2 = unwrap(parsed2);
            if (list2) return { items: list2, repaired: true };
          } catch (e2a) {
            // Try closing a truncated array/object cleanly at the last complete '}'
            const lastBrace = fixed.lastIndexOf('}');
            if (lastBrace > 0) {
              let trunc = fixed.slice(0, lastBrace + 1).replace(/,\s*$/, '');
              const openSq = (trunc.match(/\[/g) || []).length - (trunc.match(/\]/g) || []).length;
              const openCu = (trunc.match(/\{/g) || []).length - (trunc.match(/\}/g) || []).length;
              if (openSq > 0) trunc += ']'.repeat(openSq);
              if (openCu > 0) trunc += '}'.repeat(openCu);
              const parsed2b = JSON.parse(trunc);
              const list2b = unwrap(parsed2b);
              if (list2b) return { items: list2b, repaired: true };
            }
          }
        } catch (e2) {}

        // Layer 3: Per-object field-boundary recovery (survives unescaped double quotes inside "reason" / "suggested")
        const keys = (Array.isArray(knownKeys) && knownKeys.length)
          ? knownKeys
          : ['id', 'idx', 'kind', 'field', 'status', 'suggested', 'reason', 'confidence'];
        const keyPattern = new RegExp('"(?:' + keys.join('|') + ')"\\s*:', 'g');
        const recovered = [];

        // Split candidate into individual item blocks starting at '{"id":' or '{"idx":'
        const itemAnchorRe = /\{\s*"(?:id|idx)"\s*:/g;
        const starts = [];
        let am;
        while ((am = itemAnchorRe.exec(cand)) !== null) starts.push(am.index);

        for (let si = 0; si < starts.length; si++) {
          const segStart = starts[si];
          const segEnd = si + 1 < starts.length ? starts[si + 1] : cand.length;
          let chunk = cand.slice(segStart, segEnd).trim();
          const closeIdx = chunk.indexOf('}');
          if (closeIdx > 0) chunk = chunk.slice(0, closeIdx + 1);

          // Try plain JSON.parse on this single object first
          try {
            const single = JSON.parse(chunk.replace(/,\s*\}/g, '}'));
            if (single && typeof single === 'object') { recovered.push(single); continue; }
          } catch (es) {}

          // Key-boundary extraction: immune to unescaped quotes inside string values
          const inner = chunk.replace(/^\{/, '').replace(/\}\s*$/, '');
          const hits = [];
          let km;
          keyPattern.lastIndex = 0;
          while ((km = keyPattern.exec(inner)) !== null) {
            const kName = km[0].slice(1, km[0].indexOf('"', 1));
            hits.push({ key: kName, valStart: km.index + km[0].length, matchStart: km.index });
          }
          if (!hits.length) continue;

          const obj = {};
          for (let hi = 0; hi < hits.length; hi++) {
            const h = hits[hi];
            const rawEnd = hi + 1 < hits.length ? hits[hi + 1].matchStart : inner.length;
            let rawVal = inner.slice(h.valStart, rawEnd).trim().replace(/,\s*$/, '').trim();
            if (!rawVal) continue;
            if (rawVal.startsWith('"')) {
              const stripped = rawVal.endsWith('"') ? rawVal.slice(1, -1) : rawVal.slice(1);
              obj[h.key] = stripped.replace(/\\"/g, '"').replace(/\\n/g, ' ').trim();
            } else if (/^-?\d+(?:\.\d+)?$/.test(rawVal)) {
              obj[h.key] = Number(rawVal);
            } else if (rawVal === 'true' || rawVal === 'false') {
              obj[h.key] = (rawVal === 'true');
            } else if (rawVal !== 'null') {
              obj[h.key] = rawVal;
            }
          }
          if (obj.id !== undefined || obj.idx !== undefined) recovered.push(obj);
        }

        return { items: recovered, repaired: recovered.length > 0 };
      }

      function getStatus() { return cachedInfo; }
      function reset() { cachedInfo = null; }

      return { detect, prompt, measureTokens, parseJsonList, getStatus, reset, log };
    })();

    // Non-blocking startup probe so DevTools Console shows active AI engine immediately on load
    window.addEventListener('load', () => {
      setTimeout(() => {
        if (window.IrisAI) window.IrisAI.detect({ silent: false }).catch(() => {});
      }, 600);
    });

    // Stage 2: Gemma 4 / Built-in AI Token-Safe Catalog Audit OR Legacy Gemini Nano Extension Bridge
    async function runBatchedNanoSemanticAudit(liveData, market, existingIssues, onBatchDone) {
      const rules = (liveData && liveData.marketRules) || {};
      const aiInfo = await window.IrisAI.detect({ force: !window.IrisAI.getStatus() });

      // =========================================================================
      // PATH A: GEMMA 4 / DIRECT BUILT-IN AI (LOCAL_HOST or IN_PAGE_DIRECT)
      // Category-grouped Sibling Audit + Dynamic measureContextUsage() Batching
      // + Dedicated Duplicate & Constraint Option-Group Auditor
      // =========================================================================
      if (aiInfo.ok && (aiInfo.channel === 'LOCAL_HOST' || aiInfo.channel === 'IN_PAGE_DIRECT')) {
        const modelLabel = aiInfo.modelName || 'Gemma 4';
        const ctxWin = Number(aiInfo.contextWindow) || 9216;
        const products = (liveData && liveData.products) || [];
        const groups = (liveData && liveData.optionGroups) || [];
        const optionsList = (liveData && liveData.options) || [];
        function normStr(s) { return String(s || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().trim(); }
        const hasPkgGroup = groups.some(g => normStr(g.group_name_market) === 'embalagem de utilizacao unica');
        const semanticIssues = [];

        IrisSwarmMesh.setHealerModel(modelLabel, aiInfo.channel);
        IrisSwarmMesh.step('healer', 72, `${modelLabel}: Grouping categories & sizing context-safe batches (${ctxWin} ctx)...`, existingIssues.length);
        setAiScanProgress(72, `${modelLabel}: Auditing catalog...`);

        const catalogSchema = {
          type: 'object',
          properties: {
            issues: {
              type: 'array',
              items: {
                type: 'object',
                properties: {
                  id: { type: 'string' },
                  kind: {
                    type: 'string',
                    enum: [
                      'category_misplacement',
                      'price_outlier_or_unit',
                      'near_duplicate',
                      'missing_choice_og',
                      'missing_sibling_og',
                      'missing_veg_or_spicy',
                      'promo_or_deposit_leak',
                      'foreign_ui_or_translation'
                    ]
                  },
                  field: { type: 'string', enum: ['name_market', 'category', 'price', 'description_market', 'option_groups', 'tags'] },
                  suggested: { type: 'string' },
                  reason: { type: 'string' },
                  confidence: { type: 'number' }
                },
                required: ['id', 'kind', 'field', 'suggested', 'reason', 'confidence'],
                additionalProperties: false
              }
            }
          },
          required: ['issues'],
          additionalProperties: false
        };

        const allCategories = [...new Set(products.map(p => p.category || 'General'))].slice(0, 50);

        // 1. Pack products grouped by category so sibling dishes stay together in the same batch,
        // while small categories share a batch to avoid unnecessary AI round-trips.
        const catOrder = [];
        const catBuckets = new Map();
        products.forEach(p => {
          const catKey = normStr(p.category || 'General') || 'general';
          if (!catBuckets.has(catKey)) {
            catBuckets.set(catKey, []);
            catOrder.push(catKey);
          }
          catBuckets.get(catKey).push({
            id: p.product_uuid,
            cat: p.category || 'General',
            name: p.name_market || p.name_en || '',
            price: p.price || '0',
            desc: String(p.description_market || '').slice(0, 100),
            ogs: p.option_groups || '',
            tags: p.tags || ''
          });
        });

        const MAX_BATCH_ITEMS = ctxWin >= 16000 ? 28 : (ctxWin >= 8192 ? 12 : 8);
        const MAX_BATCH_CHARS = ctxWin >= 16000 ? 14000 : (ctxWin >= 8192 ? 5500 : 3500);
        const SAFE_TOKEN_CAP = Math.floor(ctxWin * 0.48);
        const batchQueue = [];
        let curBatch = [];
        let curChars = 0;

        const flushBatch = () => {
          if (curBatch.length > 0) {
            batchQueue.push(curBatch);
            curBatch = [];
            curChars = 0;
          }
        };

        catOrder.forEach(catKey => {
          const items = catBuckets.get(catKey) || [];
          const catChars = items.reduce((sum, it) => sum + JSON.stringify(it).length + 2, 0);
          // If adding this category would overflow current batch, start a new batch so siblings stay together
          if (curBatch.length > 0 && (curBatch.length + items.length > MAX_BATCH_ITEMS || curChars + catChars > MAX_BATCH_CHARS)) {
            flushBatch();
          }
          // If a single category is larger than one batch, slice it cleanly across consecutive batches
          items.forEach(it => {
            const itChars = JSON.stringify(it).length + 2;
            if (curBatch.length >= MAX_BATCH_ITEMS || (curBatch.length > 0 && curChars + itChars > MAX_BATCH_CHARS)) {
              flushBatch();
            }
            curBatch.push(it);
            curChars += itChars;
          });
        });
        flushBatch();

        window.IrisAI.log(
          aiInfo.tier === 'gemma4' ? 'gemma4' : 'nano',
          `Swarm Audit Stage 2 -> ${modelLabel} (${aiInfo.channel}) | ${products.length} product(s) across ${catOrder.length} category bucket(s), ${groups.length} option group(s) | ${batchQueue.length} initial category-grouped batch(es) | contextWindow=${ctxWin} (safe cap ${SAFE_TOKEN_CAP})`
        );

        const ALLOWED_CATALOG_KINDS = new Set([
          'category_misplacement',
          'price_outlier_or_unit',
          'near_duplicate',
          'missing_choice_og',
          'missing_sibling_og',
          'missing_veg_or_spicy',
          'promo_or_deposit_leak',
          'foreign_ui_or_translation'
        ]);
        const ALLOWED_CATALOG_FIELDS = new Set(['name_market', 'category', 'price', 'description_market', 'option_groups', 'tags']);

        const buildProductPrompt = (catalogSlice, batchIdx, totalEst) => {
          return `Audit this ${market} catalog batch (${batchIdx}/${totalEst}, grouped by category) and flag ONLY high-confidence defects (confidence >= 0.78). Keep "reason" concise (under 14 words):
Valid menu categories: ${JSON.stringify(allCategories)}
1. "category_misplacement": Product placed in wrong category (e.g., drink in Burgers, dessert in Sauces). Put true existing category in "suggested" (field="category").
2. "price_outlier_or_unit": 100x minor-unit error (e.g., 4500 vs 45.00) or portion inversion (0.33L drink priced higher than 1.5L). Put corrected price in "suggested" (field="price").
3. "near_duplicate": Same dish duplicated with slightly different formatting/diacritics (field="name_market").
4. "missing_choice_og": Description explicitly offers a choice ("chips or rice", "choose flavor", "ή", "või", "arba", "vai", "nebo", "lub", "sau", "alebo", "или", "або", "ou") but "ogs" is empty (field="option_groups").
5. "missing_sibling_og": Within the SAME category, at least 70% of similar dishes share a specific option group in "ogs" (e.g. "Choose Sauce", "Choose Size", "Cooking Preference"), yet this single sibling dish is missing it. NEVER flag drinks/sauces/desserts or unrelated dishes; require confidence >= 0.82. Put the missing option group name in "suggested" (field="option_groups").
6. "missing_veg_or_spicy": Main dish ingredients clearly show vegetarian/vegan, spicy${rules.forbidAlcohol ? '' : ', or cooked with alcohol (EXCEPT 0% beer)'} and "tags" is missing it (NEVER suggest vegetarian/vegan for drinks, desserts, sauces, or sides) (field="tags").
7. "promo_or_deposit_leak": Promo text ("NEW!", "-20%", "PROMO") or bottle deposit fees (SGR 0,50 RON, záloha) baked into item name (put clean name in "suggested", field="name_market").
8. "foreign_ui_or_translation": Untranslated scraper UI text leaking into local menu (e.g., "Vyberte variantu", "Choose 1") or Latin drink brand written in Cyrillic for UA/BG (field="name_market").
${market === 'PT' && hasPkgGroup ? '9. Flag main dishes/desserts/sides (NOT drinks/sauces) missing "Embalagem de Utilização Única" in "ogs" (kind="missing_choice_og", field="option_groups", suggested="Embalagem de Utilização Única").' : ''}

Return ONLY valid minified JSON (no markdown, no explanation, use {"issues":[]} if no defects). Return at most 10 highest-confidence issues. NEVER use double quotes inside text values (use single quotes '...' instead):
{"issues":[{"id":"exact_product_id","kind":"one_of_the_8_kinds","field":"name_market|category|price|description_market|option_groups|tags","suggested":"...","reason":"...","confidence":0.9}]}

Products:
${JSON.stringify(catalogSlice)}`;
        };

        let processedBatches = 0;
        let autoSplitCount = 0;
        while (batchQueue.length > 0) {
          const catalogSlice = batchQueue.shift();
          const totalEst = processedBatches + batchQueue.length + 1 + (groups.length > 0 ? 1 : 0);
          const catalogPrompt = buildProductPrompt(catalogSlice, processedBatches + 1, totalEst);

          // 2. Dynamic measureContextUsage() pre-flight guard (unconstrained measurement = instant ~5ms)
          if (catalogSlice.length > 6 && typeof window.IrisAI.measureTokens === 'function') {
            try {
              const meas = await window.IrisAI.measureTokens({ prompt: catalogPrompt });
              if (meas && meas.ok && typeof meas.tokens === 'number' && meas.tokens > SAFE_TOKEN_CAP) {
                const mid = Math.ceil(catalogSlice.length / 2);
                batchQueue.unshift(catalogSlice.slice(mid));
                batchQueue.unshift(catalogSlice.slice(0, mid));
                autoSplitCount++;
                window.IrisAI.log(
                  'info',
                  `Dynamic batch split #${autoSplitCount}: measured ${meas.tokens}/${ctxWin} tokens (> ${SAFE_TOKEN_CAP} safe cap) -> splitting ${catalogSlice.length} items into ${mid} + ${catalogSlice.length - mid}`
                );
                continue;
              }
            } catch (me) {}
          }

          processedBatches++;
          const totalAfter = processedBatches + batchQueue.length + (groups.length > 0 ? 1 : 0);
          const pct = 74 + Math.round((processedBatches / Math.max(1, totalAfter)) * 21);
          const batchMsg = `${modelLabel} batch ${processedBatches}/${totalAfter}: siblings, pricing, tags & market rules...`;
          IrisSwarmMesh.step('healer', pct, batchMsg, existingIssues.length + semanticIssues.length);
          setAiScanProgress(pct, `${modelLabel} batch ${processedBatches}/${totalAfter}...`);

          try {
            const res = await window.IrisAI.prompt({
              task: `SWARM_AUDIT_${processedBatches}_OF_${totalAfter}`,
              prompt: catalogPrompt,
              timeoutMs: processedBatches === 1 ? 90000 : 75000,
              skipMeasure: true
            });
            const activeModel = (res && res.modelName) || modelLabel;
            if (activeModel !== modelLabel) IrisSwarmMesh.setHealerModel(activeModel, aiInfo.channel);

            const parsedRes = window.IrisAI.parseJsonList(res && res.value, 'issues', ['id', 'kind', 'field', 'suggested', 'reason', 'confidence']);
            if (parsedRes.repaired) {
              window.IrisAI.log('info', `Batch ${processedBatches}: auto-repaired minor JSON formatting and recovered ${parsedRes.items.length} finding(s).`);
            }
            const batchCards = [];
            parsedRes.items.forEach(f => {
              if (!f || !ALLOWED_CATALOG_KINDS.has(f.kind)) return;
              const minConf = f.kind === 'missing_sibling_og' ? 0.82 : 0.78;
              if (f.confidence != null && Number(f.confidence) < minConf) return;
              const prod = products.find(p => p.product_uuid === f.id);
              if (!prod) return;

              const fieldKey = ALLOWED_CATALOG_FIELDS.has(f.field) ? f.field : 'name_market';
              const rawSuggested = String(f.suggested || '').trim();
              // Guardrail for missing_sibling_og: skip if product already has the suggested option group
              if (f.kind === 'missing_sibling_og') {
                const sugNorm = normStr(rawSuggested);
                const curOgsNorm = normStr(prod.option_groups || '');
                if (!sugNorm || curOgsNorm.includes(sugNorm)) return;
              }
              // Strict no-op guard for category_misplacement: never suggest the same category the item already has
              if (f.kind === 'category_misplacement' || fieldKey === 'category') {
                if (!rawSuggested || normStr(rawSuggested) === normStr(prod.category || '')) return;
              }
              // Strict no-op guard for tags: strip already-present tags and skip if nothing new remains
              let finalSuggested = rawSuggested;
              if (fieldKey === 'tags') {
                const existingTags = String(prod.tags || '').split(',').map(t => t.trim().toLowerCase()).filter(Boolean);
                const newTags = rawSuggested.split(',').map(t => t.trim()).filter(t => t && !existingTags.includes(t.toLowerCase()));
                if (!newTags.length) return;
                finalSuggested = newTags.join(', ');
              }
              // Strict no-op guard for cell edits: never emit a card whose suggested text equals the current cell text
              if (['name_market', 'price', 'description_market'].includes(fieldKey) && rawSuggested && rawSuggested === String(prod[fieldKey] || '').trim()) {
                return;
              }
              const alreadyFlagged = existingIssues.some(ex => ex.uuid === f.id && ex.fieldKey === fieldKey)
                || semanticIssues.some(ex => ex.uuid === f.id && ex.fieldKey === fieldKey);
              if (alreadyFlagged) return;

              const isTag = fieldKey === 'tags';
              const isManualOnly = (f.kind === 'missing_sibling_og' || f.kind === 'missing_choice_og' || f.kind === 'near_duplicate');
              const isSafeCellEdit = !isManualOnly && ['name_market', 'category', 'price', 'description_market'].includes(fieldKey) && finalSuggested !== '';
              const curVal = isTag ? (prod.tags || '(none)') : String(prod[fieldKey] || '(empty)');

              const card = {
                engine: 'ai',
                aiModel: activeModel,
                aiChannel: aiInfo.channel,
                severity: f.kind === 'price_outlier_or_unit' ? 'high' : (f.kind === 'missing_sibling_og' ? 'low' : 'medium'),
                type: `${activeModel} · ${f.kind.replace(/_/g, ' ')}`,
                uuid: f.id,
                sheet: 'Product_List',
                fieldKey: fieldKey,
                item: prod.name_market || prod.name_en,
                beforeVal: curVal,
                afterVal: finalSuggested || 'Review required',
                msg: f.reason || `Semantic defect detected by ${activeModel}.`,
                fix: (isTag && finalSuggested) ? 'add_tag' : (isSafeCellEdit ? 'edit_cell' : 'manual'),
                val: finalSuggested,
                newVal: finalSuggested
              };
              semanticIssues.push(card);
              batchCards.push(card);
            });
            if (batchCards.length > 0 && typeof onBatchDone === 'function') onBatchDone(batchCards);
          } catch (e) {
            console.warn(`[IRIS AI] ${modelLabel} catalog audit batch ${processedBatches} skipped:`, e);
          }
        }

        // 3. Dedicated Duplicate & Constraint Option-Group Auditor (1 focused Gemma 4 call)
        if (groups.length > 0) {
          IrisSwarmMesh.step('healer', 95, `${modelLabel}: Auditing ${groups.length} Option Group(s) for duplicates & constraint mismatches...`, existingIssues.length + semanticIssues.length);
          setAiScanProgress(95, `${modelLabel}: Option-Group Auditor...`);

          const optById = new Map();
          const optByName = new Map();
          optionsList.forEach(o => {
            if (o.option_uuid) optById.set(o.option_uuid, o);
            if (o.sku) optById.set(o.sku, o);
            if (o.option_name_market) optByName.set(normStr(o.option_name_market), o);
          });

          const groupAuditSlice = groups.slice(0, 60).map(g => {
            const optIds = Array.isArray(g._internal_linked_opts) && g._internal_linked_opts.length > 0
              ? g._internal_linked_opts
              : optionsList.filter(o => Array.isArray(o._internal_linked_grps) && o._internal_linked_grps.includes(g.group_uuid)).map(o => o.option_uuid);
            const sampleOpts = [];
            if (optIds.length > 0) {
              optIds.slice(0, 6).forEach(oid => {
                const o = optById.get(oid);
                if (o) sampleOpts.push(`${o.option_name_market || o.option_name_en || oid}:${o.price_mod || '0'}`);
              });
            } else if (Array.isArray(g.linked_options)) {
              g.linked_options.slice(0, 6).forEach(oname => {
                const o = optByName.get(normStr(oname));
                sampleOpts.push(`${oname}:${o ? (o.price_mod || '0') : '?'}`);
              });
            }
            return {
              id: g.group_uuid,
              name: g.group_name_market || g.group_name_en || '',
              type: g.type || 'multiselect',
              min: Number(g.min) || 0,
              max: Number(g.max_total) || 0,
              each: Number(g.each_max) || 1,
              optCount: optIds.length || (Array.isArray(g.linked_options) ? g.linked_options.length : 0),
              opts: sampleOpts
            };
          });

          const ogAuditSchema = {
            type: 'object',
            properties: {
              issues: {
                type: 'array',
                items: {
                  type: 'object',
                  properties: {
                    id: { type: 'string' },
                    kind: {
                      type: 'string',
                      enum: ['duplicate_option_group', 'option_constraint_logic', 'title_constraint_mismatch']
                    },
                    field: { type: 'string', enum: ['group_name_market', 'min', 'max_total', 'type'] },
                    suggested: { type: 'string' },
                    reason: { type: 'string' },
                    confidence: { type: 'number' }
                  },
                  required: ['id', 'kind', 'field', 'suggested', 'reason', 'confidence'],
                  additionalProperties: false
                }
              }
            },
            required: ['issues'],
            additionalProperties: false
          };

          const ALLOWED_OG_KINDS = new Set(['duplicate_option_group', 'option_constraint_logic', 'title_constraint_mismatch']);
          const ALLOWED_OG_FIELDS = new Set(['group_name_market', 'min', 'max_total', 'type']);

          const buildOgPrompt = (slice) => `Audit these ${market} menu Option Groups (each option shows "Name:Price") and flag ONLY high-confidence structural defects. Keep "reason" concise (under 14 words):
1. "duplicate_option_group" (confidence >= 0.85, field="group_name_market"): Two option groups have the same purpose AND virtually identical options AND identical prices (e.g. "Choose Drink" vs "Drink Choice" with the same drinks and prices). CRITICAL GUARDRAIL: NEVER flag as duplicate if option prices differ (e.g. Small Pizza toppings +1.00 vs Large Pizza toppings +2.00) or if names indicate different sizes/tiers/portions! Put "Review merge with: <other group name>" in "suggested".
2. "option_constraint_logic" (confidence >= 0.80, field="min"): Impossible constraint where min > optCount, or (max > 0 && min > max), or (min > 0 && optCount === 0). Put recommended fix in "suggested".
3. "title_constraint_mismatch" (confidence >= 0.80, field="min" or "max_total"): Group title contradicts its numeric limits (e.g. title says "Optional" / "Opcional" / "Volitelné" yet min > 0, OR title says "Choose up to 3" / "Escolha até 3" yet max === 1 or type === "single"). Put recommended value in "suggested".

Return ONLY valid minified JSON (no markdown, no explanation, use {"issues":[]} if none). NEVER use double quotes inside text values (use single quotes '...' instead):
{"issues":[{"id":"exact_group_id","kind":"duplicate_option_group|option_constraint_logic|title_constraint_mismatch","field":"group_name_market|min|max_total|type","suggested":"...","reason":"...","confidence":0.9}]}

OptionGroups:
${JSON.stringify(slice)}`;

          // Chunk Option Groups into snappy ~20-group slices so local GPU never stalls on 60 groups at once
          const OG_SLICE_SIZE = 20;
          const ogSlices = [];
          for (let oi = 0; oi < groupAuditSlice.length; oi += OG_SLICE_SIZE) {
            ogSlices.push(groupAuditSlice.slice(oi, oi + OG_SLICE_SIZE));
          }

          let ogFindingsCount = 0;
          for (let ogIdx = 0; ogIdx < ogSlices.length; ogIdx++) {
            try {
              const res = await window.IrisAI.prompt({
                task: ogSlices.length > 1 ? `SWARM_OG_AUDIT_${ogIdx + 1}_OF_${ogSlices.length}` : 'SWARM_OG_AUDIT',
                prompt: buildOgPrompt(ogSlices[ogIdx]),
                timeoutMs: 75000,
                skipMeasure: true
              });
              const activeModel = (res && res.modelName) || modelLabel;
              const parsedOg = window.IrisAI.parseJsonList(res && res.value, 'issues', ['id', 'kind', 'field', 'suggested', 'reason', 'confidence']);
              if (parsedOg.repaired) {
                window.IrisAI.log('info', `Option-Group slice ${ogIdx + 1}: auto-repaired minor JSON formatting and recovered ${parsedOg.items.length} finding(s).`);
              }
              const ogCards = [];
              parsedOg.items.forEach(f => {
                if (!f || !ALLOWED_OG_KINDS.has(f.kind)) return;
                const minConf = f.kind === 'duplicate_option_group' ? 0.85 : 0.80;
                if (f.confidence != null && Number(f.confidence) < minConf) return;
                const grp = groups.find(g => g.group_uuid === f.id);
                if (!grp) return;

                const fieldKey = ALLOWED_OG_FIELDS.has(f.field) ? f.field : 'min';
                const alreadyFlagged = existingIssues.some(ex => ex.uuid === f.id && ex.fieldKey === fieldKey)
                  || semanticIssues.some(ex => ex.uuid === f.id && ex.fieldKey === fieldKey);
                if (alreadyFlagged) return;

                const curVal = fieldKey === 'group_name_market'
                  ? (grp.group_name_market || grp.group_name_en || '(empty)')
                  : `${fieldKey}=${grp[fieldKey] != null ? grp[fieldKey] : '(empty)'} (min:${grp.min}, max:${grp.max_total}, opts:${(grp.linked_options || []).length})`;

                const card = {
                  engine: 'ai',
                  aiModel: activeModel,
                  aiChannel: aiInfo.channel,
                  severity: f.kind === 'option_constraint_logic' ? 'high' : 'medium',
                  type: `${activeModel} · ${f.kind.replace(/_/g, ' ')}`,
                  uuid: f.id,
                  sheet: '2_OptionGroups',
                  fieldKey: fieldKey,
                  item: grp.group_name_market || grp.group_name_en || f.id,
                  beforeVal: curVal,
                  afterVal: f.suggested || 'Manual review recommended',
                  msg: f.reason || `Option group anomaly detected by ${activeModel}.`,
                  fix: 'manual',
                  val: f.suggested || '',
                  newVal: f.suggested || ''
                };
                semanticIssues.push(card);
                ogCards.push(card);
                ogFindingsCount++;
              });
              if (ogCards.length > 0 && typeof onBatchDone === 'function') onBatchDone(ogCards);
            } catch (e) {
              console.warn(`[IRIS AI] ${modelLabel} Option-Group Auditor slice ${ogIdx + 1} skipped:`, e);
            }
          }
          window.IrisAI.log(
            aiInfo.tier === 'gemma4' ? 'gemma4' : 'nano',
            `Option-Group Auditor Complete -> ${modelLabel} inspected ${groupAuditSlice.length} group(s), found ${ogFindingsCount} structural/duplicate finding(s).`
          );
        }

        window.IrisAI.log(
          aiInfo.tier === 'gemma4' ? 'gemma4' : 'nano',
          `Swarm Audit Stage 2 Complete -> ${modelLabel} (${aiInfo.channel}) ran ${processedBatches} product batch(es)${autoSplitCount ? ` (${autoSplitCount} dynamic split)` : ''} and produced ${semanticIssues.length} AI finding(s).`
        );
        return semanticIssues;
      }

      // =========================================================================
      // PATH B: LEGACY EXTENSION BRIDGE (GEMINI NANO) OR OFFLINE (NON-AI USERS)
      // =========================================================================
      if (!rules.enableNanoSemantic) {
        IrisSwarmMesh.setHealerOffline();
        return [];
      }
      if (!aiInfo.ok || aiInfo.channel !== 'EXTENSION_BRIDGE') {
        IrisSwarmMesh.setHealerOffline();
        return [];
      }

      IrisSwarmMesh.setHealerModel('Gemini Nano', 'EXTENSION_BRIDGE');
      window.IrisAI.log('nano', `Swarm Audit Stage 2 -> Gemini Nano (EXTENSION_BRIDGE) | 6-item batched scan`);

      const products = (liveData && liveData.products) || [];
      function normStr(s) { return String(s || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().trim(); }
      const hasPkgGroup = (liveData.optionGroups || []).some(g => normStr(g.group_name_market) === 'embalagem de utilizacao unica');

      const BATCH_SIZE = 6;
      const totalBatches = Math.ceil(products.length / BATCH_SIZE);
      const semanticIssues = [];

      for (let b = 0; b < totalBatches; b++) {
        const pct = 74 + Math.round(((b + 1) / Math.max(1, totalBatches)) * 22);
        const batchLabel = `Gemini Nano batch ${b + 1}/${totalBatches}: choices, ingredients & translations...`;
        setAiScanProgress(pct, `Gemini Nano batch ${b + 1}/${totalBatches}...`);
        IrisSwarmMesh.step('healer', pct, batchLabel, existingIssues.length + semanticIssues.length);

        const slice = products.slice(b * BATCH_SIZE, (b + 1) * BATCH_SIZE).map(p => ({
          id: p.product_uuid,
          name: p.name_market || p.name_en,
          cat: p.category,
          desc: String(p.description_market || '').slice(0, 220),
          ogs: p.option_groups || '',
          tags: p.tags || ''
        }));

        const prompt = `You are a ${market} food-menu QA auditor. Inspect these ${slice.length} menu items and flag ONLY clear semantic errors:
1. "missing_choice_og": Description explicitly offers a choice (e.g. "chips or rice", "choose flavor", "ή", "επιλέξτε", "või", "vali", "arba", "pasirinkite", "vai", "izvēlies", "və ya", "seçimi", "rýže nebo brambory", "na výběr", "ryż lub ziemniaki", "orez sau cartofi", "ryža alebo zemiaky", "ориз или картофи", "рис або картопля", "arroz ou batata") but "ogs" is empty.
2. "missing_veg_or_spicy": Main dish ingredients clearly show vegetarian/vegan, spicy (καυτερό/πικάντικο/vürtsikas/terav/aštrus/aštri/ass/pikants/acılı/pálivé/ostré/spicy/hot/pepper/ostre/pikantne/picant/pikantné/štipľavé/люто/гострий/picante)${rules.forbidAlcohol ? '' : ', or cooked/served with alcohol ("alco", EXCEPT non-alcoholic beer)'} and "tags" is missing it (NEVER suggest vegetarian/vegan for drinks, desserts, sauces, or sides).
${market === 'PT' && hasPkgGroup ? '3. "missing_pkg_pt": Item is a main dish, dessert, or side (NOT a drink/sauce) and "ogs" lacks "Embalagem de Utilização Única".' : ''}
${market === 'UA' || market === 'BG' ? '3. "cyrillic_drink_brand": Item is an international drink written in Cyrillic instead of Latin script (suggest the Latin brand name in "suggested").' : ''}
${market === 'CZ' ? '3. "untranslated_en_cz": Item name/description/category contains untranslated English menu terms (e.g. "Main Courses", "Chicken", "With", "Sides") that should be translated into Czech (ignore international brand names like Coca-Cola).' : ''}
${market === 'LT' ? '3. "missing_bulky_lt": Item is electronics, clothing, ceramics, big retail item, pizza 35-42cm, or sushi set >= 24 pcs and "tags" lacks "bulky".' : ''}

Return ONLY a minified JSON array (or [] if none):
[{"id":"...","kind":"missing_choice_og|missing_veg_or_spicy|missing_pkg_pt|cyrillic_drink_brand|untranslated_en_cz|missing_bulky_lt","suggested":"...","reason":"..."}]

Items:
${JSON.stringify(slice)}`;

        try {
          const raw = await askGeminiBridge(prompt, 'IRIS_MARKET_AUDIT_BATCH', 20000);
          if (!raw || typeof raw !== 'string' || raw.startsWith('ERROR:')) continue;
          const cleaned = raw.replace(/```json/gi, '').replace(/```/g, '').trim();
          const m = cleaned.match(/\[[\s\S]*\]/);
          if (!m) continue;
          const findings = JSON.parse(m[0]);
          if (!Array.isArray(findings)) continue;

          const batchCards = [];
          findings.forEach(f => {
            const prod = products.find(p => p.product_uuid === f.id);
            if (!prod) return;
            const isTag = f.kind === 'missing_veg_or_spicy' || f.kind === 'missing_bulky_lt';
            const isNameEdit = f.kind === 'cyrillic_drink_brand' || f.kind === 'untranslated_en_cz';
            const fieldKey = isTag ? 'tags' : (isNameEdit ? 'name_market' : 'option_groups');
            const alreadyFlagged = existingIssues.some(ex => ex.uuid === prod.product_uuid && ex.fieldKey === fieldKey);
            if (alreadyFlagged) return;

            const sugVal = f.kind === 'missing_bulky_lt' ? 'bulky' : (f.suggested || '');
            const card = {
              engine: 'ai',
              aiModel: 'Gemini Nano',
              aiChannel: 'EXTENSION_BRIDGE',
              severity: f.kind === 'untranslated_en_cz' ? 'low' : 'medium',
              type: isTag ? 'Nano Tag Hint' : (f.kind === 'untranslated_en_cz' ? 'Nano CZ Translation Hint' : (f.kind === 'cyrillic_drink_brand' ? 'Nano Latin Brand Hint' : (f.kind === 'missing_pkg_pt' ? 'Nano PT Packaging Hint' : 'Nano Choice OG Hint'))),
              uuid: prod.product_uuid,
              sheet: 'Product_List',
              fieldKey: fieldKey,
              item: prod.name_market || prod.name_en,
              beforeVal: isTag ? (prod.tags || '(none)') : (isNameEdit ? prod.name_market : (prod.option_groups || '(none)')),
              afterVal: sugVal || 'Review required',
              msg: f.reason || 'Semantic anomaly detected by Gemini Nano.',
              fix: (isTag && sugVal) ? 'add_tag' : (f.kind === 'cyrillic_drink_brand' && sugVal ? 'edit_cell' : 'manual'),
              val: sugVal,
              newVal: sugVal
            };
            semanticIssues.push(card);
            batchCards.push(card);
          });

          if (batchCards.length > 0 && typeof onBatchDone === 'function') {
            onBatchDone(batchCards);
          }
        } catch (e) {
          console.warn('[IRIS AI] Gemini Nano audit batch skipped:', e);
        }
      }

      window.IrisAI.log('nano', `Swarm Audit Stage 2 Complete -> Gemini Nano (EXTENSION_BRIDGE) produced ${semanticIssues.length} AI finding(s).`);
      return semanticIssues;
    }

    // ✅ INTERACTIVE TWO-STAGE AUDIT PIPELINE (Visual Swarm Mesh + Deterministic + Batched Gemini Nano)
    async function runQualityCheck(opts) {
      opts = opts || {};
      const silent = !!opts.silent;
      const showMeshHud = !silent || !!opts.autoAudit;
      const btn = document.getElementById('btnQA');
      const topBtn = document.getElementById('btnHeaderQA');
      const topText = document.getElementById('btnHeaderQAText');
      const resultContainer = document.getElementById('qa-results');
      const badge = document.getElementById('qa-badge');
      const market = (document.getElementById('importMarket') && document.getElementById('importMarket').value) || 'PT';
      const pulseDelay = (ms) => showMeshHud ? new Promise(r => setTimeout(r, ms)) : Promise.resolve();

      window._auditBusy = true;
      if (btn) { btn.innerText = "Checking..."; btn.disabled = true; }
      if (topBtn) topBtn.disabled = true;
      if (topText) topText.textContent = "Auditing...";
      setAiScanProgress(12, `Stage 1: Checking ${market} rules...`);
      if (showMeshHud) IrisSwarmMesh.open(market);

      if (resultContainer) { resultContainer.innerHTML = ''; resultContainer.classList.add('hidden'); }
      if (badge) badge.classList.add('hidden');
      setCloudSyncStatus('saving');
      setStatus("Running Stage 1 deterministic market checks...");

      google.script.run.withSuccessHandler(async (liveSpreadsheetData) => {
          if (!liveSpreadsheetData || !liveSpreadsheetData.products || liveSpreadsheetData.products.length === 0) {
              window._auditBusy = false;
              setAiScanProgress(100);
              if (showMeshHud) IrisSwarmMesh.close(0);
              if (!silent) alert("⚠️ No data present in the spreadsheet to audit.");
              if (btn) { btn.innerText = "Run Check"; btn.disabled = false; }
              if (topBtn) topBtn.disabled = false;
              if (topText) topText.textContent = "Run Audit";
              setCloudSyncStatus('saved');
              return;
          }

          window._rawComplianceItemsInput = liveSpreadsheetData.products;
          if (showMeshHud) {
            IrisSwarmMesh.step('extractor', 26, 'Cross-checking Source 2 items, duplicates & deposit math...', 0);
            await pulseDelay(240);
          }

          const stage1Issues = runDeterministicMarketAudit(liveSpreadsheetData, market);

          if (showMeshHud) {
            IrisSwarmMesh.step('auditor', 44, `Enforcing ${market} restrictions, age gates & tag rules...`, stage1Issues.length);
            await pulseDelay(240);
            IrisSwarmMesh.step('brain', 60, 'Validating orthography, casing, weights & legal SOPs...', stage1Issues.length);
            await pulseDelay(220);
          }

          google.script.run.withSuccessHandler(async (data) => {
              const legacyIssues = enrichLegacyServerIssues(data.issues || [], liveSpreadsheetData).filter(leg =>
                !stage1Issues.some(s1 => s1.uuid && leg.uuid && s1.uuid === leg.uuid && s1.fieldKey === leg.fieldKey)
              );
              let combinedIssues = consolidateAuditIssues([...stage1Issues, ...legacyIssues]);

              // Render Stage 1 deterministic results immediately
              renderUnifiedAuditCards(combinedIssues, []);
              syncCellHintsFromIssues(combinedIssues);
              setAiScanProgress(70, 'Stage 2: Checking Local AI (Gemma 4 / Nano)...');

              // Run Stage 2 Local AI (Gemma 4 / Gemini Nano) semantic audit in background
              const nanoIssues = await runBatchedNanoSemanticAudit(liveSpreadsheetData, market, combinedIssues, (newBatchCards) => {
                combinedIssues = consolidateAuditIssues(combinedIssues.concat(newBatchCards));
                renderUnifiedAuditCards(combinedIssues, []);
                syncCellHintsFromIssues(combinedIssues);
              });

              window._auditHasResult = true;
              window._auditBusy = false;
              setAiScanProgress(100);
              if (showMeshHud) {
                IrisSwarmMesh.close(combinedIssues.length);
                await pulseDelay(380);
              }
              if (btn) { btn.innerText = "Run Check"; btn.disabled = false; }
              if (topBtn) topBtn.disabled = false;
              if (topText) topText.textContent = "Run Audit";
              setCloudSyncStatus('saved');
              setStatus("Ready");

              const totalIssuesCount = combinedIssues.length;
              const sidebarBadge = document.getElementById('sidebar-qa-badge');
              const hBadge = document.getElementById('header-qa-badge');
              const qChip = document.getElementById('stat-qa-chip');

              if (totalIssuesCount === 0) {
                  setStatus("Quality Check Passed!");
                  if (badge) {
                    badge.textContent = "0 Issues";
                    badge.className = "px-2 py-0.5 bg-green-100 text-green-700 text-xs rounded-full font-bold";
                    badge.classList.remove('hidden');
                  }
                  if (sidebarBadge) sidebarBadge.classList.add('hidden');
                  if (hBadge) hBadge.classList.add('hidden');
                  if (qChip) {
                    qChip.className = "bg-emerald-50 text-emerald-700 px-2.5 py-1 rounded-md font-bold flex items-center gap-1 border border-emerald-200 hover:bg-emerald-100 cursor-pointer transition-colors";
                    qChip.innerHTML = `✅ 0 Issues · ${market}`;
                  }
                  irisRefreshAuditUi();
                  if (!silent) alert(`✅ All data compliant for ${market}! No adjustments needed.`);
              } else {
                  setStatus(`Found ${totalIssuesCount} hint(s) / issue(s) for ${market}.`);
                  if (badge) {
                    badge.textContent = `${totalIssuesCount} Issues`;
                    badge.className = "px-2 py-0.5 bg-red-100 text-red-700 text-xs rounded-full font-bold";
                    badge.classList.remove('hidden');
                  }
                  if (sidebarBadge) {
                    sidebarBadge.textContent = `${totalIssuesCount} Issues`;
                    sidebarBadge.classList.remove('hidden');
                  }
                  if (hBadge) {
                    hBadge.textContent = totalIssuesCount;
                    hBadge.classList.remove('hidden');
                  }
                  if (qChip) {
                    qChip.className = "bg-amber-50 text-amber-800 px-2.5 py-1 rounded-md font-bold flex items-center gap-1 border border-amber-300 hover:bg-amber-100 cursor-pointer transition-colors";
                    qChip.innerHTML = `⚠️ ${totalIssuesCount} Hints / Issues`;
                  }
                  irisRefreshAuditUi();
                  if (!silent) irisOpenAuditModal();
                  else showToast(`✨ Auto-Audit (${market}): ${totalIssuesCount} suggestion(s) ready — click the top badge to review.`);
              }
          }).withFailureHandler(irisAuditFailed).runQualityCheck();

      }).withFailureHandler(irisAuditFailed).getAirtableData();
    }

    // Batch-approve all currently visible deterministic/safe auto-fixes in sequential server chunks (ZERO concurrent invocation storms)
    async function approveAllSafeAuditFixes() {
      const safeBtns = Array.from(document.querySelectorAll('#qa-results button[data-safe-autofix="true"]'))
        .filter(btn => !(btn._auditCard && btn._auditCard.classList.contains('hidden')));
      if (!safeBtns.length) {
        showToast("No automatic fixes remaining in the current view.");
        return;
      }

      const batchBtn = document.getElementById('btn-approve-all-safe');
      if (batchBtn) {
        batchBtn.disabled = true;
        batchBtn.innerHTML = `⏳ Applying ${safeBtns.length} fix(es)...`;
      }
      setCloudSyncStatus('saving');
      setStatus(`Applying ${safeBtns.length} safe fix(es) in batch...`);

      const standardEntries = [];
      const fallbackEntries = [];

      safeBtns.forEach(btn => {
        const issue = btn._auditIssue;
        const card = btn._auditCard;
        if (!issue) return;
        btn.disabled = true;
        if (card) card.style.opacity = '0.5';
        const isNativeBatchable = IRIS_CELL_FIXES.indexOf(issue.fix) > -1 || ['create_bag_fee_pt', 'ensure_age_gate_18', 'title_case', 'sentence_case'].includes(issue.fix);
        if (isNativeBatchable) standardEntries.push({ issue, card, btn });
        else fallbackEntries.push({ issue, card, btn });
      });

      const runChunk = (chunkIssues) => new Promise((resolve, reject) => {
        google.script.run
          .withSuccessHandler(res => resolve(res))
          .withFailureHandler(err => reject(err))
          .applyFixes(JSON.stringify(chunkIssues));
      });

      let appliedTotal = 0;
      let failedChunks = 0;
      const CHUNK_SIZE = 60;

      for (let i = 0; i < standardEntries.length; i += CHUNK_SIZE) {
        const chunkEntries = standardEntries.slice(i, i + CHUNK_SIZE);
        const chunkPayload = chunkEntries.map(e => e.issue);
        if (batchBtn) {
          batchBtn.innerHTML = `⏳ Applying ${Math.min(i + CHUNK_SIZE, standardEntries.length)}/${safeBtns.length}...`;
        }
        try {
          await runChunk(chunkPayload);
          chunkEntries.forEach(({ issue, card }) => {
            appliedTotal++;
            if (issue.uuid && issue.fieldKey && window._irisCellHintsMap) {
              window._irisCellHintsMap.delete(`${issue.uuid}|${issue.fieldKey}`);
            }
            if (card) {
              card.classList.add('iris-ai-card-resolved');
              card.remove();
            }
          });
        } catch (err) {
          failedChunks++;
          console.error('[IRIS Batch Fix] Chunk failed:', err);
          chunkEntries.forEach(({ card, btn }) => {
            if (card) card.style.opacity = '1';
            if (btn) btn.disabled = false;
          });
        }
      }

      // Run any non-standard legacy transition-patch cards strictly sequentially (1 at a time)
      for (let j = 0; j < fallbackEntries.length; j++) {
        const { issue, card, btn } = fallbackEntries[j];
        try {
          await new Promise((resolve) => {
            applyFix(issue, card);
            setTimeout(resolve, 900);
          });
          appliedTotal++;
        } catch (e) {
          if (card) card.style.opacity = '1';
          if (btn) btn.disabled = false;
        }
      }

      const remainingBtns = document.querySelectorAll('#qa-results button[data-safe-autofix="true"]').length;
      if (batchBtn) {
        batchBtn.disabled = false;
        batchBtn.style.display = remainingBtns > 0 ? 'inline-flex' : 'none';
        batchBtn.innerHTML = `✨ Approve All Safe Fixes (${remainingBtns})`;
      }

      irisRefreshAuditUi();
      setCloudSyncStatus('saved');
      setStatus(failedChunks ? `Applied ${appliedTotal} fix(es) (${failedChunks} chunk failed — retry remaining).` : `Applied ${appliedTotal} fix(es) cleanly.`);
      showToast(failedChunks ? `⚠️ Applied ${appliedTotal} fix(es); ${remainingBtns} remaining.` : `✅ Applied ${appliedTotal} fix(es) in batch!`);

      // Reload spreadsheet state EXACTLY ONCE at the end
      loadData();
    }

    // ✅ UNIVERSAL AUDIT CARD CONSOLIDATOR:
    // Merges multiple suggestions targeting the exact same (sheet, uuid, fieldKey) into ONE ultimate card
    // so applying fixes never overwrites or destroys an earlier correction on the same field.
    function mergeNonOverlappingTextFixes(baseStr, valA, valB) {
      const base = String(baseStr || '');
      const a = String(valA || '');
      const b = String(valB || '');
      if (a === b) return a;
      if (!base) return b || a;

      const diffSpan = (src, dst) => {
        let s = 0;
        const minLen = Math.min(src.length, dst.length);
        while (s < minLen && src[s] === dst[s]) s++;
        let eSrc = src.length;
        let eDst = dst.length;
        while (eSrc > s && eDst > s && src[eSrc - 1] === dst[eDst - 1]) {
          eSrc--;
          eDst--;
        }
        return { start: s, end: eSrc, rep: dst.slice(s, eDst) };
      };

      const dA = diffSpan(base, a);
      const dB = diffSpan(base, b);

      // Non-overlapping edits (e.g. leading capitalization [0..1] + trailing dot [len..len])
      if (dA.end <= dB.start) {
        return base.slice(0, dA.start) + dA.rep + base.slice(dA.end, dB.start) + dB.rep + base.slice(dB.end);
      }
      if (dB.end <= dA.start) {
        return base.slice(0, dB.start) + dB.rep + base.slice(dB.end, dA.start) + dA.rep + base.slice(dA.end);
      }
      // Fallback for overlapping edits: keep the later/more complete value
      return b;
    }

    function consolidateAuditIssues(issues) {
      if (!Array.isArray(issues) || issues.length <= 1) return Array.isArray(issues) ? issues.slice() : [];
      const sevRank = { high: 3, medium: 2, low: 1 };
      const out = [];
      const clearDescKeys = new Set();

      // Pre-scan clear_desc so we don't also keep casing/punctuation edits for a description being cleared
      issues.forEach(iss => {
        if (iss && iss.fix === 'clear_desc' && iss.uuid && iss.fieldKey) {
          clearDescKeys.add(`${iss.sheet || 'Product_List'}|${iss.uuid}|${iss.fieldKey}`);
        }
      });

      const slotMap = new Map(); // key -> index in out
      const mergeMeta = (target, next) => {
        // Combine unique badge titles
        const existingTypes = String(target.type || '').split(' + ').map(s => s.trim()).filter(Boolean);
        const nextTypes = String(next.type || '').split(' + ').map(s => s.trim()).filter(Boolean);
        nextTypes.forEach(t => { if (!existingTypes.includes(t)) existingTypes.push(t); });
        target.type = existingTypes.join(' + ');

        // Combine unique explanations cleanly
        const existingMsgs = String(target.msg || '').split(' · ').map(s => s.trim()).filter(Boolean);
        const nextMsgs = String(next.msg || '').split(' · ').map(s => s.trim()).filter(Boolean);
        nextMsgs.forEach(m => { if (!existingMsgs.includes(m)) existingMsgs.push(m); });
        target.msg = existingMsgs.join(' · ');

        // Escalate severity to highest
        if ((sevRank[next.severity] || 0) > (sevRank[target.severity] || 0)) target.severity = next.severity;
        if (next.engine === 'ai' && target.engine !== 'ai') {
          target.engine = 'ai';
          target.aiModel = next.aiModel || target.aiModel;
          target.aiChannel = next.aiChannel || target.aiChannel;
        }
      };

      issues.forEach(raw => {
        if (!raw) return;
        const iss = Object.assign({}, raw);
        const cellKey = (iss.uuid && iss.fieldKey) ? `${iss.sheet || 'Product_List'}|${iss.uuid}|${iss.fieldKey}` : '';

        // If clear_desc exists for this description cell, skip edit_cell fixes on the same cell
        if (cellKey && iss.fix === 'edit_cell' && clearDescKeys.has(cellKey)) return;

        // Only merge compatible executable fixes targeting the exact same cell
        const isMergeable = cellKey && iss.type !== 'Vulgarity' && (iss.fix === 'edit_cell' || iss.fix === 'add_tag' || iss.fix === 'remove_tag');
        if (!isMergeable) {
          out.push(iss);
          return;
        }

        const groupKey = `${cellKey}|${iss.fix}`;
        if (!slotMap.has(groupKey)) {
          slotMap.set(groupKey, out.length);
          out.push(iss);
          return;
        }

        const existing = out[slotMap.get(groupKey)];
        if (iss.fix === 'edit_cell') {
          const baseVal = (existing.beforeVal && existing.beforeVal !== '(empty)') ? existing.beforeVal : '';
          const combinedVal = iss._chainedEdit
            ? iss.newVal
            : mergeNonOverlappingTextFixes(baseVal, existing.newVal, iss.newVal);
          existing.newVal = combinedVal;
          existing.afterVal = combinedVal || '(empty)';
          if (iss._chainedEdit) existing._chainedEdit = true;
          mergeMeta(existing, iss);
        } else if (iss.fix === 'add_tag' || iss.fix === 'remove_tag') {
          const tagList = [];
          const pushTags = (str) => {
            String(str || '').split(',').map(t => t.trim()).filter(Boolean).forEach(t => {
              if (!tagList.some(x => x.toLowerCase() === t.toLowerCase())) tagList.push(t);
            });
          };
          pushTags(existing.val);
          pushTags(iss.val);
          existing.val = tagList.join(', ');
          existing.afterVal = (iss.fix === 'add_tag' ? 'Add: ' : 'Remove: ') + existing.val;
          mergeMeta(existing, iss);
        }
      });

      // Final no-op guard: drop any edit_cell card whose suggested value matches its current value
      const normCat = (s) => String(s || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().trim();
      return out.filter(iss => {
        if (!iss || iss.fix !== 'edit_cell') return true;
        const cur = String(iss.beforeVal === '(empty)' ? '' : (iss.beforeVal || '')).trim();
        const nxt = String(iss.newVal || '').trim();
        if (iss.fieldKey === 'category') return nxt !== '' && normCat(cur) !== normCat(nxt);
        return cur !== nxt;
      });
    }

    // ✅ AUDIT MODAL FILTER BAR (Filter by Issue Type OR Menu Category + Context-Aware Approve Visible Fixes)
    window._irisAuditFilter = { mode: 'type', value: '__ALL__' };

    function irisResolveIssueMenuCategory(issue) {
      if (!issue) return 'General';
      if (issue.sheet === '2_OptionGroups') return 'Option Groups';
      if (issue.sheet === '3_Options') return 'Options';
      if (issue.fieldKey === 'category' && issue.beforeVal && issue.beforeVal !== '(empty)') return String(issue.beforeVal).trim();
      if (issue.uuid && appData && Array.isArray(appData.products)) {
        const prod = appData.products.find(p => p.product_uuid === issue.uuid);
        if (prod && prod.category) return String(prod.category).trim();
      }
      return 'General';
    }

    function irisSetAuditFilter(mode, value) {
      window._irisAuditFilter = {
        mode: mode || (window._irisAuditFilter && window._irisAuditFilter.mode) || 'type',
        value: value || '__ALL__'
      };
      irisRefreshAuditFilterBar();
    }

    function irisRefreshAuditFilterBar() {
      const bar = document.getElementById('audit-filter-bar');
      const cards = Array.from(document.querySelectorAll('#qa-results > div[id^="legacy-card-"]'));
      if (!bar) return;

      if (!cards.length) {
        bar.classList.add('hidden');
        bar.innerHTML = '';
        const batchBtn0 = document.getElementById('btn-approve-all-safe');
        if (batchBtn0) batchBtn0.style.display = 'none';
        return;
      }

      bar.classList.remove('hidden');
      const state = window._irisAuditFilter || { mode: 'type', value: '__ALL__' };
      const mode = state.mode === 'category' ? 'category' : 'type';

      // Build live counts from remaining cards
      const typeCounts = new Map();
      const catCounts = new Map();
      let rulesCount = 0;
      let aiCount = 0;
      let manualCount = 0;

      cards.forEach(c => {
        const t = c.dataset.auditType || 'Rule';
        const cat = c.dataset.auditCategory || 'General';
        const eng = c.dataset.auditEngine || 'rule';
        const isSafe = c.dataset.auditSafe === 'true';
        typeCounts.set(t, (typeCounts.get(t) || 0) + 1);
        catCounts.set(cat, (catCounts.get(cat) || 0) + 1);
        if (eng === 'ai') aiCount++; else rulesCount++;
        if (!isSafe) manualCount++;
      });

      // Reset filter to __ALL__ if the currently selected chip has 0 remaining cards
      let activeVal = state.value || '__ALL__';
      const activeMap = mode === 'category' ? catCounts : typeCounts;
      if (activeVal === '__RULES__' && rulesCount === 0) activeVal = '__ALL__';
      else if (activeVal === '__AI__' && aiCount === 0) activeVal = '__ALL__';
      else if (activeVal === '__MANUAL__' && manualCount === 0) activeVal = '__ALL__';
      else if (activeVal !== '__ALL__' && activeVal !== '__RULES__' && activeVal !== '__AI__' && activeVal !== '__MANUAL__' && !activeMap.has(activeVal)) {
        activeVal = '__ALL__';
      }
      window._irisAuditFilter = { mode, value: activeVal };

      // Apply visibility to cards and count visible safe fixes
      let visibleSafe = 0;
      cards.forEach(c => {
        let show = true;
        if (activeVal === '__RULES__') show = (c.dataset.auditEngine !== 'ai');
        else if (activeVal === '__AI__') show = (c.dataset.auditEngine === 'ai');
        else if (activeVal === '__MANUAL__') show = (c.dataset.auditSafe !== 'true');
        else if (activeVal !== '__ALL__') {
          show = mode === 'category'
            ? (c.dataset.auditCategory === activeVal)
            : (c.dataset.auditType === activeVal);
        }
        c.classList.toggle('hidden', !show);
        if (show && c.dataset.auditSafe === 'true') visibleSafe++;
      });

      // Update context-aware Approve button in header
      const batchBtn = document.getElementById('btn-approve-all-safe');
      if (batchBtn && !batchBtn.disabled) {
        batchBtn.style.display = visibleSafe > 0 ? 'inline-flex' : 'none';
        batchBtn.innerHTML = activeVal === '__ALL__'
          ? `✨ Approve All Safe Fixes (${visibleSafe})`
          : `✨ Approve Visible Fixes (${visibleSafe})`;
      }

      // Render compact mode toggle + filter chips
      bar.innerHTML = '';

      const topRow = document.createElement('div');
      topRow.className = 'flex items-center justify-between gap-2 flex-wrap mb-2';

      const modeWrap = document.createElement('div');
      modeWrap.className = 'flex items-center gap-1.5';
      const lbl = document.createElement('span');
      lbl.className = 'text-[11px] font-bold uppercase tracking-wider text-slate-500 mr-1';
      lbl.textContent = 'Filter by:';
      modeWrap.appendChild(lbl);

      const mkModeBtn = (mKey, mLabel) => {
        const b = document.createElement('button');
        b.type = 'button';
        const on = mode === mKey;
        b.className = on
          ? 'text-[11px] font-bold px-2.5 py-1 rounded-md bg-slate-900 text-white transition-colors'
          : 'text-[11px] font-semibold px-2.5 py-1 rounded-md bg-white text-slate-600 border border-slate-200 hover:bg-slate-100 transition-colors';
        b.textContent = mLabel;
        b.onclick = () => irisSetAuditFilter(mKey, '__ALL__');
        return b;
      };
      modeWrap.appendChild(mkModeBtn('type', 'Issue Type'));
      modeWrap.appendChild(mkModeBtn('category', 'Menu Category'));
      topRow.appendChild(modeWrap);

      const quickWrap = document.createElement('div');
      quickWrap.className = 'flex items-center gap-1.5 flex-wrap';
      const mkQuickChip = (val, text, accent) => {
        const b = document.createElement('button');
        b.type = 'button';
        const on = activeVal === val;
        b.className = on
          ? 'text-[11px] font-bold px-2.5 py-0.5 rounded-full bg-[#00B14F] text-white border border-[#00B14F] shadow-2xs'
          : `text-[11px] font-semibold px-2.5 py-0.5 rounded-full bg-white ${accent || 'text-slate-700 border-slate-200 hover:bg-slate-100'} border transition-colors`;
        b.textContent = text;
        b.onclick = () => irisSetAuditFilter(mode, val);
        return b;
      };
      quickWrap.appendChild(mkQuickChip('__ALL__', `All (${cards.length})`));
      if (rulesCount > 0 && aiCount > 0) {
        quickWrap.appendChild(mkQuickChip('__RULES__', `⚡ Rules Only (${rulesCount})`, 'text-amber-800 border-amber-200 hover:bg-amber-50'));
        quickWrap.appendChild(mkQuickChip('__AI__', `✨ AI Only (${aiCount})`, 'text-emerald-800 border-emerald-200 hover:bg-emerald-50'));
      }
      if (manualCount > 0) {
        quickWrap.appendChild(mkQuickChip('__MANUAL__', `⚠️ Manual Only (${manualCount})`, 'text-slate-600 border-slate-300 hover:bg-slate-100'));
      }
      topRow.appendChild(quickWrap);
      bar.appendChild(topRow);

      // Chip row sorted by count descending
      const chipRow = document.createElement('div');
      chipRow.className = 'flex items-center gap-1.5 flex-wrap max-h-24 overflow-y-auto';
      const sortedEntries = Array.from(activeMap.entries()).sort((a, b) => b[1] - a[1]);
      sortedEntries.forEach(([label, count]) => {
        const b = document.createElement('button');
        b.type = 'button';
        const on = activeVal === label;
        b.className = on
          ? 'text-[11px] font-bold px-2.5 py-1 rounded-full bg-slate-900 text-white border border-slate-900 transition-colors'
          : 'text-[11px] font-medium px-2.5 py-1 rounded-full bg-white text-slate-700 border border-slate-200 hover:border-slate-400 hover:bg-slate-50 transition-colors';
        b.textContent = `${label} (${count})`;
        b.onclick = () => irisSetAuditFilter(mode, on ? '__ALL__' : label);
        chipRow.appendChild(b);
      });
      bar.appendChild(chipRow);
    }

    // ✅ UNIFIED INTERACTIVE PANEL: Renders Stage 1 rules + Stage 2 Nano hints with diffs, Locate & Apply Fix
    function renderUnifiedAuditCards(allIssues, extraIssues) {
      const container = document.getElementById('qa-results');
      container.innerHTML = '';
      const merged = consolidateAuditIssues([...(allIssues || []), ...(extraIssues || [])]);
      if (!merged.length) {
        container.classList.add('hidden');
        return;
      }
      container.classList.remove('hidden');

      // Ensure "Approve All Safe Fixes" and PL Establishment Type toggle exist in the Audit Modal header
      const modalActions = document.querySelector('#audit-modal .iris-audit-actions');
      if (modalActions) {
        const activeMkt = (document.getElementById('importMarket') && document.getElementById('importMarket').value) || '';
        let estBtn = document.getElementById('btn-pl-establishment-type');
        if (activeMkt === 'PL' || activeMkt === 'CZ' || activeMkt === 'LV') {
          if (!estBtn) {
            estBtn = document.createElement('button');
            estBtn.id = 'btn-pl-establishment-type';
            estBtn.type = 'button';
            estBtn.className = 'iris-abtn';
            estBtn.onclick = toggleAuditEstablishmentType;
            modalActions.insertBefore(estBtn, modalActions.firstChild);
          }
          const curEst = getAuditEstablishmentType();
          estBtn.innerHTML = curEst === 'Restaurant' ? `🍽️ ${activeMkt}: Restaurant` : `🛒 ${activeMkt}: Retail Store`;
          estBtn.title = `Click to switch ${activeMkt} audit rules between Restaurant and Retail Store`;
        } else if (estBtn) {
          estBtn.remove();
        }

        let delivBtn = document.getElementById('btn-lv-own-delivery');
        if (activeMkt === 'LV' || activeMkt === 'CY' || activeMkt === 'CY-EN' || activeMkt === 'MT') {
          if (!delivBtn) {
            delivBtn = document.createElement('button');
            delivBtn.id = 'btn-lv-own-delivery';
            delivBtn.type = 'button';
            delivBtn.className = 'iris-abtn';
            delivBtn.onclick = toggleAuditOwnDelivery;
            modalActions.insertBefore(delivBtn, modalActions.firstChild);
          }
          const hasDeliv = getAuditOwnDelivery();
          delivBtn.innerHTML = hasDeliv ? '🚚 Own Delivery: Yes' : '🚚 Own Delivery: No';
          delivBtn.title = 'Click to toggle Has Restaurant-Own Delivery (allows pizzas > 40 cm)';
        } else if (delivBtn) {
          delivBtn.remove();
        }

        if (!document.getElementById('btn-approve-all-safe')) {
          const batchBtn = document.createElement('button');
          batchBtn.id = 'btn-approve-all-safe';
          batchBtn.type = 'button';
          batchBtn.className = 'iris-abtn';
          batchBtn.style.cssText = 'background:#00B14F;border-color:#00B14F;color:#fff;font-weight:600;';
          batchBtn.innerHTML = '✨ Approve All Safe Fixes';
          batchBtn.onclick = approveAllSafeAuditFixes;
          modalActions.insertBefore(batchBtn, modalActions.firstChild);
        }
      }

      merged.forEach((issue, idx) => {
        const div = document.createElement('div');
        const isAi = issue.engine === 'ai';
        const isVulgar = issue.type === 'Vulgarity';
        const isSafeAutofix = !isVulgar && !!(issue.fix && issue.fix !== 'manual');
        div.id = `legacy-card-${idx}`;
        div.dataset.auditType = issue.type || (isAi ? 'AI Finding' : 'Rule');
        div.dataset.auditCategory = irisResolveIssueMenuCategory(issue);
        div.dataset.auditEngine = isAi ? 'ai' : 'rule';
        div.dataset.auditSafe = isSafeAutofix ? 'true' : 'false';
        div.style.animationDelay = `${Math.min(idx * 35, 350)}ms`;
        div.className = `iris-ai-card-enter ${isVulgar ? 'bg-red-50 border-red-300' : 'bg-white border-slate-200'} border p-3.5 rounded-xl shadow-2xs flex flex-col gap-2`;

        const aiModelLabel = issue.aiModel || ((issue.type && /^Gemma 4/i.test(issue.type)) ? 'Gemma 4' : 'Gemini Nano');
        const isGemma4Card = /^Gemma 4/i.test(aiModelLabel);
        const engineBadge = isAi
          ? (isGemma4Card
              ? `<span class="text-[10px] font-bold text-emerald-800 bg-emerald-100 border border-emerald-200 px-2 py-0.5 rounded-full">✨ ${issue.type || 'Gemma 4'}</span>`
              : `<span class="text-[10px] font-bold text-purple-800 bg-purple-100 border border-purple-200 px-2 py-0.5 rounded-full">✨ ${issue.type || aiModelLabel}</span>`)
          : `<span class="text-[10px] font-bold text-amber-800 bg-amber-50 border border-amber-200 px-2 py-0.5 rounded-full">⚡ ${issue.type || 'Rule'}</span>`;

        const hasDiff = issue.beforeVal !== undefined || issue.afterVal !== undefined;
        const diffHtml = hasDiff ? `
          <div class="grid grid-cols-1 sm:grid-cols-2 gap-2 text-[11px] font-mono bg-slate-50 p-2 rounded-lg border border-slate-200/80 w-full">
            <div class="text-red-700 break-words"><span class="block font-sans text-[9px] font-bold uppercase text-red-400">Current</span>${issue.beforeVal || '<i>empty</i>'}</div>
            <div class="text-emerald-700 font-semibold break-words"><span class="block font-sans text-[9px] font-bold uppercase text-emerald-500">Suggested</span>${issue.afterVal || ''}</div>
          </div>` : '';

        div.innerHTML = `
          <div class="flex justify-between items-center w-full gap-2">
            <div class="flex items-center gap-2 min-w-0">
              ${engineBadge}
              <span class="text-xs font-bold text-slate-900 truncate">${issue.item || (issue.sheet ? issue.sheet + ' · Row ' + issue.row : 'Menu')}</span>
            </div>
            ${issue.row ? `<span class="text-[10px] text-slate-400 font-medium shrink-0">Row ${issue.row}</span>` : ''}
          </div>
          <p class="text-xs text-slate-600 leading-snug">${issue.msg}</p>
          ${diffHtml}
        `;

        const actionRow = document.createElement('div');
        actionRow.className = "flex gap-2 w-full mt-0.5 justify-end";

        if (issue.uuid && issue.fieldKey) {
          const locBtn = document.createElement('button');
          locBtn.type = 'button';
          locBtn.className = "text-[11px] text-slate-700 hover:bg-slate-100 bg-white border border-slate-200 px-2.5 py-1 rounded-lg font-semibold transition-colors";
          locBtn.textContent = "📍 Locate";
          locBtn.onclick = () => spotlightCellInTable(issue.uuid, issue.fieldKey);
          actionRow.appendChild(locBtn);
        }

        const ignoreBtn = document.createElement('button');
        ignoreBtn.type = 'button';
        ignoreBtn.className = "text-[11px] text-slate-500 hover:text-slate-800 bg-white border border-slate-200 px-2.5 py-1 rounded-lg font-semibold transition-colors";
        ignoreBtn.textContent = "✕ Ignore";
        ignoreBtn.onclick = () => {
          div.classList.add('iris-ai-card-resolved');
          if (issue.uuid && issue.fieldKey && window._irisCellHintsMap) {
            window._irisCellHintsMap.delete(`${issue.uuid}|${issue.fieldKey}`);
            renderCurrentTable();
          }
          setTimeout(() => { div.remove(); irisRefreshAuditUi(); }, 300);
        };
        actionRow.appendChild(ignoreBtn);

        const fixBtn = document.createElement('button');
        fixBtn.type = 'button';
        if (isVulgar) {
          fixBtn.className = "text-[11px] bg-red-600 text-white hover:bg-red-700 px-3 py-1 rounded-lg font-bold shadow-2xs";
          fixBtn.textContent = "✏️ Edit Cell";
          fixBtn.onclick = () => openVulgarCellEditor(issue, div);
        } else if (!issue.fix || issue.fix === 'manual') {
          fixBtn.className = "text-[11px] bg-slate-100 text-slate-500 border border-slate-200 px-2.5 py-1 rounded-lg font-semibold cursor-not-allowed";
          fixBtn.textContent = "⚠️ Manual Review";
          fixBtn.disabled = true;
        } else {
          fixBtn.dataset.safeAutofix = "true";
          fixBtn._auditIssue = issue;
          fixBtn._auditCard = div;
          fixBtn.className = "text-[11px] bg-[#00B14F] text-white hover:bg-[#009443] px-3 py-1 rounded-lg font-bold shadow-2xs transition-colors";
          fixBtn.textContent = "✨ Apply Fix";
          fixBtn.onclick = () => {
            if (issue.uuid && issue.fieldKey) flashFixedCellInTable(issue.uuid, issue.fieldKey);
            div.classList.add('iris-ai-card-resolved');
            applyFix(issue, div);
          };
        }
        actionRow.appendChild(fixBtn);
        div.appendChild(actionRow);
        container.appendChild(div);
      });

      irisRefreshAuditFilterBar();
    }

    function openVulgarCellEditor(issue, div) {
      let promptVal = prompt(`Edit cell text for ${issue.sheet} (Row ${issue.row}):`, issue.val || "");
      if (promptVal !== null && promptVal !== issue.val) {
        div.style.opacity = '0.5';
        setStatus("Saving cell edit to spreadsheet...");
        google.script.run
          .withSuccessHandler((res) => {
            console.log("✅ Vulgarity cell fixed:", res);
            if (typeof res === 'string' && res.indexOf('⚠️') === 0) {
              alert(res);
              div.style.opacity = '1';
              setStatus("Ready");
              return;
            }
            div.remove();
            loadData();
            setStatus("Ready");
            const remainingCards = document.querySelectorAll('div[id^="legacy-card-"], div[id^="compliance-card-"]').length;
            const badge = document.getElementById('qa-badge');
            if (remainingCards === 0) {
              badge.classList.add('hidden');
            } else {
              badge.textContent = `${remainingCards} Issues`;
            }
          })
          .withFailureHandler((err) => {
            alert("Error updating cell: " + err.message);
            div.style.opacity = '1';
            setStatus("Error");
          })
          .applyFixes(JSON.stringify([{
            sheet: issue.sheet,
            row: issue.row,
            col: issue.col,
            uuid: issue.uuid,
            fix: 'edit_cell',
            newVal: promptVal
          }]));
      }
    }

    function applyFix(issueObj, uiElement) {
      console.group("🔧 IRIS LEGACY QUALITY CHECK AUTO-FIX PIPELINE TRACE");
      console.log("Raw Legacy Issue Object Input Parameters:", JSON.stringify(issueObj));
      
      uiElement.style.opacity = '0.5';
      let currentActiveMarket = document.getElementById('importMarket').value;
      console.log(`Active country code dropdown value context: "${currentActiveMarket}"`);
      
      // ✅ UNIVERSAL TRANSITION PATCH: Intercept and route country-specific option group fixes
      let handled = false;
      let targetUuid = issueObj.uuid || "";
      
      if (targetUuid && targetUuid !== "null" && issueObj.sheet === 'Product_List' && IRIS_CELL_FIXES.indexOf(issueObj.fix) === -1) {
          if (currentActiveMarket === 'SK' && (
              (issueObj.msg && (issueObj.msg.includes('Age Verification') || issueObj.msg.includes('Alcohol') || issueObj.msg.includes('Overenie')))
          )) {
              console.log("🎯 Legacy Slovakia Age Gate String Match! Re-routing text to structural backfill mapper...");
              handled = true;
              google.script.run
                .withSuccessHandler((res) => {
                    console.log("🚀 Server successfully completed Slovakia Age-Gate backfill:", res);
                    uiElement.remove();
                    loadData();
                    console.groupEnd();
                })
                .withFailureHandler((err) => {
                    console.error("🔥 Server exception caught inside Slovakia card updateCellData pass:", err);
                    alert("Slovakia generation pass failed: " + err.message);
                    uiElement.style.opacity = '1';
                    console.groupEnd();
                })
                .updateCellData('Product_List', targetUuid, 'option_groups', irisMergeProductField(targetUuid, 'option_groups', 'Overenie veku 18+'));
          }
          else if (currentActiveMarket === 'PT' && (
              (issueObj.msg && (issueObj.msg.includes('Packaging') || issueObj.msg.includes('embalagem') || issueObj.msg.includes('caixa') || issueObj.msg.includes('box') || issueObj.msg.includes('Taxa'))) ||
              (issueObj.item && (issueObj.item.toLowerCase().includes('caixa') || issueObj.item.toLowerCase().includes('embalagem') || issueObj.item.toLowerCase().includes('box') || issueObj.item.toLowerCase().includes('saco')))
          )) {
              console.log("🎯 Legacy Portugal Packaging Fee String Match! Re-routing to structural backfill mapper...");
              handled = true;
              google.script.run
                .withSuccessHandler((res) => {
                    console.log("🚀 Server successfully completed Portugal Packaging Fee backfill:", res);
                    uiElement.remove();
                    loadData();
                    console.groupEnd();
                })
                .withFailureHandler((err) => {
                    console.error("🔥 Server exception caught inside Portugal card updateCellData pass:", err);
                    alert("Portugal generation pass failed: " + err.message);
                    uiElement.style.opacity = '1';
                    console.groupEnd();
                })
                .updateCellData('Product_List', targetUuid, 'option_groups', irisMergeProductField(targetUuid, 'option_groups', 'Taxa de Embalagem Obrigatória'));
          }
          else if (currentActiveMarket === 'AZ' && (
              (issueObj.msg && (issueObj.msg.includes('Age Gate') || issueObj.msg.includes('alkoqolsuz') || issueObj.msg.includes('alcohol-free') || issueObj.msg.includes('0%') || issueObj.msg.includes('Yoxlanılması'))) ||
              (issueObj.item && (issueObj.item.toLowerCase().includes('alkoqolsuz') || issueObj.item.toLowerCase().includes('0%')))
          )) {
              console.log("🎯 Legacy Azerbaijan Age Gate String Match! Re-routing to structural backfill mapper...");
              handled = true;
              google.script.run
                .withSuccessHandler((res) => {
                    console.log("🚀 Server successfully completed Azerbaijan Age-Gate backfill:", res);
                    uiElement.remove();
                    loadData();
                    console.groupEnd();
                })
                .withFailureHandler((err) => {
                    console.error("🔥 Server exception caught inside Azerbaijan card updateCellData pass:", err);
                    alert("Azerbaijan generation pass failed: " + err.message);
                    uiElement.style.opacity = '1';
                    console.groupEnd();
                })
                .updateCellData('Product_List', targetUuid, 'option_groups', irisMergeProductField(targetUuid, 'option_groups', 'Yaş Yoxlanılması 18+'));
          }
          else if (currentActiveMarket === 'EE' && (
              (issueObj.msg && (issueObj.msg.includes('Age Verification') || issueObj.msg.includes('Alcohol') || issueObj.msg.includes('Vanuse')))
          )) {
              console.log("🎯 Legacy Estonia Age Gate String Match! Re-routing to structural backfill mapper...");
              handled = true;
              google.script.run
                .withSuccessHandler((res) => {
                    console.log("🚀 Server successfully completed Estonia Age-Gate backfill:", res);
                    uiElement.remove();
                    loadData();
                    console.groupEnd();
                })
                .withFailureHandler((err) => {
                    console.error("🔥 Server exception caught inside Estonia card updateCellData pass:", err);
                    alert("Estonia generation pass failed: " + err.message);
                    uiElement.style.opacity = '1';
                    console.groupEnd();
                })
                .updateCellData('Product_List', targetUuid, 'option_groups', irisMergeProductField(targetUuid, 'option_groups', 'Vanuse kontroll 18+'));
          }
          else if (currentActiveMarket === 'RO' && (
              (issueObj.msg && (issueObj.msg.includes('Age Verification') || issueObj.msg.includes('Alcohol') || issueObj.msg.includes('vârstă') || issueObj.msg.includes('varsta')))
          )) {
              console.log("🎯 Legacy Romania Age Gate String Match! Re-routing to structural backfill mapper...");
              handled = true;
              google.script.run
                .withSuccessHandler((res) => {
                    console.log("🚀 Server successfully completed Romania Age-Gate backfill:", res);
                    uiElement.remove();
                    loadData();
                    console.groupEnd();
                })
                .withFailureHandler((err) => {
                    console.error("🔥 Server exception caught inside Romania card updateCellData pass:", err);
                    alert("Romania generation pass failed: " + err.message);
                    uiElement.style.opacity = '1';
                    console.groupEnd();
                })
                .updateCellData('Product_List', targetUuid, 'option_groups', irisMergeProductField(targetUuid, 'option_groups', 'Verificare vârstă 18+'));
          }
          else if (currentActiveMarket === 'UA' && (
              (issueObj.msg && (issueObj.msg.includes('Age Verification') || issueObj.msg.includes('Alcohol') || issueObj.msg.includes('віку') || issueObj.msg.includes('вік')))
          )) {
              console.log("🎯 Legacy Ukraine Age Gate String Match! Re-routing to structural backfill mapper...");
              handled = true;
              google.script.run
                .withSuccessHandler((res) => {
                    console.log("🚀 Server successfully completed Ukraine Age-Gate backfill:", res);
                    uiElement.remove();
                    loadData();
                    console.groupEnd();
                })
                .withFailureHandler((err) => {
                    console.error("🔥 Server exception caught inside Ukraine card updateCellData pass:", err);
                    alert("Ukraine generation pass failed: " + err.message);
                    uiElement.style.opacity = '1';
                    console.groupEnd();
                })
                .updateCellData('Product_List', targetUuid, 'option_groups', irisMergeProductField(targetUuid, 'option_groups', 'Підтвердження віку 18+'));
          }
          else if (currentActiveMarket === 'MT' && (
              (issueObj.msg && (issueObj.msg.includes('Age Verification') || issueObj.msg.includes('Alcohol')))
          )) {
              console.log("🎯 Legacy Malta Age Gate String Match! Re-routing to structural backfill mapper...");
              handled = true;
              google.script.run
                .withSuccessHandler((res) => {
                    console.log("🚀 Server successfully completed Malta Age-Gate backfill:", res);
                    uiElement.remove();
                    loadData();
                    console.groupEnd();
                })
                .withFailureHandler((err) => {
                    console.error("🔥 Server exception caught inside Malta card updateCellData pass:", err);
                    alert("Malta generation pass failed: " + err.message);
                    uiElement.style.opacity = '1';
                    console.groupEnd();
                })
                .updateCellData('Product_List', targetUuid, 'option_groups', irisMergeProductField(targetUuid, 'option_groups', 'Age Verification 18+'));
          }
      }

      if (handled) return;

      console.log("No relational layout changes matched. Forwarding to standard text overwrite pipeline...");
      google.script.run
        .withSuccessHandler(res => {
          console.log("✅ Server successfully finalized applySingleFix transaction cell patch:", res);
          if (typeof res === 'string' && res.indexOf('⚠️') === 0) {
            alert(res);
            uiElement.style.opacity = '1';
            console.groupEnd();
            return;
          }
          uiElement.remove();
          const container = document.getElementById('qa-results');
          if(container.children.length === 0) {
            container.classList.add('hidden');
            const badge = document.getElementById('qa-badge');
            badge.className = "px-2 py-0.5 bg-green-100 text-green-700 text-xs rounded-full font-bold";
            badge.textContent = "Fixed";
          }
          console.groupEnd();
          loadData();
        })
        .withFailureHandler(err => {
          console.error("🔥 CRITICAL SERVER CRASH inside applySingleFix backend pipeline execution:", err);
          alert("Fix failed: " + err.message);
          uiElement.style.opacity = '1';
          console.groupEnd();
        })
        .applySingleFix(JSON.stringify(issueObj));
    }

    // --- DUPLICATE LOGIC ---

    function runDuplicateCheck() {
      const btn = document.getElementById('btnDup');
      const resultContainer = document.getElementById('dup-results');

      btn.innerText = "Scanning...";
      btn.disabled = true;
      resultContainer.innerHTML = '';
      resultContainer.classList.add('hidden');

      google.script.run
        .withSuccessHandler(duplicates => {
          btn.innerText = "Find Duplicates";
          btn.disabled = false;

          if(!duplicates || duplicates.length === 0) {
             alert("✅ No duplicates found!");
             setStatus("No duplicates found.");
          } else {
             renderDuplicateIssues(duplicates);
             setStatus(`Found ${duplicates.length} duplicates.`);
             irisOpenAuditModal();
          }
        })
        .withFailureHandler(err => {
          alert("Check Failed: " + err.message);
          btn.innerText = "Find Duplicates";
          btn.disabled = false;
        })
        .findDuplicates();
    }

    function renderDuplicateIssues(duplicates) {
      const container = document.getElementById('dup-results');
      container.classList.remove('hidden');
      const dupWrap = document.getElementById('dup-wrap');
      if (dupWrap) dupWrap.classList.remove('hidden');

      // Header for duplicates
      const header = document.createElement('div');
      header.className = "text-xs font-bold text-gray-700 mb-2";
      header.textContent = `Found ${duplicates.length} Duplicates:`;
      container.appendChild(header);

      duplicates.forEach((item, idx) => {
        const div = document.createElement('div');
        div.className = "bg-white border border-yellow-200 p-2 rounded shadow-sm flex flex-col items-start gap-2";
        div.id = `dup-card-${idx}`;

        div.innerHTML = `
          <div class="flex justify-between w-full">
            <span class="text-xs font-bold text-yellow-700">Duplicate in ${item.sheet}</span>
            <span class="text-[10px] text-gray-400">Row ${item.row}</span>
          </div>
          <p class="text-xs text-gray-600">Name: "<b>${item.name}</b>"</p>
          <span class="text-[10px] text-gray-400">Matches Row ${item.originalRow}</span>
        `;

        const delBtn = document.createElement('button');
        delBtn.className = "text-[10px] bg-red-50 text-red-700 border border-red-200 px-2 py-1 rounded hover:bg-red-100 w-full flex items-center justify-center";
        delBtn.innerHTML = "🗑️ Delete Duplicate";
        delBtn.onclick = () => deleteDuplicate(idx, item.sheet, item.uuid);

        div.appendChild(delBtn);
        container.appendChild(div);
      });
    }

    function deleteDuplicate(idx, sheet, uuid) {
        if(!confirm("Are you sure you want to delete this row?")) return;

        const card = document.getElementById(`dup-card-${idx}`);
        const btn = card.querySelector('button');
        btn.disabled = true;
        btn.innerText = "Deleting...";

        google.script.run
          .withSuccessHandler(() => {
             card.style.opacity = '0.5';
             btn.innerText = "Deleted";
             // Optional: Remove card after delay
             setTimeout(() => card.remove(), 1000);
             loadData(); // Refresh table to show it's gone
          })
          .withFailureHandler(err => {
             alert("Delete Failed: " + err.message);
             btn.disabled = false;
             btn.innerText = "🗑️ Delete Duplicate";
          })
          .deleteRow(sheet, uuid);
    }



// =========================================================================
    // 🧠 THE BRIDGE: ROUTES ALL AI TO TOP-LEVEL EXTENSION FRAME
    // =========================================================================
    async function askGeminiBridge(promptText, fieldName = "IRIS_MUTATION_PROMPT", timeoutMs = 30000) {
        const requestId = "req_" + Date.now() + "_" + Math.random();
        return new Promise((resolve) => {
            const handler = function(event) {
                if (event.data && event.data.type === "IRIS_EXTENSION_HEAL_RESPONSE" && event.data.token === requestId) {
                    window.removeEventListener("message", handler);
                    resolve(event.data.value);
                }
            };
            window.addEventListener("message", handler);
            const targetParentWindowFrame = window.parent !== window ? window.parent : window;
            targetParentWindowFrame.postMessage({
                type: "IRIS_TRIGGER_EXTENSION_HEAL",
                field: fieldName,
                html: promptText,
                token: requestId
            }, "*");
            setTimeout(() => {
                window.removeEventListener("message", handler);
                resolve(null);
            }, timeoutMs);
        });
    }

   function verifyChromeGeminiNanoHandshakeChannel() {
    return new Promise((resolve) => {
        try {
            var pingToken = "ping_idx_" + Date.now() + "_" + Math.random();
            var handshakeTimer = null;

            var handler = function(event) {
                if (event.data && event.data.type === "IRIS_EXTENSION_HEAL_RESPONSE" && event.data.token === pingToken) {
                    window.removeEventListener("message", handler);
                    if (handshakeTimer) clearTimeout(handshakeTimer); // Cancel timeout once response arrives

                    var isAvailable = (event.data.value === "ACTIVE");
                    var bridgeModel = event.data.modelName || "Gemini Nano";
                    if (isAvailable) {
                        console.log("🟢 [Iris Shield]: Bridge and " + bridgeModel + " verified ACTIVE.");
                    } else {
                        console.log("🔴 [Iris Shield]: Bridge present, but Chrome Built-in AI is disabled.");
                    }
                    resolve(isAvailable);
                }
            };

            window.addEventListener("message", handler);

            var targetFrame = window.parent !== window ? window.parent : window;
            targetFrame.postMessage({
                type: "IRIS_TRIGGER_EXTENSION_HEAL",
                field: "IRIS_DIAGNOSTIC_PING",
                html: "DIAGNOSTIC_PING",
                token: pingToken
            }, "*");

            // 1.5s Timeout: If extension is NOT installed or fails to reply, resolve false
            handshakeTimer = setTimeout(() => {
                window.removeEventListener("message", handler);
                console.log("🔴 [Iris Shield]: No extension bridge response detected. Hiding AI Drawer.");
                resolve(false);
            }, 1500);

        } catch (e) {
            console.warn("⚠️ [Iris Shield]: Handshake check exception:", e);
            resolve(false);
        }
    });
}





  // --- REPORTING LOGIC ---
    function openTeamsReport() {
      // 1. If text box has data, try to update the URL (in case user pasted but didn't click import yet)
      const input = document.getElementById('csvInput').value.trim();
      if (input && input.startsWith('{')) {
        try { 
          const data = JSON.parse(input); 
          if (data.sourceUrl) lastDetectedUrl = data.sourceUrl; 
        } catch (e) {}
      }
      
      // 2. Use the captured URL
      // (Plain string concatenation on purpose: no template literal / literal e-mail on this line.)
      const recipient = ['andre.homem', 'cognizant.com'].join(String.fromCharCode(64));
      const nl = String.fromCharCode(10);
      const messageBody = 'Hi Andre, I found an issue.' + nl + nl + 'URL: ' + lastDetectedUrl + nl + nl + 'Issue: [Describe here]';

      // 3. Open Teams
      const teamsBase = 'https:' + String.fromCharCode(47, 47) + 'teams.microsoft.com/l/chat/0/0';
      const teamsUrl = teamsBase + '?users=' + encodeURIComponent(recipient) + '&message=' + encodeURIComponent(messageBody);
      window.open(teamsUrl, '_blank');
    }
    
   let _indexSelectedStarRating = 0;

    function openFeedbackModal() {
       const drawer = document.getElementById('iris-copilot-drawer');
       if (drawer) drawer.classList.add('hidden');

       const caseId = document.getElementById('caseIdInput').value.trim();
       if (!caseId) {
          alert("Please enter a Case ID in the sidebar first.");
          return;
       }
       
       const providerId = document.getElementById('providerIdInput').value.trim();
       const market = document.getElementById('importMarket').value;

       document.getElementById('fb_case_id').value = caseId;
       document.getElementById('fb_provider_country').textContent = `${providerId || 'N/A'} (${market})`;
       document.getElementById('fb_general_comment').value = "";

       // Reset Star Selection and Submit Button State
       _indexSelectedStarRating = 0;
       const submitBtn = document.getElementById('btnSubmitFeedback');
       submitBtn.disabled = true;
       submitBtn.className = "px-5 py-2 bg-gray-400 text-white rounded-lg font-bold text-xs cursor-not-allowed shadow transition-all";

       // Initialize Interactive SVG Star Click Handlers
       const stars = document.querySelectorAll('.index-star-btn');
       stars.forEach(starSvg => {
           starSvg.style.fill = "#d1d5db";
           starSvg.style.transform = "scale(1)";
           starSvg.onclick = function() {
               _indexSelectedStarRating = parseInt(this.getAttribute('data-star'), 10);
               stars.forEach((s, idx) => {
                   if (idx < _indexSelectedStarRating) {
                       s.style.fill = "#f59e0b"; // Gold
                       s.style.transform = "scale(1.2)";
                   } else {
                       s.style.fill = "#d1d5db"; // Grey
                       s.style.transform = "scale(1)";
                   }
               });
               submitBtn.disabled = false;
               submitBtn.className = "px-5 py-2 bg-green-600 hover:bg-green-700 text-white rounded-lg font-bold text-xs shadow cursor-pointer transition-all active:scale-95";
           };
       });

       // Format scrape duration string
       let scrapeSecs = 0;
       if (window._lastScrapeDuration) {
         scrapeSecs = window._lastScrapeDuration > 1000 ? (window._lastScrapeDuration / 1000) : window._lastScrapeDuration;
       }
       document.getElementById('fb_scrape_time_display').textContent = scrapeSecs > 0 ? `${scrapeSecs.toFixed(1)}s` : 'N/A';

       // Format process duration
       let processSecs = 0;
       if (window._dataImportStartTime) {
         processSecs = Math.max(1, Math.round((Date.now() - window._dataImportStartTime) / 1000));
       }
       let procM = Math.floor(processSecs / 60);
       let procS = processSecs % 60;
       document.getElementById('fb_process_time_display').textContent = procM > 0 ? `${procM}m ${procS}s` : `${processSecs}s`;

       // Total items count
       const totalItems = (appData.products || []).length;
       document.getElementById('fb_items_count_display').textContent = `${totalItems} items`;

       document.getElementById('feedback-modal').classList.remove('hidden');
    }

    function closeFeedbackModal() {
       document.getElementById('feedback-modal').classList.add('hidden');
       pendingReset = false; 
       _pendingImportAfterFeedback = false;
       
       const drawer = document.getElementById('iris-copilot-drawer');
       if (drawer && typeof originalDatasetBackupPayloadSnapshot !== 'undefined' && originalDatasetBackupPayloadSnapshot) {
         drawer.classList.remove('hidden');
       }
    }

    function submitFeedbackForm() {
       if (_indexSelectedStarRating < 1) {
           alert("Please select a 1 to 5 star rating before submitting.");
           return;
       }

       const caseId = document.getElementById('fb_case_id').value.trim();
       const comment = document.getElementById('fb_general_comment').value.trim();
       const market = document.getElementById('importMarket').value;
       const providerId = document.getElementById('providerIdInput').value.trim();
       const userEmail = (typeof userEmailAddress !== 'undefined' && userEmailAddress) ? userEmailAddress : "unknown@cognizant.com";

       let scrapeSecs = 0;
       if (window._lastScrapeDuration) {
         scrapeSecs = window._lastScrapeDuration > 1000 ? (window._lastScrapeDuration / 1000) : window._lastScrapeDuration;
       }

       const payload = {
         timestamp: new Date().toLocaleString(),
         caseId: caseId,
         userEmail: userEmail,
         rating: _indexSelectedStarRating,
         comment: comment,
         market: market,
         providerId: providerId,
         scrapeDuration: scrapeSecs > 0 ? scrapeSecs.toFixed(1) + "s" : "N/A",
         targetUrl: (typeof lastDetectedUrl !== 'undefined' && lastDetectedUrl && lastDetectedUrl !== "URL_NOT_FOUND") ? lastDetectedUrl : window.location.href
       };

       const btn = document.getElementById('btnSubmitFeedback');
       const originalText = btn.innerHTML;
       btn.innerHTML = "⏳ Submitting...";
       btn.disabled = true;

       google.script.run
        .withSuccessHandler(res => {
            alert(res);
            closeFeedbackModal();
            btn.innerHTML = originalText;
            btn.disabled = false;
            
            if (pendingReset) {
               pendingReset = false;
               proceedWithActualReset();
            } else if (_pendingImportAfterFeedback) {
               _pendingImportAfterFeedback = false;
               executeActualImport();
            }
        })
        .withFailureHandler(err => {
            alert("Failed to submit feedback: " + err.message);
            btn.innerHTML = originalText;
            btn.disabled = false;
        })
        .submitFeedbackData(payload);
    }


    // Helper function to inject strict modifier rules into ANY prompt (CSV, Image, PDF)
  // Helper function to inject strict modifier rules into ANY prompt (CSV, Image, PDF)
    function getModifierRulesPrompt() {
      return `
🚨 THE ANTI-LAZINESS MANDATE (CRITICAL) 🚨
You are acting as a data extraction engine. You MUST extract and hardcode EVERY SINGLE ITEM AND OPTION MODIFIER found in the data into your script. 
- DO NOT summarize. 
- DO NOT provide a "sample" or "representative" array. 
- DO NOT use ellipses (...) to skip items or options. 
🧩 SHATTERED MODIFIER & GROUP INTEGRITY RULES 🧩
Restaurant menus present modifiers (Option Groups like "Choose your Sauce" or "Extra Toppings") with nested Options.
For every item, extract all applicable fields:
- "tags": Comma-separated dietary/beverage flags (e.g., "vegan, vegetarian, spicy, alco") or leave empty "".
- "options": Array of modifier options, structured as:
  {
    "group": "The main option group name (e.g., Choose your Sauce)",
    "name": "The specific choice name (e.g., Garlic Mayo)",
    "price": "Modifier price only (numbers only, default '0')",
    "group_type": "multiselect or counter",
    "group_min": 0,
    "group_max": 1,
    "group_each_max": 1,
    "group_content_signature": "Must be generated by the hash function below"
  }
GROUP SELECTION LOGIC:
1. If the group is mandatory (e.g., "Choose 1 dressing"), set "group_min": 1, "group_max": 1.
2. If the group is optional up to N items (e.g., "Choose up to 3 sauces"), set "group_min": 0, "group_max": 3.
3. If each choice can be ordered multiple times, set "group_type": "counter" and "group_each_max": N.
4. If options appear in CSV/TEXT like "[SAUCE: Mayo (+0.50), Ketchup (+0.50)]", strip the price out of the name.`;
    }

   // ============================================================
    // 🏷️ AUTOMATIC TAG TABLE SYNCHRONIZATION ENGINE
    // ============================================================
    function syncAndRenderTagsTable() {
        if (!appData || !Array.isArray(appData.products)) return;

        var tagMap = new Map();

        // 1. Scan every product for tags and collect matching product names
        (appData.products || []).forEach(function(item) {
            var productName = item.name_market || item.name_en || item.name || "Unnamed Product";
            var raw = item.tags || "";
            var list = [];

            if (Array.isArray(raw)) {
                list = raw;
            } else if (typeof raw === 'string' && raw.trim().length > 0) {
                list = raw.split(',').map(function(t) { return t.trim(); }).filter(Boolean);
            }

            list.forEach(function(tagName) {
                if (!tagMap.has(tagName)) {
                    tagMap.set(tagName, []);
                }
                var productList = tagMap.get(tagName);
                if (!productList.includes(productName)) {
                    productList.push(productName);
                }
            });
        });

        // 2. Rebuild appData.tags array with product name arrays for pill bubble rendering
        appData.tags = Array.from(tagMap.entries()).map(function(entry, idx) {
            return {
                tag_uuid: 'tag_auto_' + (idx + 1),
                tag_name: entry[0],
                products: entry[1], // 👈 Array of product names!
                options: []
            };
        });

        var navTagsCount = document.getElementById('nav-tags-count');
        if (navTagsCount) navTagsCount.textContent = appData.tags.length;

        // 3. Re-render UI if currently viewing the Tags tab
        if (currentTab === 'tags') {
            renderCurrentTable();
        }
    }

    // ==========================================
    // 🕷️ VULGAR WORD SPIDER (UNIVERSAL FILE SCANNER & EDITOR)
    // Supports CSV, TSV, Excel (.xlsx, .xls), JSON, TXT
    // ==========================================

    window._spiderUploadedFiles = []; // Array of { file: File, name: string, ext: string, headers: string[], rows: string[][], fileType: string, jsonMeta?: any }
    window._spiderMatches = []; // Array of current detected matches

    // RFC 4180 compliant CSV / TSV Parser
    function parseCsvToMatrix(text, delimiter) {
      if (!text) return [];
      const delim = delimiter || (text.includes('\t') && !text.includes(',') ? '\t' : ',');
      let p = '', c = '', r = [];
      let q = false;
      let row = [''];
      for (let i = 0; i < text.length; i++) {
        c = text[i];
        let next = text[i+1];
        if (c === '"') {
          if (q && next === '"') {
            row[row.length - 1] += '"';
            i++;
          } else {
            q = !q;
          }
        } else if (c === delim && !q) {
          row.push('');
        } else if ((c === '\r' || c === '\n') && !q) {
          if (c === '\r' && next === '\n') { i++; }
          r.push(row);
          row = [''];
        } else {
          row[row.length - 1] += c;
        }
      }
      if (row.length > 1 || row[0] !== '') {
        r.push(row);
      }
      return r;
    }

    // Generic JSON Parser to 2D Matrix
    function parseJsonToMatrix(jsonStr) {
      try {
        const data = JSON.parse(jsonStr);
        if (Array.isArray(data)) {
          if (data.length === 0) return { headers: ['Empty'], rows: [], type: 'json_empty', original: data };
          if (typeof data[0] === 'object' && data[0] !== null && !Array.isArray(data[0])) {
            const headers = Array.from(new Set(data.flatMap(o => Object.keys(o))));
            const rows = data.map(o => headers.map(h => o[h] !== undefined && o[h] !== null ? String(o[h]) : ''));
            return { headers, rows, type: 'json_array_of_objects', original: data };
          } else if (Array.isArray(data[0])) {
            const headers = data[0].map(String);
            const rows = data.slice(1).map(r => r.map(c => c !== undefined && c !== null ? String(c) : ''));
            return { headers, rows, type: 'json_aoa', original: data };
          } else {
            const headers = ['Item'];
            const rows = data.map(v => [String(v)]);
            return { headers, rows, type: 'json_primitive_array', original: data };
          }
        } else if (typeof data === 'object' && data !== null) {
          const headers = ['Property', 'Value'];
          const rows = Object.entries(data).map(([k, v]) => [String(k), typeof v === 'object' ? JSON.stringify(v) : String(v)]);
          return { headers, rows, type: 'json_object', original: data };
        }
      } catch (e) {
        console.warn("JSON parse fallback to text:", e);
      }
      return { headers: ['Text'], rows: String(jsonStr).split(/\r?\n/).map(l => [l]), type: 'raw_text' };
    }

    // RFC 4180 CSV Serializer with UTF-8 BOM
    function serializeMatrixToCsv(headers, rows) {
      const BOM = '\uFEFF';
      const esc = (val) => {
        if (val === null || val === undefined) return '';
        const str = String(val);
        if (str.search(/("|,|\r|\n)/g) >= 0) return `"${str.replace(/"/g, '""')}"`;
        return str;
      };
      let lines = [];
      if (headers && headers.length > 0) {
        lines.push(headers.map(esc).join(','));
      }
      for (let i = 0; i < rows.length; i++) {
        lines.push(rows[i].map(esc).join(','));
      }
      return BOM + lines.join('\r\n') + '\r\n';
    }

    function handleSpiderUniversalFileSelect(event) {
      const files = Array.from(event.target.files || []);
      if (files.length === 0) return;
      if (files.length > 3) {
        alert("⚠️ You can select up to 3 files (e.g. Products, Categories, Option Groups). Only the first 3 will be processed.");
        files.length = 3;
      }

      window._spiderUploadedFiles = [];
      const listContainer = document.getElementById('spider-selected-files-list');
      listContainer.innerHTML = '';
      listContainer.classList.remove('hidden');

      let readCount = 0;
      files.forEach((file) => {
        const fName = file.name.toLowerCase();
        const ext = fName.split('.').pop() || 'txt';

        if (fName.match(/\.xlsx?$/)) {
          // Excel File Reader (.xlsx, .xls)
          const reader = new FileReader();
          reader.onload = (e) => {
            try {
              const data = new Uint8Array(e.target.result);
              const workbook = XLSX.read(data, { type: 'array' });
              const firstSheetName = workbook.SheetNames[0];
              const worksheet = workbook.Sheets[firstSheetName];
              const matrix = XLSX.utils.sheet_to_json(worksheet, { header: 1, defval: '' });
              const headers = matrix.length > 0 ? matrix[0].map(String) : [];
              const rows = matrix.length > 1 ? matrix.slice(1).map(r => r.map(c => String(c || ''))) : [];

              window._spiderUploadedFiles.push({
                file: file,
                name: file.name,
                ext: ext,
                headers: headers,
                rows: rows,
                fileType: 'excel'
              });

              addSpiderFileListEntry(file.name, rows.length, '📊 Excel');
            } catch (err) {
              alert(`❌ Error reading Excel file "${file.name}": ` + err.message);
            }
            checkSpiderUploadComplete(++readCount, files.length);
          };
          reader.readAsArrayBuffer(file);

        } else if (fName.endsWith('.json')) {
          // JSON File Reader (.json)
          const reader = new FileReader();
          reader.onload = (e) => {
            try {
              const rawText = e.target.result;
              const jsonRes = parseJsonToMatrix(rawText);
              window._spiderUploadedFiles.push({
                file: file,
                name: file.name,
                ext: ext,
                headers: jsonRes.headers,
                rows: jsonRes.rows,
                fileType: 'json',
                jsonMeta: jsonRes
              });

              addSpiderFileListEntry(file.name, jsonRes.rows.length, '📦 JSON');
            } catch (err) {
              alert(`❌ Error reading JSON file "${file.name}": ` + err.message);
            }
            checkSpiderUploadComplete(++readCount, files.length);
          };
          reader.readAsText(file);

        } else {
          // CSV / TSV / TXT File Reader
          const reader = new FileReader();
          reader.onload = (e) => {
            const rawText = e.target.result;
            const matrix = parseCsvToMatrix(rawText);
            const headers = matrix.length > 0 ? matrix[0].map(String) : [];
            const rows = matrix.length > 1 ? matrix.slice(1).map(r => r.map(c => String(c || ''))) : [];

            window._spiderUploadedFiles.push({
              file: file,
              name: file.name,
              ext: ext,
              headers: headers,
              rows: rows,
              fileType: ext === 'tsv' ? 'tsv' : (ext === 'txt' ? 'txt' : 'csv')
            });

            addSpiderFileListEntry(file.name, rows.length, ext.toUpperCase());
            checkSpiderUploadComplete(++readCount, files.length);
          };
          reader.readAsText(file);
        }
      });
    }

    function addSpiderFileListEntry(fileName, rowCount, typeBadge) {
      const listContainer = document.getElementById('spider-selected-files-list');
      const itemEl = document.createElement('div');
      itemEl.className = "flex justify-between items-center bg-white p-1.5 rounded border border-red-200 text-xs";
      itemEl.innerHTML = `
        <span class="font-medium text-gray-700 truncate max-w-[190px]" title="${fileName}">📄 ${fileName}</span>
        <span class="text-[10px] text-gray-500 font-mono bg-red-50 px-1.5 py-0.5 rounded border border-red-100">${typeBadge} · ${rowCount} rows</span>
      `;
      listContainer.appendChild(itemEl);
    }

    function checkSpiderUploadComplete(current, total) {
      if (current === total) {
        document.getElementById('spiderUploadText').textContent = `✅ ${total} file(s) loaded & ready`;
      }
    }

    function runSpiderFileScan() {
      if (!window._spiderUploadedFiles || window._spiderUploadedFiles.length === 0) {
        alert("⚠️ Please select 1, 2, or 3 files (CSV, Excel, JSON, TXT) to scan first.");
        return;
      }

      const market = document.getElementById('importMarket').value;
      const btn = document.getElementById('btnSpiderScan');
      btn.innerText = "🕷️ Fetching Rules & Scanning...";
      btn.disabled = true;
      setStatus(`Scanning files for vulgar words (${market})...`);

      google.script.run
        .withSuccessHandler((vulgarList) => {
          btn.innerText = "Scan Files for Vulgar Words";
          btn.disabled = false;
          setStatus("Ready");

          const matches = [];
          if (!vulgarList || vulgarList.length === 0) {
            alert(`ℹ️ No vulgar words dictionary found for market "${market}" (check your Vulgar Words Spreadsheet).`);
            return;
          }

          window._spiderUploadedFiles.forEach((fileObj, fileIndex) => {
            const headers = fileObj.headers;
            fileObj.rows.forEach((row, rowIndex) => {
              row.forEach((cellVal, colIndex) => {
                const str = String(cellVal || '').trim();
                if (!str) return;

                vulgarList.forEach(vObj => {
                  const w = (typeof vObj === 'object' && vObj.word ? vObj.word : String(vObj)).trim();
                  if (!w) return;

                  const escaped = w.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
                  const regex = new RegExp('(^|[^\\p{L}\\p{N}])' + escaped + '([^\\p{L}\\p{N}]|$)', 'iu');

                  if (regex.test(str)) {
                    matches.push({
                      fileIndex: fileIndex,
                      fileName: fileObj.name,
                      fileType: fileObj.fileType,
                      rowIndex: rowIndex,
                      colIndex: colIndex,
                      headerName: headers[colIndex] || `Column ${colIndex + 1}`,
                      cellVal: cellVal,
                      matchedWord: w
                    });
                  }
                });
              });
            });
          });

          window._spiderMatches = matches;

          if (matches.length === 0) {
            alert(`✅ Clean! 0 vulgar/prohibited words found across all ${window._spiderUploadedFiles.length} uploaded file(s) for market "${market}".`);
          } else {
            openVulgarSpiderModal(matches, market);
          }
        })
        .withFailureHandler((err) => {
          btn.innerText = "Scan Files for Vulgar Words";
          btn.disabled = false;
          setStatus("Error");
          alert("❌ Error fetching vulgar words dictionary: " + err.message);
        })
        .getVulgarWordsDictionary(market, true);
    }

    function openVulgarSpiderModal(matches, market) {
      const modal = document.getElementById('vulgar-spider-modal');
      const countBadge = document.getElementById('spider-match-count-badge');
      const itemsContainer = document.getElementById('spider-matches-container');

      countBadge.textContent = `${matches.length} matches across ${window._spiderUploadedFiles.length} file(s) [${market}]`;
      itemsContainer.innerHTML = '';

      matches.forEach((m, mIdx) => {
        const card = document.createElement('div');
        card.className = "bg-white p-4 rounded-lg border border-red-200 shadow-sm space-y-2";
        card.id = `spider-match-card-${mIdx}`;

        const escapedWord = m.matchedWord.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
        const highlighted = (m.cellVal || '').replace(new RegExp('(' + escapedWord + ')', 'gi'), '<mark class="bg-yellow-200 text-red-900 font-bold px-0.5 rounded">$1</mark>');

        card.innerHTML = `
          <div class="flex justify-between items-center border-b pb-2">
            <div class="flex items-center gap-2">
              <span class="text-xs font-bold text-gray-700 bg-gray-100 px-2 py-0.5 rounded">📄 ${m.fileName}</span>
              <span class="text-xs text-gray-500">Row ${m.rowIndex + 1} · <b>${m.headerName}</b></span>
            </div>
            <span class="text-[10px] font-bold text-white bg-red-600 px-2 py-0.5 rounded uppercase font-mono">🤬 ${m.matchedWord}</span>
          </div>
          <div class="text-xs text-gray-500">
            <span class="font-semibold text-gray-700">Found in context:</span>
            <div class="mt-1 p-2 bg-gray-50 rounded border border-gray-200 font-mono text-xs text-gray-800 break-words leading-relaxed">
              ${highlighted}
            </div>
          </div>
          <div class="space-y-1">
            <label class="text-xs font-bold text-gray-700">Edit Field Value:</label>
            <textarea id="spider-edit-input-${mIdx}" rows="2" class="w-full p-2 border border-gray-300 rounded text-xs font-mono focus:ring-2 focus:ring-red-500 focus:outline-none" oninput="updateSpiderCellValue(${mIdx}, this.value)">${m.cellVal}</textarea>
          </div>
        `;

        itemsContainer.appendChild(card);
      });

      modal.classList.remove('hidden');
      runGemma4SpiderFalsePositiveFilter(matches, market, 'upload');
    }

    function closeVulgarSpiderModal() {
      if (window._spiderAiSeq) window._spiderAiSeq.upload++;
      const modal = document.getElementById('vulgar-spider-modal');
      modal.classList.add('hidden');
    }

    function updateSpiderCellValue(matchIndex, newValue) {
      const match = window._spiderMatches[matchIndex];
      if (!match) return;
      match.cellVal = newValue;
      if (window._spiderUploadedFiles[match.fileIndex] && window._spiderUploadedFiles[match.fileIndex].rows[match.rowIndex]) {
        window._spiderUploadedFiles[match.fileIndex].rows[match.rowIndex][match.colIndex] = newValue;
      }
    }

    function saveAndExportCleanedFiles() {
      if (!window._spiderUploadedFiles || window._spiderUploadedFiles.length === 0) {
        alert("⚠️ No files to export.");
        return;
      }

      window._spiderUploadedFiles.forEach((fileObj) => {
        const outName = fileObj.name.startsWith('cleaned_') ? fileObj.name : ('cleaned_' + fileObj.name);

        if (fileObj.fileType === 'excel' && typeof XLSX !== 'undefined') {
          // Export cleaned Excel .xlsx
          const ws = XLSX.utils.aoa_to_sheet([fileObj.headers, ...fileObj.rows]);
          const wb = XLSX.utils.book_new();
          XLSX.utils.book_append_sheet(wb, ws, 'Cleaned');
          XLSX.writeFile(wb, outName);

        } else if (fileObj.fileType === 'json' && fileObj.jsonMeta && fileObj.jsonMeta.type === 'json_array_of_objects') {
          // Export cleaned JSON Array of Objects
          const cleanedData = fileObj.rows.map(r => {
            const o = {};
            fileObj.headers.forEach((h, idx) => { o[h] = r[idx]; });
            return o;
          });
          const blob = new Blob([JSON.stringify(cleanedData, null, 2)], { type: 'application/json;charset=utf-8;' });
          triggerSpiderBlobDownload(blob, outName);

        } else {
          // Export cleaned CSV / Text / TSV
          const csvContent = serializeMatrixToCsv(fileObj.headers, fileObj.rows);
          const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
          triggerSpiderBlobDownload(blob, outName);
        }
      });

      alert(`✅ Cleaned file(s) exported and downloaded successfully!`);
      closeVulgarSpiderModal();
    }

    function triggerSpiderBlobDownload(blob, filename) {
      const url = URL.createObjectURL(blob);
      const link = document.createElement('a');
      link.setAttribute('href', url);
      link.setAttribute('download', filename);
      document.body.appendChild(link);
      link.click();
      document.body.removeChild(link);
      URL.revokeObjectURL(url);
    }

    // --- 🕷️ WORKSPACE WORD SPIDER SCANNER ---
    window._workspaceSpiderMatches = [];

    function runWordSpiderWorkspaceScan() {
      const btn = document.getElementById('btnWordSpider');
      if (btn) {
        btn.disabled = true;
        btn.innerHTML = `<span>⏳</span> Scanning Buffer...`;
      }

      const market = (appData.config && appData.config.market) ? appData.config.market : (document.getElementById('importMarket') ? document.getElementById('importMarket').value : 'GENERIC');

      google.script.run
        .withSuccessHandler((response) => {
          if (btn) {
            btn.disabled = false;
            btn.innerHTML = `Word spider`;
          }

          if (!response || !response.success) {
            alert(response && response.error ? response.error : `⚠️ Error loading Word Spider dictionary for market "${market}".`);
            return;
          }

          console.log(`🕷️ Word Spider scanned Google Sheet buffer (${response.dictionaryWordCount} dictionary words). Found: ${response.count} matches.`);

          window._workspaceSpiderMatches = response.matches || [];

          if (window._workspaceSpiderMatches.length === 0) {
            alert(`✅ Clean! 0 prohibited / vulgar words detected across all Products, Option Groups, and Options in the spreadsheet buffer for market "${market}". Ready for CSV export!`);
          } else {
            openWorkspaceSpiderModal(window._workspaceSpiderMatches, market);
          }
        })
        .withFailureHandler((err) => {
          if (btn) {
            btn.disabled = false;
            btn.innerHTML = `Word spider`;
          }
          alert("❌ Error running Word Spider buffer scan: " + err.message);
        })
        .runWorkspaceSpiderScan(market);
    }

    function openWorkspaceSpiderModal(matches, market) {
      const modal = document.getElementById('workspace-spider-modal');
      const countBadge = document.getElementById('workspace-spider-match-count-badge');
      const itemsContainer = document.getElementById('workspace-spider-matches-container');

      countBadge.textContent = `${matches.length} prohibited word match(es) found in spreadsheet buffer [${market}]`;
      itemsContainer.innerHTML = '';

      matches.forEach((m, mIdx) => {
        const card = document.createElement('div');
        card.className = "bg-white p-4 rounded-xl border border-red-200 shadow-sm space-y-2.5";
        card.id = `workspace-spider-card-${mIdx}`;

        const escapedWord = m.matchedWord.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
        const highlighted = (m.cellVal || '').replace(new RegExp('(' + escapedWord + ')', 'gi'), '<mark class="bg-yellow-200 text-red-900 font-bold px-1 rounded">$1</mark>');

        card.innerHTML = `
          <div class="flex justify-between items-center border-b pb-2">
            <div class="flex items-center gap-2 flex-wrap">
              <span class="text-xs font-bold text-gray-800 bg-gray-100 px-2 py-0.5 rounded">${m.entityBadge}</span>
              <span class="text-xs font-bold text-gray-900">${m.itemTitle}</span>
              <span class="text-[11px] text-gray-500 font-medium">· Row ${m.rowNum} · <b>${m.fieldLabel}</b></span>
            </div>
            <span class="text-[10px] font-bold text-white bg-red-600 px-2 py-0.5 rounded uppercase font-mono tracking-wider">🤬 ${m.matchedWord}</span>
          </div>
          <div class="text-xs text-gray-500">
            <span class="font-semibold text-gray-700">Found in spreadsheet buffer:</span>
            <div class="mt-1 p-2 bg-gray-50 rounded border border-gray-200 font-mono text-xs text-gray-800 break-words leading-relaxed">
              ${highlighted}
            </div>
          </div>
          <div class="space-y-1">
            <label class="text-xs font-bold text-gray-700">Clean / Replace Value in Spreadsheet:</label>
            <textarea id="workspace-spider-input-${mIdx}" rows="2" class="w-full p-2 border border-gray-300 rounded text-xs font-mono focus:ring-2 focus:ring-red-500 focus:outline-none" oninput="updateWorkspaceSpiderCellValue(${mIdx}, this.value)">${m.cellVal}</textarea>
          </div>
        `;

        itemsContainer.appendChild(card);
      });

      modal.classList.remove('hidden');
      runGemma4SpiderFalsePositiveFilter(matches, market, 'workspace');
    }

    // --- ✨ GEMMA 4 VULGAR WORD SPIDER FALSE-POSITIVE FILTER (Non-Destructive) ---
    window._spiderAiSeq = { upload: 0, workspace: 0 };

    async function runGemma4SpiderFalsePositiveFilter(matches, market, mode) {
      if (!Array.isArray(matches) || matches.length === 0) return;
      if (!window.IrisAI || typeof window.IrisAI.detect !== 'function') return;

      const runSeq = ++window._spiderAiSeq[mode];
      let aiInfo = null;
      try {
        aiInfo = await window.IrisAI.detect({ silent: true, skipExtensionBridge: true });
      } catch (e) { return; }

      // Strictly run on Gemma 4 / Direct Local AI (LOCAL_HOST or IN_PAGE_DIRECT). Zero overhead for non-AI or Nano Bridge users.
      if (!aiInfo || !aiInfo.ok || (aiInfo.channel !== 'LOCAL_HOST' && aiInfo.channel !== 'IN_PAGE_DIRECT')) return;
      if (window._spiderAiSeq[mode] !== runSeq) return;

      const modelLabel = aiInfo.modelName || 'Gemma 4';
      const badgeId = mode === 'workspace' ? 'workspace-spider-match-count-badge' : 'spider-match-count-badge';
      const cardPrefix = mode === 'workspace' ? 'workspace-spider-card-' : 'spider-match-card-';
      const countBadge = document.getElementById(badgeId);
      const baseBadgeText = countBadge ? countBadge.textContent : '';

      if (countBadge) {
        countBadge.textContent = `${baseBadgeText} · ✨ ${modelLabel} reviewing false positives...`;
      }

      window.IrisAI.log(
        aiInfo.tier === 'gemma4' ? 'gemma4' : 'nano',
        `Vulgar Word Spider (${mode}, ${market}) -> ${modelLabel} (${aiInfo.channel}) evaluating ${matches.length} match(es) for culinary/substring false positives...`
      );

      const spiderSchema = {
        type: 'object',
        properties: {
          verdicts: {
            type: 'array',
            items: {
              type: 'object',
              properties: {
                idx: { type: 'integer' },
                status: { type: 'string', enum: ['REAL_VIOLATION', 'SAFE_FOOD_TERM'] },
                reason: { type: 'string' }
              },
              required: ['idx', 'status', 'reason'],
              additionalProperties: false
            }
          }
        },
        required: ['verdicts'],
        additionalProperties: false
      };

      const CHUNK_SIZE = 20;
      let safeCount = 0;
      let realCount = 0;

      for (let start = 0; start < matches.length; start += CHUNK_SIZE) {
        if (window._spiderAiSeq[mode] !== runSeq) return;
        const chunk = matches.slice(start, start + CHUNK_SIZE).map((m, offset) => ({
          idx: start + offset,
          word: String(m.matchedWord || ''),
          field: String(m.fieldLabel || m.headerName || ''),
          context: String(m.cellVal || '').slice(0, 150)
        }));

        const prompt = `You are a food-delivery catalog compliance reviewer for market ${market}.
A keyword scanner flagged these menu/product text snippets because they contain a substring from a prohibited/vulgar word list.
For EACH item, decide whether the matched word in its full food/retail context is:
- "SAFE_FOOD_TERM": A harmless culinary term, ingredient, brand, or substring false positive (e.g. "cocktail", "assorted", "shiitake", "cumin", "nigiri", "puttanesca", "piccata", "spicy", "titbits", "penne", "sex on the beach" cocktail, "hellmann's", normal dish word containing a short taboo substring).
- "REAL_VIOLATION": Genuine profanity, slur, explicit vulgarity, hate speech, illegal drug reference, or actually prohibited content.
SAFETY RULE: When in doubt or ambiguous, ALWAYS return "REAL_VIOLATION". Never dismiss a genuine violation.
Keep "reason" concise (under 12 words). NEVER use double quotes inside text values (use single quotes '...' instead).
Return ONLY valid minified JSON (no markdown, no explanation):
{"verdicts":[{"idx":0,"status":"SAFE_FOOD_TERM|REAL_VIOLATION","reason":"..."}]}

Matches:
${JSON.stringify(chunk)}`;

        try {
          const res = await window.IrisAI.prompt({
            task: `SPIDER_FP_FILTER_${mode.toUpperCase()}_${Math.floor(start / CHUNK_SIZE) + 1}`,
            prompt: prompt,
            timeoutMs: start === 0 ? 90000 : 75000,
            skipMeasure: true
          });
          if (window._spiderAiSeq[mode] !== runSeq) return;

          const parsedSp = window.IrisAI.parseJsonList(res && res.value, 'verdicts', ['idx', 'status', 'reason']);
          const verdicts = parsedSp.items;

          verdicts.forEach(v => {
            if (!v || typeof v.idx !== 'number') return;
            const card = document.getElementById(cardPrefix + v.idx);
            if (!card) return;
            const prevBanner = card.querySelector('.iris-spider-ai-verdict');
            if (prevBanner) prevBanner.remove();

            const isSafe = v.status === 'SAFE_FOOD_TERM';
            if (isSafe) {
              safeCount++;
              card.classList.remove('border-red-200');
              card.classList.add('border-emerald-300', 'bg-emerald-50/30');
            } else {
              realCount++;
            }

            const banner = document.createElement('div');
            banner.className = isSafe
              ? 'iris-spider-ai-verdict flex items-center gap-1.5 text-[11px] font-semibold px-2.5 py-1.5 rounded-md bg-emerald-50 text-emerald-800 border border-emerald-200'
              : 'iris-spider-ai-verdict flex items-center gap-1.5 text-[11px] font-semibold px-2.5 py-1.5 rounded-md bg-rose-50 text-rose-800 border border-rose-200';
            const label = isSafe
              ? `✨ ${modelLabel} · Likely Safe Food Term`
              : `✨ ${modelLabel} · Confirmed Violation`;
            const reasonTxt = v.reason ? ` — ${String(v.reason).trim()}` : '';
            banner.textContent = label + reasonTxt + (isSafe ? ' (non-destructive hint; review before leaving unchanged)' : '');
            card.insertBefore(banner, card.children[1] || null);
          });
        } catch (e) {
          console.warn(`[IRIS AI] ${modelLabel} spider filter batch skipped:`, e);
        }
      }

      if (window._spiderAiSeq[mode] !== runSeq) return;
      if (countBadge) {
        countBadge.textContent = `${baseBadgeText} · ✨ ${modelLabel}: ${safeCount} likely false positive(s), ${realCount} confirmed`;
      }
      window.IrisAI.log(
        aiInfo.tier === 'gemma4' ? 'gemma4' : 'nano',
        `Vulgar Word Spider (${mode}) AI review complete -> ${safeCount} likely safe food term(s), ${realCount} confirmed violation(s).`
      );
    }

    function closeWorkspaceSpiderModal() {
      if (window._spiderAiSeq) window._spiderAiSeq.workspace++;
      const modal = document.getElementById('workspace-spider-modal');
      if (modal) modal.classList.add('hidden');
    }

    function updateWorkspaceSpiderCellValue(matchIndex, newValue) {
      const match = window._workspaceSpiderMatches[matchIndex];
      if (!match) return;
      match.cellVal = newValue;
    }

    function saveWorkspaceSpiderChanges() {
      if (!window._workspaceSpiderMatches || window._workspaceSpiderMatches.length === 0) {
        closeWorkspaceSpiderModal();
        return;
      }

      const saveBtn = document.getElementById('btnSaveWorkspaceSpider');
      if (saveBtn) {
        saveBtn.disabled = true;
        saveBtn.innerHTML = `<span>⏳</span> Saving to Spreadsheet...`;
      }

      const fixes = window._workspaceSpiderMatches.map(m => ({
        table: m.table,
        rowNum: m.rowNum,
        colNum: m.colNum,
        newVal: m.cellVal
      }));

      google.script.run
        .withSuccessHandler((count) => {
          if (saveBtn) {
            saveBtn.disabled = false;
            saveBtn.innerHTML = `<span>💾 Save Changes to Workspace</span>`;
          }
          closeWorkspaceSpiderModal();
          loadData();
          alert(`✅ Word Spider: ${count} cell(s) saved directly to your Google Spreadsheet buffer!`);
        })
        .withFailureHandler((err) => {
          if (saveBtn) {
            saveBtn.disabled = false;
            saveBtn.innerHTML = `<span>💾 Save Changes to Workspace</span>`;
          }
          alert("❌ Error saving spider fixes: " + err.message);
        })
        .batchApplySpiderFixes(fixes);
    }

    // ==========================================
    // 📦 PIM STORES GLOBAL WORKSPACE BRIDGE
    // ==========================================
    window.openPimStoresWorkspace = function () {
      const workspace = document.getElementById('pim-store-workspace');
      if (workspace) {
        workspace.classList.remove('hidden');
        if (typeof initPimStoreConfig === 'function') initPimStoreConfig();
        if (typeof loadPimWorkspaceData === 'function') loadPimWorkspaceData();
      } else {
        alert("PIM Stores module is loading. Please try again in a moment.");
      }
    };

    window.closePimStoresWorkspace = function () {
      const workspace = document.getElementById('pim-store-workspace');
      if (workspace) workspace.classList.add('hidden');
    };
  </script>



  <div id="sidebar-backdrop" onclick="toggleSidebar()" class="fixed inset-0 z-30 hidden transition-opacity"></div>

  <!-- CASE WORKSPACE PANEL (redesign v3: one step at a time instead of stacked accordions) -->
  <div id="sidebar" class="iris-case fixed inset-y-0 right-0 z-40 transform transition-transform duration-300 ease-in-out translate-x-full flex flex-col" role="dialog" aria-label="Case workspace">
    <div class="iris-case-head">
      <div class="iris-case-title">
        <div>
          <h2>Case workspace</h2>
          <p>Import menu data, check quality and deliver the files.</p>
        </div>
        <button type="button" onclick="toggleSidebar()" class="iris-icon-btn" aria-label="Close" title="Close (Esc)"><svg class="ic" aria-hidden="true"><use href="#ic-x"/></svg></button>
      </div>
      <div class="iris-case-tabs" role="tablist">
        <button type="button" class="iris-case-tab active" data-step="acc-ingest" onclick="irisShowCaseStep('acc-ingest')"><span class="step">1</span>Import</button>
        <button type="button" class="iris-case-tab" data-step="acc-qa" onclick="irisShowCaseStep('acc-qa')"><span class="step">2</span>Quality <span id="sidebar-qa-badge" class="hidden px-1.5 rounded-full bg-red-600 text-white text-[10px] font-bold">0</span></button>
        <button type="button" class="iris-case-tab" data-step="acc-spider" onclick="irisShowCaseStep('acc-spider')"><span class="step">3</span>Word spider</button>
        <button type="button" class="iris-case-tab" data-step="acc-export" onclick="irisShowCaseStep('acc-export')"><span class="step">4</span>Export</button>
      </div>
    </div>

    <div class="iris-case-body">
      <!-- STEP 1: CASE INGESTION & DATA PASTE -->
      <section id="acc-ingest" class="iris-case-step">
        <div class="iris-grid2">
          <div class="iris-field">
            <label class="iris-label" for="caseIdInput"><span>Case ID <span class="req">*</span></span></label>
            <input type="text" id="caseIdInput" class="iris-input" placeholder="Enter Case ID">
          </div>
          <div class="iris-field">
            <label class="iris-label" for="providerIdInput"><span>Provider ID <span class="req">*</span></span></label>
            <input type="text" id="providerIdInput" class="iris-input" placeholder="Enter Provider ID">
          </div>
        </div>
        <div class="iris-field">
          <label class="iris-label" for="importMarket">Country / market</label>
          <select id="importMarket" class="iris-input">
            <option value="PT">🇵🇹 PT (Portugal)</option>
            <option value="PL">🇵🇱 PL (Poland)</option>
            <option value="RO">🇷🇴 RO (Romania)</option>
            <option value="CZ">🇨🇿 CZ (Czechia)</option>
            <option value="SK">🇸🇰 SK (Slovakia)</option>
            <option value="BG">🇧🇬 BG (Bulgaria)</option>
            <option value="UA">🇺🇦 UA (Ukraine)</option>
            <option value="LT">🇱🇹 LT (Lithuania)</option>
            <option value="LV">🇱🇻 LV (Latvia)</option>
            <option value="EE">🇪🇪 EE (Estonia)</option>
            <option value="CY">🇨🇾 CY (Cyprus)</option>
            <option value="CY-EN">🇨🇾 CY-EN (Cyprus - English)</option>
            <option value="ES">🇪🇸 ES (Spain)</option>
            <option value="AZ">🇦🇿 AZ (Azerbaijan)</option>
            <option value="MT">🇲🇹 MT (Malta)</option>
            <option value="GH">🇬🇭 GH (Ghana)</option>
            <option value="KE">🇰🇪 KE (Kenya)</option>
            <option value="EN">🇬🇧 EN (General)</option>
          </select>
        </div>
        <div class="iris-field">
          <label class="iris-label">Menu file</label>
          <div class="iris-drop">
            <input type="file" id="fileUploader" accept=".csv, .xlsx, .xls, .jpg, .jpeg, .png, .json" onchange="handleUniversalFileUpload(event)">
            <svg class="ic" aria-hidden="true"><use href="#ic-file"/></svg>
            <span class="iris-drop-title" id="uploadStatusText">Process JSON, CSV, Excel, or Image</span>
            Drop a file here or click to browse
            <canvas id="procCanvas" style="display:none;"></canvas>
          </div>
          <button type="button" onclick="launchAiPdfWorkflow()" class="iris-btn iris-btn-ghost" style="margin-top:8px"><svg class="ic sm" aria-hidden="true"><use href="#ic-file"/></svg>Prepare PDF prompt for Gemini</button>
        </div>
        <div class="iris-field">
          <label class="iris-label" for="csvInput">Raw data (JSON / CSV)
            <button type="button" onclick="pasteFromClipboardToInput()" class="iris-btn iris-btn-ghost"><svg class="ic sm" aria-hidden="true"><use href="#ic-clip"/></svg>Paste from clipboard</button>
          </label>
          <textarea id="csvInput" rows="4" class="iris-input" placeholder='Paste standard JSON, CSV, or AI result here...'></textarea>
        </div>
        <div class="iris-checks">
          <label for="chkAppend"><input type="checkbox" id="chkAppend">Append to existing data</label>
          <label for="chkImages"><input type="checkbox" id="chkImages">Download images to Drive</label>
        </div>
        <button onclick="runImport()" id="btnImport" class="iris-btn iris-btn-primary iris-btn-block">Run Smart Import</button>
      </section>

      <!-- STEP 2: QUALITY & LOCALIZATION AUDITS -->
      <section id="acc-qa" class="iris-case-step hidden">
        <div class="iris-row">
          <span class="iris-row-title">Quality check</span>
          <span id="qa-badge" class="hidden px-2 py-0.5 bg-red-100 text-red-700 text-[10px] rounded-full font-bold">0 Issues</span>
        </div>
        <button onclick="runQualityCheck()" id="btnQA" class="iris-btn iris-btn-primary iris-btn-block">Run Check</button>
        <button onclick="runDuplicateCheck()" id="btnDup" class="iris-btn iris-btn-block">Find Duplicates</button>
        <button onclick="runTranslation()" id="btnTrans" class="iris-btn iris-btn-block">Translate to English</button>
        <button onclick="openSimulation()" class="iris-btn iris-btn-block"><svg class="ic sm" aria-hidden="true"><use href="#ic-phone"/></svg>Open Visual Simulation</button>
        <button type="button" onclick="irisOpenAuditModal()" id="btnViewAudit" class="iris-tile" style="margin-top:6px"><span class="iris-tile-ic"><svg class="ic" aria-hidden="true"><use href="#ic-shield"/></svg></span><span><b>View audit results</b><small id="audit-open-summary">Run a check to see the issues</small></span></button>
      </section>

      <!-- STEP 3: VULGAR WORD SPIDER SCANNER (files) -->
      <section id="acc-spider" class="iris-case-step hidden">
        <div id="spider-csv-section">
          <p class="iris-intro">Scan up to 3 files (CSV, Excel .xlsx/.xls, JSON, TXT, TSV) for words that are prohibited in this market, then clean and re-export them.</p>
          <div class="iris-drop iris-field">
            <input type="file" id="spiderCsvUploader" accept=".csv, .xlsx, .xls, .json, .txt, .tsv" multiple onchange="handleSpiderUniversalFileSelect(event)">
            <svg class="ic" aria-hidden="true"><use href="#ic-file"/></svg>
            <span class="iris-drop-title" id="spiderUploadText">Select 1, 2, or 3 Files (CSV, Excel, JSON, TXT)</span>
            .csv, .xlsx, .json, .txt, .tsv
          </div>
          <div id="spider-selected-files-list" class="space-y-1.5 hidden" style="margin-bottom:14px"></div>
          <button onclick="runSpiderFileScan()" id="btnSpiderScan" class="iris-btn iris-btn-primary iris-btn-block">Scan Files for Vulgar Words</button>
        </div>
      </section>

      <!-- STEP 4: EXPORT, FEEDBACK & RESET -->
      <section id="acc-export" class="iris-case-step hidden">
        <button type="button" onclick="openExportModal('airtable')" class="iris-tile"><span class="iris-tile-ic brand"><svg class="ic" aria-hidden="true"><use href="#ic-send"/></svg></span><span><b>Extract &amp; download CSV files</b><small>Product list, categories and option groups</small></span></button>
        <button type="button" onclick="openFeedbackModal()" class="iris-tile"><span class="iris-tile-ic"><svg class="ic" aria-hidden="true"><use href="#ic-star"/></svg></span><span><b>Submit case feedback</b><small>Required before starting a new case</small></span></button>
        <button type="button" onclick="openTeamsReport()" class="iris-tile"><span class="iris-tile-ic"><svg class="ic" aria-hidden="true"><use href="#ic-msg"/></svg></span><span><b>Report an issue on Teams</b><small>Sends the source URL to the Iris team</small></span></button>
        <button type="button" onclick="runReset()" class="iris-tile danger"><span class="iris-tile-ic"><svg class="ic" aria-hidden="true"><use href="#ic-reset"/></svg></span><span><b>Reset / clear workspace</b><small>Deletes all data in your buffer</small></span></button>
      </section>
    </div>

    <div class="iris-case-foot">
      <div id="sidebar-status">Ready</div>
    </div>
  </div>
  </div>
  <!-- AUDIT RESULTS MODAL (redesign v3): one place for every audit issue, with Fix / Ignore actions -->
  <!-- ACCESS CONTROL CENTER (admin only): its own script block so it can never stop the table from loading -->
  <div id="access-modal" class="fixed inset-0 z-[999999] hidden" role="dialog" aria-label="Access control center">
    <div class="absolute inset-0 bg-slate-900/50" onclick="irisCloseAccessCenter()"></div>
    <div class="absolute top-[4vh] left-1/2 -translate-x-1/2 w-[900px] max-w-[95vw] max-h-[92vh] flex flex-col bg-white rounded-xl shadow-2xl border border-slate-200 font-sans">
      <div class="px-5 py-4 border-b border-slate-200 flex items-start justify-between gap-4">
        <div>
          <h3 class="text-base font-bold text-slate-900">Access control center</h3>
          <p class="text-xs text-slate-500 mt-0.5">Admin only. See who can open which file, fix missing access, and choose where buffers are stored.</p>
        </div>
        <button type="button" onclick="irisCloseAccessCenter()" class="text-slate-400 hover:text-slate-700 text-2xl leading-none font-bold">&times;</button>
      </div>
      <div class="overflow-y-auto flex-1 p-5 space-y-5 bg-slate-50">
        <div id="acc-msg" class="hidden text-xs rounded-lg border px-3 py-2"></div>

        <section class="bg-white border border-slate-200 rounded-lg p-4 space-y-3">
          <h4 class="text-xs font-bold text-slate-700 uppercase tracking-wide">Settings</h4>
          <div>
            <label class="block text-[11px] font-semibold text-slate-600 mb-1">Iris Buffers folder (new buffers are created here, not in your My Drive)</label>
            <input id="acc-buffer-folder" type="text" class="w-full border border-slate-300 rounded-lg px-3 py-2 text-xs" placeholder="Paste the folder link or ID">
            <div id="acc-buffer-folder-state" class="text-[11px] text-slate-500 mt-1"></div>
          </div>
          <div>
            <label class="block text-[11px] font-semibold text-slate-600 mb-1">CSV export backup folder</label>
            <input id="acc-export-folder" type="text" class="w-full border border-slate-300 rounded-lg px-3 py-2 text-xs" placeholder="Paste the folder link or ID">
            <div id="acc-export-folder-state" class="text-[11px] text-slate-500 mt-1"></div>
          </div>
          <div>
            <label class="block text-[11px] font-semibold text-slate-600 mb-1">Extra admins (emails, comma separated). Built-in admin: andre.homem@cognizant.com</label>
            <input id="acc-extra-admins" type="text" class="w-full border border-slate-300 rounded-lg px-3 py-2 text-xs" placeholder="name@cognizant.com, other@cognizant.com">
          </div>
          <button type="button" id="acc-save" onclick="irisAccSave()" class="px-4 py-2 text-xs font-bold text-white bg-green-600 hover:bg-green-700 rounded-lg">Save settings</button>
        </section>

        <section class="bg-white border border-slate-200 rounded-lg p-4 space-y-3">
          <div class="flex flex-wrap items-center justify-between gap-2">
            <h4 class="text-xs font-bold text-slate-700 uppercase tracking-wide">Provisioned users <span id="acc-user-count" class="font-normal text-slate-400"></span></h4>
            <div class="flex flex-wrap gap-2">
              <button type="button" onclick="irisAccCheckAll()" class="px-3 py-1.5 text-xs font-bold border border-slate-300 rounded-lg bg-white hover:bg-slate-100">Check all</button>
              <button type="button" onclick="irisAccFixAll()" class="px-3 py-1.5 text-xs font-bold text-white bg-green-600 hover:bg-green-700 rounded-lg">Fix all missing access</button>
              <button type="button" onclick="irisAccMoveBuffers()" class="px-3 py-1.5 text-xs font-bold border border-slate-300 rounded-lg bg-white hover:bg-slate-100">Move buffers into the folder</button>
            </div>
          </div>
          <div id="acc-users" class="divide-y divide-slate-100 text-xs"></div>
        </section>

        <section class="bg-white border border-slate-200 rounded-lg p-4 space-y-2">
          <h4 class="text-xs font-bold text-slate-700 uppercase tracking-wide">Provision a new user</h4>
          <p class="text-[11px] text-slate-500">Creates the buffer inside the Buffers folder, shares it, and grants the standard access to the other files.</p>
          <div class="flex gap-2">
            <input id="acc-new-email" type="text" class="flex-1 border border-slate-300 rounded-lg px-3 py-2 text-xs" placeholder="name@cognizant.com">
            <button type="button" onclick="irisAccProvision()" class="px-4 py-2 text-xs font-bold text-white bg-green-600 hover:bg-green-700 rounded-lg">Provision</button>
          </div>
        </section>
      </div>
    </div>
  </div>
  <script>
    // Access control center (admin only). The server re-checks admin on every call.
    var irisAccData = null;
    var IRIS_OK = '\u2713';
    var IRIS_BAD = '\u2717';

    function irisAccEsc(s) {
      var box = document.createElement('div');
      box.textContent = String(s === undefined || s === null ? '' : s);
      return box.innerHTML;
    }

    function irisAccMsg(text, isError) {
      var el = document.getElementById('acc-msg');
      if (!el) return;
      el.textContent = text;
      el.className = 'text-xs rounded-lg border px-3 py-2 ' + (isError ? 'bg-red-50 border-red-200 text-red-700' : 'bg-green-50 border-green-200 text-green-800');
    }

    function irisAccFail(err) {
      irisAccMsg((err && err.message) ? err.message : String(err), true);
    }

    function irisAccRun(fn, args, done) {
      var runner = google.script.run
        .withSuccessHandler(done)
        .withFailureHandler(irisAccFail);
      runner[fn].apply(runner, args || []);
    }

    function irisOpenAccessCenter() {
      var modal = document.getElementById('access-modal');
      if (!modal) return;
      var sidebar = document.getElementById('sidebar');
      if (sidebar && !sidebar.classList.contains('translate-x-full') && typeof toggleSidebar === 'function') toggleSidebar();
      modal.classList.remove('hidden');
      irisAccReload();
    }

    function irisCloseAccessCenter() {
      var modal = document.getElementById('access-modal');
      if (modal) modal.classList.add('hidden');
    }

    function irisAccReload() {
      irisAccRun('getAccessCenterData', [], function (data) {
        irisAccData = data;
        document.getElementById('acc-buffer-folder').value = data.bufferFolder.id || '';
        document.getElementById('acc-export-folder').value = data.exportFolder.id || '';
        document.getElementById('acc-extra-admins').value = data.extraAdmins || '';
        irisAccFolderState('acc-buffer-folder-state', data.bufferFolder, 'No Buffers folder set yet. Provisioning is blocked until you set one.');
        irisAccFolderState('acc-export-folder-state', data.exportFolder, 'Folder not reachable.');
        irisAccRenderUsers();
      });
    }

    function irisAccFolderState(id, info, emptyText) {
      var el = document.getElementById(id);
      if (!el) return;
      if (info.ok) { el.textContent = IRIS_OK + ' ' + info.name; el.className = 'text-[11px] text-green-700 mt-1'; }
      else { el.textContent = IRIS_BAD + ' ' + (info.id ? 'Cannot open this folder.' : emptyText); el.className = 'text-[11px] text-red-600 mt-1'; }
    }

    function irisAccRenderUsers() {
      var box = document.getElementById('acc-users');
      var users = (irisAccData && irisAccData.users) || [];
      document.getElementById('acc-user-count').textContent = '(' + users.length + ')';
      if (!users.length) { box.innerHTML = '<div class="py-3 text-slate-400">No users provisioned yet.</div>'; return; }
      box.innerHTML = users.map(function (u, i) {
        var where = u.inFolder ? '<span class="text-green-700">' + IRIS_OK + ' in Buffers folder</span>'
          : '<span class="text-amber-700">in "' + irisAccEsc(u.parent || '?') + '"</span>';
        return '<div class="py-2.5" data-email="' + irisAccEsc(u.email) + '">' +
          '<div class="flex flex-wrap items-center justify-between gap-2">' +
            '<div class="min-w-0"><div class="font-semibold text-slate-800 truncate">' + irisAccEsc(u.email) + '</div>' +
            '<div class="text-[11px] text-slate-500">' + irisAccEsc(u.bufferName) + ' - ' + where + '</div></div>' +
            '<div class="flex gap-2">' +
              '<button type="button" class="px-2.5 py-1 text-[11px] font-bold border border-slate-300 rounded-lg bg-white hover:bg-slate-100" onclick="irisAccCheckOne(' + i + ')">Check</button>' +
              '<button type="button" class="px-2.5 py-1 text-[11px] font-bold text-white bg-green-600 hover:bg-green-700 rounded-lg" onclick="irisAccFixOne(' + i + ')">Fix</button>' +
            '</div></div>' +
          '<div id="acc-detail-' + i + '" class="mt-2"></div></div>';
      }).join('');
    }

    function irisAccRenderRows(i, rows) {
      var el = document.getElementById('acc-detail-' + i);
      if (!el) return;
      el.innerHTML = '<table class="w-full text-[11px]"><tbody>' + rows.map(function (r) {
        var good = r.ok;
        return '<tr class="' + (good ? 'text-slate-600' : 'text-red-700') + '">' +
          '<td class="py-0.5 w-5 font-bold">' + (good ? IRIS_OK : IRIS_BAD) + '</td>' +
          '<td class="py-0.5">' + irisAccEsc(r.label) + '</td>' +
          '<td class="py-0.5 text-right whitespace-nowrap">needs ' + irisAccEsc(r.need) + ' - has ' + irisAccEsc(r.have) +
          (r.via && good ? ' (' + irisAccEsc(r.via) + ')' : '') + '</td></tr>' +
          (r.note ? '<tr><td></td><td colspan="2" class="text-amber-700 pb-1">' + irisAccEsc(r.note) + '</td></tr>' : '');
      }).join('') + '</tbody></table>';
    }

    function irisAccCheckOne(i) {
      var u = irisAccData.users[i];
      document.getElementById('acc-detail-' + i).textContent = 'Checking...';
      irisAccRun('checkUserAccessAdmin', [u.email], function (rows) { irisAccRenderRows(i, rows); });
    }

    function irisAccFixOne(i) {
      var u = irisAccData.users[i];
      document.getElementById('acc-detail-' + i).textContent = 'Fixing...';
      irisAccRun('fixUserAccessAdmin', [u.email], function (res) {
        irisAccRenderRows(i, res.after);
        var bad = res.granted.filter(function (g) { return !g.ok; });
        irisAccMsg(bad.length ? ('Some access could not be granted for ' + u.email + ': ' + bad.map(function (g) { return g.label + ' (' + g.error + ')'; }).join('; '))
          : (u.email + ': ' + (res.granted.length ? res.granted.length + ' access item(s) granted.' : 'nothing was missing.')), bad.length > 0);
      });
    }

    function irisAccCheckAll() {
      irisAccMsg('Checking every user...', false);
      irisAccRun('checkAllUsersAccessAdmin', [], function (list) {
        var problems = list.filter(function (x) { return x.missing.length; });
        irisAccMsg(problems.length
          ? (problems.length + ' of ' + list.length + ' user(s) have missing access: ' + problems.map(function (p) { return p.email + ' -> ' + p.missing.join(', '); }).join(' | '))
          : ('All ' + list.length + ' user(s) have the access they need.'), problems.length > 0);
      });
    }

    function irisAccFixAll() {
      if (!confirm('Grant the missing access to every provisioned user?')) return;
      irisAccMsg('Fixing...', false);
      irisAccRun('fixAllUsersAccessAdmin', [], function (list) {
        var changed = list.reduce(function (n, x) { return n + x.changes; }, 0);
        var failed = [];
        list.forEach(function (x) { x.failed.forEach(function (f) { failed.push(x.email + ' -> ' + f); }); });
        irisAccMsg(changed + ' access item(s) granted.' + (failed.length ? ' Could not grant: ' + failed.join(' | ') : ''), failed.length > 0);
      });
    }

    function irisAccMoveBuffers() {
      if (!confirm('Move every user buffer into the Buffers folder?')) return;
      irisAccMsg('Moving...', false);
      irisAccRun('moveBuffersToFolderAdmin', [], function (r) {
        irisAccMsg(r.moved + ' moved, ' + r.already + ' already in "' + r.folder + '".' + (r.failed.length ? ' Failed: ' + r.failed.join(' | ') : ''), r.failed.length > 0);
        irisAccReload();
      });
    }

    function irisAccSave() {
      irisAccRun('saveAccessSettingsAdmin', [{
        bufferFolder: document.getElementById('acc-buffer-folder').value,
        exportFolder: document.getElementById('acc-export-folder').value,
        extraAdmins: document.getElementById('acc-extra-admins').value
      }], function (msg) { irisAccMsg(msg, false); irisAccReload(); });
    }

    function irisAccProvision() {
      var email = document.getElementById('acc-new-email').value.trim();
      if (!email) return;
      irisAccMsg('Creating the buffer...', false);
      irisAccRun('provisionUserAdmin', [email], function (r) {
        var bad = r.granted.filter(function (g) { return !g.ok; });
        irisAccMsg('Provisioned ' + r.email + ' in "' + r.folder + '".' +
          (r.shareError ? ' Sharing the buffer failed: ' + r.shareError + '.' : '') +
          (bad.length ? ' Could not grant: ' + bad.map(function (g) { return g.label + ' (' + g.error + ')'; }).join('; ') : ''), !!(r.shareError || bad.length));
        document.getElementById('acc-new-email').value = '';
        irisAccReload();
      });
    }

    // Any user: calls the server step by step, as this user, and lists which call fails and why.
    function irisRunDiagnostics() {
      var btn = document.getElementById('iris-diag-btn');
      if (btn) { btn.disabled = true; btn.textContent = 'Checking...'; }
      var lines = ['Page: ' + location.href, ''];
      var steps = ['getUserEmail', 'getScraperVersion', 'isIrisAdmin', 'getAirtableData'];
      for (var d = 0; d < 12; d++) steps.push('runSelfDiagnosticsStep:' + d);
      var finish = function () {
        if (btn) { btn.disabled = false; btn.textContent = 'Check my access'; }
        var text = lines.join('\n');
        try { if (navigator.clipboard) navigator.clipboard.writeText(text); } catch (e) {}
        alert(text + '\n\n(Copied to your clipboard. Please send it to the admin.)');
      };
      var next = function (i) {
        if (i >= steps.length) { finish(); return; }
        var parts = steps[i].split(':');
        var fn = parts[0];
        var arg = parts.length > 1 ? Number(parts[1]) : null;
        var runner = google.script.run
          .withSuccessHandler(function (res) {
            if (fn === 'runSelfDiagnosticsStep' && res) {
              lines.push((res.ok ? 'OK    ' : 'FAIL  ') + res.label + (res.detail ? ' - ' + res.detail : ''));
            } else {
              var s = ''; try { s = JSON.stringify(res); } catch (e) {}
              lines.push('OK    ' + fn + (fn === 'getUserEmail' || fn === 'isIrisAdmin' ? '  -> ' + s : ''));
            }
            next(i + 1);
          })
          .withFailureHandler(function (err) {
            lines.push('FAIL  ' + steps[i] + '  -> ' + ((err && err.message) || err));
            next(i + 1);
          });
        if (arg === null) runner[fn](); else runner[fn](arg);
      };
      next(0);
    }

    // Show the menu entry only to admins (the server decides).
    window.addEventListener('load', function () {
      try {
        google.script.run
          .withSuccessHandler(function (isAdmin) {
            var btn = document.getElementById('iris-nav-access');
            if (btn && isAdmin) btn.style.display = 'flex';
          })
          .withFailureHandler(function () {})
          .isIrisAdmin();
      } catch (e) {}
    });
  </script>
  <div id="audit-modal" class="fixed inset-0 z-[999999] hidden" role="dialog" aria-label="Audit results">
    <div class="iris-audit-backdrop absolute inset-0" onclick="irisCloseAuditModal()"></div>
    <div class="iris-audit-card">
      <div class="iris-audit-head">
        <div>
          <h3 id="audit-modal-title">Audit results</h3>
          <p id="audit-modal-sub">Run an audit to see the issues.</p>
        </div>
        <div class="iris-audit-actions">
          <button type="button" class="iris-abtn" onclick="runQualityCheck()">Re-run audit</button>
          <button type="button" class="iris-abtn iris-abtn-icon" onclick="irisCloseAuditModal()" aria-label="Close" title="Close (Esc)"><svg class="ic" aria-hidden="true"><use href="#ic-x"/></svg></button>
        </div>
      </div>
      <div id="audit-filter-bar" class="hidden flex-none px-5 py-2.5 bg-slate-50 border-b border-slate-200"></div>
      <div class="iris-audit-body">
        <div id="audit-empty" class="iris-audit-empty hidden">
          <svg class="ic" aria-hidden="true"><use href="#ic-shield"/></svg>
          <b>No open issues</b>
          <span>Everything the audit found has been fixed or ignored.</span>
        </div>
        <div id="qa-results" class="space-y-2 hidden"></div>
        <div id="dup-wrap" class="hidden">
          <div class="iris-audit-section">Duplicates</div>
          <div id="dup-results" class="space-y-2"></div>
        </div>
      </div>
    </div>
  </div>
  <div id="export-modal" class="fixed inset-0 z-[999999] hidden">
    <div class="absolute inset-0 bg-slate-900/60 backdrop-blur-sm transition-opacity" onclick="closeExportModal()"></div>
    <div class="absolute top-1/2 left-1/2 transform -translate-x-1/2 -translate-y-1/2 bg-white rounded-lg shadow-xl w-[400px] p-6">
      <div class="flex justify-between items-center mb-4">
        <h3 class="text-lg font-bold text-gray-800">Export to CSV</h3>
        <button onclick="closeExportModal()" class="text-gray-400 hover:text-gray-600">
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M18 6L6 18M6 6l12 12"/></svg>
        </button>
      </div>
      <p class="text-xs text-gray-500 mb-4">Airtable requires separate files for linking. Download them in order:</p>
      
      <div class="space-y-2" id="export-buttons-container">
        <button disabled class="w-full py-3 bg-gray-100 text-gray-400 rounded text-sm font-medium flex justify-center items-center">
           Generating files...
        </button>
      </div>
    </div>
  </div>
 <!-- 📋 STREAMLINED MANDATORY STAR FEEDBACK MODAL -->
  <div id="feedback-modal" class="fixed inset-0 z-[999999] hidden">
    <div class="absolute inset-0 bg-slate-900/60 backdrop-blur-sm transition-opacity" onclick="closeFeedbackModal()"></div>
    <div class="absolute top-[10%] left-1/2 transform -translate-x-1/2 bg-white rounded-xl shadow-2xl w-[520px] max-w-[95vw] flex flex-col border border-gray-200 overflow-hidden font-sans">
      
      <!-- Header -->
      <div class="p-4 border-b flex justify-between items-center bg-gray-50 rounded-t-xl">
        <div class="flex items-center gap-2">
          <span class="text-xl">📋</span>
          <h3 class="text-base font-bold text-gray-800">Scrape Feedback & Execution Telemetry</h3>
        </div>
        <button onclick="closeFeedbackModal()" class="text-gray-400 hover:text-gray-600 text-2xl font-bold p-1 leading-none">&times;</button>
      </div>
      
      <div class="p-5 overflow-y-auto flex-1 space-y-4" id="feedback-form-container">
        
        <!-- Case ID & Provider ID Info Row -->
        <div class="grid grid-cols-2 gap-3 bg-blue-50/60 border border-blue-200 p-3 rounded-lg">
            <div>
              <label class="text-[11px] font-bold text-blue-800 uppercase block mb-0.5">Case ID</label>
              <input type="text" id="fb_case_id" readonly class="w-full bg-transparent border-none text-xs font-mono font-bold p-0 text-blue-900 focus:ring-0">
            </div>
            <div>
              <label class="text-[11px] font-bold text-blue-800 uppercase block mb-0.5">Provider / Country</label>
              <div id="fb_provider_country" class="text-xs font-medium text-blue-900">--</div>
            </div>
        </div>

        <!-- Telemetry Execution Metrics Card -->
        <div class="bg-gray-50 border border-gray-200 p-3.5 rounded-lg">
           <h4 class="text-xs font-bold text-gray-700 uppercase tracking-wide mb-2.5 flex items-center gap-1.5">
             <span>⚡</span> Execution Timers & Yield
           </h4>
           <div class="grid grid-cols-3 gap-2 text-center">
             <div class="bg-white p-2 rounded border border-gray-200">
               <div class="text-[10px] text-gray-500 font-semibold uppercase">Scrape Time</div>
               <div class="text-sm font-bold text-amber-600 mt-0.5" id="fb_scrape_time_display">--</div>
             </div>
             <div class="bg-white p-2 rounded border border-gray-200">
               <div class="text-[10px] text-gray-500 font-semibold uppercase">Processing Time</div>
               <div class="text-sm font-bold text-purple-600 mt-0.5" id="fb_process_time_display">--</div>
             </div>
             <div class="bg-white p-2 rounded border border-gray-200">
               <div class="text-[10px] text-gray-500 font-semibold uppercase">Items Yield</div>
               <div class="text-sm font-bold text-green-600 mt-0.5" id="fb_items_count_display">--</div>
             </div>
           </div>
        </div>

        <!-- MANDATORY 5-STAR RATING BAR -->
        <div class="bg-purple-50/70 border border-purple-200 p-4 rounded-xl text-center">
            <label class="text-xs font-bold text-purple-900 uppercase tracking-wide block mb-2">
                Overall Extraction Quality Rating (Mandatory)
            </label>
            <div id="index-star-container" class="flex justify-center items-center gap-3">
                <svg class="index-star-btn cursor-pointer transition-all duration-150 fill-gray-300 hover:scale-110" data-star="1" viewBox="0 0 24 24" width="36" height="36">
                    <path d="M12 17.27L18.18 21l-1.64-7.03L22 9.24l-7.19-.61L12 2 9.19 8.63 2 9.24l5.46 4.73L5.82 21z"/>
                </svg>
                <svg class="index-star-btn cursor-pointer transition-all duration-150 fill-gray-300 hover:scale-110" data-star="2" viewBox="0 0 24 24" width="36" height="36">
                    <path d="M12 17.27L18.18 21l-1.64-7.03L22 9.24l-7.19-.61L12 2 9.19 8.63 2 9.24l5.46 4.73L5.82 21z"/>
                </svg>
                <svg class="index-star-btn cursor-pointer transition-all duration-150 fill-gray-300 hover:scale-110" data-star="3" viewBox="0 0 24 24" width="36" height="36">
                    <path d="M12 17.27L18.18 21l-1.64-7.03L22 9.24l-7.19-.61L12 2 9.19 8.63 2 9.24l5.46 4.73L5.82 21z"/>
                </svg>
                <svg class="index-star-btn cursor-pointer transition-all duration-150 fill-gray-300 hover:scale-110" data-star="4" viewBox="0 0 24 24" width="36" height="36">
                    <path d="M12 17.27L18.18 21l-1.64-7.03L22 9.24l-7.19-.61L12 2 9.19 8.63 2 9.24l5.46 4.73L5.82 21z"/>
                </svg>
                <svg class="index-star-btn cursor-pointer transition-all duration-150 fill-gray-300 hover:scale-110" data-star="5" viewBox="0 0 24 24" width="36" height="36">
                    <path d="M12 17.27L18.18 21l-1.64-7.03L22 9.24l-7.19-.61L12 2 9.19 8.63 2 9.24l5.46 4.73L5.82 21z"/>
                </svg>
            </div>
        </div>

        <!-- Optional Comments Field -->
        <div class="space-y-1.5">
           <label class="text-xs font-bold text-gray-800 flex items-center justify-between">
             <span>Case Observations / Comments (Optional)</span>
           </label>
           <textarea id="fb_general_comment" rows="2" class="w-full p-2.5 border border-gray-300 rounded-lg text-xs focus:ring-2 focus:ring-green-500 focus:outline-none placeholder-gray-400" placeholder="e.g. Missing beverage option group on target site, prices misaligned on pasta section, etc."></textarea>
        </div>

      </div>
      
      <!-- Footer Buttons -->
      <div class="p-4 border-t flex justify-end bg-gray-50 rounded-b-xl gap-2">
        <button onclick="closeFeedbackModal()" class="px-4 py-2 text-gray-600 hover:text-gray-800 font-medium text-xs">Cancel</button>
        <button id="btnSubmitFeedback" disabled onclick="submitFeedbackForm()" class="px-5 py-2 bg-gray-400 text-white rounded-lg font-bold text-xs cursor-not-allowed shadow transition-all">
           <span>Submit Feedback</span>
        </button>
      </div>
    </div>
  </div>

  <!-- 🕷️ VULGAR WORD SPIDER REVIEW & EDIT MODAL -->
  <div id="vulgar-spider-modal" class="fixed inset-0 z-[999999] hidden">
    <div class="absolute inset-0 bg-slate-900/60 backdrop-blur-sm transition-opacity" onclick="closeVulgarSpiderModal()"></div>
    <div class="absolute top-[4%] left-1/2 transform -translate-x-1/2 bg-white rounded-xl shadow-2xl w-[760px] max-w-[95vw] max-h-[92vh] flex flex-col border border-red-300 overflow-hidden font-sans">
      
      <!-- Header -->
      <div class="p-4 border-b flex justify-between items-center bg-red-50">
        <div class="flex items-center gap-2.5">
          <span class="text-2xl">🕷️</span>
          <div>
            <h3 class="text-base font-bold text-red-950 flex items-center gap-2">
              Vulgar Word Spider Scanner
            </h3>
            <span id="spider-match-count-badge" class="text-xs font-semibold text-red-700">0 matches found</span>
          </div>
        </div>
        <button onclick="closeVulgarSpiderModal()" class="text-gray-400 hover:text-gray-700 text-2xl font-bold p-1 leading-none">&times;</button>
      </div>

      <!-- Instruction Banner -->
      <div class="bg-amber-50 border-b border-amber-200 px-4 py-2.5 text-xs text-amber-900 flex items-center gap-2">
        <span>⚠️</span>
        <span>Review detected words below. You can edit the entire field value directly or apply suggested replacements, then click <b>Save & Re-Export</b>.</span>
      </div>

      <!-- Matches Container -->
      <div class="p-5 overflow-y-auto flex-1 space-y-4 bg-gray-50" id="spider-matches-container">
        <!-- Dynamically rendered match cards -->
      </div>

      <!-- Footer -->
      <div class="p-4 border-t flex justify-between items-center bg-white">
        <button onclick="closeVulgarSpiderModal()" class="px-4 py-2 text-gray-600 hover:text-gray-800 text-xs font-semibold">
          Cancel
        </button>
        <button onclick="saveAndExportCleanedFiles()" class="px-5 py-2.5 bg-red-600 hover:bg-red-700 text-white rounded-lg font-bold text-xs shadow-md flex items-center gap-2 transition-all active:scale-95">
          <span>💾 Save & Re-Export Cleaned Files</span>
        </button>
      </div>

    </div>
  </div>

  <!-- 🕷️ WORKSPACE WORD SPIDER REVIEW & FIX MODAL -->
  <div id="workspace-spider-modal" class="fixed inset-0 z-[999999] hidden">
    <div class="absolute inset-0 bg-slate-900/60 backdrop-blur-sm transition-opacity" onclick="closeWorkspaceSpiderModal()"></div>
    <div class="absolute top-[4%] left-1/2 transform -translate-x-1/2 bg-white rounded-xl shadow-2xl w-[780px] max-w-[95vw] max-h-[92vh] flex flex-col border border-red-300 overflow-hidden font-sans">
      
      <!-- Header -->
      <div class="p-4 border-b flex justify-between items-center bg-gradient-to-r from-red-50 to-orange-50">
        <div class="flex items-center gap-2.5">
          <span class="text-2xl">🕷️</span>
          <div>
            <h3 class="text-base font-bold text-red-950 flex items-center gap-2">
              Workspace Word Spider Scanner
            </h3>
            <span id="workspace-spider-match-count-badge" class="text-xs font-semibold text-red-700">0 prohibited word matches found</span>
          </div>
        </div>
        <button onclick="closeWorkspaceSpiderModal()" class="text-gray-400 hover:text-gray-700 text-2xl font-bold p-1 leading-none">&times;</button>
      </div>

      <!-- Instruction Banner -->
      <div class="bg-amber-50 border-b border-amber-200 px-4 py-2.5 text-xs text-amber-900 flex items-center gap-2">
        <span>⚠️</span>
        <span>The words below match prohibited/vulgar terms in the market dictionary. You can edit the text directly and click <b>Save Changes to Workspace</b> to update Google Sheets before exporting.</span>
      </div>

      <!-- Matches Container -->
      <div class="p-5 overflow-y-auto flex-1 space-y-4 bg-gray-50" id="workspace-spider-matches-container">
        <!-- Dynamically rendered match cards -->
      </div>

      <!-- Footer -->
      <div class="p-4 border-t flex justify-between items-center bg-white">
        <button onclick="closeWorkspaceSpiderModal()" class="px-4 py-2 text-gray-600 hover:text-gray-800 text-xs font-semibold">
          Cancel
        </button>
        <button id="btnSaveWorkspaceSpider" onclick="saveWorkspaceSpiderChanges()" class="px-5 py-2.5 bg-red-600 hover:bg-red-700 text-white rounded-lg font-bold text-xs shadow-md flex items-center gap-2 transition-all active:scale-95">
          <span>💾 Save Changes to Workspace</span>
        </button>
      </div>

    </div>
  </div>

  <!-- 🧩 OPTION GROUP QUICK-VIEW POPOVER -->
  <div id="option-group-popover" class="fixed z-[999999] bg-white rounded-xl shadow-2xl border border-indigo-200 w-72 p-3.5 hidden font-sans" onclick="event.stopPropagation()">
    <div class="flex justify-between items-start border-b border-gray-100 pb-2 mb-2">
      <div>
        <h4 id="og-popover-title" class="text-xs font-bold text-gray-900 flex items-center gap-1">🧩 Option Group</h4>
        <span id="og-popover-meta" class="text-[10px] text-gray-500">Min: 0 · Max: 1</span>
      </div>
      <button onclick="closeOptionGroupPopover()" class="text-gray-400 hover:text-gray-600 font-bold text-sm leading-none">&times;</button>
    </div>
    <ul id="og-popover-options" class="max-h-48 overflow-y-auto space-y-1 pr-1">
      <!-- Dynamically filled -->
    </ul>
  </div>

  <!-- 📁 BULK SET CATEGORY MODAL -->
  <div id="bulk-category-modal" class="fixed inset-0 z-[999999] hidden">
    <div class="absolute inset-0 bg-slate-900/60 backdrop-blur-sm transition-opacity" onclick="closeBulkCategoryModal()"></div>
    <div class="absolute top-1/3 left-1/2 transform -translate-x-1/2 bg-white rounded-xl shadow-2xl w-96 p-5 font-sans border border-gray-200">
      <div class="flex justify-between items-center mb-3">
        <h3 class="text-sm font-bold text-gray-900 flex items-center gap-1.5">📁 Set Bulk Category</h3>
        <button onclick="closeBulkCategoryModal()" class="text-gray-400 hover:text-gray-700 text-lg font-bold">&times;</button>
      </div>
      <p class="text-xs text-gray-500 mb-3" id="bulk-cat-count-badge">0 items selected</p>
      <input type="text" id="bulk_category_input" placeholder="e.g. Burgers, Beverages, Desserts" class="w-full p-2 border border-gray-300 rounded-lg text-xs mb-4 focus:ring-2 focus:ring-indigo-500 focus:outline-none">
      <div class="flex justify-end gap-2">
        <button onclick="closeBulkCategoryModal()" class="px-3 py-1.5 text-xs text-gray-600 font-medium hover:bg-gray-100 rounded-lg">Cancel</button>
        <button onclick="applyBulkCategory()" class="px-4 py-1.5 text-xs bg-indigo-600 hover:bg-indigo-700 text-white font-bold rounded-lg shadow-sm">Apply Category</button>
      </div>
    </div>
  </div>

  <!-- 🏷️ BULK ADD TAG MODAL -->
  <div id="bulk-tag-modal" class="fixed inset-0 z-[999999] hidden">
    <div class="absolute inset-0 bg-slate-900/60 backdrop-blur-sm transition-opacity" onclick="closeBulkTagModal()"></div>
    <div class="absolute top-1/3 left-1/2 transform -translate-x-1/2 bg-white rounded-xl shadow-2xl w-96 p-5 font-sans border border-gray-200">
      <div class="flex justify-between items-center mb-3">
        <h3 class="text-sm font-bold text-gray-900 flex items-center gap-1.5">🏷️ Batch Add Tag</h3>
        <button onclick="closeBulkTagModal()" class="text-gray-400 hover:text-gray-700 text-lg font-bold">&times;</button>
      </div>
      <p class="text-xs text-gray-500 mb-3" id="bulk-tag-count-badge">0 items selected</p>
      <input type="text" id="bulk_tag_input" placeholder="e.g. alcohol, bulky, vegan, spicy" class="w-full p-2 border border-gray-300 rounded-lg text-xs mb-4 focus:ring-2 focus:ring-indigo-500 focus:outline-none">
      <div class="flex justify-end gap-2">
        <button onclick="closeBulkTagModal()" class="px-3 py-1.5 text-xs text-gray-600 font-medium hover:bg-gray-100 rounded-lg">Cancel</button>
        <button onclick="applyBulkTag()" class="px-4 py-1.5 text-xs bg-indigo-600 hover:bg-indigo-700 text-white font-bold rounded-lg shadow-sm">Add Tag</button>
      </div>
    </div>
  </div>

  <script>
    // Global click listener to dismiss floating Option Group popover
    window.addEventListener('click', (e) => {
      if (!e.target.closest('#option-group-popover') && !e.target.closest('.pill-bubble')) {
        closeOptionGroupPopover();
      }
    });
  </script>

  <!-- 🪄 TEXT HYGIENE ACTIVITY & MODIFICATION LOG MODAL -->
  <div id="hygiene-log-modal" class="fixed inset-0 z-[999999] hidden">
    <div class="absolute inset-0 bg-slate-900/60 backdrop-blur-sm transition-opacity" onclick="closeHygieneLogModal()"></div>
    <div class="absolute top-[6%] left-1/2 transform -translate-x-1/2 bg-white rounded-xl shadow-2xl w-[720px] max-w-[95vw] max-h-[88vh] flex flex-col border border-indigo-200 overflow-hidden font-sans">
      <div class="p-4 border-b flex justify-between items-center bg-indigo-50/80">
        <div class="flex items-center gap-2">
          <span class="text-xl">🪄</span>
          <div>
            <h3 class="text-sm font-bold text-indigo-950">Text Hygiene & Sanitation Log</h3>
            <span id="hygiene-log-count-badge" class="text-xs font-semibold text-indigo-700">0 modifications</span>
          </div>
        </div>
        <button onclick="closeHygieneLogModal()" class="text-gray-400 hover:text-gray-700 text-2xl font-bold p-1 leading-none">&times;</button>
      </div>

      <div class="p-4 overflow-y-auto flex-1 space-y-3 bg-slate-50" id="hygiene-log-container">
        <!-- Dynamically rendered diff cards -->
      </div>

      <div class="p-3 border-t bg-white flex justify-end">
        <button onclick="closeHygieneLogModal()" class="px-5 py-2 bg-indigo-600 hover:bg-indigo-700 text-white rounded-lg font-bold text-xs shadow transition-all">
          Done & Close Log
        </button>
      </div>
    </div>
  </div>
<!-- 🎨 WATERMARK STUDIO BATCH MODAL -->
<div id="watermark-studio-modal" class="fixed inset-0 z-[999999] hidden">
  <div class="absolute inset-0 bg-slate-900/60 backdrop-blur-sm transition-opacity" onclick="closeWatermarkStudioModal()"></div>
  <div class="absolute top-1/2 left-1/2 transform -translate-x-1/2 -translate-y-1/2 bg-white rounded-xl shadow-2xl w-[520px] max-w-[95vw] border border-emerald-200 overflow-hidden font-sans">
    
    <!-- Modal Header -->
    <div class="p-4 border-b border-emerald-100 bg-emerald-50/80 flex justify-between items-center">
      <div class="flex items-center gap-2.5">
        <span class="text-2xl">🎨</span>
        <div>
          <h3 class="text-sm font-bold text-emerald-950">Watermark Studio</h3>
          <p class="text-[10px] text-emerald-700 font-medium">Bulk Image Stamping & Single ZIP Export</p>
        </div>
      </div>
      <button onclick="closeWatermarkStudioModal()" class="text-gray-400 hover:text-gray-700 text-2xl font-bold leading-none">&times;</button>
    </div>

    <!-- Modal Body -->
    <div class="p-5 space-y-4">
      
      <!-- 1. Scale Selector -->
      <div>
        <label class="block text-[11px] font-bold text-emerald-800 uppercase mb-1">1. Logo Scale Ratio</label>
        <select id="wm_sizeSelect" class="w-full p-2 border border-emerald-200 rounded-lg text-xs font-semibold bg-slate-50 focus:ring-2 focus:ring-emerald-500 focus:outline-none">
          <option value="0.08">Extra Small (8%)</option>
          <option value="0.10">Small (10%)</option>
          <option value="0.13" selected>Default (13%)</option>
          <option value="0.16">Large (16%)</option>
        </select>
      </div>

      <!-- 2. Dropzone -->
      <div>
        <label class="block text-[11px] font-bold text-emerald-800 uppercase mb-1">2. Select Images or Folder</label>
        <div id="wm_dropzone" onclick="document.getElementById('wm_imageInput').click()" class="border-2 border-dashed border-emerald-300 rounded-lg p-5 text-center bg-emerald-50/30 hover:bg-emerald-50 transition cursor-pointer relative">
          <input type="file" id="wm_imageInput" accept="image/png, image/jpeg, image/webp" multiple onchange="updateWmFileName(this)" class="hidden">
          <span class="text-3xl mb-1 block">📄</span>
          <span class="text-xs font-bold text-emerald-900 block" id="wm_dropzone_label">Click or Drag & Drop Images / Folder...</span>
          <p class="text-[10px] text-gray-400 mt-0.5">Supports PNG, JPG, and WEBP batch files</p>
        </div>
      </div>

      <!-- Real-Time Progress & Feedback Block -->
      <div id="wm_progress_block" class="space-y-2 hidden">
        <div class="flex justify-between items-center text-xs font-semibold text-gray-600">
          <span id="wm_status_text" class="truncate pr-2 font-medium text-slate-700">Ready</span>
          <span id="wm_status_pct" class="font-mono text-emerald-700 font-bold">0%</span>
        </div>
        
        <div class="w-full bg-gray-200 h-2.5 rounded-full overflow-hidden">
          <div id="wm_progress_bar" class="bg-emerald-600 h-full w-0 transition-all duration-150"></div>
        </div>
      </div>

      <!-- Activity Log Box -->
      <div id="wm_logBox" class="max-h-28 overflow-y-auto bg-slate-50 border border-slate-200 rounded-lg p-2.5 text-[11px] font-mono text-slate-600 space-y-1 hidden"></div>

      <!-- Action Button -->
      <button id="wm_submitBtn" onclick="processWatermarkImages()" class="w-full py-3 bg-emerald-600 hover:bg-emerald-700 text-white rounded-xl font-bold text-xs shadow-md transition-all active:scale-95 flex items-center justify-center gap-2">
        <span>🚀 STAMP & EXPORT SINGLE ZIP</span>
      </button>

      <!-- Results Download Container -->
      <div id="wm_download_container"></div>
    </div>

    <!-- Modal Footer -->
    <div class="p-3 border-t border-gray-100 bg-gray-50 flex justify-end">
      <button onclick="closeWatermarkStudioModal()" class="px-4 py-1.5 text-xs text-gray-600 font-semibold hover:bg-gray-200 rounded-lg">Close</button>
    </div>

  </div>
</div>

<!-- 🎨 WATERMARK STUDIO ISOLATED SCRIPT ENGINE -->
<script>
  const DEFAULT_LOGO_BASE64 = "data:image/png;base64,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ArHWF677M373C4B//OMfY/Fv/4n8u9cDAQIECIwlkPFKX375pS/aGZuW2dx7773XyELY+++/v1Omu76zFTANOFtPrREgQIAAAQKNF4i1vljzO7NfAGw8R4UAhEqAAIEsBLa3t1t37979URZtaaN8gZdeeqn/F3/xF40shL3xxhvdmH/5oyCCLATiNODPP//cHyeywNQGAQIECFReQAIEshTYLwDOh39ZNqotAgQIEEhbYHl5eTZ+0U47StENK3D16tXuhQsXesMuX6flzp8/3w/5d+qUU9Nz+frrr52cqOlvAvkfFnCfAAECBAhMJNBut3/YAzA8uDxRa1YmQIAAgUoJOM5WpYbr1GDfb/g02Prnf+pboFYLbG5uzqytrc3UKinJECBAgAABAgRKEpienr4Uu97fAzDecSVAgACBhAUyDC1O/11dXZ3LsElNlSgQp7++/vrr3RJDKL1r04BLH4LMA1hcXPQZlbmqBgkQIECAAIEmCygAVmj0hUqAAIEsBD777LNzpv9mIZlGG1cbPP13MAKmAQ8k6nN7//5904DrM5wyIUCAAIExBKxCIGuBQQHw1awb1h4BAgQIpClw9+5dX6zTHJqxojL99Xu227dvP/7+nv/rIGAacB1GUQ4ZCGiCAAECBAhkIfDnsZFBATDedyVAgACBmgusr69Pb2xszNY8zcakZ/rvD0P92muv7b7yyis1nAr9Q45Nu/e73/1uvmk5y5cAAQIECBAgkJeAAmBestolQIBAVgIZtrOwsGDvvww9y27K9N9nR+Ctt97qPPuMR1UWWF1dnd3a2rKtWuVBFDsBAgQIECCQjICNqmSG4uRAvEqAAIEsBJaWlhxYPwvIRNow/ffZgbh27ZoC4LMklX4Uj1W6srJij+VKj6LgCRAgQGAcAesQyENgUAC8lEfj2iRAgACBdARM/01nLLKIxPTfFxVNA37RpOrP3Llz51zVcxA/gTEFrEaAAAECBDIR2Nvbuxwb2i8ATk1NOcZK1HAlQIBAjQU+/PBDn/U1Gt93331358KFC70apZRJKvWaBpwJSaUbMQ240sMneAIECBAgQCABgUHNb78AmEA8QiBAgACBowQyem57e7sVvkib/puRZwrNfPDBBzspxJFaDKYBpzYik8UTpwF//vnn9gKcjNHaBAgQIECAAIEzCoAVeBMIkQABApMKLC8vz8Yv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";


  let wmCurrentDownloadUrl = null;

  function openWatermarkStudioModal() {
    document.getElementById('watermark-studio-modal').classList.remove('hidden');
  }

  function closeWatermarkStudioModal() {
    document.getElementById('watermark-studio-modal').classList.add('hidden');
  }

  function updateWmFileName(input) {
    const label = document.getElementById('wm_dropzone_label');
    if (input.files.length === 1) {
      label.innerText = "Selected: " + input.files[0].name;
    } else if (input.files.length > 1) {
      label.innerText = `Selected: ${input.files.length} images`;
    } else {
      label.innerText = "Click or Drag & Drop Images / Folder...";
    }
  }

  function addWmLog(message, isWarning = false) {
    const logBox = document.getElementById('wm_logBox');
    logBox.classList.remove('hidden');
    const entry = document.createElement('div');
    if (isWarning) entry.className = 'text-amber-600 font-bold';
    entry.innerText = message;
    logBox.appendChild(entry);
    logBox.scrollTop = logBox.scrollHeight;
  }

  function loadWmImage(src) {
    return new Promise((resolve, reject) => {
      const img = new Image();
      img.onload = () => resolve(img);
      img.onerror = reject;
      img.src = src;
    });
  }

  async function validateWmMagicBytes(file) {
    const slice = file.slice(0, 4);
    const buffer = await slice.arrayBuffer();
    const v = new Uint8Array(buffer);
    const isPng = v[0] === 0x89 && v[1] === 0x50 && v[2] === 0x4E && v[3] === 0x47;
    const isJpg = v[0] === 0xFF && v[1] === 0xD8 && v[2] === 0xFF;
    const isWebp = v[0] === 0x52 && v[1] === 0x49 && v[2] === 0x46 && v[3] === 0x46;
    return isPng || isJpg || isWebp;
  }

  class WmNativeZip {
    constructor() {
      this.files = [];
    }

    folder(name) {
      const self = this;
      return {
        file: (filename, blob) => {
          self.files.push({ name: `${name}/${filename}`, blob });
        }
      };
    }

    async generateAsync(options, onProgress) {
      const encoder = new TextEncoder();
      const parts = [];
      const cdEntries = [];
      let offset = 0;

      const crc32Table = new Uint32Array(256);
      for (let i = 0; i < 256; i++) {
        let c = i;
        for (let j = 0; j < 8; j++) c = (c & 1) ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
        crc32Table[i] = c;
      }
      
      function calcCRC32(uint8) {
        let crc = 0xFFFFFFFF;
        for (let i = 0; i < uint8.length; i++) {
          crc = (crc >>> 8) ^ crc32Table[(crc ^ uint8[i]) & 0xFF];
        }
        return (crc ^ 0xFFFFFFFF) >>> 0;
      }

      for (let i = 0; i < this.files.length; i++) {
        const item = this.files[i];
        const nameBytes = encoder.encode(item.name);
        const buffer = new Uint8Array(await item.blob.arrayBuffer());
        item.blob = null;
        const size = buffer.length;
        const crc = calcCRC32(buffer);

        const localHeader = new Uint8Array(30 + nameBytes.length);
        const v = new DataView(localHeader.buffer);
        v.setUint32(0, 0x04034b50, true);
        v.setUint16(4, 20, true);
        v.setUint16(6, 0, true);
        v.setUint16(8, 0, true);
        v.setUint16(10, 0, true);
        v.setUint16(12, 0, true);
        v.setUint32(14, crc, true);
        v.setUint32(18, size, true);
        v.setUint32(22, size, true);
        v.setUint16(26, nameBytes.length, true);
        v.setUint16(28, 0, true);
        localHeader.set(nameBytes, 30);

        cdEntries.push({ nameBytes, size, crc, offset });
        parts.push(localHeader);
        parts.push(buffer);
        offset += localHeader.length + size;

        if (onProgress) {
          onProgress({ percent: ((i + 1) / this.files.length) * 100 });
        }
      }

      let cdOffset = offset;
      let cdSize = 0;

      for (const cd of cdEntries) {
        const cdHeader = new Uint8Array(46 + cd.nameBytes.length);
        const v = new DataView(cdHeader.buffer);
        v.setUint32(0, 0x02014b50, true);
        v.setUint16(4, 20, true);
        v.setUint16(6, 20, true);
        v.setUint16(8, 0, true);
        v.setUint16(10, 0, true);
        v.setUint16(12, 0, true);
        v.setUint16(14, 0, true);
        v.setUint32(16, cd.crc, true);
        v.setUint32(20, cd.size, true);
        v.setUint32(24, cd.size, true);
        v.setUint16(28, cd.nameBytes.length, true);
        v.setUint16(30, 0, true);
        v.setUint16(32, 0, true);
        v.setUint16(34, 0, true);
        v.setUint16(36, 0, true);
        v.setUint32(38, 0, true);
        v.setUint32(42, cd.offset, true);
        cdHeader.set(cd.nameBytes, 46);

        parts.push(cdHeader);
        cdSize += cdHeader.length;
      }

      const eocd = new Uint8Array(22);
      const vEocd = new DataView(eocd.buffer);
      vEocd.setUint32(0, 0x06054b50, true);
      vEocd.setUint16(4, 0, true);
      vEocd.setUint16(6, 0, true);
      vEocd.setUint16(8, cdEntries.length, true);
      vEocd.setUint16(10, cdEntries.length, true);
      vEocd.setUint32(12, cdSize, true);
      vEocd.setUint32(16, cdOffset, true);
      vEocd.setUint16(20, 0, true);

      parts.push(eocd);

      return new Blob(parts, { type: "application/zip" });
    }
  }

  async function processWatermarkImages() {
    const imageFiles = document.getElementById('wm_imageInput').files;
    const scaleRatio = parseFloat(document.getElementById('wm_sizeSelect').value);
    const statusText = document.getElementById('wm_status_text');
    const statusPct = document.getElementById('wm_status_pct');
    const progressBar = document.getElementById('wm_progress_bar');
    const progressBlock = document.getElementById('wm_progress_block');
    const btn = document.getElementById('wm_submitBtn');
    const logBox = document.getElementById('wm_logBox');
    const downloadContainer = document.getElementById('wm_download_container');

    logBox.innerHTML = '';
    logBox.classList.add('hidden');
    downloadContainer.innerHTML = '';

    if (!imageFiles || imageFiles.length === 0) {
      alert("⚠️ Please select at least one image file to watermark.");
      return;
    }

    btn.disabled = true;
    btn.style.opacity = '0.6';
    progressBlock.classList.remove('hidden');
    statusText.innerText = "Loading watermark logo...";
    statusPct.innerText = "0%";
    progressBar.style.width = "0%";

    let logoImg;
    try {
      logoImg = await loadWmImage(DEFAULT_LOGO_BASE64);
    } catch (err) {
      statusText.innerText = "❌ Failed to load logo.";
      btn.disabled = false;
      btn.style.opacity = '1';
      return;
    }

    const canvas = document.createElement('canvas');
    const ctx = canvas.getContext('2d');
    const zip = new WmNativeZip();

    const IMAGES_PER_SUBFOLDER = 1000;
    let currentFolderIndex = 1;
    let currentSubFolder = zip.folder(`batch_${String(currentFolderIndex).padStart(2, '0')}`);

    let processedCount = 0;
    let skippedCount = 0;
    const MAX_SIZE = 50 * 1024 * 1024;

    for (let i = 0; i < imageFiles.length; i++) {
      const file = imageFiles[i];
      const pct = Math.round(((i + 1) / imageFiles.length) * 100);

      statusText.innerText = `Watermarking [${i + 1}/${imageFiles.length}] ${file.name}`;
      statusPct.innerText = `${pct}%`;
      progressBar.style.width = `${pct}%`;

      if (processedCount > 0 && processedCount % IMAGES_PER_SUBFOLDER === 0) {
        currentFolderIndex++;
        currentSubFolder = zip.folder(`batch_${String(currentFolderIndex).padStart(2, '0')}`);
      }

      if (file.size > MAX_SIZE) {
        addWmLog(`⚠️ Skipped ${file.name}: File exceeds 50MB limit.`, true);
        skippedCount++;
        continue;
      }

      if (!(await validateWmMagicBytes(file))) {
        addWmLog(`⚠️ Skipped ${file.name}: Invalid binary image header.`, true);
        skippedCount++;
        continue;
      }

      const fileUrl = URL.createObjectURL(file);
      try {
        const baseImg = await loadWmImage(fileUrl);
        
        if (baseImg.width * baseImg.height > 50000000) {
          addWmLog(`⚠️ Skipped ${file.name}: Resolution exceeds 50 Megapixels.`, true);
          skippedCount++;
          continue;
        }

        canvas.width = baseImg.width;
        canvas.height = baseImg.height;
        ctx.drawImage(baseImg, 0, 0);

        const logoWidth = Math.floor(baseImg.width * scaleRatio);
        const logoHeight = Math.floor(logoWidth * (logoImg.height / logoImg.width));

        const margin = 25;
        const x = margin;
        const y = baseImg.height - logoHeight - margin;

        ctx.imageSmoothingEnabled = true;
        ctx.imageSmoothingQuality = "high";
        ctx.drawImage(logoImg, x, y, logoWidth, logoHeight);

        const blob = await new Promise(resolve => canvas.toBlob(resolve, file.type || 'image/png', 0.95));
        currentSubFolder.file(file.name, blob);
        processedCount++;

      } catch (e) {
        addWmLog(`⚠️ Error processing ${file.name}: ${e.message}`, true);
        skippedCount++;
      } finally {
        URL.revokeObjectURL(fileUrl);
        canvas.width = 0; 
        canvas.height = 0;
      }

      if (i % 5 === 0) {
        await new Promise(resolve => setTimeout(resolve, 0));
      }
    }

    if (processedCount > 0) {
      statusText.innerText = "Building ZIP archive package...";
      
      const zipContent = await zip.generateAsync({}, function updateCallback(meta) {
        statusText.innerText = `Compressing ZIP: ${meta.percent.toFixed(0)}%`;
        statusPct.innerText = `${meta.percent.toFixed(0)}%`;
        progressBar.style.width = `${meta.percent}%`;
      });

      if (wmCurrentDownloadUrl) {
        URL.revokeObjectURL(wmCurrentDownloadUrl);
      }
      wmCurrentDownloadUrl = URL.createObjectURL(zipContent);

      const a = document.createElement('a');
      a.href = wmCurrentDownloadUrl;
      a.download = "stamped_catalog.zip";
      document.body.appendChild(a);
      a.click();
      document.body.removeChild(a);

      downloadContainer.innerHTML = `
        <div class="p-3 bg-emerald-50 border border-emerald-200 rounded-xl space-y-2 mt-2">
          <div class="text-xs font-bold text-emerald-900 flex items-center gap-1.5">
            <span>✅</span>
            <span>${processedCount} image(s) processed and exported! ${skippedCount > 0 ? `(${skippedCount} skipped)` : ''}</span>
          </div>
          <p class="text-[11px] text-emerald-700">File <b>stamped_catalog.zip</b> downloaded to your device.</p>
          <a href="${wmCurrentDownloadUrl}" download="stamped_catalog.zip" class="inline-flex items-center gap-1 px-3 py-1.5 bg-emerald-600 hover:bg-emerald-700 text-white rounded-lg text-xs font-bold shadow transition-all">
            <span>⬇</span> Click here if download did not start
          </a>
        </div>
      `;

      statusText.innerText = "Complete!";
    } else {
      statusText.innerText = "❌ No valid images processed.";
    }
    
    btn.disabled = false;
    btn.style.opacity = '1';
  }
</script>

</body>
</html>

<?!= includePimStoresHtml(); ?>
