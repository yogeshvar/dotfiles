---
name: shorts-pipeline
description: Build, upload, schedule and track the Simple Ah Bro YouTube Shorts, Instagram Reels and TikTok posts, and research SEO. Use when asked to publish a Short, check channel stats, run the dashboard, or make the next Short in /Users/mags/Work/Projects/YouTube/shorts. Works in any harness (OpenCode, Grok, Claude Code) with any model.
---

# Shorts pipeline (Simple Ah Bro)

Repo: `/Users/mags/Work/Projects/YouTube/shorts` (on another machine: wherever it is cloned; `AGENTS.md` and `SETUP.md` at the repo root are the source of truth).
Plain Node/Python scripts — no harness-specific machinery. Run every command from the repo root.

**Node:** use `node` from PATH when it is Node 22+. On the original Mac the shell's `node` is a broken nvm wrapper; use `/Users/mags/.nvm/versions/node/v24.22.0/bin/node` (put its folder on PATH).
**First time on a machine:** `bash scripts/setup-vm.sh`, then `SETUP.md` for platform sign-in.

## Stick Figure CS (series "cs") — the main line from 2026-12-28

The channel is now mainly educational: one CS / AI / programming concept per Short, in the Lemo-Opuscar stick-explainer look. Skits, poems, clips and Claude Code are paused (skits 150-179 finish their schedule on Dec 27).
- **Format:** say the technical term in the first sentence ("This is called triangle closing."); show how real apps do it as numbered steps (on-screen chips); end on a visual callback. **No "The lesson:" line.** Under 50 s, English, one ElevenLabs take.
- **Sources first:** open the pages and quote them in `facts/NNN.md` before voicing; cut any claim you can't quote.
- **Anonymous:** never mention where ideas come from (no school, course, repo or name).
- **Make one:** `node scripts/new-short.mjs NNN cs slug "Title"` (also copies `lemo/_template/` to `lemo/NNN-slug/`) → write narration in `scripts/NNN.json` → `lint-script.mjs NNN` → `tts.mjs NNN` → edit `lemo/NNN-slug/film.js` (TERM, STEPS, drawScene, events; reference: `lemo/183-people-you-may-know/`) → stills with `~/lemo-opuscar/core/render/still.mjs` → `sh lemo/NNN-slug/build.sh` (writes `out/NNN-slug.mp4` and `out/NNN-en.srt`).
- **Schedule:** one a day, 12 pm EST, private with `--publish-at`; calendar in `pipeline/ideas/cs-backlog.md`, times in `pipeline/yt-schedule-series.json`.

## Commands (`node scripts/pipeline.mjs <command>`)

| Command | What it does |
|---|---|
| `status` | Per Short: built, length, loudness, YouTube state, checklist. Needs no sign-in. |
| `platforms` | Config (`pipeline/platforms.json`) + which platforms are signed in. No secrets printed. |
| `build NN` | Lint script, voice (ElevenLabs, cached), build, check, render, English `.srt`, loudness check. Spends ElevenLabs characters only for changed text. |
| `new NN SERIES slug "Title"` | Scaffold script, facts and metadata from `pipeline/series.json`. |
| `publish NN [--dry-run]` | YouTube upload, **private** by default, with captions, playlist, synthetic flag. Safe to re-run. |
| `publish NN --publish-at ISO` | Scheduled YouTube release (server-side; fires even when this machine is off). |
| `publish NN --set public\|private` | Change an uploaded video. Public only with the user's clear yes. |
| `post NN --to yt,ig,tt [--at ISO] [--dry-run] [--yes]` | Cross-post one Short. `--at` schedules YouTube only; ig/tt need `--yes` and go live immediately. |
| `post-due [--status\|--dry-run]` | **The schedule runner.** Drains every enabled IG/TikTok queue, one post per queue per run, respecting each queue's minimum gap. Trigger from cron, Grok, or any agent. YouTube needs no runner. |
| `auth [--paste]` | One-time YouTube sign-in. Prints a link; the user opens it in the channel's own Chrome profile. `--paste` = headless VM: user opens the link on any device and pastes the redirect URL back. |
| `ig-auth` | One-time Instagram sign-in (hidden token paste; needs a TTY). Meta dashboard system-user token. |
| `ig-publish NN --dry-run\|--yes` | Post a Reel (live immediately). Serves only that MP4 through a temporary `cloudflared` quick tunnel while posting. Refuses duplicates. |
| `ig-next [--status\|--dry-run] [--queue NAME]` | Post the next queued Reel (one per run, minimum gap). |
| `ig-stats` | Reel metrics into `pipeline/stats.json`. |
| `tiktok-auth [--paste]` | One-time TikTok sign-in (OAuth; `--paste` for headless). Needs `tiktok-client.json` first — see SETUP.md §5. |
| `tiktok-publish NN --dry-run\|--yes [--inbox] [--privacy LEVEL]` | Direct post (FILE_UPLOAD from this machine, no tunnel; `is_aigc` true; default `SELF_ONLY`) or `--inbox` (user finishes in the TikTok app). Unaudited app = private account + SELF_ONLY only. |
| `tiktok-next [--status\|--dry-run] [--queue NAME]` | Post the next queued TikTok, same pattern as `ig-next`. |
| `stats` | YouTube views/retention (+ Instagram when connected) into `pipeline/stats.json`. |
| `seo "topic"` | Top Shorts on a topic via the official API (100 searches/day). |
| `report NN` | SEO report for one Short -> `pipeline/reports/NN-seo.md`. |
| `ideas SERIES` / `weekly` | Topic ideas; weekly summary (run `stats` first). |
| `watch list\|add\|remove\|suggest\|pull` | Reference channels (public data, patterns only, never copy titles). |
| `clip URL[@permission\|@commentary] ...` | Most-replayed moments, rights-gated report + cuts in `clips-work/<id>/` (see Clips). |
| `clip-short NN VIDEOID [CLIP]` | Vertical clip Short from a cut section (see Clips). |
| `kit` | `out/upload-kit/` for manual/browser upload when the API upload limit blocks us. |
| `delete NN --yes` | Delete one of our PRIVATE YouTube uploads (files kept). |
| `archive [--apply\|--delete-old]` | Merge non-pipeline playlists into one private Archive; backup first; never deletes videos. |
| `dashboard` | Local page at http://127.0.0.1:4310 (localhost only). |

