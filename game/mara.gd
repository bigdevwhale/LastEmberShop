extends RefCounted

# These IDs are part of the save format. Two stops per district, followed by its city letter.
const PROFILE := 9
const FIRST_STOP := 10
const FERRY := 14
const MAIL := 18
# Arrival scenes, one per town: ARRIVAL + district. The epilogue is comic 8.
const ARRIVAL := 40
const EPILOGUE := 8

static func is_arrival(id:int) -> bool:
	return id>ARRIVAL and id<ARRIVAL+8
const PROFILE_TITLE := ["Хозяйка лавки","The shopkeeper"]
const PROFILE_FRAMES := [
	[0,"У меня в лавке три цены. За стекло — монету, за починку — сколько дашь. А огонь бери даром.","I charge a coin for glass and whatever you can spare for a repair. A light is always free."],
	[28,"Щипцы ещё мамины. Ручки коротковаты, зато я ими могу вытащить фитиль из лампы, даже если внутри застряла мышь.","These were Mum’s tongs. The handles are too short, but I can fish a wick out of a lamp with a mouse still in it."],
	[1,"А это Тихоня. Лавка моя, спина её. Если мы не сходимся во мнениях, едем туда, куда хочет Тихоня.","This is Mallow. My shop, her back. Whenever we disagree about the road, Mallow wins."]]
const TITLES := [
	["Две зарубки","Two notches"],["Упрямая хозяйка","The stubborn one"],
	["Мамина мерка","Mum’s measure"],["Заказ на утро","An order for morning"],
	["Пустое весло","The spare oar"],["На другом берегу","The far bank"],
	["У печи","At the kiln"],["Чужая работа","Someone else’s handiwork"],
	["Письмо с перевала","The sealed letter"],["Обратный адрес","Return address"],
	["Первый огонь на мысу","The first light on the cape"],["Что держит колпак","What holds the dome"],
	["Час на двоих","An hour between them"],["Два ключа","Two keys"],
	["Пробный фитиль","The test wick"],["Кто останется?","Who will stay?"]]
