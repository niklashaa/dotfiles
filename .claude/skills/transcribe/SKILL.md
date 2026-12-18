---
name: transcribe
description: Transcribe any audio/video file — voice notes, WhatsApp .ogg/.opus messages, meeting recordings — and optionally turn it into notes (summary, decisions, action items, open questions). Use whenever the user asks to transcribe a file, pastes a `file://` URL to a media file, asks "what does this say", or asks to summarize a recording or "my last recording". Recordings made with `meet` land in ~/Recordings; others typically in ~/Downloads. Transcription runs via the local `transcribe` tool (AssemblyAI).
---

# Transcribe a recording

This skill turns a recording into a transcript, and then into actionable notes **if the user asked for more than the transcript**. It reuses the existing `transcribe` CLI at `~/.local/bin/transcribe` — do **not** reimplement transcription, and do not go looking for whisper/ffmpeg.

## 1. Pick the target file

- If the user named a file or path, use that. A `file:///Users/...` URL is a path — strip the `file://` prefix and percent-decode it (`%20` → space). Quote the path; these filenames contain spaces.
- Otherwise default to the **newest** audio/video file in `~/Recordings` (where `meet` writes), falling back to `~/Downloads` for recordings that came from elsewhere:
  ```
  ls -t ~/Recordings/*.{m4a,mp3,wav,ogg,opus,mp4,mov} 2>/dev/null | head -1
  ls -t ~/Downloads/*.{m4a,mp3,wav,ogg,opus,mp4,mov} 2>/dev/null | head -1
  ```
- Confirm the choice in one line before spending an API call (e.g. "Transcribing `meeting.m4a` — go?") **unless** they clearly asked for "the last one" already, or already gave you an exact path.

## 2. Get the transcript (avoid re-paying)

- A transcript already exists if there's a `.txt`/`.json` next to the file **newer than** the recording. If so, read the existing `.txt` instead of re-transcribing.
- Otherwise run the shared engine:
  ```
  transcribe "<path-to-file>"                 # writes <file>.txt next to it (--json also keeps the raw .json)
  transcribe "<path-to-file>" "<dir-or-out>"  # optional: choose where the transcript goes
  transcribe --multichannel "<path-to-file>"  # for meet output (see below)
  ```
- Use `--multichannel` **only** for recordings made with `meet` (mic on the left channel, system audio on the right). That splits them exactly into **"You"** vs **"Them"**. For anything else (downloads, exports, voice memos), omit it and let diarization label speakers.
  It writes a diarized `<name>.txt` (labeled "Speaker A/B/…", chronological); `--json` also keeps the raw `<name>.json`. It reads the AssemblyAI key itself (`service=assemblyai` in the macOS Keychain, or on Linux the GNOME Keyring via `secret-tool`); no key handling needed here.
- The CLI **always** writes a file. Pass the second argument to control where:
  - user named a destination → use it;
  - user said "don't create a file" / "just show me the output" → write into the session scratchpad, then print the text in the reply;
  - otherwise → omit it and let the transcript land next to the recording.
- If it fails, surface the exact error — don't retry blindly.

## 3. Read and analyze — only if asked

Match the output to the ask. "Transcribe this" / "what does this say" → print the transcript verbatim and **stop**; no summary, no action items, no offers. Only continue to notes when the user asked to summarize, wanted notes, or the recording is a long meeting where a wall of text is useless on its own.

When notes are wanted, read the `.txt` and produce them in the **language of the recording** (German meeting → German notes):

- **Summary** — 3–6 bullets of what was discussed.
- **Decisions** — what was actually agreed.
- **Action items** — as a checklist: owner → task → due date (if stated). Use the "Speaker A/B" labels when a name isn't spoken; map a label to a real name if the conversation makes it clear.
- **Open questions / follow-ups** — anything unresolved.

Keep it tight and skimmable. Quote a line from the transcript only when the exact wording matters (e.g. a commitment or number).

## 4. Offer next steps

After the notes, offer (don't auto-do): draft a follow-up email, add action items to a task list, or save the notes to a file. Only send/save anything on explicit confirmation.

## Notes

- Speaker labels come from diarization (distinct voices), not fixed channels — so "Speaker A" is whoever spoke first, not a specific person. Infer real names from context where possible. With `--multichannel` the labels are instead the exact "You" (your mic) and "Them" (everyone on the call).
- To *make* a recording, Niklas runs `meet` on the Mac only (source + build: `~/.local/src/meet.swift`) — it captures mic + system audio with no virtual audio driver and writes to `~/Recordings` by default.
- `transcribe` accepts audio and video files (it uploads the file as-is to AssemblyAI) — including WhatsApp `.ogg`/`.opus` voice notes. No local conversion needed.
- It auto-detects the language, so German voice notes need no flag.
- The file goes to AssemblyAI's cloud. Mention that once when transcribing something that wasn't obviously meant for it; don't ask permission every time.
- Never upload or move the recording anywhere except through `transcribe`.
