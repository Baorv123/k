-- SCRIPT HOÀN CHỈNH TÍCH HỢP: OVERVIEW + MUSIC PLAYER + RAW PLAYLIST + TEST ÂM THANH
-- Đặt trong StarterPlayerScripts hoặc chạy trực tiếp qua LocalScript

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Stats = game:GetService("Stats")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ==========================================
-- 1. CẤU HÌNH PLAYLIST (CÓ SẴN BÁNH MÌ KHÔNG & RAW URL)
-- ==========================================
local RAW_PLAYLIST_URL = "" -- Dán link Raw (.lua) của bạn vào đây nếu muốn tải từ xa, để trống sẽ dùng danh sách bên dưới

local FallbackPlaylist = {
	{ Title = "Bánh Mì Không", Artist = "Đạt G x DuUyen", SoundId = "rbxassetid://122941949831855" },
	{ Title = "Chill Lo-Fi 01", Artist = "Studio", SoundId = "rbxassetid://1837849285" },
	{ Title = "Night Drive", Artist = "Synth", SoundId = "rbxassetid://9043887091" },
}

local Playlist = {}

local function loadPlaylistData()
	if RAW_PLAYLIST_URL ~= "" then
		local ok, result = pcall(function()
			local rawText = game:HttpGet(RAW_PLAYLIST_URL)
			local loader = loadstring(rawText)
			return loader and loader() or nil
		end)
		if ok and type(result) == "table" and #result > 0 then
			return result, "Raw Loaded (" .. tostring(#result) .. ")"
		end
	end
	return table.clone(FallbackPlaylist), "Local (" .. tostring(#FallbackPlaylist) .. ")"
end

local playlistSourceText = ""
Playlist, playlistSourceText = loadPlaylistData()

-- ==========================================
-- 2. HỆ THỐNG PHÁT NHẠC & KIỂM TRA ÂM THANH
-- ==========================================
local musicSound = SoundService:FindFirstChild("IntegratedHubMusicSound")
if musicSound then
	musicSound:Destroy()
end

musicSound = Instance.new("Sound")
musicSound.Name = "IntegratedHubMusicSound"
musicSound.Looped = false
musicSound.Volume = 0.85
musicSound.RollOffMaxDistance = 0
musicSound.Parent = SoundService

local duckGameAudio = true
local savedGameVolumes = {}

local function setGameAudioDucking(active)
	if not duckGameAudio then return end
	if active then
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("Sound") and obj ~= musicSound then
				if savedGameVolumes[obj] == nil then
					savedGameVolumes[obj] = obj.Volume
				end
				obj.Volume = obj.Volume * 0.2
			end
		end
	else
		for obj, vol in pairs(savedGameVolumes) do
			if obj and obj.Parent then
				obj.Volume = vol
			end
		end
		table.clear(savedGameVolumes)
	end
end

-- ==========================================
-- 3. GIAO DIỆN CHÍNH & NÚT NỔI
-- ==========================================
local oldGui = playerGui:FindFirstChild("CompleteIntegratedMusicHub")
if oldGui then
	oldGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CompleteIntegratedMusicHub"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Nút nổi mở/thu gọn bảng
local floatBtn = Instance.new("TextButton")
floatBtn.Name = "FloatToggleBtn"
floatBtn.Size = UDim2.new(0, 46, 0, 46)
floatBtn.Position = UDim2.new(1, -60, 1, -108)
floatBtn.BackgroundColor3 = Color3.fromRGB(255, 193, 7)
floatBtn.TextColor3 = Color3.fromRGB(25, 25, 30)
floatBtn.Text = "🎵"
floatBtn.TextSize = 20
floatBtn.Font = Enum.Font.GothamBold
floatBtn.Active = true
floatBtn.Draggable = true
floatBtn.Parent = screenGui
Instance.new("UICorner", floatBtn).CornerRadius = UDim.new(1, 0)
local floatStroke = Instance.new("UIStroke")
floatStroke.Color = Color3.fromRGB(255, 255, 255)
floatStroke.Thickness = 2
floatStroke.Parent = floatBtn

-- Khung chính
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 470, 0, 275)
mainFrame.Position = UDim2.new(0.5, -235, 0.5, -137)
mainFrame.BackgroundColor3 = Color3.fromRGB(68, 56, 168)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Visible = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 16)

local bgGrad = Instance.new("UIGradient")
bgGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(92, 64, 196)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(70, 94, 210)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(52, 138, 214)),
})
bgGrad.Rotation = 15
bgGrad.Parent = mainFrame