## Configuration

- `pipeline/platforms.json` — enabled platforms, queue lists, privacy defaults, post gaps. Edit this, not the scripts.
- Queues: `pipeline/ig-queue[-NAME].json`, `pipeline/tiktok-queue[-NAME].json` (`{ "queue": ["76","77"], "minHoursBetweenPosts": 7 }`).
- Secrets: `~/.config/shorts-pipeline/` (or `$SHORTS_PIPELINE_DIR`) + `.env`. Never print, never commit.
- Scheduling: YouTube `publishAt` is server-side. IG/TikTok = queues + `post-due` on cron or any trigger.
  Example cron: `0 17,21 * * * cd /path/to/shorts && node scripts/post-due.mjs >> pipeline/post-due-cron.log 2>&1`.
- **Post from one machine only** — two machines reading the same queues double-post.

## Voice
`scripts/NN.json` with `"voice": {"mode": "take"}` voices the whole narration in one ElevenLabs request (consistent tone; `--stability 0.5` for Natural). English only for the Claude Code series, one take, no Tamil words.

## Poems (series "poems")
Whole Japanese poem first (Haruki, `ELEVENLABS_JP_VOICE_ID`, from `poem.kana`), then the whole English take; stacked JP/EN lines; romaji captions during the Japanese; AI music from `music/` mixed under the voice. Verify every poem text in two sources; keep `facts/NN.md`. Japanese font: Hiragino on the Mac, Noto Sans JP elsewhere (setup-vm.sh downloads it; gen-poems picks whichever exists).

## Clips (series "clips")
1. `.venv-clip/bin/python scripts/clip-hot.py URL [URL@permission|URL@commentary ...] [--max N] [--study] [--at S-E] [--len 45]` — Data API licence check, yt-dlp heatmap peaks → 20-45 s windows, report + cuts.
2. `node scripts/clip-short.mjs NN VIDEOID [CLIP] [--layout auto|blur|crop] [--title ..] [--hook ..]` — 1080x1920 background, clip sound at −14 LUFS, caption words from the clip's subtitles, credit overlay, build/check/render/SRT.
3. Commentary: `--commentary --intro ".." --outro ".."` adds our stick-figure voice-over; `syntheticMedia` then true.
- **Rights gate:** Creative Commons → allowed with credit (screen + description + pinned comment). Standard licence → timestamp report only unless `@permission` (written proof kept) or `@commentary` (≤15 s, Content ID can still claim). Never upload a clip without the user's yes.
- FFmpeg here has no libass; captions always go through HyperFrames. `scripts/hf` uses the Claude plugin launcher when present, else the pinned npm CLI (`hyperframes@0.8.214`) — works on any machine.

## Rules (every model, every harness)
- Ask the user before any upload and before making anything public. Default is private. `--yes` posts (ig/tt) need the user's clear yes.
- Never print or log `~/.config/shorts-pipeline/*` or `.env`. Never put them in git.
- The user types passwords and verification codes and clicks consents. Do not open sign-in links in the user's main browser profile.
- Metadata lives in `pipeline/meta/NN.json` (title < 60 chars, first description line < 125). Edit that, not the platform.
- Pinned comments cannot be set by the YouTube API; give the user the text from `pinnedComment`.
- TikTok: unaudited app = SELF_ONLY to a private account; do not bypass the audit; `is_aigc` stays true. See SETUP.md §5 for the honest options.
- Report API errors exactly as printed. Do not work around quota, verification or audit screens.
- New Short: `scripts/NN.json` (plain words, ends "The lesson: ..."), lint, scenes in `src/NN/`, facts in `facts/NN.md`, `build NN`, then `pipeline/meta/NN.json`. Inspect rendered frames before calling a build done.