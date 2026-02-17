local bit = require 'bit'
local band, lshift, rshift = bit.band, bit.lshift, bit.rshift
return {
DecodeBitPlane = function(bitPlane, spriteDataBits, spriteWidth, spriteHeight, bitPlaneIndex, packetType, currentBit)
	-- take compressed sprite data and decode it into a bit plane depending on packet type

	-- while there are still bits to read for the bit plane
	while (bitPlaneIndex < spriteWidth * spriteHeight * 64) do
		if packetType == 0 then
			--[[
				RLE packet

				This is hard to explain in words, so see 11:10 to 15:58 in the
				referenced video (Pokémon Sprite Decompression Explained) for a visual explanation.
			]]

			local bitsToRead = 1;

			-- calculate L
			local L = 0;
			while spriteDataBits[currentBit] ~= 0 do
				L = L << 1;
L  = bor(L , spriteDataBits[currentBit++])
				bitsToRead++;
			end
			currentBit++;
			L = L << 1;

			-- calculate V
			local V = 0;
			while (bitsToRead > 0) do
				V = V << 1;
V  = bor(V , spriteDataBits[currentBit++])
				bitsToRead--;
			end

			-- write L + V + 1 zero pairs to bit plane
			local zerosToWrite = (L + V + 1) * 2;
			for i = 0, zerosToWrite do
				bitPlane[bitPlaneIndex++] = 0;
			end
		else
			-- Direct data packet
			-- search through pairs of bits, copying them to the bit plane until 00 is found (end of packet)
			local currentBitPair = -1;
			while (currentBitPair != 0) do
				currentBitPair = spriteDataBits[currentBit++] << 1;
currentBitPair  = bor(currentBitPair , spriteDataBits[currentBit++])
				if currentBitPair == 0 then break end

				-- write bit pair to bit plane
				bitPlane[bitPlaneIndex++] = (currentBitPair & 0b10) >> 1;
				bitPlane[bitPlaneIndex++] = (currentBitPair & 0b01) >> 0;
			end
		end
		packetType = !packetType;
	end
}
