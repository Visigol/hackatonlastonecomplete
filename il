<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>IRIS Workspace · Local Gemma 4 Host</title>
  <style>
    * { box-sizing: border-box; }
    html, body {
      margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden;
      background: #f8fafc; color: #0f172a;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Inter, sans-serif;
    }
    #iris-frame {
      position: fixed; inset: 0; width: 100vw; height: 100vh; border: 0; background: #fff;
      display: none;
    }
    #setup-screen {
      position: fixed; inset: 0; display: flex; align-items: center; justify-content: center;
      padding: 24px; background: linear-gradient(135deg, #f8fafc 0%, #ecfdf5 100%);
    }
    .setup-card {
      width: 100%; max-width: 540px; background: #fff; border: 1px solid #e2e8f0;
      border-radius: 16px; padding: 28px; box-shadow: 0 20px 50px rgba(15, 23, 42, 0.08);
    }
    .setup-card h1 { margin: 0 0 6px; font-size: 20px; display: flex; align-items: center; gap: 8px; }
    .setup-card p { margin: 0 0 18px; font-size: 13px; color: #475569; line-height: 1.5; }
    .setup-card label { display: block; font-size: 11px; font-weight: 700; text-transform: uppercase; letter-spacing: 0.04em; color: #334155; margin-bottom: 6px; }
    .setup-card input {
      width: 100%; padding: 10px 12px; border: 1px solid #cbd5e1; border-radius: 8px;
      font-size: 13px; font-family: ui-monospace, Menlo, monospace; margin-bottom: 14px;
    }
    .setup-card button {
      width: 100%; padding: 11px 16px; border: none; border-radius: 8px;
      background: #009443; color: #fff; font-size: 13.5px; font-weight: 700; cursor: pointer;
    }
    .setup-card button:hover { background: #007a37; }
    .setup-meta {
      margin-top: 14px; padding: 10px 12px; border-radius: 8px; background: #f8fafc;
      border: 1px solid #e2e8f0; font-size: 12px; color: #334155; font-family: ui-monospace, Menlo, monospace;
    }
    #host-pill {
      position: fixed; bottom: 10px; left: 10px; z-index: 999999;
      display: flex; align-items: center; gap: 6px;
      background: rgba(15, 23, 42, 0.88); color: #f8fafc; backdrop-filter: blur(6px);
      border: 1px solid rgba(255, 255, 255, 0.14); border-radius: 999px;
      padding: 4px 10px; font-size: 11px; font-weight: 600; cursor: pointer;
      box-shadow: 0 4px 14px rgba(15, 23, 42, 0.25); user-select: none;
      opacity: 0.78; transition: opacity 0.2s;
    }
    #host-pill:hover { opacity: 1; }
    #host-dot { width: 8px; height: 8px; border-radius: 50%; background: #f59e0b; flex: none; }
    #host-pill.is-ready #host-dot { background: #22c55e; }
    #host-pill.is-off #host-dot { background: #ef4444; }
  </style>
</head>
<body>
  <div id="setup-screen">
    <div class="setup-card">
      <h1><span>✨</span> IRIS Local AI Host</h1>
      <p>
        This local wrapper runs Chrome Built-in AI (<strong>Gemma 4 / Gemini Nano</strong>) natively
        with <strong>zero Chrome extension</strong> and loads your live IRIS Google Apps Script workspace.
        Whenever IRIS is updated in Apps Script, reloading this tab loads the latest UI automatically.
      </p>
      <label for="gas-url-input">IRIS Google Apps Script Web App URL (/exec)</label>
      <input id="gas-url-input" type="url" placeholder="https://script.google.com/macros/s/.../exec" />
      <button id="btn-launch">Launch IRIS Workspace</button>
      <div class="setup-meta" id="setup-ai-status">Probing Chrome Built-in AI...</div>
    </div>
  </div>

  <iframe id="iris-frame" allow="clipboard-read; clipboard-write"></iframe>

  <div id="host-pill" title="Click to change IRIS URL or view local AI status">
    <span id="host-dot"></span>
    <span id="host-pill-text">Probing Local AI...</span>
  </div>

  <script>
    // =========================================================================
    // OPTIONAL: Paste your team's permanent IRIS Apps Script /exec URL below
    // so users never even see the first-time URL setup screen.
    // =========================================================================
    const DEFAULT_IRIS_URL = '';
    const STORAGE_URL_KEY = 'iris_local_gas_url_v1';

    // =========================================================================
    // IRIS LOCAL HOST AI ENGINE (Text-only, Crash-Safe, Warm Session Cloning)
    // =========================================================================
    const HostAI = {
      ready: false,
      probed: false,
      channel: 'LOCAL_HOST',
      modelName: 'Offline',
      tier: 'off',              // 'gemma4' | 'nano' | 'off'
      availability: 'unavailable',
      contextWindow: 0,
      hasClone: false,
      hasMeasureContextUsage: false,
      hasSchema: false,
      warmMs: 0,
      calls: 0,
      baseSession: null,
      systemPrompt: 'You are an expert food-delivery and retail catalog QA auditor and data analyst. Follow instructions strictly, never invent facts, and return clean JSON when requested.',
      queue: Promise.resolve(),
      probePromise: null,
      activeControllers: new Map(),

      abortTask: function (token) {
        if (!token) return;
        const entry = this.activeControllers.get(token);
        if (entry) {
          entry.aborted = true;
          try { entry.controller.abort(); } catch (e) {}
          this.log('warn', `[${this.modelName} · ABORT] Cancelled timed-out task token=${token}`);
        }
      },

      log: function (kind, msg, extra) {
        const styles = {
          ok: 'color:#10b981;font-weight:bold;',
          ai: 'color:#7c3aed;font-weight:bold;',
          info: 'color:#2563eb;font-weight:bold;',
          warn: 'color:#d97706;font-weight:bold;',
          err: 'color:#dc2626;font-weight:bold;'
        };
        const fn = kind === 'err' ? console.error : (kind === 'warn' ? console.warn : console.log);
        if (extra !== undefined) fn.call(console, `%c[IRIS LOCAL HOST] ${msg}`, styles[kind] || styles.info, extra);
        else fn.call(console, `%c[IRIS LOCAL HOST] ${msg}`, styles[kind] || styles.info);
      },

      getLM: function () {
        if (typeof LanguageModel !== 'undefined') return { lm: LanguageModel, apiStyle: 'modern' };
        if (window.LanguageModel) return { lm: window.LanguageModel, apiStyle: 'modern' };
        if (window.ai && window.ai.languageModel) return { lm: window.ai.languageModel, apiStyle: 'legacy' };
        return { lm: null, apiStyle: 'none' };
      },

      updatePill: function (customText) {
        const pill = document.getElementById('host-pill');
        const txt = document.getElementById('host-pill-text');
        const setupStatus = document.getElementById('setup-ai-status');
        if (!pill || !txt) return;

        pill.classList.remove('is-ready', 'is-off');
        let label = customText;
        if (!label) {
          if (this.ready) {
            pill.classList.add('is-ready');
            label = `${this.modelName} Active · ${this.contextWindow} ctx · ${this.calls} call${this.calls === 1 ? '' : 's'}`;
          } else {
            pill.classList.add('is-off');
            label = `Local AI Offline (${this.availability})`;
          }
        } else if (this.ready) {
          pill.classList.add('is-ready');
        }
        txt.textContent = label;
        if (setupStatus) {
          setupStatus.textContent = this.ready
            ? `Active Engine: ${this.modelName} (${this.tier}) | Context: ${this.contextWindow} tokens | Schema: ${this.hasSchema ? 'YES' : 'NO'} | Warmup: ${this.warmMs}ms`
            : `Local AI Status: ${this.availability} (IRIS still works normally in deterministic mode)`;
        }
      },

      checkAvailability: async function () {
        const { lm, apiStyle } = this.getLM();
        if (!lm || typeof lm.create !== 'function') {
          this.probed = true;
          this.ready = false;
          this.availability = 'no-api';
          this.modelName = 'Offline';
          this.tier = 'off';
          this.log('warn', 'Chrome LanguageModel API not found on this browser. IRIS will run in deterministic fallback mode.');
          this.updatePill();
          return this.snapshot();
        }

        try {
          const textOut = [{ type: 'text', languages: ['en'] }];
          let avail = 'unavailable';
          if (typeof lm.availability === 'function') {
            try { avail = await lm.availability({ expectedOutputs: textOut }); }
            catch (e1) { avail = await lm.availability(); }
          } else if (typeof lm.capabilities === 'function') {
            avail = (await lm.capabilities()).available;
          }
          this.availability = String(avail || 'unavailable');

          if (!avail || avail === 'no' || avail === 'unavailable') {
            this.probed = true;
            this.ready = false;
            this.modelName = 'Offline';
            this.tier = 'off';
            this.log('warn', `LanguageModel availability="${this.availability}". Running without local AI.`);
            this.updatePill();
            return this.snapshot();
          }

          // Fast optimistic identification before cold GPU load finishes (exact contextWindow filled once warmed)
          if (!this.ready) {
            this.hasSchema = (apiStyle === 'modern');
            this.tier = (apiStyle === 'modern') ? 'gemma4' : 'nano';
            this.modelName = (apiStyle === 'modern') ? 'Gemma 4' : 'Gemini Nano';
            this.ready = true;
            this.probed = true;
            this.log('info', `${this.modelName} detected (availability="${this.availability}", ${apiStyle} API). Warming text-only session in background...`);
            this.updatePill(`${this.modelName} Detected · Warming...`);
          }
          // Kick off background warmup without blocking PING replies
          this.ensureWarmSession().catch(() => {});
          return this.snapshot();
        } catch (err) {
          this.probed = true;
          this.ready = false;
          this.availability = `error:${err.name || 'Error'}`;
          this.modelName = 'Offline';
          this.tier = 'off';
          this.log('err', `Availability check failed (${err.name}: ${err.message}).`);
          this.updatePill();
          return this.snapshot();
        }
      },

      ensureWarmSession: async function () {
        if (this.baseSession) return this.baseSession;
        if (this.probePromise) return this.probePromise;
        this.probePromise = (async () => {
          const t0 = performance.now();
          const { lm, apiStyle } = this.getLM();
          if (!lm || typeof lm.create !== 'function') throw new Error('LanguageModel API unavailable');
          const textOut = [{ type: 'text', languages: ['en'] }];
          try {
            let sess = null;
            try {
              sess = await lm.create({
                initialPrompts: [{ role: 'system', content: this.systemPrompt }],
                expectedOutputs: textOut
              });
            } catch (e1) {
              try { sess = await lm.create({ expectedOutputs: textOut }); }
              catch (e2) { sess = await lm.create(); }
            }

            this.baseSession = sess;
            this.contextWindow = Number(sess.contextWindow || sess.inputQuota || sess.maxTokens || 0);
            this.hasClone = typeof sess.clone === 'function';
            this.hasMeasureContextUsage = typeof sess.measureContextUsage === 'function';
            this.hasSchema = apiStyle === 'modern';
            this.warmMs = Math.round(performance.now() - t0);

            const isGemma4 = apiStyle === 'modern' && (this.contextWindow >= 8192 || this.hasMeasureContextUsage);
            this.tier = isGemma4 ? 'gemma4' : 'nano';
            this.modelName = isGemma4 ? 'Gemma 4' : 'Gemini Nano';
            this.ready = true;
            this.probed = true;

            this.log(
              'ok',
              `${this.modelName} WARM & READY (Local Host, zero extension) | contextWindow=${this.contextWindow} | clone=${this.hasClone} | measureContextUsage=${this.hasMeasureContextUsage} | schema=${this.hasSchema} | warmup=${this.warmMs}ms`
            );
            this.updatePill();
            return sess;
          } catch (err) {
            this.probePromise = null;
            this.ready = false;
            this.availability = `error:${err.name || 'Error'}`;
            this.modelName = 'Offline';
            this.tier = 'off';
            this.log('err', `Session init failed (${err.name}: ${err.message}). Falling back to deterministic mode.`);
            this.updatePill();
            throw err;
          }
        })();
        return this.probePromise;
      },

      probe: async function () {
        return this.checkAvailability();
      },

      snapshot: function () {
        return {
          ok: this.ready,
          warmed: !!this.baseSession,
          channel: this.ready ? 'LOCAL_HOST' : 'OFFLINE',
          modelName: this.modelName,
          tier: this.tier,
          availability: this.availability,
          contextWindow: this.contextWindow || 9216,
          hasClone: this.hasClone || true,
          hasMeasureContextUsage: this.hasMeasureContextUsage,
          hasSchema: this.hasSchema,
          warmMs: this.warmMs,
          calls: this.calls
        };
      },

      measureTokens: async function (opts) {
        const promptText = String((opts && opts.prompt) || '');
        const schema = (opts && opts.responseConstraint) || null;
        const ctxWin = this.contextWindow || 9216;
        if (!this.baseSession || typeof this.baseSession.measureContextUsage !== 'function') {
          return { ok: false, tokens: null, contextWindow: ctxWin, reason: this.baseSession ? 'unsupported' : 'warming' };
        }
        try {
          let tokens = null;
          if (schema) {
            try { tokens = await this.baseSession.measureContextUsage(promptText, { responseConstraint: schema }); }
            catch (e1) { tokens = await this.baseSession.measureContextUsage(promptText); }
          } else {
            tokens = await this.baseSession.measureContextUsage(promptText);
          }
          return { ok: typeof tokens === 'number' && !isNaN(tokens), tokens: Number(tokens), contextWindow: ctxWin };
        } catch (err) {
          return { ok: false, tokens: null, contextWindow: ctxWin, reason: err.message || 'measure_error' };
        }
      },

      runPrompt: function (opts) {
        const token = opts.token || ('tok_' + Date.now() + '_' + Math.random());
        const timeoutMs = Number(opts.timeoutMs) || 75000;
        const controller = (typeof AbortController !== 'undefined') ? new AbortController() : null;
        const entry = { controller: controller, aborted: false };
        this.activeControllers.set(token, entry);

        const run = async () => {
          if (entry.aborted) {
            this.activeControllers.delete(token);
            throw new Error('Task aborted before execution');
          }
          if (!this.baseSession) {
            await this.ensureWarmSession();
          }
          if (!this.ready || !this.baseSession) {
            this.activeControllers.delete(token);
            throw new Error(`Local AI unavailable (${this.availability})`);
          }
          if (entry.aborted) {
            this.activeControllers.delete(token);
            throw new Error('Task aborted while warming');
          }

          const task = opts.task || 'PROMPT';
          const promptText = String(opts.prompt || '');
          const schema = opts.responseConstraint || null;
          const systemPrompt = opts.systemPrompt || null;
          const t0 = performance.now();
          let session = null;
          let shouldDestroy = false;
          let abortTimer = null;

          if (controller && timeoutMs > 0) {
            abortTimer = setTimeout(() => {
              entry.aborted = true;
              try { controller.abort(); } catch (e) {}
            }, timeoutMs);
          }

          try {
            // Prefer cloning the warm baseSession (~2s) unless a custom systemPrompt requires a fresh session
            if (systemPrompt && systemPrompt !== this.systemPrompt) {
              const { lm } = this.getLM();
              try {
                session = await lm.create({
                  initialPrompts: [{ role: 'system', content: systemPrompt }],
                  expectedOutputs: [{ type: 'text', languages: ['en'] }]
                });
                shouldDestroy = true;
              } catch (e) {
                session = this.hasClone ? await this.baseSession.clone() : this.baseSession;
                shouldDestroy = (session !== this.baseSession);
              }
            } else if (this.hasClone) {
              session = await this.baseSession.clone();
              shouldDestroy = true;
            } else {
              session = this.baseSession;
              shouldDestroy = false;
            }

            let estimatedTokens = null;
            if (!opts.skipMeasure && typeof session.measureContextUsage === 'function') {
              try {
                estimatedTokens = schema
                  ? await session.measureContextUsage(promptText, { responseConstraint: schema })
                  : await session.measureContextUsage(promptText);
              } catch (me) {
                try { estimatedTokens = await session.measureContextUsage(promptText); } catch (me2) {}
              }
            }

            this.calls++;
            this.updatePill(`Running ${this.modelName} (${task})...`);
            this.log(
              'ai',
              `[${this.modelName} · RUN] Task="${task}" | EstTokens=${estimatedTokens != null ? estimatedTokens : '?'}/${this.contextWindow} | Schema=${schema ? 'ON' : 'OFF'} | Call #${this.calls}`
            );

            let raw = null;
            let schemaUsed = false;
            const sigOpt = controller ? { signal: controller.signal } : {};
            if (schema) {
              try {
                raw = await session.prompt(promptText, Object.assign({ responseConstraint: schema }, sigOpt));
                schemaUsed = true;
              } catch (scErr) {
                if (entry.aborted || (scErr && scErr.name === 'AbortError')) throw scErr;
                this.log('warn', `[${this.modelName}] responseConstraint fallback on "${task}" (${scErr.message}) — retrying unconstrained.`);
                raw = await session.prompt(promptText, sigOpt);
              }
            } else {
              raw = await session.prompt(promptText, sigOpt);
            }

            const ms = Math.round(performance.now() - t0);
            const finalUsage = Number(session.contextUsage || session.inputUsage || estimatedTokens || 0);
            this.log(
              'ok',
              `[${this.modelName} · DONE] Task="${task}" | ${ms}ms | Tokens=${finalUsage || '?'}/${this.contextWindow} | Schema=${schemaUsed ? 'ENFORCED' : 'TEXT'}`
            );
            this.updatePill();

            return {
              ok: true,
              value: raw,
              channel: 'LOCAL_HOST',
              modelName: this.modelName,
              tier: this.tier,
              contextWindow: this.contextWindow,
              contextUsage: finalUsage,
              schemaUsed: schemaUsed,
              ms: ms
            };
          } finally {
            if (abortTimer) clearTimeout(abortTimer);
            this.activeControllers.delete(token);
            if (shouldDestroy && session && typeof session.destroy === 'function') {
              try { session.destroy(); } catch (e) {}
            }
          }
        };

        const p = this.queue.then(run, run);
        this.queue = p.then(() => {}, () => {});
        return p;
      }
    };

    // =========================================================================
    // POSTMESSAGE BRIDGE FOR EMBEDDED IRIS APPS SCRIPT IFRAME
    // =========================================================================
    window.addEventListener('message', async (event) => {
      const data = event.data;
      if (!data || typeof data !== 'object' || !event.source) return;

      // 1. Rich Gemma 4 / Local Host Protocol: PING
      if (data.type === 'IRIS_LOCAL_AI_PING') {
        const snap = await HostAI.probe();
        try {
          event.source.postMessage(Object.assign({ type: 'IRIS_LOCAL_AI_PONG', token: data.token }, snap), '*');
        } catch (e) {}
        return;
      }

      // 1b. Rich Gemma 4 / Local Host Protocol: MEASURE TOKENS (for dynamic context-safe batching)
      if (data.type === 'IRIS_LOCAL_AI_MEASURE') {
        const res = await HostAI.measureTokens({
          prompt: data.prompt,
          responseConstraint: data.responseConstraint || null
        });
        try {
          event.source.postMessage(Object.assign({ type: 'IRIS_LOCAL_AI_MEASURE_RESULT', token: data.token }, res), '*');
        } catch (e) {}
        return;
      }

      // 2. Rich Gemma 4 / Local Host Protocol: PROMPT (with responseConstraint + abort + telemetry)
      if (data.type === 'IRIS_LOCAL_AI_ABORT') {
        HostAI.abortTask(data.token);
        return;
      }

      if (data.type === 'IRIS_LOCAL_AI_PROMPT') {
        try {
          const res = await HostAI.runPrompt({
            token: data.token,
            task: data.task || 'IRIS_TASK',
            prompt: data.prompt,
            systemPrompt: data.systemPrompt || null,
            responseConstraint: data.responseConstraint || null,
            timeoutMs: data.timeoutMs || 75000,
            skipMeasure: !!data.skipMeasure
          });
          event.source.postMessage(Object.assign({ type: 'IRIS_LOCAL_AI_RESULT', token: data.token }, res), '*');
        } catch (err) {
          HostAI.log('err', `[${HostAI.modelName} · FAIL] Task="${data.task || 'IRIS_TASK'}" -> ${err.message}`);
          HostAI.updatePill();
          event.source.postMessage({
            type: 'IRIS_LOCAL_AI_RESULT',
            token: data.token,
            ok: false,
            error: err.message || String(err),
            channel: 'LOCAL_HOST',
            modelName: HostAI.modelName,
            tier: HostAI.tier
          }, '*');
        }
        return;
      }

      // 3. Backward-Compatible Extension Contract (allows legacy callers to work extension-free too)
      if (data.type === 'IRIS_TRIGGER_EXTENSION_HEAL') {
        if (data.field === 'IRIS_DIAGNOSTIC_PING' || data.html === 'DIAGNOSTIC_PING') {
          const snap = await HostAI.probe();
          event.source.postMessage({
            type: 'IRIS_EXTENSION_HEAL_RESPONSE',
            token: data.token,
            value: snap.ok ? 'ACTIVE' : 'INACTIVE',
            modelName: snap.modelName,
            tier: snap.tier,
            channel: snap.channel,
            contextWindow: snap.contextWindow
          }, '*');
          return;
        }
        try {
          const res = await HostAI.runPrompt({
            task: data.field || 'LEGACY_HEAL',
            prompt: data.html || ''
          });
          event.source.postMessage({
            type: 'IRIS_EXTENSION_HEAL_RESPONSE',
            token: data.token,
            value: res.value,
            modelName: res.modelName,
            tier: res.tier,
            channel: res.channel,
            contextWindow: res.contextWindow
          }, '*');
        } catch (err) {
          event.source.postMessage({
            type: 'IRIS_EXTENSION_HEAL_RESPONSE',
            token: data.token,
            value: 'ERROR: ' + (err.message || String(err))
          }, '*');
        }
      }
    });

    // =========================================================================
    // LAUNCHER & URL PERSISTENCE
    // =========================================================================
    function getSavedUrl() {
      try {
        const saved = localStorage.getItem(STORAGE_URL_KEY);
        if (saved && saved.trim()) return saved.trim();
      } catch (e) {}
      return DEFAULT_IRIS_URL.trim();
    }

    function launchIris(url) {
      const clean = String(url || '').trim();
      if (!/^https:\/\/script\.google\.com\//i.test(clean)) {
        alert('Please paste a valid Google Apps Script Web App URL starting with https://script.google.com/');
        return;
      }
      try { localStorage.setItem(STORAGE_URL_KEY, clean); } catch (e) {}
      const setup = document.getElementById('setup-screen');
      const frame = document.getElementById('iris-frame');
      setup.style.display = 'none';
      frame.style.display = 'block';
      frame.src = clean;
      HostAI.log('info', 'Loading IRIS Apps Script workspace inside Local AI Host:', clean);
      HostAI.probe();
    }

    document.getElementById('btn-launch').addEventListener('click', () => {
      launchIris(document.getElementById('gas-url-input').value);
    });

    document.getElementById('host-pill').addEventListener('click', () => {
      const current = getSavedUrl();
      const info = `${HostAI.modelName} (${HostAI.tier})\nChannel: ${HostAI.channel}\nContext Window: ${HostAI.contextWindow} tokens\nCalls this session: ${HostAI.calls}\n\nEnter a new IRIS Apps Script /exec URL to switch, or click Cancel to stay:`;
      const next = prompt(info, current);
      if (next && next.trim() && next.trim() !== current) {
        launchIris(next.trim());
      }
    });

    // Auto-launch if URL is configured, otherwise show setup card and probe AI
    (function boot() {
      const saved = getSavedUrl();
      if (saved) {
        document.getElementById('gas-url-input').value = saved;
        launchIris(saved);
      } else {
        HostAI.probe();
      }
    })();

    window.addEventListener('beforeunload', () => {
      if (HostAI.baseSession && typeof HostAI.baseSession.destroy === 'function') {
        try { HostAI.baseSession.destroy(); } catch (e) {}
      }
    });
  </script>
</body>
</html>
