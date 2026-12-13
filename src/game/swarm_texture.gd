class_name SwarmTexture
extends RefCounted
## Hands whole arrays of the sim to a shader: every channel is a block of rows in one float
## texture and the shader reads it by instance id. Moving three thousand nightmares costs a
## few copies of memory instead of a loop over all of them.

const WIDTH: int = 256

var texture: ImageTexture = ImageTexture.new()

var _image: Image = Image.new()
var _rows: int = 0


## All channels must have the same length, a multiple of WIDTH. Returns the rows of one
## channel, the shader needs them to find the next one.
func send(channels: Array[PackedFloat32Array]) -> int:
	var bytes: PackedByteArray = channels[0].to_byte_array()
	for index: int in range(1, channels.size()):
		bytes.append_array(channels[index].to_byte_array())
	var rows: int = channels[0].size() / WIDTH
	var height: int = rows * channels.size()
	_image.set_data(WIDTH, height, false, Image.FORMAT_RF, bytes)
	if height == _rows:
		texture.update(_image)
	else:
		_rows = height
		texture.set_image(_image)
	return rows
