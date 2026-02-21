local bit = require 'bit'
local band, rshift = bit.band, bit.rshift

local DecodeBitPlane, TransformBitPlaneIndexOrder, DeltaDecodeBitPlane, XorBitPlanes = unpack(require 'func')

local f = io.open "bul.bin"
assert(f, "no file")
local input = f:read 'a'
f:close()
local spriteFileSize = input:len()
local totalBits = spriteFileSize * 8;

local padded = {} -- spriteDataBits

for i = 1, spriteFileSize do
	local b8 = input:byte(i)
	for r = 7, 0, -1 do
		padded[#padded + 1] = band(rshift(b8, r), 1)
	end
end
for i, v in ipairs(padded) do
	print(i, v)
	if i % 8 == 0 then
		print()
	end
end
print()
-- [[
local spriteWidth  = band(input:byte(1), 0xF0) / 2 ^ 4
local spriteHeight = band(input:byte(1), 0x0F)
local currentBit   = 8
function ReadNext()
	currentBit = currentBit + 1
	assert(padded[currentBit])
	print(currentBit, padded[currentBit])
	return padded[currentBit]
end

local primaryBuffer = ReadNext() -- 0
local encodingMode  = -1         -- is found after decoding first bit plane

-- output metadata
print("Metadata: ")
print("Sprite Width: ", spriteWidth)
print("Sprite Height: ", spriteHeight)
print("Primary Buffer: ", primaryBuffer)
print("Input Bits: ", totalBits)
print("Output Bits: ", spriteWidth * spriteHeight * 64 * 2)
print("Compression Ratio: ", (spriteWidth * spriteHeight * 64 * 2) / totalBits)

-- define bit planes
local bitPlane1 = {}
local bitPlane2 = {}
local bitPlaneTemp = {}

local out = { " ", "·", ";", "$" }
local bytesPerPlane = spriteWidth * spriteHeight

local col1 = false
local col2 = false

-- [[
function Draw(bitPlane)
	print "#####"
	local b = bitPlane == bitPlane1 and 1 or 2
	print(b)
	local col = b==1 and col1 or col2
	local bP = {}
	if not col then
		local j = 1
		for y = 0, 7 do
			for i = 1 + y * 2, spriteWidth*spriteHeight*64, 16 do -- jump 16 ahead (2 collumns)
				bP[j] = bitPlane[i]
				bP[j + 1] = bitPlane[i + 1]
				j = j + 2
			end
		end
	else
		bP = bitPlane
	end
	for i = 1, spriteWidth * spriteHeight * 64 do
		local v = bP[i]==1 and "#" or " "
		--local w = bitPlane2[i] or 0
		--	io.write(out[v+1])
		io.write(v)
		io.write(" ")
		if i % (spriteWidth * 8) == 0 then
			print()
		end
	end
	print "#####"
	--os.execute("sleep .1")
end

--]]
--[[

function Draw(buf, flipped)
	local drawT = {}
	for x=0, 8*8+8 do
		drawT[x]={}
	end
	for x = 0, spriteWidth-1 do
		for y = 0, spriteHeight-1 do
			for py = 0, 7 do
				for px = 0, 7 do
					local i = 1
					local bite =  2*((spriteHeight * 8 * x) + (8 * y) + py)

					if (bite < #buf) then
						local b0 = band(1, (buf[bytesPerPlane + bite + 0]) * 2 ^ -(7 - px));
						--local b1 = band(1, (buf[bytesPerPlane + bite + 1]) * 2 ^ -(7 - px));
						i = (0 * 2) + b0;
					end
					--love.graphics.rectangle("fill",8 * x + px, 8 * y + py, 1, 1);
					drawT[8 * x + px+1][8 * y + py] = i --" - ".. bite .. " - "
				end
			end
		end
	end
	for x=0, spriteWidth*8-1 do
	for y=0, spriteHeight*8-1 do
		io.write((drawT[x][y] or 0))
	end
		print"draw"
	end
end
--]]
--[[
function love.draw()
	Draw(bitPlane1)
end
for y = 0, 7 do
	for i = 1+y*2, 64, 16 do
		table.insert(bitPlane1, i)
		table.insert(bitPlane1, i + 1)
	end
end
--]]

-- decode the first bit plane
DecodeBitPlane(bitPlane1, spriteWidth, spriteHeight)

encodingMode = ReadNext()
if encodingMode == 1 then
	encodingMode = ReadNext() + 1
end
print("Encoding Mode: ", encodingMode)
-- decode the second bit plane
DecodeBitPlane(bitPlane2, spriteWidth, spriteHeight)
TransformBitPlaneIndexOrder(bitPlane1, bitPlaneTemp, spriteWidth, spriteHeight)
TransformBitPlaneIndexOrder(bitPlane2, bitPlaneTemp, spriteWidth, spriteHeight)
col1,col2 = true,true

-- metadata for encoding mode

-- transform row based bit planes to column pair based bit planes

-- merge bit planes depending on encoding mode
DeltaDecodeBitPlane(bitPlane1, spriteWidth, spriteHeight)
if encodingMode ~= 1 then
	DeltaDecodeBitPlane(bitPlane2, spriteWidth, spriteHeight)
end
if encodingMode > 0 then
	XorBitPlanes(bitPlane1, bitPlane2)
end

-- combine bit planes, depending on primary buffer flag
local bA = primaryBuffer == 0 and bitPlane1 or bitPlane2
local bB = primaryBuffer == 1 and bitPlane2 or bitPlane1
for i = 1, spriteWidth * spriteHeight * 64 do
	bitPlaneTemp[i] = bA[i] + bB[i] * 2
end

-- output compressed sprite data
--[[
print "Sprite Data Compressed:"
local x = 1
for i = 1, spriteWidth * spriteHeight * 64, 2 do
	local v = padded[i] * 2 + padded[i + 1] + 1
	assert(out[v], "invalid value: " .. v)
	io.write(out[v])
	x = x + 1
	if x > 8 * spriteWidth then
		x = 0
		print()
	end
end
print()
]]


print "Sprite Data Decompressed:"
for i = 1, spriteWidth * spriteHeight * 64 do
	local v = bitPlane1[i] or 0
	local w = bitPlane2[i] or 0
	io.write(out[v + 2 * w + 1])
	io.write(out[v + 2 * w + 1])
	if i % (spriteWidth * 8) == 0 then
		print()
	end
end
if love then
local lg = love.graphics
lg.setDefaultFilter("nearest","nearest")
local canvas = lg.newCanvas(spriteWidth * 8, spriteHeight * 8)
lg.setCanvas(canvas)
local i = 1
for y = 1, spriteHeight * 8 do
	for x = 1, spriteWidth * 8 do
		local v = bitPlane1[i] or 0
		local w = bitPlane2[i] or 0
		local c = v + 2 * w
		c = c / 3
		lg.setColor(c,c,c,1)
		lg.rectangle("fill",x-1,y-1,1,1)
		i=i+1
	end
end
lg.setCanvas()
function love.draw()
	lg.draw(canvas,0,0,0,16,16)
end
end
