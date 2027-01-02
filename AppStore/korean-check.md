# Korean check of the teaching content (02.01.2027)

Who checked: Claude (this file's author), with a second pass by the studio bot still to come. Kerem's decision of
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
- **The name list**: spellings follow how each name is usually written in Korean (엠마, 벤자민, 매튜 rather than
  the strict rule forms 에마, 벤저민, 매슈).

## Changed

- 떡볶이 → 만두 in the Menus pack. The letter-by-letter reading gave "tteokboki"; the word is "tteokbokki".
- Names said differently in Spanish get their Spanish reading when the app is shown in Spanish: David 다비드,
  Julia 훌리아, Laura 라우라, Hugo 우고, Óscar 오스카르, Víctor 빅토르, Martín 마르틴, Benjamín 벤하민,
  Sebastián 세바스티안, Ángel 앙헬, Jesús 헤수스, Regina 레히나. In English they stay as they were.
- Eight common Mexican names added to the list: Guadalupe, Alejandra, Leonardo, Emiliano, Verónica, Margarita,
  Leticia, Juana.

## Left as it is, on purpose

- 김, 이, 박, 최 read "gim, i, bak, choe" beside "Kim, Lee, Park, Choi". The reading is the official one; the
  English spellings of family names are a convention of their own.
- 김치 reads "gimchi" beside "kimchi", for the same reason.

## Not covered by this check

- Whether the letter notes and the glosses (가 "go!", 키 "key", 얘기 "chat") sound natural.
- Names that are not on the list. They are spelled by the sound rules; `testPrintsRuleSpellingsForReview` prints
  64 of them into the CI log so they can be read, but nobody who speaks Korean has judged them.
- The voice. It is the iPhone's Korean text-to-speech.
