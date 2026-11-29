extends PanelContainer
## Voluntary result-screen offer; never constructed by the story or tutorial UI.
const Skins = preload("res://scripts/unit_skins.gd")
const Epic = preload("res://scripts/epic_theme.gd")
const Balance = preload("res://scripts/currency_balance.gd")
var service
var match_id := ""
var ad_offer := true
var duel_earned: Label
var watch: Button
var status: Label
func _ready() -> void:
	name = "DuelRewardedAd"
	add_theme_stylebox_override("panel", Epic.panel(14))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	add_child(stack)
	duel_earned = Label.new()
	duel_earned.name = "DuelShardReward"
	duel_earned.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	duel_earned.add_theme_color_override("font_color", Color("b6f5ba"))
	duel_earned.add_theme_font_size_override("font_size", 18)
	stack.add_child(duel_earned)
	var balance := Balance.new()
	balance.service = service
	stack.add_child(balance)
	watch = Button.new()
	watch.name = "WatchRewardedAd"
	watch.custom_minimum_size.y = 64
	Epic.button(watch, true, 18)
	watch.pressed.connect(_watch)
	stack.add_child(watch)
	status = Label.new()
	status.name = "RewardedAdStatus"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 17)
	status.add_theme_color_override("font_color", Color("e0d5ed"))
	stack.add_child(status)
	service.changed.connect(_refresh)
	service.wallet.changed.connect(_refresh)
	tree_exiting.connect(func(): service.leave_result(match_id))
	_refresh()

func _watch() -> void:
	if service.state == "pending_save": service.retry_pending()
	else: service.request_reward(match_id)
	_refresh()

func _refresh() -> void:
	var credited: int = service.duel_payout(match_id)
	var pending: int = service.pending_duel_payout(match_id)
	duel_earned.visible = credited > 0 or pending > 0
	duel_earned.text = Skins.text(["+%d odłamków za pojedynek", "+%d shards for the duel"]) % credited if credited > 0 else Skins.text(["+%d odłamków czeka na zapis", "+%d shards are waiting to be saved"]) % pending
	watch.visible = ad_offer
	status.visible = ad_offer
	if not ad_offer:
		return
	watch.text = Skins.text(["OBEJRZYJ REKLAMĘ • +50 ODŁAMKÓW", "WATCH AD • +50 MEMORY SHARDS"])
	watch.disabled = false
	if match_id in service.wallet.rewarded_matches:
		watch.text = Skins.text(["NAGRODA ODEBRANA • +50", "REWARD COLLECTED • +50"])
		watch.disabled = true
		status.text = Skins.text(["Odłamki zapisano na koncie. Wydasz je na stroje w menu.", "Shards are saved to your account. Spend them on costumes in the menu."])
	elif service.state == "pending_save":
		watch.text = Skins.text(["ZAPISZ NAGRODĘ PONOWNIE", "RETRY SAVING REWARD"])
		status.text = Skins.text(["Nagroda jest potwierdzona. Sprawdź wolne miejsce i ponów zapis.", "Your reward is confirmed. Check free storage and retry saving."])
	elif service.state in ["loading", "showing"]:
		watch.disabled = true
		watch.text = Skins.text(["ŁADOWANIE REKLAMY…", "LOADING AD…"]) if service.state == "loading" else Skins.text(["REKLAMA TRWA…", "AD PLAYING…"])
		status.text = Skins.text(["Możesz wrócić do menu podczas ładowania.", "You can return to the menu while the ad loads."])
	elif service.wallet.load_failed:
		watch.disabled = true
		status.text = Skins.text(["Portfel wymaga odzyskania zapisu. Reklama jest niedostępna.", "Your wallet save needs recovery. Ads are unavailable."])
	elif not service.wallet.can_reward(match_id):
		watch.disabled = true
		status.text = Skins.text(["Portfel jest pełny. Wydaj odłamki na stroje.", "Your wallet is full. Spend shards on costumes."])
	elif not service.supported():
		watch.disabled = true
		match service.ad_availability():
			"not_configured":
				status.text = Skins.text(["Reklamy nie są skonfigurowane w tym wydaniu.", "Ads are not configured for this release."])
			"bridge_missing":
				status.text = Skins.text(["System Android nie uruchomił modułu reklam. Odłamki za pojedynek są naliczane osobno.", "Android could not start the ad module. Duel shards are awarded separately."])
			_:
				status.text = Skins.text(["Reklamy z nagrodą są dostępne na Androidzie.", "Rewarded ads are available on Android."])
	elif service.state == "unavailable":
		status.text = Skins.text(["Nie udało się wczytać reklamy. Sprawdź połączenie lub spróbuj później.", "Ad could not load. Check your connection or try again later."])
	elif service.state == "skipped":
		status.text = Skins.text(["Reklamę zamknięto bez nagrody. Możesz spróbować ponownie.", "Ad closed without a reward. You may try again."])
	else:
		status.text = Skins.text(["Dobrowolna reklama. Jedna nagroda za ukończony pojedynek.", "Optional ad. One reward per completed duel."])
	if service.supported() and service.provider.test_mode():
		status.text += " " + Skins.text(["Reklama testowa.", "Test ad."])
