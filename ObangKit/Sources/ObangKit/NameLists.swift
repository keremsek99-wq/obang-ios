import Foundation

/// The name lists behind the seal, one `name=한글` pair per entry. Keys are lower case, a to z, without accents.
/// A name on a list is spelled from the list; any other name is spelled by the sound rules in `NameSpelling`.
///
/// How a spelling is chosen:
/// - English names follow the Korean loanword rules for English (조너선, 브랜던, 레이철), checked by the studio's
///   bot against the National Institute of Korean Language's rules. Some names keep the spelling in common use
///   where the two differ (엠마, 벤자민, 매튜); AppStore/korean-check.md names each of them.
/// - Spanish names follow the loanword rules for Spanish.
/// - `bySound`, in NameListsBySound.swift, is built by a script from how each name is said and is not checked
///   name by name. It is used last, and only in English.
/// No native Korean speaker has reviewed these lists. See AppStore/korean-check.md.
public enum NameLists {
    /// The first list: common English and Spanish names, each in the reading of the language it comes from.
    static let usual = """
    sofia=소피아 sophia=소피아 maria=마리아 mary=메리 james=제임스 john=존 michael=마이클 david=데이비드 daniel=다니엘 emma=엠마
    olivia=올리비아 emily=에밀리 sarah=사라 sara=사라 anna=안나 ana=아나 jessica=제시카 ashley=애슐리 jose=호세 juan=후안
    carlos=카를로스 luis=루이스 miguel=미겔 alejandro=알레한드로 diego=디에고 camila=카밀라 valentina=발렌티나 isabella=이사벨라
    isabel=이사벨 lucia=루시아 mateo=마테오 santiago=산티아고 sebastian=세바스찬 leo=레오 noah=노아 liam=리암 oliver=올리버
    william=윌리엄 benjamin=벤자민 lucas=루카스 henry=헨리 alexander=알렉산더 ethan=이선 jacob=제이콥 mason=메이슨 logan=로건
    jackson=잭슨 aiden=에이든 ella=엘라 ava=에이바 mia=미아 charlotte=샬럿 amelia=아멜리아 harper=하퍼 evelyn=에블린
    abigail=애비게일 elizabeth=엘리자베스 grace=그레이스 chloe=클로이 zoe=조이 lily=릴리 hannah=한나 natalie=나탈리 victoria=빅토리아
    julia=줄리아 laura=로라 linda=린다 jennifer=제니퍼 kevin=케빈 brian=브라이언 ryan=라이언 justin=저스틴 andrew=앤드류
    joshua=조슈아 chris=크리스 christopher=크리스토퍼 matthew=매튜 anthony=앤서니 mark=마크 paul=폴 steven=스티븐 stephen=스티븐
    peter=피터 tom=톰 thomas=토마스 george=조지 charles=찰스 robert=로버트 richard=리처드 joseph=조셉 eric=에릭 adam=아담
    sam=샘 samuel=사무엘 max=맥스 alex=알렉스 ben=벤 nick=닉 jake=제이크 luke=루크 jack=잭 kate=케이트 amy=에이미 lisa=리사
    nancy=낸시 karen=캐런 susan=수잔 helen=헬렌 alice=앨리스 lucy=루시 molly=몰리 ruby=루비 elena=엘레나 pablo=파블로 pedro=페드로
    rafael=라파엘 fernando=페르난도 javier=하비에르 andres=안드레스 gabriel=가브리엘 gabriela=가브리엘라 daniela=다니엘라
    mariana=마리아나 paula=폴라 carmen=카르멘 rosa=로사 ali=알리 aisha=아이샤 fatima=파티마 omar=오마르 mike=마이크 jane=제인
    rose=로즈 dave=데이브 bob=밥 nina=니나 jenny=제니 tony=토니 andy=앤디 danny=대니 harry=해리 charlie=찰리 oscar=오스카
    hugo=휴고 ivan=이반 victor=빅터 martin=마틴 marco=마르코 antonio=안토니오 manuel=마누엘 francisco=프란시스코 jorge=호르헤
    ricardo=리카르도 eduardo=에두아르도 roberto=로베르토 sergio=세르히오 ximena=히메나 valeria=발레리아 natalia=나탈리아 andrea=앤드리아
    fernanda=페르난다 renata=레나타 emilia=에밀리아 martina=마르티나 julieta=훌리에타 antonella=안토넬라 luna=루나 clara=클라라
    guadalupe=과달루페 alejandra=알레한드라 leonardo=레오나르도 emiliano=에밀리아노 veronica=베로니카 margarita=마르가리타
    leticia=레티시아 juana=후아나
    """

