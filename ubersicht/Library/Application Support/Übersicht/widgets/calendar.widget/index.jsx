// calendar: upcoming events island for Übersicht (top-right). Data: ~/dotfiles/bin/cal-events.
import { css, run } from "uebersicht";

const PATHS = "PATH=/opt/homebrew/bin:/usr/bin:/bin:$HOME/.local/bin:$HOME/dotfiles/bin:$PATH";
export const command = `${PATHS} "$HOME/dotfiles/bin/cal-events" --hours 168 --calendar 'Maggie & Grams'`;
export const refreshFrequency = 60 * 1000;

const C = {
  bg: "rgba(40,42,54,0.92)", line: "#44475a", fg: "#f8f8f2", dim: "#6272a4",
  purple: "#bd93f9", green: "#50fa7b", yellow: "#f1fa8c", orange: "#ffb86c", red: "#ff5555", cyan: "#8be9fd",
};

export const initialState = { output: "", error: null, refreshing: false };
export const updateState = (event, prev) => {
  if (event.type === "UB/COMMAND_RAN") return { ...prev, output: event.output, error: event.error, refreshing: false };
  if (event.type === "REFRESHING") return { ...prev, refreshing: true };
  return prev;
};
const refresh = (dispatch) => {
  try {
    if (typeof dispatch === "function") dispatch({ type: "REFRESHING" });
    run(`${PATHS} osascript -e 'tell application id "tracesOf.Uebersicht" to refresh widget id "calendar-widget-index-jsx"'`).catch(() => {});
  } catch (e) { /* keep the widget up */ }
};

export const className = css`
  top: 52px;
  right: 24px;
  width: 300px;
  padding: 14px 16px 12px;
  border-radius: 14px;
  background: ${C.bg};
  border: 1px solid rgba(189,147,249,0.33);
  box-shadow: 0 10px 30px rgba(0,0,0,0.35);
  color: ${C.fg};
  font: 12px/1.45 "SF Mono", "JetBrainsMono Nerd Font", Menlo, monospace;
  -webkit-backdrop-filter: blur(18px);
`;
const h = css`
  display: flex; justify-content: space-between; align-items: center;
  margin: 12px 0 5px; color: ${C.purple}; font-weight: 600;
  letter-spacing: 0.08em; text-transform: uppercase; font-size: 10.5px;
`;
const row = css`display: flex; justify-content: space-between; align-items: center; gap: 8px; white-space: nowrap;`;
const dim = css`color: ${C.dim};`;
const btn = (color) => css`
  border: 1px solid ${color}; color: ${color}; background: transparent; border-radius: 6px;
  font: 600 10px/1.6 "SF Mono", Menlo, monospace; padding: 0 7px; cursor: pointer;
  &:hover { background: ${color}; color: #282a36; }
`;

const WEEKDAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
const MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
const JOIN = /meet\.google\.com|zoom\.us|teams\.microsoft\.com/i;

const clockParts = (d) => {
  const hh = String(d.getHours()).padStart(2, "0");
  const mm = String(d.getMinutes()).padStart(2, "0");
  const ss = String(d.getSeconds()).padStart(2, "0");
  return {
    hm: `${hh}:${mm}`,
    sec: `:${ss}`,
    date: `${WEEKDAYS[d.getDay()]}, ${d.getDate()} ${MONTHS[d.getMonth()]}`,
  };
};

if (typeof window !== "undefined" && !window.__calClock) {
  window.__calClock = setInterval(() => {
    try {
      const t = document.getElementById("cal-time");
      const sec = document.getElementById("cal-sec");
      const date = document.getElementById("cal-date");
      const c = clockParts(new Date());
      if (t) t.textContent = c.hm;
      if (sec) sec.textContent = c.sec;
      if (date) date.textContent = c.date;
    } catch (e) { /* clock tick must not break the widget */ }
  }, 1000);
}

