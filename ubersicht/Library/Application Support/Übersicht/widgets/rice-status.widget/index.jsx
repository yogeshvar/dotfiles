// rice-status: desktop island for Übersicht. Data comes from ~/dotfiles/bin/rice-status (local only).
// Repos with uncommitted/unpushed work, Obsidian vault daily sync graph (+ Sync now), restore done or not,
// and secrets in Lockshelf (+ Save / Restore). Buttons call `rice-status <action>`, which refreshes this widget.
import { css, run } from "uebersicht";

const BIN = '"$HOME/dotfiles/bin/rice-status"';
const PATHS = "PATH=/opt/homebrew/bin:/usr/bin:/bin:$PATH";
export const command = `${PATHS} ${BIN}`;
export const refreshFrequency = 60 * 1000;

// Dracula, same as kitty / tmux / sketchybar
const C = {
  bg: "rgba(40,42,54,0.92)", line: "#44475a", fg: "#f8f8f2", dim: "#6272a4",
  purple: "#bd93f9", green: "#50fa7b", yellow: "#f1fa8c", orange: "#ffb86c", red: "#ff5555", cyan: "#8be9fd",
};
const GREENS = ["#2f5f3f", "#3a8a52", "#45b865", "#50fa7b"]; // 1, 2-3, 4-6, 7+ commits

// ---------------------------------------------------------------- state
export const initialState = { output: "", error: null, busy: null };
export const updateState = (event, prev) => {
  if (event.type === "UB/COMMAND_RAN") return { ...prev, output: event.output, error: event.error, busy: null };
  if (event.type === "BUSY") return { ...prev, busy: event.what };
  return prev;
};
const act = (dispatch, what, cmd) => {
  dispatch({ type: "BUSY", what });
  run(cmd).catch(() => {}); // rice-status refreshes the widget itself when the action ends
};
const inKitty = (dir, cmd) =>
  run(`open -na kitty --args -d "${dir}" /bin/zsh -lc '${cmd}; echo; echo "[done - press enter]"; read'`);