    /// More English names, in their English reading.
    static let english = """
    aaron=에런 adrian=에이드리언 alan=앨런 allen=앨런 albert=앨버트 alfred=앨프리드 arthur=아서 austin=오스틴 barry=배리
    blake=블레이크 bradley=브래들리 brad=브래드 brandon=브랜던 brendan=브렌던 bruce=브루스 bryan=브라이언 caleb=케일럽 calvin=캘빈
    cameron=캐머런 carl=칼 carter=카터 chad=채드 chase=체이스 christian=크리스천 clark=클라크 cody=코디 colin=콜린 connor=코너
    craig=크레이그 curtis=커티스 dale=데일 damian=데이미언 dean=딘 dennis=데니스 derek=데릭 derrick=데릭 dominic=도미닉
    donald=도널드 douglas=더글러스 drew=드루 dustin=더스틴 dylan=딜런 edward=에드워드 edwin=에드윈 eli=일라이 elijah=일라이저
    elliot=엘리엇 evan=에번 felix=필릭스 frank=프랭크 fred=프레드 gary=게리 gavin=개빈 gerald=제럴드 glenn=글렌 gordon=고든
    graham=그레이엄 grant=그랜트 greg=그레그 gregory=그레고리 harold=해럴드 hayden=헤이든 howard=하워드 hunter=헌터 ian=이언
    isaac=아이작 isaiah=아이제이어 jared=재러드 jason=제이슨 jay=제이 jeff=제프 jeffrey=제프리 jeremy=제러미 jerry=제리 jesse=제시
    jim=짐 jimmy=지미 joe=조 joel=조엘 johnny=조니 jonathan=조너선 jordan=조던 josh=조시 julian=줄리언 keith=키스
    kenneth=케네스 ken=켄 kurt=커트 kyle=카일 lance=랜스 larry=래리 lawrence=로런스 lee=리 leon=리언 levi=리바이 louis=루이스
    malcolm=맬컴 marcus=마커스 marshall=마셜 marvin=마빈 mitchell=미첼 morgan=모건 nathan=네이선 nathaniel=너새니얼 neil=닐
    nicholas=니컬러스 noel=노엘 norman=노먼 owen=오언 parker=파커 patrick=패트릭 perry=페리 philip=필립 phillip=필립
    preston=프레스턴 ralph=랠프 randy=랜디 raymond=레이먼드 ray=레이 riley=라일리 rob=롭 robin=로빈 roger=로저 ronald=로널드
    ron=론 ross=로스 roy=로이 russell=러셀 scott=스콧 sean=숀 shawn=숀 seth=세스 shane=셰인 simon=사이먼 spencer=스펜서
    stanley=스탠리 steve=스티브 stuart=스튜어트 ted=테드 terry=테리 theodore=시어도어 tim=팀 timothy=티머시 todd=토드
    travis=트래비스 trevor=트레버 tristan=트리스탄 troy=트로이 tyler=타일러 vincent=빈센트 wade=웨이드 walter=월터 warren=워런
    wayne=웨인 wesley=웨슬리 will=윌 wyatt=와이엇 xavier=제이비어 zachary=재커리 zach=잭 zack=잭 bill=빌 billy=빌리 bobby=보비
    dan=댄 don=돈 doug=더그 ed=에드 eddie=에디 gabe=게이브 hank=행크 jon=존 matt=맷 nate=네이트 pat=팻 phil=필 rick=릭
    ricky=리키 sammy=새미 tommy=토미 vince=빈스 wes=웨스 jayden=제이든 brayden=브레이든 landon=랜던 grayson=그레이슨 lincoln=링컨
    hudson=허드슨 easton=이스턴 nolan=놀런 colton=콜턴 cooper=쿠퍼 bentley=벤틀리 asher=애셔 ezra=에즈라 jaxon=잭슨 kai=카이
    miles=마일스 micah=마이카 jace=제이스 axel=액설 everett=에버렛 declan=데클런 rowan=로언 silas=사일러스 theo=시오 finn=핀
    harrison=해리슨 dawson=도슨 tanner=태너 brody=브로디 cole=콜 devin=데빈 garrett=개릿 kaden=케이든 peyton=페이턴 trent=트렌트
    abraham=에이브러햄 cesar=시저 edgar=에드거 elias=일라이어스 hector=헥터 erick=에릭 erik=에릭 angel=에인절 addison=애디슨
    alexa=알렉사 alexandra=알렉산드라 alexis=알렉시스 allison=앨리슨 alyssa=얼리사 amanda=어맨다 amber=앰버 angela=앤절라
    angelina=앤젤리나 ann=앤 anne=앤 annie=애니 april=에이프릴 aria=아리아 ariana=아리아나 ashlyn=애슐린 aubrey=오브리 audrey=오드리
    aurora=오로라 autumn=오텀 avery=에이버리 bailey=베일리 barbara=바버라 becky=베키 bella=벨라 beth=베스 bethany=베서니
    betty=베티 beverly=베벌리 bonnie=보니 brenda=브렌다 brianna=브리애나 bridget=브리짓 brittany=브리트니 brooke=브룩
    brooklyn=브루클린 caitlin=케이틀린 candice=캔디스 carla=칼라 karla=칼라 carol=캐럴 carolina=캐롤라이나 caroline=캐럴라인
    carolyn=캐럴린 carrie=캐리 cassandra=커샌드라 catherine=캐서린 katherine=캐서린 kathryn=캐서린 cathy=캐시 kathy=캐시
    charlene=샬린 chelsea=첼시 cheryl=셰릴 christina=크리스티나 cristina=크리스티나 christine=크리스틴 cindy=신디 claire=클레어
    claudia=클로디아 courtney=코트니 crystal=크리스털 cynthia=신시아 daisy=데이지 dana=데이나 danielle=대니엘 dawn=돈
    deborah=데버라 debbie=데비 delilah=딜라일라 denise=더니즈 diana=다이애나 diane=다이앤 donna=도나 doris=도리스 dorothy=도러시
    eleanor=엘리너 elaine=일레인 eliza=일라이자 ellen=엘런 ellie=엘리 eloise=엘로이즈 elsie=엘시 erica=에리카 erika=에리카 erin=에린
    esther=에스터 eva=에바 eve=이브 faith=페이스 fiona=피오나 florence=플로렌스 frances=프랜시스 gabrielle=개브리엘 gail=게일
    gemma=제마 genesis=제네시스 georgia=조지아 gianna=지아나 gina=지나 gloria=글로리아 gwen=그웬 hailey=헤일리 haley=헤일리
    hazel=헤이즐 heather=헤더 heidi=하이디 holly=홀리 hope=호프 irene=아이린 iris=아이리스 isla=아일라 ivy=아이비 jackie=재키
    jacqueline=재클린 jade=제이드 jamie=제이미 janet=재닛 janice=재니스 jasmine=재즈민 jean=진 jenna=제나 jill=질 joan=조앤
    joanna=조애나 jocelyn=조슬린 josephine=조세핀 joy=조이 joyce=조이스 judith=주디스 judy=주디 julie=줄리 june=준
    kaitlyn=케이틀린 kara=카라 kayla=케일라 kaylee=케일리 kelly=켈리 kelsey=켈시 kendra=켄드라 kennedy=케네디 kim=킴
    kimberly=킴벌리 kristen=크리스틴 kristin=크리스틴 kylie=카일리 lauren=로런 layla=레일라 leah=리아 leslie=레슬리 lillian=릴리언
    lindsay=린지 lindsey=린지 lori=로리 lorraine=로레인 louise=루이즈 lucille=루실 lydia=리디아 mackenzie=매켄지
    madeline=매들린 madison=매디슨 maggie=매기 mandy=맨디 margaret=마거릿 marie=마리 marilyn=메릴린 martha=마사 maya=마야
    megan=메건 melanie=멜러니 melissa=멀리사 meredith=메러디스 michelle=미셸 mila=밀라 mildred=밀드러드 miranda=미랜다
    monica=모니카 naomi=나오미 natasha=나타샤 nicole=니콜 nora=노라 norah=노라 paige=페이지 pamela=패멀라 patricia=퍼트리샤
    paisley=페이즐리 penelope=퍼넬러피 peggy=페기 phoebe=피비 piper=파이퍼 priscilla=프리실라 quinn=퀸 rachel=레이철 reagan=레이건
    rebecca=리베카 regina=리지나 renee=러네이 rhonda=론다 rita=리타 roberta=로버타 rosemary=로즈메리 roxanne=록샌 ruth=루스
    sabrina=서브리나 sadie=세이디 sally=샐리 samantha=서맨사 sandra=샌드라 sandy=샌디 savannah=서배너 scarlett=스칼릿
    serena=서리나 shannon=섀넌 sharon=섀런 sheila=실라 shelby=셸비 shirley=셜리 sienna=시에나 sierra=시에라 skylar=스카일러
    sonia=소니아 stacy=스테이시 stacey=스테이시 stella=스텔라 stephanie=스테파니 summer=서머 sydney=시드니 sylvia=실비아
    tabitha=태비사 tamara=태머라 tammy=태미 tara=타라 taylor=테일러 teresa=테리사 theresa=테리사 tiffany=티퍼니 tina=티나
    tracy=트레이시 trinity=트리니티 valerie=밸러리 vanessa=버네사 vera=베라 violet=바이올렛 virginia=버지니아 vivian=비비언
    wendy=웬디 whitney=휘트니 willow=윌로 yvonne=이본 zoey=조이
    adeline=애들린 ainsley=에인즐리 alena=알레나 ally=앨리 andreas=안드레아스 angelo=안젤로 anibal=아니발 beau=보 berna=버나 briar=브라이어
    callum=캘럼 caridad=카리다드 clyde=클라이드 dante=단테 daphne=대프니 darren=대런 deandrea=디앤드리아 deja=데자 desiree=데지레
    desmond=데스먼드 edith=이디스 elyse=엘리스 emmett=에밋 ezekiel=이지키얼 francesco=프란체스코 gideon=기디언 gus=거스 hassan=하산
    hattie=해티 imogen=이모진 jerome=제롬 karim=카림 knox=녹스 lachlan=래클런 lana=라나 leila=레일라 leilani=레일라니 leland=릴런드
    leontine=레온틴 lowell=로웰 lynna=리나 mabel=메이블 maeve=메이브 marcie=마시 matthias=마티아스 micheal=마이클 milo=마일로 mohammed=모하메드
    moses=모지스 nadine=너딘 odette=오데트 ophelia=오필리아 pasquale=파스콸레 rhett=렛 santana=산타나 sasha=사샤 soledad=솔레다드 thea=시아
    therese=터리스 thomasine=토머신 vincenzo=빈첸초 yasmine=야스민 zara=자라 canyon=캐니언 kenyon=케니언
    adalynn=애덜린 ansel=앤설 barnaby=바너비 bartholomew=바솔러뮤 calloway=캘로웨이 cormac=코맥 evander=이밴더 ewan=유언 fergus=퍼거스
    hamish=헤이미시 jaxson=잭슨 jaxton=잭스턴 linus=라이너스 navy=네이비 persephone=퍼세퍼니 saoirse=서셔 niamh=니브 bodhi=보디 mathew=매튜
    jamar=저마 brodie=브로디 annabelle=애너벨 amir=아미르 samir=사미르 malik=말릭 khalil=칼릴 ahmed=아메드 kobe=코비 giovanni=조반니
    raven=레이븐 heaven=헤븐 tatiana=타티아나 katelyn=케이틀린 alexandria=알렉산드리아 brittney=브리트니 breanna=브리애나 makayla=머케일라
    jaden=제이든 kaitlin=케이틀린 jada=제이다 kaleb=케일럽 caitlyn=케이틀린 rebekah=리베카 skyler=스카일러 mikayla=미케일라 kiara=키아라
    ashlee=애슐리 caden=케이든 meagan=메건 nevaeh=너베이아 jordyn=조딘 kylee=카일리 jalen=제일런 adrianna=에이드리애나 mya=마이아 ciara=시아라
    chelsey=첼시 jazmine=재즈민 ashleigh=애슐리 cierra=시에라 kassandra=커샌드라 kyla=카일라 katelynn=케이틀린 julianna=줄리애나 zackary=재커리
    makenzie=매켄지 shayla=셰일라 jayla=제일라 malachi=맬러카이 alaina=얼레이나 ayden=에이든 jaylen=제일런 kayleigh=케일리 deandre=디앤드레이
    kiana=키아나 kameron=캐머런 kailey=케일리 haylee=헤일리 lizbeth=리즈베스 tiana=티아나 katlyn=케이틀린 alexus=알렉서스 kody=코디 camryn=캠린
    taryn=태린 jaiden=제이든 imani=이마니 emilee=에밀리 arielle=아리엘 makenna=머케나 kelsie=켈시 alyson=앨리슨 talia=탈리아 karissa=커리사
    conor=코너 bryanna=브리애나 kristian=크리스천 nikolas=니컬러스 darian=대리언 lauryn=로린 chasity=채스티티 nia=니아 kiera=키라
    tristen=트리스턴 kierra=키에라 kaitlynn=케이틀린 brianne=브리앤 destinee=데스티니 isiah=아이제이어 ashlynn=애슐린 kayden=케이든 kaleigh=케일리
    cortney=코트니 alayna=얼레이나 tierra=티에라 shayna=셰이나 laila=레일라 kaylin=케일린 cheyanne=샤이앤 keira=키라 javon=저본 kassidy=캐시디
    kaila=케일라 janae=저네이 madalyn=매덜린 brooklynn=브루클린 cayden=케이든 kamryn=캠린 trevon=트레본 kiersten=키어스턴 alivia=얼리비아
    chelsie=첼시 haleigh=헤일리 lexi=렉시 brittani=브리트니 leanna=리애나 jadyn=제이든 jaqueline=재클린 hailee=헤일리 carina=커리나
    annika=아니카 jaylin=제일린 aniyah=어나이아 meaghan=메건 emely=에밀리 deshawn=드숀 donte=돈테이 lyndsey=린지 jayda=제이다 breana=브리애나
    desirae=데지레이 carlie=칼리 sarai=사라이 camron=캠런 joselyn=조슬린 davon=데이본 aniya=어나이아 tianna=티애나 krystle=크리스털
    damion=데이미언 rhiannon=리애넌 lesly=레슬리 ayanna=아야나 mckayla=머케일라 devonte=디본테이 devyn=데빈 chantel=섄텔 kourtney=코트니 keri=케리
    kaiden=케이든 ashly=애슐리 kaylyn=케일린 tevin=테빈 shaina=셰이나 casandra=커샌드라 tamia=터미아 kyleigh=카일리 rylie=라일리 braeden=브레이든
    janessa=저네사 tanisha=터니샤 xander=잰더 ayla=에일라 ashanti=어샨티 izabella=이자벨라 jaquan=저콴 cayla=케일라 nataly=나탈리 colten=콜턴
    kacie=케이시 brynn=브린 madisyn=매디슨 brielle=브리엘 bailee=베일리 moriah=모라이아 jaron=제런 shanice=셔니스 tiffani=티퍼니 kailee=케일리
    madyson=매디슨 marquise=마키스 katelin=케이틀린 macie=메이시 deven=데번 karli=칼리 jenifer=제니퍼 sade=샤데이 keisha=키샤 jarod=재러드
    karlee=칼리 triston=트리스턴 deangelo=디앤젤로 kolby=콜비 aubree=오브리 kelsi=켈시 kaelyn=케일린 davion=데이비언 ryleigh=라일리 kailyn=케일린
    savanah=서배너 lizette=리젯 abbigail=애비게일 karly=칼리 shyanne=샤이앤 jaylon=제일런 carlee=칼리 alysha=얼리샤 teagan=티건 maegan=메건
    tabatha=태버사 ashlie=애슐리 breanne=브리앤 anika=아니카 karlie=칼리 anya=아냐 nathanial=너새니얼 haylie=헤일리 devante=디반테이 tylor=타일러
    leanne=리앤 raegan=레이건 gisselle=지셀 madilyn=매딜린 braydon=브레이던 cristopher=크리스토퍼 tristin=트리스틴 jaelyn=제일린 tyrese=타이리스
    antwan=앤트완 dashawn=더숀 staci=스테이시 madelynn=매덜린 kasandra=커샌드라 alexandrea=알렉산드리아 halie=헤일리 daquan=더콴 jamel=저멜
    chaya=하야 jazlyn=재즐린 jadon=제이던 janiya=저나이아 kayley=케일리 ayana=아야나 sydnee=시드니 caiden=케이든 jazmyn=재즈민 nasir=나시르
    kacey=케이시 kaci=케이시 deonte=디온테이 alycia=얼리샤 kallie=캘리 giovanna=조반나 shantel=섄텔 destiney=데스티니 nyla=나일라 aleah=얼리아
    destini=데스티니 amya=어마이아 lacie=레이시 kianna=키애나 mekhi=메카이 jayce=제이스 zechariah=제커라이아 laci=레이시 brittni=브리트니 audra=오드라
    keon=키언 brandie=브랜디 darrius=대리어스 dandre=디앤드레이 stephon=스테폰 jamari=저마리 kaydence=케이던스 isabela=이사벨라 karley=칼리
    amani=아마니 jaida=제이다 darion=대리언 anissa=어니사 zoie=조이 kristofer=크리스토퍼 kala=칼라 iesha=아이샤 jaydon=제이던 christin=크리스틴
    skyla=스카일라 marlee=말리 travon=트레이본 jabari=저바리 melisa=멀리사 kalyn=케일린 maci=메이시 greyson=그레이슨 dayna=데이나 shyann=샤이앤
    kori=코리 izaiah=아이제이어 allyssa=얼리사 amira=아미라 kadence=케이던스 kaela=케일라 racheal=레이철 kennedi=케네디 kristyn=크리스틴
    alysa=얼리사 domonique=도미니크 addyson=애디슨 tamika=터미카 ashely=애슐리 jaidyn=제이든 kayli=케일리 lakeisha=러키샤 katlin=케이틀린
    myah=마이아 aylin=아일린 jalisa=절리사 jacey=제이시 krysta=크리스타 cori=코리 britany=브리트니 annalise=애널리스 alecia=얼리샤 janiyah=저나이아
    jessika=제시카 ryann=라이앤 braylon=브레일런 shaniya=셔나이아 jerrod=제러드 quinten=퀸턴 alia=알리아 keshawn=키숀 trever=트레버 kaylah=케일라
    dominque=도미니크 breann=브리앤 aiyana=아이아나 jasmyn=재즈민 brittanie=브리트니 shaylee=셰일리 shelbi=셸비 abigayle=애비게일 aliya=알리아
    kimora=키모라 brandan=브랜던 kaia=카이아 kelsea=켈시 tiffanie=티퍼니 emmalee=에멀리 kristal=크리스털 draven=드레이븐 monika=모니카
    zakary=재커리 tristian=트리스천 akeem=아킴 hailie=헤일리 elyssa=얼리사 alize=알리제이 bryana=브리애나 aryanna=아리애나 jakayla=저케일라
    alesha=얼리샤 bradly=브래들리 sydni=시드니 rashawn=러숀 gia=지아 ashli=애슐리 eboni=에버니 shaniqua=셔니콰 jamil=저밀 rayna=레이나
    maximillian=맥시밀리언 kadin=케이딘 kevon=케본 aubrie=오브리 shamar=셔마 jamarcus=저마커스 jaylynn=제일린 janay=저네이 brycen=브라이슨
    omari=오마리 deshaun=드숀 lyndsay=린지 khadijah=카디자 kimberlee=킴벌리 dylon=딜런 lyla=라일라 kamron=캠런 kortney=코트니 keshia=키샤
    taliyah=털리아 arron=에런 jamarion=저마리언 jaylan=제일런 shelbie=셸비 leeann=리앤 jamya=저마이아 saniya=서나이아 jerrica=제리카
    danika=대니카 saige=세이지 braiden=브레이든 camren=캠런 sherlyn=셜린 dasia=데이자 brandyn=브랜던 tyshawn=타이숀 chantelle=섄텔
    shante=샨테이 sydnie=시드니 dontae=돈테이 britni=브리트니 brionna=브리아나 taniya=터나이아 savana=서배너 kaycee=케이시 breonna=브리아나
    madisen=매디슨 niko=니코 kaliyah=컬리아 krystina=크리스티나 alijah=얼라이저 keyshawn=키숀 jamaal=저말 aliza=얼리자 natalee=나탈리
    abagail=애비게일 amiya=어마이아 sarina=서리나 kaiya=카이아 madalynn=매덜린 giovanny=조바니 kassie=캐시 adrianne=에이드리앤 jessi=제시
    nya=나이아 kathrine=캐서린 amiyah=어마이아 latrice=러트리스 hamza=함자 jaylene=제일린 dallin=댈린 davonte=더본테이 alexzander=알렉산더
    giana=지아나 omarion=오마리언 ivette=이벳 jaeden=제이든 jaliyah=절리아 leandra=리앤드라 tyron=타이런 domenic=도미닉 xzavier=제이비어 miah=미아
    chyna=차이나 abigale=애비게일 iyana=아이아나 tatianna=타티아나 ladarius=러대리어스 jalyn=제일린 aadhya=아디아 aanya=아냐 aarush=아루시
    abrielle=에이브리엘 adaline=애덜라인 addilyn=애덜린 addilynn=애덜린 adelina=아델리나 adelynn=애덜린 adilynn=애덜린 ahmir=아미르
    ailani=아일라니 aiyanna=아이아나 alaia=얼라이아 alaya=얼레이아 alayah=얼레이아 alaysia=얼레이자 aleigha=얼리아 alessia=알레시아 alianna=알리애나
    amayah=아마야 ameer=아미르 amia=아미아 aminah=아미나 annabell=애너벨 annalee=애널리 ariah=아리아 ariya=아리야 ariyah=아리야 arya=아리아
    aubri=오브리 aubriana=오브리애나 aubrianna=오브리애나 aubriella=오브리엘라 aubrielle=오브리엘 aurelia=오렐리아 avalyn=에이벌린 avalynn=에이벌린
    aviana=아비아나 avianna=아비애나 axl=액슬 aya=아야 ayan=아얀 ayleen=아일린 ayva=에이바 azariah=애저라이아 bayleigh=베일리 bentlee=벤틀리
    blaire=블레어 braelynn=브레일린 brantlee=브랜틀리 braylee=브레일리 braylin=브레일린 brayson=브레이슨 brecken=브레컨 brentley=브렌틀리
    briella=브리엘라 brixton=브릭스턴 bryleigh=브라일리 brysen=브라이슨 calleigh=캘리 camdyn=캠던 casen=케이슨 castiel=캐스티엘 caydence=케이던스
    charleigh=찰리 charli=찰리 dalilah=덜라일라 daylen=데일런 dilan=딜런 elin=엘린 ellianna=엘리애나 elora=엘로라 emerie=에머리 emersyn=에머슨
    emmalyn=에멀린 emmalynn=에멀린 evalyn=에벌린 evelynn=에블린 everleigh=에벌리 finnley=핀리 giavanna=지아바나 gracelynn=그레이슬린
    graysen=그레이슨 greysen=그레이슨 hadlee=해들리 harlee=할리 harleigh=할리 harmoni=하모니 jad=자드 jael=제이엘 jaxen=잭슨 jayceon=제이시언
    jaycob=제이콥 jayse=제이스 jazzlyn=재즐린 jemma=제마 jessa=제사 jionni=지오니 jordynn=조딘 journee=저니 joziah=조자이아 juelz=줄스
    jurnee=저니 kaelynn=케일린 kaidence=케이던스 kailani=카일라니 kailynn=케일린 kairi=카이리 kaison=케이슨 kalani=칼라니 kalel=칼엘 kamdyn=캠던
    kamille=커밀 kannon=캐넌 karsen=카슨 kashton=캐슈턴 kaylani=케일라니 kayleen=케일린 kaysen=케이슨 kayson=케이슨 kehlani=켈라니 kendyl=켄들
    kensley=켄즐리 khaleesi=칼리시 kinslee=킨즐리 kloe=클로이 kye=카이 kylen=카일런 kyndal=킨들 kyndall=킨들 kynlee=킨리 laniyah=러나이아
    leigha=리아 lillyana=릴리애나 lilyanna=릴리애나 lochlan=로클런 lylah=라일라 maksim=막심 maliah=멀리아 marleigh=말리 masen=메이슨
    maylee=메일리 meilani=메일라니 milana=밀라나 milania=밀라니아 milena=밀레나 nahla=날라 nala=날라 nalani=날라니 naya=나야 neriah=너라이아
    neymar=네이마르 noor=누르 novalee=노벌리 paislee=페이즐리 raelyn=레일린 rayden=레이든 raylan=레일런 raylee=레일리 reyansh=레이안시 riaan=리안
    rivka=리브카 rylen=라일런 saanvi=산비 samiya=서마이아 samiyah=서마이아 sariyah=서라이아 scarlette=스칼릿 sylas=사일러스 taraji=터라지
    tenley=텐리 vada=베이다 vihaan=비한 vivaan=비반 yisroel=이스로엘 zahra=자라 zainab=자이나브 zariyah=저라이아 zavion=제이비언 zaylee=제일리
    zayn=제인 zendaya=젠데이아 zyaire=자이어 jovani=조바니
    antione=앤트완 antionette=앤트워넷 casie=케이시 darell=대럴 dereck=데릭 jaslene=재즐린 kamren=캠런 karrie=캐리 karyme=카리메 kyan=카이언 miguelangel=미겔란헬 richelle=리셸 shanae=셔네이 stephenie=스테퍼니
    trae=트레이 tyreek=타이리크 tyrek=타이렉 tyrel=타이럴 freda=프리다 rylee=라일리 jewell=주얼 angeline=앤절린 daniella=대니엘라 eldon=엘던 greta=그레타 elwood=엘우드 jarrod=재러드 callie=캘리 lourdes=루르데스
    """

