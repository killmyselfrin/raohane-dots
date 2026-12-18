# Valora data flows

This review covers first-party shell code and helpers. It does not certify
the compositor, installed packages, external programs or user commands.

| Feature | Data and destination |
| --- | --- |
| Weather | When configured, Open-Meteo receives the city for geocoding and coordinates for forecasts. |
| Lyrics | Online lookups send track metadata, including artist and title, to LRCLIB. |
| Media art | A remote MPRIS artwork URL may contact the host supplied by the player. That host sees the request and IP address. |
| Screen translation | Tesseract performs OCR locally. The translation provider used by translate-shell receives the recognized text. Avoid selecting secrets. |
| Region search | Valora copies the selected image to the clipboard and opens Google Lens. Uploading or pasting the image is a separate browser action. Clipboard managers can retain it. |
| Installation and updates | GitHub serves the source and version information. Package managers contact their configured repositories. |

Ordinary notifications, including message bodies, can persist in
`$XDG_CONFIG_HOME/valora/notifications.json` (normally under `~/.config`).
Clear the notification list before sharing a profile. Transient notifications
are excluded from new history writes. Existing backups may retain older data.
The lock dashboard can show the profile, weather location, notifying app names
and track metadata. It omits notification bodies.

Wi-Fi credentials go to nmcli over standard input when a password is entered.
NetworkManager may save credentials according to its connection settings.
Do not share config, clipboard databases, screenshots or logs without checking
for personal information. See [security reporting](../.github/SECURITY.md).

Use the private lock layout to hide identifying details on the lock dashboard.
Clipboard search excludes some common token formats, private key headers and
short numeric codes. This is a display filter. It cannot recognize every secret
or prevent an external clipboard manager from recording it. If installed,
CAVA reads the local PulseAudio output monitor for fullscreen lyrics. It
runs only during playback while visual motion is enabled and Valora is unlocked.