const dayKey = (d) => d.getFullYear() * 10000 + (d.getMonth() + 1) * 100 + d.getDate();
const hm = (d) => `${String(d.getHours()).padStart(2, "0")}:${String(d.getMinutes()).padStart(2, "0")}`;

const parseDate = (iso, allDay) => {
  if (!iso) return null;
  const s = String(iso).trim();
  if (allDay) {
    const m = s.match(/^(\d{4})-(\d{2})-(\d{2})/);
    if (!m) return null;
    return new Date(+m[1], +m[2] - 1, +m[3]);
  }
  const d = new Date(s);
  return Number.isNaN(d.getTime()) ? null : d;
};

const soonLabel = (startMs, nowMs) => {
  const diff = startMs - nowMs;
  if (!(diff > 0) || diff > 3 * 60 * 60 * 1000) return "";
  const mins = Math.round(diff / 60000);
  if (mins < 60) return `in ${Math.max(1, mins)}m`;
  return `in ${Math.max(1, Math.round(mins / 60))}h`;
};

const openUrl = (url) => {
  try {
    run(`open '${String(url).replace(/'/g, "'\\''")}'`).catch(() => {});
  } catch (e) { /* ignore a bad url */ }
};

const classify = (events, now) => {
  const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const todayK = dayKey(todayStart);
  const tomorrowK = dayKey(new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1));
  const nowMs = now.getTime();
  const items = [];
  for (const raw of events) {
    if (!raw || typeof raw !== "object") continue;
    const allDay = !!raw.allDay;
    const start = parseDate(raw.start, allDay);
    if (!start) continue;
    let end = parseDate(raw.end, allDay);
    if (allDay && (!end || end.getTime() <= start.getTime())) {
      end = new Date(start.getFullYear(), start.getMonth(), start.getDate() + 1);
    }
    if (end && end.getTime() <= nowMs) continue;
    const sk = dayKey(start);
    let group = null;
    if (sk <= todayK) {
      if (sk < todayK && (!end || end.getTime() <= todayStart.getTime())) continue;
      group = "Today";
    } else if (sk === tomorrowK) {
      group = "Tomorrow";
    } else {
      group = `${WEEKDAYS[start.getDay()]} ${start.getDate()} ${MONTHS[start.getMonth()].slice(0, 3)}`;
    }
    items.push({
      title: raw.title ? String(raw.title) : "Untitled",
      start,
      end,
      allDay,
      color: raw.color ? String(raw.color) : "",
      url: raw.url ? String(raw.url) : "",
      location: raw.location ? String(raw.location) : "",
      group,
    });
  }
  items.sort((a, b) => a.start.getTime() - b.start.getTime());
  return items.slice(0, 8);
};

const EventRow = ({ ev, nowMs }) => {
  try {
    const startMs = ev.start.getTime();
    const endMs = ev.end ? ev.end.getTime() : NaN;
    const inProgress = nowMs >= startMs && Number.isFinite(endMs) && nowMs < endMs;
    const frac = inProgress && endMs > startMs ? Math.min(1, Math.max(0, (nowMs - startMs) / (endMs - startMs))) : 0;
    const soonText = !inProgress ? soonLabel(startMs, nowMs) : "";
    const color = /^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$/.test(ev.color || "") ? ev.color : C.purple;
    const when = ev.allDay ? "all day" : (ev.end ? `${hm(ev.start)}–${hm(ev.end)}` : hm(ev.start));
    const join = !!(ev.url && JOIN.test(ev.url));
    return (
      <div style={{ marginBottom: 4 }}>
        <div
          className={row}
          title={ev.location || ev.title}
          style={{ cursor: ev.url ? "pointer" : "default" }}
          onClick={ev.url ? () => openUrl(ev.url) : undefined}
        >
          <span style={{ width: 3, height: 14, borderRadius: 2, background: color, flex: "none" }} />
          <span className={dim} style={{ width: 84, flex: "none" }}>{when}</span>
          <span style={{ flex: 1, minWidth: 0, overflow: "hidden", textOverflow: "ellipsis" }}>{ev.title}</span>
          {inProgress ? <span style={{ color: C.green, flex: "none" }}>now</span> : null}
          {!inProgress && soonText ? <span style={{ color: C.cyan, flex: "none" }}>{soonText}</span> : null}
          {join ? <span className={btn(C.green)}>join</span> : null}
        </div>
        {inProgress ? (
          <div style={{ height: 2, marginTop: 2, background: C.line, borderRadius: 1, overflow: "hidden" }}>
            <div style={{ width: `${frac * 100}%`, height: "100%", background: color }} />
          </div>
        ) : null}
      </div>
    );
  } catch (e) {
    return null;
  }
};

