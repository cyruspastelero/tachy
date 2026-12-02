# What Tachy Won't Do

Some requests get a "no" on purpose. This page lists those choices, so you know what to expect
before you ask.

Every item here comes from a real request on GitHub. The number after each item links to the full
discussion.

## Why we say no

**Tachy is not a copy of another launcher.** We don't add a feature only because another app has
it. If another app already does what you need, it may be the better app for you, and that's fine.

**Simple, light and fast comes first.** Each new option makes the app heavier and harder to keep
working. So we keep fewer settings and fewer special cases.

**A little extra effort is on purpose.** Some things take one or two more key presses than in other
launchers. We accept that to keep the app simple.

**Your data stays on your Mac.** We avoid network requests that aren't needed.

---

## Mac, languages and updates

- **Older macOS (Sonoma, Sequoia).** Tachy needs macOS 26 or later. Support for old versions made
  the app slower on new Macs. Old builds stay in past releases. The last Sequoia build is 0.9.7.
  ([#1611](https://github.com/cyruspastelero/tachy/issues/1611), [#517](https://github.com/cyruspastelero/tachy/issues/517))
- **Windows or Linux.** Tachy is Mac only. It uses Apple tools that don't run on other systems.
  ([#637](https://github.com/cyruspastelero/tachy/issues/637), [#720](https://github.com/cyruspastelero/tachy/issues/720))
- **More app languages.** Tachy comes in English plus eight languages. That list is final for now. We may add one more
  language later, but not soon.
  ([#148](https://github.com/cyruspastelero/tachy/issues/148))
- **A beta switch in the regular app.** Stable and beta stay separate until at least version 1.0.
  ([#1411](https://github.com/cyruspastelero/tachy/issues/1411))

## Typing in other languages

- **Input methods (IME) such as Chinese, Japanese or Wubi.** Basic typing works. But each
  input-method fix broke something for other people, so **we no longer fix input-method bugs.**
  That covers arrow keys or Escape while you compose, text that goes to a bar at the bottom of the
  screen, lag right after opening, and snippets leaving part
  of the keyword behind. New input-method reports are closed as not planned.
  **Instead:** the community fork [tachy-cn](https://github.com/conversun/tachy-cn).
  ([#990](https://github.com/cyruspastelero/tachy/issues/990), [#851](https://github.com/cyruspastelero/tachy/issues/851), [#1203](https://github.com/cyruspastelero/tachy/issues/1203), [#1580](https://github.com/cyruspastelero/tachy/issues/1580), [#1555](https://github.com/cyruspastelero/tachy/issues/1555))
- **More cases for Chinese app names.** Tachy finds an app by its Chinese name, and matches
  pinyin too. It works when your Mac uses Simplified or Traditional Chinese with any region, for
  example Simplified Chinese with the US or Hong Kong region. If an app has no name in your
  language, Tachy uses its English name. **That is every case we support, and we won't add
  more.** New reports about Chinese app names are closed as not planned.
  **⚠️ If these cases keep breaking, we may remove translated app names and show English names
  only.** **Instead:** add the Chinese name as an alias in Settings → Applications.
  ([#1640](https://github.com/cyruspastelero/tachy/issues/1640), [#1649](https://github.com/cyruspastelero/tachy/issues/1649))
- **Keyboard layouts other than US QWERTY.** Paste and snippets press keys by their position
  on a US keyboard. On Colemak, Dvorak and similar layouts this can trigger the wrong shortcut.
  Shortcuts also don't match by layout. ([#65](https://github.com/cyruspastelero/tachy/issues/65), [#1214](https://github.com/cyruspastelero/tachy/issues/1214), [#1404](https://github.com/cyruspastelero/tachy/issues/1404))
- **App names in another language.** App names follow your Mac's language. **Instead:** set your
  Mac to English if you want English names. ([#595](https://github.com/cyruspastelero/tachy/issues/595))

## Launcher and search

- **Search history.** There is no list of past searches, and ↑ won't bring one back. The launcher
  already learns what you open and moves it higher. ([#59](https://github.com/cyruspastelero/tachy/issues/59), [#772](https://github.com/cyruspastelero/tachy/issues/772), [#1446](https://github.com/cyruspastelero/tachy/issues/1446))
- **⌘1–⌘9 to open any result.** Number shortcuts work only on Favorites in the launcher and on
  pinned items in Clipboard History. ([#1090](https://github.com/cyruspastelero/tachy/issues/1090), [#1357](https://github.com/cyruspastelero/tachy/issues/1357), [#951](https://github.com/cyruspastelero/tachy/issues/951), [#396](https://github.com/cyruspastelero/tachy/issues/396), [#278](https://github.com/cyruspastelero/tachy/issues/278), [#1508](https://github.com/cyruspastelero/tachy/issues/1508))
- **Space to act like Tab or Enter.** Space always types a space. After an alias, press **Tab** to
  fill in its inputs.
  ([#696](https://github.com/cyruspastelero/tachy/issues/696), [#908](https://github.com/cyruspastelero/tachy/issues/908), [#923](https://github.com/cyruspastelero/tachy/issues/923), [#1128](https://github.com/cyruspastelero/tachy/issues/1128), [#1185](https://github.com/cyruspastelero/tachy/issues/1185), [#1070](https://github.com/cyruspastelero/tachy/issues/1070))
- **Vim keys (j/k).** **Instead:** use Ctrl-N and Ctrl-P. ([#786](https://github.com/cyruspastelero/tachy/issues/786), [#334](https://github.com/cyruspastelero/tachy/issues/334))
- **⌘↑ and ⌘↓ to jump between sections.** ([#1461](https://github.com/cyruspastelero/tachy/issues/1461))
- **Click once to select, double-click to open.** ([#1271](https://github.com/cyruspastelero/tachy/issues/1271))
- **Paste something to act on it**, like JSON to open a viewer or a file path to open Finder.
  ([#200](https://github.com/cyruspastelero/tachy/issues/200), [#240](https://github.com/cyruspastelero/tachy/issues/240))
- **"!" to run shell commands.** ([#147](https://github.com/cyruspastelero/tachy/issues/147))
- **Keep the palette open after a command shows a message.** ([#1478](https://github.com/cyruspastelero/tachy/issues/1478))
- **Jump from the launcher to an app's shortcut setting.** Go through Settings. ([#981](https://github.com/cyruspastelero/tachy/issues/981))
- **Act on selected text or files from anywhere (LaunchBar's Instant Send).** ([#1323](https://github.com/cyruspastelero/tachy/issues/1323))
- **Apps inside Parallels Desktop.** ([#1603](https://github.com/cyruspastelero/tachy/issues/1603))
- **Small palette quirks we keep:** dragging an app out makes a Desktop alias, a dragged palette can
  move off centre when the screen resolution changes, and very fast drags can stutter a little.
  ([#1272](https://github.com/cyruspastelero/tachy/issues/1272), [#1587](https://github.com/cyruspastelero/tachy/issues/1587), [#1569](https://github.com/cyruspastelero/tachy/issues/1569))

## Clipboard History

- **Encryption.** History is not encrypted. It never leaves your Mac, and encryption would slow it
  down. **Instead:** add sensitive apps to the block list. ([#993](https://github.com/cyruspastelero/tachy/issues/993))
- **⚠️ Copies from menu-bar helpers, like the Passwords menu.** The block list covers normal app
  windows only. Catching menu-bar helpers needs private Apple tools, so **those copies still land in
  your history.** Delete them by hand if you need to. ([#1407](https://github.com/cyruspastelero/tachy/issues/1407))
- **A large ⌘Y Quick Look preview.** The preview pane already shows the selected item. ([#1067](https://github.com/cyruspastelero/tachy/issues/1067), [#740](https://github.com/cyruspastelero/tachy/issues/740),
  [#1477](https://github.com/cyruspastelero/tachy/issues/1477))
- **Open images in Preview.** **Instead:** use Show in Finder. ([#1328](https://github.com/cyruspastelero/tachy/issues/1328))
- **Link previews or website icons.** ([#1330](https://github.com/cyruspastelero/tachy/issues/1330), [#747](https://github.com/cyruspastelero/tachy/issues/747))
- **Keep a pasted item where it was.** A pasted item always moves to the top. ([#1577](https://github.com/cyruspastelero/tachy/issues/1577))
- **Copy without closing Tachy.** ([#1215](https://github.com/cyruspastelero/tachy/issues/1215))
- **A global shortcut for paste as plain text.** It lives inside Clipboard History (⌃⌘↵). ([#1172](https://github.com/cyruspastelero/tachy/issues/1172))
- **Fuzzy search.** ([#953](https://github.com/cyruspastelero/tachy/issues/953))
- **Type "img" to filter.** **Instead:** press ⌘P to filter by type. ([#403](https://github.com/cyruspastelero/tachy/issues/403), [#1248](https://github.com/cyruspastelero/tachy/issues/1248))
- **Merge duplicate entries.** ([#632](https://github.com/cyruspastelero/tachy/issues/632))
- **Turn an entry into a snippet with ⌘S.** ([#1333](https://github.com/cyruspastelero/tachy/issues/1333))
- **Block chosen extensions.** ([#1522](https://github.com/cyruspastelero/tachy/issues/1522))
- **A separate screenshot browser.** **Instead:** filter history by images and search the text in
  them. It may come later as a plugin. ([#1211](https://github.com/cyruspastelero/tachy/issues/1211), [#1619](https://github.com/cyruspastelero/tachy/issues/1619))

## Snippets

- **Put a snippet on the clipboard instead of typing it.** ([#1595](https://github.com/cyruspastelero/tachy/issues/1595))
- **Pin snippets.** ([#1027](https://github.com/cyruspastelero/tachy/issues/1027))
- **Sort snippets by last used.** ([#1015](https://github.com/cyruspastelero/tachy/issues/1015))

## Calculator

- **A normal space as a thousands separator** (like `1 000 000`). A space already has a job: `1hr 30`
  and `5 feet 3 inches` must keep working. Commas and dots follow your region under Settings →
  General → Calculator → Number format. ([#1319](https://github.com/cyruspastelero/tachy/issues/1319))
- **`_` as a number separator** (like `1_000`). ([#1196](https://github.com/cyruspastelero/tachy/issues/1196))
- **Calculate the text you selected.** Each feature stays separate. ([#1505](https://github.com/cyruspastelero/tachy/issues/1505))

## AI

- **Send your selected text or file to AI on its own.** macOS often won't share the selection.
  ([#1420](https://github.com/cyruspastelero/tachy/issues/1420), [#415](https://github.com/cyruspastelero/tachy/issues/415))
- **Send prompts with ⌘↵.** ([#1377](https://github.com/cyruspastelero/tachy/issues/1377))
- **Different default models for Quick AI and AI Chat.** They are one feature with two sizes.
  ([#1108](https://github.com/cyruspastelero/tachy/issues/1108))
- **Open and close Quick AI with the main shortcut.** **Instead:** give Quick AI its own shortcut.
  ([#1356](https://github.com/cyruspastelero/tachy/issues/1356))
- **More command-line AI tools (like Pi Coding Agent).** Providers can block these tools at any
  time, so they may stop working. ([#929](https://github.com/cyruspastelero/tachy/issues/929), [#1610](https://github.com/cyruspastelero/tachy/issues/1610))
- **Voice control, screen reading, or AI command suggestions.** Tachy won't become a Siri-style
  assistant. ([#1550](https://github.com/cyruspastelero/tachy/issues/1550), [#1151](https://github.com/cyruspastelero/tachy/issues/1151), [#1145](https://github.com/cyruspastelero/tachy/issues/1145))
- **AI-powered "smart" search.** Search stays fast and on-device. ([#1574](https://github.com/cyruspastelero/tachy/issues/1574), [#1528](https://github.com/cyruspastelero/tachy/issues/1528), [#1114](https://github.com/cyruspastelero/tachy/issues/1114))
- **Quick Action results inside the palette, or a preview that stays open.** **Instead:** copy the
  result with its copy button. ([#1360](https://github.com/cyruspastelero/tachy/issues/1360), [#1023](https://github.com/cyruspastelero/tachy/issues/1023))
- **A proxy setting.** ([#430](https://github.com/cyruspastelero/tachy/issues/430))

## Settings and looks

- **A theme editor or a custom font.** ([#640](https://github.com/cyruspastelero/tachy/issues/640), [#781](https://github.com/cyruspastelero/tachy/issues/781))
- **Show ⌃⌥⇧⌘ as one ◆ symbol.** ([#437](https://github.com/cyruspastelero/tachy/issues/437))
- **Interface Size for the Settings window.** It sizes the palette only. ([#931](https://github.com/cyruspastelero/tachy/issues/931))
- **A switch to hide every item.** You can already turn almost every feature off. ([#791](https://github.com/cyruspastelero/tachy/issues/791))
- **Filter apps by shortcut, a "?" jump to settings, or no sidebar headings.** ([#978](https://github.com/cyruspastelero/tachy/issues/978), [#1391](https://github.com/cyruspastelero/tachy/issues/1391), [#1142](https://github.com/cyruspastelero/tachy/issues/1142))

## Hotkeys

- **Turn a shortcut off in chosen apps.** ([#1428](https://github.com/cyruspastelero/tachy/issues/1428))
- **One hotkey that cycles through several apps.** ([#766](https://github.com/cyruspastelero/tachy/issues/766))
- **Shortcut sequences (press one key, then another).** ([#1257](https://github.com/cyruspastelero/tachy/issues/1257))

## Other features we won't add

- **Quit apps on their own, or "quit all except".** Everything stays manual. **Instead:** a custom
  command with AppleScript can quit apps. ([#1031](https://github.com/cyruspastelero/tachy/issues/1031), [#579](https://github.com/cyruspastelero/tachy/issues/579), [#698](https://github.com/cyruspastelero/tachy/issues/698))
- **A timer, focus sessions, a flight tracker or confetti.** ([#1179](https://github.com/cyruspastelero/tachy/issues/1179), [#1025](https://github.com/cyruspastelero/tachy/issues/1025), [#1007](https://github.com/cyruspastelero/tachy/issues/1007), [#992](https://github.com/cyruspastelero/tachy/issues/992))
- **Brightness and volume for external monitors.** ([#1193](https://github.com/cyruspastelero/tachy/issues/1193))
- **Fix accidental capitals as you type.** ([#1387](https://github.com/cyruspastelero/tachy/issues/1387))
- **Type into Translate with auto direction.** ([#1032](https://github.com/cyruspastelero/tachy/issues/1032))

## Things macOS or other apps won't let us do

- **Use the Spotlight shortcut.** macOS won't give a shortcut Spotlight owns to another app.
  **Instead:** turn off Spotlight's shortcut in System Settings first. ([#358](https://github.com/cyruspastelero/tachy/issues/358))
- **Read selected text in every app.** Many apps and websites don't share it. ([#1492](https://github.com/cyruspastelero/tachy/issues/1492), [#1420](https://github.com/cyruspastelero/tachy/issues/1420))
- **Another app's Quick Look plugin takes your keys** (like Obsidian's). ([#1607](https://github.com/cyruspastelero/tachy/issues/1607))
- **Duplicate images with Clop running.** ([#1582](https://github.com/cyruspastelero/tachy/issues/1582))

## Not now, but maybe later

These are on hold, not ruled out.

- **Contacts search**, as a separate plugin. ([#1503](https://github.com/cyruspastelero/tachy/issues/1503))
- **Open files in a Finder replacement.** ([#1494](https://github.com/cyruspastelero/tachy/issues/1494))
- **Keep any window on top.** ([#527](https://github.com/cyruspastelero/tachy/issues/527))

---

## Before you open a request

1. Check this page first.
2. Ask yourself: does it keep Tachy simple, light and fast?
3. If another app already does it well, it may suit you better.
4. Want it anyway? Fork Tachy and make it yours.

Thank you for your ideas and your understanding.
