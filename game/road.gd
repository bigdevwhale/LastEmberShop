extends RefCounted

# Every entry is printed in the player's chosen language at render time.
const TOWNS = [
	["Глухие ворота","Latchgate"],["Корневой посад","Rootmarket"],
	["Соляная пристань","Saltwater Quay"],["Стекольный двор","Glassmakers’ Yard"],
	["Почтовый перевал","Postman’s Pass"],["Мыс трёх огней","Threewick Point"],
	["Часовой овраг","Clockwork Hollow"],["Город под колпаком","The Glass City"]]
const BOSSES = [
	["Колокольщик","The Bell Keeper"],["Садовница","The Gardener"],
	["Хранитель прилива","The Tide Warden"],["Стеклянная цапля","The Glass Heron"],
	["Сборщик пошлин","The Toll Porter"],["Ночная свечница","The Wick Moth"],
	["Барабанщик часов","The Clock Drummer"],["Ян, хранитель огня","Jan, Keeper of Dawn"]]
const SCOUTS = [
	["Медный сторож","Brass Watchman"],["Репейный пёс","Burr Hound"],
	["Лоцман отмели","Shoal Pilot"],["Стеклодув","Glassblower"],
	["Сонный курьер","Sleepy Courier"],["Младшая моль","Candlewing"],
	["Заводной сверчок","Clockwork Cricket"],["Смотритель купола","Dome Tender"]]
const FIRE_REQUESTS = [
	["За воротами пекарня. От её печи соседи унесут угли домой.","The bakery is just inside the gate. Neighbours take coals home from its oven."],
	["Ася ждёт угли для теплицы. Горох взошёл, а ночью на стёклах иней.","Asya needs coals for the greenhouse. Her peas are up, but frost coats the panes."],
	["На пристани погасли фонари. Лоцман боится, что лодки пройдут мимо причала.","The quay lamps are out. The pilot is afraid the boats will miss the landing."],
	["У Рады остывает печь. Пока стекло горячее, она успеет выдуть колбы для ламп.","Rada’s kiln is cooling. While the glass is hot, she can still blow new lamp chimneys."],
	["В почтовой сумке письма в больницу. Сестра просила ещё и сухих фитилей для палат.","The mailbag holds letters for the hospital. The nurse has asked for dry wicks for the wards, too."],
	["Лия дежурит на мысу. Если зажечь маяки по очереди, лодки найдут проход между камнями.","Lia is on watch. Light the beacons in order so the boats can thread the rocks."],
	["Часовщику нужна лампа над верстаком. В темноте он уже дважды уронил одну и ту же пружинку.","The clockmaker needs a lamp above his bench. He’s dropped the same tiny spring twice in the dark."],
	["Ян хранит огонь у детских кроватей. Мара хочет увидеть, хватит ли его и для других городов.","Jan keeps the flame by the cradles. Mara wants to see whether it can light the other towns too."]]
const ROADS = [
	[["Детский фонарь","The Child’s Lantern"],["Улица без эха","The Silent Street"],["Старая звонница","The Old Belfry"]],
	[["Тёплая грядка","The Seedbed"],["За оградой","Beyond the Hedge"],["Маточный корень","The Mother Root"]],
	[["Поплавки","The Buoys"],["Затопленная кузница","The Drowned Forge"],["Пенный порог","The Whitewater Gate"]],
	[["Остывшая печь","The Cold Kiln"],["Хрупкий мост","The Glass Bridge"],["Зимнее зеркало","The Winter Mirror"]],
	[["Сумка писем","The Mailbag"],["Тракт под снегом","The Snow Road"],["Будка сборщика","The Tollhouse"]],
	[["Первый фитиль","The First Wick"],["Слепой фарватер","The Blind Channel"],["Огни на мысу","The Beacon Chain"]],
	[["Тихий такт","The Quiet Beat"],["Мост маятника","Pendulum Bridge"],["Последний отбой","The Last Tattoo"]],
	[["Сад под стеклом","The Glass Garden"],["Запасной ключ","The Spare Key"],["Обещание","The Promise"]]]
