--========================================================
-- FRUIT TRACKER - VERSÃO FINAL
--========================================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local UPDATE_TIME = 0.5

--========================================================
-- GUI
--========================================================

local old = playerGui:FindFirstChild("FruitTracker")

if old then
	old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "FruitTracker"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.fromOffset(360,420)
main.Position = UDim2.fromOffset(30,100)
main.BackgroundColor3 = Color3.fromRGB(24,24,24)
main.BorderSizePixel = 0
main.Active = true
main.Parent = gui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0,12)
mainCorner.Parent = main

--========================================================
-- HEADER
--========================================================

local header = Instance.new("Frame")
header.Size = UDim2.new(1,0,0,55)
header.BackgroundColor3 = Color3.fromRGB(38,38,38)
header.BorderSizePixel = 0
header.Active = true
header.Parent = main

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0,12)
headerCorner.Parent = header

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1,-90,1,0)
title.Position = UDim2.fromOffset(12,0)
title.BackgroundTransparency = 1
title.Text = "🍎  FRUTAS SPAWNADAS"
title.TextColor3 = Color3.new(1,1,1)
title.TextSize = 18
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local counter = Instance.new("TextLabel")
counter.Size = UDim2.fromOffset(35,55)
counter.Position = UDim2.new(1,-82,0,0)
counter.BackgroundTransparency = 1
counter.Text = "0"
counter.TextColor3 = Color3.fromRGB(190,190,190)
counter.TextSize = 15
counter.Font = Enum.Font.GothamBold
counter.Parent = header

local minimize = Instance.new("TextButton")
minimize.Size = UDim2.fromOffset(40,40)
minimize.Position = UDim2.new(1,-45,0,7)
minimize.BackgroundTransparency = 1
minimize.Text = "−"
minimize.TextColor3 = Color3.new(1,1,1)
minimize.TextSize = 25
minimize.Font = Enum.Font.GothamBold
minimize.Parent = header

--========================================================
-- LISTA
--========================================================

local list = Instance.new("ScrollingFrame")
list.Name = "FruitList"
list.Position = UDim2.fromOffset(10,65)
list.Size = UDim2.new(1,-20,1,-75)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.CanvasSize = UDim2.new(0,0,0,0)
list.Parent = main

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0,6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

--========================================================
-- NOMES QUE DEVEM SER IGNORADOS
--========================================================

local ignoredNames = {
	["fruit"] = true,
	["handle"] = true,
	["initialposes"] = true,
	["initialpose"] = true,
	["model"] = true,
	["part"] = true,
	["mesh"] = true,
	["root"] = true,
	["main"] = true,
	["attachment"] = true,
	["weld"] = true,
	["weldconstraint"] = true,
	["motor6d"] = true,
}

local function cleanName(value)

	if typeof(value) ~= "string" then
		return nil
	end

	value = value:gsub("^%s+", "")
	value = value:gsub("%s+$", "")

	if value == "" then
		return nil
	end

	if ignoredNames[value:lower()] then
		return nil
	end

	return value
end

--========================================================
-- ATRIBUTOS
--========================================================

local function getAttributeName(object)

	local possibleNames = {
		"FruitName",
		"DisplayName",
		"ItemName",
		"FruitType",
		"FruitNameDisplay"
	}

	for _, attributeName in ipairs(possibleNames) do

		local value =
			object:GetAttribute(attributeName)

		local name =
			cleanName(value)

		if name then
			return name
		end
	end

	return nil
end

--========================================================
-- STRINGVALUES
--========================================================

local function getStringValueName(object)

	for _, child in ipairs(
		object:GetDescendants()
	) do

		if child:IsA("StringValue") then

			local valueName =
				child.Name:lower()

			if valueName == "fruitname"
				or valueName == "displayname"
				or valueName == "itemname"
				or valueName == "fruittype" then

				local name =
					cleanName(child.Value)

				if name then
					return name
				end
			end
		end
	end

	return nil
end

--========================================================
-- PROCURAR NOME REAL
--========================================================

local function getFruitName(fruit)

	-- PRIORIDADE 1:
	-- atributo no próprio Fruit
	local name =
		getAttributeName(fruit)

	if name then
		return name
	end

	-- PRIORIDADE 2:
	-- StringValue
	name =
		getStringValueName(fruit)

	if name then
		return name
	end

	-- PRIORIDADE 3:
	-- atributos de objetos internos
	for _, object in ipairs(
		fruit:GetDescendants()
	) do

		-- Nunca tentar usar InitialPoses
		if object.Name:lower()
			~= "initialposes" then

			name =
				getAttributeName(object)

			if name then
				return name
			end
		end
	end

	--====================================================
	-- IMPORTANTE:
	-- NÃO usamos o nome de Model/Folder interno aqui.
	--
	-- Isso evita:
	-- InitialPoses
	-- Handle
	-- Mesh
	-- objetos da animação
	--====================================================

	return "Fruit"
end

--========================================================
-- HANDLE / PARTE DA FRUTA
--========================================================

local function getMainPart(fruit)

	if fruit:IsA("BasePart") then
		return fruit
	end

	if not fruit:IsA("Model") then
		return nil
	end

	if fruit.PrimaryPart then
		return fruit.PrimaryPart
	end

	local handle =
		fruit:FindFirstChild(
			"Handle",
			true
		)

	if handle and handle:IsA("BasePart") then
		return handle
	end

	return fruit:FindFirstChildWhichIsA(
		"BasePart",
		true
	)
