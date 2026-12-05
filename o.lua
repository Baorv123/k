-- SCRIPT TÍCH HỢP: OVERVIEW + MUSIC + TIMER/STOPWATCH (CÓ THỂ ẨN/HIỆN)
-- Đặt trong StarterPlayerScripts hoặc chạy qua LocalScript

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Stats = game:GetService("Stats")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ==========================================
-- 1. CẤU HÌNH PLAYLIST (RAW URL + DỰ PHÒNG)
-- ==========================================
local RAW_PLAYLIST_URL = "https://raw.githubusercontent.com/Baorv123/k/refs/heads/main/o.lua"

local FallbackPlaylist = {
	{ Title = "Âm thanh #1", Artist = "Upload", SoundId = "rbxassetid://90005628654893" },
	{ Title = "Bánh Mì Không", Artist = "Đạt G x DuUyen", SoundId = "rbxassetid://122941949831855" },
	{ Title = "Chill Lo-Fi 01", Artist = "Studio", SoundId = "rbxassetid://1837849285" },
	{ Title = "Night Drive", Artist = "Synth", SoundId = "rbxassetid://9043887091" },
}

local function fetchPlaylist()
	if RAW_PLAYLIST_URL ~= "" then
		local ok, data = pcall(function()
			local src = game:HttpGet(RAW_PLAYLIST_URL)
			local fn = loadstring(src)
			return fn and fn() or nil
		end)
		if ok and type(data) == "table" and #data > 0 then
			return data, "Raw o.lua (" .. tostring(#data) .. ")"
		end
	end
	return table.clone(FallbackPlaylist), "Local (" .. tostring(#FallbackPlaylist) .. ")"
end

local Playlist, playlistSource = fetchPlaylist()

-- ==========================================
-- 2. HỆ THỐNG ÂM THANH
-- ==========================================
local musicSound = SoundService:FindFirstChild("IntegratedHubMusicSound")
if musicSound then musicSound:Destroy() end

musicSound = Instance.new("Sound")
musicSound.Name = "IntegratedHubMusicSound"
musicSound.Looped = false
musicSound.Volume = 0.85
musicSound.RollOffMaxDistance = 0
musicSound.Parent = SoundService

-- ==========================================
-- 3. TRẠNG THÁI HẸN GIỜ & BẤM GIỜ ĐẶC BIỆT
-- ==========================================
local countdownRemaining = 300 -- Mặc định 5:00 (300 giây)
local countdownRunning = false
local countdownAlertOnDone = true

local stopwatchElapsed = 0
local stopwatchRunning = false
local laps = {}

local function formatMMSS(totalSec)
	totalSec = math.max(0, math.floor(totalSec))
	local mins = math.floor(totalSec / 60)
	local secs = totalSec % 60
	return string.format("%02d:%02d", mins, secs)
end

-- ==========================================
-- 4. GIAO DIỆN CHÍNH & NÚT NỔI ẨN/HIỆN
-- ==========================================
local oldGui = playerGui:FindFirstChild("HubWithTimerGui")
if oldGui then oldGui:Destroy() end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "HubWithTimerGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Nút nổi tổng (mở/ẩn toàn bộ bảng chính)
local floatMainBtn = Instance.new("TextButton")
floatMainBtn.Size = UDim2.new(0, 44, 0, 44)
floatMainBtn.Position = UDim2.new(1, -58, 1, -106)
floatMainBtn.BackgroundColor3 = Color3.fromRGB(255, 193, 7)
floatMainBtn.TextColor3 = Color3.fromRGB(25, 25, 30)
floatMainBtn.Text = "🎵"
floatMainBtn.TextSize = 20
floatMainBtn.Font = Enum.Font.GothamBold
floatMainBtn.Active = true
floatMainBtn.Draggable = true
floatMainBtn.Parent = screenGui
Instance.new("UICorner", floatMainBtn).CornerRadius = UDim.new(1, 0)
local s1 = Instance.new("UIStroke")
s1.Color = Color3.fromRGB(255, 255, 255)
s1.Thickness = 2
s1.Parent = floatMainBtn

-- Nút nổi riêng cho Timer/Stopwatch khi muốn ẩn bảng lớn mà vẫn theo dõi giờ
local floatTimerBtn = Instance.new("TextButton")
floatTimerBtn.Size = UDim2.new(0, 82, 0, 30)
floatTimerBtn.Position = UDim2.new(1, -96, 1, -144)
floatTimerBtn.BackgroundColor3 = Color3.fromRGB(36, 42, 86)
floatTimerBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
floatTimerBtn.Text = "⏱ 05:00"
floatTimerBtn.TextSize = 12
floatTimerBtn.Font = Enum.Font.GothamBold
floatTimerBtn.Active = true
floatTimerBtn.Draggable = true
floatTimerBtn.Visible = false -- Hiện khi người dùng bấm "Ẩn / Mini" phần giờ
floatTimerBtn.Parent = screenGui
Instance.new("UICorner", floatTimerBtn).CornerRadius = UDim.new(1, 0)
local s2 = Instance.new("UIStroke")
s2.Color = Color3.fromRGB(130, 150, 255)
s2.Thickness = 1.5
s2.Parent = floatTimerBtn

-- Khung bảng chính
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 470, 0, 280)
mainFrame.Position = UDim2.new(0.5, -235, 0.5, -140)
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

-- Cột trái: Đồng hồ hệ thống, ngày, FPS, Ping
local leftPanel = Instance.new("Frame")
leftPanel.Size = UDim2.new(0, 124, 1, -20)
leftPanel.Position = UDim2.new(0, 10, 0, 10)
leftPanel.BackgroundColor3 = Color3.fromRGB(20, 22, 42)
leftPanel.BackgroundTransparency = 0.45
leftPanel.BorderSizePixel = 0
leftPanel.Parent = mainFrame
Instance.new("UICorner", leftPanel).CornerRadius = UDim.new(0, 12)

local clockLabel = Instance.new("TextLabel")
clockLabel.Size = UDim2.new(1, -10, 0, 34)
clockLabel.Position = UDim2.new(0, 5, 0, 10)
clockLabel.BackgroundTransparency = 1
clockLabel.Text = "00:00"
clockLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
clockLabel.Font = Enum.Font.GothamBold
clockLabel.TextSize = 24
clockLabel.Parent = leftPanel

local dateLabel = Instance.new("TextLabel")
dateLabel.Size = UDim2.new(1, -10, 0, 18)
dateLabel.Position = UDim2.new(0, 5, 0, 44)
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
rightArea.Size = UDim2.new(1, -150, 1, -20)
rightArea.Position = UDim2.new(0, 142, 0, 10)
rightArea.BackgroundTransparency = 1
rightArea.Parent = mainFrame

-- Thanh 3 Tab: Overview | Music | Timer
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, 0, 0, 30)
tabBar.Position = UDim2.new(0, 0, 0, 0)
tabBar.BackgroundColor3 = Color3.fromRGB(25, 28, 52)
tabBar.BackgroundTransparency = 0.35
tabBar.BorderSizePixel = 0
tabBar.Parent = rightArea
Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 10)

