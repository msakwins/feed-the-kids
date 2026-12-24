extends RefCounted
## Start-up options, for tests and screenshots. After `--` on the command line,
## or in the web address: index.html?solo&autostart&demo&yaw=180
##   solo, host, join=IP   go straight into a kitchen
##   autostart             start a service without the level screen, with all the machines
##   level=N               which day to start (0 = the first Monday)
##   fast                  the first kid comes at once, and there is a little food ready
##   calm                  no characters, allergies, messes, cuts nor power cuts
##   demo, summary         sample food, or the end-of-day card
##   at=x,z  yaw=degrees   where the local cook stands and looks

var mode := ""
var join_ip := ""
var autostart := false
var level := 0
var fast := false
var calm := false
var demo := false
var summary := false
var yaw := 0.0
var at := Vector3.INF


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		var query: String = str(JavaScriptBridge.eval("location.search", true)).trim_prefix("?")
		args.append_array(query.split("&", false))
	for arg in args:
		var pair := arg.trim_prefix("--").split("=")
		var value := pair[1] if pair.size() > 1 else ""
		match pair[0]:
			"solo", "host":
				mode = pair[0]
			"join":
				mode = "join"
				join_ip = value
			"autostart":
				autostart = true
			"level":
				level = int(value)
			"fast":
				fast = true
			"calm":
				calm = true
			"demo":
				demo = true
			"summary":
				summary = true
			"yaw":
				yaw = float(value)
			"at":
				var xz := value.split_floats(",")
				if xz.size() == 2:
					at = Vector3(xz[0], 0.1, xz[1])
