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
    desmond=데스먼드 earline=얼린 edith=이디스 elyse=엘리스 emmett=에밋 ezekiel=이지키얼 francesco=프란체스코 gideon=기디언 gus=거스 hassan=하산
    hattie=해티 imogen=이모진 jerome=제롬 karim=카림 knox=녹스 lachlan=래클런 lana=라나 leila=레일라 leilani=레일라니 leland=릴런드
    leontine=레온틴 lowell=로웰 lynna=리나 mabel=메이블 maeve=메이브 marcie=마시 matthias=마티아스 micheal=마이클 milo=마일로 mohammed=모하메드
    moses=모지스 nadine=너딘 odette=오데트 ophelia=오필리아 pasquale=파스콸레 rhett=렛 santana=산타나 sasha=사샤 soledad=솔레다드 thea=시아
    therese=터리스 thomasine=토머신 veda=베다 vincenzo=빈첸초 yasmine=야스민 zara=자라 canyon=캐니언 kenyon=케니언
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
    static let base = [usual, english, spanishOrigin]
}
