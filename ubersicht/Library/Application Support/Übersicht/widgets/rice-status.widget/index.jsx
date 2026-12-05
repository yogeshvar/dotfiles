// rice-status: desktop island for Übersicht. Data comes from ~/dotfiles/bin/rice-status (local only).
// Shows dirty / unpushed repos, mod-claude plugins, Obsidian vault sync, restore progress and agent-hub jobs.
import { css, run } from "uebersicht";

export const command =
  'PATH=/opt/homebrew/bin:/usr/bin:/bin:$PATH "$HOME/dotfiles/bin/rice-status"';
export const refreshFrequency = 60 * 1000;

// Dracula, same as kitty / tmux / sketchybar
const C = {
  bg: "rgba(40,42,54,0.92)", line: "#44475a", fg: "#f8f8f2", dim: "#6272a4",
  purple: "#bd93f9", green: "#50fa7b", yellow: "#f1fa8c", orange: "#ffb86c", red: "#ff5555", cyan: "#8be9fd",
};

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
  display: flex; justify-content: space-between; align-items: baseline;
  margin: 10px 0 4px; color: ${C.purple}; font-weight: 600;
  letter-spacing: 0.08em; text-transform: uppercase; font-size: 10.5px;
`;
const row = css`display: flex; justify-content: space-between; gap: 8px; white-space: nowrap;`;
const dim = css`color: ${C.dim};`;
const pill = (color) => css`
  display: inline-block; padding: 0 6px; margin: 2px 4px 0 0; border-radius: 6px;
  border: 1px solid ${color}; color: ${color}; font-size: 10.5px;
`;

const ago = (t) => {
  if (!t) return "never";
  const s = Date.now() / 1000 - t;
  if (s < 3600) return `${Math.max(1, Math.round(s / 60))}m ago`;
  if (s < 86400 * 2) return `${Math.round(s / 3600)}h ago`;
  return `${Math.round(s / 86400)}d ago`;
};
const Dot = ({ color }) => <span style={{ color, marginRight: 6 }}>●</span>;

const Repos = ({ repos }) => {
  const dirty = repos.filter((r) => r.error || r.modified || r.untracked || r.ahead);
  const clean = repos.length - dirty.length;
  return (
    <div>
      <div className={h}>
        <span>repos</span>
        <span className={dim}>{clean}/{repos.length} clean</span>
      </div>
      {dirty.length === 0 && <div style={{ color: C.green }}>all committed and pushed</div>}
      {dirty.map((r) => (
        <div className={row} key={r.path}
             onClick={() => run(`open -a kitty "${r.path.replace("~", "$HOME")}"`)}
             style={{ cursor: "pointer" }}>
          <span>
            <Dot color={r.error ? C.red : r.ahead ? C.orange : C.yellow} />
            {r.name}
          </span>
          <span className={dim}>
            {r.error ? "git error" : [
              r.modified && `${r.modified}M`,
              r.untracked && `${r.untracked}?`,
              r.ahead && <span style={{ color: C.orange }}>↑{r.ahead}</span>,
            ].filter(Boolean).reduce((a, b) => [a, " ", b])}
          </span>
        </div>
      ))}
    </div>
  );
};

const Mods = ({ mods }) => {
  const ok = mods.filter((m) => m.ok).length;
  return (
    <div>
      <div className={h}>
        <span>mod-claude</span>
        <span style={{ color: ok === mods.length ? C.green : C.red }}>{ok}/{mods.length}</span>
      </div>
      <div>{mods.map((m) => <span key={m.name} className={pill(m.ok ? C.green : C.red)}>{m.name}</span>)}</div>
    </div>
  );
};

const Vault = ({ v }) => {
  if (!v.present) return <div><div className={h}><span>vault</span></div><span style={{ color: C.red }}>not found</span></div>;
  const stale = Date.now() / 1000 - v.lastCommit > 36 * 3600;
  const bad = !v.jobLoaded || v.ahead > 0 || stale;
  return (
    <div>
      <div className={h}>
        <span>obsidian vault</span>
        <span style={{ color: bad ? C.orange : C.green }}>{bad ? "check" : "synced"}</span>
      </div>
      <div className={row}><span className={dim}>last commit</span><span style={{ color: stale ? C.orange : C.fg }}>{ago(v.lastCommit)}</span></div>
      <div className={row}><span className={dim}>unsaved · unpushed</span><span>{v.dirty} · {v.ahead}</span></div>
      <div className={row}><span className={dim}>sync job</span><span style={{ color: v.jobLoaded ? C.green : C.red }}>{v.jobLoaded ? "loaded" : "not loaded"} · {ago(v.lastSyncLog)}</span></div>
    </div>
  );
};

const Restore = ({ r }) => {
  const done = r.total - r.missing.length;
  const pct = r.total ? Math.round((100 * done) / r.total) : 0;
  return (
    <div>
      <div className={h}>
        <span>restore</span>
        <span className={dim}>{done}/{r.total} · checked {ago(r.checked)}</span>
      </div>
      <div style={{ height: 5, borderRadius: 3, background: C.line, overflow: "hidden" }}>
        <div style={{ width: `${pct}%`, height: "100%", background: pct === 100 ? C.green : C.purple }} />
      </div>
      {r.missing.length > 0 && (
        <div className={dim} style={{ marginTop: 4, whiteSpace: "normal" }}>
          missing: {r.missing.map((m) => m.label).join(", ")}
        </div>
      )}
    </div>
  );
};

export const render = ({ output, error }) => {
  let d;
  try { d = JSON.parse(output); } catch (e) { d = null; }
  if (error || !d) {
    return <div style={{ color: C.red }}>rice-status failed: {String(error || "no output")}</div>;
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
      <Mods mods={d.mods} />
      <Vault v={d.vault} />
      <Restore r={d.restore} />
    </div>
  );
};