    /// More Spanish names, in their Spanish reading. Used in both languages.
    static let spanishOrigin = """
    jesus=헤수스 mario=마리오 arturo=아르투로 raul=라울 enrique=엔리케 alberto=알베르토 gerardo=헤라르도 armando=아르만도 ruben=루벤
    julio=훌리오 ramon=라몬 alfredo=알프레도 guillermo=기예르모 gustavo=구스타보 jaime=하이메 salvador=살바도르 ernesto=에르네스토
    felipe=펠리페 marcos=마르코스 cristian=크리스티안 ismael=이스마엘 israel=이스라엘 rodrigo=로드리고 matias=마티아스 nicolas=니콜라스
    gael=가엘 iker=이케르 maximiliano=막시밀리아노 emmanuel=에마누엘 rogelio=로헬리오 rodolfo=로돌포 agustin=아구스틴
    ignacio=이그나시오 joaquin=호아킨 tomas=토마스 lorenzo=로렌소 esteban=에스테반 fabian=파비안 josue=호수에 moises=모이세스
    saul=사울 noe=노에 efrain=에프라인 gilberto=힐베르토 humberto=움베르토 ramiro=라미로 rene=레네 ulises=울리세스 uriel=우리엘
    vicente=비센테 bruno=브루노 dario=다리오 fidel=피델 german=헤르만 leonel=레오넬 luciano=루시아노 mauricio=마우리시오
    octavio=옥타비오 orlando=오를란도 osvaldo=오스발도 patricio=파트리시오 renato=레나토 santos=산토스 teodoro=테오도로 thiago=티아고
    tiago=티아고 valentin=발렌틴 francisca=프란시스카 adriana=아드리아나 silvia=실비아 yolanda=욜란다 araceli=아라셀리 alicia=알리시아
    marta=마르타 josefina=호세피나 lorena=로레나 paola=파올라 cecilia=세실리아 beatriz=베아트리스 angelica=앙헬리카 luz=루스
    esperanza=에스페란사 dolores=돌로레스 concepcion=콘셉시온 consuelo=콘수엘로 rocio=로시오 pilar=필라르 mercedes=메르세데스
    irma=이르마 ines=이네스 estela=에스텔라 elsa=엘사 elvira=엘비라 blanca=블랑카 berenice=베레니세 abril=아브릴 catalina=카탈리나
    celia=셀리아 dulce=둘세 frida=프리다 ivanna=이반나 jimena=히메나 liliana=릴리아나 luisa=루이사 marisol=마리솔 maribel=마리벨
    miriam=미리암 nadia=나디아 noemi=노에미 norma=노르마 olga=올가 perla=페를라 raquel=라켈 rebeca=레베카 romina=로미나
    susana=수사나 tania=타니아 viviana=비비아나 yesenia=예세니아
    esmeralda=에스메랄다 alondra=알론드라 mayra=마이라 julissa=훌리사 eliana=엘리아나 nayeli=나옐리 anahi=아나이 yadira=야디라 brayan=브라얀
    mariela=마리엘라 isaias=이사이아스 ezequiel=에세키엘 iliana=일리아나 yahir=야이르 yazmin=야스민 graciela=그라시엘라 fabiola=파비올라 lizeth=리세트
    estevan=에스테반 yessenia=예세니아 dayana=다야나 maricela=마리셀라 misael=미사엘 salma=살마 marisela=마리셀라 dayanara=다야나라 kenia=케니아
    arely=아렐리 mireya=미레야 brisa=브리사 efren=에프렌 estefania=에스테파니아 aracely=아라셀리 monserrat=몬세라트 isai=이사이 griselda=그리셀다
    yoselin=요셀린 yareli=야렐리 maira=마이라 jair=하이르 evelin=에벨린 noelia=노엘리아 sarahi=사라이 aitana=아이타나 analia=아날리아 aranza=아란사
    cataleya=카탈레야 dalary=달라리 daleyza=달레이사 dariel=다리엘 jaziel=하시엘 jonael=호나엘 katalina=카탈리나 yamileth=야밀레트
    juanita=후아니타
    manuela=마누엘라 ofelia=오펠리아 lupe=루페 adan=아단
    """

