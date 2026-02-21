local bit = require 'bit'
local bor, band = bit.bor, bit.band

return {
	--print("--	DecodeBitPlane")
	function(bitPlane, spriteWidth, spriteHeight)
		print("-- take compressed sprite data and decode it into a bit plane depending on packet type")

		print("-- while there are still bits to read for the bit plane")
		local packetType = ReadNext()
		print("packetType: ", packetType)
		while #bitPlane < spriteWidth * spriteHeight * 64 do
			if packetType == 0 then
				--[[")
					RLE packet

					This is hard to explain in words, so see 11:10 to 15:58 in the
					referenced video (Pokémon Sprite Decompression Explained) for a visual explanation.
				]]

				local bitsToRead = 1

				print("-- calculate L")
				local L = ReadNext()
				repeat
					L          = bor(L * 2, ReadNext())
					bitsToRead = bitsToRead + 1
				until band(L, 1) == 0

				print("-- calculate V")
				local V = 0
				while bitsToRead > 0 do
					V          = bor(V * 2, ReadNext())
					bitsToRead = bitsToRead - 1
				end

				local zerosToWrite = (L + V + 1) * 2
				print("-- write L + V + 1 zero pairs to bit plane", zerosToWrite)
				for _ = 1, zerosToWrite do
					bitPlane[#bitPlane + 1] = 0
				end
				Draw(bitPlane)
				print("--")
			else
				print("-- Direct data packet")
				print("-- search through pairs of bits, copying them to the bit plane until 00 is found (end of packet)")
				local b1, b2
				b2 = ReadNext()
				b1 = ReadNext()
				repeat
					print("-- write bit pair to bit plane")
					bitPlane[#bitPlane + 1] = b2
					bitPlane[#bitPlane + 1] = b1
					b2 = ReadNext()
					b1 = ReadNext()
					print("--print(b2, b1, type(b2))")
				until #bitPlane>=spriteWidth*spriteHeight*64 or (b1 == 0 and b2 == 0)
				Draw(bitPlane)
				print "--"
			end
			packetType = 1 - packetType
		end
	end,
	--print("--	GetEncodingMode")
	--print("-- TransformBitPlaneIndexOrder")
	function(bitPlane, bitPlaneTemp, spriteWidth, spriteHeight)
		--[[
		transform row based bit planes to column pair based bit planes

		Example:
		Row based bit plane:
		0 1 2 3
		4 5 6 7
		8 9 A B
		C D E F

		Column pair based bit plane:
		0 1 8 9
		2 3 A B
		4 5 C D
		6 7 E F
]]
		-- TODO
		local j = 1
		for y = 0, 7 do
			for i = 1 + y * 2, spriteWidth*spriteHeight*64, 16 do -- jump 16 ahead (2 collumns)
				bitPlaneTemp[j] = bitPlane[i]
				bitPlaneTemp[j + 1] = bitPlane[i + 1]
				j = j + 2
			end
		end
		for i = 1, spriteWidth * spriteHeight * 64 do
			bitPlane[i] = bitPlaneTemp[i]
		end
	end,
	function(bitPlane, spriteWidth, spriteHeight)
		print("-- DeltaDecodeBitPlane")
		local val = 0
		local y = 0
		for i = 1, spriteWidth * spriteHeight * 64 do
			if bitPlane[i] == 1 then
				val = 1 - val;
			end
			bitPlane[i] = val;
			y = y + 1
			if y >= spriteHeight * 8 then
				val = 0
				y = 0
			end
		end
	end,
	-- XorBitPlanes"
	function(bitPlane1, bitPlane2)
		for i, v in pairs(bitPlane2) do
			bitPlane1[i] = band(v + bitPlane1[i], 1)
		end
		Draw(bitPlane1)
	end
}