-- Cột trái: Đồng hồ, ngày, FPS, Ping
local leftPanel = Instance.new("Frame")
leftPanel.Size = UDim2.new(0, 126, 1, -20)
leftPanel.Position = UDim2.new(0, 10, 0, 10)
leftPanel.BackgroundColor3 = Color3.fromRGB(20, 22, 42)
leftPanel.BackgroundTransparency = 0.45
leftPanel.BorderSizePixel = 0
leftPanel.Parent = mainFrame
Instance.new("UICorner", leftPanel).CornerRadius = UDim.new(0, 12)

local clockLabel = Instance.new("TextLabel")
clockLabel.Size = UDim2.new(1, -10, 0, 34)
clockLabel.Position = UDim2.new(0, 5, 0, 12)
clockLabel.BackgroundTransparency = 1
clockLabel.Text = "00:00"
clockLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
clockLabel.Font = Enum.Font.GothamBold
clockLabel.TextSize = 24
clockLabel.Parent = leftPanel

local dateLabel = Instance.new("TextLabel")
dateLabel.Size = UDim2.new(1, -10, 0, 18)
dateLabel.Position = UDim2.new(0, 5, 0, 46)
dateLabel.BackgroundTransparency = 1
dateLabel.Text = "05/12/2026"
dateLabel.TextColor3 = Color3.fromRGB(215, 220, 255)
dateLabel.Font = Enum.Font.Gotham
dateLabel.TextSize = 11
dateLabel.Parent = leftPanel

local fpsPill = Instance.new("TextLabel")
fpsPill.Size = UDim2.new(1, -16, 0, 28)
fpsPill.Position = UDim2.new(0, 8, 1, -72)
fpsPill.BackgroundColor3 = Color3.fromRGB(25, 27, 45)
fpsPill.BackgroundTransparency = 0.25
fpsPill.Text = "● 60 FPS"
fpsPill.TextColor3 = Color3.fromRGB(255, 110, 110)
fpsPill.Font = Enum.Font.GothamBold
fpsPill.TextSize = 12
fpsPill.Parent = leftPanel
Instance.new("UICorner", fpsPill).CornerRadius = UDim.new(1, 0)

local pingPill = Instance.new("TextLabel")
pingPill.Size = UDim2.new(1, -16, 0, 28)
pingPill.Position = UDim2.new(0, 8, 1, -38)
pingPill.BackgroundColor3 = Color3.fromRGB(25, 27, 45)
pingPill.BackgroundTransparency = 0.25
pingPill.Text = "● 50 ms"
pingPill.TextColor3 = Color3.fromRGB(95, 235, 130)
pingPill.Font = Enum.Font.GothamBold
pingPill.TextSize = 12
pingPill.Parent = leftPanel
Instance.new("UICorner", pingPill).CornerRadius = UDim.new(1, 0)

-- Khu vực phải
local rightArea = Instance.new("Frame")
rightArea.Size = UDim2.new(1, -152, 1, -20)
rightArea.Position = UDim2.new(0, 144, 0, 10)
rightArea.BackgroundTransparency = 1
rightArea.Parent = mainFrame

-- Thanh Tab: Overview | Music
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, 0, 0, 30)
tabBar.Position = UDim2.new(0, 0, 0, 0)
tabBar.BackgroundColor3 = Color3.fromRGB(25, 28, 52)
tabBar.BackgroundTransparency = 0.35
tabBar.BorderSizePixel = 0
tabBar.Parent = rightArea
Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 10)

local overviewTab = Instance.new("TextButton")
overviewTab.Size = UDim2.new(0.5, -4, 1, -6)
overviewTab.Position = UDim2.new(0, 3, 0, 3)
overviewTab.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
overviewTab.TextColor3 = Color3.fromRGB(25, 28, 52)
overviewTab.Text = "Overview"
overviewTab.Font = Enum.Font.GothamBold
overviewTab.TextSize = 12
overviewTab.Parent = tabBar
Instance.new("UICorner", overviewTab).CornerRadius = UDim.new(0, 8)

local musicTab = Instance.new("TextButton")
musicTab.Size = UDim2.new(0.5, -4, 1, -6)
musicTab.Position = UDim2.new(0.5, 1, 0, 3)
musicTab.BackgroundColor3 = Color3.fromRGB(45, 50, 85)
musicTab.BackgroundTransparency = 0.5
musicTab.TextColor3 = Color3.fromRGB(220, 225, 255)
musicTab.Text = "Music"
musicTab.Font = Enum.Font.GothamBold
musicTab.TextSize = 12
musicTab.Parent = tabBar
Instance.new("UICorner", musicTab).CornerRadius = UDim.new(0, 8)