local function makeTabBtn(txt, xScale)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1/3, -4, 1, -6)
	b.Position = UDim2.new(xScale, 2, 0, 3)
	b.BackgroundColor3 = Color3.fromRGB(45, 50, 85)
	b.BackgroundTransparency = 0.5
	b.TextColor3 = Color3.fromRGB(220, 225, 255)
	b.Text = txt
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.Parent = tabBar
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	return b
end

local overviewTab = makeTabBtn("Overview", 0)
local musicTab = makeTabBtn("Music", 1/3)
local timerTab = makeTabBtn("Timer", 2/3)

-- ==========================================
-- 5. TAB OVERVIEW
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
	l1.Size = UDim2.new(1, -8, 0.45, -2)
	l1.Position = UDim2.new(0, 4, 0, 4)
	l1.BackgroundTransparency = 1
	l1.Text = topStr
	l1.TextColor3 = Color3.fromRGB(25, 28, 52)
	l1.Font = Enum.Font.GothamBold
	l1.TextSize = 12
	l1.Parent = f

	local l2 = Instance.new("TextLabel")
	l2.Size = UDim2.new(1, -8, 0.55, -4)
	l2.Position = UDim2.new(0, 4, 0.45, 0)
	l2.BackgroundTransparency = 1
	l2.Text = botStr
	l2.TextColor3 = Color3.fromRGB(45, 50, 88)
	l2.Font = Enum.Font.GothamBold
	l2.TextSize = 14
	l2.TextTruncate = Enum.TextTruncate.AtEnd
	l2.Parent = f
	return l1, l2
