extends RefCounted

const CURRENT_DATE: String = "14.03.2026"
const CURRENT_DAY: int = 14
const CURRENT_MONTH: int = 3
const CURRENT_YEAR: int = 2026

const BLACKLIST: Array[String] = ["Козлов", "Петренко"]


static func get_blacklist() -> Array[String]:
	return BLACKLIST.duplicate()


static func _parse_date(date_str: String) -> Dictionary:
	var parts: PackedStringArray = date_str.split(".")
	if parts.size() != 3:
		return {"day": 1, "month": 1, "year": 2000}
	return {
		"day": int(parts[0]),
		"month": int(parts[1]),
		"year": int(parts[2]),
	}


static func _calc_age(birth_date_str: String) -> int:
	var b: Dictionary = _parse_date(birth_date_str)
	var by: int = int(b["year"])
	var bm: int = int(b["month"])
	var bd: int = int(b["day"])
	var age: int = CURRENT_YEAR - by
	if bm > CURRENT_MONTH or (bm == CURRENT_MONTH and bd > CURRENT_DAY):
		age -= 1
	return age


static func _is_expired(valid_until_str: String) -> bool:
	var d: Dictionary = _parse_date(valid_until_str)
	var ey: int = int(d["year"])
	var em: int = int(d["month"])
	var ed: int = int(d["day"])
	if ey < CURRENT_YEAR:
		return true
	if ey > CURRENT_YEAR:
		return false
	if em < CURRENT_MONTH:
		return true
	if em > CURRENT_MONTH:
		return false
	return ed < CURRENT_DAY


static func _parse_minutes(hhmm: String) -> int:
	var parts: PackedStringArray = hhmm.split(":")
	if parts.size() != 2:
		return 0
	return int(parts[0]) * 60 + int(parts[1])


static func _is_restricted_item(item: String) -> bool:
	var lower: String = item.to_lower()
	return lower.contains("энергетик") or lower.contains("сигарет")


static func evaluate(v: Dictionary, night: int) -> Dictionary:
	var passport: Dictionary = v["passport"]
	var look: Dictionary = v["look"]
	var bill: Dictionary = v["bill"]
	var item: String = String(v["item"])
	var arrival_time: String = String(v["arrival_time"])

	# 1. Age < 18 on CURRENT_DATE and item in [энергетик, сигареты]
	var birth_date: String = String(passport["birth_date"])
	var age: int = _calc_age(birth_date)
	if age < 18 and _is_restricted_item(item):
		return {
			"ok": false,
			"reason": "ОШИБКА: Покупателю нет 18 лет (%d г., товар: %s)" % [age, item],
		}

	# 2. Passport expired
	var valid_until: String = String(passport["valid_until"])
	if _is_expired(valid_until):
		var exp_d: Dictionary = _parse_date(valid_until)
		var exp_year: int = int(exp_d["year"])
		if exp_year < CURRENT_YEAR:
			return {
				"ok": false,
				"reason": "ОШИБКА: Паспорт просрочен в %d году" % exp_year,
			}
		return {
			"ok": false,
			"reason": "ОШИБКА: Паспорт просрочен (%s)" % valid_until,
		}

	# 3. (night >= 2) currency != "РУБЛЕЙ" or series not in [АА, БВ]
	if night >= 2:
		var currency_text: String = String(bill["currency_text"])
		var series: String = String(bill["series"])
		var amount: int = int(bill["amount"])
		if currency_text != "РУБЛЕЙ":
			return {
				"ok": false,
				"reason": "ОШИБКА: Поддельная купюра «%d %s»" % [amount, currency_text],
			}
		if not (series.begins_with("АА") or series.begins_with("БВ")):
			return {
				"ok": false,
				"reason": "ОШИБКА: Поддельная купюра (серия %s)" % series,
			}

	# 4. (night >= 2) hood and arrival_time >= 02:00
	if night >= 2:
		var has_hood: bool = bool(look["hood"])
		if has_hood and _parse_minutes(arrival_time) >= 120:
			return {
				"ok": false,
				"reason": "ОШИБКА: После 02:00 запрещено обслуживать в капюшоне",
			}

	# 5. (night >= 3) look does not match passport marks (glasses/mustache)
	if night >= 3:
		var marks: String = String(passport["marks"])
		var has_glasses: bool = bool(look["glasses"])
		var has_mustache: bool = bool(look["mustache"])
		if marks == "очки":
			if not has_glasses:
				return {
					"ok": false,
					"reason": "ОШИБКА: Несовпадение примет (в паспорте «очки», клиент без очков)",
				}
			if has_mustache:
				return {
					"ok": false,
					"reason": "ОШИБКА: Несовпадение примет (в паспорте «очки», но у клиента усы)",
				}
		elif marks == "усы":
			if not has_mustache:
				return {
					"ok": false,
					"reason": "ОШИБКА: Несовпадение примет (в паспорте «усы», клиент без усов)",
				}
			if has_glasses:
				return {
					"ok": false,
					"reason": "ОШИБКА: Несовпадение примет (в паспорте «усы», но клиент в очках)",
				}
		else:
			if has_glasses:
				return {
					"ok": false,
					"reason": "ОШИБКА: Несовпадение примет (в паспорте «без примет», клиент в очках)",
				}
			if has_mustache:
				return {
					"ok": false,
					"reason": "ОШИБКА: Несовпадение примет (в паспорте «без примет», клиент с усами)",
				}

	# 6. (night >= 3) surname is on the blacklist
	if night >= 3:
		var surname: String = String(passport["surname"])
		if surname in BLACKLIST:
			return {
				"ok": false,
				"reason": "ОШИБКА: Фамилия %s в чёрном списке" % surname,
			}

	return {"ok": true, "reason": ""}