const RULES = [
	["Собери тройку рядом с треснувшим колоколом, и он не зазвонит.","Match beside the cracked bell to silence the next strike."],
	["Собери тройку у корня, чтобы срезать лозу. А листья на побегах подлечат Мару.","Match at the root to cut the vine. New shoots drop healing leaves."],
	["Стрелка показывает, куда упадут фишки после обмена.","Follow the arrow. Tiles will settle in that direction after your swap."],
	["Чтобы расколоть лёд, собери тройку на нём или в соседней клетке.","Match on or next to ice to crack it."],
	["Прикрой груз щитами. Ремень лопнет, если броня приняла меньше трети удара.","Shield the mail. A strap breaks when armour takes less than a third of a strike."],
	["Зажигай маяки по порядку. Собери фишки у светящегося фитиля.","Light the beacons in order. Match beside the glowing wick."],
	["Продержись до последнего удара барабана. Перед ударом собирай щиты.","Stay on your feet through the final drumbeat. Watch the countdown."],
	["Собери тройку того же цвета, что и печать. Колпак откроется, и Ян ослабеет.","Match the seal’s colour before the strike to open the dome and weaken Jan."]]
const PHASES = [
	["Звон гасит особые фишки в отмеченных рядах. Во второй фазе гремят сразу три ряда.","A strike strips specials from the marked row. In phase two it hits three rows."],
	["Каждая лоза усиливает удар. Когда Садовница разозлится, корень пустит сразу два побега.","Each live vine adds damage. In phase two the root sends out two shoots."],
	["Сначала после бокового прилива вода уходит вниз. Затем два боковых прилива идут подряд.","A downward tide follows each side tide. In phase two two side tides arrive in a row."],
	["Во второй фазе цапля намораживает новую льдину, пока на поле есть лёд.","In phase two the heron freezes another tile on a strike while any ice remains."],
	["Во второй фазе удар без брони рвёт сразу два ремня.","In phase two a strike against bare armour breaks two straps."],
	["Во второй фазе моль задует последний огонь и поменяет порядок оставшихся маяков.","In phase two the moth blows out the last wick and reverses the remaining lights."],
	["Во второй фазе каждый второй удар сильнее на 2. Смотри на объявленный урон.","In phase two every other beat hits for 2 more. Watch the damage forecast."],
	["Во второй фазе колпак держат две печати. Собери оба цвета за один ход. Каскад тоже считается.","Two seals hold the dome in phase two. Match both colours during the same turn."]]
const ERRANDS = [
	["Митьке нужен тихий проход. Заглуши колокол дважды.","Give Mitya a quiet crossing. Silence the bell twice."],
	["Освободи грядку Аси. Срежь лозу у корня, когда появится побег.","Free Asya’s seedbed. Cut the root after a shoot appears."],
	["Поймай прилив для паромщика. Собери каскад при боковом течении.","Catch a tide for the ferryman. Make a cascade in a side tide."],
	["Выручи стеклодува. Расколи две льдины за один ход.","Help the glassblower. Break two ice tiles in one turn."],
	["Для почты нужен целый ящик. Довези груз со всеми ремнями.","Deliver the fragile mail with all three straps intact."],
	["Сэкономь Лие масло. Зажги два маяка за один ход.","Save Lia some oil. Light two beacons in a single turn."],
	["Дай часовщику поработать. Полностью отрази удар барабана.","Give the clockmaker time. Fully block a drum strike."],
	["Сними обе защёлки для Яна. Открой печать на двух разных ходах.","Free Jan’s latches. Open a seal on two separate turns."]]
const INTRO = [
	[1,"В лавке Мары на спине у Тихони всегда тлеют угли. С тех пор как пропал рассвет, Мара возит их туда, где погасли печи.","The sun had stopped rising. Mara kept live coals in her shop on Mallow’s back. When a town’s last hearth went cold, people listened for the tortoise."],
	[0,"— Эй, за воротами! Это Мара, фонарщица. Давайте сюда лампу. Зажжём вашу, а от неё и соседские.","“It’s Mara, the lamp mender! Pass me a lamp, will you? Once yours is lit, you can light the neighbours’ too.”"],
	[2,"За воротами отозвался мальчишка: «У нас тесто уже из кадки лезет, а печь холодная. Мам, где мой фонарь?»","A boy called from behind the gate. “Mum, the dough’s spilling over and the oven’s still cold! Where’s my lantern?”"],
	[3,"Мара уже собралась уезжать, когда из-под ворот выкатился фонарик. На ручке болталась детская пуговица.","Mara was about to leave when a little lantern rolled under the gate. A child’s button dangled from its handle."]]
