class_name PurchaseVerifier
extends RefCounted
## RC billing P1-3 / P1-4 — on-device purchase AUTHENTICITY check (client v1; a server check is owner decision D-B6).
##
## Google Play signs every purchase: `Purchase.getOriginalJson()` is the signed data, `Purchase.getSignature()` the
## Base64 signature, made with the app's Play licensing key pair (Play Console → Monetization setup → "Licensing": the
## Base64-encoded RSA PUBLIC key, an X.509 SubjectPublicKeyInfo — public, not a secret).
## ALGORITHM: RSASSA-PKCS1-v1_5 (Purchase reference, quoted in build/release_sprint/t062b/BILLING_RESEARCH.md) with SHA-1,
## i.e. Java "SHA1withRSA" over the UTF-8 bytes of originalJson — the algorithm of Google's Play Billing sample
## `Security.java`. The hash (SHA-1) is NOT quoted verbatim from a current official page in this repo → OPEN until the
## A36 licence-tester purchase verifies (a mismatch fails CLOSED: no grant / ack, Play refunds the unacknowledged payment).
##
## KEY SOURCE: project setting `squishy/billing/play_license_public_key` (owner adds it to project.godot from Play Console;
## not set today). No / unparsable key → `has_key()` false → BillingService grants NOTHING and offers nothing, and the
## release gate blocks a paid-flag build (tools/release/release_readiness.gd). The key is never written by game code.
##
## BINDING: a valid signature is not enough — the signed JSON must name this app's package (`squishy/release/
## android_package_id`), the purchase's token and the product being granted, must not be PENDING (JSON purchaseState 4,
## as `Purchase.getPurchaseState()` maps it) and must have quantity 1 (multi-quantity stays OFF in Play Console).
## Nothing here is logged or persisted (originalJson holds the order id + token).

const SETTING_PUBLIC_KEY: String = "squishy/billing/play_license_public_key"
const SETTING_PACKAGE_ID: String = "squishy/release/android_package_id"
## Play's originalJson purchaseState for a pending payment (Purchase.getPurchaseState: 4 → PENDING, else PURCHASED).
const JSON_STATE_PENDING: int = 4
const HASH: HashingContext.HashType = HashingContext.HASH_SHA1

enum Verdict { OK, NO_KEY, NO_SIGNATURE, BAD_SIGNATURE, BAD_JSON, MISMATCH, QUANTITY }

var _key: CryptoKey = null
var _package: String = ""


func _init(public_key_base64: String = "", package_id: String = "") -> void:
	_key = parse_public_key(public_key_base64)
	_package = package_id.strip_edges()


## The production verifier: key + package from the project settings (read once, when BillingService is created).
static func from_project() -> PurchaseVerifier:
	return PurchaseVerifier.new(configured_key(), String(ProjectSettings.get_setting(SETTING_PACKAGE_ID, "")))


static func configured_key() -> String:
	var value: Variant = ProjectSettings.get_setting(SETTING_PUBLIC_KEY, "")
	return String(value) if typeof(value) == TYPE_STRING else ""


## A usable key AND a package name to bind to. False → no purchase can be granted.
func has_key() -> bool:
	return _key != null and not _package.is_empty()


## Play's Base64 SubjectPublicKeyInfo (whitespace allowed) → CryptoKey, or null (empty / not Base64 / not a DER
## SEQUENCE / not a public key). Pre-validated so a bad value fails quietly instead of printing engine errors.
static func parse_public_key(base64_key: String) -> CryptoKey:
	var body: String = _compact(base64_key)
	if not _is_base64(body):
		return null
	var der: PackedByteArray = Marshalls.base64_to_raw(body)
	if der.size() < 64 or der[0] != 0x30:
		return null
	var lines: PackedStringArray = PackedStringArray()
	for i in range(0, body.length(), 64):
		lines.append(body.substr(i, 64))
	var pem: String = "-----BEGIN PUBLIC KEY-----\n%s\n-----END PUBLIC KEY-----\n" % "\n".join(lines)
	var key := CryptoKey.new()
	if key.load_from_string(pem, true) != OK:
		return null
	return key