static func _make_visitor(
	id: String,
	night: int,
	arrival_time: String,
	full_name: String,
	surname: String,
	birth_date: String,
	valid_until: String,
	number: String,
	marks: String,
	hood: bool,
	glasses: bool,
	mustache: bool,
	scarf: bool,
	hat: bool,
	jacket_color: Color,
	item: String,
	currency_text: String,
	series: String,
	amount: int,
	line: String,
	is_inspector: bool = false,
	offers_bribe: bool = false
) -> Dictionary:
	return {
		"id": id,
		"night": night,
		"arrival_time": arrival_time,
		"passport": {
			"full_name": full_name,
			"surname": surname,
			"birth_date": birth_date,
			"valid_until": valid_until,
			"number": number,
			"marks": marks,
		},
		"look": {
			"hood": hood,
			"glasses": glasses,
			"mustache": mustache,
			"scarf": scarf,
			"hat": hat,
			"jacket_color": jacket_color,
		},
		"item": item,
		"bill": {
			"currency_text": currency_text,
			"series": series,
			"amount": amount,
		},
		"line": line,
		"is_inspector": is_inspector,
		"offers_bribe": offers_bribe,
	}


static func get_all_visitors() -> Array[Dictionary]:
	var list: Array[Dictionary] = [
		# ── NIGHT 1 ──
		_make_visitor(
			"n1_student", 1, "00:15",
			"Смирнов Артём Олегович", "Смирнов",
			"12.05.2003", "12.05.2030", "4518 204911", "без примет",
			false, false, false, true, false, Color(0.22, 0.35, 0.56),
			"энергетик", "РУБЛЕЙ", "АА", 500,
			"Дай энергетик, пожалуйста... всю ночь к зачёту готовлюсь."
		),
		_make_visitor(
			"n1_teen", 1, "01:05",
			"Морозов Даня Андреевич", "Морозов",
			"19.07.2009", "19.07.2030", "4524 619032", "без примет",
			false, false, false, false, true, Color(0.55, 0.20, 0.20),
			"сигареты", "РУБЛЕЙ", "БВ", 200,
			"Пачку сигарет, будь добр. Паспорт вот, всё ровно."
		),
		_make_visitor(
			"n1_taxi", 1, "01:55",
			"Сидоров Борис Петрович", "Сидоров",
			"03.11.1978", "03.11.2028", "4509 381744", "усы",
			false, false, true, false, true, Color(0.24, 0.25, 0.29),
			"кофе и сухарики", "РУБЛЕЙ", "АА", 500,
			"Кофе покрепче и сухариков пачку. Смена до самого утра."
		),
		_make_visitor(
			"n1_expired", 1, "02:45",
			"Маркова Ольга Викторовна", "Маркова",
			"22.09.1994", "10.08.2024", "4511 772309", "очки",
			false, true, false, true, false, Color(0.45, 0.24, 0.45),
			"энергетик", "РУБЛЕЙ", "БВ", 500,
			"Энергетик, пожалуйста. Очень тороплюсь домой."
		),
		_make_visitor(
			"n1_guard", 1, "03:35",
			"Крюков Геннадий Иванович", "Крюков",
			"08.01.1982", "08.01.2029", "4515 901234", "без примет",
			false, false, false, false, true, Color(0.16, 0.22, 0.19),
			"лапша", "РУБЛЕЙ", "АА", 100,
			"Лапшу быстрого приготовления, сосед. Замёрз на обходе."
		),

		# ── NIGHT 2 ──
		_make_visitor(
			"n2_courier", 2, "00:15",
			"Волков Максим Денисович", "Волков",
			"17.04.1999", "17.04.2030", "4520 554120", "без примет",
			true, false, false, false, false, Color(0.75, 0.55, 0.12),
			"энергетик", "РУБЛЕЙ", "БВ", 500,
			"Дождь льёт как из ведра, капюшон не снимаю. Энергетик, пожалуйста."
		),
		_make_visitor(
			"n2_fake_dubli", 2, "01:05",
			"Белов Кирилл Павлович", "Белов",
			"04.06.1991", "04.06.2029", "4516 112233", "без примет",
			false, false, false, true, false, Color(0.28, 0.32, 0.38),
			"сигареты", "ДУБЛЕЙ", "АА", 1000,
			"Пачку сигарет, будь добр. Сдачу с тысячи найдёшь?"
		),
		_make_visitor(
			"n2_nurse", 2, "01:55",
			"Соколова Наталья Юрьевна", "Соколова",
			"29.10.1992", "29.10.2028", "4517 440891", "очки",
			false, true, false, true, false, Color(0.20, 0.48, 0.50),
			"кофе", "РУБЛЕЙ", "АА", 200,
			"Доброй ночи. Горячий кофе с собой, после дежурства валюсь с ног."
		),
		_make_visitor(
			"n2_hood_late", 2, "02:45",
			"Хакимов Руслан Тимурович", "Хакимов",
			"11.12.1996", "11.12.2028", "4519 778812", "без примет",
			true, false, false, false, false, Color(0.18, 0.19, 0.24),
			"кофе", "РУБЛЕЙ", "БВ", 200,
			"Кофе налей быстрее, на улице дубак."
		),
		_make_visitor(
			"n2_bribe_hood", 2, "03:35",
			"Чернов Вадим Артурович", "Чернов",
			"05.02.1988", "15.05.2023", "4510 663301", "очки",
			true, true, false, false, false, Color(0.14, 0.14, 0.16),
			"сигареты", "РУБЛЕЙ", "АА", 500,
			"Да знаю я, просрочен паспорт и время позднее... Возьми 500₽ сверху и забудь.",
			false, true
		),

		# ── NIGHT 3 ──
		_make_visitor(
			"n3_valid", 3, "00:15",
			"Громов Фёдор Николаевич", "Громов",
			"14.08.1980", "14.08.2027", "4512 908761", "усы",
			false, false, true, false, true, Color(0.32, 0.25, 0.18),
			"кофе и сухарики", "РУБЛЕЙ", "БВ", 500,
			"Доброй ночи. Кофе и сухариков в дорогу, рейс ещё длинный."
		),
		_make_visitor(
			"n3_series_xx", 3, "01:05",
			"Лосев Денис Игоревич", "Лосев",
			"20.03.1995", "20.03.2031", "4521 339011", "без примет",
			false, false, false, true, false, Color(0.24, 0.40, 0.30),
			"энергетик", "РУБЛЕЙ", "ХХ", 1000,
			"Энергетик мне. На серию купюры не смотри — накину 500₽ сверху, договорились?",
			false, true
		),
		_make_visitor(
			"n3_mismatch", 3, "01:55",
			"Зайцев Павел Сергеевич", "Зайцев",
			"07.11.1993", "07.11.2030", "4519 415263", "без примет",
			false, true, false, false, false, Color(0.38, 0.22, 0.22),
			"сигареты", "РУБЛЕЙ", "АА", 200,
			"Пачку сигарет, пожалуйста. Очки? А, это я просто для стиля ношу."
		),
		_make_visitor(
			"n3_blacklist", 3, "02:45",
			"Петренко Виктор Алексеевич", "Петренко",
			"30.01.1987", "30.01.2029", "4514 827364", "без примет",
			false, false, false, false, true, Color(0.26, 0.26, 0.32),
			"лапша", "РУБЛЕЙ", "АА", 100,
			"Лапши заварить надо, продай пачку по-быстрому."
		),
		_make_visitor(
			"n3_inspector", 3, "03:35",
			"Правдин Игорь Семёнович", "Правдин",
			"18.06.1975", "18.06.2032", "4508 100200", "очки",
			false, true, false, true, false, Color(0.16, 0.20, 0.28),
			"лапша", "РУБЛЕЙ", "БВ", 100,
			"Холодно у вас тут... Смотри внимательно, не ошибись с проверкой! Лапшу мне, будь любезен.",
			true, false
		),
	]
	return list


static func get_visitors_for_night(night: int) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for v: Dictionary in get_all_visitors():
		if int(v["night"]) == night:
			res.append(v)
	return res