end

makeCard(UDim2.new(0, 0, 0, 0), UDim2.new(0.48, -4, 0.48, -4), "Playlist", playlistSource)
local _, ovTimerVal = makeCard(UDim2.new(0.52, 0, 0, 0), UDim2.new(0.48, 0, 0.48, -4), "Hẹn giờ", "05:00")
local _, ovStopwatchVal = makeCard(UDim2.new(0, 0, 0.52, 0), UDim2.new(0.48, -4, 0.48, 0), "Bấm giờ", "00:00")
local _, ovMusicVal = makeCard(UDim2.new(0.52, 0, 0.52, 0), UDim2.new(0.48, 0, 0.48, 0), "Music", "Stopped")

-- ==========================================
-- 6. TAB MUSIC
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
searchBox.PlaceholderText = "Tìm tên bài hoặc nghệ sĩ..."
searchBox.PlaceholderColor3 = Color3.fromRGB(165, 175, 215)
searchBox.Text = ""
searchBox.ClearTextOnFocus = false
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 11
searchBox.Parent = musicPage
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 8)

local listScroll = Instance.new("ScrollingFrame")
listScroll.Size = UDim2.new(1, 0, 0, 84)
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
ctrlRow.Position = UDim2.new(0, 0, 0, 120)
ctrlRow.BackgroundTransparency = 1
ctrlRow.Parent = musicPage

local function makeSmallBtn(parent, txt, xS, wS, col)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(wS, -3, 1, 0)
	b.Position = UDim2.new(xS, 0, 0, 0)
	b.BackgroundColor3 = col
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Text = txt
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
	return b
end

local prevBtn = makeSmallBtn(ctrlRow, "⏮", 0.00, 0.14, Color3.fromRGB(42, 48, 86))
local playBtn = makeSmallBtn(ctrlRow, "▶ Phát", 0.14, 0.28, Color3.fromRGB(16, 165, 115))
local nextBtn = makeSmallBtn(ctrlRow, "⏭", 0.42, 0.14, Color3.fromRGB(42, 48, 86))
local loopBtn = makeSmallBtn(ctrlRow, "🔁 Tắt", 0.56, 0.20, Color3.fromRGB(55, 62, 105))
local volDownBtn = makeSmallBtn(ctrlRow, "🔉-", 0.76, 0.12, Color3.fromRGB(42, 48, 86))
local volUpBtn = makeSmallBtn(ctrlRow, "🔊+", 0.88, 0.12, Color3.fromRGB(42, 48, 86))

local musicStatus = Instance.new("TextLabel")
musicStatus.Size = UDim2.new(1, 0, 0, 22)
musicStatus.Position = UDim2.new(0, 0, 1, -22)
musicStatus.BackgroundTransparency = 1
musicStatus.Text = "Vol: 85% | Sẵn sàng phát"
musicStatus.TextColor3 = Color3.fromRGB(255, 255, 255)
musicStatus.TextXAlignment = Enum.TextXAlignment.Left
musicStatus.TextTruncate = Enum.TextTruncate.AtEnd
musicStatus.Font = Enum.Font.GothamMedium
musicStatus.TextSize = 11
musicStatus.Parent = musicPage

-- ==========================================
-- 7. TAB TIMER (HẸN GIỜ + BẤM GIỜ ĐẶC BIỆT + ẨN)
-- ==========================================
local timerPage = Instance.new("Frame")
timerPage.Size = UDim2.new(1, 0, 1, -38)
timerPage.Position = UDim2.new(0, 0, 0, 38)
timerPage.BackgroundTransparency = 1
timerPage.Visible = false
timerPage.Parent = rightArea

