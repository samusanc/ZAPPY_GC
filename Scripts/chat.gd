extends RichTextLabel

func new_message(message):
	append_text(str("\n\n" + message))

func _ready():
	bbcode_enabled = true
	text = ""
	SignalBus.new_message.connect(new_message)