-- ==========================================
-- 4. TAB OVERVIEW
-- ==========================================
local overviewPage = Instance.new("Frame")
overviewPage.Size = UDim2.new(1, 0, 1, -38)
overviewPage.Position = UDim2.new(0, 0, 0, 38)
overviewPage.BackgroundTransparency = 1
overviewPage.Visible = true
overviewPage.Parent = rightArea

local function makeCard(pos, size, topStr, botStr)
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	f.BackgroundTransparency = 0.78
	f.BorderSizePixel = 0
	f.Parent = overviewPage
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 12)

	local l1 = Instance.new("TextLabel")
	l1.Size = UDim2.new(1, -8, 0.5, -2)
	l1.Position = UDim2.new(0, 4, 0, 4)
	l1.BackgroundTransparency = 1
	l1.Text = topStr
	l1.TextColor3 = Color3.fromRGB(25, 28, 52)
	l1.Font = Enum.Font.GothamBold
	l1.TextSize = 13
	l1.Parent = f

	local l2 = Instance.new("TextLabel")
	l2.Size = UDim2.new(1, -8, 0.5, -4)
	l2.Position = UDim2.new(0, 4, 0.5, 0)
	l2.BackgroundTransparency = 1
	l2.Text = botStr
	l2.TextColor3 = Color3.fromRGB(55, 60, 95)
	l2.Font = Enum.Font.GothamMedium
	l2.TextSize = 12
	l2.TextTruncate = Enum.TextTruncate.AtEnd
	l2.Parent = f
	return l1, l2
end

makeCard(UDim2.new(0, 0, 0, 0), UDim2.new(0.48, -4, 0.48, -4), "Playlist", playlistSourceText)
local _, sessionVal = makeCard(UDim2.new(0.52, 0, 0, 0), UDim2.new(0.48, 0, 0.48, -4), "Session", "00:00")
local _, audioStateVal = makeCard(UDim2.new(0, 0, 0.52, 0), UDim2.new(0.48, -4, 0.48, 0), "Audio Check", "Idle")
local _, nowPlayingCardVal = makeCard(UDim2.new(0.52, 0, 0.52, 0), UDim2.new(0.48, 0, 0.48, 0), "Music", "Stopped")

-- ==========================================
-- 5. TAB MUSIC
-- ==========================================
local musicPage = Instance.new("Frame")
musicPage.Size = UDim2.new(1, 0, 1, -38)
musicPage.Position = UDim2.new(0, 0, 0, 38)
musicPage.BackgroundTransparency = 1
musicPage.Visible = false
musicPage.Parent = rightArea

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, 0, 0, 26)
searchBox.Position = UDim2.new(0, 0, 0, 0)
searchBox.BackgroundColor3 = Color3.fromRGB(22, 25, 48)
searchBox.BackgroundTransparency = 0.25
searchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
searchBox.PlaceholderText = "Tìm tên bài hoặc nghệ sĩ (vd: Bánh Mì Không)..."
searchBox.PlaceholderColor3 = Color3.fromRGB(165, 175, 215)
searchBox.Text = ""
searchBox.ClearTextOnFocus = false
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 11
searchBox.Parent = musicPage
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 8)

local listScroll = Instance.new("ScrollingFrame")
listScroll.Size = UDim2.new(1, 0, 0, 82)
listScroll.Position = UDim2.new(0, 0, 0, 30)
listScroll.BackgroundColor3 = Color3.fromRGB(22, 25, 48)
listScroll.BackgroundTransparency = 0.35
listScroll.BorderSizePixel = 0
listScroll.ScrollBarThickness = 4
listScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
listScroll.Parent = musicPage
Instance.new("UICorner", listScroll).CornerRadius = UDim.new(0, 8)

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 3)
listLayout.Parent = listScroll

local ctrlRow = Instance.new("Frame")
ctrlRow.Size = UDim2.new(1, 0, 0, 30)
ctrlRow.Position = UDim2.new(0, 0, 0, 118)
ctrlRow.BackgroundTransparency = 1
ctrlRow.Parent = musicPage

local function makeBtn(txt, xS, wS, col)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(wS, -3, 1, 0)
	b.Position = UDim2.new(xS, 0, 0, 0)
	b.BackgroundColor3 = col
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Text = txt
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.Parent = ctrlRow
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
	return b
end

