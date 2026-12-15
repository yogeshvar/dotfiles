// agent-status: AI agents island for Übersicht (bottom-right). Data: ~/dotfiles/bin/agent-status.
// Plan usage for Claude / grok-a / grok-b / Codex (cached 5 min) and agent-hub workers + their last jobs.
import { css, run } from "uebersicht";

const PATHS = "PATH=/opt/homebrew/bin:/usr/bin:/bin:$HOME/.local/bin:$HOME/dotfiles/bin:$PATH";
export const command = `${PATHS} "$HOME/dotfiles/bin/agent-status"`;
export const refreshFrequency = 30 * 1000;

const C = {
  bg: "rgba(40,42,54,0.92)", line: "#44475a", fg: "#f8f8f2", dim: "#6272a4",
  purple: "#bd93f9", green: "#50fa7b", yellow: "#f1fa8c", orange: "#ffb86c", red: "#ff5555", cyan: "#8be9fd",
};
const VERDICT = {
  committed: ["✔", C.green], uncommitted: ["◐", C.yellow], "no-changes": ["∅", C.dim],
  blocked: ["✖", C.orange], failed: ["✖", C.red], running: ["⟳", C.cyan], queued: ["…", C.cyan], done: ["✓", C.dim],
};

export const initialState = { output: "", error: null, refreshing: false };
export const updateState = (event, prev) => {
  if (event.type === "UB/COMMAND_RAN") return { ...prev, output: event.output, error: event.error, refreshing: false };
  if (event.type === "REFRESHING") return { ...prev, refreshing: true };
  return prev;
};
const inKitty = (cmd) =>
  run(`open -na kitty --args /bin/zsh -lc '${cmd}; echo; echo "[done - press enter]"; read'`);
const refresh = (dispatch) => {
  dispatch({ type: "REFRESHING" });
  run(`${PATHS} agent-status --fresh >/dev/null; osascript -e 'tell application id "tracesOf.Uebersicht" to refresh widget id "agent-status-widget-index-jsx"'`).catch(() => {});
};