const STOPS := [
	[[0,"Мара повертела фонарик. Под детской пуговицей нашлись две косые зарубки. Одну она узнала на ощупь.","Mara turned the little lamp over. Under the button were two notches. Her thumb knew one of them."],
	 [28,"«Моя справа. Ян всегда резал левой». Последний раз они сидели за одним верстаком в ту ночь, когда солнце не взошло.","“Mine’s on the right. Jan always cut left-handed.” The last time they shared a workbench, morning never came."]],
	[[1,"За городом Тихоня свернула к одинокому дому. Мара потянула вожжу. Черепаха села.","Beyond town, Mallow turned towards a lonely house. Mara tugged the rein. The tortoise sat down."],
	 [0,"«Ладно. Ещё одно окошко». Из дома вынесли лампу и полкочана капусты. Мара взяла лампу. Тихоня уже ела.","“All right. One more window.” Out came a lamp and half a cabbage. Mara took the lamp. Mallow was already eating."]],
	[[28,"Когда Мара была маленькой, мать мерила фитиль по её мизинцу. «Длиннее оставишь — стекло закоптишь».","When Mara was little, Mum measured wicks against her pinkie. “Any longer and you’ll smoke the glass.”"],
	 [0,"Сегодня фитиль отмеряла Ася. Мара чуть не поправила её руку, да передумала. Огонёк выстоял.","Today Asya measured the wick. Mara nearly moved the girl’s hand, then let it be. The flame held."]],
	[[27,"«Сколько стоит утро?» — спросила Ася. Мара по привычке открыла книгу заказов. В книге такой цены не было.","“How much for a morning?” Asya asked. Mara opened her order book out of habit. There was no price for that."],
	 [1,"Она записала: «Корневой посад. Утро. Уже оплачено капустой». Ася заставила её расписаться.","She wrote: “Rootmarket. One morning. Paid in cabbage.” Asya made her sign."]],
	[[18,"У переправы висело весло с круглой заплаткой. Мара сама прибивала её, стоя по колено в воде.","An oar with a round patch hung by the ferry. Mara had nailed that patch on herself, knee-deep in water."],
	 [0,"«В ту ночь я отвязала лодки. Ян просил дождаться света». Паромщик подвинулся и дал ей место на скамье.","“I untied the boats that night. Jan wanted to wait for light.” The ferryman made room for her on the bench."],
	 [30,"До темноты можно успеть что-то одно: починить сигнальную лампу на причале или самой провести паром.","Before dark there’s time for one job: mend the signal lamp on the quay or take the ferry across herself."]],
	[[18,"Паромщик вытащил из-под сиденья старый список пассажиров. Внизу, коряво: «За огнём поехали сами».","The ferryman pulled an old passenger list from under the seat. A scrawl at the bottom read: “We chose to go for the flame.”"],
	 [0,"Мара разгладила бумагу. Ей столько лет казалось, что в той лодке только она одна умела решать.","Mara smoothed the paper. All these years she’d remembered herself as the only one in that boat with a say."]],
	[[19,"У стекольной печи стоял Ян. «Клещи подай». Мара подала раньше, чем он договорил.","Jan stood at the kiln. “Pass the tongs.” They were in his hand before he finished asking."],
	 [11,"Пока стекло остывало, они молчали. «Ты всё ещё берёшь горячее голой рукой», — сказал он наконец.","They waited in silence for the glass to cool. “You still pick up hot things bare-handed,” he said at last."]],
	[[30,"В новом стекле огонёк не дрогнул даже на сквозняке. Мара узнала свой старый чертёж. Ян добавил вторую стенку.","The flame held steady in a draught. The chimney was Mara’s old design. Jan had added a second wall."],
	 [11,"«Сделай ещё семь, — попросила она. — По одному на город». Ян поставил стекло в ящик. «Сначала одно. Чтобы наверняка».","“Make seven more,” she said. “One for each town.” Jan packed the glass away. “One first. One I can trust.”"]],
	[[27,"На конверте было её имя. «Мара, у нас в палате шестеро крох. Ночью я по тени на одеяле вижу, как они дышат».","Her own name was on the envelope. “Mara, there are six babies in my ward. At night I watch the shadows on their blankets to see them breathe.”"],
	 [0,"Она трижды начинала со слова «обещаю». Потом выдрала листок. Что она и правда может сделать для этой женщины?","Three times she began with “I promise.” Then she tore the page out. What could she actually do for this woman?"]],
	[[21,"Курьер ждал у колеса. «Мне бы адрес». Мара поискала в карманах. За все эти годы своего адреса у неё так и не завелось.","The courier waited by the wheel. “I need your address.” Mara searched her pockets. After all these years she still had none."],
	 [1,"«Пиши: лавка на черепахе. Найдут». Курьер вывел это без единой помарки, будто писал так каждый день.","“Write: the shop on the tortoise. It’ll find me.” The courier wrote it neatly, as if he did it every day."]],
	[[30,"На маяке Лия поднесла фитиль к Мариной лампе. Загорелись оба. Младшая сестра захлопала так, что спугнула чаек.","At the beacon Lia touched her wick to Mara’s lamp. Both burned. Her little sister clapped so hard the gulls scattered."],
	 [0,"Мара записала, сколько масла ушло за час. Чтобы обещать людям свет, ей нужны были цифры.","Mara wrote down how much oil they used in an hour. Before she promised anyone light, she wanted figures."]],
	[[11,"Ян прислал записку: «Под колпаком последняя искра самого солнца. От неё можно зажечь лампу. Выпустишь — и поймать уже нечем».","A note from Jan: “The last spark of the sun is under the dome. It can light a lamp. Let it out and we have nothing to catch it with.”"],
	 [30,"На обороте Мара нарисовала восемь чаш для углей. У каждой написала имя человека, которому доверила бы щипцы.","On the back Mara drew eight ember dishes. Beside each one she wrote the name of someone she’d trust with the tongs."]],
	[[22,"Барабанщик дал ей час на ремонт. Мара разобрала часы и вдруг вспомнила, как Ян пел за работой. Ужасно фальшивил.","The drummer gave her an hour for the repair. Taking the clock apart, Mara remembered Jan singing at their bench. Always flat."],
	 [0,"Она запела сама. На втором куплете часы пошли. «А вот петь тебя чинить не просили», — буркнул барабанщик.","She sang it herself. On the second verse the clock started. “Nobody asked you to fix the singing,” the drummer muttered."]],
	[[28,"Из обрезка латуни Мара выпилила второй ключ от лавки. Зубцы пришлось доводить уже при свете фонаря.","Mara filed a second shop key from a brass offcut. By the time she cut the last tooth she was working by lamplight."],
	 [0,"Первый она всегда носила на шее. Второй завернула в бумагу и подписала одним коротким именем.","The first always hung around her neck. She wrapped the other in paper and wrote one short name on it."]],
	[[11,"Ян впустил Мару в палату. У изголовья спал отец, держа руку в люльке. Лампа у него выгорела до дна.","Jan let Mara into the ward. A father slept with one hand in the cradle. The lamp beside him had burnt dry."],
	 [30,"Мара сменила фитиль, не разбудив ни отца, ни малыша. «Вот так я и езжу», — шепнула она Яну.","Mara changed the wick without waking either of them. “That’s my round,” she whispered to Jan."]],
	[[0,"«Если очаг останется здесь, будешь ездить через ночь?» Мара положила второй ключ на ладонь Яна.","“If the hearth stays here, will you take every other night?” Mara laid the spare key in Jan’s palm."],
	 [11,"«А если разделим?» — «Тогда поедем учить людей чинить лампы». Ян примерил ключ к старой связке. Подошёл.","“And if we share it out?” “Then we go teach people to mend their own lamps.” Jan slipped the key onto his old ring. It fit."]]]

