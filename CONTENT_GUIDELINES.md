# Word Streak — Content Guidelines

> **Read this before writing any new puzzles.**
> Violations risk Google Play takedowns, trademark complaints, and AdMob policy bans.

---

## The Core Rule

**All answers must be generic, public-domain words.** Clues must be **original wording** — never copied verbatim from a copyrighted dictionary or reference work. Write them in your own words.

---

## Content License

### Answer words
Answer words are common English dictionary words (nouns, verbs, adjectives). Common dictionary words themselves are not copyrightable. No license is required to use the *word* `PENGUIN` as an answer.

### Clue text
All clues shipped in this repository are **original descriptions** written for this project. They are not copied from any dictionary, encyclopedia, or database. This is intentional and must be maintained:

- ✅ Write your own descriptive sentence for each answer.
- ❌ Do not paste definitions from Merriam-Webster, Oxford, Cambridge, Dictionary.com, or any other service.
- ❌ Do not scrape or import clues from any proprietary word-list service.

### Word list sources (if you automate content generation)
If you use a programmatic word list to seed content at scale:
- Use only public-domain or permissively-licensed lists (e.g. [SCOWL / Spell Checker Oriented Word Lists](http://wordlist.aspell.net/) — BSD-style license; [Wiktionary data dumps](https://dumps.wikimedia.org/enwiktionary/) — CC BY-SA 3.0).
- Do **not** use licensed datasets (e.g. WordNet requires attribution and has non-commercial restrictions in some variants — verify before use).
- Document the source and its license in this file when you add a new word-list source.

---

## What Is Safe ✅

| Answer type | Examples |
|---|---|
| Common animals | PENGUIN, CAPYBARA, NARWHAL, PLATYPUS |
| Food and ingredients | AVOCADO, SAFFRON, CARDAMOM, CROISSANT |
| Nature phenomena | VOLCANO, AURORA, TSUNAMI, GLACIER |
| Everyday objects | COMPASS, TELESCOPE, HOURGLASS, LANTERN |
| Common verbs | HIBERNATE, EVAPORATE, POLLINATE, MIGRATE |
| Generic places / landforms | PENINSULA, DELTA, TUNDRA, LAGOON |
| Science concepts | GRAVITY, OSMOSIS, CHROMOSOME, ECLIPSE |
| Multi-word common phrases | POLAR BEAR, RAIN FOREST, SOLAR SYSTEM |

---

## What Is NOT Safe ❌

| Category | Why |
|---|---|
| Movie / TV show titles | Trademarked (Disney, Warner Bros, Netflix, etc.) |
| Brand and product names | Trademark infringement (Apple, Nike, Lego, etc.) |
| Living celebrities | Right of publicity |
| Sports team names / mascots | Trademarked names and logos |
| Song and album titles | Trademark + copyright |
| Video game characters / titles | Trademark + copyright |
| Franchise character names | Even "Simba" is a Disney trademark |

### Edge cases
- **"THE LION KING"** — ❌ Disney trademark. **"KING OF THE JUNGLE"** — ✅ common phrase.
- **"GOOGLE"** — ❌ brand. **"SEARCH ENGINE"** — ✅ generic.
- **"EINSTEIN"** — ❌ persona rights. **"RELATIVITY"** — ✅ scientific concept.
- **"HOGWARTS"** — ❌ Harry Potter trademark. **"MAGIC SCHOOL"** — ✅ generic.

---

## Answer Format Rules

- **Uppercase A–Z letters and spaces only.** No numbers, punctuation, hyphens, or accented characters.
- Spaces mark word breaks rendered in the slot grid; the player types only letters, and the engine auto-fills space positions.
- Multi-word answers are supported (e.g. `"POLAR BEAR"`, `"RAIN FOREST"`).
- Answers must be unambiguous given the clue — if a clue could yield two different answers, rewrite the clue.
- No duplicate answers within the same category file.

---

## Daily Pool Rules

- Daily pool entries live in `assets/daily/daily.json` with the same schema as practice puzzles.
- IDs in range **9001–9500** are reserved for the daily pool (see ID table below).
- Aim for variety: mix categories, mix difficulty levels, avoid clustering similar words back-to-back.
- **Current pool size:** 40 entries → ~40-day repeat horizon.
- **Before the first full year of operation:** expand the pool to at least 365 entries so no puzzle repeats within a year. Puzzle index is computed as `daysSinceEpoch % pool.length`, so just adding entries extends the horizon automatically.

---

## ID Ranges

Each puzzle has a globally unique integer `id` across **all** files (practice and daily combined). Use the reserved ranges below to avoid collisions:

| Range | Category / Pool |
|---|---|
| 1–200 | Animals |
| 201–400 | Food |
| 401–600 | Nature |
| 601–800 | Objects |
| 801–900 | Verbs |
| 901–1000 | Places |
| 1001–1100 | Science |
| 1101–1200 | (reserved — future category) |
| 1201–1300 | (reserved — future category) |
| 9001–9500 | Daily Pool |

---

## Difficulty Calibration

| Level | Guideline |
|---|---|
| `easy` | Common word, short (4–7 letters), clue is direct and specific |
| `medium` | Less common word or longer (7–10 letters), clue requires some thought |
| `hard` | Uncommon, long, or multi-word answer (10+ letters or 3+ words), clue is indirect or abstract |

---

## QA Checklist Before Adding New Puzzles

- [ ] Answer contains only A–Z and spaces
- [ ] `id` is unique across all JSON files (check against ID range table above)
- [ ] Clue is original wording — not copied from a dictionary or website
- [ ] Answer is not a trademarked title, brand, or living person's name
- [ ] Difficulty rating matches the calibration table
- [ ] No duplicate answers in the same category file
- [ ] Daily pool entries are varied in category and difficulty
