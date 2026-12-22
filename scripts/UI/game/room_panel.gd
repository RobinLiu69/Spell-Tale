class_name RoomPanel
extends PanelContainer

var address := ""

func _ready() -> void:
	$Box/Address/CopyAction.action = Callable(self, "_copy_address")

func show_room(port: int) -> void:
	var lan := _get_lan_addresses()
	if lan.is_empty():
		lan.append("127.0.0.1")
	address = "%s:%d" % [lan[0], port]
	%AddressLabel.text = address
	%CopyButton.text = "Copy"
	# 有多張網路卡時無法得知對方連得到哪一個，把其他的也列出來
	var hints: Array[String] = []
	if lan.size() > 1:
		hints.append("If that fails, try %s." % " or ".join(lan.slice(1, 3)))
	hints.append("You both need to be on the same network. To play over the internet, forward UDP port %d or use a VPN." % port)
	%OtherLabel.text = "\n".join(hints)
	visible = true

func _copy_address() -> void:
	DisplayServer.clipboard_set(address)
	%CopyButton.text = "Copied"

func _get_lan_addresses() -> Array[String]:
	var addresses: Array[String] = []
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168."):
			addresses.push_front(ip)
		elif ip.begins_with("10.") or (ip.begins_with("172.") and int(ip.get_slice(".", 1)) in range(16, 32)):
			addresses.append(ip)
	return addresses