const LETTERS = [
	[["Гляди-ка, на пуговице наша зарубка. Мы с Яном так помечали свои фонари.","There’s our notch, right on the button. Jan and I used to mark all our lamps that way."],["Мара, я с твоим фонариком сам дошёл до самого чердака! Даже на скрипучей ступеньке не струсил. — Митька","Mara, I took your lantern right up to the attic. Even the squeaky step didn’t scare me! — Mitya"]],
	[["Огонь? Ян увёз его за мыс. А нам оставил семена. Вот, гляди, уже взошли.","The flame? Jan took it past the cape. Left us seeds, though. Look at those shoots."],["Взошёл горох. Дети спорят, какого цвета он будет утром. — Ася","The peas are up. The children wonder what colour morning will make them. — Asya"]],
	[["В ту зиму Ян нёс огонь через разлив. Из трёх лодок вернулась одна.","Jan carried fire across this flood one winter. Only one boat came home."],["Теперь у нас видно, где кончаются доски причала. Заходи на уху. — Лоцман","We can see the edge of the pier again. Come back for fish soup. — The pilot"]],
	[["Стекло заказал Ян. Двойные стенки, чтобы ни одна капля не достала до пламени.","Jan ordered double glass. Not a single drop could reach the flame."],["Я выдула тебе запасное стекло. Если уронишь — заходи ещё. — Рада","I blew you a spare chimney. Drop this one and you’ll have to visit again. — Rada"]],
	[["Все письма из города об одном: «Пожалуйста, не открывайте колпак». Последнее пришло из роддома.","Every letter had the same plea: “Keep the dome shut.” The last one came from the maternity ward."],["Все письма дошли. Даже то, где вместо адреса нарисован кот. — Курьер","Every letter arrived. Even the one addressed to a drawing of a cat. — The courier"]],
	[["«Огня хватит всем». Помнишь, Ян? Мы оба тогда так думали.","“There’s enough fire for everyone.” Remember, Jan? We both believed it then."],["На первом маяке теперь дежурю я. Младшая сестра пока просто машет кораблям. — Лия","I keep the first beacon now. My little sister just waves at ships. — Lia"]],
	[["Я помню ту лодку, Ян. Ты до сих пор держишься за её борт.","I remember that boat, Jan. You’re still holding on to its side."],["Завтра разрешу часам опоздать. На целую минуту. — Часовщик","Tomorrow the clocks may run late. A whole minute. — The clockmaker"]],
	[["Ян снял рукавицы. «Скажи им сама, Мара. Они доверили мне своих детей».","Jan took off his gloves. “You tell them, Mara. They trusted me with their children.”"],["Окно в палате выходит на восток. Приходите оба. — Дежурная сестра","The ward window faces east. Come visit, both of you. — The night nurse"]]]
const ENDINGS = [
	["Первое утро Мара проспала. Митька сам разжёг у ворот один из восьми очагов. Под навесом лавки звякнули подписанные фонари: пора учить следующую смену.","Mara slept through the first sunrise. Mitya lit one of the eight hearths at the gate himself. The named lamps chimed on her awning. Time to teach the next shift."],
	["Очаг остался у детских кроватей. На рассвете Ян повёл Тихоню в первый рейс под новым синим навесом. Впервые за много лет Мара осталась дома и поставила чайник на двоих.","They kept the hearth by the cradles. At first light Jan took Mallow out under her new blue canopy. For the first time in years Mara stayed home and put the kettle on for two."]]
const TOOLS = [["Щипцы","Tongs"],["Мехи","Bellows"],["Фонарь","Lantern"]]
const TOOL_HELP = [
	["Убери одну обычную фишку или заглуши колокол.","Lift one plain tile, or silence the bell."],
	["Сдвинь весь ряд вправо. Крайняя фишка вернётся слева.","Slide a row right. The last tile wraps to the left."],
	["Преврати обычную фишку в уголь.","Turn a plain tile into a coal."]]
