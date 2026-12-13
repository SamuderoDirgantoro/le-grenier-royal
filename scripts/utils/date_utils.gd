class_name DateUtils
extends RefCounted
## Konversi total_days → display string.
## 1 hari game = 1 detik real time @ speed 1x.
## Year = 365 hari, Month = 30 hari.

const DAYS_PER_MONTH: int = 30
const DAYS_PER_YEAR: int = 365

static func format_date(total_days: int) -> String:
	var years: int = floori(float(total_days) / float(DAYS_PER_YEAR))
	var remainder_days: int = total_days % DAYS_PER_YEAR
	var months: int = floori(float(remainder_days) / float(DAYS_PER_MONTH))
	var days: int = (remainder_days % DAYS_PER_MONTH) + 1

	if years > 0:
		return "Year %d, Month %d, Day %d" % [years + 1, months + 1, days]
	elif months > 0:
		return "Month %d, Day %d" % [months + 1, days]
	else:
		return "Day %d" % days
