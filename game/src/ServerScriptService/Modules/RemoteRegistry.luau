--!strict
--[[
	RemoteRegistry — akses RemoteEvent di ReplicatedStorage.Remotes dari server.
	Remote didefinisikan statis di default.project.json; kalau ternyata hilang
	(misalnya terhapus manual di Studio), dibuat ulang supaya client tidak macet menunggu.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteRegistry = {}

function RemoteRegistry.getEvent(name: string): RemoteEvent
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	local existing = (folder :: Instance):FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	return remote
end

return RemoteRegistry
