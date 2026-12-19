/*
 * Panel cards for Home Assistant.
 *
 * Web versions of the cards the wall panel app draws natively (lib/studio),
 * so the same panel dashboards open on a phone or in a browser. One file, no
 * dependencies. Add it as a dashboard resource (JavaScript module).
 *
 * Layout: every card is drawn at the panel's own design size (a 480 px wide
 * screen) and scaled to the width it is given. The tall cards in the middle
 * stretch so the page fills the height of the phone.
 */
const VERSION = '1.1.0';
const FULL_W = 480;
const COL_W = 235;
const PAD = 14;
const GAP = 8;
const MAX_ZOOM = 1.5;
const BG =
  'radial-gradient(circle at 18% 8%, #3B2F63 0%, rgba(59,47,99,0) 46%), ' +
  'radial-gradient(circle at 88% 28%, #1C4A60 0%, rgba(28,74,96,0) 52%), ' +
  'radial-gradient(circle at 50% 104%, #6A3F27 0%, rgba(106,63,39,0) 58%), #0A0A0E';

const CSS = `
:host{display:flex;box-sizing:border-box;width:100%;overflow:hidden;-webkit-tap-highlight-color:transparent;user-select:none;-webkit-user-select:none}
.root{box-sizing:border-box;flex:none;display:flex;flex-direction:column;gap:8px;color:#fff;letter-spacing:-0.01em;font-family:Inter,-apple-system,'SF Pro Text','Helvetica Neue',Arial,sans-serif}
.glass{background:rgba(255,255,255,0.10);border:1px solid rgba(255,255,255,0.14);box-sizing:border-box}
.on{background:rgba(255,255,255,0.94);border-color:rgba(255,255,255,0.94);color:#000}
.row{display:flex;align-items:center}
.one{white-space:nowrap;overflow:hidden;text-overflow:ellipsis;min-width:0}
.sec{color:rgba(235,235,245,0.64)}
.on .sec{color:rgba(60,60,67,0.78)}
.badge{width:34px;height:34px;border-radius:50%;flex:none;display:flex;align-items:center;justify-content:center;background:rgba(255,255,255,0.16);color:#fff;--mdc-icon-size:18px}
.on .badge{background:#FFD60A;color:#1C1C1E}
.sw{position:relative;width:46px;height:28px;border-radius:14px;flex:none;background:rgba(120,120,128,0.36)}
.sw i{position:absolute;top:2px;left:2px;width:24px;height:24px;border-radius:50%;background:#fff;box-shadow:0 2px 4px rgba(0,0,0,0.3)}
.on .sw{background:#34C759}
.on .sw i{left:20px}
.tap{cursor:pointer}
.off-dim{opacity:0.35}
`;