// ---------------------------------------------------------------- styles
export const className = css`
  left: 24px;
  bottom: 24px;
  width: 340px;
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
const row = css`display: flex; justify-content: space-between; gap: 8px; white-space: nowrap;`;
const dim = css`color: ${C.dim};`;
const btn = (color) => css`
  border: 1px solid ${color}; color: ${color}; background: transparent; border-radius: 6px;
  font: 600 10px/1.6 "SF Mono", Menlo, monospace; letter-spacing: 0.04em; padding: 0 7px;
  cursor: pointer; text-transform: none;
  &:hover { background: ${color}; color: #282a36; }
  &:disabled { opacity: 0.6; cursor: default; background: transparent; color: ${color}; }
`;
const Button = ({ color, busy, label, busyLabel, onClick }) => (
  <button className={btn(color)} disabled={busy} onClick={onClick}>{busy ? busyLabel : label}</button>
);

// ---------------------------------------------------------------- helpers
const ago = (t) => {
  if (!t) return "never";
  const s = Date.now() / 1000 - t;
  if (s < 3600) return `${Math.max(1, Math.round(s / 60))}m ago`;
  if (s < 86400 * 2) return `${Math.round(s / 3600)}h ago`;
  return `${Math.round(s / 86400)}d ago`;
};
const ymd = (d) =>
  `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
const Dot = ({ color }) => <span style={{ color, marginRight: 6 }}>●</span>;

// ---------------------------------------------------------------- sections
const Repos = ({ repos }) => {
  const dirty = repos.filter((r) => r.error || r.modified || r.untracked || r.ahead);
  return (
    <div>
      <div className={h}>
        <span>repos</span>
        <span className={dim}>{repos.length - dirty.length}/{repos.length} clean</span>
      </div>
      {dirty.length === 0 && <div style={{ color: C.green }}>all committed and pushed</div>}
      {dirty.map((r) => (
        <div className={row} key={r.path} style={{ cursor: "pointer" }}
             onClick={() => inKitty(r.path.replace("~", "$HOME"), "git status -sb")}>
          <span><Dot color={r.error ? C.red : r.ahead ? C.orange : C.yellow} />{r.name}</span>
          <span className={dim}>
            {r.error ? "git error" : [
              r.modified ? `${r.modified}M` : null,
              r.untracked ? `${r.untracked}?` : null,
              r.ahead ? <span key="a" style={{ color: C.orange }}>↑{r.ahead}</span> : null,
            ].filter(Boolean).map((x, i) => <span key={i}>{i ? " " : ""}{x}</span>)}
          </span>
        </div>
      ))}
    </div>
  );
};

const WEEKS = 26;
const Graph = ({ days }) => {
  const today = new Date(); today.setHours(0, 0, 0, 0);
  const start = new Date(today); start.setDate(today.getDate() - (WEEKS - 1) * 7 - today.getDay());
  const cols = [];
  for (let w = 0; w < WEEKS; w++) {
    const cells = [];
    for (let d = 0; d < 7; d++) {
      const day = new Date(start); day.setDate(start.getDate() + w * 7 + d);
      const key = ymd(day), n = days[key] || 0, future = day > today;
      const bg = future ? "transparent" : n === 0 ? C.line : GREENS[n >= 7 ? 3 : n >= 4 ? 2 : n >= 2 ? 1 : 0];
      cells.push(
        <div key={d} title={`${key}: ${n ? n + " sync" + (n > 1 ? "s" : "") : "no sync"}`}
             style={{ width: 9, height: 9, borderRadius: 2, background: bg,
                      boxShadow: key === ymd(today) ? `0 0 0 1px ${C.purple}` : "none" }} />
      );
    }
    cols.push(<div key={w} style={{ display: "flex", flexDirection: "column", gap: 2 }}>{cells}</div>);
  }
  return <div style={{ display: "flex", gap: 2 }}>{cols}</div>;
};

const Vault = ({ v = {}, busy, dispatch }) => {
  if (!v.present || !v.days) return <div><div className={h}><span>obsidian vault</span></div><span style={{ color: C.red }}>vault not found</span></div>;
  const needs = !v.syncedToday || v.dirty > 0 || v.ahead > 0;
  const synced = Object.keys(v.days).length;
  return (
    <div>
      <div className={h}>
        <span>obsidian vault</span>
        {needs || busy
          ? <Button color={C.orange} busy={busy} label="Sync now" busyLabel="syncing…"
                    onClick={() => act(dispatch, "vault", `${PATHS} ${BIN} sync-vault`)} />
          : <span style={{ color: C.green }}>synced today ✓</span>}
      </div>
      <Graph days={v.days} />
      <div className={row} style={{ marginTop: 5 }}>
        <span className={dim}>{synced} days synced · last {ago(v.lastCommit)}</span>
        <span style={{ color: v.dirty || v.ahead ? C.orange : C.dim }}>
          {v.dirty ? `${v.dirty} unsaved ` : ""}{v.ahead ? `↑${v.ahead}` : ""}
          {!v.jobLoaded && <span style={{ color: C.red }}> job off</span>}
        </span>
      </div>
    </div>
  );
};

const Restore = ({ r = {} }) => {
  const left = r.left || [];
  return (
  <div className={h} style={{ cursor: r.done ? "default" : "pointer" }}
       title={r.done ? "" : left.join(", ")}
       onClick={() => !r.done && inKitty("$HOME/dotfiles", "./restore")}>
    <span>restore</span>
    {r.done
      ? <span style={{ color: C.green, textTransform: "none" }}>✓ done</span>
      : <span style={{ color: C.orange, textTransform: "none" }}>{left.length} left: {left.slice(0, 2).join(", ")}{left.length > 2 ? "…" : ""}</span>}
  </div>
  );
};

const Secrets = ({ s = {}, busy, dispatch }) => {
  if (!s.store) {
    return (
      <div>
        <div className={h}>
          <span>secrets</span>
          <Button color={C.red} label="Set up Lockshelf" onClick={() => inKitty("$HOME", "lockshelf init")} />
        </div>
        <div className={dim}>no store yet: secrets live only on this Mac</div>
      </div>
    );
  }
  const unsaved = s.unsaved || [], stale = s.stale || [], notRestored = s.notRestored || [];
  s = { ...s, unsaved, stale, notRestored };
  const todo = unsaved.length + stale.length;
  const ok = !todo && !s.notRestored.length && !s.unpushed && !s.uncommitted;
  return (
    <div>
      <div className={h}>
        <span>secrets</span>
        {ok ? <span style={{ color: C.green, textTransform: "none" }}>✓ all in Lockshelf</span>
            : (todo || s.unpushed || s.uncommitted || busy) ?
              <Button color={C.orange} busy={busy} label="Save" busyLabel="saving…"
                      onClick={() => act(dispatch, "secrets", `${PATHS} ${BIN} save-secrets`)} />
            : null}
      </div>
      <div className={row}><span className={dim}>in Lockshelf</span><span>{s.files} files · {s.keys} keys</span></div>
      {s.unsaved.length > 0 && <div className={row} title={s.unsaved.join("\n")}><span className={dim}>not saved</span><span style={{ color: C.orange }}>{s.unsaved.length}</span></div>}
      {s.stale.length > 0 && <div className={row} title={s.stale.join("\n")}><span className={dim}>changed since saved</span><span style={{ color: C.yellow }}>{s.stale.length}</span></div>}
      {(s.unpushed > 0 || s.noRemote) && <div className={row}><span className={dim}>not pushed</span><span style={{ color: C.orange }}>{s.noRemote ? "no remote" : `↑${s.unpushed}`}</span></div>}
      {s.notRestored.length > 0 && (
        <div className={row} title={s.notRestored.join("\n")}>
          <span className={dim}>not on this Mac</span>
          <span>
            <span style={{ color: C.cyan, marginRight: 6 }}>{s.notRestored.length}</span>
            <Button color={C.cyan} label="Restore" onClick={() => inKitty("$HOME", "lockshelf restore")} />
          </span>
        </div>
      )}
      {!s.machine && <div style={{ color: C.red }}>this Mac can't unlock: run lockshelf join</div>}
    </div>
  );
};

// ---------------------------------------------------------------- render
export const render = ({ output, error, busy }, dispatch) => {
  let d;
  try { d = JSON.parse(output); } catch (e) { d = null; }
  if (error || !d) {
    return <div style={{ color: output || error ? C.red : C.dim }}>{output || error ? `rice-status failed: ${String(error || "bad output")}` : "loading…"}</div>;
  }
  const t = new Date(d.at * 1000).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
  return (
    <div>
      <div className={row} style={{ fontWeight: 700 }}>
        <span style={{ color: C.purple }}>❖ rice</span>
        <span className={dim}>
          {d.hub.length > 0 && <span style={{ color: C.cyan }}>hub {d.hub.length} running · </span>}
          {t}
        </span>
      </div>
      <Repos repos={d.repos} />
      <Vault v={d.vault} busy={busy === "vault"} dispatch={dispatch} />
      <Secrets s={d.secrets} busy={busy === "secrets"} dispatch={dispatch} />
      <Restore r={d.restore} />
    </div>
  );
};