const eventsBody = (state) => {
  const output = state && typeof state.output === "string" ? state.output : "";
  const error = state && state.error ? state.error : null;
  const trimmed = output.trim();
  if (!trimmed) return <div className={dim}>{error ? String(error) : "loading…"}</div>;
  let data;
  try {
    data = JSON.parse(trimmed);
  } catch (e) {
    return <div className={dim}>{error ? String(error) : "bad output"}</div>;
  }
  if (!data || typeof data !== "object") return <div className={dim}>bad output</div>;
  if (data.error === "no-access") {
    return (
      <div>
        <div style={{ whiteSpace: "normal", lineHeight: 1.45 }}>
          Allow Calendar access for Übersicht in System Settings → Privacy & Security → Calendars
        </div>
        <div style={{ marginTop: 8 }}>
          <button type="button" className={btn(C.cyan)} onClick={() => {
            try { run(`open 'x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars'`).catch(() => {}); }
            catch (e) { /* ignore */ }
          }}>Open settings</button>
        </div>
      </div>
    );
  }
  if (data.error) return <div className={dim} style={{ whiteSpace: "normal" }}>{String(data.error)}</div>;
  const items = classify(Array.isArray(data.events) ? data.events : [], new Date());
  if (!items.length) return <div className={dim}>Nothing in the next 7 days</div>;
  const groups = [...new Set(items.map((ev) => ev.group))]
    .map((name) => ({ name, rows: items.filter((ev) => ev.group === name) }));
  return (
    <div>
      {groups.map((g) => (
        <div key={g.name}>
          <div className={dim} style={{ fontSize: 10, margin: "8px 0 3px", letterSpacing: "0.06em" }}>{g.name}</div>
          {g.rows.map((ev, i) => <EventRow key={`${g.name}-${i}`} ev={ev} nowMs={Date.now()} />)}
        </div>
      ))}
    </div>
  );
};

export const render = (state, dispatch) => {
  try {
    const refreshing = !!(state && state.refreshing);
    const clock = clockParts(new Date());
    let block;
    try {
      block = eventsBody(state);
    } catch (e) {
      block = <div className={dim}>{String((e && e.message) || "error")}</div>;
    }
    return (
      <div>
        <div style={{ display: "flex", alignItems: "baseline" }}>
          <span id="cal-time" style={{ fontSize: 34, lineHeight: 1.05, fontWeight: 600, color: C.fg }}>{clock.hm}</span>
          <span id="cal-sec" style={{ fontSize: 16, lineHeight: 1, fontWeight: 500, color: C.dim }}>{clock.sec}</span>
        </div>
        <div id="cal-date" style={{ color: C.dim, marginTop: 2 }}>{clock.date}</div>
        <div className={h}>
          <span>Upcoming</span>
          <button type="button" className={btn(C.purple)} title={refreshing ? "Refreshing" : "Refresh"} onClick={() => refresh(dispatch)}>↻</button>
        </div>
        {block}
      </div>
    );
  } catch (e) {
    return <div className={dim}>{String((e && e.message) || "error")}</div>;
  }
};
