extends RefCounted

# These indices are saved during a fight and identify the matching portrait.
enum { ROOK, BOAR, CRAB, SNAIL, MAGPIE, TOAD, OWL, LYNX }
const ART_START := 40
const NAMES := [
	["Печной грач","Chimney Rook"], ["Репейный вепрь","Burr Boar"],
	["Клешняр","Rivet Crab"], ["Ледяная улитка","Frost Snail"],
	["Сорока-почтарка","Mail Magpie"], ["Масляная жаба","Oil Toad"],
	["Заводная сипуха","Clockwork Owl"], ["Зеркальная рысь","Mirror Lynx"]]
const INTENTS := [
	["Плюнет искрами","Spits sparks"], ["Идёт на таран","About to charge"],
	["Замах клешнёй","Winds up its claw"], ["Ледяной скол","Ice splinter"],
	["Метит в кошель","Eyes your purse"], ["Тянется к заряду","Siphons charge"],
	["Отбивает такт","Strikes the hour"], ["За зеркалом","Behind the mirror"]]
const TACTICS := [
	["Собери 3 капли до удара. Мокрый клюв наносит на 3 урона меньше.","Gather 3 drops before the strike to cool its beak and cut 3 damage."],
	["Собери 3 щита до удара. Вепрь налетит на них и потеряет 4 здоровья.","Gather 3 shields before the strike. The boar charges into them and loses 4 health."],
	["Примени инструмент. Отдача бьёт краба на 6. После удара он снова поднимет клешню.","Use a tool to knock the claw back for 6 damage. The crab raises it again after striking."],
	["Первый каскад между ударами ранит улитку на 3 и раскалывает ещё одну льдину, если остался лёд.","Your first cascade between strikes deals 3 damage and breaks an extra patch of ice if any remain."],
	["Сорока утащит до 3 монет при ударе. Собери 3 шестерни заранее, и она отвлечётся.","She takes up to 3 coins when she strikes. Gather 3 gears first to distract her."],
	["При ударе жаба выпьет до 3 капель заряда. Собери 3 угля, чтобы отпугнуть её.","The toad drains up to 3 charge when it strikes. Gather 3 coals to scare it off."],
	["Создай особую фишку. Следующий удар сипуха отсчитает вхолостую.","Make a special tile. The owl still counts its next beat, but the strike deals no damage."],
	["Зеркало гасит до 3 урона от углей за ход. Собери два цвета одним ходом, чтобы разбить его до удара рыси.","The mirror absorbs up to 3 coal damage per turn. Clear two colours in one turn to break it until the lynx strikes."]]
const COUNTERS := [
	["Клюв остыл","Beak cooled"], ["Вепрь налетел на щит · −4","Boar hit the shield · −4"],
	["Отдача клешни · −6","Claw knocked back · −6"], ["Треск раковины · −3","Shell cracked · −3"],
	["Сорока отвлеклась","Magpie distracted"], ["Жаба отпрянула","Toad driven back"],
	["Холостой такт","An empty beat"], ["Зеркало разбито","Mirror shattered"]]
const HINTS := [
	["3 капли остудят клюв. Удар ослабнет на 3.","Gather 3 drops to cut the strike by 3."],
	["Собери 3 щита. Вепрь налетит на них и получит 4 урона.","Gather 3 shields to turn the charge back for 4 damage."],
	["Примени инструмент. Клешня ударит самого краба на 6.","Use a tool to turn the claw back for 6 damage."],
	["Каскад расколет льдину и ранит улитку на 3.","A cascade deals 3 damage and breaks a patch of ice."],
	["Собери 3 шестерни, пока сорока не стащила 3 монеты.","Gather 3 gears before the magpie steals 3 coins."],
	["Собери 3 угля, пока жаба не выпила 3 капли заряда.","Gather 3 coals before the toad drains 3 charge."],
	["Создай особую фишку, и следующий удар пройдёт впустую.","Make a special tile to blank the next strike."],
	["Зеркало гасит до 3 урона от углей. Два цвета за ход разобьют его.","The mirror absorbs 3 coal damage. Two colours in one turn break it."]]

# Resolve the whole move once. A counter stays spent until the next enemy strike.
static func countered(id:int,totals:Array,waves:int,used_tool:bool,specials:int) -> bool:
	match id:
		ROOK: return totals[3]>=3
		BOAR: return totals[1]>=3
		CRAB: return used_tool
		SNAIL: return waves>1
		MAGPIE: return totals[4]>=3
		TOAD: return totals[0]>=3
		OWL: return specials>0
		LYNX: return totals.count(0)<=3
	return false