-- Khối Hẹn giờ đếm ngược (trên)
local cdBox = Instance.new("Frame")
cdBox.Size = UDim2.new(1, 0, 0, 88)
cdBox.Position = UDim2.new(0, 0, 0, 0)
cdBox.BackgroundColor3 = Color3.fromRGB(22, 25, 48)
cdBox.BackgroundTransparency = 0.3
cdBox.BorderSizePixel = 0
cdBox.Parent = timerPage
Instance.new("UICorner", cdBox).CornerRadius = UDim.new(0, 10)

local cdDisplay = Instance.new("TextLabel")
cdDisplay.Size = UDim2.new(0.45, -6, 0, 34)
cdDisplay.Position = UDim2.new(0, 8, 0, 6)
cdDisplay.BackgroundTransparency = 1
cdDisplay.Text = "⏱ 05:00"
cdDisplay.TextColor3 = Color3.fromRGB(255, 255, 255)
cdDisplay.Font = Enum.Font.GothamBold
cdDisplay.TextSize = 20
cdDisplay.TextXAlignment = Enum.TextXAlignment.Left
cdDisplay.Parent = cdBox

local minInput = Instance.new("TextBox")
minInput.Size = UDim2.new(0.22, -4, 0, 26)
minInput.Position = UDim2.new(0.46, 0, 0, 10)
minInput.BackgroundColor3 = Color3.fromRGB(38, 44, 82)
minInput.TextColor3 = Color3.fromRGB(255, 255, 255)
minInput.PlaceholderText = "Phút"
minInput.Text = "5"
minInput.ClearTextOnFocus = false
minInput.Font = Enum.Font.GothamBold
minInput.TextSize = 12
minInput.Parent = cdBox
Instance.new("UICorner", minInput).CornerRadius = UDim.new(0, 6)

local setCdBtn = makeSmallBtn(cdBox, "Đặt", 0.69, 0.15, Color3.fromRGB(70, 110, 215))
setCdBtn.Size = UDim2.new(0.15, -4, 0, 26)
setCdBtn.Position = UDim2.new(0.69, 0, 0, 10)

local hideTimerBtn = makeSmallBtn(cdBox, "Ẩn", 0.84, 0.16, Color3.fromRGB(95, 75, 210))
hideTimerBtn.Size = UDim2.new(0.16, -6, 0, 26)
hideTimerBtn.Position = UDim2.new(0.84, 0, 0, 10)

local cdRow = Instance.new("Frame")
cdRow.Size = UDim2.new(1, -16, 0, 28)
cdRow.Position = UDim2.new(0, 8, 0, 48)
cdRow.BackgroundTransparency = 1
cdRow.Parent = cdBox

local cdToggleBtn = makeSmallBtn(cdRow, "▶ Bắt đầu", 0.00, 0.34, Color3.fromRGB(16, 165, 115))
local cdResetBtn = makeSmallBtn(cdRow, "↺ Đặt lại", 0.34, 0.30, Color3.fromRGB(52, 58, 98))
local alertToggleBtn = makeSmallBtn(cdRow, "🔔 Báo: Bật", 0.64, 0.36, Color3.fromRGB(75, 85, 130))

-- Khối Bấm giờ đặc biệt (dưới - có ghi mốc Lap)
local swBox = Instance.new("Frame")
swBox.Size = UDim2.new(1, 0, 0, 88)
swBox.Position = UDim2.new(0, 0, 0, 94)
swBox.BackgroundColor3 = Color3.fromRGB(22, 25, 48)
swBox.BackgroundTransparency = 0.3
swBox.BorderSizePixel = 0
swBox.Parent = timerPage
Instance.new("UICorner", swBox).CornerRadius = UDim.new(0, 10)

local swDisplay = Instance.new("TextLabel")
swDisplay.Size = UDim2.new(0.55, -8, 0, 34)
swDisplay.Position = UDim2.new(0, 8, 0, 6)
swDisplay.BackgroundTransparency = 1
swDisplay.Text = "⏲ 00:00"
swDisplay.TextColor3 = Color3.fromRGB(140, 245, 185)
swDisplay.Font = Enum.Font.GothamBold
swDisplay.TextSize = 20
swDisplay.TextXAlignment = Enum.TextXAlignment.Left
swDisplay.Parent = swBox