    /// Names on the lists above that a Spanish speaker says differently. Used only when the app is in Spanish.
    static let spanishReadings = """
    david=다비드 julia=훌리아 laura=라우라 hugo=우고 oscar=오스카르 victor=빅토르 martin=마르틴 benjamin=벤하민 sebastian=세바스티안
    angel=앙헬 regina=레히나 aaron=아론 abraham=아브라암 adrian=아드리안 alan=알란 amanda=아만다 angela=앙헬라 aurora=아우로라
    barbara=바르바라 carla=카를라 karla=카를라 carolina=카롤리나 cesar=세사르 christian=크리스티안 claudia=클라우디아 damian=다미안
    diana=디아나 edgar=에드가르 elias=엘리아스 esther=에스테르 felix=펠릭스 hector=엑토르 irene=이레네 iris=이리스 isaac=이사크
    joel=호엘 julian=훌리안 karen=카렌 melissa=멜리사 miranda=미란다 pamela=파멜라 patricia=파트리시아 paula=파울라 andrea=안드레아
    rebecca=레베카 roberta=로베르타 sabrina=사브리나 samantha=사만타 sandra=산드라 serena=세레나 simon=시몬 tamara=타마라
    teresa=테레사 vanessa=바네사 virginia=비르히니아 walter=왈테르 xavier=하비에르 brian=브라이안 christopher=크리스토페르
    alexander=알렉산데르 oliver=올리베르 elizabeth=엘리사베트 evelyn=에벨린 abigail=아비가일 nancy=난시 zoe=소에 eric=에리크
    erick=에리크 erik=에리크 ian=이안 leon=레온 martha=마르타 axel=악셀
    """

    /// Every list that is used in both languages.
    /// For a reader of Portuguese: names the Portuguese rules cannot spell from the letters alone, mostly
    /// because the accent that keeps a last e is often left out (Jose, Andre). Keys are without accents.
    static let portugueseReadings = """
    joao=주앙 jose=조제 andre=안드레 ze=제 pele=펠레 kaue=카우에 caue=카우에 ines=이네스 moises=모이제스 tome=토메
    noe=노에 rene=헤네 zoe=조에 chloe=클로에 salome=살로메 barnabe=바르나베 josue=조주에 tais=타이스 thais=타이스
    goncalves=곤사우베스
    """

    static let base = [usual, english, spanishOrigin]
}
