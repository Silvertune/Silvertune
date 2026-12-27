--!strict
-- A hörcsög útja és ideje. A szerver (kit üt el) és a kliens (mit rajzol) ugyanebből számol,
-- ezért elég a kezdés idejét elküldeni, nem kell minden képkockában a helyét.

local Motion = {}

Motion.RollWarn = 2 -- ennyi ideig csak billeg, hogy el lehessen futni
Motion.RollTime = 9 -- egy teljes kör a téren
Motion.BlowAt = 1.4 -- a büfi vagy az ásítás ekkor ér el mindenkit
Motion.BlowTime = 3
Motion.Countdown = 3.5 -- kilövés előtt
Motion.FlyTime = 6
Motion.ArriveTime = 2.5

local ORBIT = 25

-- Hol tart a gurulásban: a közepétől mért eltolás. A "turn" a kör iránya (szög).
function Motion.roll(elapsed: number, turn: number): Vector3
	local share = (elapsed - Motion.RollWarn) / Motion.RollTime
	if share <= 0 or share >= 1 then
		return Vector3.new(0, 0, 0)
	end
	local eased = share * share * (3 - 2 * share)
	local out = math.min(1, math.sin(share * math.pi) * 1.8) * ORBIT
	local angle = turn + eased * math.pi * 2
	return Vector3.new(math.cos(angle) * out, 0, math.sin(angle) * out)
end

-- Milyen magasan jár az űrbe menet.
function Motion.fly(elapsed: number): number
	local time = math.max(0, elapsed - Motion.Countdown)
	return 9 * time * time
end

-- A test sugara a magasságból: ekkora körön belül van a hörcsög.
function Motion.radius(height: number): number
	return height * 0.42
end

return Motion
