-- =================================
-- Services
-- =================================

local cloneref = cloneref or function(Inst) return Inst end
for _, Name in {"Players", "UserInputService", "Workspace", "ReplicatedStorage"} do
	local Get = game:GetService(Name)
	getfenv()[Name] = cloneref(Get)
end

-- ==============================
-- Interface
-- ==============================

local UI = getgenv().UI or loadstring(game:HttpGet("https://raw.githubusercontent.com/ReliefScript/mogware/refs/heads/main/main.lua"))()
if not getgenv().UI then
	getgenv().UI = UI
end

local Window = UI:Window()

-- ==============================
-- Variables & Functions
-- ==============================

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Thread = {
    Cache = {},
    Connections = {},
	Tables = {},
	MaidTables = {}
}
 
function Thread:New(Name, Callback)
    Thread.Cache[Name] = true
    
    task.spawn(function()
        while Thread.Cache[Name] do
            Callback()
        end
    end)
end
 
function Thread:Disconnect(Name)
    if Thread.Cache[Name] then
        Thread.Cache[Name] = nil
    end
end
 
function Thread:Maid(Name, Connection)
    if not Connection then return end
    Thread.Connections[Name] = Connection

	return Connection
end
 
function Thread:Unmaid(Name)
    local Found = Thread.Connections[Name]
    if not Found then return end
 
    Found:Disconnect()
    Thread.Connections[Name] = nil
end

function Thread:MaidTable(Name, Connection)
	if not Thread.MaidTables[Name] then
		Thread.MaidTables[Name] = {}
	end

	table.insert(Thread.MaidTables[Name], Connection)
end

function Thread:UnmaidTable(Name)
	if Thread.MaidTables[Name] then
		for _, C in Thread.MaidTables[Name] do
			C:Disconnect()
		end
		Thread.MaidTables[Name] = nil
	end
end

function Thread:Table(Name, Callback)
	if not Thread.Tables[Name] then
		Thread.Tables[Name] = {}
	end

	local T = true
	local NewIndex = #Thread.Tables[Name] + 1
	table.insert(Thread.Tables[Name], NewIndex, T)

	task.spawn(function()
        while Thread.Tables[Name] and Thread.Tables[Name][NewIndex] do
            Callback()
        end
    end)

	local Tree = {}

	function Tree:Disconnect()
		T = nil
	end

	return Tree
end

function Thread:Untable(Name)
	if Thread.Tables[Name] then
		for _, V in Thread.Tables[Name] do
			Thread.Tables[Name][_] = nil
		end
		Thread.Tables[Name] = nil
    end
end

local function WaitForChildOfClass(Inst, Class, Timeout)
	if not Inst then error("WaitForChildOfClass | No instance paramater given (1)") end
	if not Class then error("WaitForChildOfClass | No class paramater given (2)") end
	Timeout = Timeout or 5

	local Start = tick()
	local Found
	repeat
		Found = Inst:FindFirstChildOfClass(Class)
		task.wait()
	until Found or (tick() - Start) > Timeout

	return Found
end

-- =================================
-- Setup
-- =================================

local Mobs = {}
local MobAdded = Instance.new("BindableEvent")

local function HandleMob(Mob)
	if Mob.ClassName ~= "Model" then return end
	table.insert(Mobs, Mob)
	MobAdded:Fire(Mob)
end

for _, MobFolder in Workspace["Mobs "]:GetChildren() do
	for _, Mob in MobFolder:GetChildren() do
		HandleMob(Mob)
	end
	MobFolder.ChildAdded:Connect(HandleMob)
end

-- =================================
-- Main
-- =================================

local Combat = Window:Tab("Combat")
local Movement = Window:Tab("Movement")
local Game = Window:Tab("Game")

-- Combat
local KillAura = Combat:Section("KillAura")

KillAura:Toggle("Enabled", function(Toggled)
	if Toggled then
		Thread:New("KillAura", function()
			local Char = LocalPlayer.Character
			if not Char then return task.wait() end

			local Tool = Char:FindFirstChildOfClass("Tool")
			if not Tool then return task.wait() end

			local Handle = Tool:FindFirstChild("Handle")
			if not Handle then return task.wait() end
			
			local Arm = Char:FindFirstChild("Right Arm")
			if not Arm then return task.wait() end

			local Grip = Arm:FindFirstChild("RightGrip")
			if not Grip then return task.wait() end

			local Hum = Char:FindFirstChildOfClass("Humanoid")
			if not Hum or Hum.Health <= 0 then task.wait() return end

			local ClosestMob = {
				Distance = math.huge,
				Mob = nil
			}

			for _, Mob in Mobs do
				local Hum = Mob:FindFirstChildOfClass("Humanoid")
				if not Hum or Hum.Health <= 0 then continue end

				local Distance = (Mob:GetPivot().Position - Char:GetPivot().Position).Magnitude
				if Distance < ClosestMob.Distance then
					ClosestMob = {
						Distance = Distance,
						Mob = Mob
					}
				end
			end

			if not ClosestMob.Mob then Grip.Enabled = true return task.wait() end
			if ClosestMob.Distance > 20 then Grip.Enabled = true return task.wait() end

			Grip.Enabled = false
			Tool.Handle.CFrame = ClosestMob.Mob:GetPivot()
			Tool.Handle.Velocity = Vector3.zero
			Tool.Handle.Massless = true
			Tool.Handle.CanCollide = false

			task.wait()

			Tool.Handle.CFrame = CFrame.new(0, 9e9, 0)
		end)
	else
		Thread:Disconnect("KillAura")

		local Char = LocalPlayer.Character
		if not Char then return end

		local Tool = Char:FindFirstChildOfClass("Tool")
		if not Tool then return end

		local Handle = Tool:FindFirstChild("Handle")
		if not Handle then return end
		
		local Arm = Char:FindFirstChild("Right Arm")
		if not Arm then return end

		local Grip = Arm:FindFirstChild("RightGrip")
		if not Grip then return end

		Tool.Parent = LocalPlayer.Backpack
		Grip.Enabled = true
	end
end)

