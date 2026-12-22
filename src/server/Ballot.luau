--!nonstrict
-- Szavazás: mindenki választhat (és meggondolhatja magát), a többség dönt;
-- döntetlennél az elsőként leadott. Akkor ér véget, ha mindenki szavazott,
-- vagy az első szavazat után letelt az idő.

local Players = game:GetService("Players")

local Ballot = {}

function Ballot.new()
	local votes: { [Player]: any } = {}
	local order = {}
	local firstVoteAt: number? = nil
	local ballot = {}

	function ballot.cast(player: Player, option)
		votes[player] = option
		table.insert(order, option)
		firstVoteAt = firstVoteAt or os.clock()
	end

	-- Hány szavazat van az egyes lehetőségeken (csak a jelenlévőké számít).
	function ballot.counts()
		local counts = {}
		for _, player in Players:GetPlayers() do
			local option = votes[player]
			if option ~= nil then
				counts[option] = (counts[option] or 0) + 1
			end
		end
		return counts
	end

	local function everyoneVoted(): boolean
		local players = Players:GetPlayers()
		for _, player in players do
			if votes[player] == nil then
				return false
			end
		end
		return #players > 0
	end

	function ballot.wait(seconds: number)
		while not everyoneVoted() and not (firstVoteAt and os.clock() - firstVoteAt > seconds) do
			task.wait(0.2)
		end
		local counts = ballot.counts()
		local winner = order[1]
		for _, option in order do
			if (counts[option] or 0) > (counts[winner] or 0) then
				winner = option
			end
		end
		return winner
	end

	return ballot
end

return Ballot