local prevBtn = makeBtn("⏮", 0.00, 0.14, Color3.fromRGB(42, 48, 86))
local playBtn = makeBtn("▶ Phát", 0.14, 0.28, Color3.fromRGB(16, 165, 115))
local nextBtn = makeBtn("⏭", 0.42, 0.14, Color3.fromRGB(42, 48, 86))
local loopBtn = makeBtn("🔁 Tắt", 0.56, 0.20, Color3.fromRGB(55, 62, 105))
local volDownBtn = makeBtn("🔉-", 0.76, 0.12, Color3.fromRGB(42, 48, 86))
local volUpBtn = makeBtn("🔊+", 0.88, 0.12, Color3.fromRGB(42, 48, 86))

local statusLine = Instance.new("TextLabel")
statusLine.Size = UDim2.new(1, 0, 0, 22)
statusLine.Position = UDim2.new(0, 0, 1, -22)
statusLine.BackgroundTransparency = 1
statusLine.Text = "Vol: 85% | Sẵn sàng phát Bánh Mì Không"
statusLine.TextColor3 = Color3.fromRGB(255, 255, 255)
statusLine.TextXAlignment = Enum.TextXAlignment.Left
statusLine.TextTruncate = Enum.TextTruncate.AtEnd
statusLine.Font = Enum.Font.GothamMedium
statusLine.TextSize = 11
statusLine.Parent = musicPage

-- ==========================================
-- 6. LOGIC PHÁT NHẠC, DEBUG & TÌM KIẾM
-- ==========================================
local currentIndex = 1
local filteredSongs = table.clone(Playlist)
local isLooping = false

local function refreshStatusText(extraNote)
	local volPct = math.clamp(math.round(musicSound.Volume * 100), 0, 200)
	local track = Playlist[currentIndex]
	local nameStr = track and (track.Title .. " - " .. track.Artist) or "Không có bài"
	if extraNote and extraNote ~= "" then
		statusLine.Text = string.format("Vol: %d%% | %s | %s", volPct, nameStr, extraNote)
	else
		statusLine.Text = string.format("Vol: %d%% | %s", volPct, nameStr)
	end
end