local lapLabel = Instance.new("TextLabel")
lapLabel.Size = UDim2.new(0.45, -8, 0, 34)
lapLabel.Position = UDim2.new(0.55, 0, 0, 6)
lapLabel.BackgroundTransparency = 1
lapLabel.Text = "Mốc: chưa có"
lapLabel.TextColor3 = Color3.fromRGB(215, 220, 255)
lapLabel.Font = Enum.Font.GothamMedium
lapLabel.TextSize = 11
lapLabel.TextXAlignment = Enum.TextXAlignment.Right
lapLabel.TextTruncate = Enum.TextTruncate.AtEnd
lapLabel.Parent = swBox

local swRow = Instance.new("Frame")
swRow.Size = UDim2.new(1, -16, 0, 28)
swRow.Position = UDim2.new(0, 8, 0, 48)
swRow.BackgroundTransparency = 1
swRow.Parent = swBox

local swToggleBtn = makeSmallBtn(swRow, "▶ Chạy", 0.00, 0.34, Color3.fromRGB(16, 165, 115))
local swLapBtn = makeSmallBtn(swRow, "🚩 Ghi mốc", 0.34, 0.33, Color3.fromRGB(70, 110, 215))
local swResetBtn = makeSmallBtn(swRow, "↺ Xóa", 0.67, 0.33, Color3.fromRGB(52, 58, 98))

-- ==========================================
-- 8. LOGIC NHẠC, TAB, HẸN GIỜ & BẤM GIỜ
-- ==========================================
local currentIndex = 1
local filteredSongs = table.clone(Playlist)
local isLooping = false

local function updateMusicStatus(note)
	local vol = math.clamp(math.round(musicSound.Volume * 100), 0, 200)
	local song = Playlist[currentIndex]
	local name = song and (song.Title .. " - " .. song.Artist) or "Trống"
	musicStatus.Text = note and string.format("Vol: %d%% | %s | %s", vol, name, note) or string.format("Vol: %d%% | %s", vol, name)
end

