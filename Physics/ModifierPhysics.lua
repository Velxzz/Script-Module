_G.UIElements = _G.UIElements or {}
_G.LogicState = _G.LogicState or {}
_G.PhysicsState = _G.PhysicsState or {}
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local state = _G.LogicState
state.spawnedBlocks = state.spawnedBlocks or {}
state.currentIndex = state.currentIndex or 1
state.currentTransitionTime = state.currentTransitionTime or 0
state.startingCFrame = state.startingCFrame or nil
state.activeFeatures = (state.activeFeatures ~= nil) and state.activeFeatures or true
state.isRunning = (state.isRunning ~= nil) and state.isRunning or false
local function createVisualBlock(cf)
    local block = Instance.new("Part")
    block.Size = Vector3.new(1, 10, 1)
    block.CFrame = cf
    block.Anchored = true
    block.CanCollide = false
    block.Transparency = 0.5
    block.Material = Enum.Material.SmoothPlastic
    block.Color = Color3.fromRGB(255, 255, 255)
    local texture = Instance.new("Texture")
    texture.Face = Enum.NormalId.Top
    texture.Texture = "rbxassetid://620583021"
    texture.Parent = block
    block.Parent = workspace
    table.insert(state.spawnedBlocks, block)
    return block
end
_G.PhysicsState.createVisualBlock = createVisualBlock
local function removeTire()
    local char = LocalPlayer.Character
    if not char then return end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid or not humanoid.SeatPart then
        if type(state.setTemporaryStatus) == "function" then
            state.setTemporaryStatus("Sit on a bike first!", 2)
        end
        return
    end
    local carModel = humanoid.SeatPart:FindFirstAncestorOfClass("Model")
    if not carModel then
        if type(state.setTemporaryStatus) == "function" then
            state.setTemporaryStatus("Bike model not found!", 2)
        end
        return
    end
    local bodyFolder = carModel:FindFirstChild("Body")
    if not bodyFolder then
        if type(state.setTemporaryStatus) == "function" then
            state.setTemporaryStatus("Body folder not found!", 2)
        end
        return
    end
    local targets = {"RearSuspensionBase", "RearSuspensionBaseHinge", "SwingArmHinge"}
    for _, name in ipairs(targets) do
        local obj = bodyFolder:FindFirstChild(name)
        if obj then obj:Destroy() end
    end
    local steeringHinge = bodyFolder:FindFirstChild("SteeringHinge")
    if steeringHinge then
        local att = steeringHinge:FindFirstChild("Attachment")
        if att then att:Destroy() end
    end
    local displayName = type(state.sensorCarName) == "function" and state.sensorCarName(carModel.Name) or carModel.Name
    if type(state.setTemporaryStatus) == "function" then
        state.setTemporaryStatus("Tire Removed from " .. displayName .. "!", 2.5)
    end
end
_G.PhysicsState.removeTire = removeTire
RunService.Heartbeat:Connect(function(dt)
    if not state.activeFeatures or not state.isRunning or #state.spawnedBlocks == 0 then return end
    local speedVal = type(state.getSpeedValue) == "function" and state.getSpeedValue() or 1
    local char = LocalPlayer.Character
    if not char then return end
    local rootPart = char:FindFirstChild("HumanoidRootPart")
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    local targetPart = (humanoid and humanoid.SeatPart) or rootPart
    if targetPart then
        if targetPart:IsA("BasePart") then
            targetPart.AssemblyLinearVelocity = Vector3.zero
            targetPart.AssemblyAngularVelocity = Vector3.zero
        end
        local targetBlock = state.spawnedBlocks[state.currentIndex]
        if targetBlock then
            local targetCFrame = targetBlock.CFrame
            if speedVal == 0 then
                targetPart.CFrame = targetCFrame
                state.currentIndex = state.currentIndex + 1
                if state.currentIndex > #state.spawnedBlocks then
                    state.currentIndex = 1
                end
                state.startingCFrame = nil
            else
                if not state.startingCFrame then
                    state.startingCFrame = targetPart.CFrame
                    state.currentTransitionTime = 0
                end
                state.currentTransitionTime = state.currentTransitionTime + dt
                if state.currentTransitionTime >= speedVal then
                    targetPart.CFrame = targetCFrame
                    state.currentIndex = state.currentIndex + 1
                    if state.currentIndex > #state.spawnedBlocks then
                        state.currentIndex = 1
                    end
                    state.startingCFrame = nil
                else
                    local alpha = state.currentTransitionTime / speedVal
                    targetPart.CFrame = state.startingCFrame:Lerp(targetCFrame, alpha)
                end
            end
        end
    end
end)
