# Playback, Subtitle & Download Integration

1. **Negotiate Capabilities**: Call `client.negotiatePlayback(item: item, sources: sources, capabilities: capabilities)` to select a compatible `MediaSource`.
2. **Forward Required Headers**: Pass `source.headersRequired` and `subtitle.headersRequired` to your platform player (`Media3`, `video_player`, `HTML5/MSE`, or `mpv`).
3. **Subtitles & Downloads**: Render `source.subtitles` (`vtt`, `srt`, `ass`, `ssa`, `ttml`), and only enable downloads when `item.downloadAvailability == 'authorized'` and `source.canDownload == true` using `FileNameSanitizer.sanitize()`.
