local bit = require 'bit'
local band, rshift = bit.band, bit.rshift
local f = io.open"sprite.bin"
assert(f, "no file")
local input = f:read'a'
local bitsAmount = input:len()*8

local padded = {}

for i=1, input:len() do
	local b8 = input:sub(i,i):byte()
	for _=1,8 do
		padded[#padded+1] = band(b8,1)
		b8 = rshift(b8,1)
	end
end

local spriteWidth  = band(input:sub(1,1):byte(),0xF0)
local spriteHeight = band(input:sub(1,1):byte(),0x0F)
print(spriteWidth, spriteHeight)