local GodMode = Combat:Section("GodMode")

GodMode:Toggle("Enabled", function(Toggled)
	if Toggled then
		local function HandleMob(Mob)
			task.spawn(function()
				local Root = Mob:WaitForChild("HumanoidRootPart", 0.2)
				if not Root then return end

				local Sword = WaitForChildOfClass(Mob, "Tool", 0.2)
				if not Sword then return end

				local Handle = Sword:FindFirstChild("Handle")
				if not Handle then return end

				Handle.CanTouch = false
				Root.CanTouch = false
			end)
		end
		
		for _, Mob in Mobs do
			HandleMob(Mob)
		end

		Thread:Maid("MobAdd", MobAdded.Event:Connect(HandleMob))
	else
		Thread:Unmaid("MobAdd")

		local function HandleMob(Mob)
			local Root = Mob:WaitForChild("HumanoidRootPart", 0.2)
			if not Root then return end

			local Sword = WaitForChildOfClass(Mob, "Tool", 0.2)
			if not Sword then return end

			local Handle = Sword:FindFirstChild("Handle")
			if not Handle then return end

			Handle.CanTouch = true
			Root.CanTouch = true
		end
		
		for _, Mob in Mobs do
			HandleMob(Mob)
		end
	end
end)

-- Movement

local Speed = Movement:Section("Speed")

Speed:Toggle("Enabled", function(Toggled)
	if Toggled then
		Thread:New("Speed", function()
			task.wait()

			local Char = LocalPlayer.Character
			if not Char then return end

			local Root = Char:FindFirstChild("HumanoidRootPart")
			if not Root then return end

			local BV = Root:FindFirstChild("BodyVelocity")
			
			if not BV then
				BV = Instance.new("BodyVelocity")
				BV.Parent = Root
				BV.MaxForce = Vector3.new(math.huge, 0, math.huge)
				BV.Velocity = Vector3.zero
			end

			local Amount = 50
			local Dir = Vector3.new(0, 0, 0)
	
			local Look = Camera.CFrame.LookVector
			local Right = Camera.CFrame.RightVector

			if UserInputService:IsKeyDown(Enum.KeyCode.W) then
				Dir += Look
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then
				Dir -= Look
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then
				Dir -= Right
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then
				Dir += Right
			end

			if Dir.Magnitude > 0 then
				Dir = Dir.Unit * Amount
			end
			
			BV.Velocity = Vector3.new(Dir.X, 0, Dir.Z)
		end)
	else
		Thread:Disconnect("Speed")
		task.wait()
		
		local Char = LocalPlayer.Character
		if not Char then return end

		local Root = Char:FindFirstChild("HumanoidRootPart")
		if not Root then return end

		local BV = Root:FindFirstChild("BodyVelocity")
		if BV then
			BV:Destroy()
		end
	end
end)

-- Game

local Dummies = Game:Section("Dummies")

local ApplyText = "1"
Dummies:TextBox("Dummy Text (No Filter)", function(New)
	ApplyText = New
end)

local DummyEvent = ReplicatedStorage.DummyEvent
Dummies:Button("Apply To Dummy 1", function()
	DummyEvent:FireServer(ApplyText, workspace["Mobs "].Dummies["guy"].Humanoid)
end)

Dummies:Button("Apply To Dummy 2", function()
	DummyEvent:FireServer(ApplyText, workspace["Mobs "].Dummies["guy1"].Humanoid)
end)

Dummies:Button("Apply To Dummy 3", function()
	DummyEvent:FireServer(ApplyText, workspace["Mobs "].Dummies["guy2"].Humanoid)
end)

Dummies:Button("Apply To All", function()
	DummyEvent:FireServer(ApplyText, workspace["Mobs "].Dummies["guy"].Humanoid)
	DummyEvent:FireServer(ApplyText, workspace["Mobs "].Dummies["guy1"].Humanoid)
	DummyEvent:FireServer(ApplyText, workspace["Mobs "].Dummies["guy2"].Humanoid)
end)
