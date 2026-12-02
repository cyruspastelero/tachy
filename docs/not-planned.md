# What Tachy Won't Do

Some requests get a "no" on purpose. This page lists those choices, so you know what to expect
before you ask.

Most items here came from real requests.

## Why we say no

**Tachy is not a copy of another launcher.** We don't add a feature only because another app has
it. If another app already does what you need, it may be the better app for you, and that's fine.

**Simple, light and fast comes first.** Each new option makes the app heavier and harder to keep
working. So we keep fewer settings and fewer special cases.

**A little extra effort is on purpose.** Some things take one or two more key presses than in other
launchers. We accept that to keep the app simple.

**Your data stays on your Mac.** We avoid network requests that aren't needed.

---

## Mac and languages

- **Older macOS (Sonoma, Sequoia).** Tachy needs macOS 26 or later. Support for old versions made
  the app slower on new Macs.
- **Windows or Linux.** Tachy is Mac only. It uses Apple tools that don't run on other systems.
- **More app languages.** Tachy comes in English plus eight languages. That list is final for now. We may add one more
  language later, but not soon.

## Typing in other languages

- **Input methods (IME) such as Chinese, Japanese or Wubi.** Basic typing works. But each
  input-method fix broke something for other people, so **we no longer fix input-method bugs.**
  That covers arrow keys or Escape while you compose, text that goes to a bar at the bottom of the
  screen, lag right after opening, and snippets leaving part
  of the keyword behind. New input-method reports are closed as not planned.
- **More cases for Chinese app names.** Tachy finds an app by its Chinese name, and matches
  pinyin too. It works when your Mac uses Simplified or Traditional Chinese with any region, for
  example Simplified Chinese with the US or Hong Kong region. If an app has no name in your
  language, Tachy uses its English name. **That is every case we support, and we won't add
  more.** New reports about Chinese app names are closed as not planned.
  **⚠️ If these cases keep breaking, we may remove translated app names and show English names
  only.** **Instead:** add the Chinese name as an alias in Settings → Applications.
- **Keyboard layouts other than US QWERTY.** Paste and snippets press keys by their position
  on a US keyboard. On Colemak, Dvorak and similar layouts this can trigger the wrong shortcut.
  Shortcuts also don't match by layout.
- **App names in another language.** App names follow your Mac's language. **Instead:** set your
  Mac to English if you want English names.

## Launcher and search

- **Search history.** There is no list of past searches, and ↑ won't bring one back. The launcher
  already learns what you open and moves it higher.
- **⌘1–⌘9 to open any result.** Number shortcuts work only on Favorites in the launcher and on
  pinned items in Clipboard History.
- **Space to act like Tab or Enter.** Space always types a space. After an alias, press **Tab** to
  fill in its inputs.
- **Vim keys (j/k).** **Instead:** use Ctrl-N and Ctrl-P.
- **⌘↑ and ⌘↓ to jump between sections.**
- **Click once to select, double-click to open.**
- **Paste something to act on it**, like JSON to open a viewer or a file path to open Finder.
- **"!" to run shell commands.**
- **Keep the palette open after a command shows a message.**
- **Jump from the launcher to an app's shortcut setting.** Go through Settings.
- **Act on selected text or files from anywhere (LaunchBar's Instant Send).**
- **Apps inside Parallels Desktop.**
- **Small palette quirks we keep:** dragging an app out makes a Desktop alias, a dragged palette can
  move off centre when the screen resolution changes, and very fast drags can stutter a little.

## Clipboard History

- **Encryption.** History is not encrypted. It never leaves your Mac, and encryption would slow it
  down. **Instead:** add sensitive apps to the block list.
- **⚠️ Copies from menu-bar helpers, like the Passwords menu.** The block list covers normal app
  windows only. Catching menu-bar helpers needs private Apple tools, so **those copies still land in
  your history.** Delete them by hand if you need to.
- **A large ⌘Y Quick Look preview.** The preview pane already shows the selected item.
- **Open images in Preview.** **Instead:** use Show in Finder.
- **Link previews or website icons.**
- **Keep a pasted item where it was.** A pasted item always moves to the top.
- **Copy without closing Tachy.**
- **A global shortcut for paste as plain text.** It lives inside Clipboard History (⌃⌘↵).
- **Fuzzy search.**
- **Type "img" to filter.** **Instead:** press ⌘P to filter by type.
- **Merge duplicate entries.**
- **Turn an entry into a snippet with ⌘S.**
- **Block chosen extensions.**
- **A separate screenshot browser.** **Instead:** filter history by images and search the text in
  them.

## Snippets

- **Put a snippet on the clipboard instead of typing it.**
- **Pin snippets.**
- **Sort snippets by last used.**

## Calculator

- **A normal space as a thousands separator** (like `1 000 000`). A space already has a job: `1hr 30`
  and `5 feet 3 inches` must keep working. Commas and dots follow your region under Settings →
  General → Calculator → Number format.
- **`_` as a number separator** (like `1_000`).
- **Calculate the text you selected.** Each feature stays separate.

## AI

- **Send your selected text or file to AI on its own.** macOS often won't share the selection.
- **Send prompts with ⌘↵.**
- **Different default models for Quick AI and AI Chat.** They are one feature with two sizes.
- **Open and close Quick AI with the main shortcut.** **Instead:** give Quick AI its own shortcut.
- **Command-line AI tools.** Tachy talks only to an HTTP endpoint you configure.
- **Voice control, screen reading, or AI command suggestions.** Tachy won't become a Siri-style
  assistant.
- **AI-powered "smart" search.** Search stays fast and on-device.
- **Quick Action results inside the palette, or a preview that stays open.** **Instead:** copy the
  result with its copy button.
- **A proxy setting.**

## Settings and looks

- **A theme editor or a custom font.**
- **Show ⌃⌥⇧⌘ as one ◆ symbol.**
- **Interface Size for the Settings window.** It sizes the palette only.
- **A switch to hide every item.** You can already turn almost every feature off.
- **Filter apps by shortcut, a "?" jump to settings, or no sidebar headings.**

## Hotkeys

- **Turn a shortcut off in chosen apps.**
- **One hotkey that cycles through several apps.**
- **Shortcut sequences (press one key, then another).**

## Other features we won't add

- **Quit apps on their own, or "quit all except".** Everything stays manual.
- **A timer, focus sessions, a flight tracker or confetti.**
- **Brightness and volume for external monitors.**
- **Fix accidental capitals as you type.**
- **Type into Translate with auto direction.**

## Things macOS or other apps won't let us do

- **Use the Spotlight shortcut.** macOS won't give a shortcut Spotlight owns to another app.
  **Instead:** turn off Spotlight's shortcut in System Settings first.
- **Read selected text in every app.** Many apps and websites don't share it.
- **Another app's Quick Look plugin takes your keys** (like Obsidian's).
- **Duplicate images with Clop running.**

## Not now, but maybe later

These are on hold, not ruled out.

- **Contacts search.**
- **Open files in a Finder replacement.**
- **Keep any window on top.**

---

## Before you open a request

1. Check this page first.
2. Ask yourself: does it keep Tachy simple, light and fast?
3. If another app already does it well, it may suit you better.
4. Want it anyway? Fork Tachy and make it yours.

Thank you for your ideas and your understanding.