const two = (n) => (n < 10 ? '0' + n : '' + n);
const esc = (s) =>
  String(s == null ? '' : s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
const icon = (name) => '<ha-icon icon="' + esc(name) + '"></ha-icon>';
const isOn = (s) => !!s && ['on', 'playing', 'open', 'home'].indexOf(s.state) >= 0;
const broken = (s) => !s || s.state === 'unavailable' || s.state === 'unknown';

function hostsAbove(el) {
  const out = [];
  let n = el;
  for (let i = 0; i < 60 && n; i++) {
    n = n.parentNode || n.host;
    if (n && n.host) n = n.host;
    if (n && n.localName) out.push(n);
  }
  return out;
}

// Every panel card on the page, so a card can see what sits below it.
const LIVE = new Set();
let relayoutQueued = false;
function relayoutAll() {
  if (relayoutQueued) return;
  relayoutQueued = true;
  requestAnimationFrame(() => {
    relayoutQueued = false;
    LIVE.forEach((c) => c._layout());
  });
}

class PanelCard extends HTMLElement {
  constructor() {
    super();
    this.attachShadow({ mode: 'open' });
    this._cfg = {};
    this._sig = null;
    this._onResize = () => this._layout();
  }
  setConfig(c) {
    this._cfg = c || {};
    this._sig = null;
    this._draw();
  }
  set hass(h) {
    this._hass = h;
    const sig = this.signature(h);
    if (sig !== this._sig) {
      this._sig = sig;
      this._draw();
    }
  }
  get hass() {
    return this._hass;
  }
  connectedCallback() {
    this._ro = new ResizeObserver(this._onResize);
    this._ro.observe(this);
    window.addEventListener('resize', this._onResize);
    const up = hostsAbove(this);
    this._column = up.find((n) => n.localName === 'hui-horizontal-stack-card') || null;
    this._view = up.find((n) => n.localName === 'hui-view') || null;
    LIVE.add(this);
    this._paintView();
    this._draw();
    this.started();
    relayoutAll();
  }
  disconnectedCallback() {
    if (this._ro) this._ro.disconnect();
    window.removeEventListener('resize', this._onResize);
    LIVE.delete(this);
    this.stopped();
    relayoutAll();
  }
  started() {}
  stopped() {}
  // Full width unless the card sits in one of the page's two columns.
  full() {
    return !this._column;
  }
  stretch() {
    return false;
  }
  defaultHeight() {
    return 58;
  }
  zoom() {
    const w = this.clientWidth;
    return w ? Math.min(w / (this.full() ? FULL_W : COL_W), MAX_ZOOM) : 1;
  }
  outerHeight() {
    return (this.designHeight() + this.padTop() + this.padBottom()) * this.zoom();
  }
  // Height taken by the full width cards that follow this one on the page.
  roomBelow(top) {
    let sum = 0;
    LIVE.forEach((c) => {
      if (c === this || c._view !== this._view || !c.full() || !c.clientWidth) return;
      if (c.getBoundingClientRect().top > top + 10) sum += c.outerHeight() + GAP;
    });
    return sum;
  }
  padTop() {
    return 0;
  }
  padBottom() {
    return 0;
  }
  signature() {
    return '';
  }
  body() {
    return '';
  }
  wire() {}
  designHeight() {
    const h = Number(this._cfg.height);
    return h > 0 ? h : this.defaultHeight();
  }
  getCardSize() {
    return Math.max(1, Math.round(this.designHeight() / 50));
  }
  state(id) {
    return this._hass && id ? this._hass.states[id] : undefined;
  }
  call(service, data) {
    if (!this._hass || !service || service.indexOf('.') < 0) return;
    const i = service.indexOf('.');
    this._hass.callService(service.slice(0, i), service.slice(i + 1), data || {});
  }
  toggle(entity) {
    if (this._hass && entity) this._hass.callService('homeassistant', 'toggle', { entity_id: entity });
  }
  act(item) {
    if (item.service) this.call(item.service, item.data);
    else if (item.entity) this.toggle(item.entity);
  }
  moreInfo(entity) {
    if (!entity) return;
    this.dispatchEvent(new CustomEvent('hass-more-info', { detail: { entityId: entity }, bubbles: true, composed: true }));
  }
  toast(message) {
    this.dispatchEvent(new CustomEvent('hass-notification', { detail: { message: message }, bubbles: true, composed: true }));
  }
  // The panel app paints its own wallpaper. Here the view is asked to.
  _paintView() {
    const up = hostsAbove(this);
    const view = up.find((n) => n.localName === 'hui-view-container') || up.find((n) => n.localName === 'hui-view');
    if (view && !view.hasAttribute('data-panel-cards')) {
      view.setAttribute('data-panel-cards', VERSION);
      view.style.setProperty('--lovelace-background', BG);
      view.style.setProperty('--view-background', BG);
      view.style.background = BG;
      view.style.backgroundAttachment = 'fixed';
      view.style.minHeight = '100%';
    }
  }
  _draw() {
    if (!this.isConnected) return;
    const root = this.shadowRoot;
    root.innerHTML = '<style>' + CSS + this.css() + '</style><div class="root">' + this.body() + '</div>';
    this.wire(root);
    this._layout();
  }
  css() {
    return '';
  }
  _layout() {
    const el = this.shadowRoot.querySelector('.root');
    const w = this.clientWidth;
    if (!el || !w) return;
    const design = this.full() ? FULL_W : COL_W;
    const z = this.zoom();
    const r = this.getBoundingClientRect();
    let side = 'c';
    if (!this.full()) {
      const sr = this._column.getBoundingClientRect();
      side = r.left + r.width / 2 < sr.left + sr.width / 2 ? 'l' : 'r';
    }
    let h = this.outerHeight();
    if (this.stretch() && !this.full()) {
      const room = window.innerHeight - (r.top + (window.scrollY || 0)) - this.roomBelow(r.top);
      if (room > h) h = room;
    }
    this.style.height = h + 'px';
    this.style.justifyContent = side === 'l' ? 'flex-end' : side === 'r' ? 'flex-start' : 'center';
    el.style.width = design + 'px';
    el.style.height = h / z + 'px';
    el.style.zoom = z;
    el.style.padding =
      this.padTop() + 'px ' + (side === 'l' ? 0 : PAD) + 'px ' + this.padBottom() + 'px ' + (side === 'r' ? 0 : PAD) + 'px';
  }
}

/* Time and weather pills. */
class PillsCard extends PanelCard {
  defaultHeight() {
    return 50;
  }
  padTop() {
    return PAD;
  }
  started() {
    this._tick = setInterval(() => this._draw(), 20000);
    this._subscribe();
  }
  stopped() {
    clearInterval(this._tick);
    if (this._unsub) this._unsub.then((u) => u && u()).catch(() => {});
    this._unsub = null;
  }
  _subscribe() {
    const w = this._cfg.weather;
    if (this._unsub || !w || !this._hass || !this._hass.connection) return;
    try {
      this._unsub = this._hass.connection.subscribeMessage(
        (m) => {
          const f = m && m.forecast && m.forecast[0];
          this._range = f ? { hi: f.temperature, lo: f.templow } : null;
          this._draw();
        },
        { type: 'weather/subscribe_forecast', forecast_type: 'daily', entity_id: w }
      );
    } catch (e) {
      this._unsub = null;
    }
  }
  signature(h) {
    this._subscribe();
    const s = h.states[this._cfg.weather];
    return s ? s.state + '|' + s.attributes.temperature : '';
  }
  css() {
    return '.pills{display:flex;gap:10px;flex:1;min-height:0}.pill{flex:1;min-width:0;border-radius:25px;padding:0 16px;gap:8px;--mdc-icon-size:24px}.big{font-size:24px;font-weight:600;font-variant-numeric:tabular-nums}.small{font-size:15px;font-weight:500;flex:1}';
  }
  body() {
    const d = new Date();
    const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const s = this.state(this._cfg.weather);
    const cond = broken(s) ? 'cloudy' : s.state;
    const icons = {
      'clear-night': 'mdi:weather-night', cloudy: 'mdi:weather-cloudy', fog: 'mdi:weather-fog', hail: 'mdi:weather-hail',
      lightning: 'mdi:weather-lightning', 'lightning-rainy': 'mdi:weather-lightning-rainy', partlycloudy: 'mdi:weather-partly-cloudy',
      pouring: 'mdi:weather-pouring', rainy: 'mdi:weather-rainy', snowy: 'mdi:weather-snowy', 'snowy-rainy': 'mdi:weather-snowy-rainy',
      sunny: 'mdi:weather-sunny', windy: 'mdi:weather-windy', 'windy-variant': 'mdi:weather-windy-variant', exceptional: 'mdi:alert-circle-outline',
    };
    const t = s && s.attributes.temperature;
    const temp = broken(s) || t == null ? '--' : Math.round(t) + '\u00B0';
    const g = this._range;
    const range = !g || g.hi == null ? '' : g.lo == null ? 'H:' + Math.round(g.hi) + '\u00B0' : 'H:' + Math.round(g.hi) + '\u00B0 L:' + Math.round(g.lo) + '\u00B0';
    return (
      '<div class="pills"><div class="pill glass row tap" id="diary"><span class="big">' + two(d.getHours()) + ':' + two(d.getMinutes()) +
      '</span><span class="small sec one">' + days[d.getDay()] + ' ' + d.getDate() + ' ' + months[d.getMonth()] + '</span></div>' +
      '<div class="pill glass row tap" id="weather">' + icon(icons[cond] || 'mdi:weather-cloudy') + '<span class="big">' + temp +
      '</span><span class="small sec one">' + range + '</span></div></div>'
    );
  }
  wire(root) {
    root.getElementById('diary').addEventListener('click', () => {
      history.pushState(null, '', '/calendar');
      window.dispatchEvent(new CustomEvent('location-changed', { detail: { replace: false } }));
    });
    root.getElementById('weather').addEventListener('click', () => this.moreInfo(this._cfg.weather));
  }
}

/* Home, Evening, Sleep and any other row of buttons along the bottom. */
class SceneRowCard extends PanelCard {
  padBottom() {
    return PAD;
  }
  css() {
    return '.scenes{display:flex;gap:10px;flex:1;min-height:0}.scene{flex:1;min-width:0;border-radius:22px;padding:0 12px;gap:9px;font-size:17px;font-weight:600}';
  }
  body() {
    const b = this._cfg.buttons || [];
    return (
      '<div class="scenes">' +
      b.map((x, i) =>
        '<div class="scene glass row tap" data-i="' + i + '"><span class="badge" style="background:' + esc(x.color || '#FF9F0A') +
        ';color:#fff">' + icon(x.icon || 'mdi:home') + '</span><span class="one">' + esc(x.name) + '</span></div>'
      ).join('') +
      '</div>'
    );
  }
  wire(root) {
    root.querySelectorAll('.scene').forEach((el) =>
      el.addEventListener('click', () => {
        const b = (this._cfg.buttons || [])[Number(el.dataset.i)] || {};
        if (b.service) this.call(b.service, b.data);
        else this.toast((b.name || '') + (b.text ? ': ' + b.text : ''));
      })
    );
  }
}

/* A column of on or off rows. */
class RoomListCard extends PanelCard {
  stretch() {
    return true;
  }
  defaultHeight() {
    return 324;
  }
  signature(h) {
    return (this._cfg.rows || []).map((r) => {
      const s = h.states[r.media || r.entity];
      return s ? s.state + (r.media ? '|' + s.attributes.media_title : '') : '';
    }).join(',');
  }
  css() {
    return '.rows{display:flex;flex-direction:column;gap:8px;flex:1;min-height:0}.r{flex:1;min-height:0;border-radius:22px;padding:0 10px;gap:7px;font-size:15px;font-weight:600;letter-spacing:-0.02em}.r .name{flex:1}';
  }
  body() {
    const rows = this._cfg.rows || [];
    return (
      '<div class="rows">' +
      rows.map((r, i) => {
        const s = this.state(r.media || r.entity);
        const on = isOn(s);
        const fallback = s && s.attributes.friendly_name ? s.attributes.friendly_name : r.entity || '';
        if (r.media) {
          const title = on && s.attributes.media_title ? s.attributes.media_title : r.name || fallback;
          return '<div class="r glass row tap" data-i="' + i + '"><span class="badge" style="background:' + esc(r.color || '#FF375F') +
            ';color:#fff">' + icon(r.icon || 'mdi:music') + '</span><span class="name one">' + esc(title) + '</span>' + icon('mdi:chevron-right') + '</div>';
        }
        return '<div class="r glass row tap' + (on ? ' on' : '') + '" data-i="' + i + '"><span class="badge">' +
          icon(r.icon || (s && s.attributes.icon) || 'mdi:lightbulb') + '</span><span class="name one">' + esc(r.name || fallback) +
          '</span><span class="sw"><i></i></span></div>';
      }).join('') +
      '</div>'
    );
  }
  wire(root) {
    root.querySelectorAll('.r').forEach((el) => {
      const row = (this._cfg.rows || [])[Number(el.dataset.i)] || {};
      let timer = null;
      let held = false;
      const clear = () => {
        clearTimeout(timer);
        timer = null;
      };
      el.addEventListener('pointerdown', () => {
        held = false;
        if (!row.faders) return;
        timer = setTimeout(() => {
          held = true;
          this.moreInfo(row.faders);
        }, 550);
      });
      el.addEventListener('pointerup', clear);
      el.addEventListener('pointerleave', clear);
      el.addEventListener('pointercancel', clear);
      el.addEventListener('contextmenu', (e) => e.preventDefault());
      el.addEventListener('click', () => {
        if (held) return;
        if (row.media) this.moreInfo(row.media);
        else this.act(row);
      });
    });
  }
}

/* One big button, white when on. */
class ActionTileCard extends PanelCard {
  defaultHeight() {
    return 95;
  }
  signature(h) {
    const s = h.states[this._cfg.entity];
    return s ? s.state : '';
  }
  css() {
    return '.tile{flex:1;min-height:0;border-radius:22px;padding:0 14px;gap:12px;font-size:20px;font-weight:600}.tile .badge{width:46px;height:46px;--mdc-icon-size:24px}';
  }
  body() {
    const on = isOn(this.state(this._cfg.entity));
    return '<div class="tile glass row tap' + (on ? ' on' : '') + '"><span class="badge">' + icon(this._cfg.icon || 'mdi:projector') +
      '</span><span class="one">' + esc(this._cfg.name) + '</span></div>';
  }
  wire(root) {
    root.querySelector('.tile').addEventListener('click', () => this.act(this._cfg));
  }
}

/* What is playing, with previous, play or pause, next. */
class MusicPanelCard extends PanelCard {
  stretch() {
    return true;
  }
  defaultHeight() {
    return 217;
  }
  signature(h) {
    const s = h.states[this._cfg.entity];
    return s ? [s.state, s.attributes.media_title, s.attributes.media_artist, s.attributes.entity_picture].join('|') : '';
  }
  css() {
    return (
      '.music{flex:1;min-height:0;border-radius:22px;padding:12px;display:flex;flex-direction:column;justify-content:space-between}' +
      '.head{gap:10px;min-width:0}.art{width:64px;height:64px;border-radius:14px;flex:none;display:flex;align-items:center;justify-content:center;background:linear-gradient(135deg,#FF375F 0%,#BF5AF2 100%) center/cover;--mdc-icon-size:30px}' +
      '.small .art{width:46px;height:46px;border-radius:12px;--mdc-icon-size:24px}.small.music{padding:10px 12px}' +
      '.t{font-size:16px;font-weight:600;line-height:1.2}.a{font-size:13px;font-weight:500}.txt{display:flex;flex-direction:column;flex:1;min-width:0}' +
      '.bar{height:4px;border-radius:2px;background:rgba(255,255,255,0.18)}' +
      '.ctl{justify-content:space-between;padding:0 6px;--mdc-icon-size:28px}.b{width:44px;height:44px;border-radius:50%;display:flex;align-items:center;justify-content:center}' +
      '.play{width:56px;height:56px;background:#fff;color:#000}.small .play{width:48px;height:48px}'
    );
  }
  body() {
    const s = this.state(this._cfg.entity);
    const playing = !!s && s.state === 'playing';
    const active = !!s && (s.state === 'playing' || s.state === 'paused') && s.attributes.media_title;
    const title = active ? s.attributes.media_title : 'Nothing playing';
    const sub = active && s.attributes.media_artist ? s.attributes.media_artist : this._cfg.name || (s && s.attributes.friendly_name) || '';
    const pic = active && s.attributes.entity_picture ? 'background-image:url(' + esc(s.attributes.entity_picture) + ')' : '';
    const small = this.designHeight() < 200 ? ' small' : '';
    return (
      '<div class="music glass' + small + '"><div class="head row tap" id="open"><span class="art" style="' + pic + '">' + (pic ? '' : icon('mdi:music')) +
      '</span><span class="txt"><span class="t one">' + esc(title) + '</span><span class="a sec one">' + esc(sub) + '</span></span></div>' +
      '<div class="bar"></div><div class="ctl row"><span class="b tap" data-s="media_previous_track">' + icon('mdi:skip-previous') +
      '</span><span class="b play tap" data-s="media_play_pause">' + icon(playing ? 'mdi:pause' : 'mdi:play') +
      '</span><span class="b tap" data-s="media_next_track">' + icon('mdi:skip-next') + '</span></div></div>'
    );
  }
  wire(root) {
    root.getElementById('open').addEventListener('click', () => this.moreInfo(this._cfg.entity));
    root.querySelectorAll('.b').forEach((el) =>
      el.addEventListener('click', () => this.call('media_player.' + el.dataset.s, { entity_id: this._cfg.entity }))
    );
  }
}

/* A light with a brightness fader and a colour fader, and optionally its tile. */
const TINT = [[0, [255, 159, 61]], [0.35, [255, 214, 153]], [0.7, [255, 244, 224]], [1, [246, 250, 255]]];
function tint(t) {
  let a = TINT[0];
  let b = TINT[TINT.length - 1];
  for (let i = 0; i < TINT.length - 1; i++) if (t >= TINT[i][0] && t <= TINT[i + 1][0]) { a = TINT[i]; b = TINT[i + 1]; }
  const f = b[0] === a[0] ? 0 : (t - a[0]) / (b[0] - a[0]);
  const c = a[1].map((v, i) => Math.round(v + (b[1][i] - v) * f));
  return 'rgb(' + c[0] + ',' + c[1] + ',' + c[2] + ')';
}
class LightGroupCard extends PanelCard {
  stretch() {
    return true;
  }
  defaultHeight() {
    return 324;
  }
  signature(h) {
    if (this._drag) return this._sig;
    const s = h.states[this._cfg.entity];
    return s ? [s.state, s.attributes.brightness, s.attributes.color_temp_kelvin].join('|') : '';
  }
  css() {
    return (
      '.tile{height:62px;flex:none;border-radius:22px;padding:0 10px;gap:8px}.tile .badge{width:36px;height:36px;--mdc-icon-size:20px}' +
      '.tile .n{font-size:15px;font-weight:600;letter-spacing:-0.02em}.tile .s{font-size:13px;font-weight:500}.txt{display:flex;flex-direction:column;flex:1;min-width:0}' +
      '.faders{display:flex;gap:8px;flex:1;min-height:0}.f{flex:1;min-width:0;display:flex;flex-direction:column;gap:5px}' +
      '.track{position:relative;flex:1;min-height:0;border-radius:22px;border:1px solid rgba(255,255,255,0.16);box-sizing:border-box;overflow:hidden;touch-action:none;cursor:ns-resize}' +
      '.thumb{position:absolute;left:8px;right:8px;height:10px;margin-bottom:-5px;border-radius:5px;background:#fff;border:0.5px solid rgba(0,0,0,0.25);box-shadow:0 1px 4px rgba(0,0,0,0.5);box-sizing:border-box}' +
      '.lab{display:flex;justify-content:space-between;align-items:baseline;padding:0 4px;flex:none;font-size:12px;font-weight:500}.lab b{font-size:13px;font-weight:600;color:#fff}'
    );
  }
  _vals() {
    const s = this.state(this._cfg.entity);
    const minK = (s && s.attributes.min_color_temp_kelvin) || 2000;
    const maxK = (s && s.attributes.max_color_temp_kelvin) || 6500;
    const d = this._local || {};
    const bri = d.bri != null ? d.bri : s && s.attributes.brightness != null ? Math.round(s.attributes.brightness / 2.55) : this._lastBri || 60;
    const k = d.k != null ? d.k : (s && s.attributes.color_temp_kelvin) || this._lastK || 3200;
    this._lastBri = bri;
    this._lastK = k;
    return { s: s, on: isOn(s), minK: minK, maxK: maxK, bri: Math.max(1, Math.min(100, bri)), k: Math.max(minK, Math.min(maxK, k)) };
  }
  body() {
    const v = this._vals();
    const pos = (v.k - v.minK) / (v.maxK - v.minK || 1);
    const c = tint(pos);
    const dim = v.on ? '' : ' off-dim';
    const tile = this._cfg.tile === false ? '' :
      '<div class="tile glass row tap' + (v.on ? ' on' : '') + '" id="tile"><span class="badge">' +
      icon(this._cfg.icon || (v.s && v.s.attributes.icon) || 'mdi:lightbulb') + '</span><span class="txt"><span class="n one">' +
      esc(this._cfg.name || (v.s && v.s.attributes.friendly_name) || '') + '</span><span class="s sec">' + (v.on ? 'On' : 'Off') +
      '</span></span><span class="sw"><i></i></span></div>';
    return (
      tile + '<div class="faders"><div class="f' + dim + '"><div class="track" id="bri" style="background:linear-gradient(180deg,' + c + ' 0%,' + c +
      ' 14%,#000 100%)"><div class="thumb" style="bottom:' + v.bri + '%"></div></div><div class="lab sec"><span>Brightness</span><b>' + v.bri +
      '%</b></div></div><div class="f' + dim + '"><div class="track" id="k" style="background:linear-gradient(180deg,#F6FAFF 0%,#FFF4E0 30%,#FFD699 65%,#FF9F3D 100%)"><div class="thumb" style="bottom:' +
      Math.round(pos * 100) + '%"></div></div><div class="lab sec"><span>Colour</span><b>' + v.k + 'K</b></div></div></div>'
    );
  }
  wire(root) {
    const tile = root.getElementById('tile');
    if (tile) tile.addEventListener('click', () => this.toggle(this._cfg.entity));
    const bind = (id, apply, send) => {
      const el = root.getElementById(id);
      const at = (e) => {
        const r = el.getBoundingClientRect();
        return Math.max(0, Math.min(1, 1 - (e.clientY - r.top) / r.height));
      };
      el.addEventListener('pointerdown', (e) => {
        this._drag = id;
        this._local = this._local || {};
        apply(at(e));
        this._draw();
        const move = (m) => {
          apply(at(m));
          this._draw();
        };
        const up = () => {
          window.removeEventListener('pointermove', move);
          window.removeEventListener('pointerup', up);
          window.removeEventListener('pointercancel', up);
          send();
          this._drag = null;
          setTimeout(() => {
            if (!this._drag) {
              this._local = null;
              this._sig = null;
              if (this._hass) this.hass = this._hass;
            }
          }, 2500);
        };
        window.addEventListener('pointermove', move);
        window.addEventListener('pointerup', up);
        window.addEventListener('pointercancel', up);
        e.preventDefault();
      });
    };
    bind('bri', (f) => { this._local.bri = Math.max(1, Math.round(f * 100)); },
      () => this.call('light.turn_on', { entity_id: this._cfg.entity, brightness_pct: this._local.bri }));
    bind('k', (f) => {
      const v = this._vals();
      this._local.k = Math.round((v.minK + (v.maxK - v.minK) * f) / 50) * 50;
    }, () => this.call('light.turn_on', { entity_id: this._cfg.entity, color_temp_kelvin: this._local.k }));
  }
}

/*
 * A grid of buttons, for moods. Each button calls a service. A button with
 * `entity` and `state` is highlighted while that entity is in that state.
 */
class MoodCard extends PanelCard {
  defaultHeight() {
    const b = this._cfg.buttons || [];
    const cols = Number(this._cfg.columns) || 2;
    const cells = b.reduce((n, x) => n + (Number(x.span) || 1), 0);
    const rows = Math.max(1, Math.ceil(cells / cols));
    return rows * 46 + (rows - 1) * 8;
  }
  signature(h) {
    return (this._cfg.buttons || []).map((b) => (b.entity && h.states[b.entity] ? h.states[b.entity].state : '')).join(',');
  }
  css() {
    return '.grid{display:grid;gap:8px;flex:1;min-height:0}.m{border-radius:18px;gap:7px;justify-content:center;font-size:16px;font-weight:600;min-width:0;--mdc-icon-size:18px}.dot{width:16px;height:16px;border-radius:50%;flex:none;box-sizing:border-box;border:1px solid rgba(0,0,0,0.25)}';
  }
  body() {
    const cols = Number(this._cfg.columns) || 2;
    return (
      '<div class="grid" style="grid-template-columns:repeat(' + cols + ',1fr)">' +
      (this._cfg.buttons || []).map((b, i) => {
        const s = this.state(b.entity);
        const sel = !!b.entity && b.state != null && !!s && s.state === String(b.state);
        const mark = b.dot ? '<span class="dot" style="background:' + esc(b.dot) + '"></span>' :
          b.icon ? '<span style="display:flex;color:' + esc(sel ? 'inherit' : b.tint || 'inherit') + '">' + icon(b.icon) + '</span>' : '';
        return '<div class="m glass row tap' + (sel ? ' on' : '') + '" data-i="' + i + '" style="grid-column:span ' + (Number(b.span) || 1) + '">' +
          mark + '<span class="one">' + esc(b.name) + '</span></div>';
      }).join('') +
      '</div>'
    );
  }
  wire(root) {
    root.querySelectorAll('.m').forEach((el) =>
      el.addEventListener('click', () => {
        const b = (this._cfg.buttons || [])[Number(el.dataset.i)] || {};
        if (b.service) this.call(b.service, b.data);
      })
    );
  }
}

const CARDS = {
  'nspanel-pills-card': PillsCard,
  'nspanel-scene-row-card': SceneRowCard,
  'nspanel-room-list-card': RoomListCard,
  'nspanel-action-tile-card': ActionTileCard,
  'nspanel-music-panel-card': MusicPanelCard,
  'nspanel-light-group-card': LightGroupCard,
  'nspanel-mood-card': MoodCard,
};
Object.keys(CARDS).forEach((name) => {
  if (!customElements.get(name)) customElements.define(name, CARDS[name]);
});
console.info('panel-cards ' + VERSION);
