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
  the loanword rules for Spanish.
- **The checked lists as of commit c2ef322** (771 names and 73 Spanish readings): the bot read every entry
  against the rules and found no clear error. It marked about twenty as open to argument; four of those now have
  the rule form (Isaiah 아이제이어, Denise 더니즈, Renee 러네이, Gabrielle 개브리엘) and the rest are listed below.

- **The bot's third read** (commit 35f6ebb), against the rules:
  - the 67 names added to the checked lists: 52 right, 12 open to argument, 3 wrong. Earline and Veda went back
    to the dictionary's reading (얼라인, 베이다). Marcie stays 마시: the bot proposed 마르시, but the rule drops an r
    that no vowel follows, as in Mark 마크 and Marcia 마샤, which the bot accepted.
  - the 243 most common names of the long list: none wrong, 6 open to argument.
  - 48 names on no list, spelled by the English sound rules: 16 wrong, 9 open to argument, 23 right.

- **The bot's fourth read** (commit 6737e23), against the rules:
  - the 720 names added to the checked lists: none wrong, 8 open to argument. Only 29 of them are in the
    pronunciation dictionary, so the rest could be compared only with listed names that sound alike.
  - a new random sample of 48 names left to the English sound rules: 18 wrong, 7 open to argument, 23 right.
  - lines 36 to 100 of the long list (585 names): 13 wrong, mostly from a wrong pronunciation in the
    dictionary, and 4 open to argument.
  All 31 wrong names are on the checked lists now. Two are spelled the Spanish way instead of the bot's English
  proposal, because the spelling of the name is Spanish: Lourdes 루르데스, Ofelia 오펠리아.
- **Where the reading stopped.** The checked lists had no wrong entry in the last two reads. The long list was
  read to line 100 of 340; below that nobody has read it. Names on no list go to the sound rules, which got 16
  and 18 of 48 wrong in two samples. The 650 or so names of the rankings that are still on no list are the
  names of well under 1% of babies born 1985 to 2008, so more rounds of sampling would change little.

## Names that keep the spelling in common use

These are spelled the way Koreans usually write the name, not the way the loanword rule would give. The rule
form is in brackets. Every other English name on the checked lists is meant to be the rule form.

Emma 엠마 (에마), Anna 안나 (애나), Hannah 한나 (해나), Sarah and Sara 사라 (세라), Daniel 다니엘 (대니얼),
Samuel 사무엘 (새뮤얼), Joseph 조셉 (조지프), Thomas 토마스 (토머스), Adam 아담 (애덤), Benjamin 벤자민 (벤저민),
Matthew 매튜 (매슈), Andrew 앤드류 (앤드루), Sebastian 세바스찬 (서배스천), Evelyn 에블린 (에벌린), Liam 리암
(리엄), Lucas 루카스 (루커스), Jacob 제이콥 (제이컵), Amelia 아멜리아 (어밀리아), Alexander 알렉산더 (앨릭잰더),
Alex 알렉스 (앨릭스), Elizabeth 엘리자베스 (일리저버스), Natalie 나탈리 (내털리), Susan 수잔 (수전), Leo 레오
(리오), Gabriel 가브리엘 (게이브리얼), Ivan 이반 (아이번), Maya 마야 (마이어), Eva 에바 (이바), Louis 루이스
(루이), Naomi 나오미 (네이오미).

The bot also questioned Angelina, Gary, Genesis, Teresa and Theresa, Violet, Tristan, Brooklyn and, in Spanish,
Brian 브라이안. They are unchanged: for each, the listed spelling and the alternative are both in use.
Mathew is spelled 매튜 like Matthew, so the two spellings of one name do not read differently.

## Changed

- 떡볶이 → 만두 in the Menus pack. The letter-by-letter reading gave "tteokboki"; the word is "tteokbokki".
- **The checked name lists grew from 176 to 771 names**, in `ObangKit/Sources/ObangKit/NameLists.swift`: 476 more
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

- **A long list built from how names are said** (02.01.2027): about 3,000 more names in
  `ObangKit/Sources/ObangKit/NameListsBySound.swift`, written by `scripts/names/build_by_sound.py`. The names are
  given names in the United States (the 1990 census files and the yearly top 1,000 baby names up to 2016). Each is
  spelled from its pronunciation in the CMU Pronouncing Dictionary by the loanword rules for English; names ending
  in o are spelled by the Spanish rules. Reason: the bot read the English sound rules' output for 46 names on no
  list and found 22 wrong and 6 open to argument. Letters alone do not say how an English name is pronounced; a
  pronunciation does. The list is used last, and only when the app is in English.
