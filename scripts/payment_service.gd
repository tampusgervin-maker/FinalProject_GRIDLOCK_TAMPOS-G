extends Node
## Autoload "Payments": buying coin packs with real money.
##
## IMPORTANT: this ships in DEMO MODE. Nothing is charged; a "purchase" just
## succeeds after a short delay so you can test the shop flow.
##
## To accept real money you must connect a real store/payment provider:
##   - Android: Google Play Billing (Godot Android plugin)
##   - iOS/macOS: Apple In-App Purchase (StoreKit plugin)
##   - Steam: Steam microtransactions
##   - Web/desktop outside stores: a payment provider (e.g. Stripe Checkout)
##     driven by YOUR server.
## Never collect card or bank details inside the game itself, and only grant
## coins after the purchase is verified (ideally server-side receipt check).
## Implement that in _start_platform_purchase() and emit the two signals below.

signal purchase_succeeded(product_id: String, coins: int)
signal purchase_failed(product_id: String, reason: String)

## Set to false once _start_platform_purchase() is implemented.
var demo_mode := true

const PRODUCTS := {
	"coins_10": {"coins": 10, "label": "10 coins", "price": "$0.99"},
	"coins_30": {"coins": 30, "label": "30 coins", "price": "$2.49"},
	"coins_80": {"coins": 80, "label": "80 coins", "price": "$5.99"},
}


func purchase(product_id: String) -> void:
	if not PRODUCTS.has(product_id):
		purchase_failed.emit(product_id, "Unknown product.")
		return

	if demo_mode:
		await get_tree().create_timer(0.4).timeout
		purchase_succeeded.emit(product_id, PRODUCTS[product_id]["coins"])
	else:
		_start_platform_purchase(product_id)


func _start_platform_purchase(product_id: String) -> void:
	# TODO: call your store SDK here, verify the receipt, then emit
	# purchase_succeeded(product_id, PRODUCTS[product_id]["coins"])
	# or purchase_failed(product_id, "reason").
	push_warning("Payments: platform purchase not implemented.")
	purchase_failed.emit(product_id, "Real payments are not set up yet.")