end

--========================================================
-- TEXTO ACIMA DA FRUTA
--========================================================

local function createFruitDisplay(fruit, fruitName)

	local part =
		getMainPart(fruit)

	if not part then
		return
	end

	local oldDisplay =
		part:FindFirstChild(
			"FruitNameDisplay"
		)

	if oldDisplay then
		oldDisplay:Destroy()
	end

	local billboard =
		Instance.new("BillboardGui")

	billboard.Name =
		"FruitNameDisplay"

	billboard.Adornee =
		part

	billboard.Size =
		UDim2.fromOffset(190,30)

	billboard.StudsOffsetWorldSpace =
		Vector3.new(0,4,0)

	billboard.AlwaysOnTop = true
	billboard.MaxDistance = math.huge
	billboard.Parent = part

	local text =
		Instance.new("TextLabel")

	text.Size =
		UDim2.fromScale(1,1)

	text.BackgroundTransparency = 1

	text.Text =
		fruitName

	text.TextColor3 =
		Color3.new(1,1,1)

	text.TextStrokeColor3 =
		Color3.new(0,0,0)

	text.TextStrokeTransparency = 0

	text.TextSize = 14

	text.Font =
		Enum.Font.GothamBold

	text.Parent = billboard
end

--========================================================
-- ITEM DO MENU
--========================================================

local function createListItem(name)

	local item =
		Instance.new("TextLabel")

	item.Size =
		UDim2.new(1,-5,0,42)

	item.BackgroundColor3 =
		Color3.fromRGB(45,45,45)

	item.BorderSizePixel = 0

	item.Text =
		"🍎  " .. name

	item.TextColor3 =
		Color3.new(1,1,1)

	item.TextSize = 15

	item.Font =
		Enum.Font.GothamBold

	item.TextXAlignment =
		Enum.TextXAlignment.Left

	item.Parent = list

	local padding =
		Instance.new("UIPadding")

	padding.PaddingLeft =
		UDim.new(0,10)

	padding.Parent = item

	local corner =
		Instance.new("UICorner")

	corner.CornerRadius =
		UDim.new(0,8)

	corner.Parent = item
end

--========================================================
-- ENCONTRAR FRUTAS
--========================================================

local function findFruits()

	local fruits = {}
	local alreadyFound = {}

	for _, object in ipairs(
		workspace:GetDescendants()
	) do

		-- SOMENTE O MODEL EXATO "Fruit"
		if object:IsA("Model")
			and object.Name == "Fruit" then

			if not alreadyFound[object] then

				alreadyFound[object] = true

				table.insert(
					fruits,
					object
				)
			end
		end
	end

	return fruits
end

--========================================================
-- ATUALIZAR
--========================================================

local function update()

	for _, child in ipairs(
		list:GetChildren()
	) do

		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	local fruits =
		findFruits()

	counter.Text =
		tostring(#fruits)

	if #fruits == 0 then

		local empty =
			Instance.new("TextLabel")

		empty.Size =
			UDim2.new(1,-5,0,50)

		empty.BackgroundTransparency = 1

		empty.Text =
			"Nenhuma fruta encontrada."

		empty.TextColor3 =
			Color3.fromRGB(170,170,170)

		empty.TextSize = 15

		empty.Font =
			Enum.Font.Gotham

		empty.Parent = list

	else

		for _, fruit in ipairs(fruits) do

			local fruitName =
				getFruitName(fruit)

			createFruitDisplay(
				fruit,
				fruitName
			)

			createListItem(
				fruitName
			)
		end
	end

	list.CanvasSize =
		UDim2.new(
			0,
			0,
			0,
			layout.AbsoluteContentSize.Y + 10
		)
end

--========================================================
-- ARRASTAR
--========================================================

local dragging = false
local dragStart
local startPosition

header.InputBegan:Connect(function(input)

	if input.UserInputType ==
		Enum.UserInputType.MouseButton1 then

		dragging = true

		dragStart =
			input.Position

		startPosition =
			main.Position
	end
end)

UserInputService.InputChanged:Connect(function(input)

	if not dragging then
		return
	end

	if input.UserInputType ==
		Enum.UserInputType.MouseMovement then

		local delta =
			input.Position - dragStart

		main.Position = UDim2.new(
			startPosition.X.Scale,
			startPosition.X.Offset + delta.X,

			startPosition.Y.Scale,
			startPosition.Y.Offset + delta.Y
		)
	end
end)

UserInputService.InputEnded:Connect(function(input)

	if input.UserInputType ==
		Enum.UserInputType.MouseButton1 then

		dragging = false
	end
end)

--========================================================
-- MINIMIZAR
--========================================================

local minimized = false

minimize.MouseButton1Click:Connect(function()

	minimized = not minimized

	if minimized then

		list.Visible = false

		main.Size =
			UDim2.fromOffset(360,55)

		minimize.Text = "+"

	else

		list.Visible = true

		main.Size =
			UDim2.fromOffset(360,420)

		minimize.Text = "−"
	end
end)

--========================================================
-- ATUALIZAÇÃO AUTOMÁTICA
--========================================================

task.spawn(function()

	while gui.Parent do

		if not minimized then
			update()
		end

		task.wait(UPDATE_TIME)
	end
end)

update()