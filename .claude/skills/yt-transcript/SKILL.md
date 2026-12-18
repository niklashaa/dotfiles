---
name: yt-transcript
description: Fetch YouTube video transcripts via the locally-installed `youtube_transcript_api` CLI. Use when the user provides a YouTube URL or video ID and asks for the transcript, captions, subtitles, or to summarize/analyze the spoken content of a video.
---

# YouTube Transcript

Use the `youtube_transcript_api` CLI (on PATH; install with `uv tool install youtube-transcript-api`) to fetch transcripts.

## Extract the video ID

Given a YouTube URL, extract the 11-char ID:
- `https://www.youtube.com/watch?v=VIDEO_ID` → `VIDEO_ID`
- `https://youtu.be/VIDEO_ID` → `VIDEO_ID`
- `https://www.youtube.com/shorts/VIDEO_ID` → `VIDEO_ID`

## Fetch transcript

Default to plain text, English-then-German fallback:

```bash
youtube_transcript_api --format text --languages en de -- VIDEO_ID
```

Other formats: `json`, `pretty`, `text`, `webvtt`, `srt`. Use `json` if the user wants timestamps for programmatic use, `srt`/`webvtt` for subtitle files, `text` otherwise.

## List available languages

When the default fetch fails or the user wants a specific language:

```bash
youtube_transcript_api --list-transcripts -- VIDEO_ID
```

## Translate

```bash
youtube_transcript_api --format text --translate en -- VIDEO_ID
```

## Fallback: yt-dlp when YouTube IP-blocks the API

`youtube_transcript_api` scrapes an unofficial endpoint and increasingly gets
refused with a wall of text about **"YouTube is blocking requests from your IP"**.
This is not a rate limit that waiting fixes, and it happens on the normal home
connection too — retrying unsandboxed changes nothing. Go straight to `yt-dlp`,
which authenticates with the logged-in browser session and solves YouTube's JS
challenge:

```bash
cd <scratchpad> && yt-dlp --cookies-from-browser chrome \
  --skip-download --write-auto-subs --write-subs \
  --sub-langs "en.*,de.*" --sub-format vtt -o "vid.%(ext)s" -- VIDEO_ID
```

Reading Chrome's cookie DB needs `dangerouslyDisableSandbox: true`.

That writes `vid.<lang>.vtt`. Flatten it to prose with the bundled helper —
auto-captions repeat every line across cues, so raw VTT is ~3x too long:

```bash
python3 ~/.claude/skills/yt-transcript/vtt2txt.py vid.en.vtt > transcript.txt
```

Prefer the manually-authored track (`vid.en.vtt`) over `vid.en-orig.vtt` when
both exist. For title/channel/duration:

```bash
yt-dlp --cookies-from-browser chrome --skip-download \
  --print "%(title)s | %(channel)s | %(duration_string)s" -- VIDEO_ID
```

Note that auto-captions mangle proper nouns (e.g. "Omarchy" → "Amarchi",
"ricing" → "rising") — infer the intended term from context rather than
repeating the garble.

## Notes

- Pipe output to a file (`> transcript.txt`) for long videos rather than dumping to the terminal.
- For multiple videos, pass several IDs in one call.
- If the command fails with "no transcript available", run `--list-transcripts` to see what languages exist.
- Paid workarounds exist but Google sells none of them: `captions.download` in the
  official Data API only works for videos you own. The library supports residential
  proxies (`--webshare-proxy-username/--webshare-proxy-password`, `--http-proxy`) if
  the `yt-dlp` route ever stops working.