local function playTrackAt(idx)
	if #Playlist == 0 then return end
	currentIndex = ((idx - 1) % #Playlist) + 1
	local song = Playlist[currentIndex]

	musicSound:Stop()
	musicSound.SoundId = song.SoundId
	musicSound.TimePosition = 0
	musicSound:Play()

	setGameAudioDucking(true)
	playBtn.Text = "⏹ Dừng"
	playBtn.BackgroundColor3 = Color3.fromRGB(210, 65, 85)
	nowPlayingCardVal.Text = song.Title
	audioStateVal.Text = "Checking..."
	refreshStatusText("Đang tải audio...")

	task.spawn(function()
		if not musicSound.IsLoaded then
			pcall(function()
				musicSound.Loaded:Wait()
			end)
		end
		task.wait(0.25)

		local dur = math.round(musicSound.TimeLength)
		print("[MusicHub] Bài:", song.Title, "| ID:", song.SoundId, "| Loaded:", musicSound.IsLoaded, "| TimeLength:", dur)

		if not musicSound.IsLoaded or dur <= 0 then
			audioStateVal.Text = "No Audio / Blocked"
			refreshStatusText("⚠️ ID chưa tải được hoặc không có tiếng")
		else
			audioStateVal.Text = "OK (" .. tostring(dur) .. "s)"
			refreshStatusText("Đang phát (" .. tostring(dur) .. "s)")
		end
	end)
end

local function stopTrack()
	musicSound:Stop()
	setGameAudioDucking(false)
	playBtn.Text = "▶ Phát"
	playBtn.BackgroundColor3 = Color3.fromRGB(16, 165, 115)
	nowPlayingCardVal.Text = "Stopped"
	audioStateVal.Text = "Idle"
	refreshStatusText("Đã dừng")
end

local function rebuildSongList()
	for _, child in ipairs(listScroll:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	local query = string.lower(searchBox.Text)
	filteredSongs = {}

	for _, song in ipairs(Playlist) do
		local mTitle = string.find(string.lower(song.Title), query, 1, true)
		local mArtist = string.find(string.lower(song.Artist), query, 1, true)
		if query == "" or mTitle or mArtist then
			table.insert(filteredSongs, song)
		end
	end

	for i, song in ipairs(filteredSongs) do
		local rowBtn = Instance.new("TextButton")
		rowBtn.Size = UDim2.new(1, -6, 0, 24)
		rowBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 92)
		rowBtn.BackgroundTransparency = 0.2
		rowBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		rowBtn.Text = string.format("%02d. %s  [%s]", i, song.Title, song.Artist)
		rowBtn.TextXAlignment = Enum.TextXAlignment.Left
		rowBtn.TextTruncate = Enum.TextTruncate.AtEnd
		rowBtn.Font = Enum.Font.Gotham
		rowBtn.TextSize = 11
		rowBtn.Parent = listScroll
		Instance.new("UICorner", rowBtn).CornerRadius = UDim.new(0, 6)

		rowBtn.MouseButton1Click:Connect(function()
			for origIdx, origSong in ipairs(Playlist) do
				if origSong == song then
					playTrackAt(origIdx)
					break
				end
			end
		end)
	end

	listScroll.CanvasSize = UDim2.new(0, 0, 0, #filteredSongs * 27)
end

local function selectTab(name)
	local toMusic = (name == "Music")
	overviewPage.Visible = not toMusic
	musicPage.Visible = toMusic

	if toMusic then
		musicTab.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		musicTab.BackgroundTransparency = 0
		musicTab.TextColor3 = Color3.fromRGB(25, 28, 52)

		overviewTab.BackgroundColor3 = Color3.fromRGB(45, 50, 85)
		overviewTab.BackgroundTransparency = 0.5
		overviewTab.TextColor3 = Color3.fromRGB(220, 225, 255)
	else
		overviewTab.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		overviewTab.BackgroundTransparency = 0
		overviewTab.TextColor3 = Color3.fromRGB(25, 28, 52)

		musicTab.BackgroundColor3 = Color3.fromRGB(45, 50, 85)
		musicTab.BackgroundTransparency = 0.5
		musicTab.TextColor3 = Color3.fromRGB(220, 225, 255)
	end
end

overviewTab.MouseButton1Click:Connect(function() selectTab("Overview") end)
musicTab.MouseButton1Click:Connect(function() selectTab("Music") end)
searchBox:GetPropertyChangedSignal("Text"):Connect(rebuildSongList)

playBtn.MouseButton1Click:Connect(function()
	if musicSound.IsPlaying then
		stopTrack()
	else
		local targetIdx = currentIndex
		if searchBox.Text ~= "" and #filteredSongs > 0 then
			for origIdx, origSong in ipairs(Playlist) do
				if origSong == filteredSongs[1] then
					targetIdx = origIdx
					break
				end
			end
		end
		playTrackAt(targetIdx)
	end
end)

nextBtn.MouseButton1Click:Connect(function() playTrackAt(currentIndex + 1) end)
prevBtn.MouseButton1Click:Connect(function() playTrackAt(currentIndex - 1) end)

loopBtn.MouseButton1Click:Connect(function()
	isLooping = not isLooping
	musicSound.Looped = isLooping
	loopBtn.Text = isLooping and "🔁 Bật" or "🔁 Tắt"
	loopBtn.BackgroundColor3 = isLooping and Color3.fromRGB(95, 75, 210) or Color3.fromRGB(55, 62, 105)
end)

volDownBtn.MouseButton1Click:Connect(function()
	musicSound.Volume = math.clamp(musicSound.Volume - 0.1, 0, 2)
	refreshStatusText()
end)

volUpBtn.MouseButton1Click:Connect(function()
	musicSound.Volume = math.clamp(musicSound.Volume + 0.1, 0, 2)
	refreshStatusText()
end)

musicSound.Ended:Connect(function()
	if not isLooping then
		playTrackAt(currentIndex + 1)
	end
end)

floatBtn.MouseButton1Click:Connect(function()
	mainFrame.Visible = not mainFrame.Visible
end)

-- ==========================================
-- 7. ĐỒNG HỒ, FPS, PING & SESSION
-- ==========================================
local tStart = os.clock()
local frames = 0
local accum = 0

RunService.RenderStepped:Connect(function(dt)
	frames += 1
	accum += dt
	if accum >= 0.5 then
		local fps = math.round(frames / accum)
		frames = 0
		accum = 0
		fpsPill.Text = string.format("● %d FPS", fps)
	end

	local now = os.date("*t")
	clockLabel.Text = string.format("%02d:%02d", now.hour, now.min)
	dateLabel.Text = string.format("%02d/%02d/%04d", now.day, now.month, now.year)

	local sec = math.floor(os.clock() - tStart)
	sessionVal.Text = string.format("%02d:%02d", math.floor(sec / 60), sec % 60)

	local pingItem = Stats.Network.ServerStatsItem["Data Ping"]
	if pingItem then
		pingPill.Text = string.format("● %d ms", math.round(pingItem:GetValue()))
	end
end)

rebuildSongList()
refreshStatusText()

-- Tự động test phát bài đầu tiên ("Bánh Mì Không") khi chạy script
task.defer(function()
	playTrackAt(1)
end)
