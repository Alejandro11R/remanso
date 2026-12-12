/* Remanso — Live Palette, Light/Dark Mode, Stage, Tabs, Terminal & Calendar Notes */

(() => {
  'use strict';

  const PALETTES = {
    '01-sunset': {
      name: { es: 'Atardecer', en: 'Sunset' },
      dark: {
        fondo: '#180e0d', fondo2: '#231615', fondo3: '#342220',
        texto: '#efe5e4', texto2: '#b8a6a4', tenue: '#6f5f5d',
        acento: '#fcaca5', acento2: '#c69267', sobre_acento: '#1a0e0d',
        c1: '#ea86af', c2: '#82bc83', c3: '#c3a85d', c4: '#fcaca5', c5: '#cb95ce', c6: '#69babf'
      },
      light: {
        fondo: '#fbf4f2', fondo2: '#f3e7e3', fondo3: '#e7d5cf',
        texto: '#261412', texto2: '#6b4d4a', tenue: '#b59a97',
        acento: '#b84237', acento2: '#8f5932', sobre_acento: '#fff9f8',
        c1: '#b83d6a', c2: '#2d6e35', c3: '#87691b', c4: '#b84237', c5: '#844687', c6: '#1c7278'
      }
    },
    '02-night': {
      name: { es: 'Noche', en: 'Night' },
      dark: {
        fondo: '#0d1018', fondo2: '#151a26', fondo3: '#222a3a',
        texto: '#e4e8ef', texto2: '#a4abb9', tenue: '#5d6370',
        acento: '#aac4fa', acento2: '#8fa8d6', sobre_acento: '#0d111b',
        c1: '#f28788', c2: '#82bc83', c3: '#c3a85d', c4: '#aac4fa', c5: '#9fa8da', c6: '#69babf'
      },
      light: {
        fondo: '#f3f6fc', fondo2: '#e8edf7', fondo3: '#dae2f1',
        texto: '#101624', texto2: '#4d5870', tenue: '#9aa4b8',
        acento: '#2c58b8', acento2: '#47689e', sobre_acento: '#ffffff',
        c1: '#b83c3e', c2: '#2c6d33', c3: '#85671a', c4: '#2c58b8', c5: '#4f5a9c', c6: '#1f7378'
      }
    },
    '03-forest': {
      name: { es: 'Bosque', en: 'Forest' },
      dark: {
        fondo: '#09130f', fondo2: '#111e18', fondo3: '#1e3028',
        texto: '#e2eae6', texto2: '#9fafa7', tenue: '#586760',
        acento: '#99d3b9', acento2: '#6eabae', sobre_acento: '#08150f',
        c1: '#f28788', c2: '#8fb979', c3: '#c3a85d', c4: '#99d3b9', c5: '#cb95ce', c6: '#69babf'
      },
      light: {
        fondo: '#f2f7f4', fondo2: '#e5efe9', fondo3: '#d4e4db',
        texto: '#0d1f17', texto2: '#446053', tenue: '#95aca1',
        acento: '#1f7050', acento2: '#2a6f73', sobre_acento: '#ffffff',
        c1: '#b83c3e', c2: '#386e26', c3: '#85671a', c4: '#1f7050', c5: '#844687', c6: '#1f7378'
      }
    },
    '04-lavender': {
      name: { es: 'Lavanda', en: 'Lavender' },
      dark: {
        fondo: '#110f17', fondo2: '#1a1724', fondo3: '#2a2538',
        texto: '#e8e6ef', texto2: '#aba8b8', tenue: '#64616f',
        acento: '#c8b8fe', acento2: '#bf8aba', sobre_acento: '#12101a',
        c1: '#f28788', c2: '#82bc83', c3: '#c3a85d', c4: '#c8b8fe', c5: '#cb95ce', c6: '#69babf'
      },
      light: {
        fondo: '#f6f5fb', fondo2: '#ece9f5', fondo3: '#ded9ee',
        texto: '#171426', texto2: '#554f6e', tenue: '#a39eb8',
        acento: '#5b42b5', acento2: '#82467c', sobre_acento: '#ffffff',
        c1: '#b83c3e', c2: '#2c6d33', c3: '#85671a', c4: '#5b42b5', c5: '#844687', c6: '#1f7378'
      }
    },
    '05-sand': {
      name: { es: 'Arena', en: 'Sand' },
      dark: {
        fondo: '#170e09', fondo2: '#231710', fondo3: '#35261c',
        texto: '#eee6e1', texto2: '#b6a89e', tenue: '#6e6058',
        acento: '#e9b999', acento2: '#ae9d71', sobre_acento: '#190f08',
        c1: '#f28788', c2: '#82bc83', c3: '#c3a85d', c4: '#e9b999', c5: '#cb95ce', c6: '#69babf'
      },
      light: {
        fondo: '#fbf6f2', fondo2: '#f2e8e0', fondo3: '#e5d6ca',
        texto: '#24160d', texto2: '#695345', tenue: '#b09d90',
        acento: '#9c5427', acento2: '#786636', sobre_acento: '#ffffff',
        c1: '#b83c3e', c2: '#2c6d33', c3: '#85671a', c4: '#9c5427', c5: '#844687', c6: '#1f7378'
      }
    },
    '06-city': {
      name: { es: 'Ciudad', en: 'City' },
      dark: {
        fondo: '#160d12', fondo2: '#22151c', fondo3: '#35232d',
        texto: '#eee5e9', texto2: '#b6a6ae', tenue: '#6d5e66',
        acento: '#fba5d6', acento2: '#d98383', sobre_acento: '#190e14',
        c1: '#f28788', c2: '#82bc83', c3: '#c3a85d', c4: '#fba5d6', c5: '#c398d7', c6: '#69babf'
      },
      light: {
        fondo: '#fbf3f7', fondo2: '#f3e5ec', fondo3: '#e7d1dc',
        texto: '#24121b', texto2: '#6b495b', tenue: '#b297a5',
        acento: '#ad2e75', acento2: '#9c3e42', sobre_acento: '#ffffff',
        c1: '#b83c3e', c2: '#2c6d33', c3: '#85671a', c4: '#ad2e75', c5: '#7c4594', c6: '#1f7378'
      }
    },
    '07-sea': {
      name: { es: 'Mar', en: 'Sea' },
      dark: {
        fondo: '#071215', fondo2: '#0f1d21', fondo3: '#172a2f',
        texto: '#e4eef0', texto2: '#8ea4aa', tenue: '#55676b',
        acento: '#95cfde', acento2: '#84a2c1', sobre_acento: '#061418',
        c1: '#f28788', c2: '#82bc83', c3: '#c3a85d', c4: '#95cfde', c5: '#cb95ce', c6: '#6cbcb2'
      },
      light: {
        fondo: '#f2f7f8', fondo2: '#e4eef0', fondo3: '#d2e2e6',
        texto: '#0b1d21', texto2: '#466168', tenue: '#94aab0',
        acento: '#156a7d', acento2: '#395d82', sobre_acento: '#ffffff',
        c1: '#b83c3e', c2: '#2c6d33', c3: '#85671a', c4: '#156a7d', c5: '#844687', c6: '#197067'
      }
    },
    '08-pines': {
      name: { es: 'Pinos', en: 'Pines' },
      dark: {
        fondo: '#141008', fondo2: '#201a0f', fondo3: '#322919',
        texto: '#ebe7e0', texto2: '#b1aa9c', tenue: '#696355',
        acento: '#e0c07b', acento2: '#97a769', sobre_acento: '#161106',
        c1: '#f28788', c2: '#82bc83', c3: '#a8b367', c4: '#e0c07b', c5: '#cb95ce', c6: '#69babf'
      },
      light: {
        fondo: '#faf7f0', fondo2: '#f0eadc', fondo3: '#e2d8c3',
        texto: '#1f190b', texto2: '#625943', tenue: '#aaa08b',
        acento: '#856217', acento2: '#4e6325', sobre_acento: '#ffffff',
        c1: '#b83c3e', c2: '#2c6d33', c3: '#5f6b22', c4: '#856217', c5: '#844687', c6: '#1f7378'
      }
    },
    '09-mountains': {
      name: { es: 'Montañas', en: 'Mountains' },
      dark: {
        fondo: '#0e1018', fondo2: '#171b26', fondo3: '#262c3c',
        texto: '#e5e8ef', texto2: '#a6abb8', tenue: '#5f636f',
        acento: '#bfc4d2', acento2: '#a19ca8', sobre_acento: '#0e111b',
        c1: '#f28788', c2: '#82bc83', c3: '#c3a85d', c4: '#bfc4d2', c5: '#cb95ce', c6: '#69babf'
      },
      light: {
        fondo: '#f4f5f8', fondo2: '#e7e9ef', fondo3: '#d8dce5',
        texto: '#121520', texto2: '#4e5466', tenue: '#9da3b2',
        acento: '#3f4b66', acento2: '#5f5968', sobre_acento: '#ffffff',
        c1: '#b83c3e', c2: '#2c6d33', c3: '#85671a', c4: '#3f4b66', c5: '#844687', c6: '#1f7378'
      }
    }
  };

  let lang = document.documentElement.lang === 'en' ? 'en' : 'es';
  const root = document.documentElement;
  const metaTheme = document.querySelector('meta[name="theme-color"]');

  let state = {
    wallpaper: '07-sea',
    mode: 'dark'
  };

  try {
    const savedWall = sessionStorage.getItem('remanso-wallpaper');
    const savedMode = sessionStorage.getItem('remanso-mode');
    if (savedWall && PALETTES[savedWall]) state.wallpaper = savedWall;
    if (savedMode === 'light' || savedMode === 'dark') state.mode = savedMode;
  } catch (_) {}

  const demo = document.querySelector('[data-demo]');
  const walls = demo ? demo.querySelectorAll('.demo__wall') : [];
  let frontWall = 0;

  function applyTheme(wallpaperId, mode) {
    lang = document.documentElement.lang === 'en' ? 'en' : 'es';   // la página de tips cambia de idioma sin recargar
    const entry = PALETTES[wallpaperId] || PALETTES['07-sea'];
    const p = entry[mode] || entry.dark;

    state.wallpaper = wallpaperId;
    state.mode = mode;

    root.dataset.wallpaper = wallpaperId;
    root.dataset.mode = mode;

    root.style.setProperty('--bg', p.fondo);
    root.style.setProperty('--surface', p.fondo2);
    root.style.setProperty('--surface-2', p.fondo3);
    root.style.setProperty('--ink', p.texto);
    root.style.setProperty('--muted', p.texto2);
    root.style.setProperty('--accent', p.acento);
    root.style.setProperty('--accent-2', p.acento2);
    root.style.setProperty('--accent-ink', p.sobre_acento);
    root.style.setProperty('--c1', p.c1);
    root.style.setProperty('--c2', p.c2);
    root.style.setProperty('--c3', p.c3);
    root.style.setProperty('--c4', p.c4);
    root.style.setProperty('--c5', p.c5);
    root.style.setProperty('--c6', p.c6);

    if (metaTheme) metaTheme.setAttribute('content', p.fondo);

    if (demo) {
      for (const k in p) demo.style.setProperty('--d-' + k, p[k]);

      if (walls.length === 2) {
        const next = walls[1 - frontWall];
        const cur = walls[frontWall];
        if (cur.dataset.id !== wallpaperId) {
          next.onload = () => {
            next.classList.remove('is-off');
            cur.classList.add('is-off');
            frontWall = 1 - frontWall;
          };
          next.dataset.id = wallpaperId;
          next.loading = 'eager';
          next.srcset = `img/fondos/${wallpaperId}-480.webp 480w, img/fondos/${wallpaperId}.webp 960w`;
          next.src = `img/fondos/${wallpaperId}.webp`;
        }
      }

      demo.querySelectorAll('[role=radio][data-fondo]').forEach(btn => {
        const on = btn.dataset.fondo === wallpaperId;
        btn.setAttribute('aria-checked', String(on));
        btn.tabIndex = on ? 0 : -1;
      });

      const nameEl = demo.querySelector('[data-active-name]');
      const bgHexEl = demo.querySelector('[data-hex-bg]');
      const bgDotEl = demo.querySelector('[data-dot-bg]');
      const acHexEl = demo.querySelector('[data-hex-accent]');
      const acDotEl = demo.querySelector('[data-dot-accent]');

      if (nameEl) nameEl.textContent = `${entry.name[lang]} · ${mode === 'light' ? (lang === 'en' ? 'Light' : 'Claro') : (lang === 'en' ? 'Dark' : 'Oscuro')}`;
      if (bgHexEl) bgHexEl.textContent = p.fondo;
      if (bgDotEl) bgDotEl.style.backgroundColor = p.fondo;
      if (acHexEl) acHexEl.textContent = p.acento;
      if (acDotEl) acDotEl.style.backgroundColor = p.acento;
    }

    document.querySelectorAll('[data-theme-toggle]').forEach(btn => {
      const isLight = mode === 'light';
      btn.setAttribute('aria-pressed', String(isLight));
      const label = btn.querySelector('[data-theme-label]');
      if (label) {
        label.textContent = isLight
          ? (lang === 'en' ? 'Light' : 'Claro')
          : (lang === 'en' ? 'Dark' : 'Oscuro');
      }
      const sun = btn.querySelector('[data-icon-sun]');
      const moon = btn.querySelector('[data-icon-moon]');
      if (sun && moon) {
        sun.hidden = !isLight;
        moon.hidden = isLight;
      }
    });

    document.querySelectorAll('[data-mode-btn]').forEach(btn => {
      btn.setAttribute('aria-checked', String(btn.dataset.modeBtn === mode));
    });

    try {
      sessionStorage.setItem('remanso-wallpaper', wallpaperId);
      sessionStorage.setItem('remanso-mode', mode);
    } catch (_) {}
  }

  // Wallpaper radio buttons
  if (demo) {
    const wallBtns = [...demo.querySelectorAll('[role=radio][data-fondo]')];
    wallBtns.forEach((btn, idx) => {
      btn.addEventListener('click', () => applyTheme(btn.dataset.fondo, state.mode));
      btn.addEventListener('keydown', e => {
        const delta = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[e.key];
        if (!delta) return;
        e.preventDefault();
        const nextBtn = wallBtns[(idx + delta + wallBtns.length) % wallBtns.length];
        applyTheme(nextBtn.dataset.fondo, state.mode);
        nextBtn.focus();
      });
    });
  }

  // Theme toggles (topbar + workbench segmented switch)
  document.querySelectorAll('[data-theme-toggle]').forEach(btn => {
    btn.addEventListener('click', () => {
      applyTheme(state.wallpaper, state.mode === 'dark' ? 'light' : 'dark');
    });
  });

  document.querySelectorAll('[data-mode-btn]').forEach(btn => {
    btn.addEventListener('click', () => {
      applyTheme(state.wallpaper, btn.dataset.modeBtn === 'light' ? 'light' : 'dark');
    });
  });

  applyTheme(state.wallpaper, state.mode);

  // ------------------------------------------------------------ Hero Stage Switcher
  const stageImgs = [...document.querySelectorAll('[data-stage-img]')];
  const stageBtns = [...document.querySelectorAll('[data-stage-btn]')];
  if (stageImgs.length && stageBtns.length) {
    stageBtns.forEach(btn => {
      btn.addEventListener('click', () => {
        const target = btn.dataset.stageBtn;
        stageBtns.forEach(b => b.setAttribute('aria-pressed', String(b === btn)));
        stageImgs.forEach(img => {
          img.classList.toggle('is-active', img.dataset.stageImg === target);
        });
      });
    });
  }

  // ------------------------------------------------------------ Generic Accessible Tabs
  document.querySelectorAll('[data-tabs]').forEach(group => {
    const tabs = [...group.querySelectorAll('[role="tab"]')];
    const activate = tab => {
      tabs.forEach(t => {
        const on = t === tab;
        t.setAttribute('aria-selected', String(on));
        t.tabIndex = on ? 0 : -1;
        const ids = (t.getAttribute('aria-controls') || '').split(/\s+/).filter(Boolean);
        ids.forEach(id => {
          const panel = document.getElementById(id);
          if (!panel) return;
          if (!on && panel.tagName === 'VIDEO') panel.pause();
          panel.hidden = !on;
        });
      });
    };

    tabs.forEach((tab, idx) => {
      tab.addEventListener('click', () => activate(tab));
      tab.addEventListener('keydown', e => {
        const delta = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
        if (!delta) return;
        e.preventDefault();
        const next = tabs[(idx + delta + tabs.length) % tabs.length];
        activate(next);
        next.focus();
      });
    });
  });

  // ------------------------------------------------------------ Performance Effects Profile Switcher
  const profileBtns = [...document.querySelectorAll('[data-profile-btn]')];
  const profileOut = document.querySelector('[data-profile-spec]');
  if (profileBtns.length && profileOut) {
    profileBtns.forEach(btn => {
      btn.addEventListener('click', () => {
        profileBtns.forEach(b => b.setAttribute('aria-pressed', String(b === btn)));
        profileOut.textContent = btn.dataset.profileText || '';
      });
    });
  }

  // ------------------------------------------------------------ Copy Command
  document.querySelectorAll('[data-copiar]').forEach(btn => {
    btn.addEventListener('click', async () => {
      const target = document.getElementById(btn.dataset.copiar);
      if (!target) return;
      const original = btn.textContent;
      try {
        await navigator.clipboard.writeText(target.textContent.trim());
        btn.textContent = btn.dataset.listo || 'Copied';
      } catch (_) {
        const range = document.createRange();
        range.selectNodeContents(target);
        const sel = window.getSelection();
        sel.removeAllRanges();
        sel.addRange(range);
      }
      setTimeout(() => { btn.textContent = original; }, 1800);
    });
  });

  // ------------------------------------------------------------ Terminal Typing Animation
  const pre = document.getElementById('c-inst');
  const typed = pre && pre.querySelector('[data-typed]');
  if (typed && 'IntersectionObserver' in window && !window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
    const full = typed.textContent;
    const vis = document.createElement('span');
    const hid = document.createElement('span');
    hid.className = 't-h';
    hid.textContent = full;
    typed.replaceChildren(vis, hid);
    const lines = [...pre.querySelectorAll('.ln')];
    pre.classList.add('is-armed');
    const wait = ms => new Promise(resolve => setTimeout(resolve, ms));
    const io = new IntersectionObserver(async entries => {
      if (!entries.some(e => e.isIntersecting)) return;
      io.disconnect();
      await wait(300);
      for (let i = 1; i <= full.length; i++) {
        vis.textContent = full.slice(0, i);
        hid.textContent = full.slice(i);
        await wait(16);
      }
      for (const line of lines) {
        await wait(line.dataset.wait ? Number(line.dataset.wait) : 140);
        line.classList.add('is-on');
      }
    }, { threshold: 0.45 });
    io.observe(pre);
  }

  // ------------------------------------------------------------ Calendario: una nota corta por día, como en el panel
  const calRoot = document.querySelector('[data-calendar-notes]');
  const seedScript = document.getElementById('notas-iniciales');
  if (calRoot && seedScript) {
    let notes = {};
    try {
      const raw = JSON.parse(seedScript.textContent || '{}');
      for (const k in raw) {
        const v = Array.isArray(raw[k]) ? raw[k][0] : raw[k];
        if (typeof v === 'string' && v.trim()) notes[k] = v.trim().slice(0, 80);
      }
    } catch (_) {}

    let selectedDay = '4';
    const dayBtns = [...calRoot.querySelectorAll('[data-day]')];
    const selectedLabel = calRoot.querySelector('[data-cal-selected]');
    const formEl = calRoot.querySelector('[data-cal-form]');
    const inputEl = calRoot.querySelector('[data-cal-input]');
    const month = calRoot.dataset.monthLabel || 'dic';

    function render() {
      dayBtns.forEach(btn => {
        const d = btn.dataset.day;
        btn.classList.toggle('has-note', !!notes[d]);
        btn.setAttribute('aria-pressed', String(d === selectedDay));
      });
      if (selectedLabel) selectedLabel.textContent = `${selectedDay} ${month}`;
      if (inputEl && document.activeElement !== inputEl) inputEl.value = notes[selectedDay] || '';
    }

    dayBtns.forEach(btn => {
      btn.addEventListener('click', () => {
        selectedDay = btn.dataset.day;
        if (inputEl) inputEl.value = notes[selectedDay] || '';
        render();
      });
    });

    if (formEl && inputEl) {
      formEl.addEventListener('submit', e => {
        e.preventDefault();
        const val = inputEl.value.trim().slice(0, 80);
        if (val) notes[selectedDay] = val; else delete notes[selectedDay];
        inputEl.blur();
        render();
      });
      inputEl.addEventListener('keydown', e => {
        if (e.key === 'Escape') { inputEl.value = notes[selectedDay] || ''; inputEl.blur(); }
      });
      inputEl.addEventListener('blur', render);
    }

    // La terminal escribe `alejo nota ...` y el día recibe su punto
    const term = calRoot.querySelector('[data-cal-term]');
    const typedEl = term && term.querySelector('[data-cal-typed]');
    function addTermNote() {
      const d = typedEl.dataset.noteDay;
      notes[d] = typedEl.dataset.noteText;
      render();
      const btn = dayBtns.find(x => x.dataset.day === d);
      if (btn) { btn.classList.remove('is-new'); void btn.offsetWidth; btn.classList.add('is-new'); }
    }
    if (typedEl) {
      const full = typedEl.textContent;
      const calm = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
      if (calm || !('IntersectionObserver' in window)) {
        addTermNote();
      } else {
        typedEl.textContent = '';
        const wait = ms => new Promise(r => setTimeout(r, ms));
        const io = new IntersectionObserver(async entries => {
          if (!entries.some(e => e.isIntersecting)) return;
          io.disconnect();
          term.classList.add('is-typing');
          await wait(500);
          for (let i = 1; i <= full.length; i++) { typedEl.textContent = full.slice(0, i); await wait(38); }
          await wait(350);
          term.classList.remove('is-typing');
          addTermNote();
        }, { threshold: 0.6 });
        io.observe(term);
      }
    }

    render();
  }

  // ------------------------------------------------------------ Mobile Nav Drawer
  const navToggle = document.querySelector('[data-nav-toggle]');
  const navDrawer = document.querySelector('[data-nav-drawer]');
  if (navToggle && navDrawer) {
    const closeNav = () => {
      navDrawer.hidden = true;
      navToggle.setAttribute('aria-expanded', 'false');
    };
    navToggle.addEventListener('click', () => {
      const open = navDrawer.hidden;
      navDrawer.hidden = !open;
      navToggle.setAttribute('aria-expanded', String(open));
    });
    navDrawer.querySelectorAll('a').forEach(link => {
      link.addEventListener('click', closeNav);
    });
    document.addEventListener('keydown', e => {
      if (e.key === 'Escape' && !navDrawer.hidden) {
        closeNav();
        navToggle.focus();
      }
    });
  }
})();
