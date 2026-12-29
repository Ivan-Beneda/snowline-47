'use strict';
(() => {
  const page = document.body,
    byId = (id) => document.getElementById(id);
  const surface = byId('canvas'),
    frame = byId('app'),
    curtain = byId('cover');
  const status = byId('status'),
    meter = byId('meter'),
    retry = byId('retry');
  const requested = new URLSearchParams(location.search).get('lang');
  const en = requested === 'en';
  document.documentElement.lang = en ? 'en' : 'sk';
  window.snowLanguage = requested === 'sk' || en ? requested : '';
  window.snowStill = matchMedia('(prefers-reduced-motion: reduce)').matches;
  // Keep the same three tickets in web storage until the asynchronous
  // user filesystem has caught up. Test launches use separate filenames.
  const ticket = /^user:\/\/snowline47(?:-verify)?(?:-valley|-switch)?\.json$/;
  window.snowReadTicket = (name) => {
    if (!ticket.test(name)) return '';
    try {
      const row = localStorage.getItem(name);
      return row && row.length < 8192 ? row : '';
    } catch {
      return '';
    }
  };
  window.snowWriteTicket = (name, value) => {
    if (!ticket.test(name) || typeof value !== 'string' || value.length >= 8192) return false;
    try {
      localStorage.setItem(name, value);
      return localStorage.getItem(name) === value;
    } catch {
      // Storage restrictions and quota must leave ordinary IDBFS saves usable.
      return false;
    }
  };
  const label = (sk, english) => (en ? english : sk);
  if (en) {
    document.title = 'Snowline 47';
    document.querySelector('meta[name="description"]').content =
      'Drive to the observatory, light the valley at dawn, then take the freight wagon to four mountain sidings.';
    byId('gameName').firstChild.textContent = 'Snowline ';
    byId('subtitle').textContent = 'Last tram to the observatory';
    byId('fare').textContent = 'Travel ticket';
    byId('stopCount').textContent = '5 stops';
    status.textContent = 'Preparing the line…';
    retry.textContent = 'Try again';
  }
  surface.setAttribute(
    'aria-label',
    label('Linka 47. Enter spustí hru, P ju pozastaví.', 'Snowline 47. Enter to play, P to pause.')
  );
  const embedded = window.parent !== window;
  // Godot polls even in an unfocused frame. Keep connected slots visible to
  // this player, but send neutral samples until the canvas owns input and
  // any button or stick held on the other page has been released.
  function guardPads(target) {
    if (typeof navigator.getGamepads !== 'function') return;
    const read = navigator.getGamepads.bind(navigator);
    const armed = new Set();
    const reset = () => armed.clear();
    const idle = { value: 0, pressed: false, touched: false };
    function sample() {
      const owned = document.hasFocus() && !document.hidden && document.activeElement === target;
      if (!owned) reset();
      return Array.from(read(), (pad, slot) => {
        if (!pad) {
          armed.delete(slot);
          return null;
        }
        if (armed.has(slot)) return pad;
        if (owned && !pad.buttons.some((b) => b.pressed || b.value > 0.1) &&
            !pad.axes.some((axis) => Math.abs(axis) > 0.18)) armed.add(slot);
        const { id, index, mapping, connected } = pad;
        return { id, index, mapping, connected,
          buttons: pad.buttons.map(() => idle), axes: pad.axes.map(() => 0) };
      });
    }
    try {
      Object.defineProperty(navigator, 'getGamepads', { configurable: true, value: sample });
    } catch { return; } // A locked-down browser must still accept keyboard and touch.
    target.addEventListener('blur', reset);
    addEventListener('blur', reset);
    document.addEventListener('visibilitychange', reset);
  }
  guardPads(surface);

  if (embedded) page.classList.add('frame');
  function layout() {
    const box = frame.getBoundingClientRect();
    const w = Math.max(1, Math.round(box.width)),
      h = Math.max(1, Math.round(box.height));
    if (surface.width !== w) surface.width = w;
    if (surface.height !== h) surface.height = h;
    if (embedded && !page.classList.contains('full'))
      window.parent.postMessage(
        { kind: 'lab-height', value: Math.ceil(box.height) },
        location.origin
      );
  }
  function size() {
    try {
      page.classList.toggle(
        'full',
        embedded &&
          !!window.frameElement &&
          window.parent.document.fullscreenElement === window.frameElement
      );
    } catch {}
    layout();
  }
  if (embedded)
    try {
      window.parent.document.addEventListener('fullscreenchange', size);
    } catch {}
  new ResizeObserver(layout).observe(frame);
  addEventListener('resize', size);
  addEventListener('pageshow', size);
  size();
  let active = false,
    failed = false;
  const timer = setTimeout(() => fail(new Error('Startup timeout')), 105000);
  function fail(error) {
    if (failed) return;
    failed = true;
    clearTimeout(timer);
    console.warn('Snowline 47', String(error).slice(0, 200));
    status.textContent = label(
      'Spustenie zlyhalo. Skontroluj pripojenie a podporu WebGL 2.',
      'Could not start. Check your connection and WebGL 2 support.'
    );
    meter.hidden = byId('percent').hidden = true;
    retry.hidden = byId('windows').hidden = false;
    retry.onclick = () => location.reload();
    curtain.hidden = false;
    page.dataset.ready = 'error';
    byId('readTitle').hidden = byId('readButton').hidden = byId('textBox').hidden = true;
    byId('cue').textContent = '';
    if (surface === document.activeElement) retry.focus({ preventScroll: true });
  }
  surface.addEventListener('contextmenu', (e) => e.preventDefault());
  surface.addEventListener('pointerdown', () => surface.focus({ preventScroll: true }));
  surface.addEventListener('webglcontextlost', (event) => {
    event.preventDefault();
    fail(new Error('Graphics context was lost'));
  });
  surface.addEventListener(
    'wheel',
    (e) => {
      if (document.activeElement !== surface) e.stopImmediatePropagation();
    },
    { capture: true }
  );
  // A normal Tab press always leaves the canvas. The reading panel mirrors
  // visible controls and never invokes an action that Godot did not offer.
  const textBox = byId('textBox'),
    heading = byId('current'),
    summary = byId('summary'),
    actions = byId('actions'),
    readButton = byId('readButton'),
    closePanel = byId('closePanel'),
    call = byId('cue'),
    instruction = byId('keys');
  let choose = null,
    previous = '',
    menu = '',
    activeLang = '';
  window.snowBind = (handler) => {
    choose = handler;
  };
  Object.defineProperty(window, 'snowReading', {
    get: () => !textBox.hidden && document.hasFocus() && !document.hidden,
  });
  const suspend = () => {
    if (active && !failed && choose && !textBox.hidden) choose('suspend');
  };
  addEventListener('blur', suspend);
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) suspend();
  });
  function showText(open, focus = true) {
    if (!active || failed) return;
    textBox.hidden = !open;
    readButton.setAttribute('aria-expanded', String(open));
    if (focus) (open ? heading : surface).focus({ preventScroll: true });
  }
  readButton.addEventListener('click', () => showText(true));
  closePanel.addEventListener('click', () => showText(false));
  actions.addEventListener('click', (event) => {
    const button = event.target.closest('button');
    if (button && choose && !textBox.hidden) choose(button.dataset.action);
  });
  const hotkeys = (e) => {
    if (!active || failed) return;
    const inPanel = textBox.contains(e.target);
    if (e.code === 'Tab' || inPanel || e.target === readButton) {
      e.stopImmediatePropagation();
      if (inPanel && e.key === 'Escape') {
        e.preventDefault();
        if (e.type === 'keydown') showText(false);
      }
    }
    if (e.code === 'F2' && !e.altKey && !e.ctrlKey && !e.metaKey) {
      e.stopImmediatePropagation();
      e.preventDefault();
      if (e.type === 'keydown' && !e.repeat) showText(textBox.hidden);
    }
  };
  addEventListener('keydown', hotkeys, true);
  addEventListener('keyup', hotkeys, true);
  textBox.addEventListener('focusout', (event) => {
    // On pointerdown, activeElement is temporarily body. The destination
    // of the event tells us whether focus actually left the panel.
    if (event.relatedTarget && !textBox.contains(event.relatedTarget)) showText(false, false);
  });
  surface.addEventListener('focus', () => showText(false, false));
  window.snowReport = (payload) => {
    const next = JSON.parse(payload);
    const english = next.lang === 'en';
    if (activeLang !== next.lang) {
      document.documentElement.lang = activeLang = next.lang;
      document.title = english ? 'Snowline 47' : 'Snowline 47 · Linka 47';
      byId('readTitle').textContent = english ? 'Snowline 47' : 'Linka 47';
      instruction.textContent = english
        ? 'Use the arrows to select and Enter to confirm. Tab moves out of the game. F2 opens the text controls.'
        : 'Šípky menia výber, Enter potvrdí. Tab presunie kurzor z hry, F2 otvorí textové ovládanie.';
      readButton.textContent = english ? 'Text controls (F2)' : 'Textové ovládanie (F2)';
      closePanel.textContent = english ? 'Back to game (Esc)' : 'Späť do hry (Esc)';
      actions.setAttribute('aria-label', english ? 'Game controls' : 'Ovládanie hry');
      surface.setAttribute(
        'aria-label',
        english
          ? 'Snowline 47. Enter to play, P to pause.'
          : 'Linka 47. Enter spustí hru, P ju pozastaví.'
      );
    }
    for (const field of [
      'screen',
      'leg',
      'lang',
      'saved',
      'power',
      'assisted',
      'view',
      'stamps',
      'mail',
      'homeward',
      'lights',
      'muted',
    ]) {
      const value = String(next[field]);
      if (page.dataset[field] !== value) page.dataset[field] = value;
    }
    const change = previous !== next.screen;
    const batch = next.actions.map((a) => a[0]).join('|');
    const moveFocus =
      !textBox.hidden && (change || batch !== menu) && actions.contains(document.activeElement);
    if (heading.textContent !== next.title) heading.textContent = next.title;
    if (summary.textContent !== next.text) summary.textContent = next.text;
    if (call.textContent !== next.cue) call.textContent = next.cue;
    if (moveFocus) heading.focus({ preventScroll: true });
    if (menu !== batch) {
      actions.replaceChildren(
        ...next.actions.map(([id]) => {
          const el = document.createElement('button');
          el.type = 'button';
          el.dataset.action = id;
          return el;
        })
      );
      menu = batch;
    }
    next.actions.forEach(([, text], i) => {
      const el = actions.children[i];
      if (el.textContent !== text) el.textContent = text;
    });
    if (change) textBox.scrollTop = 0;
    previous = next.screen;
  };

  window.snowReady = () => {
    if (active || failed) return;
    active = true;
    clearTimeout(timer);
    requestAnimationFrame(() =>
      requestAnimationFrame(() => {
        if (failed) return;
        meter.value = 1;
        byId('percent').textContent = '100 %';
        curtain.hidden = true;
        page.dataset.ready = 'true';
        readButton.hidden = byId('readTitle').hidden = false;
        if (!embedded) surface.focus({ preventScroll: true });
        layout();
      })
    );
  };

  // Only Godot's two preloader requests use this adapter. Fetch remains native.
  window.snowResource = async (file) => {
    const wasm = file === 'snowline.wasm';
    if (!wasm && file !== 'snowline.pck') throw Error('Unexpected game file');
    const res = await fetch(wasm ? 'engine.bin' : 'journey.bin', { credentials: 'same-origin' });
    if (!res.ok) throw Error('Could not load ' + file + ' (' + res.status + ')');
    const body = res.body.pipeThrough(new DecompressionStream('gzip'));
    return new Response(body, {
      headers: { 'Content-Type': wasm ? 'application/wasm' : 'application/octet-stream' },
    });
  };

  async function boot() {
    if (
      !('WebAssembly' in window) ||
      typeof DecompressionStream !== 'function' ||
      !document.createElement('canvas').getContext('webgl2')
    )
      throw new Error('Unsupported browser');
    await new Promise((ok, no) => {
      const script = document.createElement('script');
      script.onload = ok;
      script.onerror = () => no(new Error('Engine loader unavailable'));
      script.src = 'snowline.js';
      document.head.append(script);
    });
    const stops = [...document.querySelectorAll('.rail i')];
    const runner = new Engine({
      executable: 'snowline',
      args: [],
      canvas: surface,
      canvasResizePolicy: 0,
      focusCanvas: false,
      ensureCrossOriginIsolationHeaders: false,
      gdextensionLibs: [],
      persistentPaths: ['/userfs'],
      fileSizes: __SIZES__,
      onProgress: (received, total) => {
        if (total > 0 && received > 0) {
          meter.value = Math.max(meter.value, Math.min(0.99, received / total));
          byId('percent').textContent = Math.floor(meter.value * 100) + ' %';
          stops.forEach((s, i) => s.classList.toggle('served', i <= meter.value * (stops.length - 1)));
          if (meter.value > 0.97)
            status.textContent = label('Rozsvecujem stanicu…', 'Lighting the station…');
        }
      },
      onExit: (code) => fail(new Error('Game closed (' + code + ')')),
    });
    await runner.startGame();
  }
  boot().catch(fail);
})();
