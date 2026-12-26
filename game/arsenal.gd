class_name Arsenal
extends Resource

const NAMES := ["Разводной ключ","Револьвер","Пистолет-пулемёт","Дробовик","Винтовка"]
const AMMO := ["Ближний бой","Револьверные патроны","Пистолетные патроны","Картечь","Винтовочные патроны"]
const SFX := ["pipe","revolver","smg","shotgun","rifle"]
const CLIP := [0,6,30,5,8]
const DAMAGE := [43,38,16,15,85]
const KICK := [.05,.065,.022,.1,.07]
const SPREAD := [0.0,.008,.035,.092,.003]
const DELAY := [.53,.32,.092,.83,.68]
const RELOAD := [0.0,1.32,1.45,1.8,1.55]
const POWER := ["Электрошок","Испепеление","Телекинез"]
const COST := [22,30,15]
const GLOW := ["arc","flame","psy"]
const GOODS := ["Аптечка","Инъекция ЕВЫ","Патроны к револьверу ×12","Патроны к ПП ×30","Картечь ×8","Патроны к винтовке ×8"]
const DETAILS := [
	"Восстанавливает 60 единиц здоровья. Используйте клавишу F.",
	"Восполняет 70 единиц ЕВЫ. Для инъекции нажмите V.",
	"Две обоймы для револьвера. Точный выстрел в голову наносит двойной урон.",
	"Полный магазин для пистолета-пулемёта. Стреляйте очередями на средней дистанции.",
	"Восемь зарядов для дробовика. Подпустите врага ближе, чтобы попало больше дробин.",
	"Восемь винтовочных патронов. Хороший выбор для стрельбы через весь зал."]
const PRICE := [20,25,15,25,26,30]
const AMOUNT := [1,1,12,30,8,8]
const CAP := [9,9,96,240,64,80]

var ammo: Array = [0,6,30,5,8]
var supplies: Array = [3,3,36,90,20,24]
var money := 42

func add(i: int) -> bool:
	if supplies[i]>=CAP[i]: return false
	supplies[i] = mini(CAP[i],supplies[i]+AMOUNT[i])
	return true

func buy(i: int) -> String:
	if i<0 or i>=GOODS.size(): return ""
	if money<PRICE[i]: return "Недостаточно денег"
	if not add(i): return "Нет места"
	money -= PRICE[i]
	return "Покупка  •  "+GOODS[i]
