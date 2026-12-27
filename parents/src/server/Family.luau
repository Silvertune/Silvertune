--!nonstrict
-- Egy családtag viselkedése: egyszerű állapotgép, a Main tizedmásodpercenként lépteti.
--   nappal: idle -> walk -> deed -> obey / tantrum / away, vagy grounded -> stomp -> sulk; néha chore
--   éjjel:  tobed -> asleep -> sneak <-> lamp -> feast, elkapva: caught -> asleep
--   bizonyítványnál: party
-- Amire épp rá lehet szólni, azt a modell "Options" attribútuma sorolja fel (vesszővel).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Figures = require(script.Parent:WaitForChild("Figures"))
local Walker = require(script.Parent:WaitForChild("Walker"))

local Family = {}
local Member = {}
Member.__index = Member

local SNEAK_SPOTS = { "counter", "beanbag", "couch", "boombox", "street" }
local FAR_TOO_LONG = 9 -- ennyi séta után odateleportál, bármi állta is az útját

local function pick(list)
	return list[math.random(#list)]
end

local function between(low: number, high: number): number
	return low + math.random() * (high - low)
end

-- ctx: { actors, earn(home, player, coins, stars, member), send(player, kind, data), near(home, position) }
function Family.new(ctx, home, spec, place: number)
	local start = home.spots.hall.stand + home.frame.LookVector * (place * 2 - 3)
	local figure = Figures.new(spec.Kind, spec.Name .. home.index, home.index, start, ctx.actors)
	local self = setmetatable({
		ctx = ctx, home = home, spec = spec, place = place,
		figure = figure, walker = Walker.new(figure, true),
		state = "new", untilTime = 0, strikes = 0, deed = nil, last = nil, chore = nil,
		sayUntil = 0, messAt = 0, freezeAt = 0,
	}, Member)
	figure.model:SetAttribute("House", home.index)
	figure.model:SetAttribute("Who", spec.Name)
	self:resetDay()
	return self
end

function Member:resetDay()
	self.score = { good = 0, bad = 0, missed = 0, grounded = 0, caught = 0 }
end

function Member:offer(options: string?)
	self.options = options
	self.deedLine = nil -- amit rosszalkodás közben ismételget; a misbehave állítja be
	self.figure.model:SetAttribute("Options", options)
end

function Member:say(text: string?, seconds: number?, naughty: boolean?)
	self.figure:say(text, naughty)
	self.sayUntil = os.clock() + (seconds or 2.5)
end

function Member:enter(state: string, seconds: number?)
	self.state = state
	self.untilTime = os.clock() + (seconds or 0)
end

-- Mindent abbahagy, és ismét rendes méretben, a földön áll.
function Member:settle(stand: Vector3?)
	self:offer(nil)
	self.deed = nil
	self.chore = nil
	self.walker:stop()
	self.figure:face("happy")
	self.figure:free(stand)
	self.figure:resize(1)
end

function Member:idle(seconds: number)
	self:enter("idle", seconds)
end

-- Elindul a goal felé; ha odaér, a next függvény jön.
function Member:walkTo(goal: Vector3, speed: number, state: string, arrived)
	self.goal, self.speed, self.arrived = goal, speed, arrived
	self:enter(state, FAR_TOO_LONG)
end

function Member:walking(): boolean
	if self.walker:goTo(self.goal, self.speed) or os.clock() > self.untilTime then
		self.walker:stop()
		self.arrived(self)
		return false
	end
	return true
end

-------------------------------------------------------------------------------
-- Nappal
-------------------------------------------------------------------------------

function Member:chooseDeed()
	local free, own = {}, {}
	for _, deed in Config.Deeds do
		local taken = deed == self.last or deed.Who ~= nil and deed.Who ~= self.spec.Kind
		for _, other in self.home.members do
			if other ~= self and other.deed and other.deed.Spot == deed.Spot and deed.Spot ~= "bed" then
				taken = true
			end
		end
		if not taken then
			if deed.Id == self.home.wanted and math.random() < 0.4 then
				return deed
			end
			table.insert(if deed.Who then own else free, deed)
		end
	end
	if #own > 0 and math.random() < Config.OwnDeedChance then
		return pick(own)
	end
	return pick(free)
end

function Member:rushing(): boolean
	return os.clock() < (self.home.rushUntil or 0)
end

-- Grandma cukorkája: a többiek bepörögnek, sorban azonnal rosszalkodni kezdenek, és duplán fizetnek.
function Member:giveCandy()
	if not self:rushing() then
		self.ctx.rush(self.home)
	end
	self.home.rushUntil = os.clock() + Config.RushTime
	for _, other in self.home.members do
		if other ~= self and other.state == "idle" then
			other.afterDeed = false
			other:say("🤪 " .. pick(Config.RushSay), 2)
			other:enter("idle", between(0.3, 1.5))
			return
		end
	end
end

function Member:startDeed(deed, atOnce: boolean?)
	self.deed = deed
	self.last = deed
	local spot = self.home.spots[deed.Spot]
	local stand = if spot then spot.stand else self.home.bedStand
	if atOnce then
		self:misbehave()
	else
		self:walkTo(stand, if self:rushing() then 18 else 11, "walk", Member.misbehave)
	end
end

function Member:misbehave()
	local deed = self.deed
	local spot = self.home.spots[deed.Spot]
	self:enter("deed", Config.Patience)
	self.figure:face("happy")
	if spot then
		self.figure:pose(deed.Act, spot.pose)
	else
		self.figure:pose(deed.Act, self.home.beds[self.place], true)
	end
	self.figure:hold(deed.Hold)
	self.figure:track(if deed.Act == "sit" or deed.Act == "dance" then deed.Act else nil)
	self.messAt = os.clock() + 1
	local limit = if self.home.firstDay then Config.FirstStrikes else Config.Strikes
	if self.strikes >= limit then
		self:offer("ground")
	else
		self:offer(self:makeOptions(deed))
	end
	self.deedLine = deed.Icon .. " " .. pick(deed.Say)
	self:say(self.deedLine, 99, true)
end

-- A jó válasz és két véletlen rossz, megkeverve.
function Member:makeOptions(deed): string
	local wrong, used = {}, { [deed.Fix] = true }
	for _, other in Config.Deeds do
		if not used[other.Fix] and not string.find("," .. (deed.Skip or "") .. ",", "," .. other.Fix .. ",", 1, true) then
			used[other.Fix] = true
			table.insert(wrong, other.Fix)
		end
	end
	local options = { deed.Fix }
	for _ = 1, 2 do
		table.insert(options, math.random(#options + 1), table.remove(wrong, math.random(#wrong)))
	end
	return table.concat(options, ",")
end

function Member:standSpot(): Vector3
	local spot = self.deed and self.home.spots[self.deed.Spot]
	return if spot then spot.stand elseif self.deed then self.home.bedStand else self.figure:foot()
end

function Member:obey(fix: string)
	self:settle(self:standSpot())
	if fix == "clean" or fix == "bath" then
		self.home.clean()
	end
	self:say(Config.Fixes[fix].Icon .. " " .. pick(Config.Fixes[fix].Reply), 2.6)
	self.figure:pose("nod", CFrame.new(self.figure:foot()) * (self.home.frame - self.home.frame.Position) * CFrame.Angles(0, math.pi, 0))
	self:enter("obey", 2.6)
end

function Member:tantrum()
	self:offer(nil)
	self.figure:hold(nil)
	self.figure:track(nil)
	self.figure:face("sad")
	self:say("😭 " .. pick(Config.Tantrum), 3, true)
	self.figure:pose("tantrum", CFrame.new(self:standSpot()))
	self:enter("tantrum", 2.6)
end

function Member:ground()
	local stand = self:standSpot()
	self:offer(nil)
	self.figure:hold(nil)
	self.figure:track(nil)
	self.figure:face("sad")
	self.figure:pose("spin", CFrame.new(stand) * (self.home.frame - self.home.frame.Position) * CFrame.Angles(0, math.pi, 0))
	self:say("⛔ NOOOOOO!", 2, true)
	self.strikes = 0
	self.stand = stand
	self:enter("grounded", 1.5)
end

-- Összemegy, és duzzogva a szobájába trappol.
function Member:stomp()
	self.figure:resize(0.62)
	self.figure:free(self.stand)
	self.deed = nil
	self:say("😤 " .. pick(Config.GroundedSay), 4)
	self:walkTo(self.home.bedStand, 9, "stomp", Member.sulk)
end

function Member:sulk()
	self:enter("sulk", Config.GroundedTime)
	self.figure:pose("sulk", self.home.sulks[self.place])
	self:say("😤 " .. pick(Config.Sulk), 3)
end

function Member:nextThing()
	local level = self.home.upgrade("chores")
	if level > 0 and self.afterDeed then
		self.afterDeed = false
		local chore = pick(Config.Chores)
		self.chore = chore
		self:walkTo(self.home.spots[chore.Spot].stand, 11, "walk", Member.work)
	else
		self.afterDeed = true
		self:startDeed(self:chooseDeed())
	end
end

function Member:work()
	self:enter("chore", 3.5)
	self.figure:pose("chore", self.home.spots[self.chore.Spot].pose)
	self:say(self.chore.Icon .. " " .. self.chore.Say, 3.5)
end

-------------------------------------------------------------------------------
-- Éjjel és a nap vége
-------------------------------------------------------------------------------

function Member:goToBed()
	self:settle(if self.state == "sulk" then self.home.bedStand else self:standSpot())
	self:say("🥱 " .. pick(Config.Bedtime), 4)
	self:walkTo(self.home.bedStand, 13, "tobed", Member.sleep)
end

function Member:sleep()
	self:offer(nil)
	self.figure:lamp(false)
	self.figure:hold(nil)
	self.figure:track(nil)
	self.figure:pose("lie", self.home.beds[self.place], true)
	self:say("💤 Zzz...", 99)
	self:enter("asleep", between(3, 9))
end

function Member:sneak()
	self.target = self.home.spots[pick(SNEAK_SPOTS)]
	self.figure:free(self.home.bedStand)
	self:offer("back")
	self:say("🤫 " .. pick(Config.Sneak), 3, true)
	self.freezeAt = os.clock() + 1
	self:walkTo(self.target.stand, 6.5, "sneak", Member.feast)
	self.untilTime += 6 -- lassan lopakodik, több idő kell neki
end

function Member:feast()
	self:enter("feast", 999)
	self.figure:pose("dance", self.target.pose)
	self.figure:track("laugh")
	self:say("🍕 MIDNIGHT PARTY!", 99, true)
end

function Member:beLamp()
	local look = self.home.frame - self.home.frame.Position
	self.figure:pose("lamp", CFrame.new(self.figure:foot()) * look * CFrame.Angles(0, math.pi, 0))
	self.figure:lamp(true)
	self:say("💡 " .. pick(Config.Lamp), 99, true)
	self:enter("lamp", 4)
end

function Member:caught()
	local stand = if self.state == "feast" then self.target.stand else self.figure:foot()
	self:offer(nil)
	self.figure:free(stand)
	self:say("😳 " .. pick(Config.Fixes.back.Reply), 3)
	self:walkTo(self.home.bedStand, 17, "caught", Member.sleep)
end

function Member:party()
	self:settle(self:standSpot())
	self.figure:pose("dance", self.home.party[self.place])
	self.figure:track("dance")
	self:say("🎉 " .. pick(Config.Party), 6)
	self:enter("party", 999)
end

function Member:wakeUp()
	self:settle(self.home.spots.hall.stand + self.home.frame.LookVector * (self.place * 2 - 3))
	self.strikes = 0
	self:say(nil)
	self:idle(between(0.5, 2) + (self.place - 1) * 2.5)
end

-- A játék aktuális szakasza megváltozott, vagy most költözött be.
function Member:setPhase(phase: string)
	if phase == "Day" then
		self:resetDay()
		self.home.rushUntil = 0
		self:wakeUp()
	elseif phase == "Dusk" then
		self:goToBed()
	elseif phase == "Night" then
		if self.state ~= "asleep" then
			local new = self.state == "new"
			self:settle(self.home.bedStand)
			self:sleep()
			if new and self.place == 1 then
				self:enter("asleep", 1) -- az éjjel érkező is azonnal lásson valamit
			end
		end
	elseif phase == "Report" then
		self:party()
	end
end

-------------------------------------------------------------------------------
-- Léptetés és a játékos döntése
-------------------------------------------------------------------------------

function Member:step()
	local now = os.clock()
	local state = self.state
	local over = now > self.untilTime
	if now > self.sayUntil and self.figure.bubble.Visible then
		if self.deedLine then
			self:say(self.deedLine, 99, true)
		else
			self.figure:say(nil)
		end
	end
	if state == "idle" then
		if over then
			self:nextThing()
		end
	elseif state == "walk" or state == "stomp" or state == "tobed" or state == "caught" then
		self:walking()
	elseif state == "deed" then
		if now > self.messAt then
			self.messAt = now + 1.2
			if self.deed.Id == "draw" then
				self.home.scribble()
			elseif self.deed.Id == "mud" then
				self.home.splat()
			elseif self.deed.Id == "paper" then
				self.home.wrap()
			elseif self.deed.Id == "candy" then
				self.messAt = now + 3
				self:giveCandy()
			end
		end
		if over then
			-- Megúszta
			self.score.missed += 1
			self.strikes += 1
			self:settle(self:standSpot())
			self:say("😜 " .. pick(Config.Away), 2.5)
			self:idle(between(2, 4))
		end
	elseif state == "obey" then
		if over then
			self:settle()
			self:idle(between(1, 3))
		end
	elseif state == "tantrum" then
		if over then
			self:misbehave()
		end
	elseif state == "grounded" then
		if over then
			self:stomp()
		end
	elseif state == "sulk" then
		if over then
			self:settle(self.home.bedStand)
			self:say("🥺 I'll be good!", 3)
			self:idle(between(2, 4))
		elseif now > self.sayUntil then
			self:say("😤 " .. pick(Config.Sulk), 3)
		end
	elseif state == "chore" then
		if over then
			local coins = Config.ChoreCoins * self.home.upgrade("chores")
			self:settle(self.home.spots[self.chore.Spot].stand)
			self.ctx.earn(self.home, self.home.owner, coins, 0, "chore")
			self:idle(between(1, 2))
		end
	elseif state == "asleep" then
		if over and self.ctx.phase() == "Night" then
			self:sneak()
		end
	elseif state == "sneak" then
		if now > self.freezeAt and self.ctx.near(self.home, self.figure.root.Position) then
			self.walker:stop()
			self:beLamp()
		else
			self:walking()
		end
	elseif state == "lamp" then
		if over then
			-- Nem kapták el: továbblopakodik, és egy darabig nem áll meg újra
			self.figure:free()
			self:say("🤫 " .. pick(Config.Sneak), 3, true)
			self.freezeAt = now + 6
			self:walkTo(self.target.stand, 6.5, "sneak", Member.feast)
			self.untilTime += 6
		end
	end
end

-- Igazat ad, ha az option most tényleg választható.
function Member:has(option: string): boolean
	return self.options ~= nil and string.find("," .. self.options .. ",", "," .. option .. ",", 1, true) ~= nil
end

-- Az eredmény: "good", "bad", "ground", "catch"
function Member:choose(option: string): string?
	if not self:has(option) then
		return nil
	elseif option == "back" then
		self.score.caught += 1
		self.wasLamp = self.state == "lamp"
		self:caught()
		return "catch"
	elseif option == "ground" then
		self.score.grounded += 1
		self:ground()
		return "ground"
	elseif option == self.deed.Fix then
		self.score.good += 1
		self.strikes += 1
		self:obey(option)
		return "good"
	end
	self.score.bad += 1
	self:tantrum()
	return "bad"
end

function Member:refuse()
	if self.deedLine then
		self:say("🙄 " .. pick(Config.NotYours), 2, true)
	end
end

function Member:destroy()
	self.state = "gone"
	self.walker:destroy()
end

return Family
