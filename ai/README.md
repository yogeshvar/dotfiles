# Shared Mac workspace

Run `herdr` to start the team. Claude, Codex, Grok A and Grok B are enabled by default. There is no expiration timer. A new CLI session picks up changes to its instructions.

| Command | Use |
| --- | --- |
| `ai status` | List open handoffs, usage and recent Hub jobs |
| `ai resume` | Read the newest open handoff for this repo |
| `ai resume dotfiles` | Read another project's handoff |
| `ai doctor` | Check local commands, rules, skills and vault paths |
| `ai sync` | Apply CORE.md and link portable skills without changing provider-specific rules |
| `ai grok-b` | Check whether B is enabled |
| `ai grok-b off` | Skip B on future launches and hold pending B jobs |
| `ai grok-b on` | Restore B for future launches and allow queued B jobs at the next dispatch |

The switch is local to this Mac. Off creates `~/.config/ai-team/grok-b.disabled`. A fresh Mac defaults to on. Recreate the Herdr team after saving work to see a different layout. Restart long-lived Hub processes after installing the queue change. Running work is left alone. The switch controls the named worker, not billing or the underlying login. Verify the worker's account before retiring a subscription.

Ask your current agent to leave a handoff before switching. Open AI/Team.md in Obsidian for the dashboard. The widget shows the number of open checkpoints without displaying note contents. The nightly chat archive can lag. Check the branch, changed files and tests before resuming.