local function playSong(idx)
	if #Playlist == 0 then return end
	currentIndex = ((idx - 1) % #Playlist) + 1
	local song = Playlist[currentIndex]

	musicSound:Stop()
	musicSound.SoundId = song.SoundId
	musicSound.TimePosition = 0
	musicSound:Play()

	playBtn.Text = "⏹ Dừng"
	playBtn.BackgroundColor3 = Color3.fromRGB(210, 65, 85)
	ovMusicVal.Text = song.Title
	updateMusicStatus("Đang phát")
end

local function stopSong()
	musicSound:Stop()
	playBtn.Text = "▶ Phát"
	playBtn.BackgroundColor3 = Color3.fromRGB(16, 165, 115)
	ovMusicVal.Text = "Stopped"
	updateMusicStatus("Đã dừng")
end

local function rebuildList()
	for _, c in ipairs(listScroll:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end

	local q = string.lower(searchBox.Text)
	filteredSongs = {}
	for _, s in ipairs(Playlist) do
		local hitT = string.find(string.lower(s.Title), q, 1, true)
		local hitA = string.find(string.lower(s.Artist), q, 1, true)
		if q == "" or hitT or hitA then
			table.insert(filteredSongs, s)
		end
	end

	for i, s in ipairs(filteredSongs) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -6, 0, 24)
		b.BackgroundColor3 = Color3.fromRGB(45, 52, 92)
		b.BackgroundTransparency = 0.2
		b.TextColor3 = Color3.fromRGB(255, 255, 255)
		b.Text = string.format("%02d. %s [%s]", i, s.Title, s.Artist)
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.TextTruncate = Enum.TextTruncate.AtEnd
		b.Font = Enum.Font.Gotham
		b.TextSize = 11
		b.Parent = listScroll
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)

		b.MouseButton1Click:Connect(function()
			for origIdx, origSong in ipairs(Playlist) do
				if origSong == s then
					playSong(origIdx)
					break
				end
			end
		end)
	end

	listScroll.CanvasSize = UDim2.new(0, 0, 0, #filteredSongs * 27)
end

local function switchTab(target)
	overviewPage.Visible = (target == "Overview")
	musicPage.Visible = (target == "Music")
	timerPage.Visible = (target == "Timer")

	local map = {
		{ btn = overviewTab, active = (target == "Overview") },
		{ btn = musicTab, active = (target == "Music") },
		{ btn = timerTab, active = (target == "Timer") },
	}
	for _, item in ipairs(map) do
		if item.active then
			item.btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			item.btn.BackgroundTransparency = 0
			item.btn.TextColor3 = Color3.fromRGB(25, 28, 52)
		else
			item.btn.BackgroundColor3 = Color3.fromRGB(45, 50, 85)
			item.btn.BackgroundTransparency = 0.5
			item.btn.TextColor3 = Color3.fromRGB(220, 225, 255)
		end
	end
end

overviewTab.MouseButton1Click:Connect(function() switchTab("Overview") end)
musicTab.MouseButton1Click:Connect(function() switchTab("Music") end)
timerTab.MouseButton1Click:Connect(function() switchTab("Timer") end)

searchBox:GetPropertyChangedSignal("Text"):Connect(rebuildList)

playBtn.MouseButton1Click:Connect(function()
	if musicSound.IsPlaying then
		stopSong()
	else
		local idx = currentIndex
		if searchBox.Text ~= "" and #filteredSongs > 0 then
			for origIdx, origSong in ipairs(Playlist) do
				if origSong == filteredSongs[1] then
					idx = origIdx
					break
				end
			end
		end
		playSong(idx)
	end
end)

nextBtn.MouseButton1Click:Connect(function() playSong(currentIndex + 1) end)
prevBtn.MouseButton1Click:Connect(function() playSong(currentIndex - 1) end)

loopBtn.MouseButton1Click:Connect(function()
	isLooping = not isLooping
	musicSound.Looped = isLooping
	loopBtn.Text = isLooping and "🔁 Bật" or "🔁 Tắt"
	loopBtn.BackgroundColor3 = isLooping and Color3.fromRGB(95, 75, 210) or Color3.fromRGB(55, 62, 105)
end)

volDownBtn.MouseButton1Click:Connect(function()
	musicSound.Volume = math.clamp(musicSound.Volume - 0.1, 0, 2)
	updateMusicStatus()
end)

volUpBtn.MouseButton1Click:Connect(function()
	musicSound.Volume = math.clamp(musicSound.Volume + 0.1, 0, 2)
	updateMusicStatus()
end)

musicSound.Ended:Connect(function()
	if not isLooping then playSong(currentIndex + 1) end
end)

-- Nút điều khiển Hẹn giờ & Bấm giờ đặc biệt
setCdBtn.MouseButton1Click:Connect(function()
	local mins = tonumber(minInput.Text)
	if mins and mins > 0 then
		countdownRunning = false
		cdToggleBtn.Text = "▶ Bắt đầu"
		cdToggleBtn.BackgroundColor3 = Color3.fromRGB(16, 165, 115)
		countdownRemaining = math.clamp(math.floor(mins * 60), 1, 86400)
		cdDisplay.Text = "⏱ " .. formatMMSS(countdownRemaining)
		ovTimerVal.Text = formatMMSS(countdownRemaining)
		floatTimerBtn.Text = "⏱ " .. formatMMSS(countdownRemaining)
	end
end)

cdToggleBtn.MouseButton1Click:Connect(function()
	if countdownRemaining <= 0 then
		local mins = tonumber(minInput.Text) or 5
		countdownRemaining = math.max(1, math.floor(mins * 60))
	end
	countdownRunning = not countdownRunning
	cdToggleBtn.Text = countdownRunning and "⏸ Tạm dừng" or "▶ Tiếp tục"
	cdToggleBtn.BackgroundColor3 = countdownRunning and Color3.fromRGB(215, 130, 35) or Color3.fromRGB(16, 165, 115)
end)

cdResetBtn.MouseButton1Click:Connect(function()
	countdownRunning = false
	local mins = tonumber(minInput.Text) or 5
	countdownRemaining = math.max(1, math.floor(mins * 60))
	cdToggleBtn.Text = "▶ Bắt đầu"
	cdToggleBtn.BackgroundColor3 = Color3.fromRGB(16, 165, 115)
	cdDisplay.Text = "⏱ " .. formatMMSS(countdownRemaining)
	ovTimerVal.Text = formatMMSS(countdownRemaining)
	floatTimerBtn.Text = "⏱ " .. formatMMSS(countdownRemaining)
end)

alertToggleBtn.MouseButton1Click:Connect(function()
	countdownAlertOnDone = not countdownAlertOnDone
	alertToggleBtn.Text = countdownAlertOnDone and "🔔 Báo: Bật" or "🔕 Báo: Tắt"
end)

swToggleBtn.MouseButton1Click:Connect(function()
	stopwatchRunning = not stopwatchRunning
	swToggleBtn.Text = stopwatchRunning and "⏸ Dừng" or "▶ Chạy"
	swToggleBtn.BackgroundColor3 = stopwatchRunning and Color3.fromRGB(210, 65, 85) or Color3.fromRGB(16, 165, 115)
end)

swLapBtn.MouseButton1Click:Connect(function()
	table.insert(laps, formatMMSS(stopwatchElapsed))
	lapLabel.Text = string.format("Mốc #%d: %s", #laps, laps[#laps])
end)

swResetBtn.MouseButton1Click:Connect(function()
	stopwatchRunning = false
	stopwatchElapsed = 0
	table.clear(laps)
	swToggleBtn.Text = "▶ Chạy"
	swToggleBtn.BackgroundColor3 = Color3.fromRGB(16, 165, 115)
	swDisplay.Text = "⏲ 00:00"
	ovStopwatchVal.Text = "00:00"
	lapLabel.Text = "Mốc: chưa có"
end)

-- Ẩn bảng chính vào nút nổi nhạc; hoặc ẩn riêng giờ thành mini pill nổi
floatMainBtn.MouseButton1Click:Connect(function()
	mainFrame.Visible = not mainFrame.Visible
end)

hideTimerBtn.MouseButton1Click:Connect(function()
	mainFrame.Visible = false
	floatTimerBtn.Visible = true
end)

floatTimerBtn.MouseButton1Click:Connect(function()
	floatTimerBtn.Visible = false
	mainFrame.Visible = true
	switchTab("Timer")
end)

-- ==========================================
-- 9. VÒNG LẶP CẬP NHẬT THỜI GIAN & HIỆU NĂNG
-- ==========================================
local frames = 0
local fpsAccum = 0

RunService.RenderStepped:Connect(function(dt)
	frames += 1
	fpsAccum += dt
	if fpsAccum >= 0.5 then
		local fps = math.round(frames / fpsAccum)
		frames = 0
		fpsAccum = 0
		fpsPill.Text = string.format("● %d FPS", fps)
	end

	local now = os.date("*t")
	clockLabel.Text = string.format("%02d:%02d", now.hour, now.min)
	dateLabel.Text = string.format("%02d/%02d/%04d", now.day, now.month, now.year)

	local pingItem = Stats.Network.ServerStatsItem["Data Ping"]
	if pingItem then
		pingPill.Text = string.format("● %d ms", math.round(pingItem:GetValue()))
	end

	if countdownRunning then
		countdownRemaining = math.max(0, countdownRemaining - dt)
		local formatted = formatMMSS(countdownRemaining)
		cdDisplay.Text = "⏱ " .. formatted
		ovTimerVal.Text = formatted
		floatTimerBtn.Text = "⏱ " .. formatted

		if countdownRemaining <= 0 then
			countdownRunning = false
			cdToggleBtn.Text = "▶ Bắt đầu"
			cdToggleBtn.BackgroundColor3 = Color3.fromRGB(16, 165, 115)
			if countdownAlertOnDone then
				local chime = Instance.new("Sound")
				chime.SoundId = "rbxassetid://1837849285"
				chime.Volume = 1
				chime.Parent = SoundService
				chime:Play()
				game:GetService("Debris"):AddItem(chime, 6)
			end
		end
	end

	if stopwatchRunning then
		stopwatchElapsed += dt
		local swFormatted = formatMMSS(stopwatchElapsed)
		swDisplay.Text = "⏲ " .. swFormatted
		ovStopwatchVal.Text = swFormatted
	end
end)

rebuildList()
updateMusicStatus()
