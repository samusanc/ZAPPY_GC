extends Node

var enable := false

var tcp : StreamPeerTCP = null
var connected := false
var commandBuffer: Array = []
var rx_buffer: PackedByteArray = PackedByteArray()
var flush := false


var host_restore
var port_restore
var once_reconnection: bool = false


func set_zero():
	flush = false
	commandBuffer.clear()
	rx_buffer.clear()
	connected = false
	enable = false
	if tcp != null:
		tcp.disconnect_from_host()
	tcp = null
	SignalBus.SceneLoaded = false
	once_reconnection = false

func retry_connection():
	set_zero()
	SignalBus.new_connection.emit(host_restore, port_restore)


func connection(host, port):
	host_restore = host
	port_restore = port
	if tcp != null:
		tcp.disconnect_from_host()
	rx_buffer.clear()
	commandBuffer.clear()
	connected = false
	flush = false
	once_reconnection = false
	tcp = StreamPeerTCP.new()
	
	var err : Error = tcp.connect_to_host(host, int(port))
	if err != OK:
		error("Failed to connect: " + str(err))
		return
	print("New conextion started. Connecting...")
	enable = true


func _ready():
	SignalBus.new_connection.connect(connection)
	SignalBus.retry_connection.connect(retry_connection)
	SignalBus.hide_menu.connect(set_zero)


func error(err_msg):
	if connected and not once_reconnection:
		SignalBus.server_down.emit()
		once_reconnection = true
	SignalBus.stop_load_animation.emit(err_msg)
	set_zero()
	print(err_msg)


func _dispatch_line(line: String):
	if SignalBus.SceneLoaded and flush:
		SignalBus.command.emit(line)
	else:
		commandBuffer.append(line)


func _drain_rx_lines():
	var start := 0
	var total := rx_buffer.size()
	for i in range(total):
		if rx_buffer[i] == 10:
			var slice := rx_buffer.slice(start, i)
			if slice.size() > 0 and slice[slice.size() - 1] == 13:
				slice = slice.slice(0, slice.size() - 1)
			var line := slice.get_string_from_utf8()
			_dispatch_line(line)
			start = i + 1
	if start > 0:
		rx_buffer = rx_buffer.slice(start, total)


func listen():
	if tcp == null:
		enable = false
		return
	tcp.poll()

	match tcp.get_status():
		StreamPeerTCP.STATUS_CONNECTING:
			print("Connecting...")
			
		StreamPeerTCP.STATUS_CONNECTED:
			if not connected:
				connected = true
				print("Connected to server.")
				_send_message("GRAPHIC\n")
				SignalBus.start_game.emit()

			var available := tcp.get_available_bytes()
			if available > 0:
				var result = tcp.get_data(available)
				if result[0] == OK:
					rx_buffer.append_array(result[1])
					_drain_rx_lines()
				else:
					error(str("Error: reading data: ", result[0]))

		StreamPeerTCP.STATUS_ERROR:
			error(str("Error: server connection timeout"))

		StreamPeerTCP.STATUS_NONE:
			if not once_reconnection:
				SignalBus.server_down.emit()
				once_reconnection = true
			connected = false
			enable = false
	

func return_to_menu():
	flush = false
	commandBuffer.clear()
	rx_buffer.clear()
	SignalBus.SceneLoaded = false


func _process(_delta):
	if enable:
		if SignalBus.SceneLoaded and not flush:
			print("Network: Scene loaded!!")
			for command in commandBuffer:
				SignalBus.command.emit(command)
			commandBuffer.clear()
			flush = true
		listen()


func _send_message(message: String):
	if tcp != null and tcp.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		var byte_data := message.to_utf8_buffer()
		tcp.put_data(byte_data)