static func title(id:int,lang:int) -> String:
	return PROFILE_TITLE[lang] if id==PROFILE else TITLES[id-FIRST_STOP][lang]

static func is_stop(id:int) -> bool:
	return id>=FIRST_STOP and id<FIRST_STOP+STOPS.size()

static func frames(id:int,state:Dictionary) -> Array:
	if id==PROFILE: return PROFILE_FRAMES
	var pages:Array=STOPS[id-FIRST_STOP].duplicate()
	var decisions:Dictionary=state.get("decisions",{})
	if id==MAIL and state.has("mail_straps"):
		pages.push_front([21,"Курьер дёрнул за три целых ремня. «Да тут даже уголка не помяли!» Письмо сверху было адресовано Маре.","The courier tugged all three straps. “Not even a bent corner!” The top letter was addressed to Mara."] if state.mail_straps==3 else [21,"Ремень лопнул, но письма уцелели. Мара сняла с сумки уцелевшую пряжку и вынула верхний конверт.","A strap had snapped, but the letters were safe. Mara undid the surviving buckle and lifted out the top envelope."])
	if id==FERRY+1 and decisions.has(FERRY):
		pages.push_front([18,"Паромщик отдал Маре свой запасной нагрудник. Вчерашняя лампа ещё горела над причалом.","The ferryman gave Mara his spare breastplate. Yesterday’s lamp was still burning over the quay."] if decisions[FERRY]==0 else [18,"«Всю жизнь езжу на черепахе, а вчера целый паром провела». Мара пересчитала первые честно заработанные на воде монеты.","“A lifetime riding a tortoise and yesterday I steered a ferry.” Mara counted the first coins she’d earned on the water."])
	if id==MAIL+1 and decisions.has(MAIL):
		pages.push_front([27,"Сестра вернула жестянку для фитилей. Теперь на крышке было нацарапано: «Палата № 3. Всегда заходи».","The nurse sent back the wick tin. Scratched into its lid: “Ward Three. You’re always welcome.”"] if decisions[MAIL]==0 else [27,"От Яна пришёл клочок её же письма. На полях: «Сегодня сестра спит. Я подежурю». Мара спрятала его за обложку.","Jan sent a scrap of her letter back. In the margin: “The nurse is sleeping. I’ll take tonight.” Mara tucked it inside her book."])
	return pages
