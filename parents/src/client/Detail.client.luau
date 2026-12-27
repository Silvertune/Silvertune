--!nonstrict
-- Telefonon a távoli házak apró díszeit elrejti, hogy ne akadozzon a játék. Csak ezen a gépen
-- tűnnek el, és ha a játékos közelebb megy, visszajönnek. Számítógépen minden mindig látszik.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local SHOW = 62 -- ennél közelebb megjelenik
local HIDE = 72 -- ennél távolabb eltűnik; a kettő közti sáv miatt nem villog

if not UserInputService.TouchEnabled then
	return
end

local player = Players.LocalPlayer
local map = workspace:WaitForChild("Map")
local hidden = {} -- házanként az elrejtett mappa

while true do
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		for _, house in map:GetChildren() do
			local center = house:GetAttribute("Center")
			if center then
				local offset = root.Position - center
				local distance = Vector3.new(offset.X, 0, offset.Z).Magnitude
				local folder = hidden[house] or house:FindFirstChild("Detail")
				if folder and not hidden[house] and distance > HIDE then
					hidden[house] = folder
					folder.Parent = nil
				elseif hidden[house] and distance < SHOW then
					hidden[house] = nil
					folder.Parent = house
				end
			end
		end
	end
	task.wait(0.4)
end
