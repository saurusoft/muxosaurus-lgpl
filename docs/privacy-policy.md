# Muxosaurus Privacy Policy

**Last updated:** December 23, 2026

Muxosaurus is a macOS video conversion and metadata management app developed by Saurusoft. Your privacy is important to us. This policy explains what Muxosaurus does with your files, what it sends over the internet, and to whom.

## What Saurusoft Receives

Nothing. Muxosaurus does **not**:

- Send any data to Saurusoft
- Use analytics, crash reporting, or telemetry services
- Track your usage or behavior
- Use advertising identifiers
- Check for updates or licenses over the internet
- Require a Saurusoft account

## Local Processing

All video conversion, file management, and metadata embedding happens **entirely on your Mac**. Muxosaurus never uploads your video files or any part of them.

## Third-Party Metadata Services

To find the title, description, artwork and subtitles for a video, Muxosaurus asks the services below. Each request goes straight from your Mac to that service over HTTPS. Like any internet request, it also shows the service your IP address.

### When requests are sent

- **When a file is added**, if "Look up metadata automatically" is on in Settings (it is on by default). This includes files a watch folder adds by itself while you are away from your Mac. Turn the setting off and nothing is looked up until you ask.
- **When you ask**: Find Info, Try Again, or a search in the editor.
- **Artwork** is downloaded from the address the service gave, when a matched file is shown in the list or the editor and again when the file is converted.

### What is sent

- **TheTVDB** (Movies and TV Shows): Muxosaurus's own TheTVDB key, to sign in. If you entered a TheTVDB key of your own in Settings, that key and your subscriber PIN are used instead. Then the title worked out from the file's name (or the text you typed in a search), the year for a Movie, the season number for a TV Show, the language you chose for metadata, and the ID of a Movie or show TheTVDB returned earlier. If you turn on "Search by folder name if filename lookup fails" (off by default), the folder's name may be sent as the title. If you paste a link or an ID into the editor, that ID is sent.
- **IMVDb** (Music Videos only): the artist and song worked out from the file's name, or the file's name without its extension when the two can't be told apart. Muxosaurus uses its own IMVDb key for this; you do not need one.
- **OpenSubtitles** (only if you turn on "Search OpenSubtitles for available subtitles" and enter your OpenSubtitles details; it is off by default): your OpenSubtitles API key, user name and password, to sign in. Then the languages you want, the title and year or the Movie or show's ID, and the season and episode numbers. For a Music Video, the file's name without its extension. When you pick a subtitle, its ID is sent and the subtitle file is downloaded.

### What is never sent

- The contents of your video files, or any part of them
- A fingerprint (hash) or the size of your files
- The full path of a file, or the names of your folders (other than the folder-name search above, when you turn it on)
- Any identifier for your Mac

### What is kept on your Mac

Answers from these services (metadata, artwork addresses, subtitles) are kept in the app's own folder for up to 60 days, so the same question is not asked twice. You can clear them in Settings → Maintenance.

Each of these services has its own privacy policy:

- TheTVDB: [https://thetvdb.com/privacy-policy](https://thetvdb.com/privacy-policy)
- IMVDb: [https://imvdb.com/about/privacy](https://imvdb.com/about/privacy)
- OpenSubtitles: [https://www.opensubtitles.com/en/privacy](https://www.opensubtitles.com/en/privacy)

## API Keys and Logins

Muxosaurus comes with its own TheTVDB key, so you need none. If you prefer, you can enter a TheTVDB key of your own, with its subscriber PIN, in Settings. OpenSubtitles needs details that you get from OpenSubtitles yourself: an API key, a user name and a password. What you enter is stored **locally on your Mac** in the app's preferences. Each is sent only to the service it belongs to, and never to Saurusoft. They are left out of a settings file you export.

## QueueView

QueueView is off unless you turn it on. While it is on and Muxosaurus is open, the app serves a small web page on your home network that shows your queue: the names of the files being converted, their progress and sizes, and your Mac's name, with a button to pause or resume. It answers only devices on your own network that have its address, which includes a secret part you can replace at any time. It uses plain HTTP inside your network and does not answer devices outside it.

## Shortcuts

If you choose a shortcut to run when a conversion finishes, Muxosaurus hands that shortcut the finished file. What the shortcut does with it is up to the shortcut.

## Logs

Muxosaurus keeps logs of its work on your Mac, in the app's own folder, so that a problem can be diagnosed. They hold file and folder names, what each file contains, the titles looked up, and the conversion's commands and messages. The app removes old logs by itself. Logs never leave your Mac unless you choose to send them to someone. You can save them as one file from the Help menu, together with a summary of your Mac and your settings (never your keys or passwords), to send to someone; that file leaves your Mac only if you send it.

## File Access

Muxosaurus reads the files and folders you select or drag into the app, and the folders you choose as output folders or watch folders. A watch folder is read by the app itself whenever new files appear in it. File access permissions are managed through macOS security-scoped bookmarks within the app sandbox.

## Changes to This Policy

If we update this policy, the revised version will be posted here with an updated date.

## Contact

If you have questions about this privacy policy, contact us at: **alockbox@gmail.com**

---

*Muxosaurus is made by Saurusoft.*
