# Localization

Claude Tandem's **Mac app** can be translated. The command line stays in English.

## What gets translated, and what doesn't

| Part | Translated? | Why |
|---|---|---|
| The menu-bar app and its window (`macos/ClaudeTandem`) | **Yes** | It's the part people use day to day. |
| User docs (README, handoffs, troubleshooting) | **Yes**, as separate files | The Help menu opens the translation when one exists. |
| `tandem` and `tandem profile` output | No | The CLI is the engine. The app and the `/handoff` and `/pickup` skills read its output, and Claude reads English either way. macOS's bash 3.2 has no gettext, so translating ~1,000 messages would mean a hand-built catalog for the people least likely to need it. |
| CLI error lines the app quotes (`error: …`) | No | The app shows them as they are. Everything else the app shows from the CLI is data (names, dates, step ids) that the app labels in its own, translated words. |
| Skills (`skills/*/SKILL.md`) | No | Instructions for Claude, which answers in the user's language anyway. |

So the rule for app code is: **the app never displays CLI prose it could label itself.** A new
status the app has to show gets an id from the CLI (like the `::step::` lines, or the
`no-upload-state` detail), and the app turns that id into translated text.

## How the strings work

- **Keys are the English text.** `Text("Nothing waiting")` and
  `String(localized: "Nothing waiting")` both look up `"Nothing waiting"` in the user's language
  and fall back to the English when there is no translation.
- **SwiftUI literals are already translatable**: `Text`, `Button`, `Toggle`, `Label`,
  `Section`, `.help` with a string literal. Anything else the user sees goes through
  `String(localized:)`: menu items, alerts, notifications, strings kept in variables or
  dictionaries, a `cond ? "A" : "B"` passed to `Text` (that's a plain `String`, so `Text`
  shows it verbatim).
- **One whole sentence per string.** Word order differs between languages, so never build a
  sentence from pieces (`"\(x) asks for " + name`). Write the whole sentence with
  placeholders: `String(localized: "\(x) asks for \(name)")`, key `"%@ asks for %@"`. A
  translator can reorder them as `%2$@ … %1$@`.
- **Plurals go in `Localizable.stringsdict`**, never `n == 1 ? "" : "s"`. Write
  `String(localized: "\(n) earlier sessions to bring in")` and add a rule for its key to
  `en.lproj/Localizable.stringsdict`. Other languages add their own forms (French counts 0 and
  1 as singular; Polish has three forms).
- **Dates and times use the system formatters** (`RelativeDateTimeFormatter`,
  `Date.formatted`), which already speak every language.
- **Add a `comment:`** when the English alone is ambiguous: `"Close"` (verb), `"Has it"`
  (which place has the project).
- **Don't translate** identifiers, CLI commands shown as commands (`tandem doctor`), paths,
  URLs, or anything compared in code.

## The files

```
macos/ClaudeTandem/Resources/
  en.lproj/Localizable.strings       generated from the source: never edit by hand
  en.lproj/Localizable.stringsdict   English plural rules (hand-written)
  fr.lproj/Localizable.strings       a translation: same keys, French values
  fr.lproj/Localizable.stringsdict   French plural rules, if any strings need them
docs/fr/README.md, docs/fr/handoffs.md, docs/fr/troubleshooting.md   translated docs
```

These are Apple's plain `.strings` files rather than a String Catalog (`.xcstrings`): the app
is built with the Command Line Tools' `swiftc`, without Xcode, and `.strings` files work at
runtime as they are. Translation tools (Crowdin, Lokalise, Weblate, POEditor) all read them.

## Adding a language

1. `mkdir macos/ClaudeTandem/Resources/fr.lproj` and copy
   `en.lproj/Localizable.strings` into it.
2. Translate the right-hand side of each line. Keep every placeholder (`%@`, `%lld`); reorder
   them with `%1$@`, `%2$@` if the sentence needs it. Delete the generated header.
3. For each key in `en.lproj/Localizable.stringsdict`, add the language's plural forms to
   `fr.lproj/Localizable.stringsdict`.
4. `python3 tools/l10n.py check` reports what's missing, obsolete, or has mismatched
   placeholders.
5. `tandem menubar --rebuild`, then try it without changing your Mac's language:
   `open -a "Claude Tandem" --args -AppleLanguages '(fr)'`.
6. Translated docs go in `docs/fr/` under the same names. The Help menu finds them.

## Changing the app's text

After adding or changing any user-visible string, regenerate the English catalog and commit it
with the change:

```sh
python3 tools/l10n.py extract    # rewrites en.lproj/Localizable.strings (needs swiftc)
python3 tools/l10n.py check      # every language: missing, obsolete, placeholder mismatches
```

CI fails when the committed English catalog doesn't match the source, or when a translation's
placeholders don't match its key. A missing translation is not a failure: that string shows in
English until someone translates it.

## Finding strings that were never made translatable

```sh
python3 tools/l10n.py pseudo                 # a fake language: every string ⟦àççéñtéd···⟧ and longer
tandem menubar --rebuild
open -a "Claude Tandem" --args -AppleLanguages '(pseudo)'
```

Anything still in plain English isn't going through the catalog. Anything clipped won't fit
French or German either, which run about a third longer. Delete `pseudo.lproj` afterwards (it's
in `.gitignore`).