## PEM public key → the Base64 body (Play Console format). Used by tests to install a runtime TEST key.
static func base64_of_pem(pem: String) -> String:
	var body: String = ""
	for line: String in pem.split("\n"):
		if not line.begins_with("-----"):
			body += line.strip_edges()
	return body


## SHA1withRSA (RSASSA-PKCS1-v1_5) over the UTF-8 bytes of `signed_data`.
static func signature_valid(signed_data: String, signature_base64: String, key: CryptoKey) -> bool:
	var sig_text: String = _compact(signature_base64)
	if key == null or signed_data.is_empty() or not _is_base64(sig_text):
		return false
	var signature: PackedByteArray = Marshalls.base64_to_raw(sig_text)
	if signature.is_empty():
		return false
	return Crypto.new().verify(HASH, digest(signed_data), signature, key)


static func digest(text: String) -> PackedByteArray:
	var ctx := HashingContext.new()
	ctx.start(HASH)
	ctx.update(text.to_utf8_buffer())
	return ctx.finish()


## Verdict for one normalised purchase (BillingBackend normal form + `original_json` / `signature`) of `product_id`.
func check(purchase: Dictionary, product_id: String) -> Verdict:
	if not has_key():
		return Verdict.NO_KEY
	var signed_data: Variant = purchase.get("original_json", "")
	var signature: Variant = purchase.get("signature", "")
	if typeof(signed_data) != TYPE_STRING or typeof(signature) != TYPE_STRING \
			or String(signed_data).is_empty() or String(signature).is_empty():
		return Verdict.NO_SIGNATURE
	if not signature_valid(String(signed_data), String(signature), _key):
		return Verdict.BAD_SIGNATURE
	var parsed: Variant = JSON.parse_string(String(signed_data))
	if not parsed is Dictionary:
		return Verdict.BAD_JSON
	var json: Dictionary = parsed
	if String(json.get("packageName", "")) != _package:
		return Verdict.MISMATCH
	var token: String = String(purchase.get("token", ""))
	if token.is_empty() or String(json.get("purchaseToken", "")) != token:
		return Verdict.MISMATCH
	if not json_products(json).has(product_id):
		return Verdict.MISMATCH
	if _int_of(json.get("purchaseState", 0), -1) == JSON_STATE_PENDING:
		return Verdict.MISMATCH
	if _int_of(json.get("quantity", 1), -1) != 1:
		return Verdict.QUANTITY
	return Verdict.OK


## Product ids named by the signed JSON (`productIds` array, else the single `productId`).
static func json_products(json: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var many: Variant = json.get("productIds")
	if many is Array:
		for id: Variant in many:
			if typeof(id) == TYPE_STRING:
				out.append(String(id))
	var one: Variant = json.get("productId")
	if typeof(one) == TYPE_STRING and not String(one).is_empty() and not out.has(String(one)):
		out.append(String(one))
	return out


static func verdict_name(value: int) -> String:
	for key: String in Verdict.keys():
		if int(Verdict[key]) == value:
			return key
	return "VERDICT_%d" % value


## JSON number (float) / int → int; anything else → `fallback`.
static func _int_of(value: Variant, fallback: int) -> int:
	match typeof(value):
		TYPE_INT:
			return value
		TYPE_FLOAT:
			var number: float = value
			if is_nan(number) or is_inf(number) or number != floorf(number):
				return fallback
			return int(number)
	return fallback


static func _compact(text: String) -> String:
	return text.replace("\n", "").replace("\r", "").replace("\t", "").replace(" ", "").strip_edges()


static func _is_base64(text: String) -> bool:
	if text.is_empty() or text.length() % 4 != 0:
		return false
	return RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(text) != null