- **The checked lists grew again, to 1,556 names, and to 1,589 after the fourth read** (third commit of 02.01.2027). Added: the 16 names the bot
  found wrong in the rules' sample, 13 names of the long list the author found wrong while looking up other
  names (Jamar, Brodie, Annabelle, Malik, Kobe and others), and about 690 names of the United States rankings
  that the dictionary does not have, mostly newer spellings of names already listed (Katelyn, Jaxson,
  Kayleigh, Everleigh) and Spanish names in their Spanish reading (Esmeralda, Yadira). They were written from
  the author's knowledge of how each name is said. **The bot has not read them yet.**
- **67 names were added before that**: the 26 corrected names of that sample, and 41 names the author found
  wrong while reading the long list (Sasha, Dante, Leila, Angelo, Moses and others). The long list was also
  searched for spellings that contain a Korean swear word; two were found and respelled (Canyon, Kenyon).
- **The English sound rules** got small fixes for the names still left to them: first letters that are not
  said (Knox, Wren, Rhett), a last e that is not said (Nadine, Blanche), y before a silent e (Clyde, Bryce),
  ch before r or l (Christa), th as ㅅ, a doubled letter at the end (Lynn, Estelle), and the endings of newer
  names (Wrenley, Everleigh, Zayden, Jaxson). `testEnglishRulesForNamesOnNoList` holds one example of each.

## How good the long list is

Measured, not assumed:

- Against the checked English list (the 476 names the bot read): the same spelling for 416 of the 467 names the
  dictionary has, 89%. The rules were adjusted while looking at this list, so this number flatters them.
