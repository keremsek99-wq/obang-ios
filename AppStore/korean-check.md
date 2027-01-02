# Korean check of the teaching content (02.01.2027)

Who checked: Claude (this file's author) and the studio bot, each against the rules, separately. Kerem's decision of
02.01.2027: the check is done by Claude and the bot. **No native Korean speaker has reviewed the app.** This is a
check against the standard rules (Revised Romanization, the loanword spelling rules, the printed letter forms), not
a judgement of what sounds natural to a Korean ear.

The full list that was checked (40 letters, 70 words, the name list, the stroke picture) was read out of the code
by a script and is in the studio's "Obang Korean check" sheet.

## Checked and found consistent with the rules

- **Romanization of all 70 words.** With 떡볶이 gone, every reading the app shows equals the Revised Romanization
  of the whole word. `testNoWordCarriesAFinalConsonantIntoAVowel` keeps it so.
- **Spelling of the practice loanwords** (커피, 피자, 버스, 주스, 소파, 스웨터, 샤워, 와이파이 and the rest): the
  standard dictionary spellings.
- **Stroke order and direction** of the 40 letters, against the usual school order. ㅈ, ㅊ and ㅉ are drawn in the
  printed form (bar and two legs as separate strokes: 3, 4 and 6 strokes); handwriting joins the bar and the left
  leg (2, 3 and 4). Both forms are in use; the app follows the printed one because that is what its font shows.
- **The first name list** (176 names): the bot found the 20 Spanish spellings added on 02.01.2027 consistent with
  the loanword rules for Spanish. Eleven older English entries keep the spelling in common use where it differs
  from the rule form (엠마, 벤자민, 매튜 rather than 에마, 벤저민, 매슈).

## Changed

- 떡볶이 → 만두 in the Menus pack. The letter-by-letter reading gave "tteokboki"; the word is "tteokbokki".
- **The name lists grew from 176 to 771 names**, in `ObangKit/Sources/ObangKit/NameLists.swift`: 476 more
  English names in their English reading and 119 more Spanish names in their Spanish reading. Reason: the sound
  rules for English got 19 to 22 of 64 sampled names wrong (자손 for Jason, 신 for Sean), so common names must
  not depend on them.
- **New names follow the loanword rule forms** (조너선, 브랜던, 레이철), because that is what can be checked
  without a native speaker. The spelling in common use may differ (조나단, 브랜든, 레이첼).
- **73 names have a second, Spanish reading**, used when the app is shown in Spanish: David 다비드, Julia 훌리아,
  Hugo 우고, Héctor 엑토르, Paula 파울라. In English the same names read 데이비드, 줄리아, 휴고, 헥터, 폴라.
- **Spanish has its own sound rules** (`NameSpelling.transliterateSpanish`), following the loanword rules for
  Spanish. A test checks that these rules and the Spanish lists agree on every name but four that are not
  spelled the Spanish way.

## Left as it is, on purpose

- 김, 이, 박, 최 read "gim, i, bak, choe" beside "Kim, Lee, Park, Choi". The reading is the official one; the
  English spellings of family names are a convention of their own.
- 김치 reads "gimchi" beside "kimchi", for the same reason.

## Not covered by this check

- Whether the letter notes and the glosses (가 "go!", 키 "key", 얘기 "chat") sound natural.
- The 595 names added on 02.01.2027 were written from the author's knowledge of the rules, not copied from a
  published list. The bot's check of the full file is pending.
- English names that are on no list are still spelled by the English sound rules, which are often wrong.
  `testPrintsRuleSpellingsForReview` prints a sample in both languages into the CI log
  (`REVIEW-NAME-EN`, `REVIEW-NAME-ES`).
- Which names are common: the lists were compiled from memory, not from a ranking.
- The voice. It is the iPhone's Korean text-to-speech.