const RELICS = [
	[["Медный напёрсток","Copper Thimble"],["Собери щиты и получи ещё 2 брони. Сколько урона примет броня, столько же получит враг.","Shields grant 2 extra armour. Blocked damage hits back."]],
	[["Оловянное зеркало","Tin Mirror"],["Набери 3 брони за ход, и зеркало вернёт инструменту 1 заряд.","Each 3 armour gained adds a drop of charge."]],
	[["Глаз стеклодува","Glassblower’s Eye"],["Создай особую фишку и получи 3 заряда. Призма ещё и восстановит 4 здоровья.","Making a special gives 3 charge. A prism also heals 4."]],
	[["Пружина эха","Echo Spring"],["Когда падающие фишки снова складываются в ряд, пружина бьёт врага ещё на 4 урона.","If falling tiles make another match, the foe takes 4 extra damage. Each new cascade can strike again."]],
	[["Красная спичка","Scarlet Match"],["Если у Мары осталось 14 здоровья или меньше, каждый уголь наносит 4 урона вместо 2.","At 14 health or less, each coal deals 4 damage instead of 2."]],
	[["Треснувшая чашка","Cracked Cup"],["4 угля: −3 здоровья, +5 урона. Лишнее лечение при полном здоровье обжигает врага.","4 coals cost 3 health for 5 damage. Spare healing burns the enemy."]],
	[["Складная рукоять","Folding Grip"],["Инструмент возвращает 2 заряда и наносит 3 урона.","Tools refund 2 charge and deal 3 damage."]],
	[["Ключ часовщика","Clock Key"],["Особая фишка задержит удар на один ход. Срабатывает раз между ударами.","Making a special delays the strike by one turn."]],
	[["Сушёный чабрец","Dried Thyme"],["Лечение сверх полного здоровья превращается в броню.","Healing past full health becomes armour."]],
	[["Счёты лавочника","Shopkeeper’s Abacus"],["Каждая собранная шестерня ещё и наносит 1 урон.","Every gear you match also deals 1 damage."]],
	[["Маслёнка","Oil Can"],["В начале каждого боя инструмент получает 6 заряда.","Start every fight with 6 extra charge."]],
	[["Латунная пряжка","Brass Buckle"],["После удара половина неизрасходованной брони остаётся.","After a strike, half of your unused armour stays."]],
	[["Кремень","Flint"],["Пока у Мары нет брони, каждый уголь наносит на 1 урон больше.","While Mara has no armour, each coal deals 1 more damage."]],
	[["Бумажная вертушка","Paper Pinwheel"],["Каждая новая особая фишка даёт 2 брони и наносит 2 урона.","Each special you make grants 2 armour and deals 2 damage."]],
	[["Жестянка Яна","Jan’s Wick Tin"],["После каждой победы Мара восстанавливает 4 здоровья.","Mara recovers 4 health after every victory."]],
	[["Копилка-черепашка","Tortoise Bank"],["+2 монеты за каждую победу. В кузнице всё дешевле на 1.","Earn 2 coins per victory. Forge prices drop by 1."]]]
const RELIC_EXAMPLES = [
	["Три щита дают 5 брони вместо 3.","Three shields grant 5 armour instead of 3."],
	["Собери 6 брони — получишь 2 заряда.","Gain 6 armour to recover 2 charge."],
	["Создай призму: +3 заряда и до 4 здоровья.","Make a prism for 3 charge and up to 4 health."],
	["Два каскада после обмена — ещё 8 урона.","Two follow-up cascades deal 8 extra damage."],
	["Тройка углей снимет у врага 12 здоровья вместо 6.","At 14 health, three coals deal 12 instead of 6."],
	["Собери 4 угля: ещё 5 урона ценой 3 здоровья.","Match 4 coals for 5 extra damage at a cost of 3 health."],
	["Из 6 зарядов за ход вернутся 2.","Spend 6 charge on a tool and get 2 back."],
	["Удар уже близко? Создай особую фишку, и враг пропустит такт.","Strike due next turn? Make a special to buy one more turn."],
	["Здоровье полное, а собрал 3 листа? Получишь 3 брони.","At full health, three leaves become 3 armour."],
	["Тройка шестерён: 3 монеты и 3 урона.","Three gears: 3 coins and 3 damage."],
	["Бой начинается с одним готовым применением инструмента.","Every fight starts with a tool use ready."],
	["Было 8 брони, удар на 4: останется 2.","8 armour against a 4 strike leaves 2."],
	["Без брони тройка углей наносит 9 урона вместо 6.","With no armour, three coals deal 9 instead of 6."],
	["Луч из четырёх углей: ещё 2 урона и 2 брони.","A four-coal beam adds 2 damage and 2 armour."],
	["Пять побед за маршрут — до 20 здоровья.","Five wins on a road restore up to 20 health."],
	["Аптечка за 2 монеты вместо 3.","Medicine costs 2 coins instead of 3."]]
const COLORS = [["угли","coals"],["щиты","shields"],["листья","leaves"],["капли","drops"],["шестерни","gears"]]
const COLOR_HELP = [
	["Угли • 2 урона за фишку","Coals • 2 damage per tile"],["Щиты • 1 броня за фишку","Shields • 1 armour per tile"],
	["Листья • 1 здоровье за фишку","Leaves • 1 health per tile"],["Капли • 1 заряд за фишку","Drops • 1 charge per tile"],
	["Шестерни • одна монета за каждую","Gears • 1 coin each"]]