export const className = css`
  right: 24px;
  bottom: 24px;
  width: 320px;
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

const ago = (t) => {
  if (!t) return "";
  const s = Date.now() / 1000 - t;
  if (s < 60) return "now";
  if (s < 3600) return `${Math.round(s / 60)}m`;
  if (s < 86400) return `${Math.round(s / 3600)}h`;
  return `${Math.round(s / 86400)}d`;
};
const until = (iso) => {
  if (!iso) return "";
  const s = (new Date(iso).getTime() - Date.now()) / 1000;
  if (s <= 0) return "↻ now";
  if (s < 3600) return `↻${Math.round(s / 60)}m`;
  if (s < 86400 * 2) return `↻${Math.round(s / 3600)}h`;
  return `↻${Math.round(s / 86400)}d`;
};
const barColor = (p) => (p < 60 ? C.green : p < 85 ? C.yellow : C.red);

const Bar = ({ label, p, resets }) => (
  <div className={row} title={resets ? `resets ${new Date(resets).toLocaleString()}` : ""}>
    <span style={{ width: 92, overflow: "hidden" }}>{label}</span>
    <span style={{ flex: 1, height: 6, borderRadius: 3, background: C.line, overflow: "hidden" }}>
      <span style={{ display: "block", width: `${Math.min(100, p)}%`, height: "100%", background: barColor(p) }} />
    </span>
    <span style={{ width: 34, textAlign: "right", color: barColor(p) }}>{Math.round(p)}%</span>
    <span className={dim} style={{ width: 36, textAlign: "right" }}>{until(resets)}</span>
  </div>
);

// the CLI to open for Sign in / Wake; codex signs in with its own subcommand
const signIn = (name) => (name === "codex" ? "codex login" : name);

const Account = ({ name, u }) => {
  if (!u) return null;
  if (u.status === "signed-out") {
    return (
      <div className={row}>
        <span>{name}</span>
        <span><span style={{ color: C.red, marginRight: 6 }}>signed out</span>
          <button className={btn(C.cyan)} onClick={() => inKitty(signIn(name))}>Sign in</button></span>
      </div>
    );
  }
  if (u.status === "expired") {
    return (
      <div className={row} title={u.detail || ""}>
        <span>{name}</span>
        <span><span style={{ color: C.yellow, marginRight: 6 }}>idle</span>
          <button className={btn(C.yellow)} onClick={() => inKitty(signIn(name))}>Wake</button></span>
      </div>
    );
  }
  if (u.status !== "ok") {
    return <div className={row}><span>{name}</span><span className={dim} title={u.detail || ""}>{(u.detail || u.status || "").slice(0, 28)}</span></div>;
  }
  const products = (u.products || []).filter((p) => p.percent != null);
  if (!products.length) return <Bar label={name} p={u.percent || 0} resets={u.resets_at} />;
  return <div>{products.slice(0, 2).map((p) => <Bar key={p.label} label={`${name} ${p.label}`} p={p.percent} resets={p.resets_at} />)}</div>;
};

const Workers = ({ agents }) => (
  <div style={{ display: "flex", flexWrap: "wrap", gap: "2px 12px" }}>
    {agents.map((a) => {
      const busy = a.running > 0, queued = a.queued > 0;
      return (
        <span key={a.name} title={`${a.today} jobs in the last 24h`}>
          <span style={{ color: busy ? C.cyan : queued ? C.yellow : C.dim }}>{busy ? "●" : queued ? "◐" : "○"}</span>
          {" "}{a.name} <span className={dim}>{a.running}/{a.slots}</span>
        </span>
      );
    })}
  </div>
);

const Jobs = ({ jobs }) => (
  <div>
    {jobs.slice(0, 5).map((j) => {
      const [icon, color] = VERDICT[j.verdict] || VERDICT[j.state] || ["·", C.dim];
      const what = j.repo || (j.task || "").replace(/\s+/g, " ").slice(0, 26);
      const tip = j.verdict === "blocked" && j.blocked ? `refused: ${j.blocked}` : (j.last || j.task || "");
      return (
        <div key={j.id} className={row} style={{ cursor: "pointer" }} title={tip} onClick={() => inKitty(`hub result ${j.id}`)}>
          <span style={{ overflow: "hidden", textOverflow: "ellipsis" }}>
            <span style={{ color, marginRight: 6 }}>{icon}</span>
            <span style={{ display: "inline-block", width: 64 }}>{j.agent}</span>
            <span className={dim}>{what}</span>
          </span>
          <span className={dim}>{ago(j.finished || j.started)}</span>
        </div>
      );
    })}
    {jobs.length === 0 && <div className={dim}>no jobs yet</div>}
  </div>
);

export const render = ({ output, error, refreshing }, dispatch) => {
  let d;
  try { d = JSON.parse(output); } catch (e) { d = null; }
  if (error || !d) {
    return <div style={{ color: output || error ? C.red : C.dim }}>{output || error ? `agent-status failed: ${String(error || "bad output")}` : "loading…"}</div>;
  }
  const running = d.hub.agents.reduce((n, a) => n + a.running, 0);
  const t = new Date(d.at * 1000).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
  return (
    <div>
      <div className={row} style={{ fontWeight: 700, cursor: "pointer" }} title="click to refresh usage now" onClick={() => refresh(dispatch)}>
        <span style={{ color: C.purple }}>❖ agents</span>
        <span className={dim}>
          {d.checkpoints > 0 && <span>{d.checkpoints} open · </span>}
          {running > 0 && <span style={{ color: C.cyan }}>{running} running · </span>}
          {refreshing ? "refreshing…" : t}
        </span>
      </div>
      <div className={h}><span>usage</span></div>
      <Account name="claude" u={d.usage.claude} />
      <Account name="grok-a" u={d.usage["grok-a"]} />
      {d.grok_b !== false && <Account name="grok-b" u={d.usage["grok-b"]} />}
      <Account name="codex" u={d.usage.codex} />
      <div className={h}><span>hub</span>{!d.hub.found && <span style={{ color: C.red, textTransform: "none" }}>hub-jobs mod missing</span>}</div>
      <Workers agents={d.hub.agents} />
      <div style={{ marginTop: 6 }}><Jobs jobs={d.hub.jobs} /></div>
    </div>
  );
};