- Against names the rules never saw (the bot's corrected spellings of the 46-name sample): the same spelling for
  20 of 27. Three of the seven misses are plainly wrong, each because the dictionary's pronunciation is wrong
  (Maeve, Ezekiel, Imogen); the other four are a rule form against a form in common use.
- Read by the author, who is not a Korean speaker: about 34 of 440 built names looked wrong, 8%. Those found are
  now on the checked lists. The rest of the list has not been read name by name.
- For comparison, the English sound rules: 22 wrong of 46.

Whose names are covered, before and after the long list:

| Group | Checked lists | With the long list | The source stops at |
|---|---|---|---|
| Babies born in the United States 1985 to 2008 | 67.1% | 79.0% | 79.7% |
| Men, 1990 census | 75.2% | 89.9% | 90.1% |
| Women, 1990 census | 61.4% | 86.1% | 89.9% |
| Names in the yearly top 1,000, 2009 to 2016 | 1,242 of 2,386 | 2,169 of 2,386 | |

The first three rows count people, the last counts names. The sources list only the most common names, so the
last column is the most any list could reach with them.

## Left as it is, on purpose

- 김, 이, 박, 최 read "gim, i, bak, choe" beside "Kim, Lee, Park, Choi". The reading is the official one; the
  English spellings of family names are a convention of their own.
- 김치 reads "gimchi" beside "kimchi", for the same reason.

## Not covered by this check

- Whether the letter notes and the glosses (가 "go!", 키 "key", 얘기 "chat") sound natural.
- The names on the checked lists were written from the author's knowledge of the rules, not copied from a
  published list.
- The long list is not checked name by name. The author's reading suggests about one spelling in twelve is
  wrong; the bot found none wrong among the 243 most common, so the errors sit further down the list. Names
  from other languages are the weak spot: the dictionary gives them an American reading (Anita 어니타, Katrina
  커트리나), and Japanese names ending in ko are left out.
- A reader of Spanish does not get the long list. A name on no checked list is spelled by the Spanish sound
  rules there, also when the name is English.
- English names on no list at all are still spelled by the English sound rules, which are often wrong.
  `testPrintsRuleSpellingsForReview` prints a sample of such names in both languages into the CI log
  (`REVIEW-NAME-EN`, `REVIEW-NAME-ES`).
- About one baby in five born 1985 to 2008 has a name outside the yearly top 1,000, and the lists cannot reach
  those names from these sources.
- The English screen is also what a reader of any other language sees. The English sound rules therefore keep
  the plain vowels (a as 아), which suit most of the world's names, and leave English names to the lists. One
  rule goes the other way: a last e after a consonant is not written (Nadine 나딘). That is wrong for names
  from languages that say it (Hande, Heike, Salvatore). No data says which group is larger among people whose
  name is on no list.
- The voice. It is the iPhone's Korean text-to-speech.

## Japanese names (for the Japanese interface, not in 1.0)

A reader of Japanese types a name in kana or in romaji, and the name is spelled from the kana by the kana table
of the Korean loanword rules for Japanese (`NameSpelling+Japanese.swift`). No list is involved.

- The first sound takes the plain letter and the same sound later the aspirated one: たなか 다나카, けんた 겐타,
  ちひろ 지히로. This is the rule form; Korean fans often write 타나카, 켄타.
- つ is 쓰, す is 스, ず and づ are 즈, ふ is 후. Long vowels are not written (ゆうき 유키, おおたに 오타니);
  えい stays 에이. ん is a final ㄴ, っ a final ㅅ.
- Romaji in both spellings (shi and si, tsu and tu, ja and zya), with or without the apostrophe of Jun'ichi.

The bot read the 69 names of the tests and 14 more of its own against the kana table: all as the rule gives,
but for Inoue, which is fixed. The author checked 123 names in the script the rules were first written in
(`scripts/names/japanese_rules.py`), 81 of them again in the Swift tests. The expected spellings are a reading
of the table, not a published list.

Known limits:
- Kanji is not spelled, because one kanji name has several readings. The name screen asks for kana.
- A long vowel that is really two sounds across the parts of a name is dropped too, except in the two patterns
  the rules know: まつうら 마쓰우라 and いのうえ 이노우에.
- The old Hepburn mm for んま (Homma) is not read as Japanese, because Emma and Gemma would be too. Honma gives
  혼마.
- Romaji cannot show everything kana does. An n before a vowel is read as な, に, ぬ, ね, の except in the
  patterns of Shin'ya and Jun'ichi.
- Latin letters that happen to be romaji are read as Japanese: Karen 가렌, Joe 조에. A name that is not romaji
  (Emma, Lisa) is spelled by the lists, as in English.
- A foreign name typed in katakana gets the spelling of its katakana: マイケル 마이케루.

## Portuguese names (for the Brazilian Portuguese interface, not in 1.0)

A reader of Portuguese gets the Korean loanword rules for Portuguese in their Brazilian form
(`NameSpelling+Portuguese.swift`). Portuguese spelling says how a name is read, so the rules come first and the
checked lists, which hold English and Spanish readings of the same letters, are not used: Pedro is 페드루 here,
페드로 for a reader of Spanish.

- A last e is 이 and a last o is 우 (Felipe 펠리피, Paulo 파울루); an accent keeps the e (José 조제). A last -es
  is 이스 (Fernandes 페르난지스), but after p, b, m, f and v it keeps its e (Gomes 고메스, Alves 아우베스).
- d and t before i and before that last e are ㅈ and ㅊ (Diego 지에구, Vicente 비센치).
- r at the start, rr, and r after n, l or s are ㅎ (Roberto 호베르투, Ferreira 페헤이라, Henrique 엔히키).
- l before a consonant or at the end is 우 (Silva 시우바, Gabriel 가브리에우); after u it stays ㄹ (Raul 하울).
- A last m or n is a final ㅇ (Joaquim 조아킹, Robson 호브송); ão is 앙. s between vowels is ㅈ (Isabela 이자벨라).

Checked by the author: 196 names in the script the rules were first written in
(`scripts/names/portuguese_rules.py`), 119 of them again in the Swift tests. The expected spellings were a reading
of the rules from memory, not a published list. The bot read them against the rules and found one rule wrong:
a last -es after p, b, m, f and v, which the first version spelled 이스 (Gomes 고미스). That is fixed. It
confirmed s before a voiced consonant as 즈 (Israel 이즈하에우, Yasmin 야즈밍) and João as 주앙 from the short
list. Tavares stays 타바리스: the rule names p, b, m, f and v, not r.

Known limits:
- These are the rule forms for Brazil. Korean usage differs for some famous names (Ronaldo is 호나우두 by the
  rule for Brazil; the Portuguese player is written 호날두).
- A name typed without its accent loses it: Caue gives 카우이. A short list (`portugueseReadings`) holds the
  common cases (Jose, Andre, Joao).
- English names common in Brazil are spelled as Brazilians say them, which is the point (William 윌리앙,
  Robson 호브송), but the rules do not know every such name (Bryan, Michael).
- A phone set to the Portuguese of Portugal gets the same text and the same Brazilian rules.

## Sources of the long list

- Pronunciations: the CMU Pronouncing Dictionary (Carnegie Mellon University, BSD-style licence), through the
  `cmudict` Python package. The dictionary is not in this repository; only the Korean spellings built from it are.
- Names: the 1990 census first-name files of the United States Census Bureau (through the `names` Python
  package) and the Social Security Administration's yearly baby-name rankings (as collected in
  github.com/hadley/data-baby-names and github.com/aruljohn/popular-baby-names).
