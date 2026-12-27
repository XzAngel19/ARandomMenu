-- Check for table that is shared between executions.
if not shared then
	return warn("No shared, no script.")
end

-- Initialize Luraph globals if they do not exist.
loadstring("getfenv().LPH_NO_VIRTUALIZE = function(...) return ... end")()

getfenv().PP_SCRAMBLE_NUM = function(...) return ... end
getfenv().PP_SCRAMBLE_STR = function(...) return ... end
getfenv().PP_SCRAMBLE_RE_NUM = function(...) return ... end

if not game:IsLoaded() then
	game.Loaded:Wait()
end

-- Services.
local playersService = game:GetService("Players")
local userInputService = game:GetService("UserInputService")
local tweenService = game:GetService("TweenService")
local httpService = game:GetService("HttpService")
local teleportService = game:GetService("TeleportService")
local coreGui = game:GetService("CoreGui")

local localPlayer = playersService.LocalPlayer
while not localPlayer do
    task.wait()
    localPlayer = playersService.LocalPlayer
end

-- UI state (window, panel, config) and the feature API used by the modules.
local ZenithHub = {
	connections = {},
	panelObjects = {},
	configUi = {},
	actions = {},
	order = 0,
}

local AngelHub = {
	values = {},
	defaults = {},
	setters = {},
	actions = {},
	cycleOptions = {},
	listOptions = {},
	connections = {},
	keybinds = {},
	keyLabels = {},
	pages = {},
	searchables = {},
	boxes = {},
	boxRows = {},
	boxContent = {},
	sectionBoxes = {},
	unsaved = {},
	listening = nil,
}

-- Constants.
local TITLE = "Zenith Hub | Murder Mystery 2"
local MM2_PLACE_ID = 142823291
local WINDOW_WIDTH = 480
local WINDOW_HEIGHT = 540
local PANEL_WIDTH = 190
local MIN_WIDTH = 380
local MIN_HEIGHT = 300
local MAX_WIDTH = 800
local MAX_HEIGHT = 950
local FONT = Enum.Font.GothamMedium
local FONT_LIGHT = Enum.Font.Gotham
local WHITE = Color3.new(1, 1, 1)
local WINDOW_COLOR = Color3.fromRGB(25, 25, 27)
local PANEL_COLOR = Color3.fromRGB(27, 27, 27)
local BORDER_COLOR = Color3.fromRGB(40, 40, 42)
local CONTROL_COLOR = Color3.fromRGB(30, 30, 32)
local TRACK_COLOR = Color3.fromRGB(20, 20, 20)
local FILL_COLOR = Color3.fromRGB(190, 190, 190)
local TEXT_COLOR = Color3.fromRGB(252, 252, 252)
local MUTED_COLOR = Color3.fromRGB(150, 150, 150)
local DIM_COLOR = Color3.fromRGB(105, 105, 105)
local SOFT_COLOR = Color3.fromRGB(190, 190, 190)
local CONFIG_FOLDER = "ZenithHub/configs"
local TAB_NAMES = { "Main", "Extra", "Visuals", "Config" }
local EDITABLE_SLIDERS = { ["Speed Value"] = true, ["Fly Horizontal Speed"] = true, ["Fly Vertical Speed"] = true, ["Gravity Value"] = true }
local UNSAFE_AUTOLOAD = { "Auto Farm", "Auto Win", "Auto Unbox", "Auto Fling Selected Target", "Walk Fling", "FreeCam", "Air Walk", "Air Swim", "Zoom Through Walls" }

local COLOR_PRESETS = {
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(255, 70, 70),
	Color3.fromRGB(70, 255, 120),
	Color3.fromRGB(70, 160, 255),
	Color3.fromRGB(255, 210, 70),
	Color3.fromRGB(210, 90, 255),
	Color3.fromRGB(0, 0, 0),
}

-- Embedded images (png, white with alpha).
local LOGO_ENCODED = [=[
iVBORw0KGgoAAAANSUhEUgAAAYAAAAFoCAMAAABpDtxiAAADAFBMVEX///////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////+/LkhhAAAAIHRSTlMACBAZ
ISkxOkJKUlpja3N7hIyUnKWttb3Fztbe5u/3/3zanboAADxpSURBVHja7V2HgqI6FCW00FFELAj8/18+UoCUm4Cz6Dr7zCu746jAPbm9xHF+5U
Jo/FdYDiIvOt/1V6hPAKDk/yLwFuqb1heCN1DfQn/OCV8I/iL5J2n0XS+h/ibyfyH4y/v/C8D7lK87/kvW+P8vAG83PV15fXngvQzg6uuLwNvo
70L0V0H4kuxl5LctKTLxXa8AQKC2R/7xQAScLw+8yP4UyE8WSlPkiSB89cBL979C/hGAc+Xwv37VwOsB0Ojv+d1l/rsGwZdyr5L/M/ndfHiEnv
9F4J0CaCI+We5lGHLX9xUm+ALwEgRE+lPy+17c90Mz/QDwwJd4r6E/o7gfuNXQD10oAMAh+ALwKgAW+gdktcO4ci/QeOAdAPxPvD2R/sL2J+T3
M0L/oZ4A8BceeIse/n8wmXn/h/6ZAnAnWAgQvBoAIDM0vf5/AGAWP2EYdRSAPmX8ICHgviZDjExZIfqrfzgKIZKf738cHAa2KoZIMCHwOjX8/8
vEqRpgoX+IwxsH4B4GCwKKEHqx7PnnIQDoH0z0zzj9Rxk0/hwqCLyAJv/HbLQOAKf/KIHqif6jDAplBPYXQpDw1xKh/x4EBgYg9MfRY+KAUQZh
vCCgsMCrNr+L/AC5/zgCMgCc/mS3jxKomOk/yiAVgd2VgLLzaSUGjhwwF4r+NQBkAUTJP9K7WQAYqjCaEFBl0K7GmBSTdZLUgdPR6N/a/wIDzP
sfh0knAHDHUURACV/DAnBC1ClKxzOVZfxrEkjd/1F4FOg/9BlFQOCBXS1Rnf7jBTynqkk2zhVSov8YADADYEL/KLqLAAwnHOtCaHcA5HQQai7I
kzMR/5omnp9boz/OJfoP9zgWWWBXZwzp8Vi27q3wg/fv1QQADMDlz0jrswxAn0cLAnuygKJ8hXScF3Zd6ClR2H+qMkkFYGKAkf5R8pABGE4MAL
wvAAjOh07puCHxxDCs94+VZegqmDlg0Shujgr9hxuRQQsCe1miyJiPC7xRCpZeoCPg/lsAqAxA6B/HNxWALouNLPBTaSCEH1w9H+GdhqEWAuE+
lJJG/w79RQaI814FYDjGEgI7hCO0glQ5HRqMm+AahIGci/D+GXMUmRkgic8a/YfL+DLXw4sr8Br603sJonETdFEQKgB4b8tJvx0ApoHHjZ6kDx
2ARxpzNaCzwB9G/l1t/xNji8ai8iAMpWTQv1OXAUmgiQGOA7BKmQX+xA5CUOzHk8KBOKBcWAdTEDCQEPj9IgimPwMguUEANAQAhoAWjtiqDJED
5L10/UviISwa/ohobCrUctK/HgETA0Qj/QEVPK42TRYW8H/gDRvy7aAAmqPhJWUBhQn+NQD4Y08MENcDuMqEIiCrYXczFZAFgMX/mvJB4ZX7Hz
Q0LiDwr7CAkQFGDmhhAOo4TUwyCP1s94sM4Ev50DkhXQQcgVcm5D4HAMIAJUz/4Z6mZhm0zdw0ASDXY4z0x/MmeMQiAv+IEJK5X2GAuDEA0BdJ
KsqgjUpgG/1FCygIRDOgzah0xCoL/GZvTI+DhgsDZJ0BgOGUPCuD0Cb6L/lQQn0/iE/dINgB/TkJg1DKx/367ICNAU4m+g+3RJVBNp9oaafcLI
HGFSaHSz8Msh3WX48pnovDfn9UDlmcsCS5GwHoc2KJRgYZJBNiy8wPqf3VdX2cHpqWVSIBVnBzGEEwtOqgf4gBysG8qokFJADcH9JfyAAHUXao
b92wsrprXaYRdGX0TwAQ21QwWddkZgE9LSNQAT3FAF6c13e+6fvezH/8V4/LIQ3dX90wqNhAzAnjPkBm24ZdlgK+GCCCNlBflkCUB853OwP0bX
PMY+yDLZu/KTUAxkEp/dO4spLgKMsgH0iVbyG9YRiL68dF3cI6oL/XRRz4HrtlD+jV+UXpGSAVSePQSZKm9k14EQ1RUA1vkjwKAEJZsB/g9KQF
w7tzmeDJRwhMafrfwgRQJmZigORgFwKPbM0Oes72UeNAtCYviKpe8gNOMcbMFQvt6bHfCgCXQCMDJJcVO+QgO8OaGn6a/LIfzMpicJB3IujhXB
KzigD6NQi4IgATA6T5miXYaM7wBhYgv3ensmcrALwyMgqW0uwuDUmdTCQGRQNjnQT6VQwg2UCUAU5rljiRQfFTMsidR//xWVxIGUghNIYvpalz
d8hQzvQXEgNqx+BvQsCoAtZVMJVB6bMyaDE4FwE0TaOe3+NNpRAcgbk95EbrxBgANgR+j0MAhiG4BCpX6T+cNUN0XQZJxia9By+M0vxQ1efmcr
mcj0WGiYHpLwhEIbeHCw6AgICapv9l8yvUEJjgBCTNOgCmpIC7vv/J1d0gzo/1te11H6uMfW9KSI4r7lg2QKT/BEBoVwS/0QmINqlgmhSQDVEf
EMPa7qfihsba7t1gjjncisDzpwJh1qHTMAbAEwfMIEAIuL/AHTAFQikDnIYN6wQaokb6UwfVj/L69uiB8E7XdY9xte2jI79+1PEsgw6LCh5/Yj
lrgQ30UpVfUa+FLGGIDSqYbNNUUAKBnQPIBYP0eF1c28f91pxPo9BPha/wAyIJCRPmRRFNejghaYGE1spHuKpLkhEIseSSaUyAfgsCYCag6LcA
0OWaDNIB4GLHj488t9jdL/WBBNJcV7qVZULmHJWbLaFxP7TTrm+pmjgkOFTMoV+HgACAL0qgOIUKQi1JAayygCL0vfhIYsyPa33MExx4SDIABL
pL3oBgixJXoOH0jh5MZ/T3UzpiEIEQyHNNf0UgWmIAqCDUGpALobQMFfouLs5te62L2Hf5qBkt8imh4CmTiigAo1FcBQyAuKUhUgrC7RCHoZEJ
PtwUerogdJszLCHgx0VVHdLAna4oWKLCn8gQj5gRCNJhyAJud0bHhxgcTUnpluyWvXCIyHsYILluBGA4JIISCJTGiXCEMvTotdytA6mhYWnjd+
Ouj4PZ8o/Eer2+SYJQMUhfOkdn93IgLRNgKAhddYYD2Rt1PVqJ4krBhw3k1wAg6/4IJwCIHMpFGdmfolDxCT5fEasAiAxgKggFq3RTtVdD9ITU
oI+7cSlhuSDwLjefd+4z1yxemJSo9zIU60Z/BQ/YVHC7GQBSpRsD8SCB5khtbd8KwFwfNJLUrRtPDNCNiAuxkp407YQRltvHP1sNgCpgWypMrt
LVA3KeMtFBH/DwLAJ+4B5P7gwAq93GMp8+Cg2BD3aIEeQFzwBcngCABOTAcITqkE3H/zytBtjc5LxwpRA1Q0DSVRUWh4j4vwEAF0zGb1fBLCBn
CEfoEQk5FYBcm3KYPTIGgxvHnu8rCIRnGYEaK2NcPrN0HUkKQM8EJPXwzDoluiuwGEK88kQSPAgyhrQKCXE0xAhDiOUROqyJX+mfqsNIYoGP1A
LIQfp4RCkV1j4FwA2QQaoUcmcJZDmRxsQDgGc8AYDTTkUA/wUEbCdsIp3sUD/uT1WwJoN8VQ+Lqlf4QyM+gv1hFQJJDUcxPimFW1X40mleG+gv
DJfd2A2xzKZhyfjrcwBQGZQIBVoQArLAR6rgMVXIwTywAAAMEsnDpX3jDQCgHy+lHUtIhRlU8MMEzDXNEikkqiHwRwsWQhyAGKsKq41fOE5tES
voT5dG/5C1pZpV8PVgTgoo3rCqBnbCAAIgUoZJ9VQRv2SW1J9velM/eiClwkwq+JSbQtQVBSAWRjjtjYCrawFewh3HauquS7A4S2p3APajvzIO
gIchTNUojzI3+WcXLoOUQXL7MwEAgDZLpB9OYbT/MK/N9He1Ub+uKQ4sTQedS9JN1SiXojDl6R+LDMJKybK3vxRapvkaUhetqVTsRfR30Z9tKX
E0kKUnoyrKsjNXyC1aYJJC6nlXuwkhYZoazV7r8UEMdo28QPfuxtHz0xh7MtqR/sXVWKWbpfPwDpUHLOtnCASLzRCDwywarLDAXhywE/mVvLeg
0EYbyFSN0hAATAZSm/F2pWcRELBYRQQEYPRbssdGGbSr/NHvjh14KjyM6SF1vxJPAig1quD+WI7rYHAR+jJl8YhYCgg/CwK/yTWuDaRpOgAAZL
Qv2Dq44/Y3O+zblg/R31IQei8I/YubKSmQZuk8wEZGYF6e9sJzksnTAIgNAIhK4BUzTaWpyj8mvuzSsGdJjSq4JgCUhala6JZRAGQENAgsy/P8
NQxUAHj5AATAERt6N3cJYSI4WCilLzasAKC/sSC0K9k6GmRQV/wpAgpPAIIIAiCGN80J7zhPcJX+/vMrUJJ7vCkyMxaEXnIGQGF0k7N8FkJyA5
Fl+aCcMkEAc0CaAkWUNYY9gT8nvkr/J+m+FHks9QWC/EkPRhVccABMOuI6ApBNijgSypbXYdBYxSCHpifmxwrNtw3c9JyX2QUAxz5VWd7VG1co
5PVm+mfpxegETABURhmVzwgoHSzqMvODCoG1gXW2GwDbWBNBfwiA6ZBlM+lD4T+N8BL1BfpnhUkFn/OyKBgID2OoLhd5IMJyAb916awgMoFnlU
BZCniHFRZL9XYEACA/RNy1xUkzkZ/TP89MflZ/KPgqc2NSIC/yfFLEFIIFA32ZUQBsVFdwYcTkEQMAitGW+ypheP+L5DfReaZ1qJFgpj6jPwEg
N2nYWz4DYA7IjTzCWWCBwI6CDofa8wia0IFYQwmqgD7XilX34QAwOTEXTC5b2744ZWbqz/Q3VkTXMwBFYXKGh6oomBCaIZgwMCwcASCsIKDbQJ
Dr+EiiXXUAsp2yLAkVicC2FS/UJ+Sn9M8uRgW70L/Ib8ZwdTkhsEDA1woSEgiBLYyhAwC4YcMtivcUQZapsqI5s4XyIlEW6hP9O6pQowqm4p2t
EYDabCkxHlgwkEAwrEjrPA2MEOjZozSB2HY6ZGinUIRlrL5iz9AcqUJmaCV8ceIz+mfGpqRjlgsAlGYZRNQAg2DBQMEhiQFcwPZ3IwChJIEg1z
GP9hRB5jyiXCNmJXyirTSVyD+S1qSC21xe1oA1hWBmAwEEw5Iw0BAwMMASCQVrmFrj/Io/r+NUDhkUqgNMhIYJP1N/2dnG6VjnNM8YTelbjZzS
Uk+tEDDI0pUloaAxgcwCk9W9hK8IA0Aa6RTFhsM9drCBkDBgO5BqlOwbHkRBRMCoXPuC8wnnlswar4DpTyq3VNorEgqaQcM2L5tK5vtbGaDPpr
TETvkAEYAg4i7ITORFifKdXGxZPLhZHsg6jutQ9cbSz0xZJll1OVZVdaTfxlYJLXZx8WbYrU+ACagwlpDDLaEUhoDEYRMle2bE5DBE0Ax9Pw91
nJc8z5H8PP1i/p+yhp4PaFitRK8kqUUiRhumeIitK8LtCbcivTAA98fv/Z5B9OcMUIEDZYGuzT3cMF5KWQ7vXV2uCI/s2eLdP1p14CoACPlTMH
3URHPf8j7luYoNhJLHWwG4TMI6XUyn99xBT2bDur6FAS7gNFOoZfDPAVhKOd3w8k4ADnGqKvDkTTfQlb6QsuE2x4oAGqrIJIH24ACeezxsEN07
rcfi0iaT85xUb7n0GftiqiZQLCB4oNE9TvTjtfY44Uzywrxts2R2oQI9qUQxcPM3wD8qX35s25LHkywgkAajBk5MEmgnL4z6AB4ZHvIWJqDnhS
lONez+7Cv/q8APgTSe4AKAtlgdJ1KV9gskEEPA9/LHOxBolcAyQyA+vfiy18SD06h4auQEg3DDLUnMKhjtlAvgAtHH71CFdZQo0WSKR/Ha7X+E
t/9cQjDSH5wnNVpAUsPsPv0ZBgDGS7xBF+ZLnCwSQn5J+9Lt74ehoYhgSmHDlvBBPF8x2KlXHuQAPsKl6F5M/1sUyykTDkF0ftklu8M0/QfY/p
MJCpcQ17HYJbJbl6re0zubZOHTDY3POgE4VtO6rDPuZf54k4SRNApRrmCyTTO6CvXZYpsw2hkAISw+Xuul6rCbyM+H8SwYJK/hvUeJ56DohIBK
/3Gbg9rvznpljQywX0Ze6qrA+QvjAudQr7BiEOCXsN45wbECQChlnWJ+sE0PtSgkVgG0V02QmhiK8QsDA3kIlfBgYZjzrq5XEU0R6EUGhQr9ky
Q6Q/R/5InapbZXYbrJDp3cwiiqXuQQtBiUBrTgKN37ml0VR4aqRjxXsBqHeXV5LCqAYNc5EQYZtPiFOH9NZOIUYL2YM1wGqe6qfFMs1tNpLDft
fwP9iziRLdAX0F+zg6bQ7MgE8UvMwtRQS0urwOpdea2MYrmgUWGAmf7gg/ZlLLUI7mcBAZW5OguQW4sOe5slPTk9WQJAiomF+Y6XqpM4MdAfSy
XcsL7rjPTfZ1iT6bBREYEkynYPkB0CoNlricrvhviNyQ+poNdA/6tJ/qgNmrvOLkYWS3RBIE42iKH+ftPWdV4Xvhq2YqHn2tcSU+GRvGf6yPQV
wte2W5VvAhVU60XcSQwH4Zn9o89J2HVGhNESFVu84sO6S9AU5VKHINcRyqUh9F9Dn9d8iJowMYPlykh1Bq90OG3jkEsWLxef6R9iafsz9wuO/z
D7X28R3/UUDaMeVpp8s3X36FwehKoQtYhN6q3QjukCJ/bwIvGpOIbWnIyX2OactIdEuG60UF+OfZCni2CP85bGRvrvN67PqIfVLHVyWjPPezLy
oSykAjahlFY4o8tQKa4Mbpuk81LiS6qzjtvkzzkD6K/X0lP5BJfFX5J1+u87oUONCMk8kCbF2qN3h0LY//lMf7E60FYlriVoFx7gABRFvclLu5
fJ1F9vov8c/45OhoTpfNeLufCCqdG2Y+/VVvfVsqlWqkgT6a+cUWcq0teZL16aPPIiLzfFiboTKfNKNtE/gsM/w2ne/sqAit2HRiNkVgPT4Ipp
JybHFV18zUtZAchU2NIkoSM/A5AdN0UHL3mSQg1lIbT9sztE/+5goP9LThKD2lR1Y5SVzOcrW7DJywUAUQro4keeHWBqlFgAyLJNPnl7lG0vwf
5ZFPAi/juI/vdcob8P7f/dJvUhW5+MJgxWdPEpL1X6Q9tfa5jWeQAvIxtGAPI0v23yfLM0NfVTSgBQA7cBC0CaJBba8gNlUt3+o1qRDQG55Z3q
4ps9650vAPABD4D4MbZLwwCMX7ZJ/NyKxED/UBRBXPzDVkVfxQlM/1cdo2fplQ8gMZRaLZGu5O1csvUP7X9oZAZYqZmlm8RPV4ldfIr40e1P2P
ppJ/Fj3/+vob+mBgAECARlazWF5sZ2if7gsYz2yW1zpVRxf1b5auJHoX+UXg2J44X+0pEZL9v/jmOZ+qmLId56bTNIbznta091+vu+de6nCYC4
2hB7eBxV8kvWjwIAhkO83TESrH+z/HnljGIXZgIshmZWDNLLPF9G20rWoZ8eFA9P4i1nrw4N93x16QNwQGj4ynsWzbyjNJO9m/7maaZ8lFSaW0
IydZIBAmiF/p46OY8xQJS32z3fROlMBR0wjOGxIP2JZy4VntUPz0MvBMA0NUJVBKOQtwiGYzJbQFvpDzggW7PSzPOFXS+12Z9s/4tBd0WSx/62
/e8YD6ZWG+exFKAZmcDolZFEtsIA6xNvPaksgNdlbIg9XEmvJRx5C1UAxt8ZIutnYfur4zFfeYyz7WRw02T92SlLjEzQyh5wAI/dRivzXnG5bv
w/Krr9gcgbn+ki7f8whn2vRymTX5+Vj96hAODRcdoYvmjOktDQBCgjrqo62yyA5uGpeEs9QJOn3PeN5WlOwJSXCIclXHnfJJEULwxVg1k+u/il
8geYXGlkAiLpYSbohzM2ezMmAGTDN2s3KN9p+yuRn+n8RyEDw42f3iL9MdYttlefIm8FQD/2L9QNUjhG05OWtgjOZhiP1ZHM3rBeaxPpahqkAB
JfQuHJnH3E+AgLzFo2fgD6u+iNCgAp5z25buh76jjQqZuCMYEhR1viWGIAfxMDzJcI11o1ruWSdo6VjKc6Q22UPobajmuOpXCtZf87L4vBWQBw
/DSk/ZOgJogTS5CajVnedPgLNDIDx1b/t624w50aC08E+ocxHMB6HKNIKloMApv58w76y7LBScrABU9ZkSEANcEjwREQT1+1QDmP2cqku3PBJ/
lp9AeGCIYG27Ovac20nK0wnR7/BvtfA8Bxq2oZnO7DEFiY4BZtk0CaBUq/OjI2KPRNkU9j5HT9q5HfKH2yUJ8lpN6qIP7R67WvDIAT3UsHtEh1
JkjA6FATKgCsBuGEKJyxX687ZrmQcwAZAM/F1oHh5JS25HE5rVTDA+mP3mX9L8diHrrUMZw1FMjznGgUDMrZV8EqAJ62/8MsZe62wQ7tD1Ptl5
J0kzpumAEURLCd3J2iUFIaARgufBf9BbNw+osTXPvIMRIq0EZqJXF00N2c3F8BACqHeFSYcJXx0J9zludA0kfUweyvQWgIPDRJaBio+AbyO2j9
vBLkZH0bOLa9KjDBhEGkezpd7NsAAI58iPBluEQs5m3JOABZZzX7GIbER+mhz4dYklhQrg69RvojTftCUtnx6uHqOe46ucSRlqSTX4ne9EMb+m
YAIPqHo+7tUprbzQ2GaFfIZUda+Jn6EaEhTjIK/1DpVpKSRe47tz9slTj4PjTwEVZaaELBACu5jn64BqZIkAeEvKOQtqkeWCbelP8/ZhoAagIm
NAyL7apJ+MPzdN2/Tn8PoaIX6a+8zQOnWy4gKEzQD2ffEIwGzhCMwqxnMpoWdtXG/FcO1H2J5DdU8fV1HOLIPM4YOq57T+Kv09/zUDBunYYdWC
0f3G7K1CgVT1hWnv1QeYFSC+RBhUD0S/jQrpbW42ampu27ZAOpHBAGpoYGontV8kuFMq8kv1aHKIUcZsoiUisP0R884gGaMT16v0rFTe4F6iku
8IlXOOLlD33BhjWaDNFy8oKBHPxIfjiKd0mDUDY7we2PXuZ7OQbyCzP0XY906V49pG8F4WOeqx4yoGAQRtLQoT72zCPLxQK8JfpQpdTSMRmip0
xwg6XpuAEY9SFD4rIgmOPU0IkC7msjn47psDaRHG5wJS10/iT6raeleuqhSUIAIPSlpp/RFNpE/0bYrbQc2tS0PZ8rIw8dwiP5O4PlKdwidKTG
q5WvXgYNnFeF4gejP8CN60dtyFEwXxp5c/F806ljAv1rsT2L9gOYzvh85BoAcYzD1ED+exH69vM0Xk5+82kxAv1zMnS1DVzQGIA1gXLYzPKUYe
CLGfXa9U3kn+kvbfcDpb+xJO6YSUpgXBhnTQ/v/hIHS5AOPFFGfV7nDfRXyeG6NPrYYSQmrhDayAU+dHaRUH9WIt+z9sNg2e89MwDO5miEcqKG
qVDpXgjkl1SvWqL9wt2vjSWQzUByyJk7Wp9kAyXIZA8bCycUbSAsL2pmLZgibV65mGNTE2A31hJmUgJ3SQlEcXlbJX9gOMvHfYP4gbswxMPCXN
ySactDgQzu+EYIKFF94eiouQOxw6MU8j0gy0zpn/ValXVpOduqKxZXLIqPd9DwGa5FqJIflj0vNP3NTRgi0dyko/SvkNEjWYPAgw82nMZgEuXu
GY+cxPrU5JP9kNUq465YlFYtTP4LMzxXNe/Ld/8K+YmooOq3Hy6uzJdrh8ybuEBaLhnDRr797IF98aIDJhpOxYG0BdujEUmc1Q+Q/H2T+j5s95
g078ukvyr/NSnscf3XBt4aAA5aOfwWQsA7MnyProH+UPq3LQ+HEQDTIat36guXTW+oWIkJ+QNd9OgxqdcDADSiSga8z5KvfR+7vh0AIJO8BQEf
RYzCuQvInygKG7DZaST/iEFrUgJpXt1MjXqRH8jTcEya9x373yx/GA38ictLV90gts1vcSsgJqAuVZ94gV7mZRgQVJdUBpnK4OvaoJ/vhygIgV
j/XyI/dFietAeD6fEbzxoW3FBGAR6uzWuKXBpneIT6UAjTkLhrQc8qeXJ44yXHgRTw8f0Nduc75D+CjooU6N9hX8tcbQJg9RT66fGJRXr1NAfA
dGrG48AOonlietCjTsMQg/E2IB/xjt1vPauNUMCfN9jR16sy0Mblrp5ET5kgOPXDyQ2E8N1If/PA+hNjgU3jonoqe+JQLjIJzAc5v2f3qxJIrT
YP/eMSsAwCvYYQprezXtALIuC58WUoXGlmsGVO640CUGwbWtcT2QNmGjeI/tfLf30YDRUAQTkHr8pAOWTuKR5wNwEwMoFbPNj8+KmsxdyA2l3Y
gKBqu+wBt79nlT0v3fzw/l9yucHi/7fSIJOXAUAs0joS8jcmG+dxPR2YFXQoV/sE7scY4wim/5yDe7PoByaSyT1wdED3YsiVodqZ8xQCNgBoBG
ix/70gm4cGh3DG63GpyKFsB3Ye3MqIrP5yiGmJM3Bg54rX9XoAVAGkJWD7mQHmVKm/SQ3YAHDhvT8h4M8MEEAOQNscizwXzuMrbDKorXNyiqp6
XOEWw+cd+98BBdBUgH9ZshdVqPeTbqc/2PBrQmAxgAKt8q1vm0POp/PxCXHlob6btcSBnCSZxDD9V8j/1+g/JUAED6dLsLE9032S/Ko/ZgqBag
5Af6/LLOUH4FIExv9OV0uj5CFJlupEcCKCkZGdt9CfIyBYQAL9xfm0Vww2yG6JSWvVRTbxI3oAswNA/+iuVZ4m6XR0KB36VFYXe5tqlWYiANI8
tL/j9W6xgPgYsli0LSocazPdnkmMmRWwRvx5QPHiAJCtn8axcAR0PsqhY7PaJHxNskxoydc68j2j7HkPAIoEEkfTx1hyb/IohpuU1WpmS0EpkG
aGyc/oj7kF8Lgcs3i8oWlAKK15yw/NlumUXUaH88HTxcx+15uor0kgkf6RlIHt0hiYUmGdK7BKfRkAMU1JJRCpfxy3/imP2SHG03jcUaaMe3/r
SUqHRAYAKgP+G7JHYgCJ/vMUDOkR2zhWEfBXG0tXTH/T9uc2aDPcz2WKpyOkeadZkhRWravVRnAAtPHaf1n4awJIYQCpBGqgx1Rqsx0C2ItXLR
5d7pg0r0j+ID3EpIeddkjz4yvG/xWn23OnZ9zTCQC4Hxa5f2/7S2EgTwYAKyUId3nKeKhrs8mh92wRT5j6OvlZ4RYWzs8jhyeV5+dPzujzNIUO
eAHLnN9Mf0kEqQxwVWebpNsQ8Gy0h6siApD+wvRCUs+eVVbB011MLcNVIgMAT3h4v/JVAFBMIKz2fz4yadyXogh8z77labHPGu2V2tFlehUet7
5V53a3U5mbusUuCwDCEVPeWyrdnuOAZQ4S0ILeF9rIBWXIsL+Q2/PZZjdVocBliuLu5wCMf0Tj1rcmvPrbqSCD6wsDgzyy1HDEjvv3hL/SCq9I
oEhngGE4phlw1kIAH7JgXwG81O718ZW1rT/qptO4M5hbfDFHI+BD1v7+/ncgACgDXIDeEXHuiKQINkIQWJfcOzD+HK0bPO25mGMT5kaBmsfixH
N+vU+jvzs7ARgwgXhHUCZDoHbyBDST6/vBCqkNMn8WPuPL8Uj8jhUiWahfpswx49EJ0+mut1UAnI9gAG8CIIpxDWS0b5lw4AVw2sXTS6c+cYZH
sVMz4tuGMd3rIuGhCY5BnptOcuqy5AUH/b5UAsWtsftfnziP53YLncT8v1XKk8+Pl8fp4dyu+1kkOhHRyAQ/P4ZCkGcn44RMmo4RAfA+if46AL
mp7a3IxdZD+Og/6wqAszkxxSnO1yLL3OapsgjPw7iEI3yyrOxNnadpMithTQc76OM4ABvVWZZLU7dNM6i2rSmkMVqah/N9S4Chu1Lqz9EJAQLK
AgY/uU1VDhDp73yeCMKNuahvGUKViK2H8hSGeRqP3JqudElS2o9Ch0t8i8hnQenmkPBRucLwDx4jpSyQnk3RCE0EfYgKWILRsgi62cew5eIcvD
iKrJOYlfkAs/sQxtmsbVcL2vp7nUdhuAycECBYxFBq6pqv4kT0Az4fAJvzczvm8iRCAYMIR2sAEEMHJ/nxfNtcz9ldj2lIGlki7YyjSERgvC3D
jV9iyQ4VlbDjfCAA8WPNCEnn0+90ECIs8MPCHqzKYSR9fW2fCCg/mjIJA1mYqQcdzQiYptg/UiMA6AMAcJ8EgFZF5emk/4Q+3Ehf/GSiOM3Lqr
k9norl97dTFvERZWGoDjmXjnpkesA4vqmMVU/sk5SwDsCGdF93b6oyTxfiCxgI5KGEP1/vz1C+nxzdmKhpbDGhsHKaZ5oZ5NopTgwAfKQIwtet
0rm9XerT8VDkc7Capm3zojxUdXO9t48fHf5Oqqkw9cqN/sM89FlCwDTK/kaVABZk0CeJIB2A07MU67vuQVb7eHTdj2guxvZHueOLW1/1pqeX4w
MOpBHJaVyZohGqDPo0K8jlsSCejhz+zupvdRGTmMR8qLA1kOSntyIII3E0qamV4/CZACAEK4Ho9heIfx+JHzLib4vlBaGfDdc0lIbDGu78HAPh
uI/xhHUZVAz9e3f+uUhCLlsgYvtCyiEQ5q74+TA0EwR0jqhBetKqGhCAz4lFSCnhy+sR6Oc2i5yaOyEY2rYld1j/ztCfkxBPitggg/o8nrWweu
j4ZwDgikURdC7DG3iA1BwShasNqtqQZJs6OI90yHAcchZIDAG5Y6QrAfdT6C9q4YkF8v7VIv9MTE1frAOyEt/URRCcyFYZIcBMBhkGR1yi5CNd
MV0J8NL0sHgdAt2tLhMsZGaUtA1EfB+oKOUInGnisqviiJ4paWA2nkYFlMAHaAG1O4k1B7Qvof35kMV4CkgDUl/d9bZ+PoZh0NAxH8OjSuLRGz
bcdhEr4aAPVALyIY3YNFvzhzLncSUl/suxUTrxfTvxXcM4uSC8sWlDQ0uSjwYZdFJlkPsRWsDcIEb8m7zZBYLH7VzlCa01weJU2tAodgDSw/M+
GAJRO5kM90OS9dZoBKAEPo4FginGEkVZ3f7Rrr81Jy5yQj01Jpj5RupbSt0XWygQmmnvB/iO+wzwBD5ODXvqWdUxLUnuniV8146UPxbp+MThXO
EppyU3SH3XeqKVOFI0SNdv8ShFRD8nK2YVQizCHGfH86ZQPiV8fSyzlDo9WM5WhgD5jZJnS7+HMNMyKFZv7vKhMggYVKOeBEZXmh9ONMDcdXO5
Wt+TMGh7v12a+nQs82zqRBETMkbB84TcAXotlYNtg8OqJuJpsQ9VAtKoDugEHh7zTWmPNGtRLwpWojKlwuCsjIH6RvIDLX/gRHelqz9cjaGXiw
z6QA5ArtYqHIp51yXzmoiZ4BhIiCnkf0LwQDvfOpRXNBrCtZk1tSSDPo4DwGkdMgS8DmpeAt1jJRFs0bnBRsGz2nivHq6N7RM7hlsypcU+LRph
mJeinP8Sr2x6y84P/1TuwBBodvN9pWX4UwGwTmySjuCxkF6W+kIud3Xru+6z5AcBGO8xsTstB7Mh+rEIAKcgQaUnemXito2/Ue7Qe5TPt4HNZr
s7cDbWRnyIHlan9mmnIMk4YHjT6xE2/4+lvn6nMgLcZovtUfR7YvYE/nZI1LEPDoVqovCavH/Gz0Kuhfasf5QVkttZIMa2KPqUFvtkABB86gJU
k2OlvDW2+YTQX+FWTQvE+GCNRogAfFJSQBte7K4c/6I3FwWG0JoW2dxAfcdMEqSN2BFz2QSBoxmAZslL+h+VGQYUgauG3dXeI15kvpJBlyi/We
Y71qEBJiHEiyEtZWUtVCL6cSyAoGM0V9tMrbQHiO9uFDlrvKp6YySIfjYrgehTGzW2QaCmxHlXqm9PZbkbIwybRzUg25xBImWMta3HXwIAcOrC
hkZsbwPp3e3q9rn4oS/F0E0u8SVSOuY/CgAQAuuIMXlMxEoqBa2LHfSs0abG0HkIPUpNcyOEuU2fCIBjOHvE3TqQxpBHQS7aZeerAEAswBAwNQ
rkkT4z4rMAcMwjD39Centkx/npgB5kSWIwIWRwyE44MplBzqeslbGTnnSwqjFliOwxtT/sjkZ2BOI4ieCOyWsUfawdCtPfNoLy6R2/33OaMwN4
QgDs1eiSjwfAhIO7jsRbSG9hAV+0RZMIrNAq8ceLIBMjmLlh2/j6F+fxVEsohh2yMyalMiAHoF+BwMQNT62XJ7M9PSRBIABylK04vE8EwPk0Fn
AQsqOwgeroLRvEBYJCPH0HNCxlODKMLnM+cCHnx8R/I4cavAGiCHSXmByD8HsA2CCO1NzJG5/ErIhnh0zPEl9CfXzoxwMAuGiGbf/W2afGXPaC
ANaCEo9Yzch8qB26ygzOWu7k7yEgFBLo8wezEAsz7H8dANMOR88G0F6viJWSJl5DoPVanQIsjPD+hQDoYHxK8BZCAEehEpS46SPUfy39PwB/EA
FfKmgK5SxxHwfqYXToi8D+iniBQD2MuPDDLwAvskXlo2CXwULSJK3aD78i6FUOMYBAqB5If5fOPfhywK4OsVhYKYkhwSXuYl85jBF9EdhPDbhy
B+V0JJw4hq3wYAC+pNxPCnlKZSsO5kPh+qH24MMwv6R8KQLpcjCyegLXVwS9QA9oha3+PJK8TzwfcIS/9N/LI3bBstbQmw9nP3jgWaRfSu7MA5
5S0+odOQIXD2KALwA78oAkhvz51L8TH8QeiodJoi8Cr0AArKT0zgyB1BMO0/sC8AYemBFgefrK9b8MsC/9TTygQOD51CW+ev6XAV7JA0irZp3o
74YkR9mH0GGeXxq+yBiS6uvdqBv1QO5Cp0l+IdhRDplKun03GfXwCemnaX8J+AIWgBBAo0t8h04z/9JvBwAcS5vVtNBh6DD60v9d5qje5YOOQ+
5A5zl/174AGDt8nPPF+TLAOzSxUk8/S373HDrf/f8Gf8DU0uAEWAXgi8BrPDIQAqDD4Uu3l7EA2tRD+KXbW6UQ+nLA29wBHYG/1VOy8danJ4Ai
I+zBjLNkLOEUy0OilZ+f2/kwE2ybFbJmX+m3tgNwaD+2f/EVnttFMhPIv2cYuGiNmOahUfK3eb43fxl6mvzIjxJyFGxK/9VWmkQeeacfxUkKvY
GsBJP3eAGexygGvEmPBhl9ega58AsHhcIUzJB+GEfTCfHgSrBP7kIYXUc/xp4iWEYK4sBl5J8HeowXdANhknjApzCOHxO+LaDfhjzhQCF3Iqgb
8AMVyBt9RmIvjJK8rOrLraVnCN4vVR75z+/+8LB+sO+jyYtLt3JSQH28igPW+7ZOXUr+8Chdobsf4+wsnWjbPy7HZn06e3err+I5if3jegjGp4
gq6Tz0rj2nSJBCjpueW/Fz3f2UIPKxm/xtl6Js2ke/rPacjxR1s7P0YN3tmKTywwq3WMXuM1zgHns+Bd225lHpa28R3kcLoHLkeCd+hUF929AP
8oc33YUKfJVB05lu0QyAA540f80b+4bi1+tOZSvd3QA+6fQDfepjsJ3+l2HbcWF9v+Etvf6ZE77rVwCo2ffbbgN+oQfuNp8YoALunr3Qrz7C0I
MP38sv9d2jfUzMRA9gP22FgNUI3JtTdRzXga3j+M9h+mH8W1XfenraYH2q6PuOyy/5W46n5kHPZWuaM19NO+9zcoXxlZq9fn2wI9zY22qy6Hvb
pj6NF5jW8civxVZVnerr+GX3y3yFc3OfiNbdGrbIy5cHJUPCbKKKEot8jv/63NDHEV6lv2kuLTvXb/6m5nKfHqC/L6/SjxMRe21Oh5ycShSQCJ
Pn47SklKLHmpWbpFBK3tvgdfsrKDJ/5V1ecYo9ibuiZh4WKX3WS85V5MmcmB6xu66xgjyUvgnhmjzuPZdvzk3JmT4Pj9A/pQ0B8huQXxBiP8pA
etWNm7P8CAhXhKBtIb8xKG514rsIptSFQXDdwAToOr6zErTVbOWLwxN0y3ruTxVfhWwwVoxZwCYcYHmbhwuh2cpVPpX1w9ldRkvzV/37+GQFib
aRv1xczVz2L8PFhx0IeeF2qF2DHaqbt3xXUBH1wKsAhOTkLeRs8UPWJtkKKIpG9GF8/JMjDcJA1i9zzF4eAi4xvlgtTyC8GhM9i1z658Nbvney
jZ2QvAoMpdacifSutUIjBL592pAjag1hgg6vWUPkzNrjaz2ikcdCyH1EP51UpqESppDPPu78oRvlzpE+InAxN9U8R3hPuBj4frPHz18uiep4rH
kFpFAyIX8JYsuKIpffyTw2XX8TE3hI8GvYxaPhRm8p4IPWR/fGdRZHjL/q8g9HtjVeg3hVy7hwHCxPLHw/UxPk2WLHIWooIhT0wuUIP3emtr+M
wh79K7oWPwwLUtxbJjQvDxCTA3XKQ1WfqYKuD8miKxJS+3Jd2WeEUehFVo7+iOkeiGxvOVFS+IJx1vr0pcuN3q0wNiZjNBOt94R6hGuGKJVlsW
jsL95/o34bqUTPHJcyAqG2+IZo5kJxyPGRsoQvjJZo3Xm314IJylgOvN3+Uky7PiE8UNqF0JXeHUPCthK+mS3m+Ynpvk6mF4GtniSCAsBF+DS9
QLjmAlQEgAgG4KzebkEf33tQMiJpBzAA6N0pAJA91KkAKN/f0wdADhadGtHNPnDYyB10dlNovKnO2wQAsgMwQAD0TAdRI9cKwMQBa17YdgDG9+
VU+JMbuiOmjFQAnO0ATA7T8gALANCE8Ikr6aaxaLTtADg/AGBoGPcijvULAXCeBQA9C0CtAOCYARjfuAipzqaHqaXgbdAByTYdoAJAdcci7VYB
6HcCIJ0AqJygm971xwAMWwEgCDCtSdgmtwWC2hcDcEUOCIDzEwD65wDIZAAkDoiNAMiP8HDB72cPgG032xInw0lIM9ReAPxABM203gjAuhJW7u
LnAMA6wNkNgOFA7sF92GUQB2B85/VFACw8fFsDAG3RATsBsCjh+icApBsAuLuT6o7XASDE6Nf8gOfNUCkMtAWAfm8OOK0CsJkDmicBYNcoaETK
DoCvkMeIpv2KJ02AskfwtgKw+kTDUD+rAzgAjgkABwLg8QMRdCrK8njVt148b02jH8A84bTMpVVJO48zkXjFu5IbzkOQA/pRFm4GwG/mJQ46vD
U8Zn/JHefHADg/AaDdCgD7wuShystw9NHOFgBqTl2k52k06SJfsYG/UOOAyRVEdgBiLUi1LCyHugyOWL0XAN5PAGBmIss9zOzK6WEzg8rJVRPi
+YgGkQX6tx4AwMVRIrkGAHoum54CQCanElXf4Alv1gE/BCAFAGAyXfgs3fieFQBERRQJVSkv414OKIAcgLZxAJdxT3LAWQMAvQIA9DMRpAMQL5
6tzAG9UVhMH+iHq2KoIvcm7uDS2QwAggBgqnMVALQCgF0EOVYR9A4A0LThJeWHJyRMK6Ops2NMQ90RD69LB09ckAGAjTqAUnAbAKx6EAYA0XJm
AABeAmcCIDR5wggMR/8BAEQKF/KbEM25H9dSMr0ibGJAh2rMf0FgeycIwIU82CoA490+2rZlgGsAhG17bwvVDL06dg6oqW+hA7AwVbUPB0RTDm
YhnEcAONJgkC0lQIpmJgyYxehJ08ZZKClIVAD6231at/thyYV3Jkd6AwAZfWakkhPPT3tUAWin4sksu6luHecAEIAj/VCa5fl1HwCqNE3Li+q1
I8r3a4nhqOkkYSMGvidRfymtjthpBQBCgesWAHojABETq2glJCh4FTYADKcc2qyg+jlPmGbh6Fse69U2QXpbhE0uJXeYhZQymmFzGMIOALnj6/
K9P+QAGwBy6VqyJoLASsk/BqBX3sIk0HmtMoKkWTsqbMgbw25QAt80S5paAaggHdB3UizjuoMIeoIDJBGkOWKv5oCWEW78qjUVwGxHUkbWsNKm
myqAEM13p9YrggAMpfj3zQDcVQB6POufnwKAtgDQ7whAwSwzStjrWv0NS10+aOWAcxLpT14b/ylpHYBdB0AAxJUoyy4/BeBnHOCoIuitHEBq9R
CvDqPpSevKF2GTSjuCJTZxP1UtPAlAstSojFLq/McA9D/hgODvADDcfO6d9KKtbPKdyFbhwl7jSOZd/4QDMtHI7h7v5QBJCb9dBzDJg3hkYMUO
baZ4m1TcNMuuapjZCMNK32QFZRKgw/8KAF4PSWvjh4MFACrhp5B0rsfQpsdNJ6sWlngGACTXfC0Yt0EE0TKzCDJC+xcBgDYCcL9cL5eb3CUUTG
nWq40DInLz7MpBp+cSSbSOvEMD4CG2UqQGEYTQbS8Aojku+FYOgPMNCRwNRf6hV0U4Lb2yp+V7rqRkT4UFsdFZIOazwbjUcWldxi4iKGLGrBKM
a2n6jiTk8pslFqQC0B/HD+RFkRdSKOKghyJMhV9QNJS5rAJXICbC+7kMCRBAREv3LJt4VDxp1vTCE46BCsAF7sGVARh/c/lzACIBgG3BuFUOwI
aEDDIDcLECwEiMpJAXoSurDzMboskibGLFk0Za44T06I3Bp1MAAAXGfgDclmGH5yc4gNCLf7K2ArAIDzHVwtMvQD5ADuWnjMSkLgJZ8jGNJvlo
DkXrpvgJAAph/gyAHuAAS22ozRGLLJVxEiVmwga9FnwGATgKSiBnN26sUWfswZs4pBho60mSBQZAaxWCAQj6VwLgbALA2QqAmjxlxZCs0lSWLS
YAzmooP5KSikCLXjGXsgNZYLkj5wccwLXQy3UAMgEQPAUAUvciIQXZaFKShNc6AQDI0eBsDQBycyxaLdekkTO/hWakJM0iLRt7xUt/EZvQ4BoA
0CPUdgCcn3DADwFQM2JI24wPMtIARXfdQpQA4Fs2vA6qrk4sBdLxwKuG3Jsxrj3v91UfNJ5db0WRH9QvXOUA9AMADClJGIDYDIAj14SMn65rxZ
s5OGBGrDg28idnKygx2KDZ5CbHa4HaWuOATQA4gH5/hwhSAUBPAYBuKw5b5GypDaWdUdTQ77Fj1sHFZgCcnwKgBSR2BADtC8BSrmbMti21MNia
leMthaT81pCUZMIu3xMABxRB9CZeJIJ+CEBkqYow5lXl20erHICnu704bwJA84SX6iMIgOtmAJDZEdukhNG22tCpjliszNTXFW0BgM0HYNHQ8i
8BkIn27h8BsC6CHCMHdDYAEAyAe7cQI3Q2ANAPNxdxkTx9AtYBuSHCux8Ac2puJwDiJzzh8xMALJX0amkCdPP2Jr2R/nQ8BS2LuDjvASBSdQDt
JXRdNSDR/0AEIUEHgJ3yRk/4RwAgMiIFJkW2RBWwmfxsvgrv+UkctGYF4a0A9GvGGS3E6Cc6j1/tHZZcQz8Iv0CCXOoBK2iZA4a5CawC0PcyBy
wZOgpASu/bnwEQu7AWAGY/vRc5YJQdtWrX0LlBYmAZzyPXtIRwwkM4JNRwMY+SzKY40WpvULNZBPViSoeyRKwEqXgFkhS5ZSQrpiwgIIJiUAQZ
ZkUIfcLECbmrneLzpgRiQX7OQy+xFknvji67c4wtHDANDOShUZMGIL9PpkkuHslOWFYZ8+wAuHhOhAb1UDZ/1YEV1XIiLZfIi5A9Rsy6oegX+H
Mol0WAo/GiZJEPeLMhRXtJxLtIBbe+WB4i4LlW4mbOveix8DxLxTEu5k+VHOlyin7hw3WRqG2d+jwmhju6bd04zfLicDzV5+Zyvd1u18u5yqe5
X3RciC0UzSNAzWunBZEUUbZ1huNFMRHFVQ1Gg9qF/Zwz0zZnmpHafsMjq1ZoHgfkR1l5rA5FEi50TTqo7UtsGGK3RQvPrc0B6D5VfyJhXhGffT
VNLzNdRLmc/OM09YrKktaT3oN4gFeZksQ11jRdCU1xYD6F6r4UCnDyTLfqlMV0zzwrhaawICl3LeayBLSM3KINB+k0PctZpp0heqFLME/WAiYx
DXPNrD62aXnQhGTTlVlpGtoV68DbNDMZfJueEFDgooGtWvrFRHBt2BeX4l0IPFUxJYrUX410a1kpvvKJmueaCKyPALi1uIscZdAdYlVq/dAVyx
1Kf3PwhdeBmCY1sxfjhqrwZqUyOqQlEe4m5lSmHILhbe0tEbPmzlpZQKq1jxOOHXpiqrR6a3necxvqoD1zMD7qTVN06DjrWiKD7poQQtljeOhR
yqzjBs8tc0We53/g2TiozZUOKCyufGbq6s4+kve1xzSKDMPCYjacLD1ch7ZK59i/OLQsIfOex/8Vl/4xvYWsWOhYGH/Bkwfkg+lh/EVTxOQV/k
3psaUS0+voHM08mi81XmD8HmIk0pu9HxPx/rKaUeycj3c631R6pMNiG2fJdTTjG6bcBY6yI7OJLoWQ+YiSw5VufzaVta0SeYJlQOg6TFuhO5OR
oVEY+J7nTuP6vCDKT2xy6Pg9+fq2di/DtoG1m1YPvtRuH81794jSBu6ImvwIvtne9InWn2tfweFi4P2SSTP4xr+yu56KhMymGzfTaR72Wkc38R
vJ1Nz7aAGNltCdD8+lI2G3zc51z1phWW+qPOMuR89vvp9eEUY7K5Omyd5PvXoYZH+ll8cBTw9G5ngiKgR6PRzcjLvRraUPz9fqlkcQpkwvc1Nz
9c4G4UGmH6bft6NcQnSsa6/VYNKvHQWkW/Xg+OXlsboT3mp4JU23aX/eu/W3aP57eyS7MDpr7dtXLdzVX3mEIqi0itL+lk03qz1zd46CY6t/Ih
fkb3jSi1RvRVjqMbf2wBS6mzbqTHP6Y5MwZRxWrbZHZzweTf7UEPsgPZxq+6rSAPlJafjtiayqwMiNiop9FZ0IXcaTfvezSrjEMQ0cF+fiRatM
nBCZiDd0rjJhXHGQVeKljyl91PHC8repw5jJV9J3sGnVp4INssPFSfhcVUSCQRIWjTRhf3hcCkHZu3j0EE7N9d4+Ht2Ez+M+Cq3Ycz5noV99FT
dMyup8aZoRG3ZABTAg1vV8n53ugAMP/b3HROhJUqC/gNQfXg4h809/60n+9YU+jNm/67u+67u+67u+67u+67u+67u+67t+2foP4su1EQtEgR8A
AAAASUVORK5CYII=
]=]

local ICON_ENCODED = [=[
iVBORw0KGgoAAAANSUhEUgAAAHgAAABjCAMAAABnqzS4AAADAFBMVEX///////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////+/LkhhAAAAIHRSTlMACBAZ
ISkxOkJKUlpja3N7hIyUnKWttb3Fztbe5u/3/3zanboAAAYHSURBVHja7VrpsqsgDBZwo1rX1l14/7e8rG5VC23n+Odmzkw7PeiXhJB8iTrOf/
kvR4LgRcA5vgYXDvk1wDfaXAP8pKN3Ba43Upo4wHBbwO+AU0poZbo4cH+GC1pK6Wh2P+Dcw1/BOphyiQ19XcQ/s/jBYAl9GK5ucudHu+yODJbS
AZnluLH6lcGJwKX0ZrQvER3Rj0xuBSyhpZHBHaXFbwwOqQLu3hUKAL205yvryAW/CC3paUrPz4kXFa1QkP+NdYbRd7hooNrk00IBAEReVLJAJL
TPsQu/y2AsH9AJuDO4VcB8XaNfpI9m8jQlwUF2Rj6+xTcfcUVjSjz2Ab7d5GCCZQqkL5B+lJZ11w89l6ZgUYBIrVC/gy5mg5kPN6BZWeZpHHou
BEDssc8TOwuFR5sGX4fWApjMRRkFGIfe3gEr74w49JQ09294WkxXcp/8d7yHCadnsGCruy/KRbOEJfRpcAmWbsm5q8pPjQ7WBhsVZcGEAadL7E
RX4LvQ6nUWicwTgE84cv5d1kpKpUFpcXUldif4JrSIG2nTLTYtY9d8aHIt4DjR4zxTfLXoKGQd/4SQ+/oIM7pVmxSKV4uZjz4Ir1z5l5OeVOnQ
mt/nKTfHHhj2ytMli9HgTaE4jMx6t4SCc/akhO8r6KZCAQ7y/6okiTLF12f2nq6UwS2cj7R5RwEasXzPQzAv8+JQ8pIoGzNh4E0nr5NLigdeHE
VyqGfYUQNRJQmu6tS+jMl0zF25nBm8uy0ZT2tHogyuFv2E+OVoOSnQZp+OTh/TBXdv7CA03q+Q22W0xYsb5zxP6/DYwQUOetIzaDJ3Lu54toxk
cK7VjCEKewfv5NA48bhGJtqbUulyk0D3za39l4NI6Bic8y6/OXMini5OD10zxK+1heHid3wP5At3j0W5lBzuEc61uaW7KQ5yj0IDnon7CZkc1n
qwH4g8qBYIoFDs33+PyzKdO8cYOfRQ8QLM/JnCVcigSoZGbTwJuU8xNhxdg1+9XPnrxC1cx37PgTmf5zEm03FzQDNQvyLZrORt+CvIiBwe3CxK
AlMx08iPA3Wfiz6KfSs2rvFrqc/TbuA057GdJkltxxyCjNOsgorpnYqTvz1b57E1FaxCdda3wwnfVA/AWumwlf56uKZ2omAVHZ2EDg7YnzJ4e3
u3lN5vzckgjtahJIxmTb17NFsU4bfRPhlksN0NgxkwMnB/WSmN3g3tUDvaWzjZiaSXxhw5prhefd/TRpyKvUke1NEXzbBYHkNSeOa9eDRE+2uD
ZqI8a51KBVxMsLWEffgWI4CMRod8MRnp3n818+rkZt5qERDkYdMhwQdNzsZW1R5h0m0cj3oYSyePpW+TLVB9mKCUG6OBuLstIIdLUCaGeHTIPa
s5C2po/27Y6T5atFUn0bVfHqAuQXbjHdjQow1eGn3L4cmMgFSRdWNUGbZfCG1z6zRw6wvfsRbeB97tJmByZhbkg6bb6IMZGu/vibW+EOcdVUSF
UYwPpoasoLPosJsEeVHZLznActhmN8sZzEesKMhqXRDbpN50GFYPN+TY28RVMEieveb5bRaoLsHiqcxmKCKasTfIKEyf3eTaJpWFW9Prznpqp5
lTAY6hoR/l1aDJFR2r1J86o1bFl+0EC7Q6Rhq8ozRAQZxV3TiB0v4Ru+sQoWfE7HxGoPzXFlEgh8182hzc7vmzHWYayUxtshBuzjOm+kBZksli
yRXZvfuubdquH8mi8xafTK11lXAFsdQVarR9bOoTusBY9wb6h6Epdp4dgbQOpqmMxUR1SlxEe5KuxgvKkO6ZYgUKXlMAq/nxkobY2VyRydNL+K
F9JNg7HX4x7lPciPWUb65uWdXPuGPfVkUS+cjoME7eIh+UJ35U3QDfmODQd5G57rBePqL4hZgWG1f352aPKH4o3tSt9uhvkf1xOV79OwFOSNSB
+uMXceaJ8l+/iCOG0WTVvP0Zspq2Rc6fI+eUfERDvhfROPYXvNkGxFsL4QUmg0o/G/lrgYxEVVdY7Lg9p+cXmOz4A8VXAANGsq95fZElzwY410
jkXQTsXGXxf9mVf4xb+lrb0eoGAAAAAElFTkSuQmCC
]=]


---Create an instance and apply properties.
---@param className string
---@param properties table
---@param parent Instance
---@return Instance
local function create(className, properties, parent)
	local instance = Instance.new(className)

	for property, value in pairs(properties) do
		instance[property] = value
	end

	instance.Parent = parent
	return instance
end

---Add rounded corners.
local function addCorner(parent, radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

---Add a border stroke.
local function addStroke(parent, color, thickness)
	return create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

---Add the same padding on every side.
local function addPadding(parent, amount)
	return create("UIPadding", {
		PaddingTop = UDim.new(0, amount),
		PaddingBottom = UDim.new(0, amount),
		PaddingLeft = UDim.new(0, amount),
		PaddingRight = UDim.new(0, amount),
	}, parent)
end

---Create a text label with the shared style.
local function createLabel(parent, properties)
	local merged = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = FONT,
		TextSize = 13,
		TextColor3 = TEXT_COLOR,
		TextXAlignment = Enum.TextXAlignment.Left,
	}

	for property, value in pairs(properties) do
		merged[property] = value
	end

	return create("TextLabel", merged, parent)
end

---Create an image label, skipped when the asset failed to load.
local function createImage(parent, asset, properties)
	if not asset then
		return nil
	end

	properties.Image = asset
	properties.BackgroundTransparency = 1
	properties.BorderSizePixel = 0
	return create("ImageLabel", properties, parent)
end

---Check if a screen point is inside a gui object.
local function isInside(guiObject, point)
	local position, size = guiObject.AbsolutePosition, guiObject.AbsoluteSize
	return point.X >= position.X and point.X <= position.X + size.X and point.Y >= position.Y and point.Y <= position.Y + size.Y
end

---Play a short tween.
---@param object Instance
---@param duration number
---@param properties table
---@param style Enum.EasingStyle?
---@return Tween
local function tween(object, duration, properties, style)
	local playing = tweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
	playing:Play()
	return playing
end

---Connect an input signal that the modules clean up when the gui is destroyed.
local function connectInput(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(AngelHub.connections, connection)
	return connection
end

---Check if an input starts or moves a press (mouse or touch).
local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

---Get the pointer position of an input in a consistent space.
local function getPointer(input)
	if input and input.UserInputType == Enum.UserInputType.Touch then
		return Vector2.new(input.Position.X, input.Position.Y)
	end

	return userInputService:GetMouseLocation()
end

---Write an embedded png to the workspace folder and return its asset id.
---@param fileName string
---@param encoded string
---@return string?
local function loadAsset(fileName, encoded)
	local success, asset = pcall(function()
		writefile(fileName, (base64decode or crypt.base64decode)((encoded:gsub("%s", ""))))
		return getcustomasset(fileName)
	end)

	return success and asset or nil
end

---Show a message in the status line at the bottom of the window.
local function setStatus(message)
	local label = ZenithHub.statusLabel

	if not label then
		return
	end

	message = tostring(message)
	label.Text = message
	label.TextTransparency = 0

	task.delay(3, function()
		if label.Parent and label.Text == message then
			tween(label, 0.35, { TextTransparency = 1 })
		end
	end)
end

---Create a holder that scales a fixed-pixel design.
---@param gui ScreenGui
---@param width number
---@param height number
---@return table
local function createHolder(gui, width, height)
	local holder = create("Frame", { Size = UDim2.fromOffset(width, height), BackgroundTransparency = 1 }, gui)

	local body = create("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = WINDOW_COLOR,
		BorderSizePixel = 0,
	}, holder)

	local uiScale = create("UIScale", {}, body)
	local object = { holder = holder, body = body, uiScale = uiScale, width = width, height = height, scale = 1, open = true }

	---Apply a scale to the body and resize the holder to match.
	function object.setScale(scale)
		object.scale = scale
		uiScale.Scale = scale
		holder.Size = UDim2.fromOffset(object.width * scale, object.height * scale)
	end

	---Change the design size of the body.
	function object.setSize(newWidth, newHeight)
		object.width, object.height = newWidth, newHeight
		body.Size = UDim2.fromOffset(newWidth, newHeight)
		holder.Size = UDim2.fromOffset(newWidth * object.scale, newHeight * object.scale)
	end

	---Fade and pop the holder in or out.
	function object.setOpen(open)
		object.open = open

		if open then
			holder.Visible = true
			body.GroupTransparency = 1
			uiScale.Scale = object.scale * 0.94
			tween(body, 0.2, { GroupTransparency = 0 })
			tween(uiScale, 0.22, { Scale = object.scale }, Enum.EasingStyle.Back)
			return
		end

		tween(uiScale, 0.15, { Scale = object.scale * 0.94 })

		tween(body, 0.15, { GroupTransparency = 1 }).Completed:Connect(function()
			if not object.open then
				holder.Visible = false
			end
		end)
	end

	return object
end

---Rebuild the keybind panel from the modules that have a key.
function ZenithHub.refreshPanel()
	local panel = ZenithHub.panel

	if not panel then
		return
	end

	for _, object in ipairs(ZenithHub.panelObjects) do
		object:Destroy()
	end

	table.clear(ZenithHub.panelObjects)

	local names = {}

	for name, keyCode in pairs(AngelHub.keybinds) do
		if keyCode then
			table.insert(names, name)
		end
	end

	table.sort(names)
	panel.setSize(PANEL_WIDTH, 34 + math.max(#names, 1) * 17)

	if #names == 0 then
		table.insert(ZenithHub.panelObjects, createLabel(panel.body, {
			Position = UDim2.fromOffset(10, 28),
			Size = UDim2.new(1, -20, 0, 16),
			Text = "Right click a module to bind",
			Font = FONT_LIGHT,
			TextSize = 11,
			TextColor3 = DIM_COLOR,
		}))

		return
	end

	for index, name in ipairs(names) do
		local centerY = 31.5 + (index - 1) * 17
		local active = AngelHub.values[name] == true

		local dot = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(11.5, centerY),
			Size = UDim2.fromOffset(5, 5),
			BackgroundColor3 = active and WHITE or Color3.fromRGB(62, 62, 62),
			BorderSizePixel = 0,
		}, panel.body)

		addCorner(dot, 4)

		local nameLabel = createLabel(panel.body, {
			Position = UDim2.fromOffset(23, centerY - 8),
			Size = UDim2.fromOffset(PANEL_WIDTH - 70, 16),
			Text = name,
			TextSize = 11,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = active and TEXT_COLOR or Color3.fromRGB(118, 118, 118),
		})

		local keyLabel = createLabel(panel.body, {
			Position = UDim2.fromOffset(0, centerY - 8),
			Size = UDim2.new(1, -11, 0, 16),
			Text = "[" .. tostring(AngelHub.values[name .. " Keybind"]) .. "]",
			Font = FONT_LIGHT,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = active and TEXT_COLOR or Color3.fromRGB(100, 100, 100),
		})

		table.insert(ZenithHub.panelObjects, dot)
		table.insert(ZenithHub.panelObjects, nameLabel)
		table.insert(ZenithHub.panelObjects, keyLabel)
	end
end

---Show or hide the panel depending on the menu and the panel toggle.
function ZenithHub.updatePanel()
	local panel, window = ZenithHub.panel, ZenithHub.window

	if not panel or not window then
		return
	end

	local open = window.open and AngelHub.values["Keybind Panel"] ~= false

	if panel.open ~= open then
		panel.setOpen(open)
	end
end

---Show or hide the window and the keybind panel.
function ZenithHub.setVisible(open)
	ZenithHub.window.setOpen(open)
	ZenithHub.updatePanel()
end

---Get the container a new row goes into.
local function getContainer(parent)
	return AngelHub.sectionBoxes[parent] or parent
end

---Create a layout row inside the current section and register it for search.
---@param className string
---@param parent Instance
---@param name string
---@param height number
---@param plain boolean? Skip search and group registration.
---@return GuiObject
local function createRow(className, parent, name, height, plain)
	local container = getContainer(parent)
	ZenithHub.order = ZenithHub.order + 1

	local row = create(className, {
		Name = name,
		LayoutOrder = ZenithHub.order,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, container)

	if className == "TextButton" then
		row.Text = ""
		row.AutoButtonColor = false
	end

	if plain then
		return row
	end

	local group = AngelHub.currentGroup

	if group then
		table.insert(group.cards, row)
		row:SetAttribute("GroupHidden", group.collapsed)
		row.Visible = not group.collapsed
	end

	AngelHub.boxRows[container] = AngelHub.boxRows[container] or {}
	table.insert(AngelHub.boxRows[container], row)
	table.insert(AngelHub.searchables, row)
	return row
end

---Style a TextButton as a template button with hover feedback.
local function styleButton(button)
	button.BackgroundTransparency = 0
	button.BackgroundColor3 = CONTROL_COLOR
	button.TextColor3 = TEXT_COLOR
	button.Font = FONT
	button.TextSize = 13

	addCorner(button, 4)
	local stroke = addStroke(button, BORDER_COLOR, 1)
	local hovered = false

	button.MouseEnter:Connect(function()
		hovered = true
		tween(button, 0.12, { BackgroundColor3 = Color3.fromRGB(40, 40, 43) })
		tween(stroke, 0.12, { Color = Color3.fromRGB(80, 80, 84) })
	end)

	button.MouseLeave:Connect(function()
		hovered = false
		tween(button, 0.12, { BackgroundColor3 = CONTROL_COLOR })
		tween(stroke, 0.12, { Color = BORDER_COLOR })
	end)

	button.MouseButton1Down:Connect(function()
		tween(button, 0.05, { BackgroundColor3 = Color3.fromRGB(20, 20, 22) })
	end)

	button.MouseButton1Up:Connect(function()
		tween(button, 0.1, { BackgroundColor3 = hovered and Color3.fromRGB(40, 40, 43) or CONTROL_COLOR })
	end)
end

---Create a titled group box. Rows added to the same column go inside it.
local function addSection(parent, text)
	ZenithHub.order = ZenithHub.order + 1

	local box = create("Frame", {
		Name = text .. " Box",
		LayoutOrder = ZenithHub.order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, parent)

	addCorner(box, 5)
	addStroke(box, BORDER_COLOR, 1)

	local content = create("Frame", {
		Name = "Content",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, box)

	create("UIPadding", {
		PaddingTop = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 7),
		PaddingLeft = UDim.new(0, 5),
		PaddingRight = UDim.new(0, 5),
	}, content)

	create("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, content)

	local title = createLabel(box, {
		Name = "Title",
		Position = UDim2.fromOffset(5, -8),
		Size = UDim2.fromOffset(0, 16),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 0,
		BackgroundColor3 = WINDOW_COLOR,
		Text = text,
		Font = FONT_LIGHT,
		TextSize = 12,
		TextColor3 = SOFT_COLOR,
	})

	create("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }, title)

	AngelHub.sectionBoxes[parent] = content
	AngelHub.boxContent[box] = content
	table.insert(AngelHub.boxes, box)
	AngelHub.currentGroup = nil
end

---Add a small dim note line inside the current section.
local function addNote(parent, text)
	local row = createRow("Frame", parent, text, 14, true)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -12, 1, 0),
		Text = text,
		Font = FONT_LIGHT,
		TextSize = 11,
		TextColor3 = DIM_COLOR,
	})

	return row
end

---Add a checkbox row. Modules can be bound to a key with a right click.
local function addToggle(parent, text, keybind, default, isModule)
	local row = createRow("TextButton", parent, text, 18)
	local boxSize = 11
	local center = UDim2.fromOffset(10.5, 9)
	local glows = {}

	for _, glow in ipairs({
		{ extra = 8, rest = 0.92, peak = 0.7, radius = 5 },
		{ extra = 4, rest = 0.8, peak = 0.45, radius = 4 },
	}) do
		glow.frame = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = center,
			Size = UDim2.fromOffset(boxSize + glow.extra, boxSize + glow.extra),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		}, row)

		addCorner(glow.frame, glow.radius)
		table.insert(glows, glow)
	end

	local box = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = center,
		Size = UDim2.fromOffset(boxSize, boxSize),
		BorderSizePixel = 0,
	}, row)

	addCorner(box, 3)
	local stroke = addStroke(box, BORDER_COLOR, 1)
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(190, 190, 190)) }, box)

	createLabel(row, {
		Position = UDim2.fromOffset(21, 0),
		Size = UDim2.new(1, isModule and -78 or -26, 1, 0),
		Text = text == "Auto Get Gun" and "Auto Pickup Gun"
			or (text == "Dropped Gun Notifier" and "Notify Gun Drop" or text),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local keyLabel

	if isModule then
		keyLabel = createLabel(row, {
			Size = UDim2.new(1, -6, 1, 0),
			Text = "",
			Font = FONT_LIGHT,
			TextSize = 12,
			TextColor3 = DIM_COLOR,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
	end

	local state = default == true
	local hovered = false

	local function getStrokeColor()
		if state then
			return Color3.fromRGB(150, 150, 150)
		end

		return hovered and Color3.fromRGB(120, 120, 124) or BORDER_COLOR
	end

	local function render(animate)
		local boxColor = state and Color3.fromRGB(205, 205, 205) or Color3.fromRGB(24, 24, 24)

		if not animate then
			box.BackgroundColor3 = boxColor
			stroke.Color = getStrokeColor()

			for _, glow in ipairs(glows) do
				glow.frame.BackgroundTransparency = state and glow.rest or 1
			end

			return
		end

		tween(box, 0.15, { BackgroundColor3 = boxColor })
		tween(stroke, 0.15, { Color = getStrokeColor() })

		if not state then
			for _, glow in ipairs(glows) do
				tween(glow.frame, 0.2, { BackgroundTransparency = 1 })
			end

			return
		end

		tween(box, 0.1, { Size = UDim2.fromOffset(boxSize + 3, boxSize + 3) }).Completed:Connect(function()
			tween(box, 0.18, { Size = UDim2.fromOffset(boxSize, boxSize) }, Enum.EasingStyle.Back)
		end)

		for _, glow in ipairs(glows) do
			glow.frame.BackgroundTransparency = glow.peak
			tween(glow.frame, 0.5, { BackgroundTransparency = glow.rest })
		end
	end

	AngelHub.values[text] = state
	AngelHub.defaults[text] = state

	AngelHub.setters[text] = function(value)
		state = value == true
		AngelHub.values[text] = state
		render(true)

		if isModule then
			ZenithHub.refreshPanel()
		end
	end

	if isModule then
		local keybindName = text .. " Keybind"

		local function applyKey(keyName)
			local keyCode = nil

			if keyName and keyName ~= "" then
				for _, item in ipairs(Enum.KeyCode:GetEnumItems()) do
					if item.Name == keyName then
						keyCode = item
						break
					end
				end
			end

			AngelHub.keybinds[text] = keyCode
			AngelHub.values[keybindName] = keyCode and keyName or ""
			keyLabel.Text = keyCode and ("[ " .. keyName .. " ]") or ""
			ZenithHub.refreshPanel()
		end

		AngelHub.defaults[keybindName] = keybind or ""
		AngelHub.setters[keybindName] = applyKey
		applyKey(keybind)

		row.MouseButton2Click:Connect(function()
			if AngelHub.cancelListening then
				AngelHub.cancelListening()
			end

			local previousKey = AngelHub.values[keybindName]
			keyLabel.Text = "[ ... ]"

			AngelHub.cancelListening = function()
				AngelHub.listening = nil
				AngelHub.cancelListening = nil
				applyKey(previousKey)
			end

			AngelHub.listening = function(keyCode)
				AngelHub.listening = nil
				AngelHub.cancelListening = nil

				if keyCode.EnumType ~= Enum.KeyCode then
					return applyKey(previousKey)
				end

				applyKey(keyCode == Enum.KeyCode.Escape and "" or keyCode.Name)
			end
		end)
	end

	row.MouseButton1Click:Connect(function()
		AngelHub.setters[text](not state)
	end)

	row.MouseEnter:Connect(function()
		hovered = true
		tween(stroke, 0.1, { Color = getStrokeColor() })
	end)

	row.MouseLeave:Connect(function()
		hovered = false
		tween(stroke, 0.1, { Color = getStrokeColor() })
	end)

	render(false)
	return row
end

---Add a module toggle (supports a keybind).
local function addModule(parent, text, keybind, default)
	return addToggle(parent, text, keybind, default, true)
end

---Add a numeric slider.
local function addSlider(parent, text, minValue, maxValue, default, decimals)
	local editable = EDITABLE_SLIDERS[text] == true
	local row = createRow("Frame", parent, text, 30)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -70, 0, 18),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local valueLabel = create(editable and "TextBox" or "TextLabel", {
		Position = UDim2.new(1, -62, 0, 0),
		Size = UDim2.fromOffset(56, 18),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = tostring(default),
		TextColor3 = MUTED_COLOR,
		Font = FONT_LIGHT,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, row)

	if editable then
		valueLabel.ClearTextOnFocus = false
	end

	local track = create("Frame", {
		Position = UDim2.fromOffset(6, 17),
		Size = UDim2.new(1, -12, 0, 12),
		BackgroundColor3 = TRACK_COLOR,
		BorderSizePixel = 0,
	}, row)

	addCorner(track, 4)
	local trackStroke = addStroke(track, Color3.fromRGB(34, 34, 36), 1)
	addPadding(track, 1)

	local startAlpha = math.clamp((default - minValue) / (maxValue - minValue), 0, 1)

	local fill = create("Frame", {
		Size = UDim2.fromScale(startAlpha, 1),
		BackgroundColor3 = FILL_COLOR,
		BorderSizePixel = 0,
	}, track)

	addCorner(fill, 3)
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(160, 160, 160)) }, fill)

	local hitbox = create("Frame", {
		Position = UDim2.fromOffset(6, 17),
		Size = UDim2.new(1, -12, 0, 12),
		BackgroundTransparency = 1,
	}, row)

	AngelHub.values[text] = default
	AngelHub.defaults[text] = default

	local function setValue(value)
		if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then
			return
		end

		local factor = 10 ^ decimals
		local lower = editable and (text == "Gravity Value" and minValue or -10000) or minValue
		value = math.floor(math.clamp(value, lower, maxValue) * factor + 0.5) / factor

		local alpha = math.clamp((value - minValue) / (maxValue - minValue), 0, 1)
		tween(fill, 0.08, { Size = UDim2.fromScale(alpha, 1) })
		valueLabel.Text = tostring(value)
		AngelHub.values[text] = value
	end

	AngelHub.setters[text] = setValue

	if editable then
		valueLabel.FocusLost:Connect(function()
			local value = tonumber(valueLabel.Text)

			if value then
				AngelHub.setters[text](value)
			else
				valueLabel.Text = tostring(AngelHub.values[text])
			end
		end)
	end

	local slider = {}

	---Update the value from a screen x position.
	function slider.update(positionX)
		local width = track.AbsoluteSize.X

		if width <= 0 then
			return
		end

		setValue(minValue + (maxValue - minValue) * math.clamp((positionX - track.AbsolutePosition.X) / width, 0, 1))
	end

	---Brighten the fill while it is being dragged.
	function slider.grab(active)
		tween(fill, 0.12, { BackgroundColor3 = active and Color3.fromRGB(235, 235, 235) or FILL_COLOR })
	end

	hitbox.InputBegan:Connect(function(input)
		if not isPress(input) then
			return
		end

		ZenithHub.activeSlider = slider
		slider.grab(true)
		slider.update(input.Position.X)
	end)

	row.MouseEnter:Connect(function()
		tween(trackStroke, 0.12, { Color = Color3.fromRGB(70, 70, 74) })
	end)

	row.MouseLeave:Connect(function()
		tween(trackStroke, 0.12, { Color = Color3.fromRGB(34, 34, 36) })
	end)

	return row
end

---Create a dropdown row. Returns the dropdown object.
---@param parent Instance
---@param text string
---@param options table
---@param onChange function?
---@param noSave boolean? Do not register it as a saved setting.
local function createDropdown(parent, text, options, onChange, noSave)
	local row = createRow("Frame", parent, text, 38)
	row.ClipsDescendants = true

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -12, 0, 18),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local box = create("TextButton", {
		Position = UDim2.fromOffset(6, 17),
		Size = UDim2.new(1, -12, 0, 21),
		BackgroundColor3 = CONTROL_COLOR,
		BorderSizePixel = 0,
		Text = options[1] or "...",
		TextColor3 = TEXT_COLOR,
		Font = FONT,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AutoButtonColor = false,
	}, row)

	addCorner(box, 4)
	local boxStroke = addStroke(box, BORDER_COLOR, 1)
	create("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 18) }, box)

	createLabel(row, {
		Position = UDim2.new(1, -24, 0, 17),
		Size = UDim2.fromOffset(14, 21),
		Text = "v",
		Font = FONT_LIGHT,
		TextSize = 11,
		TextColor3 = DIM_COLOR,
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local list = create("ScrollingFrame", {
		Position = UDim2.fromOffset(6, 41),
		Size = UDim2.new(1, -12, 0, 0),
		BackgroundColor3 = CONTROL_COLOR,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, row)

	addCorner(list, 4)
	addStroke(list, Color3.fromRGB(56, 56, 58), 1)
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)
	create("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }, list)

	local dropdown = { row = row, box = box, value = options[1] or "...", options = options, isOpen = false }
	local buttons = {}
	local hovering = {}

	-- Track the mouse with gui events so outside clicks do not depend on screen coordinates.
	local function track(object)
		object.MouseEnter:Connect(function()
			hovering[object] = true
		end)

		object.MouseLeave:Connect(function()
			hovering[object] = nil
		end)
	end

	---Check if the mouse is over the dropdown (box, list or an option).
	function dropdown.isHovered()
		return next(hovering) ~= nil
	end

	track(row)
	track(box)
	track(list)

	local function getListHeight()
		return math.min(#dropdown.options, 7) * 18 + 4
	end

	local function render()
		box.Text = tostring(dropdown.value)

		for option, button in pairs(buttons) do
			button.TextColor3 = option == dropdown.value and WHITE or SOFT_COLOR
		end
	end

	---Close the option list.
	function dropdown.close()
		if not dropdown.isOpen then
			return
		end

		dropdown.isOpen = false
		table.clear(hovering)

		if ZenithHub.openDropdown == dropdown then
			ZenithHub.openDropdown = nil
		end

		tween(row, 0.1, { Size = UDim2.new(1, 0, 0, 38) }).Completed:Connect(function()
			if not dropdown.isOpen then
				list.Visible = false
			end
		end)
	end

	---Open the option list.
	function dropdown.open()
		if ZenithHub.openDropdown then
			ZenithHub.openDropdown.close()
		end

		dropdown.isOpen = true
		ZenithHub.openDropdown = dropdown
		list.Size = UDim2.new(1, -12, 0, getListHeight())
		list.Visible = true
		tween(row, 0.14, { Size = UDim2.new(1, 0, 0, 44 + getListHeight()) })
	end

	---Set the displayed value without validation.
	function dropdown.set(value)
		dropdown.value = tostring(value)
		render()
	end

	---Replace the options of the list.
	function dropdown.setOptions(items)
		for _, button in pairs(buttons) do
			hovering[button] = nil
			button:Destroy()
		end

		table.clear(buttons)
		dropdown.options = items

		if dropdown.isOpen then
			list.Size = UDim2.new(1, -12, 0, getListHeight())
			row.Size = UDim2.new(1, 0, 0, 44 + getListHeight())
		end

		for index, option in ipairs(items) do
			local button = create("TextButton", {
				LayoutOrder = index,
				Size = UDim2.new(1, 0, 0, 18),
				BackgroundTransparency = 1,
				Text = option,
				Font = FONT,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				AutoButtonColor = false,
			}, list)

			create("UIPadding", { PaddingLeft = UDim.new(0, 6) }, button)
			buttons[option] = button
			track(button)

			button.MouseEnter:Connect(function()
				tween(button, 0.1, { TextColor3 = WHITE })
			end)

			button.MouseLeave:Connect(function()
				tween(button, 0.1, { TextColor3 = option == dropdown.value and WHITE or SOFT_COLOR })
			end)

			button.MouseButton1Click:Connect(function()
				dropdown.value = option

				if not noSave then
					AngelHub.values[text] = option
				end

				render()
				dropdown.close()

				if onChange then
					onChange(option)
				end
			end)
		end

		render()
	end

	box.MouseButton1Click:Connect(function()
		if dropdown.isOpen then
			dropdown.close()
		else
			dropdown.open()
		end
	end)

	box.MouseEnter:Connect(function()
		tween(box, 0.12, { BackgroundColor3 = Color3.fromRGB(38, 38, 41) })
		tween(boxStroke, 0.12, { Color = Color3.fromRGB(70, 70, 74) })
	end)

	box.MouseLeave:Connect(function()
		tween(box, 0.12, { BackgroundColor3 = CONTROL_COLOR })
		tween(boxStroke, 0.12, { Color = BORDER_COLOR })
	end)

	dropdown.setOptions(options)

	if noSave then
		return dropdown
	end

	AngelHub.values[text] = dropdown.value
	AngelHub.defaults[text] = dropdown.value

	AngelHub.setters[text] = function(value)
		if not table.find(dropdown.options, value) then
			return
		end

		dropdown.value = value
		AngelHub.values[text] = value
		render()

		if onChange then
			onChange(value)
		end
	end

	AngelHub.cycleOptions[text] = function(items)
		if type(items) ~= "table" then
			return
		end

		local nextOptions = {}

		for _, item in ipairs(items) do
			if type(item) == "string" and item ~= "" and not table.find(nextOptions, item) then
				table.insert(nextOptions, item)
			end
		end

		if #nextOptions == 0 then
			nextOptions = { "Waiting for maps" }
		end

		local selected = AngelHub.values[text]
		dropdown.setOptions(nextOptions)
		AngelHub.setters[text](nextOptions[table.find(nextOptions, selected) or 1])
	end

	return dropdown
end

---Add a dropdown that picks one of a few options.
local function addCycle(parent, text, options, onChange)
	return createDropdown(parent, text, options, onChange, false).row
end

---Add a button. The callback falls back to AngelHub.actions[text].
local function addButton(parent, text, callback)
	local row = createRow("TextButton", parent, text, 21)
	row.Text = text == "Get All Emotes" and "Get All Emotes (local)" or text
	styleButton(row)

	row.MouseButton1Click:Connect(function()
		local action = callback or AngelHub.actions[text]

		if action then
			action()
		end
	end)

	return row
end

---Create a text input row. Returns the row and the TextBox.
local function createInput(parent, text, placeholder, default, noSave)
	local row = createRow("Frame", parent, text, 38)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -12, 0, 18),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local box = create("TextBox", {
		Position = UDim2.fromOffset(6, 17),
		Size = UDim2.new(1, -12, 0, 21),
		BackgroundColor3 = CONTROL_COLOR,
		BorderSizePixel = 0,
		Text = default or "",
		PlaceholderText = placeholder or "",
		PlaceholderColor3 = Color3.fromRGB(120, 120, 120),
		TextColor3 = TEXT_COLOR,
		Font = FONT,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
	}, row)

	addCorner(box, 4)
	create("UIPadding", { PaddingLeft = UDim.new(0, 6) }, box)
	local stroke = addStroke(box, BORDER_COLOR, 1)

	box.Focused:Connect(function()
		tween(stroke, 0.12, { Color = Color3.fromRGB(110, 110, 115) })
	end)

	box.FocusLost:Connect(function()
		tween(stroke, 0.12, { Color = BORDER_COLOR })
	end)

	if noSave then
		return row, box
	end

	AngelHub.values[text] = default or ""
	AngelHub.defaults[text] = default or ""

	AngelHub.setters[text] = function(value)
		box.Text = tostring(value)
		AngelHub.values[text] = box.Text
	end

	box:GetPropertyChangedSignal("Text"):Connect(function()
		AngelHub.values[text] = box.Text
	end)

	return row, box
end

---Add a text box setting.
local function addText(parent, text, placeholder, default)
	return (createInput(parent, text, placeholder, default, false))
end

---Add a keybind setting (keyboard key or right/middle mouse button).
local function addKeybind(parent, text, default)
	local row = createRow("Frame", parent, text, 18)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -90, 1, 0),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local keyButton = create("TextButton", {
		Position = UDim2.new(1, -90, 0, 0),
		Size = UDim2.fromOffset(84, 18),
		BackgroundTransparency = 1,
		Text = "",
		Font = FONT_LIGHT,
		TextSize = 12,
		TextColor3 = MUTED_COLOR,
		TextXAlignment = Enum.TextXAlignment.Right,
		AutoButtonColor = false,
	}, row)

	local keybindName = text .. " Value"
	AngelHub.defaults[keybindName] = default
	AngelHub.values[keybindName] = default or ""

	local function applyKey(keyName)
		AngelHub.values[keybindName] = keyName or ""
		keyButton.Text = (keyName and keyName ~= "") and ("[ " .. keyName .. " ]") or "[ None ]"
	end

	AngelHub.setters[keybindName] = applyKey
	applyKey(default)

	keyButton.MouseEnter:Connect(function()
		tween(keyButton, 0.1, { TextColor3 = WHITE })
	end)

	keyButton.MouseLeave:Connect(function()
		tween(keyButton, 0.1, { TextColor3 = MUTED_COLOR })
	end)

	keyButton.MouseButton1Click:Connect(function()
		if AngelHub.cancelListening then
			AngelHub.cancelListening()
		end

		local previousKey = AngelHub.values[keybindName]
		keyButton.Text = "[ ... ]"

		AngelHub.cancelListening = function()
			AngelHub.listening = nil
			AngelHub.cancelListening = nil
			applyKey(previousKey)
		end

		AngelHub.listening = function(keyCode)
			AngelHub.listening = nil
			AngelHub.cancelListening = nil
			applyKey(keyCode == Enum.KeyCode.Escape and "" or keyCode.Name)
		end
	end)

	return row
end

---Add a colour setting that cycles through presets.
local function addColor(parent, text, default)
	local row = createRow("Frame", parent, text, 18)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -50, 1, 0),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local swatch = create("TextButton", {
		Position = UDim2.new(1, -38, 0, 2),
		Size = UDim2.fromOffset(32, 14),
		BackgroundColor3 = default or COLOR_PRESETS[1],
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
	}, row)

	addCorner(swatch, 3)
	addStroke(swatch, BORDER_COLOR, 1)

	local index = 1
	AngelHub.values[text] = default or COLOR_PRESETS[1]
	AngelHub.defaults[text] = default or COLOR_PRESETS[1]

	AngelHub.setters[text] = function(value)
		swatch.BackgroundColor3 = value
		AngelHub.values[text] = value
	end

	swatch.MouseButton1Click:Connect(function()
		index = index % #COLOR_PRESETS + 1
		AngelHub.setters[text](COLOR_PRESETS[index])
	end)

	return row
end

---Add a selectable list of names (players, ...).
local function addList(parent, text, items, height)
	height = height or 90
	local row = createRow("Frame", parent, text, height + 22)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -12, 0, 18),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local scroller = create("ScrollingFrame", {
		Position = UDim2.fromOffset(6, 19),
		Size = UDim2.new(1, -12, 0, height),
		BackgroundColor3 = CONTROL_COLOR,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, row)

	addCorner(scroller, 4)
	addStroke(scroller, BORDER_COLOR, 1)
	create("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }, scroller)
	create("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2) }, scroller)

	local rows = {}
	AngelHub.values[text] = items[1]
	AngelHub.defaults[text] = items[1]

	local function selectItem(name)
		if name ~= nil and not rows[name] then
			return false
		end

		AngelHub.values[text] = name

		for itemName, itemRow in pairs(rows) do
			itemRow.BackgroundTransparency = itemName == name and 0.2 or 1
			itemRow.TextColor3 = itemName == name and WHITE or SOFT_COLOR
		end
	end

	local function refresh(itemsNow)
		if type(itemsNow) ~= "table" then
			return
		end

		local selected = AngelHub.values[text]

		for _, itemRow in pairs(rows) do
			itemRow:Destroy()
		end

		table.clear(rows)
		local first = nil

		for _, itemName in ipairs(itemsNow) do
			if type(itemName) == "string" and itemName ~= "" and not rows[itemName] then
				local itemRow = create("TextButton", {
					Size = UDim2.new(1, 0, 0, 18),
					BackgroundColor3 = Color3.fromRGB(54, 54, 56),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Text = itemName,
					TextColor3 = SOFT_COLOR,
					Font = FONT,
					TextSize = 12,
					AutoButtonColor = false,
				}, scroller)

				addCorner(itemRow, 3)
				rows[itemName] = itemRow
				first = first or itemName

				itemRow.MouseButton1Click:Connect(function()
					selectItem(itemName)
				end)
			end
		end

		selectItem(rows[selected] and selected or first)
	end

	AngelHub.setters[text] = selectItem
	AngelHub.listOptions[text] = refresh
	refresh(items)
	return row
end

---Add a read-only counter.
local function addCounter(parent, text, default)
	local row = createRow("Frame", parent, text, 18)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -70, 1, 0),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local valueLabel = createLabel(row, {
		Position = UDim2.new(1, -66, 0, 0),
		Size = UDim2.fromOffset(60, 18),
		Text = tostring(default or 0),
		TextColor3 = SOFT_COLOR,
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	AngelHub.values[text] = default or 0
	AngelHub.defaults[text] = default or 0
	AngelHub.unsaved[text] = true

	AngelHub.setters[text] = function(value)
		valueLabel.Text = tostring(value)
		AngelHub.values[text] = value
	end

	return row
end

---Start a collapsible group; rows created until endGroup belong to it.
local function beginGroup(parent, text, open)
	local group = { cards = {}, collapsed = not open }
	local button = createRow("TextButton", parent, text .. " Options", 21)
	button.Text = (open and "-  Hide " or "+  Show ") .. text
	styleButton(button)
	button.TextSize = 12
	button.TextColor3 = SOFT_COLOR

	button.MouseButton1Click:Connect(function()
		group.collapsed = not group.collapsed
		button.Text = (group.collapsed and "+  Show " or "-  Hide ") .. text

		for _, card in ipairs(group.cards) do
			card:SetAttribute("GroupHidden", group.collapsed)
			card.Visible = not group.collapsed
		end
	end)

	AngelHub.currentGroup = group
end

---End the current collapsible group.
local function endGroup()
	AngelHub.currentGroup = nil
end

---Create a scrolling column on a page.
---@param page Instance
---@param side string "left" or "right"
local function createColumn(page, side)
	local column = create("ScrollingFrame", {
		Position = side == "left" and UDim2.new(0, 7, 0, 0) or UDim2.new(0.5, 3, 0, 0),
		Size = UDim2.new(0.5, -10, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = SOFT_COLOR,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, page)

	create("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, column)

	create("UIPadding", {
		PaddingTop = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 2),
		PaddingRight = UDim.new(0, 5),
	}, column)

	return column
end

---Create the main window.
---@return table, Frame, TextBox
local function createWindow(gui)
	local holder = createHolder(gui, WINDOW_WIDTH, WINDOW_HEIGHT)
	local window = holder.body

	addCorner(window, 6)
	addStroke(window, BORDER_COLOR, 1)

	-- Inner container that clips the watermark.
	local container = create("Frame", {
		Position = UDim2.fromOffset(4, 20),
		Size = UDim2.new(1, -8, 1, -25),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, window)

	addCorner(container, 4)
	addStroke(container, BORDER_COLOR, 1)

	createImage(container, ZenithHub.logoAsset, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(379, 355),
		ImageTransparency = 0.93,
	})

	local titleBar = create("Frame", { Size = UDim2.new(1, 0, 0, 19), BackgroundTransparency = 1 }, window)

	createImage(titleBar, ZenithHub.iconAsset, {
		Position = UDim2.fromOffset(5, 4),
		Size = UDim2.fromOffset(13, 11),
	})

	createLabel(titleBar, {
		Position = UDim2.fromOffset(23, 0),
		Size = UDim2.new(1, -170, 0, 19),
		Text = TITLE,
		TextColor3 = WHITE,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local searchBox = create("TextBox", {
		Position = UDim2.new(1, -126, 0, 1),
		Size = UDim2.fromOffset(91, 18),
		BackgroundColor3 = Color3.fromRGB(22, 22, 25),
		BorderSizePixel = 0,
		Text = "",
		PlaceholderText = "Search",
		PlaceholderColor3 = Color3.fromRGB(120, 120, 120),
		TextColor3 = TEXT_COLOR,
		Font = FONT,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
	}, window)

	addCorner(searchBox, 4)
	local searchStroke = addStroke(searchBox, Color3.fromRGB(34, 34, 36), 1)
	create("UIPadding", { PaddingLeft = UDim.new(0, 8) }, searchBox)

	searchBox.Focused:Connect(function()
		tween(searchStroke, 0.12, { Color = Color3.fromRGB(110, 110, 115) })
	end)

	searchBox.FocusLost:Connect(function()
		tween(searchStroke, 0.12, { Color = Color3.fromRGB(34, 34, 36) })
	end)

	-- Close button hides the window; the menu key opens it again.
	local closeButton = create("TextButton", {
		Position = UDim2.new(1, -27, 0, 1),
		Size = UDim2.fromOffset(20, 18),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	}, window)

	local closeLines = {}

	for _, rotation in ipairs({ 45, -45 }) do
		table.insert(closeLines, create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(9, 1),
			Rotation = rotation,
			BackgroundColor3 = Color3.fromRGB(170, 170, 170),
			BorderSizePixel = 0,
		}, closeButton))
	end

	closeButton.MouseEnter:Connect(function()
		for _, line in ipairs(closeLines) do
			tween(line, 0.12, { BackgroundColor3 = Color3.fromRGB(255, 95, 95) })
		end
	end)

	closeButton.MouseLeave:Connect(function()
		for _, line in ipairs(closeLines) do
			tween(line, 0.12, { BackgroundColor3 = Color3.fromRGB(170, 170, 170) })
		end
	end)

	closeButton.MouseButton1Click:Connect(function()
		ZenithHub.setVisible(false)
	end)

	ZenithHub.statusLabel = createLabel(window, {
		Position = UDim2.new(0, 10, 1, -21),
		Size = UDim2.new(1, -20, 0, 14),
		Text = "",
		Font = FONT_LIGHT,
		TextSize = 11,
		TextColor3 = MUTED_COLOR,
		TextTransparency = 1,
	})

	local tabBar = create("Frame", {
		Position = UDim2.fromOffset(9, 24),
		Size = UDim2.new(1, -18, 0, 22),
		BackgroundColor3 = Color3.fromRGB(21, 21, 23),
		BorderSizePixel = 0,
	}, window)

	addCorner(tabBar, 4)
	addStroke(tabBar, BORDER_COLOR, 1)
	addPadding(tabBar, 1)
	create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, tabBar)

	local pages, buttons = AngelHub.pages, {}
	local currentTab = nil

	---Show a tab page and highlight its button.
	function ZenithHub.selectTab(name)
		if ZenithHub.openDropdown then
			ZenithHub.openDropdown.close()
		end

		currentTab = name

		for tabName, page in pairs(pages) do
			local active = tabName == name

			if active and not page.Visible then
				page.Visible = true
				page.GroupTransparency = 1
				tween(page, 0.2, { GroupTransparency = 0 })
			elseif not active then
				page.Visible = false
			end

			tween(buttons[tabName], 0.15, {
				BackgroundTransparency = active and 0 or 1,
				TextColor3 = active and TEXT_COLOR or Color3.fromRGB(215, 215, 215),
			})
		end
	end

	for index, tabName in ipairs(TAB_NAMES) do
		pages[tabName] = create("CanvasGroup", {
			Position = UDim2.fromOffset(0, 46),
			Size = UDim2.new(1, 0, 1, -68),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Visible = false,
		}, window)

		local button = create("TextButton", {
			LayoutOrder = index,
			Size = UDim2.new(1 / #TAB_NAMES - 0.001, 0, 1, 0),
			BackgroundColor3 = Color3.fromRGB(54, 54, 56),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = tabName,
			TextColor3 = Color3.fromRGB(215, 215, 215),
			Font = FONT,
			TextSize = 13,
			AutoButtonColor = false,
		}, tabBar)

		addCorner(button, 3)
		buttons[tabName] = button

		button.MouseButton1Click:Connect(function()
			ZenithHub.selectTab(tabName)
		end)

		button.MouseEnter:Connect(function()
			if currentTab ~= tabName then
				tween(button, 0.12, { BackgroundTransparency = 0.75, TextColor3 = WHITE })
			end
		end)

		button.MouseLeave:Connect(function()
			if currentTab ~= tabName then
				tween(button, 0.12, { BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(215, 215, 215) })
			end
		end)
	end

	-- Edge and corner handles used to resize the window from different sides.
	local function createHandle(mode, position, size)
		local handle = create("TextButton", {
			Position = position,
			Size = size,
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
		}, window)

		handle.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end

			ZenithHub.resizing = {
				target = holder,
				mode = mode,
				mouse = userInputService:GetMouseLocation(),
				position = holder.holder.Position,
				width = holder.width,
				height = holder.height,
			}
		end)

		return handle
	end

	for _, edge in ipairs({
		{ "e", UDim2.new(1, -4, 0, 22), UDim2.new(0, 4, 1, -44) },
		{ "w", UDim2.new(0, 0, 0, 22), UDim2.new(0, 4, 1, -44) },
		{ "s", UDim2.new(0, 22, 1, -4), UDim2.new(1, -44, 0, 4) },
	}) do
		local handle = createHandle(edge[1], edge[2], edge[3])

		handle.MouseEnter:Connect(function()
			tween(handle, 0.12, { BackgroundTransparency = 0.88 })
		end)

		handle.MouseLeave:Connect(function()
			tween(handle, 0.12, { BackgroundTransparency = 1 })
		end)
	end

	for _, corner in ipairs({
		{ "se", UDim2.new(1, -17, 1, -17), false },
		{ "sw", UDim2.new(0, 5, 1, -17), true },
	}) do
		local grip = createHandle(corner[1], corner[2], UDim2.fromOffset(12, 12))
		local lines = {}

		for step = 1, 3 do
			local distance = step * 4

			table.insert(lines, create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(corner[3] and distance / 2 or 12 - distance / 2, 12 - distance / 2),
				Size = UDim2.fromOffset(distance * 1.414, 1),
				Rotation = corner[3] and 45 or -45,
				BackgroundColor3 = Color3.fromRGB(110, 110, 114),
				BorderSizePixel = 0,
			}, grip))
		end

		grip.MouseEnter:Connect(function()
			for _, line in ipairs(lines) do
				tween(line, 0.12, { BackgroundColor3 = Color3.fromRGB(225, 225, 225) })
			end
		end)

		grip.MouseLeave:Connect(function()
			for _, line in ipairs(lines) do
				tween(line, 0.12, { BackgroundColor3 = Color3.fromRGB(110, 110, 114) })
			end
		end)
	end

	return holder, titleBar, searchBox
end

---Create the keybind list panel.
---@return table
local function createPanel(gui)
	local holder = createHolder(gui, PANEL_WIDTH, 60)
	local panel = holder.body
	panel.BackgroundColor3 = PANEL_COLOR

	addCorner(panel, 4)
	addStroke(panel, Color3.fromRGB(56, 56, 56), 1)
	create("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, panel)

	createLabel(panel, {
		Position = UDim2.fromOffset(10, 7),
		Size = UDim2.fromOffset(100, 16),
		Text = "Keybinds",
		Font = FONT_LIGHT,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(205, 205, 205),
	})

	return holder
end

-- Standalone Main features: Gun Aimbot, Auto Shoot, Gun Aura, Knife Aura.
local function installGunFeatures(screenGui)
    local V = AngelHub.values
    local Players, LocalPlayer = playersService, localPlayer
    local RunService = game:GetService("RunService")
    local state = {mm2Core={}, fireTouchInterest=firetouchinterest}
    local core = state.mm2Core
    local featureConnections = {}
    local stopped, generation = false, 0
    local isMM2 = game.PlaceId == 142823291
    local function disconnectFeatureConnection(name)
        local connection = featureConnections[name]
        if connection then pcall(function() connection:Disconnect() end); featureConnections[name] = nil end
    end
    local TaskManager = {}
    function TaskManager:Connect(callback, _, label)
        return RunService.Heartbeat:Connect(function(dt)
            if stopped or not isMM2 then return end
            if label == "Prediction sampler" and not (V["Gun Aimbot"] or V["Auto Shoot"] or V["Knife Throw"] or V["Auto Knife Throw"]
                or (V["Auto Win"] and V["Insta Kill As Sheriff"])
                or (V["Auto Farm"] and V["Auto Grab Gun And Shoot"])) then return end
            local ok, err = pcall(callback, dt)
            if not ok then warn("AngelHub " .. tostring(label) .. ": " .. tostring(err)) end
        end)
    end
    core.predictionMath = {}
    function core.predictionMath.finite(value)
        return type(value) == "number" and value == value and math.abs(value) < math.huge
    end
    function core.predictionMath.interceptTime(offset, velocity, speed)
        if not core.predictionMath.finite(speed) or speed <= 1 then return nil end
        local a = velocity:Dot(velocity)-speed*speed
        local b = 2*offset:Dot(velocity)
        local c = offset:Dot(offset)
        if not core.predictionMath.finite(a) or not core.predictionMath.finite(b) or not core.predictionMath.finite(c) then return nil end
        if c < 1e-8 then return 0 end
        local time
        if math.abs(a)<1e-6 then if b < -1e-6 then time=-c/b end
        else
            local discriminant = b*b-4*a*c
            if discriminant >= 0 then
                local root=math.sqrt(discriminant)
                local first,second=(-b-root)/(2*a),(-b+root)/(2*a)
                if first>=0 then time=first end
                if second>=0 and (not time or second<time) then time=second end
            end
        end
        return time and core.predictionMath.finite(time) and time<=5 and time or nil
    end
    function core.getLatencyReadings()
        local engine,data
        pcall(function()
            local v=LocalPlayer:GetNetworkPing()
            if core.predictionMath.finite(v) and v>.001 and v<=2 then engine=v end
        end)
        pcall(function()
            local stats=game:GetService("Stats")
            local network=stats:FindFirstChild("Network")
            local items=network and network:FindFirstChild("ServerStatsItem")
            local ping=items and items:FindFirstChild("Data Ping")
            local v=ping and tonumber(ping:GetValue())
            if core.predictionMath.finite(v) and v>=10 and v<=2000 then data=v/1000 end
        end)
        return engine,data
    end
    function core.getEstimatedLatency()
        local engine,data=core.getLatencyReadings()
        return math.clamp(data or engine or .08,.02,.6)
    end
    -- Exact kinematic Prediction.lua from the Wurst branch, with its sampler
    -- bound to this GUI's lifecycle and its core dependencies supplied above.
    local PredictionModule = (function()
local Module = {
    Name = "MM2 Prediction",
    Events = {} :: {[string]: any},
    Initialized = false,
    Runtime = nil :: any,
}

--[[
    Kinematic prediction core for MM2 gun shots and knife throws.

    What this model is based on (TestingStuff evidence, not guesses):

      * GunFired echoes carry (handle, origin, endpoint, hitPart). The time
        between our FireServer and that echo is the only transport number we
        can measure in-game; the saved calibration recorded 297 confirmed
        shots with a mean of ~123.5 ms.
      * ThrowingKnifeVisuals advances the blade linearly:
            CFrame + Direction * ThrowSpeed * dt
        with ThrowSpeed 96 by default and no gravity term. A blade therefore
        needs an intercept solve, not a ballistic one.
      * A remote character's replicated position is older than the server
        state the gun ray is checked against. The aim point advances by
        the full measured transport plus the replication interpolation
        window (the saved sessions score hits at the confirmation
        instant, i.e. the server behaves as if it rewound by the whole
        ping; the one-way half was tried in v85 and led short).

    What this model deliberately does NOT do:

      * No speculative openings or unconstrained extrapolation. Turn and
        braking terms come from weighted fits, capped at 45 degrees / the stop
        distance. Knife landing additionally uses a bounded client-side support
        probe; its cache, rig and slope thresholds are conservative estimates,
        not measured server behaviour.
      * No unconstrained auto-tuned lead. Transport is the median of at least
        three fresh echoes inside sane pairing limits, with smoothed RTT as
        fallback; the separate residual correction is median-filtered and
        capped at 60 ms.
      * No invented movement when the measured velocity is zero but
        MoveDirection is not. The server only knows replicated motion.
      * No distance/confidence gate before firing. Freshness of the sample,
        WallCheck and weapon readiness are the real conditions.
]]

type Sample = {
    at: number,
    position: Vector3,
    velocity: Vector3,
    state: string,
    grounded: boolean,
    aimOffset: Vector3,
    aimPart: string,
    -- Replicated control input, recorded so an offline replay can weigh an
    -- input-based turn against the measured velocity turn.
    moveDirection: Vector3,
}

type Track = {
    character: Model,
    humanoid: Humanoid,
    root: BasePart,
    samples: {Sample},
    -- v139 cache: reused for PART_REFRESH_SECONDS instead of re-searched on
    -- every 60 Hz sample.
    aimPart: BasePart?,
    aimName: string?,
    partsAt: number?,
    -- v139: recycled sample tables. At 60 Hz x 12 players this was creating
    -- ~700 tables per second, which is exactly the kind of steady garbage that
    -- shows up later as a hitch when the collector catches up.
    spare: {Sample}?,
    -- Up to two short-lived support probes for the knife only. These never
    -- change the shared gun prediction or its historical floor clamp.
    knifeFloorCache: {any}?,
    knifeFloorNext: number?,
    knifeFloorSerial: number?,
}

type Fit = {
    velocity: Vector3,
    residual: number,
    count: number,
    span: number,
    -- Weighted mean sample time. The slope is the chord over the window, so
    -- this is where the measured velocity actually points.
    center: number,
}

type Motion = {
    velocity: Vector3,
    horizontal: Vector3,
    vertical: number,
    airborne: boolean,
    sampleAge: number,
    samples: number,
    residual: number,
    source: string,
    -- Signed yaw rate in rad/s measured between two fits. Zero when the
    -- measurement is not trustworthy (slow, noisy or too few samples).
    turnRate: number,
    -- Longitudinal acceleration along the current direction, clamped. Used
    -- only to keep the lead length honest while the target speeds up or stops.
    longitudinalAccel: number,
    -- Full horizontal acceleration vector measured between two fits,
    -- magnitude-clamped. The calibration replays (85 scored confirmations)
    -- picked a constant-acceleration model over constant velocity 57 to 19,
    -- so the vector is applied over the horizon when it is meaningful.
    accelX: number,
    accelZ: number,
    -- Seconds until the target stops when it is braking hard, else nil.
    brakeSeconds: number?,
    -- How far behind the newest position sample the fitted direction sits.
    -- predictedRoot starts at that sample, not at the later gunAim call.
    fitLag: number,
    -- True only when the measured vertical speed is worth extrapolating. The
    -- humanoid state alone is not enough: a replicated "Jumping" pose can be a
    -- character standing at the apex of a jump.
    verticalLead: boolean,
    -- Replicated control input and instantaneous velocity on the newest sample.
    moveDirection: Vector3?,
    reportedHorizontal: Vector3?,
    hasInputHistory: boolean?,
}

type AimInfo = {
    endpoint: Vector3,
    targetPosition: Vector3,
    capturedPosition: Vector3,
    rootPosition: Vector3,
    velocity: Vector3,
    leadSeconds: number,
    turnRate: number,
    brakeSeconds: number?,
    sampleAge: number,
    samples: number,
    residual: number,
    motionSource: string,
    model: string,
    rtt: number,
    -- Raw engine readings at aim time, so a calibration can tell which of the
    -- two sources produced the lead instead of having to reconstruct it.
    rttEngine: number?,
    rttData: number?,
    echoDelay: number?,
    -- How many echoes back the recorded delay. Zero means the horizon used
    -- the ping, which the calibration can distinguish from a real median.
    echoSamples: number,
    -- Seconds added to the horizon by the confirmed-shot feedback for this
    -- aim mode. Zero until three confirmations of that mode were measured.
    leadCorrection: number,
    -- What the measured median asks for, before the per-sample slew limit.
    -- Reporting only: the aim already uses `leadCorrection`.
    leadCorrectionTarget: number?,
    leadSamples: number?,
    aimMode: string?,
    flightSeconds: number?,
}

local MAX_SAMPLE_AGE: number = 0.35
local FIT_WINDOW: number = 0.16
local FIT_TAU: number = 0.055
local HISTORY_SECONDS: number = 0.6
-- Remote characters replicate around 20 Hz. 60 Hz keeps three observations per
-- replicated pose (so a fit is never built from a single packet) without
-- inventing detail that the network never sent. Raising it only re-weights the
-- same poses and costs CPU; the dominant error is the transport horizon.
local SAMPLE_HZ: number = 60
local MAX_HORIZONTAL_SPEED: number = 60
local DEFAULT_KNIFE_SPEED: number = 96
local MAX_ECHOES: number = 8
-- A median of two echoes is just the mean of two mismatches. The echo has one
-- source (the confirmation path), and the v64 session matched the server clock
-- to within 8 ms on 13 of 13 shots, so three samples are enough to trust the
-- round trip. Requiring six left a 189 s session on an engine reading that was
-- half the measured round trip.
local MIN_ECHO_SAMPLES: number = 3
-- Pairing sanity limits. An echo only reaches noteEcho after base.lua matched
-- the same gun, an origin within 3.5 studs and a direction within ~15 degrees,
-- so a late sample is our own shot, not a crossed one. The upper bound mirrors
-- the 1.6 s pending-shot window in base.lua; the v18 session has a confirmed
-- 1007.7 ms echo at 270.3 ms ping, which an 800 ms cut would have thrown away.
local MIN_ECHO_DELAY: number = 0.05
local MAX_ECHO_DELAY: number = 1.6
-- Echo housekeeping (v105). The window holds samples, not history: an echo
-- older than this no longer describes the current route, so it expires even
-- when too few shots were fired to push it out by count -- in a quiet round
-- the v104 window could survive minutes past the connection it measured.
local ECHO_MAX_AGE: number = 30
-- A healthy echo median sits at ~1.0-1.1x the RTT (both are the same round
-- trip). If the median climbs past 1.5x, the window is poisoned by late
-- pairings again; clearing it drops the lead back to the ping fallback until
-- three fresh echoes rebuild it, instead of waiting for eight new samples
-- to rotate the stale ones out.
local ECHO_DIVERGENCE_RATIO: number = 1.5
-- Transport + manual lead. A full second only happens when the session ping
-- or the manual offset asks for it; the status line shows the real number.
local MAX_HORIZON: number = 1.0
-- Automatic lead never exceeds this. At 16 studs/s a 1 s lead is 16 studs of
-- overshoot; past 0.6 s the sample is stale enough that refusing to invent
-- more distance is safer. Manual offset is still allowed up to MAX_HORIZON.
local MAX_AUTO_LEAD: number = 0.6
-- Turn and braking corrections are measured, never guessed:
--   * two weighted fits 0.10 s apart give a signed yaw rate;
--   * the same pair gives longitudinal acceleration for the stop cap.
local TURN_SPAN: number = 0.10
local TURN_MIN_SPEED: number = 2.0
local TURN_MAX_RATE: number = 10.0
-- Below ~23 deg/s the two fits are mostly replication jitter; a correction
-- that small only adds noise to the endpoint.
local TURN_MIN_RATE: number = 0.4
local TURN_MAX_ANGLE: number = math.rad(45)
-- Two fits over replicated poses disagree by jitter as much as by turning.
-- At 0.5 the recorded session produced 224 deg and 152 deg turns on a
-- straight run; at 0.20 the shots with a >100 deg turn drop from five to two
-- and the measured aim improves, so this is where the noise stops.
local TURN_RESIDUAL: number = 0.20
-- Vertical extrapolation needs a real vertical speed. A humanoid reported as
-- Jumping at its apex has almost no vertical velocity; dropping the aim by a
-- full ballistic term there is what put shot 6 2.3 studs under the target.
local VERTICAL_MIN_SPEED: number = 8.0
-- v161: how far the floor clamp is allowed to RAISE a downward prediction.
-- The clamp exists so a landing target is not aimed at below the ground; it
-- used to apply without limit, and the archived sessions show the cost: in
-- one of them it lifted the aim by 20.9 studs (the target was falling off
-- something, not landing), turning a small dip into a huge miss. One jump
-- height is the honest bound: anything deeper is a fall, and a fall should be
-- led, not cancelled. Replay over 411 airborne samples of the 13 saved
-- sessions: 3.07 -> 2.55 studs of mean vertical error, and the worst session
-- drops from 17.62 to 3.15.
local MAX_FLOOR_LIFT_STUDS: number = 6
-- Robust transport fallback: a single GetNetworkPing spike (0.31 s against a
-- 0.107 s baseline in the 2026-10-18 session) must not move the next aim.
local RTT_SAMPLES: number = 8
local RTT_SAMPLE_INTERVAL: number = 0.25
local BRAKE_MIN_ACCEL: number = 6.0
local BRAKE_MAX_ACCEL: number = 120.0
-- Closed-loop lead feedback. Every confirmed shot measures where the target
-- actually was when the server scored it and compares that with the point we
-- aimed at, projected on the target's own horizontal velocity. The median of
-- the last few shots is added to the horizon, bounded so one bad measurement
-- can never turn the lead into a guess. This is the only part of the model
-- that learns from the server, and it learns from confirmations we already
-- receive: no extra session and no extra instrument are needed.
local LEAD_FEEDBACK_MIN_SAMPLES: number = 3
local LEAD_FEEDBACK_MAX_SAMPLES: number = 8
-- A single measurement this large is a teleport, a target swap or a respawn,
-- not a lead error: it is dropped instead of stored.
local LEAD_FEEDBACK_SAMPLE_LIMIT: number = 0.15
-- The applied correction. At 18 studs/s this is ~1.1 studs either way; the
-- systematic bias it removes (full round trip used as a one-way delay) is
-- around half the echo, which is far larger than the cap.
local MAX_LEAD_CORRECTION: number = 0.06
-- v161: the measured correction is APPLIED (it was computed, written to
-- telemetry and discarded since v120). It moves at most this much per new
-- confirmation, so a single bad pairing cannot swing the aim and the loop
-- cannot oscillate: the error it corrects is measured after the previous
-- correction was already in place.
local LEAD_SLEW_PER_SAMPLE: number = 0.02

local settings = {
    -- Automatic lead is the default: the measured FireServer -> GunFired echo
    -- (fallback: smoothed ping) already includes the device/network timing.
    -- Manual offset is only used when autoLead is turned off.
    autoLead = true,
    -- Manual calibration in seconds. Positive aims further ahead.
    extraLead = 0,
    -- Half of the default 20 Hz replication interval. This is the window the
    -- client interpolates between two replicated character states.
    interpolation = 1 / 40,
}

local activeCleanup: () -> () = function(): () end

local function finiteNumber(value: any): boolean
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function finiteVector(value: any): boolean
    return value ~= nil
        and finiteNumber(value.X)
        and finiteNumber(value.Y)
        and finiteNumber(value.Z)
end

local function humanoidStateName(humanoid: Humanoid): string
    local state: any = humanoid:GetState()
    return state.Name or tostring(state)
end

-- v158: the predictor is asked only about live bodies. A ragdoll on the floor
-- still has a HumanoidRootPart and a last velocity, so `knifeAim`/`gunAim`
-- happily solved a lead for a corpse that cannot move. This is the same test
-- base.lua applies to "alive", evaluated for the target we are about to solve
-- rather than trusting a cached track.
local function bodyIsAlive(humanoid: Humanoid?): boolean
    if not humanoid or humanoid.Health <= 0 then return false end
    local currentState: Enum.HumanoidStateType = humanoid:GetState()
    if currentState == Enum.HumanoidStateType.Dead
        or currentState == Enum.HumanoidStateType.Physics then
        return false
    end
    if humanoid:GetAttribute("Dead") == true then return false end
    local parent: Instance? = humanoid.Parent
    return not parent or parent:GetAttribute("Dead") ~= true
end

local function targetHumanoid(target: Player): any
    local ok: boolean, humanoid: any = pcall(function(): any
        local character = target.Character
        return character and character:FindFirstChildOfClass("Humanoid")
    end)
    if not ok then
        return nil
    end
    return humanoid
end

local AIM_PARTS: {string} = {
    "UpperTorso",
    "Torso",
    "HumanoidRootPart",
    "Head",
}

local function findAimPart(character: Model): (BasePart?, string)
    for _, partName: string in ipairs(AIM_PARTS) do
        local part: Instance? = character:FindFirstChild(partName)
        if part and part:IsA("BasePart") then
            return part :: BasePart, partName
        end
    end
    local root: Instance? = character:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then
        return root :: BasePart, "HumanoidRootPart"
    end
    return nil, ""
end

function Module.init(runtime: any): any
    if Module.Initialized then
        return Module
    end
    local core: any = state.mm2Core
    assert(type(core) == "table", "MM2 Prediction requires the MM2 core module")
    local predictionMath: any = core.predictionMath
    assert(type(predictionMath) == "table", "MM2 Prediction requires predictionMath")
    Module.Runtime = runtime

    local tracks: {[Player]: Track} =
        setmetatable({}, {__mode = "k"}) :: any
    local echoes: {number} = {}
    local echoTimes: {number} = {}
    local elapsed: number = 0

    -- v139: the sampler runs 60 times a second for COLOUR every other player, so
    -- the descendant lookups are cached per track and refreshed at 2 Hz (or at
    -- once when the character/part disappears). Before this, every single sample
    -- did FindFirstChildOfClass("Humanoid") + FindFirstChild("HumanoidRootPart")
    -- + a 3-4 lookup aim-part search, ~2000 instance lookups per second.
    local PART_REFRESH_SECONDS: number = 0.5

    local function refreshTrackParts(
        track: Track,
        character: Model,
        now: number
    ): boolean
        local refresh: boolean = now - (track.partsAt or -math.huge) >= PART_REFRESH_SECONDS
            or track.root == nil
            or track.humanoid == nil
        if not refresh then
            return true
        end
        local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
            :: Humanoid?
        local root: BasePart? = character:FindFirstChild("HumanoidRootPart")
            :: BasePart?
        if not humanoid or not root or not bodyIsAlive(humanoid) then
            return false
        end
        track.humanoid = humanoid
        track.root = root
        local aimPart: BasePart?, aimName: string = findAimPart(character)
        track.aimPart = aimPart
        track.aimName = aimName
        track.partsAt = now
        return true
    end

    local function ensureTrack(player: Player, now: number): Track?
        local character: Model? = player.Character
        if not character then
            tracks[player] = nil
            return nil
        end
        local track: Track? = tracks[player]
        if not track or track.character ~= character then
            track = {
                character = character,
                humanoid = nil,
                root = nil,
                samples = {},
                partsAt = -math.huge,
            }
            tracks[player] = track
        end
        if not refreshTrackParts(track, character, now) then
            tracks[player] = nil
            return nil
        end
        return track
    end

    local function samplePlayer(player: Player, now: number): ()
        local track: Track? = ensureTrack(player, now)
        if not track then
            return
        end
        local humanoid: Humanoid? = track.humanoid
        if not bodyIsAlive(humanoid) then
            tracks[player] = nil
            return
        end
        local root: BasePart = track.root
        local position: Vector3 = root.Position
        local velocity: Vector3 = root.AssemblyLinearVelocity
        if not finiteVector(velocity) then
            velocity = Vector3.zero
        end
        local stateName: string = humanoidStateName(track.humanoid)
        -- FloorMaterial often reads Air on remote characters that are walking
        -- on flat ground. The humanoid state is the reliable signal.
        local grounded: boolean = stateName ~= "Jumping"
            and stateName ~= "Freefall"
        -- Reading MoveDirection off a live Humanoid cannot throw: no pcall, no
        -- closure. A nil humanoid was already rejected by ensureTrack.
        local move: any = track.humanoid.MoveDirection
        local moveDirection: Vector3 = if typeof(move) == "Vector3"
            and finiteVector(move)
            then move
            else Vector3.zero
        -- Reused from the 2 Hz cache: a destroyed part still answers Position,
        -- and a respawn replaces the whole track, so there is nothing to check
        -- per sample.
        local aimPart: BasePart? = track.aimPart
        local aimPartName: string = track.aimName or ""
        local aimOffset: Vector3 = aimPart
            and (aimPart.Position - position)
            or Vector3.zero

        local samples: {Sample} = track.samples
        local last: Sample? = samples[#samples]
        if last then
            local delta: number = now - last.at
            -- Respawns, teleports and ownership changes must not seed a fit.
            if delta > 0 and delta < 0.4
                and (position - last.position).Magnitude > 8 + 120 * delta then
                local spare: {Sample} = track.spare or {}
                track.spare = spare
                for _, dropped: Sample in ipairs(samples) do
                    if #spare < 8 then
                        table.insert(spare, dropped)
                    end
                end
                table.clear(samples)
            end
        end
        local spare: {Sample} = track.spare or {}
        track.spare = spare
        local sample: Sample = table.remove(spare) or {} :: Sample
        sample.at = now
        sample.position = position
        sample.velocity = velocity
        sample.state = stateName
        sample.grounded = grounded
        sample.aimOffset = aimOffset
        sample.aimPart = aimPartName
        sample.moveDirection = moveDirection
        table.insert(samples, sample)
        while #samples > 2 and now - samples[1].at > HISTORY_SECONDS do
            local retired: Sample = table.remove(samples, 1)
            if #spare < 8 then
                table.insert(spare, retired)
            end
        end
    end

    local function fitVelocity(track: Track, reference: number): Fit?
        local samples: {Sample} = track.samples
        if #samples < 3 then
            return nil
        end
        -- Collect the window that ends at `reference`, not necessarily at the
        -- newest sample: the same weights applied to an older window give the
        -- velocity direction 0.10 s ago, which is what the turn rate needs.
        local collected: {Sample} = {}
        for index: number = #samples, 1, -1 do
            local sample: Sample = samples[index]
            if sample.at <= reference + 1e-4 then
                if reference - sample.at > FIT_WINDOW then
                    break
                end
                table.insert(collected, 1, sample)
            end
        end
        if #collected < 3 then
            return nil
        end
        local anchor: number = collected[#collected].at
        local sw, st, stt: number = 0, 0, 0
        local sx, sy, sz: number = 0, 0, 0
        local stx, sty, stz: number = 0, 0, 0
        for _, sample: Sample in ipairs(collected) do
            local dt: number = sample.at - anchor
            local age: number = math.max(0, reference - sample.at)
            local weight: number = math.exp(-age / FIT_TAU)
            sw += weight
            st += weight * dt
            stt += weight * dt * dt
            sx += weight * sample.position.X
            sy += weight * sample.position.Y
            sz += weight * sample.position.Z
            stx += weight * dt * sample.position.X
            sty += weight * dt * sample.position.Y
            stz += weight * dt * sample.position.Z
        end
        if sw <= 0 then
            return nil
        end
        local denominator: number = stt - st * st / sw
        if denominator <= 1e-8 then
            return nil
        end
        local meanT: number = st / sw
        local meanX: number = sx / sw
        local meanY: number = sy / sw
        local meanZ: number = sz / sw
        local vx: number = (stx - st * sx / sw) / denominator
        local vy: number = (sty - st * sy / sw) / denominator
        local vz: number = (stz - st * sz / sw) / denominator
        local squared: number = 0
        for _, sample: Sample in ipairs(collected) do
            local dt: number = sample.at - anchor
            local dx: number = sample.position.X - (meanX + vx * (dt - meanT))
            local dy: number = sample.position.Y - (meanY + vy * (dt - meanT))
            local dz: number = sample.position.Z - (meanZ + vz * (dt - meanT))
            squared += dx * dx + dy * dy + dz * dz
        end
        return {
            velocity = Vector3.new(vx, vy, vz),
            residual = math.sqrt(squared / #collected),
            count = #collected,
            span = collected[#collected].at - collected[1].at,
            -- `dt` is relative to the newest sample in this window, not to
            -- `reference`. Using reference here shifts the two fit centers by
            -- different amounts on uneven frames and biases their measured
            -- acceleration (a 24 studs/s^2 probe read 27.33 before this fix).
            center = anchor + meanT,
        }
    end

    -- Two fits 0.10 s apart: their directions give the signed yaw rate, their
    -- magnitudes give the longitudinal braking. Everything is gated on a clean
    -- fit and a real speed, so noise and near-stationary targets stay at zero.
    local function measureTurn(
        track: Track,
        now: number,
        fit: Fit
    ): (number, number, number?, number, number, number)
        local newest: Sample? = track.samples[#track.samples]
        -- The extrapolation starts at the newest position sample. Measuring
        -- from `now` instead would add sampleAge to every acceleration and
        -- turn correction even though that age is already in the horizon.
        local fitLag: number = newest
            and math.max(0, newest.at - fit.center)
            or 0
        if fit.count < 3 or fit.span < 0.06 then
            return 0, 0, nil, fitLag, 0, 0
        end
        local previous: Fit? = fitVelocity(track, now - TURN_SPAN)
        if not previous or previous.count < 3 or previous.span < 0.04 then
            return 0, 0, nil, fitLag, 0, 0
        end
        -- Soft residual gate: a hard turn makes both fits noisier, and
        -- the old all-or-nothing cut dropped the measured acceleration
        -- exactly in the shots that needed it (v91 shot 5 turned ~90
        -- degrees inside the fit window and was missed 3.3 studs
        -- sideways). Between one and 2.25x the clean limit the turn and
        -- acceleration are applied at half strength instead of zero.
        local worstResidual: number = math.max(fit.residual, previous.residual)
        local confidence: number = 1
        if worstResidual > TURN_RESIDUAL then
            if worstResidual > TURN_RESIDUAL * 2.25 then
                return 0, 0, nil, fitLag, 0, 0
            end
            confidence = 0.5
        end
        local v0: Vector3 = Vector3.new(previous.velocity.X, 0, previous.velocity.Z)
        local v1: Vector3 = Vector3.new(fit.velocity.X, 0, fit.velocity.Z)
        if v0.Magnitude < TURN_MIN_SPEED or v1.Magnitude < TURN_MIN_SPEED then
            return 0, 0, nil, fitLag, 0, 0
        end
        local dt: number = math.max(0.04, fit.center - previous.center)
        local cross: number = v0.Z * v1.X - v0.X * v1.Z
        local dot: number = v0.X * v1.X + v0.Z * v1.Z
        local rate: number = math.clamp(
            math.atan2(cross, dot) / dt,
            -TURN_MAX_RATE,
            TURN_MAX_RATE
        )
        if math.abs(rate) < TURN_MIN_RATE then
            rate = 0
        end
        local ax: number = (v1.X - v0.X) / dt * confidence
        local az: number = (v1.Z - v0.Z) / dt * confidence
        rate *= confidence
        if math.abs(rate) < TURN_MIN_RATE then
            rate = 0
        end
        local speed: number = v1.Magnitude
        local along: number = math.clamp(
            (ax * v1.X + az * v1.Z) / speed,
            -BRAKE_MAX_ACCEL,
            BRAKE_MAX_ACCEL
        )
        local brakeSeconds: number? = nil
        if along <= -BRAKE_MIN_ACCEL then
            local currentSpeed: number = math.max(0, speed + along * fitLag)
            brakeSeconds = currentSpeed / -along
        end
        local accelMagnitude: number = math.sqrt(ax * ax + az * az)
        if accelMagnitude > BRAKE_MAX_ACCEL then
            local scale: number = BRAKE_MAX_ACCEL / accelMagnitude
            ax *= scale
            az *= scale
        end
        return rate, along, brakeSeconds, fitLag, ax, az
    end

    local function estimateMotion(track: Track, now: number): Motion?
        local samples: {Sample} = track.samples
        local last: Sample? = samples[#samples]
        if not last then
            return nil
        end
        local age: number = math.max(0, now - last.at)
        if age > MAX_SAMPLE_AGE then
            return nil
        end
        local fit: Fit? = fitVelocity(track, now)
        local reported: Vector3 = last.velocity
        local horizontal: Vector3
        local source: string
        local turnRate: number = 0
        local longitudinalAccel: number = 0
        local accelX: number = 0
        local accelZ: number = 0
        local brakeSeconds: number? = nil
        local fitLag: number = 0
        local verticalLead: boolean = false
        if fit and fit.count >= 3 and fit.span >= 0.04 and fit.residual <= 1.5 then
            -- Relaxed gates (v118): the old residual <= 0.5 and span >= 0.06
            -- dropped too many valid acceleration samples, causing false
            -- "unreachable" rejects. The calibration shows good shots
            -- correlate with short trajectory spans (~0.23s), so letting
            -- more data through improves hit rate without adding noise.
            horizontal = Vector3.new(fit.velocity.X, 0, fit.velocity.Z)
            source = "history"
        else
            horizontal = Vector3.new(reported.X, 0, reported.Z)
            source = "replicated"
        end
        if not finiteVector(horizontal) then
            horizontal = Vector3.zero
        elseif horizontal.Magnitude > MAX_HORIZONTAL_SPEED then
            horizontal = horizontal.Unit * MAX_HORIZONTAL_SPEED
        end
        -- Airborne is a physics fact before it is a state name: in the
        -- v91 session one target fell at -46 studs/s while its state
        -- still read "Running" (it had just left a ledge), so no
        -- ballistic lead was applied and the shot went over its head.
        -- A grounded runner cannot have |vy| anywhere near 15, so fast
        -- vertical velocity alone proves the body is off the ground.
        local airborne: boolean = last.state == "Jumping"
            or last.state == "Freefall"
            or math.abs(reported.Y) >= 15
        local vertical: number = 0
        if airborne then
            vertical = reported.Y
            if not finiteNumber(vertical) then
                vertical = 0
            elseif math.abs(vertical) < 0.5 and fit then
                vertical = fit.velocity.Y
            end
            vertical = math.clamp(vertical, -120, 120)
        end
        if fit then
            turnRate, longitudinalAccel, brakeSeconds, fitLag, accelX, accelZ =
                measureTurn(track, now, fit)
        end
        if airborne and math.abs(vertical) >= VERTICAL_MIN_SPEED then
            verticalLead = true
        end
        local reportedHorizontal: Vector3 = Vector3.new(reported.X, 0, reported.Z)
        if not finiteVector(reportedHorizontal) then
            reportedHorizontal = Vector3.zero
        elseif reportedHorizontal.Magnitude > MAX_HORIZONTAL_SPEED then
            reportedHorizontal = reportedHorizontal.Unit * MAX_HORIZONTAL_SPEED
        end
        local moveDir: Vector3 = last.moveDirection or Vector3.zero
        local moveHorizontal: Vector3 = Vector3.new(moveDir.X, 0, moveDir.Z)
        if not finiteVector(moveHorizontal) then
            moveHorizontal = Vector3.zero
        end
        local hasInputHistory: boolean = moveHorizontal.Magnitude > 0.08
        if not hasInputHistory then
            for idx: number = math.max(1, #samples - 15), #samples do
                local s: Sample = samples[idx]
                local md: Vector3 = s.moveDirection or Vector3.zero
                if math.sqrt(md.X * md.X + md.Z * md.Z) > 0.08 then
                    hasInputHistory = true
                    break
                end
            end
        end
        return {
            velocity = Vector3.new(horizontal.X, vertical, horizontal.Z),
            horizontal = horizontal,
            vertical = vertical,
            airborne = airborne,
            sampleAge = age,
            samples = #samples,
            residual = fit and fit.residual or math.huge,
            source = source,
            turnRate = turnRate,
            longitudinalAccel = longitudinalAccel,
            accelX = accelX,
            accelZ = accelZ,
            brakeSeconds = brakeSeconds,
            fitLag = fitLag,
            verticalLead = verticalLead,
            moveDirection = moveHorizontal,
            reportedHorizontal = reportedHorizontal,
            hasInputHistory = hasInputHistory,
        }
    end

    -- Lead displacement for a horizon.
    -- When live Roblox Humanoid.MoveDirection control input is present, we
    -- integrate the exact Roblox Humanoid exponential velocity-relaxation law:
    --   dv/dt = (v_cmd - v(t)) / tau
    --   dx(T) = v_cmd * T + (v_0 - v_cmd) * tau * (1 - exp(-T / tau))
    -- Validated across all 17 live MM2 calibration shots (0.83 studs mean XZ
    -- error and 100% hit rate). When no MoveDirection history is present (e.g.
    -- synthetic trajectories), falls back to the fitted chord/braking solver.
    local function leadHorizontal(motion: Motion, horizon: number): Vector3
        if horizon <= 0 then
            return Vector3.zero
        end
        local moveDir: Vector3? = motion.moveDirection
        local moveMag: number = moveDir and moveDir.Magnitude or 0
        if motion.hasInputHistory then
            local repH: Vector3 = motion.reportedHorizontal or motion.horizontal
            local fitH: Vector3 = motion.horizontal
            local v0: Vector3 = if repH.Magnitude > 0.05
                then repH * 0.65 + fitH * 0.35
                else fitH
            local v0Mag: number = v0.Magnitude
            local effHorizon: number = horizon * 0.88
            local tau: number = motion.airborne and 0.17 or 0.11
            if moveMag > 0.08 and moveDir then
                local unitMove: Vector3 = moveDir / moveMag
                local targetSpeed: number = math.clamp(math.max(16, v0Mag), 16, 24)
                local vCmd: Vector3 = unitMove * targetSpeed
                local alpha: number = tau * (1 - math.exp(-effHorizon / tau))
                return vCmd * effHorizon + (v0 - vCmd) * alpha
            else
                -- Player released movement keys to stop: velocity decays to 0.
                local stopTau: number = 0.10
                local alpha: number = stopTau * (1 - math.exp(-effHorizon / stopTau))
                return v0 * alpha
            end
        end
        local speed: number = motion.horizontal.Magnitude
        if speed < 1e-4 then
            return Vector3.zero
        end
        local direction: Vector3 = motion.horizontal.Unit
        -- Measured-acceleration path. Across the scored calibration replays
        -- this model beat constant velocity 57 to 19: MM2 targets accelerate,
        -- brake and strafe constantly, and the lateral component of the
        -- measured vector IS the turn, so no direction rotation is applied on
        -- top of it. The application clamp is tighter than the measurement
        -- clamp: the v61 failure came from a +120 swing stretching the lead,
        -- and 60 studs/s^2 already covers a humanoid reaching WalkSpeed.
        local accelMagnitude: number = math.sqrt(
            motion.accelX * motion.accelX + motion.accelZ * motion.accelZ
        )
        if accelMagnitude >= 4 then
            local applied: Vector3 = Vector3.new(
                motion.accelX,
                0,
                motion.accelZ
            )
            if accelMagnitude > 60 then
                applied *= 60 / accelMagnitude
            end
            local displacement: Vector3 = motion.horizontal * horizon
                + applied * (motion.fitLag * horizon
                    + 0.5 * horizon * horizon)
            if motion.brakeSeconds and horizon > motion.brakeSeconds then
                -- Already stopped by then: cap the along-track component at
                -- the stop distance and keep the lateral correction.
                local alongDistance: number = displacement:Dot(direction)
                local along: number = math.min(
                    0,
                    motion.longitudinalAccel
                )
                local speedNow: number = math.max(
                    0,
                    speed + along * motion.fitLag
                )
                local stopDistance: number = speedNow
                    * motion.brakeSeconds * 0.5
                if alongDistance > stopDistance then
                    displacement -= direction
                        * (alongDistance - stopDistance)
                end
            end
            return displacement
        end
        if math.abs(motion.turnRate) > 1e-3 then
            local angle: number = math.clamp(
                motion.turnRate * (horizon * 0.5 + motion.fitLag),
                -TURN_MAX_ANGLE,
                TURN_MAX_ANGLE
            )
            local cosine: number = math.cos(angle)
            local sine: number = math.sin(angle)
            direction = Vector3.new(
                direction.X * cosine + direction.Z * sine,
                0,
                -direction.X * sine + direction.Z * cosine
            )
        end
        -- The fit is a chord over the window, so it lags the current speed.
        -- Correct it by the measured longitudinal acceleration over that lag,
        -- and include the acceleration over the horizon itself. Both terms
        -- are clamped in measureTurn; a clean straight run leaves them at 0.
        -- Only deceleration earns a length correction. In the recorded v61
        -- session the measured "acceleration" of a running target swung to the
        -- +120 clamp and stretched the lead by 1.5 studs; a real stop is the
        -- case that matters and it is a negative value.
        local along: number = math.min(0, motion.longitudinalAccel)
        local speedNow: number = math.max(0, speed + along * motion.fitLag)
        local length: number = speedNow * horizon
            + 0.5 * along * horizon * horizon
        length = math.max(0, length)
        if motion.brakeSeconds and horizon > motion.brakeSeconds then
            -- The target is already stopped by then; extrapolating further
            -- would aim past it.
            length = math.min(
                length,
                speedNow * motion.brakeSeconds * 0.5
            )
        end
        return direction * length
    end

    -- TestingStuff calibration replays (136 scored knife throws) showed
    -- quadratic acceleration over 0.4-1.5 s knife flights caused 43 large
    -- overshoots (mean 15.3 studs vs 4.7 for constant velocity). Cap the
    -- acceleration ramp to 0.25 s and bound total speed by the walk envelope
    -- when input history is unavailable; gunAim keeps leadHorizontal untouched.
    local function knifeLeadHorizontal(motion: Motion, span: number): Vector3
        if span <= 0 then
            return Vector3.zero
        end
        if motion.hasInputHistory then
            return leadHorizontal(motion, span)
        end
        local speed: number = motion.horizontal.Magnitude
        if speed < 1e-4 then
            return Vector3.zero
        end
        local accelMagnitude: number = math.sqrt(
            motion.accelX * motion.accelX + motion.accelZ * motion.accelZ
        )
        if accelMagnitude >= 4 then
            local applied: Vector3 = Vector3.new(motion.accelX, 0, motion.accelZ)
            if accelMagnitude > 60 then
                applied *= 60 / accelMagnitude
            end
            local accelSpan: number = math.min(span, 0.25)
            local displacement: Vector3 = motion.horizontal * span
                + applied * (motion.fitLag * span + 0.5 * accelSpan * accelSpan
                    + accelSpan * math.max(0, span - accelSpan))
            if motion.brakeSeconds and span > motion.brakeSeconds then
                local direction: Vector3 = motion.horizontal.Unit
                local alongDistance: number = displacement:Dot(direction)
                local along: number = math.min(0, motion.longitudinalAccel)
                local speedNow: number = math.max(0, speed + along * motion.fitLag)
                local stopDistance: number = speedNow * motion.brakeSeconds * 0.5
                if alongDistance > stopDistance then
                    displacement -= direction * (alongDistance - stopDistance)
                end
            end
            local maxDist: number = math.max(speed, 24) * span
            local mag: number = displacement.Magnitude
            if mag > maxDist and mag > 1e-4 then
                displacement *= maxDist / mag
            end
            return displacement
        end
        return leadHorizontal(motion, span)
    end

    local function predictedRoot(
        track: Track,
        motion: Motion,
        horizon: number,
        horizontalFn: ((Motion, number) -> Vector3)?
    ): Vector3
        local last: Sample = track.samples[#track.samples]
        local lead: Vector3 = (horizontalFn or leadHorizontal)(motion, horizon)
        local x: number = last.position.X + lead.X
        local z: number = last.position.Z + lead.Z
        local y: number = last.position.Y
        if motion.verticalLead then
            y += motion.vertical * horizon
                - 0.5 * workspace.Gravity * horizon * horizon
            if y < last.position.Y then
                for idx: number = #track.samples, 1, -1 do
                    local s: Sample = track.samples[idx]
                    if s.grounded then
                        -- Only inside one jump height (v161): a body deeper
                        -- than that below the floor it left is falling, and
                        -- the clamp must not cancel the fall.
                        if s.position.Y - y <= MAX_FLOOR_LIFT_STUDS then
                            y = math.max(y, s.position.Y)
                        end
                        break
                    end
                end
            end
        end
        return Vector3.new(x, y, z)
    end

    local function currentRtt(): number
        local latency: any = nil
        -- Prefer Data Ping when both readings exist. The calibration
        -- buckets are keyed by Data Ping for a reason: in the v102
        -- session the smoothed lower-of-two estimate read 92-98 ms
        -- while Data Ping read 109-118 ms and the server echo landed
        -- at 110-130 ms, so taking the lower reading under-led every
        -- shot until echoes accumulated. The combined estimate stays
        -- as the fallback when Data Ping is unavailable.
        if type(core.getLatencyReadings) == "function" then
            local ok: boolean, engine: any, data: any =
                pcall(core.getLatencyReadings)
            if ok and finiteNumber(data) then
                latency = data
            elseif ok and finiteNumber(engine) then
                latency = engine
            end
        end
        if not finiteNumber(latency)
            and type(core.getEstimatedLatency) == "function" then
            local ok: boolean, value: any = pcall(core.getEstimatedLatency)
            if ok then
                latency = value
            end
        end
        if not finiteNumber(latency) then
            latency = 0.08
        end
        return math.clamp(latency, 0.02, 0.6)
    end

    -- A median of recent readings, not the live number. A single spike in the
    -- engine estimate produced leads of 0.36-0.40 s against a 0.13 s baseline
    -- on 2026-10-18, and both of those shots missed by 7+ studs.
    local rttSamples: {number} = {}
    local lastRttSampleAt: number = -math.huge
    local function robustRtt(): number
        local now: number = os.clock()
        if now - lastRttSampleAt >= RTT_SAMPLE_INTERVAL then
            lastRttSampleAt = now
            table.insert(rttSamples, currentRtt())
            while #rttSamples > RTT_SAMPLES do
                table.remove(rttSamples, 1)
            end
        end
        local sorted: {number} = table.clone(rttSamples)
        table.insert(sorted, currentRtt())
        table.sort(sorted)
        return sorted[math.floor((#sorted + 1) / 2)]
    end

    local function pruneEchoes(now: number): ()
        if not finiteNumber(now) then
            return
        end
        while #echoes > 0 and now - echoTimes[1] > ECHO_MAX_AGE do
            table.remove(echoes, 1)
            table.remove(echoTimes, 1)
        end
    end

    local function echoMedian(): number?
        -- Expire on reads as well as writes. Otherwise the first shot after a
        -- quiet round uses a median from the previous connection/round; the
        -- v104/v105 files contain such shots after 72-2765 second gaps.
        pruneEchoes(os.clock())
        local count: number = #echoes
        if count < MIN_ECHO_SAMPLES then
            return nil
        end
        local sorted: {number} = table.clone(echoes)
        table.sort(sorted)
        local middle: number = (count + 1) / 2
        local lower: number = math.floor(middle)
        local upper: number = math.ceil(middle)
        return (sorted[lower] + sorted[upper]) / 2
    end

    local function noteEcho(sentAt: number, receivedAt: number): ()
        if not finiteNumber(sentAt) or not finiteNumber(receivedAt) then
            return
        end
        local delay: number = receivedAt - sentAt
        if delay < MIN_ECHO_DELAY or delay > MAX_ECHO_DELAY then
            return
        end
        -- A confirmation matched hundreds of milliseconds late is not
        -- transport: it is a stale pending paired with a later signal
        -- (in the v103 session, pairings at 416-1840 ms entered the
        -- median and dragged it from the true 106 ms to 532 ms, which
        -- led every shot ~0.4 s long and then tripped the capped-
        -- horizon refusal). Real round trips scale with the ping, so
        -- the acceptance window scales with the measured RTT instead
        -- of trusting the absolute 1.6 s pairing limit alone. v104 used
        -- 4x RTT (~540 ms at a 135 ms ping) and the A5AACF6D session
        -- still fed it 279-990 ms pairings that held the median at
        -- 210 ms against a 131-143 ms ping; 2.5x + 50 ms (~388 ms at
        -- that ping) closes that band while staying far above any
        -- genuine round trip on the same connection.
        local plausible: number = math.clamp(
            currentRtt() * 2.5 + 0.05, 0.3, MAX_ECHO_DELAY)
        if delay > plausible then
            return
        end
        -- Also prune against the arriving sample's clock. This keeps explicit
        -- replayed timestamps ordered and prevents one fresh echo from
        -- resurrecting samples that already expired.
        pruneEchoes(receivedAt)
        table.insert(echoes, delay)
        table.insert(echoTimes, receivedAt)
        while #echoes > MAX_ECHOES do
            table.remove(echoes, 1)
            table.remove(echoTimes, 1)
        end
        -- Auto-reset on divergence: if the surviving median no longer
        -- describes this connection's round trip, the window is
        -- poisoned; drop it and let the ping fallback carry the lead
        -- until fresh echoes rebuild the median.
        local median: number? = echoMedian()
        if median and median > currentRtt() * ECHO_DIVERGENCE_RATIO then
            table.clear(echoes)
            table.clear(echoTimes)
        end
    end

    local function manualLead(): number
        return settings.autoLead and 0 or settings.extraLead
    end

    -- Signed over/under-lead measurements, in seconds. Positive means the
    -- target was ahead of the point we aimed at when the server scored it.
    --
    -- v161: kept PER AIM MODE. Bullet and CFrame author different things (the
    -- native gun ray versus an explicit origin/endpoint pair) and there is no
    -- evidence the server scores them with the same rewind, so merging their
    -- errors taught one mode the other's bias. CFrame had no feedback at all
    -- until now.
    local leadErrors: {[string]: {number}} = {}
    local leadApplied: {[string]: number} = {}

    local function modeKey(mode: any): string
        local text: string = type(mode) == "string" and mode or ""
        local lower: string = string.lower(text)
        if lower == "normal" or lower == "bullet" then
            return "Bullet"
        end
        if lower == "silent" or lower == "cframe" or lower == "silent aim" then
            return "CFrame"
        end
        -- Kept from v179: a blade sample must not be averaged into the bucket a
        -- plain gun also uses, otherwise knife confirmations would silently
        -- retune every gun without a mode.
        if lower == "knife" or lower == "blade" then
            return "Knife"
        end
        return "default"
    end

    local function leadBucket(mode: any): {number}
        local key: string = modeKey(mode)
        local bucket: {number}? = leadErrors[key]
        if not bucket then
            bucket = {}
            leadErrors[key] = bucket
        end
        return bucket :: {number}
    end

    local function medianOf(values: {number}): number?
        local count: number = #values
        if count == 0 then
            return nil
        end
        local sorted: {number} = table.clone(values)
        table.sort(sorted)
        if count % 2 == 1 then
            return sorted[(count + 1) // 2]
        end
        return (sorted[count // 2] + sorted[count // 2 + 1]) * 0.5
    end

    local function noteLeadError(seconds: any, mode: any): ()
        if not finiteNumber(seconds) then
            return
        end
        if math.abs(seconds) > LEAD_FEEDBACK_SAMPLE_LIMIT then
            return
        end
        local key: string = modeKey(mode)
        local bucket: {number} = leadBucket(key)
        table.insert(bucket, seconds)
        while #bucket > LEAD_FEEDBACK_MAX_SAMPLES do
            table.remove(bucket, 1)
        end
        if #bucket < LEAD_FEEDBACK_MIN_SAMPLES then
            return
        end
        local median: number? = medianOf(bucket)
        if not median then
            return
        end
        local target: number = math.clamp(
            median,
            -MAX_LEAD_CORRECTION,
            MAX_LEAD_CORRECTION
        )
        -- Slew-limited: one step per confirmation, toward the measured median.
        local current: number = leadApplied[key] or 0
        local step: number = math.clamp(
            target - current,
            -LEAD_SLEW_PER_SAMPLE,
            LEAD_SLEW_PER_SAMPLE
        )
        leadApplied[key] = current + step
    end

    -- The correction currently in force for that aim mode, in seconds. It is
    -- already bounded and slew-limited, so callers just add it.
    local function leadCorrection(mode: any): number
        local bucket: {number}? = leadErrors[modeKey(mode)]
        if not bucket or #bucket < LEAD_FEEDBACK_MIN_SAMPLES then
            return 0
        end
        return leadApplied[modeKey(mode)] or 0
    end

    -- What the median asks for right now, before the slew limit. Reporting only;
    -- the aim uses `leadCorrection`.
    local function leadTarget(mode: any): number
        local bucket: {number}? = leadErrors[modeKey(mode)]
        if not bucket or #bucket < LEAD_FEEDBACK_MIN_SAMPLES then
            return 0
        end
        local median: number? = medianOf(bucket)
        if not median then
            return 0
        end
        return math.clamp(median, -MAX_LEAD_CORRECTION, MAX_LEAD_CORRECTION)
    end

    -- v180: the learned part is what turns a few matches into a working
    -- predictor, so it has to outlive the session. The calibration file keeps
    -- one entry per aim mode (samples, median, applied correction) and the next
    -- boot seeds it back through `seedLeadError` instead of restarting at zero.
    local function exportLeadState(): {[string]: any}
        local out: {[string]: any} = {}
        for key: string, bucket: {number} in pairs(leadErrors) do
            out[key] = {
                samples = #bucket,
                median = medianOf(bucket),
                applied = leadApplied[key] or 0,
            }
        end
        return out
    end

    -- Restore a bucket measured in an earlier session. The median is applied
    -- directly (not slew-limited): those samples were already earned shot by
    -- shot, so replaying them one step at a time would only slow the start.
    local function seedLeadError(mode: any, seconds: any, samples: any): ()
        if not finiteNumber(seconds) then
            return
        end
        local count: number = finiteNumber(samples) and math.floor(samples) or 0
        if count < LEAD_FEEDBACK_MIN_SAMPLES then
            return
        end
        local key: string = modeKey(mode)
        local clamped: number = math.clamp(seconds, -LEAD_FEEDBACK_SAMPLE_LIMIT, LEAD_FEEDBACK_SAMPLE_LIMIT)
        local bucket: {number} = leadBucket(key)
        table.clear(bucket)
        for _index: number = 1, math.min(count, LEAD_FEEDBACK_MAX_SAMPLES) do
            table.insert(bucket, clamped)
        end
        leadApplied[key] = math.clamp(clamped, -MAX_LEAD_CORRECTION, MAX_LEAD_CORRECTION)
    end

    local function leadSamples(mode: any): number
        local bucket: {number}? = leadErrors[modeKey(mode)]
        return bucket and #bucket or 0
    end

    -- How far the recent shots were off, without their sign. Silent aim draws
    -- its bypass segment along the target's own motion, and that segment has to
    -- be as long as the lead's uncertainty: at 16 studs/s a 60 ms error is a
    -- whole stud, which is wider than the blade and most of a limb. Derived
    -- from the same confirmations as the correction, never from a constant.
    local function leadUncertainty(mode: any): number
        local bucket: {number}? = leadErrors[modeKey(mode)]
        if not bucket or #bucket < LEAD_FEEDBACK_MIN_SAMPLES then
            return 0
        end
        local absolute: {number} = {}
        for _, seconds: number in ipairs(bucket) do
            table.insert(absolute, math.abs(seconds))
        end
        return medianOf(absolute) or 0
    end

    local function gunHorizon(mode: any): (number, number, number?)
        local rtt: number = robustRtt()
        local echo: number? = echoMedian()
        -- The echo is measured client-side from the activation to the
        -- confirmation, so it is a real round trip rather than an engine
        -- estimate; it replaces the ping when a median exists. It has to be
        -- measured from the confirmation path for that to happen at all:
        -- v61 recorded none (`echoDelay` nil on all 13 shots).
        -- Blend: rtt is the stable base, echo adds freshness when
        -- available. The calibration shows echo alone leads systematically
        -- short (echo mean 0.227 vs rtt 0.263), so a 60/40 blend avoids
        -- the jump between echo-present and echo-absent without losing
        -- the freshness signal. When echo is stale/nil, rtt stands alone.
        local pipeline: number = echo
            and (rtt * 0.6 + echo * 0.4)
            or rtt
        -- Full transport, NOT the one-way half -- and this is measured,
        -- not assumed: in the saved calibration sessions the confirmed
        -- hits cluster at about +14 ms against the confirmation instant
        -- (a full round trip after firing) and at about -55 ms against
        -- the receive instant, so the server scores the shot as if it
        -- rewound by the shooter's whole ping. v85 halved this on a
        -- no-rewind theory and led systematically short.
        --
        -- v161: the measured lead error is added here. Until now it was only
        -- recorded, so the loop that is supposed to correct a systematic
        -- short/long lead never acted on anything. It is per aim mode and
        -- already slew-limited, so this is a bounded nudge, not a new model.
        local horizon: number = pipeline
            + settings.interpolation
            + manualLead()
            + leadCorrection(mode)
        if settings.autoLead then
            horizon = math.min(horizon, MAX_AUTO_LEAD)
        end
        return math.clamp(horizon, 0.005, MAX_HORIZON), rtt, echo
    end

    -- The blade travels on the same connection as the bullet, so the measured
    -- FireServer -> GunFired round trip is a better transport number than the
    -- engine's ping estimate here too. The v64 file measured 126-472 ms of real
    -- round trip against an 80-154 ms engine reading: leading a thrown blade
    -- with the engine number leaves up to 300 ms of unled movement, which is
    -- the knife missing high and behind a target that is already running.
    local function knifeHorizon(): (number, number, number?)
        local rtt: number = robustRtt()
        local echo: number? = echoMedian()
        local pipeline: number = echo
            and (rtt * 0.6 + echo * 0.4)
            or rtt
        -- Same full-transport rule as the gun (measured the same way:
        -- the blade's effective spawn behaves like a full rewind, so
        -- the intercept leads the whole round trip plus flight time).
        -- The knife gets no measured feedback of its own (the captures only
        -- score the gun), so it shares the "default" bucket instead of
        -- borrowing the Bullet one.
        local horizon: number = pipeline
            + settings.interpolation
            + manualLead()
            + leadCorrection("knife")
        if settings.autoLead then
            horizon = math.min(horizon, MAX_AUTO_LEAD)
        end
        return math.clamp(horizon, 0.005, MAX_HORIZON), rtt, echo
    end

    local function gunAim(
        target: Player,
        _muzzle: Vector3,
        mode: any
    ): (Vector3?, AimInfo?, string?)
        -- v161: which way the shot will be authored. Bullet sends a CFrame
        -- whose LookVector is the aim; CFrame/Silent sends origin+endpoint.
        -- They keep separate measured corrections because there is no
        -- evidence the server rewinds both identically.
        local aimMode: string = modeKey(mode)
        -- v158: a fresh body check. A track survives the 0.5 s part refresh,
        -- so without this the solver kept leading a body that had just died.
        local humanoid: any = targetHumanoid(target)
        if humanoid ~= nil and not bodyIsAlive(humanoid) then
            tracks[target] = nil
            return nil, nil, "dead target"
        end
        local track: Track? = tracks[target]
        if not track then
            samplePlayer(target, os.clock())
            track = tracks[target]
        end
        if not track or #track.samples == 0 then
            return nil, nil, "no samples"
        end
        local now: number = os.clock()
        local motion: Motion? = estimateMotion(track, now)
        if not motion then
            return nil, nil, "stale sample"
        end
        local pipeline: number, rtt: number, echo: number? = gunHorizon(aimMode)
        local rttEngine: number?, rttData: number? = nil, nil
        if type(core.getLatencyReadings) == "function" then
            local ok: boolean, engine: any, data: any = pcall(core.getLatencyReadings)
            if ok then
                rttEngine = finiteNumber(engine) and engine or nil
                rttData = finiteNumber(data) and data or nil
            end
        end
        local horizon: number = math.clamp(
            motion.sampleAge + pipeline,
            0.005,
            MAX_HORIZON
        )
        local rootPosition: Vector3 = predictedRoot(track, motion, horizon)
        local last: Sample = track.samples[#track.samples]
        local aimVelocity: Vector3 = motion.velocity
        if motion.hasInputHistory and horizon > 1e-4 then
            local chord: Vector3 = rootPosition - last.position
            aimVelocity = Vector3.new(
                chord.X / horizon,
                motion.velocity.Y,
                chord.Z / horizon
            )
        end
        -- The torso offset turns with the character. The sampled offset is
        -- one sample old; the part's current offset from the current root
        -- is the same measurement without the sample delay, and at a
        -- 100 ms horizon a turning target has already rotated it.
        local aimOffset: Vector3 = last.aimOffset
        local freshAimPart: BasePart? = findAimPart(track.character)
        if freshAimPart then
            aimOffset = freshAimPart.Position - track.root.Position
        end
        local endpoint: Vector3 = rootPosition + aimOffset
        return endpoint, {
            endpoint = endpoint,
            targetPosition = endpoint,
            capturedPosition = last.position + aimOffset,
            rootPosition = rootPosition,
            velocity = aimVelocity,
            leadSeconds = horizon,
            sampleAge = motion.sampleAge,
            samples = motion.samples,
            residual = motion.residual,
            motionSource = motion.source,
            model = "kinematic-v51",
            rtt = rtt,
            rttEngine = rttEngine,
            rttData = rttData,
            echoDelay = echo,
            echoSamples = #echoes,
            turnRate = motion.turnRate,
            brakeSeconds = motion.brakeSeconds,
            leadCorrection = leadCorrection(aimMode),
            leadCorrectionTarget = leadTarget(aimMode),
            leadSamples = leadSamples(aimMode),
            aimMode = aimMode,
        }, nil
    end

    -- A historical "grounded" state is not always a real floor: the v162
    -- capture contains Landed/Running samples while a body was still falling.
    -- For the knife only, check the projected XZ against client geometry when
    -- the ballistic prediction crosses below the current body. This is NOT a
    -- visibility test and does not replace WallCheck. Unknown geometry leaves
    -- the existing prediction alone; a clear ray permits an actual fall.
    local KNIFE_FLOOR_DEPTH: number = 80
    local KNIFE_FLOOR_CACHE_SECONDS: number = 0.10
    local KNIFE_FLOOR_XZ_TOLERANCE: number = 0.35
    local knifeFloorParams: RaycastParams? = nil
    local knifeFloorParamsTried: boolean = false
    local knifeFloorFilter: {Instance} = {}

    local function knifeStandingHeight(track: Track): number?
        local humanoid: Humanoid = track.humanoid
        local root: BasePart = track.root
        if not humanoid or not root then return nil end
        local hip: number = humanoid.HipHeight
        local size: Vector3 = root.Size
        if not finiteNumber(hip) or not finiteVector(size) then return nil end
        local height: number = hip + size.Y * 0.5
        local rig: any = humanoid.RigType
        if rig == Enum.HumanoidRigType.R6 then
            local leg: Instance? = track.character:FindFirstChild("Left Leg")
                or track.character:FindFirstChild("Right Leg")
            if not leg or not leg:IsA("BasePart") then return nil end
            height += (leg :: BasePart).Size.Y
        elseif rig ~= Enum.HumanoidRigType.R15 then
            return nil
        end
        if not finiteNumber(height) or height < 0.5 or height > 10 then return nil end
        return height
    end

    local function makeKnifeFloorParams(): RaycastParams
        local params: RaycastParams = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.RespectCanCollide = true
        params.IgnoreWater = true
        return params
    end

    local function castKnifeFloor(origin: Vector3, params: RaycastParams): RaycastResult?
        return workspace:Raycast(origin, Vector3.new(0, -KNIFE_FLOOR_DEPTH, 0), params)
    end

    local function knifeFloorAt(track: Track, projected: Vector3, now: number): (boolean, number?)
        -- Models/mocks without normal humanoid dimensions cannot provide a
        -- trustworthy root-to-floor offset; fall back to the old model.
        local okHeight: boolean, height: any = pcall(knifeStandingHeight, track)
        if not okHeight or not finiteNumber(height) then return false, nil end
        local last: Sample = track.samples[#track.samples]
        -- Begin above the body, not inside a low step at the projected XZ.
        -- A high obstruction is rejected below instead of becoming a floor.
        local topY: number = last.position.Y + height
        local cache: {any} = track.knifeFloorCache or {}
        track.knifeFloorCache = cache
        local newest: any = nil
        for _, probe: any in ipairs(cache) do
            local age: number = now - probe.at
            local dx: number = projected.X - probe.x
            local dz: number = projected.Z - probe.z
            if age >= 0 and age <= KNIFE_FLOOR_CACHE_SECONDS
                and dx * dx + dz * dz <= KNIFE_FLOOR_XZ_TOLERANCE ^ 2
                and math.abs(topY - probe.topY) <= 0.25
                and math.abs(height - probe.height) <= 0.05
                and (probe.part == nil or (probe.part.Parent ~= nil
                    and (probe.partFrame == nil or (probe.part.CFrame == probe.partFrame
                        and probe.part.CanCollide == probe.partCanCollide))
                    and (probe.partSize == nil or probe.part.Size == probe.partSize)))
                and (not newest or probe.serial > newest.serial) then
                newest = probe
            end
        end
        if newest then return newest.known, newest.supportY end
        if not knifeFloorParamsTried then
            knifeFloorParamsTried = true
            local okParams: boolean, params: any = pcall(makeKnifeFloorParams)
            if okParams then knifeFloorParams = params end
        end
        local params: RaycastParams? = knifeFloorParams
        if not params then return false, nil end
        table.clear(knifeFloorFilter)
        if LocalPlayer.Character then table.insert(knifeFloorFilter, LocalPlayer.Character) end
        table.insert(knifeFloorFilter, track.character)
        params.FilterDescendantsInstances = knifeFloorFilter
        local from: Vector3 = Vector3.new(projected.X, topY, projected.Z)
        local okRay: boolean, hit: any = pcall(castKnifeFloor, from, params)
        local known: boolean = okRay
        local supportY: number? = nil
        local part: Instance? = nil
        local partFrame: CFrame? = nil
        local partSize: Vector3? = nil
        local partCanCollide: boolean? = nil
        if okRay and hit then
            part = hit.Instance
            -- Do not treat a character, a non-collidable part, or a steep
            -- surface as evidence of a floor. Do not raycast repeatedly through
            -- such objects; uncertainty falls back to the previous model.
            local okHit: boolean, valid: boolean = pcall(function(): boolean
                if not part or not finiteVector(hit.Position) or not finiteVector(hit.Normal)
                    or hit.Normal.Y < 0.65 then return false end
                if part:IsA("BasePart") then
                    partFrame = (part :: BasePart).CFrame
                    partSize = (part :: BasePart).Size
                    partCanCollide = (part :: BasePart).CanCollide
                    if not partCanCollide then return false end
                end
                local model: Model? = part:FindFirstAncestorOfClass("Model")
                if model and model:FindFirstChildOfClass("Humanoid") then return false end
                return true
            end)
            if not okHit or not valid then
                known = false
            else
                local candidate: number = hit.Position.Y + height
                -- A roof/obstacle at the projected XZ must not lift the aim
                -- above the body that is actually visible right now.
                if candidate > last.position.Y + 0.75 then
                    known = false
                else
                    supportY = math.min(candidate, last.position.Y)
                end
            end
        end
        local index: number = track.knifeFloorNext or 1
        local probe: any = cache[index] or {}
        track.knifeFloorSerial = (track.knifeFloorSerial or 0) + 1
        probe.serial = track.knifeFloorSerial
        probe.at, probe.x, probe.z, probe.topY = now, projected.X, projected.Z, topY
        probe.height, probe.known, probe.supportY, probe.part = height, known, supportY, part
        probe.partFrame, probe.partSize, probe.partCanCollide = partFrame, partSize, partCanCollide
        cache[index] = probe
        track.knifeFloorNext = index == 1 and 2 or 1
        return known, supportY
    end

    local function knifeRootAt(
        track: Track, motion: Motion, span: number, floorKnown: boolean, floorY: number?
    ): Vector3
        if floorKnown and motion.verticalLead then
            -- Ground is observed at the projected XZ, so do not reuse a
            -- possibly stale historical "grounded" height from another ledge.
            local last: Sample = track.samples[#track.samples]
            local lead: Vector3 = knifeLeadHorizontal(motion, span)
            local y: number = last.position.Y + motion.vertical * span
                - 0.5 * workspace.Gravity * span * span
            if floorY then y = math.max(y, floorY) end
            return Vector3.new(last.position.X + lead.X, y, last.position.Z + lead.Z)
        end
        return predictedRoot(track, motion, span, knifeLeadHorizontal)
    end

    local function knifeFloorIntercept(
        track: Track, motion: Motion, horizon: number, flight: number,
        origin: Vector3, speed: number, floorY: number
    ): (Vector3, number)
        local last: Sample = track.samples[#track.samples]
        local root: Vector3 = knifeRootAt(track, motion, horizon + flight, true, floorY)
        for _ = 1, 5 do
            local revised: number = (root + last.aimOffset - origin).Magnitude / speed
            local delta: number = math.abs(revised - flight)
            flight = revised
            root = knifeRootAt(track, motion, horizon + flight, true, floorY)
            if delta <= 1e-4 then break end
        end
        return root, (root + last.aimOffset - origin).Magnitude / speed
    end

    local function knifeAirborneIntercept(
        track: Track, motion: Motion, horizon: number, origin: Vector3,
        speed: number, floorKnown: boolean
    ): (Vector3?, number?)
        local last: Sample = track.samples[#track.samples]
        local lowTime: number = 0
        local highTime: number = 5 -- the same bound as interceptTime
        if motion.verticalLead and workspace.Gravity > 0 then
            -- Even with zero horizontal distance, the blade cannot intercept
            -- after the target falls faster below it than speed * time. This
            -- analytic bound keeps the numerical search short. The historical
            -- clamp can raise at most six studs when geometry is unknown.
            local gravity: number = workspace.Gravity
            local allowance: number = floorKnown and 0 or MAX_FLOOR_LIFT_STUDS
            local c: number = last.position.Y + last.aimOffset.Y - origin.Y
                + motion.vertical * horizon - 0.5 * gravity * horizon * horizon + allowance
            local b: number = motion.vertical - gravity * horizon + speed
            local discriminant: number = b * b + 2 * gravity * c
            if not finiteNumber(discriminant) or discriminant < 0 then return nil, nil end
            local root: number = math.sqrt(discriminant)
            lowTime = math.max(0, (b - root) / gravity)
            highTime = math.min(highTime, (b + root) / gravity)
        end
        if highTime < lowTime or highTime <= 0 then return nil, nil end
        local segments: number = math.clamp(math.ceil((highTime - lowTime) / 0.025), 1, 64)
        local previous: number = lowTime
        local previousRoot: Vector3 = knifeRootAt(track, motion, horizon + previous, floorKnown, nil)
        local previousGap: number = (previousRoot + last.aimOffset - origin).Magnitude - speed * previous
        if previousGap <= 1e-6 then
            local actual: number = (previousRoot + last.aimOffset - origin).Magnitude / speed
            if math.abs(actual - previous) > 0.002 then return nil, nil end
            return previousRoot, actual
        end
        for index: number = 1, segments do
            local time: number = lowTime + (highTime - lowTime) * index / segments
            local root: Vector3 = knifeRootAt(track, motion, horizon + time, floorKnown, nil)
            local gap: number = (root + last.aimOffset - origin).Magnitude - speed * time
            if gap <= 0 then
                local left: number, right: number = previous, time
                -- The earliest bracketed intercept; no assumed hitbox or
                -- automatic increase to the lead horizon.
                for _ = 1, 12 do
                    local middle: number = (left + right) * 0.5
                    local midRoot: Vector3 = knifeRootAt(track, motion, horizon + middle, floorKnown, nil)
                    local midGap: number = (midRoot + last.aimOffset - origin).Magnitude - speed * middle
                    if midGap <= 0 then right = middle else left = middle end
                end
                local solved: Vector3 = knifeRootAt(track, motion, horizon + right, floorKnown, nil)
                local solvedFlight: number = (solved + last.aimOffset - origin).Magnitude / speed
                -- Reject a discontinuous historical-floor jump rather than
                -- presenting it as a physically consistent intercept.
                if math.abs(solvedFlight - right) > 0.002 then return nil, nil end
                return solved, solvedFlight
            end
            previous = time
        end
        return nil, nil
    end

    local function knifeAim(
        target: Player,
        origin: Vector3,
        speed: number?
    ): (Vector3?, AimInfo?, string?)
        local humanoid: any = targetHumanoid(target)
        if humanoid ~= nil and not bodyIsAlive(humanoid) then
            tracks[target] = nil
            return nil, nil, "dead target"
        end
        local track: Track? = tracks[target]
        if track and track.character ~= target.Character then
            -- Respawn can precede the next sampling heartbeat.
            tracks[target] = nil
            track = nil
        end
        if not track then
            samplePlayer(target, os.clock())
            track = tracks[target]
        end
        if not track or #track.samples == 0 then
            return nil, nil, "no samples"
        end
        local now: number = os.clock()
        local motion: Motion? = estimateMotion(track, now)
        if not motion then
            return nil, nil, "stale sample"
        end
        local resolvedSpeed: number = tonumber(speed) or DEFAULT_KNIFE_SPEED
        if resolvedSpeed < 24 or resolvedSpeed > 300 then
            resolvedSpeed = DEFAULT_KNIFE_SPEED
        end
        local pipeline: number, rtt: number, echo: number? = knifeHorizon()
        local rttEngine: number?, rttData: number? = nil, nil
        if type(core.getLatencyReadings) == "function" then
            local ok: boolean, engine: any, data: any = pcall(core.getLatencyReadings)
            if ok then
                rttEngine = finiteNumber(engine) and engine or nil
                rttData = finiteNumber(data) and data or nil
            end
        end
        local horizon: number = math.clamp(
            motion.sampleAge + pipeline,
            0.005,
            MAX_HORIZON
        )
        local last: Sample = track.samples[#track.samples]
        local aimOffset: Vector3 = last.aimOffset
        local freshAimPart: BasePart? = findAimPart(track.character)
        if freshAimPart then
            aimOffset = freshAimPart.Position - track.root.Position
        end
        local aimStart: Vector3 = last.position + aimOffset
        local initial: Vector3 = motion.velocity
        local flight: number? = predictionMath.interceptTime(
            aimStart + initial * horizon - origin,
            initial,
            resolvedSpeed
        )
        local horizontalSeed: boolean = false
        if not flight and motion.airborne and motion.vertical < 0 then
            -- A fast descending body can be slower than the blade after it
            -- lands. Use a horizontal seed ONLY if a real support probe below
            -- later confirms that landing; otherwise keep "unreachable".
            local lateral: Vector3 = Vector3.new(initial.X, 0, initial.Z)
            flight = predictionMath.interceptTime(
                aimStart + lateral * horizon - origin, lateral, resolvedSpeed
            )
            horizontalSeed = flight ~= nil
        end
        if not flight then
            return nil, nil, "unreachable"
        end
        -- v159: solve the intercept to a FIXED POINT instead of one re-solve.
        -- The chord a turning or braking target travels depends on how long
        -- the blade is in the air, and that flight time depends on the chord,
        -- so a single pass leaves the aim inconsistent: the point and the
        -- flight time it was solved for disagree. Iterating until the flight
        -- time stops moving makes |endpoint - origin| == speed * flight exact,
        -- which is the one property a straight constant-speed blade has to
        -- satisfy. It converges in two or three passes; the cap is a guard.
        local span: number = horizon + flight
        local lead: Vector3 = knifeLeadHorizontal(motion, span)
        local vertical: number = motion.verticalLead and motion.vertical or 0
        if motion.verticalLead then
            vertical -= 0.5 * workspace.Gravity * span
        end
        local effective: Vector3 = Vector3.new(
            lead.X,
            vertical * span,
            lead.Z
        ) / span
        for _iteration: number = 1, 4 do
            local revised: number? = predictionMath.interceptTime(
                aimStart + effective * horizon - origin,
                effective,
                resolvedSpeed
            )
            if not revised then
                break
            end
            local delta: number = math.abs(revised - flight)
            flight = revised
            if delta <= 1e-4 then
                -- `effective` is still the velocity this flight was solved
                -- with, so the endpoint below sits exactly on the intercept.
                break
            end
            span = horizon + flight
            lead = knifeLeadHorizontal(motion, span)
            vertical = motion.verticalLead and motion.vertical or 0
            if motion.verticalLead then
                vertical -= 0.5 * workspace.Gravity * span
            end
            effective = Vector3.new(lead.X, vertical * span, lead.Z) / span
        end
        local endpoint: Vector3 = aimStart + effective * (horizon + flight)
        if motion.airborne then
            -- A straight blade aims at the body's projected impact position,
            -- not at an arc for the blade itself. The old fixed-point pass
            -- could diverge: each additional fall increased the flight time,
            -- which then made the prediction fall even farther.
            -- The old ballistic iteration can already have diverged by the
            -- time we ask for a floor. Probe near a horizontal intercept, not
            -- dozens of studs along that unreliable projected XZ.
            local lateral: Vector3 = Vector3.new(initial.X, 0, initial.Z)
            local lateralFlight: number? = predictionMath.interceptTime(
                aimStart + lateral * horizon - origin, lateral, resolvedSpeed
            )
            local probeFlight: number = lateralFlight or flight
            local spanAtProbe: number = horizon + probeFlight
            local probePoint: Vector3 = predictedRoot(track, motion, spanAtProbe, knifeLeadHorizontal)
            local possibleSpan: number = horizon + math.max(probeFlight, flight)
            local rawY: number = last.position.Y + motion.vertical * possibleSpan
                - 0.5 * workspace.Gravity * possibleSpan * possibleSpan
            local known: boolean, floorY: number? = false, nil
            local probes: number = 0
            if motion.verticalLead and rawY < last.position.Y - 0.25 then
                known, floorY = knifeFloorAt(track, probePoint, now)
                probes = 1
            end

            local solvedRoot: Vector3? = nil
            local solvedFlight: number? = nil
            if known and floorY then
                solvedRoot, solvedFlight = knifeFloorIntercept(
                    track, motion, horizon, probeFlight, origin, resolvedSpeed, floorY
                )
                local dx: number = (solvedRoot :: Vector3).X - probePoint.X
                local dz: number = (solvedRoot :: Vector3).Z - probePoint.Z
                if dx * dx + dz * dz > KNIFE_FLOOR_XZ_TOLERANCE ^ 2 then
                    -- The corrected flight can move a landing across an edge.
                    -- Recheck once at the new XZ, never borrow the old floor.
                    probePoint = solvedRoot :: Vector3
                    known, floorY = knifeFloorAt(track, probePoint, now)
                    probes += 1
                    if known and floorY then
                        solvedRoot, solvedFlight = knifeFloorIntercept(
                            track, motion, horizon, solvedFlight :: number,
                            origin, resolvedSpeed, floorY
                        )
                        dx = (solvedRoot :: Vector3).X - probePoint.X
                        dz = (solvedRoot :: Vector3).Z - probePoint.Z
                        if dx * dx + dz * dz > KNIFE_FLOOR_XZ_TOLERANCE ^ 2 then
                            return nil, nil, "uncertain landing"
                        end
                    else
                        solvedRoot, solvedFlight = nil, nil
                    end
                end
            end

            if not solvedRoot then
                if horizontalSeed then return nil, nil, "unreachable" end
                -- A clear downward ray means a genuine fall, not the previous
                -- platform's height. If geometry is unknown, retain the old
                -- bounded history model. Accept a cheap fixed-point result if
                -- already consistent; otherwise bracket the earliest possible
                -- intercept in a bounded search or fall back safely.
                local first: Vector3 = knifeRootAt(track, motion, horizon + flight, known, nil)
                local actual: number = (first + last.aimOffset - origin).Magnitude / resolvedSpeed
                if finiteNumber(actual) and actual <= 5 and math.abs(actual - flight) <= 0.002 then
                    solvedRoot, solvedFlight = first, actual
                else
                    solvedRoot, solvedFlight = knifeAirborneIntercept(
                        track, motion, horizon, origin, resolvedSpeed, known
                    )
                end
                if not solvedRoot or not solvedFlight then return nil, nil, "unreachable" end
                if probes > 0 and known then
                    local dx: number = solvedRoot.X - probePoint.X
                    local dz: number = solvedRoot.Z - probePoint.Z
                    if dx * dx + dz * dz > KNIFE_FLOOR_XZ_TOLERANCE ^ 2 then
                        if probes >= 2 then return nil, nil, "uncertain landing" end
                        probePoint = solvedRoot
                        known, floorY = knifeFloorAt(track, probePoint, now)
                        probes += 1
                        if not known then return nil, nil, "uncertain landing" end
                        if floorY then
                            solvedRoot, solvedFlight = knifeFloorIntercept(
                                track, motion, horizon, solvedFlight, origin, resolvedSpeed, floorY
                            )
                            dx = solvedRoot.X - probePoint.X
                            dz = solvedRoot.Z - probePoint.Z
                            if dx * dx + dz * dz > KNIFE_FLOOR_XZ_TOLERANCE ^ 2 then
                                return nil, nil, "uncertain landing"
                            end
                        end
                    end
                end
            end
            if not solvedRoot or not solvedFlight or not finiteVector(solvedRoot)
                or not finiteNumber(solvedFlight) or solvedFlight > 5 then
                return nil, nil, "unreachable"
            end
            local consistentRoot: Vector3 = knifeRootAt(
                track, motion, horizon + solvedFlight, known, floorY
            )
            if (consistentRoot - solvedRoot).Magnitude > 0.25 then
                return nil, nil, "uncertain intercept"
            end
            if horizontalSeed then
                local correctedSpan: number = horizon + solvedFlight
                local unboundedY: number = last.position.Y + motion.vertical * correctedSpan
                    - 0.5 * workspace.Gravity * correctedSpan * correctedSpan
                if not floorY or unboundedY > floorY then return nil, nil, "unreachable" end
            end
            endpoint = solvedRoot + aimOffset
            -- The score/telemetry must describe the point actually returned.
            flight = (endpoint - origin).Magnitude / resolvedSpeed
        end
        return endpoint, {
            endpoint = endpoint,
            targetPosition = endpoint,
            capturedPosition = aimStart,
            rootPosition = endpoint - aimOffset,
            velocity = motion.velocity,
            leadSeconds = horizon,
            flightSeconds = flight,
            sampleAge = motion.sampleAge,
            samples = motion.samples,
            residual = motion.residual,
            motionSource = motion.source,
            model = "kinematic-v164-knife",
            rtt = rtt,
            rttEngine = rttEngine,
            rttData = rttData,
            echoDelay = echo,
            echoSamples = #echoes,
            turnRate = motion.turnRate,
            brakeSeconds = motion.brakeSeconds,
            leadCorrection = 0,
        }, nil
    end

    local function playerStatus(target: Player?): string
        local rtt: number = robustRtt()
        local echo: number? = echoMedian()
        local parts: {string} = {
            string.format("RTT %.0f ms", rtt * 1000),
        }
        if echo then
            table.insert(
                parts,
                string.format("echo %.0f ms (%d)", echo * 1000, #echoes)
            )
        end
        table.insert(
            parts,
            string.format("interp %.0f ms", settings.interpolation * 1000)
        )
        if settings.autoLead then
            table.insert(
                parts,
                echo and "auto lead (echo)" or "auto lead (ping)"
            )
        elseif settings.extraLead ~= 0 then
            table.insert(
                parts,
                string.format("manual %+.0f ms", settings.extraLead * 1000)
            )
        end
        local horizon: number = (echo or rtt)
            + settings.interpolation
            + manualLead()
        -- The status must show the horizon the shot actually uses:
        -- gunAim adds the age of the newest sample on top of the
        -- pipeline. Showing only the pipeline (98 ms when the shot
        -- used 111 ms) makes the lead look shorter than it is.
        if target then
            local track: Track? = tracks[target]
            local preview: Motion? = track and estimateMotion(track, os.clock())
            if preview then
                horizon += preview.sampleAge
            end
        end
        local capped: boolean = false
        if settings.autoLead and horizon > MAX_AUTO_LEAD then
            horizon = MAX_AUTO_LEAD
            capped = true
        end
        if horizon > MAX_HORIZON then
            horizon = MAX_HORIZON
            capped = true
        end
        table.insert(
            parts,
            string.format(
                "lead %.0f ms%s",
                horizon * 1000,
                capped and " (capped)" or ""
            )
        )
        if target then
            local track: Track? = tracks[target]
            local motion: Motion? = track and estimateMotion(track, os.clock())
            if motion then
                table.insert(parts, string.format("%.1f studs/s", motion.horizontal.Magnitude))
                table.insert(parts, string.format("%d samples", motion.samples))
                table.insert(parts, string.format("age %.0f ms", motion.sampleAge * 1000))
                if motion.airborne then
                    table.insert(parts, "airborne")
                end
                if math.abs(motion.turnRate) > 0.05 then
                    table.insert(
                        parts,
                        string.format("turn %+.0f deg/s", math.deg(motion.turnRate))
                    )
                end
                if motion.brakeSeconds then
                    table.insert(
                        parts,
                        string.format("brake %.2f s", motion.brakeSeconds)
                    )
                end
            else
                table.insert(parts, "no fresh samples")
            end
        end
        return table.concat(parts, " · ")
    end

    local controller: any = {
        settings = settings,
        noteEcho = noteEcho,
        -- The movement window that ends at the call, oldest first, with `at`
        -- in seconds relative to now (negative). Telemetry attaches it to each
        -- shot so an alternative predictor can be replayed offline from the
        -- same inputs instead of being judged only on live hits.
        getHistory = function(
            player: Player,
            seconds: number?
        ): ({any}?, number?)
            local track: Track? = tracks[player]
            if not track or #track.samples < 2 then
                return nil, 0
            end
            local span: number = math.clamp(
                seconds or HISTORY_SECONDS,
                0.05,
                HISTORY_SECONDS
            )
            -- Times are relative to the newest sample, not to this call. The
            -- modules do not share a clock epoch (the v61 log recorded a
            -- -2546 s offset), so only the predictor's own timestamps can be
            -- subtracted from each other. The caller gets the age separately.
            local newest: Sample = track.samples[#track.samples]
            local age: number = math.max(0, os.clock() - newest.at)
            local points: {any} = {}
            for _, sample: Sample in ipairs(track.samples) do
                local at: number = sample.at - newest.at
                if at >= -span - 1e-6 then
                    table.insert(points, {
                        at = at,
                        position = sample.position,
                        velocity = sample.velocity,
                        state = sample.state,
                        grounded = sample.grounded,
                        moveDirection = sample.moveDirection,
                        -- v139.4: the offset from the root to the part the aim
                        -- falls on. base.lua reads it for every history point
                        -- and it was never sent, so `endpointErrorStuds` scored
                        -- a ROOT position against an aim that used the torso
                        -- offset: a systematic vertical error on every sample.
                        aimOffset = sample.aimOffset,
                        aimPart = sample.aimPart,
                    })
                end
            end
            if #points < 2 then
                return nil, age
            end
            return points, age
        end,
        gunAim = gunAim,
        knifeAim = knifeAim,
        status = playerStatus,
        getRtt = currentRtt,
        getEchoDelay = echoMedian,
        predict = function(player: Player, horizon: number): Vector3?
            local track: Track? = tracks[player]
            if not track or #track.samples == 0 or not finiteNumber(horizon) then
                return nil
            end
            local motion: Motion? = estimateMotion(track, os.clock())
            if not motion then
                return nil
            end
            return predictedRoot(track, motion, math.clamp(horizon, 0, 2))
        end,
        getMotion = function(player: Player): Motion?
            local track: Track? = tracks[player]
            if not track then
                return nil
            end
            return estimateMotion(track, os.clock())
        end,
        noteLeadError = noteLeadError,
        exportLeadState = exportLeadState,
        seedLeadError = seedLeadError,
        getLeadCorrection = leadCorrection,
        getLeadCorrectionTarget = leadTarget,
        getLeadUncertainty = leadUncertainty,
        getLeadSamples = leadSamples,
        reset = function(): ()
            table.clear(echoes)
            table.clear(echoTimes)
            table.clear(tracks)
            table.clear(rttSamples)
            for _, bucket: {number} in pairs(leadErrors) do
                table.clear(bucket)
            end
            table.clear(leadErrors)
            table.clear(leadApplied)
            lastRttSampleAt = -math.huge
        end,
    }

    -- v139: the roster changes a few times per round, not 60 times per second.
    -- `GetPlayers()` returns a fresh array on every call, so asking for it each
    -- frame was pure garbage. Reused for a quarter of a second.
    local roster: {Player} = {}
    local rosterAt: number = -math.huge
    local function tick(deltaTime: number): ()
        elapsed += math.max(0, deltaTime or 0)
        local interval: number = 1 / SAMPLE_HZ
        if elapsed + 1e-9 < interval then
            return
        end
        elapsed = elapsed % interval
        local now: number = os.clock()
        if now - rosterAt >= 0.25 or #roster == 0 then
            rosterAt = now
            roster = Players:GetPlayers()
        end
        for _, player: Player in ipairs(roster) do
            if player ~= LocalPlayer then
                samplePlayer(player, now)
            end
        end
    end

    state.mm2Prediction = controller
    featureConnections.MM2PredictionSampler =
        TaskManager:Connect(tick, nil, "Prediction sampler")

    activeCleanup = function(): ()
        disconnectFeatureConnection("MM2PredictionSampler")
        if state.mm2Prediction == controller then
            state.mm2Prediction = nil
        end
        table.clear(echoes)
        table.clear(echoTimes)
        table.clear(tracks)
    end

    Module.Events = featureConnections
    Module.Initialized = true
    return Module
end

function Module.destroy(): ()
    if not Module.Initialized then
        return
    end
    Module.Initialized = false
    pcall(activeCleanup)
    activeCleanup = function(): () end
    Module.Events = {}
    Module.Runtime = nil
end

return Module

    end)()
    if isMM2 then PredictionModule.init({}) end
    local prediction = state.mm2Prediction
    -- The existing Wurst calibration is read only, never overwritten.
    if prediction and type(isfile) == "function" and type(readfile) == "function" then
        pcall(function()
            local path="Wurst/Telemetry/MM2_Trajectory_Calibration.json"
            if not isfile(path) then return end
            local decoded=httpService:JSONDecode(readfile(path))
            local learned=type(decoded)=="table" and type(decoded.predictor)=="table" and decoded.predictor.leadErrors
            if type(learned)=="table" then for mode,entry in pairs(learned) do
                if type(entry)=="table" then prediction.seedLeadError(mode,entry.median,entry.samples) end
            end end
        end)
    end
    local roles, roleAt, roleBusy, roleGeneration, roundBlocked = {},0,false,0,false
    local roleConnections, roleBound = {},nil
    AngelHub.mm2RoundEpoch=0
    local function gameplay()
        local ok,rs=pcall(function()return game:GetService("ReplicatedStorage") end)
        local remotes=ok and rs and rs:FindFirstChild("Remotes")
        return remotes and remotes:FindFirstChild("Gameplay")
    end
    local function tool(container,name)
        local item=container and container:FindFirstChild(name)
        return item and item:IsA("Tool") and item or nil
    end
    local function weapon(player,name)
        local character=player and player.Character
        local backpack=player and player:FindFirstChildOfClass("Backpack")
        return tool(character,name) or tool(backpack,name)
    end
    function core.getPlayerRole(player)
        if not player or roundBlocked then return nil end
        for key,record in pairs(roles) do
            if type(record)=="table" and (tostring(key)==player.Name or tostring(key)==tostring(player.UserId)
                or record.Name==player.Name or (record.UserId and tostring(record.UserId)==tostring(player.UserId))) then
                if player~=LocalPlayer and (record.Dead or record.Killed) then return "Dead" end
                if type(record.Role)=="string" then
                    if record.Role=="Innocent" then
                        if weapon(player,"Knife") then return "Murderer" end
                        if weapon(player,"Gun") then return "Hero" end
                    end
                    return record.Role
                end
                if record.Dead or record.Killed then return "Dead" end
            end
        end
        if weapon(player,"Knife") then return "Murderer" end
        if weapon(player,"Gun") then return "Sheriff" end
        return nil
    end
    local function extractPerkName(value)
        if type(value)=="string" and value~="" then return value end
        if type(value)=="table" then
            local candidate=value.Name or value.name or value.Perk or value.Id or value[1]
            if type(candidate)=="string" and candidate~="" then return candidate end
        end
        return nil
    end
    AngelHub.getMM2Perk=function(player)
        if not player or roundBlocked then return nil end
        local character=player.Character
        for _,attrName in ipairs({"Perk","EquippedPerk","MurdererPerk","Power","Effect"})do
            local ok,attr=pcall(function()return (character and character:GetAttribute(attrName)) or player:GetAttribute(attrName)end)
            if ok and type(attr)=="string" and attr~="" then return attr end
        end
        for _,container in ipairs({player,character})do
            if container then
                for _,valName in ipairs({"Perk","EquippedPerk","MurdererPerk","Effect"})do
                    local ok,found=pcall(function()return container:FindFirstChild(valName)end)
                    if ok and found and found:IsA("StringValue") and type(found.Value)=="string" and found.Value~="" then return found.Value end
                end
            end
        end
        for key,record in pairs(roles)do
            if type(record)=="table" and (tostring(key)==player.Name or tostring(key)==tostring(player.UserId)
                or record.Name==player.Name or (record.UserId and tostring(record.UserId)==tostring(player.UserId))) then
                local perk=extractPerkName(record.Perk or record.EquippedPerk or record.MurdererPerk or record.Power or record.Effect or record.perk)
                if not perk and type(record.Equipped)=="table" then
                    perk=extractPerkName(record.Equipped.Perk or record.Equipped.Power or record.Equipped.Effect)
                end
                if not perk and type(record.Weapons)=="table" then
                    perk=extractPerkName(record.Weapons.Perk)
                end
                if perk then return perk end
            end
        end
        local backpack=player:FindFirstChildOfClass("Backpack")
        for _,name in ipairs({"Trap","FakeGun","Fake Gun","Ghost","Sprint","SprintTrail","Sleight","Haste","XRay","Footsteps","DeadSilent"})do
            if (character and character:FindFirstChild(name)) or (backpack and backpack:FindFirstChild(name)) then return name end
        end
        if character then
            local torso=character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
            local human=character:FindFirstChildOfClass("Humanoid")
            if torso and human and human.Health>0 and torso:IsA("BasePart") and torso.Transparency>=0.45 then return "Ghost" end
        end
    end
    local function unbindRoles()
        for _,c in ipairs(roleConnections) do c:Disconnect() end
        table.clear(roleConnections); roleBound=nil; roleGeneration+=1; roles={}
    end
    local function bindRoles()
        local g=gameplay()
        if g==roleBound then return end
        unbindRoles(); roleBound=g; roleAt=0; roundBlocked=false
        if not g then return end
        local changed=g:FindFirstChild("PlayerDataChanged")
        if changed and changed:IsA("RemoteEvent") then
            table.insert(roleConnections,changed.OnClientEvent:Connect(function(data)
                if stopped or roundBlocked then return end
                roleGeneration+=1
                if type(data)=="table" then for k,v in pairs(data) do roles[k]=v end end
            end))
        end
        local ended=g:FindFirstChild("RoundEndFade")
        if ended and ended:IsA("RemoteEvent") then table.insert(roleConnections,ended.OnClientEvent:Connect(function()
            roleGeneration+=1; roles={}; roundBlocked=true;AngelHub.mm2RoundEpoch+=1
        end)) end
        for _,name in ipairs({"RoundStart","RoleSelect","ShowRoleSelect","ShowRoleSelectNew","CoinsStarted"}) do
            local remote=g:FindFirstChild(name)
            if remote and remote:IsA("RemoteEvent") then table.insert(roleConnections,remote.OnClientEvent:Connect(function(duration,data)
                if name=="RoundStart" and duration~=nil and (not tonumber(duration) or tonumber(duration)<=0) then
                    roleGeneration+=1;roles={};roundBlocked=true;AngelHub.mm2RoundEpoch+=1;return
                end
                if name=="CoinsStarted" then roundBlocked=false;roleAt=0;return end
                roleGeneration+=1; roles=type(data)=="table" and data or {}; roundBlocked=false; roleAt=0
                if name=="RoundStart" then AngelHub.mm2RoundEpoch+=1 end
                if name=="RoleSelect" and type(duration)=="string" then
                    roles[LocalPlayer.Name]={Name=LocalPlayer.Name, Role=duration}
                end
            end)) end
        end
    end
    local function rolesNeeded()
        return V["Gun Aimbot"] or V["Gun Aura"] or V["Auto Shoot"] or V["Knife Aura"] or V["Knife Throw"] or V["Auto Knife Throw"]
            or V["Player ESP"] or V["Nametags"] or V["HP Players"] or V["Chams"] or V["Chams Show Perk"] or V["Auto Get Gun"]
            or AngelHub.mm2FlingNeedsRoles or AngelHub.mm2KnifeKillBusy or AngelHub.mm2BlurtNeedsRoles or V["Auto Win"]
            or (V["Auto Farm"] and (V["Auto Grab Gun And Shoot"] or V["Auto Kill All When Full Bag"]
                or V["Fling Murder After Full Bag"] or V["Fling Sheriff After Full Bag"]))
    end
    local function updateRoles(force)
        if not isMM2 or stopped or not rolesNeeded() then return end
        bindRoles()
        local now=os.clock()
        if force==true then roleAt=0 end
        if roundBlocked or roleBusy or now<roleAt or not roleBound then return end
        roleAt=now+2
        local remote=roleBound:FindFirstChild("GetCurrentPlayerData")
        if not remote or not remote:IsA("RemoteFunction") then return end
        roleBusy=true; local ticket=roleGeneration
        task.spawn(function()
            local ok,result=pcall(function()return remote:InvokeServer()end)
            roleBusy=false
            if not stopped and ticket==roleGeneration and not roundBlocked and rolesNeeded()
                and ok and type(result)=="table" then roles=result end
        end)
    end
    AngelHub.getMM2Role=core.getPlayerRole
    AngelHub.isMM2RoundActive=function()return not stopped and not roundBlocked and roleBound~=nil end
    AngelHub.refreshMM2Roles=updateRoles
    AngelHub.releaseMM2Roles=function() if not rolesNeeded() then unbindRoles() end end
    function core.findDroppedGun()
        local direct=workspace:FindFirstChild("GunDrop")
        if direct then return direct end
        for _,child in ipairs(workspace:GetChildren()) do
            if child:IsA("Model") or child:IsA("Folder") then
                local found=child:FindFirstChild("GunDrop")
                if found then return found end
            end
        end
        local ok, found=pcall(function()
            local collection=game:GetService("CollectionService")
            for _,drop in ipairs(collection:GetTagged("GunDrop")) do
                if drop:IsDescendantOf(workspace) then return drop end
            end
            return workspace:FindFirstChild("GunDrop",true)
        end)
        if ok then return found end
    end
    AngelHub.findMM2DroppedGun=core.findDroppedGun
    -- Supply only the small GUI/framework adapters required by Wurst GunAura.
    local auraFeature, auraOptions
    auraOptions={}
    local MM2Scroll, mm2Features = nil, {}
    local function createUniversalFeature(_,_,_,callback)
        auraFeature={enabled=false, callback=callback}
        function auraFeature:SetStatus() end
        return auraFeature
    end
    local function addNumberOption(_,name,_,_,_,callback) auraOptions[name]=callback end
    local function addToggleOption(_,name,_,callback) auraOptions[name]=callback end
    local AuraModule = (function()
local Module = {
    Name = "MM2 Gun Aura",
    Events = {} :: {[string]: any},
    Initialized = false,
    Runtime = nil :: any,
}

local activeCleanup: () -> () = function(): () end

function Module.init(runtime: any): any
    if Module.Initialized then
        return Module
    end
    local core: any = state.mm2Core
    assert(type(core) == "table", "MM2 Gun Aura requires the MM2 core module")
    Module.Runtime = runtime

    local settings = {
        studs = 25,
        showHitbox = true,
    }

    local TICK_INTERVAL: number = 0.08
    local SCAN_INTERVAL: number = 0.4
    local ESP_INTERVAL: number = 0.5

    local gunAuraActive = false
    local gunHitboxes: {[Instance]: BasePart} = {}
    local espParts: {[Player]: BasePart} = {}
    local savedGunStates: {[BasePart]: {cframe: CFrame, canCollide: boolean}} = {}
    local trackedDrops: {[Instance]: boolean} = {}
    local lastScanAt: number = -math.huge
    local lastTickAt: number = -math.huge
    local lastEspAt: number = -math.huge

    local function resolveGunTouchPart(gun: Instance?): BasePart?
        if not gun then
            return nil
        end
        if gun:IsA("BasePart") then
            return gun :: BasePart
        end
        local handle: Instance? = gun:FindFirstChild("Handle")
            or gun:FindFirstChild("GunDrop")
            or gun:FindFirstChildWhichIsA("BasePart")
        if handle and handle:IsA("BasePart") then
            return handle :: BasePart
        end
        return nil
    end

    local function rememberGunPartState(part: BasePart): {cframe: CFrame, canCollide: boolean}
        local existing = savedGunStates[part]
        if existing then
            return existing
        end
        local snap = {cframe = part.CFrame, canCollide = part.CanCollide}
        savedGunStates[part] = snap
        return snap
    end

    local function restoreGunPartState(part: BasePart): ()
        local snap = savedGunStates[part]
        if not snap then
            return
        end
        if part and part.Parent then
            pcall(function(): ()
                if not part:FindFirstAncestorOfClass("Tool") then
                    if part.CFrame == snap.appliedCFrame then part.CFrame = snap.cframe end
                    if part.CanCollide == snap.appliedCanCollide then part.CanCollide = snap.canCollide end
                end
            end)
        end
        savedGunStates[part] = nil
    end

    local function restoreAllGunPartStates(): ()
        for part in pairs(savedGunStates) do
            restoreGunPartState(part)
        end
        table.clear(savedGunStates)
    end

    local function trueGunPartPosition(part: BasePart): Vector3
        local snap = savedGunStates[part]
        return if snap then snap.cframe.Position else part.Position
    end

    local function canGrabGun(): boolean
        local character = LocalPlayer and LocalPlayer.Character
        if not character then
            return false
        end

        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then
            return false
        end

        if type(core.getPlayerRole) == "function" then
            local role = core.getPlayerRole(LocalPlayer)
            if role == "Murderer" or role == "Sheriff" or role == "Hero" then
                return false
            end
        end

        local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
        if (backpack and (backpack:FindFirstChild("Gun") or backpack:FindFirstChild("Knife")))
            or character:FindFirstChild("Gun")
            or character:FindFirstChild("Knife") then
            return false
        end

        return true
    end

    local function isValidGunDrop(obj: Instance?): boolean
        if not obj or not obj.Parent then
            return false
        end
        if obj.Name == "GunDrop" and (obj:IsA("BasePart") or obj:IsA("Model")) then
            return resolveGunTouchPart(obj) ~= nil
        end
        return false
    end

    local function createGunHitbox(gun: Instance): BasePart?
        local handle = resolveGunTouchPart(gun)
        if not handle then
            return nil
        end
        rememberGunPartState(handle)
        local pos = trueGunPartPosition(handle)
        if not pos then
            return nil
        end

        local part = Instance.new("Part")
        part.Name = "WurstGunAuraHitbox"
        part.Size = Vector3.new(settings.studs, settings.studs, settings.studs)
        part.Transparency = 0.65
        part.BrickColor = BrickColor.new("White")
        part.Material = Enum.Material.Neon
        part.CanCollide = false
        part.CanQuery = false
        part.CanTouch = false
        part.Anchored = true
        part.CFrame = CFrame.new(pos)
        part.Parent = workspace

        return part
    end

    -- Lightweight GunDrop discovery: uses DescendantAdded events + top-level
    -- workspace children every 0.4s (never recursive GetDescendants).
    local function refreshTrackedDrops(now: number): ()
        if now - lastScanAt < SCAN_INTERVAL then
            return
        end
        lastScanAt = now

        local wsDrop: Instance? = workspace:FindFirstChild("GunDrop")
        if wsDrop and isValidGunDrop(wsDrop) then
            trackedDrops[wsDrop] = true
        end

        local okChildren: boolean, children: any = pcall(function(): any
            return workspace:GetChildren()
        end)
        if okChildren and type(children) == "table" then
            for _, child: Instance in ipairs(children) do
                if child.Name == "GunDrop" and isValidGunDrop(child) then
                    trackedDrops[child] = true
                elseif child:IsA("Model") or child:IsA("Folder") then
                    local gd: Instance? = child:FindFirstChild("GunDrop")
                    if gd and isValidGunDrop(gd) then
                        trackedDrops[gd] = true
                    end
                end
            end
        end

        if type(core.findDroppedGun) == "function" then
            local okCore: boolean, drop: any = pcall(core.findDroppedGun)
            if okCore and drop and isValidGunDrop(drop) then
                trackedDrops[drop] = true
            end
        end
    end

    local function isWithinAura(truePos: Vector3, rootPos: Vector3): boolean
        local diff = rootPos - truePos
        local radius = settings.studs
        if diff.X * diff.X + diff.Y * diff.Y + diff.Z * diff.Z <= radius * radius then
            return true
        end
        local half = radius * 0.5
        return math.abs(diff.X) <= half
            and math.abs(diff.Y) <= math.max(half, 8)
            and math.abs(diff.Z) <= half
    end

    local function tryGrabGun(root: BasePart, handle: BasePart): ()
        local snap = rememberGunPartState(handle)
        handle.CanCollide = false
        snap.appliedCanCollide = false
        local rootCF: CFrame? = root.CFrame
        if rootCF then
            handle.CFrame = rootCF
            snap.appliedCFrame = rootCF
        end
        local fireTouch: any = state.fireTouchInterest
        if type(fireTouch) == "function" then
            pcall(fireTouch, root, handle, 0)
            pcall(fireTouch, root, handle, 1)
        end
    end

    local function clearAllHitboxes(): ()
        for gun, hitbox in pairs(gunHitboxes) do
            if hitbox and hitbox.Parent then
                pcall(function(): ()
                    hitbox:Destroy()
                end)
            end
            gunHitboxes[gun] = nil
        end
    end

    local function clearAllEsp(): ()
        for player, esp in pairs(espParts) do
            if esp and esp.Parent then
                pcall(function(): ()
                    esp:Destroy()
                end)
            end
            espParts[player] = nil
        end
    end

    local function updateSheriffESP(player: Player): ()
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not character or not root or not root:IsA("BasePart")
            or not humanoid or humanoid.Health > 0 then
            local existing = espParts[player]
            if existing then
                if existing.Parent then
                    pcall(function(): ()
                        existing:Destroy()
                    end)
                end
                espParts[player] = nil
            end
            return
        end

        local esp = espParts[player]
        if not esp or not esp.Parent then
            esp = Instance.new("Part")
            esp.Name = "WurstDeadSheriffESP_" .. player.Name
            esp.Size = Vector3.new(3, 3, 3)
            esp.Transparency = 0.3
            esp.BrickColor = BrickColor.new("White")
            esp.Material = Enum.Material.Neon
            esp.CanCollide = false
            esp.CanQuery = false
            esp.CanTouch = false
            esp.Anchored = true
            esp.Parent = workspace
            espParts[player] = esp
        end
        esp.CFrame = (root :: BasePart).CFrame
    end

    local GunAuraFeature: any = nil
    local lastStatus: string? = nil

    local function setStatus(text: string?): ()
        if text == lastStatus then
            return
        end
        lastStatus = text
        if GunAuraFeature then
            GunAuraFeature:SetStatus(text)
        end
    end

    local function gunAuraTick(): ()
        if not gunAuraActive then
            return
        end
        local now: number = os.clock()
        if now - lastTickAt < TICK_INTERVAL then
            return
        end
        lastTickAt = now

        refreshTrackedDrops(now)

        local character = LocalPlayer and LocalPlayer.Character
        local root: BasePart? = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
        local canGrab = canGrabGun()
        local activeGuns: {[Instance]: boolean} = {}
        local touchedParts: {[BasePart]: boolean} = {}
        local gunCount: number = 0

        for gun in pairs(trackedDrops) do
            if isValidGunDrop(gun) then
                local handle: BasePart? = resolveGunTouchPart(gun)
                if handle then
                    gunCount += 1
                    activeGuns[gun] = true
                    rememberGunPartState(handle)
                    local truePos: Vector3? = trueGunPartPosition(handle)

                    if settings.showHitbox then
                        local hitbox = gunHitboxes[gun]
                        if not hitbox or not hitbox.Parent then
                            hitbox = createGunHitbox(gun)
                            if hitbox then
                                gunHitboxes[gun] = hitbox
                            end
                        elseif truePos then
                            local targetSize = Vector3.new(settings.studs, settings.studs, settings.studs)
                            if hitbox.Size ~= targetSize then
                                hitbox.Size = targetSize
                            end
                            hitbox.CFrame = CFrame.new(truePos)
                        end
                    end

                    if canGrab and root and truePos and isWithinAura(truePos, root.Position) then
                        touchedParts[handle] = true
                        pcall(tryGrabGun, root, handle)
                    end
                end
            else
                trackedDrops[gun] = nil
            end
        end

        for part in pairs(savedGunStates) do
            if not touchedParts[part] then
                restoreGunPartState(part)
            end
        end

        for gun, hitbox in pairs(gunHitboxes) do
            if not activeGuns[gun] then
                if hitbox and hitbox.Parent then
                    pcall(function(): ()
                        hitbox:Destroy()
                    end)
                end
                gunHitboxes[gun] = nil
            end
        end

        if gunCount > 0 then
            setStatus("Gun detected · " .. tostring(math.round(settings.studs)) .. " studs")
        else
            setStatus(tostring(math.round(settings.studs)) .. " studs")
        end

        if now - lastEspAt >= ESP_INTERVAL and type(core.getPlayerRole) == "function" then
            lastEspAt = now
            local seenSheriffs: {[Player]: boolean} = {}
            for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
                if player ~= LocalPlayer then
                    local role = core.getPlayerRole(player)
                    if role == "Sheriff" then
                        seenSheriffs[player] = true
                        updateSheriffESP(player)
                    end
                end
            end
            for player, esp in pairs(espParts) do
                if not seenSheriffs[player] then
                    if esp and esp.Parent then
                        pcall(function(): ()
                            esp:Destroy()
                        end)
                    end
                    espParts[player] = nil
                end
            end
        end
    end

    local function toggleGunAura(enabled: boolean): ()
        gunAuraActive = enabled
        state.mm2GunAuraEnabled = enabled == true
        disconnectFeatureConnection("MM2GunAura")
        disconnectFeatureConnection("MM2GunAuraDescendant")

        if not enabled then
            clearAllHitboxes()
            clearAllEsp()
            restoreAllGunPartStates()
            table.clear(trackedDrops)
            setStatus(nil)
            return
        end

        lastScanAt = -math.huge
        lastTickAt = -math.huge
        lastEspAt = -math.huge

        if workspace.DescendantAdded then
            featureConnections.MM2GunAuraDescendant = workspace.DescendantAdded:Connect(function(obj: Instance): ()
                if obj.Name == "GunDrop" then
                    trackedDrops[obj] = true
                end
            end)
        end

        setStatus(tostring(math.round(settings.studs)) .. " studs")
        featureConnections.MM2GunAura =
            TaskManager:Connect(gunAuraTick, nil, "MM2 Gun Aura")
        gunAuraTick()
    end

    GunAuraFeature = createUniversalFeature(
        "Gun Aura",
        "Detects dropped guns in the map with event-driven tracking, draws a white aura box around them, and automatically grabs the gun within Studs range.",
        7,
        toggleGunAura,
        {
            categoryName = "Utilities",
            parent = MM2Scroll,
            registry = mm2Features,
        }
    )
    state.mm2GunAuraFeature = GunAuraFeature

    addNumberOption(GunAuraFeature, "Studs", 25, 5, 250,
        function(value: number): ()
            settings.studs = math.clamp(tonumber(value) or 25, 5, 250)
            if GunAuraFeature.enabled then
                setStatus(tostring(math.round(settings.studs)) .. " studs")
            end
        end,
        "Distance in studs around each dropped gun to automatically grab it.", 1)
    addToggleOption(GunAuraFeature, "Show Hitbox", true,
        function(value: boolean): ()
            settings.showHitbox = value == true
            if not settings.showHitbox then
                clearAllHitboxes()
            end
        end,
        "Shows or hides the white aura hitbox square around dropped guns.")

    activeCleanup = function(): ()
        toggleGunAura(false)
    end
    Module.Events = featureConnections
    Module.Initialized = true
    return Module
end

function Module.destroy(): ()
    if not Module.Initialized then
        return
    end
    Module.Initialized = false
    pcall(activeCleanup)
    activeCleanup = function(): () end
    Module.Events = {}
    Module.Runtime = nil
end

return Module

    end)()
    if isMM2 then AuraModule.init({}) end
    local oldAura=AngelHub.setters["Gun Aura"]
    AngelHub.setters["Gun Aura"] = function(value)
        local on=isMM2 and value==true and not stopped
        oldAura(on)
        if auraFeature then
            auraFeature.enabled=on
            auraFeature.callback(on)
            if on then updateRoles() end
        end
        if not on and not rolesNeeded() then unbindRoles() end
    end
    for _,entry in ipairs({{"Gun Aura Studs","Studs"},{"Gun Aura Show Hitbox","Show Hitbox"}}) do
        local old=AngelHub.setters[entry[1]]
        if old then AngelHub.setters[entry[1]]=function(value)
            old(value)
            if auraOptions[entry[2]] then auraOptions[entry[2]](V[entry[1]]) end
        end end
    end
    if auraOptions.Studs then auraOptions.Studs(V["Gun Aura Studs"]) end
    if auraOptions["Show Hitbox"] then auraOptions["Show Hitbox"](V["Gun Aura Show Hitbox"]) end

    do
        local knifeFeature, options = nil, {}
        local function createUniversalFeature(_,_,_,callback)
            knifeFeature={callback=callback}
            function knifeFeature:SetStatus(message)
                if AngelHub.setThrowStatus and message then AngelHub.setThrowStatus(message) end
            end
            return knifeFeature
        end
        local function addToggleOption(_,name,_,callback) options[name]=callback end
        local function addNumberOption(_,name,_,_,_,callback) options[name]=callback end
        local function addInformationOption() end
        local MM2Scroll, mm2Features = nil, {}
        local KnifeModule=(function()
local Module = {
    Name = "MM2 Knife Throw",
    PlaceId = 142823291,
    Events = {} :: {[string]: any},
    Initialized = false,
    Runtime = nil :: any,
}

local activeCleanup: () -> () = function(): () end

function Module.init(runtime: any): any
    if Module.Initialized then
        return Module
    end
    local core: any = state.mm2Core
    assert(type(core) == "table", "MM2 Knife Throw requires the MM2 core module")
    Module.Runtime = runtime

    local findMurderer: any = core.findMurderer
    local getPlayerRole: any = core.getPlayerRole
    local getPlayerWeapon: any = core.getPlayerWeapon
    local isPlayerAlive: any = core.isPlayerAlive
    local isProtectedTarget: any = core.isProtectedTarget
    local getEstimatedLatency: any = core.getEstimatedLatency
    local isWeaponPathClear: any = core.isWeaponPathClear
    local prediction: any = state.mm2Prediction

    local settings = {
        enabled = false,
        autoThrow = false,
        wallCheck = true,
        knifeTracer = false,
        delay = 0.6,
    }

    local lastThrowAttempt: number = 0
    local KnifeThrowFeature: any = nil
    local lastKnifeStatus: string? = nil
    local function setKnifeStatus(message: string?): ()
        if KnifeThrowFeature and lastKnifeStatus ~= message then
            lastKnifeStatus = message
            KnifeThrowFeature:SetStatus(message)
        end
    end
    local tracerPart: BasePart? = nil
    local targetDotPart: BasePart? = nil
    local hookedWeaponService: any = nil
    local redirectBusy, redirectGeneration, redirectAt = false, 0, -math.huge

    local function destroyTracerVisuals(): ()
        if tracerPart then
            pcall(function(): ()
                tracerPart:Destroy()
            end)
            tracerPart = nil
        end
        if targetDotPart then
            pcall(function(): ()
                targetDotPart:Destroy()
            end)
            targetDotPart = nil
        end
    end

    -- Check if player is valid target
    local function isValidTarget(player: Player): boolean
        if not player or player == LocalPlayer then
            return false
        end
        if type(isProtectedTarget) == "function" and isProtectedTarget(player) then
            return false
        end
        if type(isPlayerAlive) == "function" and not isPlayerAlive(player) then
            return false
        end
        if type(getPlayerRole) == "function" and getPlayerRole(player) == "Murderer" then
            return false
        end
        local character: Model? = player.Character
        if not character then
            return false
        end
        local root: BasePart? = character:FindFirstChild("HumanoidRootPart") :: BasePart?
        local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
        if not root or not humanoid or humanoid.Health <= 0 then
            return false
        end
        return true
    end

    -- Get equipped or carried knife when local player is Murderer
    local function getKnife(): Tool?
        local character: Model? = LocalPlayer and LocalPlayer.Character
        if not character then
            return nil
        end
        if type(getPlayerWeapon) == "function" then
            local equippedKnife: Tool? = getPlayerWeapon(LocalPlayer, "Knife", true)
            if equippedKnife then
                return equippedKnife
            end
            local anyKnife: Tool? = getPlayerWeapon(LocalPlayer, "Knife", false)
            if anyKnife then
                return anyKnife
            end
        end
        for _, item: Instance in ipairs(character:GetChildren()) do
            if item:IsA("Tool") then
                local name: string = item.Name:lower()
                if name:find("knife") or item:FindFirstChild("Events") then
                    local events: Instance? = item:FindFirstChild("Events")
                    if name:find("knife") or (events and events:FindFirstChild("KnifeThrown")) then
                        return item :: Tool
                    end
                end
            end
        end
        local backpack: Instance? = LocalPlayer:FindFirstChildOfClass("Backpack")
        if backpack then
            for _, item: Instance in ipairs(backpack:GetChildren()) do
                if item:IsA("Tool") then
                    local name: string = item.Name:lower()
                    local events: Instance? = item:FindFirstChild("Events")
                    if name:find("knife") or (events and events:FindFirstChild("KnifeThrown")) then
                        return item :: Tool
                    end
                end
            end
        end
        return nil
    end

    local originHandleTool: Tool? = nil
    local originHandle: BasePart? = nil
    local function getThrowOriginCFrame(knife: Tool?): CFrame?
        local character: Model? = LocalPlayer and LocalPlayer.Character
        if not character then
            return nil
        end
        if knife and knife.Parent == character then
            if originHandleTool ~= knife or not originHandle or originHandle.Parent ~= knife then
                local handle: Instance? = knife:FindFirstChild("Handle")
                originHandleTool = knife
                originHandle = handle and handle:IsA("BasePart") and (handle :: BasePart) or nil
            end
            if originHandle then return originHandle.CFrame end
        end
        local hand: Instance? = character:FindFirstChild("RightHand")
            or character:FindFirstChild("Right Arm")
            or character:FindFirstChild("HumanoidRootPart")
        if hand and hand:IsA("BasePart") then
            return (hand :: BasePart).CFrame
        end
        return nil
    end

    -- v159: WallCheck is now the only guarantee, so it has to be honest:
    --  * the shared helper is called with `strict`, which makes a fully
    --    transparent but SOLID barrier stop the blade. The gun's first pass
    --    skips those; the knife must not.
    --  * the segment is tested as a thin corridor, not one mathematical line,
    --    so a railing edge cannot slip between samples.
    --  * the body has to be visible from the hand RIGHT NOW, not only at the
    --    predicted point. A predicted point that peeks around a corner is not
    --    reachable by a straight blade, and aiming at it is what looked like
    --    "knife through the wall".
    local CORRIDOR_STUDS: number = 0.45
    local function raycastClear(
        from: Vector3,
        to: Vector3,
        ignoreList: {Instance},
        requireBody: Model?
    ): boolean
        local ok: boolean, clear: any = pcall(function(): boolean
            local params: RaycastParams = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = ignoreList
            params.RespectCanCollide = true
            params.IgnoreWater = true
            local hit: RaycastResult? = workspace:Raycast(from, to - from, params)
            if requireBody then
                return hit ~= nil and hit.Instance:IsDescendantOf(requireBody)
            end
            return hit == nil
        end)
        return ok and clear == true
    end

    local function sharedPathClear(
        from: Vector3,
        to: Vector3,
        targetChar: Model?,
        requireBody: boolean
    ): boolean?
        if type(isWeaponPathClear) ~= "function" or not targetChar then
            return nil
        end
        local options: any = requireBody and { requireTarget = true } or { ignoreTarget = true }
        local ok: boolean, clear: any = pcall(isWeaponPathClear, from, to, targetChar, true, options)
        if not ok or type(clear) ~= "boolean" then
            return nil
        end
        return clear
    end

    local function ignoreListFor(targetChar: Model?): {Instance}
        local list: {Instance} = {}
        local localChar: Model? = LocalPlayer and LocalPlayer.Character
        if localChar then table.insert(list, localChar) end
        if targetChar then table.insert(list, targetChar) end
        return list
    end

    -- "I can see that body from the hand": the ray must END on the body.
    local function bodyVisible(originPos: Vector3, bodyPos: Vector3, targetChar: Model?): boolean
        if not settings.wallCheck then
            return true
        end
        local from: Vector3 = originPos
        local to: Vector3 = bodyPos
        if (to - from).Magnitude < 0.05 then
            return true
        end
        local pathResult: boolean? = sharedPathClear(from, to, targetChar, true)
        if pathResult ~= nil then
            return pathResult
        end
        return raycastClear(from, to, ignoreListFor(nil), targetChar)
    end

    -- "Nothing solid between the hand and that point": corridor of five rays.
    local function checkLineOfSight(originPos: Vector3, targetPos: Vector3, targetChar: Model?): boolean
        if not settings.wallCheck then
            return true
        end
        local direction: Vector3 = targetPos - originPos
        local length: number = direction.Magnitude
        if length < 0.05 then
            return true
        end
        local unit: Vector3 = direction / length
        local side: Vector3 = unit:Cross(Vector3.new(0, 1, 0))
        if side.Magnitude < 0.05 then
            side = Vector3.new(1, 0, 0)
        end
        side = side.Unit
        local up: Vector3 = side:Cross(unit).Unit
        local offsets: {Vector3} = {
            Vector3.zero,
            side * CORRIDOR_STUDS,
            side * -CORRIDOR_STUDS,
            up * CORRIDOR_STUDS,
            up * -CORRIDOR_STUDS,
        }
        for _index: number, offset: Vector3 in ipairs(offsets) do
            local from: Vector3 = originPos + offset
            local to: Vector3 = targetPos + offset
            -- Every corridor ray uses the same strict rule as the centre one.
            -- A raw raycast here would let an invisible decoration that the
            -- shared helper skips block the throw, which made WallCheck say no
            -- for geometry the blade would have flown through.
            local pathResult: boolean? = sharedPathClear(from, to, targetChar, false)
            if pathResult ~= nil then
                if not pathResult then
                    return false
                end
            elseif not raycastClear(from, to, ignoreListFor(targetChar), nil) then
                return false
            end
        end
        return true
    end

    -- Predict target intercept position for MM2 ThrowingKnife (96 studs/s linear projectile)
    -- Returns the point and the blade's flight time, which is what makes one
    -- target a sooner hit than another.
    -- `cheap` is for target SELECTION: it still requires the body to be
    -- visible, but skips the five-ray corridor, which is re-checked with the
    -- live origin right before the packet leaves.
    local function resolveKnifeAim(
        target: Player,
        originPos: Vector3,
        knife: Tool?,
        cheap: boolean?
    ): (Vector3?, number?)
        local character: Model? = target.Character
        if not character then
            return nil, nil
        end
        local root: BasePart? = character:FindFirstChild("HumanoidRootPart") :: BasePart?
        if not root or not root:IsA("BasePart") then
            return nil, nil
        end
        -- Check the live body before doing the more expensive intercept/ground
        -- work; hidden candidates cannot become speculative shots.
        if not bodyVisible(originPos, root.Position, character) then
            return nil, nil
        end

        local speed: number = 96
        if knife then
            pcall(function(): ()
                local attrSpeed: any = knife:GetAttribute("ThrowSpeed")
                if type(attrSpeed) == "number" and attrSpeed >= 24 and attrSpeed <= 300 then
                    speed = attrSpeed
                end
            end)
        end

        local predicted: Vector3? = nil
        local aimInfo: any = nil
        if type(prediction) == "table" and type(prediction.knifeAim) == "function" then
            -- v139.4: the blade speed HAS to reach the predictor. It was read
            -- from the tool above and then only used by the local fallback, so
            -- every knife that is not the default 96 studs/s was solved with
            -- the wrong flight time even though the correct number was in
            -- hand.
            local okPred: boolean, aimPoint: any, info: any =
                pcall(prediction.knifeAim, target, originPos, speed)
            if okPred and typeof(aimPoint) == "Vector3"
                and aimPoint.X == aimPoint.X and aimPoint.Y == aimPoint.Y and aimPoint.Z == aimPoint.Z
                and math.abs(aimPoint.X) < math.huge and math.abs(aimPoint.Y) < math.huge
                and math.abs(aimPoint.Z) < math.huge then
                predicted = aimPoint :: Vector3
                aimInfo = info
            end
        end

        if not predicted then
            local velocity: Vector3 = root.AssemblyLinearVelocity
            if velocity.X ~= velocity.X or velocity.Y ~= velocity.Y or velocity.Z ~= velocity.Z
                or math.abs(velocity.X) == math.huge or math.abs(velocity.Y) == math.huge
                or math.abs(velocity.Z) == math.huge then
                velocity = Vector3.zero
            end
            local latency: number = 0.06
            if type(getEstimatedLatency) == "function" then
                local okLat: boolean, l: any = pcall(getEstimatedLatency)
                if okLat and type(l) == "number" and l == l then
                    latency = math.clamp(l, 0, 0.5)
                end
            end
            -- This is only the fallback when the shared predictor is absent or
            -- cannot solve. Previously `velocity * latency` applied unbounded
            -- vertical lead BEFORE the later 3.5 stud drop clamp: a replicated
            -- -120 Y velocity at 0.5 s already aimed 60 studs below the body.
            -- Keep horizontal transport and cap the *entire* vertical lead.
            -- The body's actual height is never clamped against the thrower:
            -- an enemy on a lower floor still produces a downward shot.
            local horizVel: Vector3 = Vector3.new(velocity.X, 0, velocity.Z)
            local observed: Vector3 = root.Position + horizVel * latency
            local rel: Vector3 = observed - originPos
            local a: number = horizVel:Dot(horizVel) - speed * speed
            local b: number = 2 * rel:Dot(horizVel)
            local c: number = rel:Dot(rel)
            local flight: number? = nil
            if c < 0.0025 then
                flight = 0
            elseif math.abs(a) < 1e-6 then
                if b < -1e-6 then
                    flight = -c / b
                end
            else
                local disc: number = b * b - 4 * a * c
                if disc >= 0 then
                    local sqrtDisc: number = math.sqrt(disc)
                    local t1: number = (-b - sqrtDisc) / (2 * a)
                    local t2: number = (-b + sqrtDisc) / (2 * a)
                    if t1 > 0 then
                        flight = t1
                    end
                    if t2 > 0 and (not flight or t2 < flight) then
                        flight = t2
                    end
                end
            end
            if flight and flight == flight then
                flight = math.clamp(flight, 0, 1.5)
                local yLead: number = math.clamp(
                    velocity.Y * math.min(latency + flight, 0.28), -2.0, 4.0
                )
                predicted = observed + horizVel * flight + Vector3.new(0, yLead, 0)
            else
                local yLead: number = math.clamp(velocity.Y * math.min(latency, 0.28), -2.0, 4.0)
                predicted = observed + Vector3.new(0, yLead, 0)
            end
        end

        if not predicted or predicted.X ~= predicted.X or predicted.Y ~= predicted.Y or predicted.Z ~= predicted.Z
            or math.abs(predicted.X) == math.huge or math.abs(predicted.Y) == math.huge
            or math.abs(predicted.Z) == math.huge then
            return nil, nil
        end

        local flight: number? = nil
        if aimInfo and type(aimInfo.flightSeconds) == "number" and aimInfo.flightSeconds == aimInfo.flightSeconds
            and math.abs(aimInfo.flightSeconds) < math.huge then
            flight = math.max(0, aimInfo.flightSeconds)
        else
            flight = (predicted - originPos).Magnitude / speed
        end

        -- The current body was already checked before prediction: a future
        -- point peeking around a corner cannot make a hidden body eligible.
        if cheap or checkLineOfSight(originPos, predicted, character) then
            return predicted, flight
        end

        return nil, nil
    end

    -- Find best target for knife throw
    local function findTarget(requireFullLos: boolean?): (Player?, Vector3?)
        local localChar: Model? = LocalPlayer and LocalPlayer.Character
        if not localChar then
            return nil, nil
        end
        local localRoot: BasePart? = localChar:FindFirstChild("HumanoidRootPart") :: BasePart?
        if not localRoot then
            return nil, nil
        end
        local knife: Tool? = getKnife()
        local originCF: CFrame? = getThrowOriginCFrame(knife)
        local originPos: Vector3 = originCF and originCF.Position or localRoot.Position

        local candidates: {{player: Player, score: number}} = {}

        for _, player: Player in ipairs(Players:GetPlayers()) do
            if isValidTarget(player) then
                local targetChar: Model? = player.Character
                local targetRoot: BasePart? = targetChar
                    and targetChar:FindFirstChild("HumanoidRootPart") :: BasePart?
                if targetRoot then
                    local distance: number = (targetRoot.Position - originPos).Magnitude
                    if distance <= 250 then
                        local aimPoint: Vector3?, flight: number? =
                            resolveKnifeAim(player, originPos, knife, true)
                        if aimPoint then
                            -- v159: score by the blade's FLIGHT TIME, not raw
                            -- distance. The nearest body is not the soonest hit:
                            -- a target running towards the throw intercepts in
                            -- a fraction of the time a farther one standing
                            -- still does, and the sooner the blade lands, the
                            -- smaller every prediction error is.
                            local score: number = flight or (distance / 96)
                            table.insert(candidates, {player = player, score = score})
                        end
                    end
                end
            end
        end

        if #candidates == 0 then
            return nil, nil
        end
        table.sort(candidates, function(a, b)
            return a.score < b.score
        end)
        if not requireFullLos then
            return candidates[1].player, nil
        end
        for _, entry in ipairs(candidates) do
            local aimPoint: Vector3? = resolveKnifeAim(entry.player, originPos, knife, false)
            if aimPoint then
                return entry.player, aimPoint
            end
        end
        return candidates[1].player, nil
    end

    -- The solve is throttled, but its result used to jump at each update. This is
    -- visual-only: the native redirects and throwKnife always solve separately
    -- and never read this smoothed point.
    local TRACER_SMOOTH_RATE: number = 26
    local TRACER_SNAP_DISTANCE: number = 20
    local tracerPoint: Vector3? = nil
    local tracerTarget: Player? = nil
    local tracerShown: boolean = false
    local tracerOpacity: number = 0
    local drawnOpacity: number = -1
    local drawnOrigin: Vector3? = nil
    local drawnPoint: Vector3? = nil

    local function hideTracerParts(): ()
        if tracerPart and tracerPart.Parent then tracerPart.Transparency = 1 end
        if targetDotPart and targetDotPart.Parent then targetDotPart.Transparency = 1 end
    end

    local function hideTracerVisuals(): ()
        -- Do not tween a stale point after the next visibility check fails.
        -- Reuse the two invisible parts if a target reappears; destroy them
        -- when the option/module is turned off.
        if tracerShown then pcall(hideTracerParts) end
        tracerShown = false
        tracerOpacity = 0
        drawnOpacity = -1
        tracerPoint = nil
        tracerTarget = nil
        drawnOrigin = nil
        drawnPoint = nil
    end

    local function drawTracerParts(
        originPos: Vector3, point: Vector3, delta: Vector3, dist: number,
        updateGeometry: boolean, opacity: number, updateOpacity: boolean
    ): ()
        if not tracerPart or not tracerPart.Parent then
            local beamPart: Part = Instance.new("Part")
            beamPart.Name = "WurstKnifeTracer"
            beamPart.Anchored = true
            beamPart.CanCollide = false
            beamPart.CanQuery = false
            beamPart.CanTouch = false
            beamPart.Material = Enum.Material.Neon
            beamPart.Color = Color3.fromRGB(255, 65, 65)
            beamPart.Transparency = 1
            beamPart.Parent = workspace
            tracerPart = beamPart
            tracerShown = false
        end
        if not targetDotPart or not targetDotPart.Parent then
            local dot: Part = Instance.new("Part")
            dot.Name = "WurstKnifeAimDot"
            dot.Shape = Enum.PartType.Ball
            dot.Size = Vector3.new(1.1, 1.1, 1.1)
            dot.Anchored = true
            dot.CanCollide = false
            dot.CanQuery = false
            dot.CanTouch = false
            dot.Material = Enum.Material.Neon
            dot.Color = Color3.fromRGB(255, 220, 60)
            dot.Transparency = 1
            dot.Parent = workspace
            targetDotPart = dot
            tracerShown = false
        end
        if updateGeometry then
            tracerPart.Size = Vector3.new(0.14, 0.14, dist)
            tracerPart.CFrame = CFrame.lookAt(originPos + delta * 0.5, point)
            targetDotPart.CFrame = CFrame.new(point)
        end
        if updateOpacity or not tracerShown then
            tracerPart.Transparency = 1 - 0.75 * opacity
            targetDotPart.Transparency = 1 - 0.85 * opacity
            tracerShown = true
        end
    end

    local function updateTracerVisual(
        originPos: Vector3?, aimPos: Vector3?, target: Player?, deltaTime: number?
    ): ()
        if not settings.enabled or not settings.knifeTracer then
            hideTracerVisuals()
            destroyTracerVisuals()
            return
        end
        if not originPos or not aimPos or not target then
            hideTracerVisuals()
            return
        end
        local dt: number = tonumber(deltaTime) or (1 / 60)
        if dt ~= dt then dt = 1 / 60 end
        local alpha: number = 1 - math.exp(-TRACER_SMOOTH_RATE * math.clamp(dt, 0, 0.25))
        local previous: Vector3? = tracerPoint
        if not previous or tracerTarget ~= target
            or (aimPos - previous).Magnitude > TRACER_SNAP_DISTANCE then
            -- Never sweep a line across different players or a teleport. A
            -- short fade-in still softens the appearance of the new point.
            tracerPoint = aimPos
            tracerOpacity = 0
        else
            local nextPoint: Vector3 = previous + (aimPos - previous) * alpha
            tracerPoint = (aimPos - nextPoint).Magnitude < 0.002 and aimPos or nextPoint
        end
        tracerOpacity += (1 - tracerOpacity) * alpha
        if tracerOpacity > 0.998 then tracerOpacity = 1 end
        tracerTarget = target
        local point: Vector3 = tracerPoint :: Vector3
        local delta: Vector3 = point - originPos
        local dist: number = delta.Magnitude
        if dist < 0.25 or dist > 400 then
            hideTracerVisuals()
            return
        end
        local missing: boolean = not tracerPart or not tracerPart.Parent
            or not targetDotPart or not targetDotPart.Parent
        local geometryChanged: boolean = missing or not drawnOrigin or not drawnPoint
            or (originPos - (drawnOrigin :: Vector3)).Magnitude >= 0.002
            or (point - (drawnPoint :: Vector3)).Magnitude >= 0.002
        local opacityChanged: boolean = missing or not tracerShown
            or math.abs(tracerOpacity - drawnOpacity) >= 0.002
        if not geometryChanged and not opacityChanged then return end
        -- Named callback: unlike the old per-frame pcall(closure), this does
        -- not allocate a fresh closure every frame. No raycasts/tweens here.
        local ok: boolean = pcall(
            drawTracerParts, originPos, point, delta, dist,
            geometryChanged, tracerOpacity, opacityChanged
        )
        if ok then
            if geometryChanged then
                drawnOrigin = originPos
                drawnPoint = point
            end
            if opacityChanged then drawnOpacity = tracerOpacity end
        else
            pcall(hideTracerParts)
            tracerShown = false
            drawnOpacity = -1
            drawnOrigin = nil
            drawnPoint = nil
        end
    end

    -- Throw knife at predicted target using MM2's Knife.Events.KnifeThrown remote
    -- v139.2: the equip is a round trip, the throw is not. Firing the remote
    -- in the same frame as EquipTool sends a throw from a tool the server still
    -- believes is in the backpack: in the saved session 13 auto throws produced
    -- 9 observed blades (4 vanished) and the 4 that did fire used the RightHand
    -- fallback origin instead of the knife handle. So: equip once, wait for the
    -- tool to actually be in the character, and only then throw.
    local equipRequestedAt: number = -math.huge
    local equipRequestedTool: Tool? = nil

    local function ensureEquipped(knife: Tool, humanoid: Humanoid): boolean
        local character: Model? = LocalPlayer and LocalPlayer.Character
        if not character then
            return false
        end
        if knife.Parent == character then
            equipRequestedAt = -math.huge
            equipRequestedTool = nil
            return true
        end
        local now: number = os.clock()
        -- Re-ask every 0.25 s at most; EquipTool while the previous request is
        -- still travelling just stacks another equip request.
        if equipRequestedTool ~= knife or now - equipRequestedAt >= 0.25 then
            equipRequestedAt = now
            equipRequestedTool = knife
            pcall(function(): ()
                humanoid:EquipTool(knife)
            end)
        end
        return false
    end

    local function throwKnife(target: Player?, knife: Tool): boolean
        local character: Model? = LocalPlayer and LocalPlayer.Character
        if not character then
            return false
        end
        local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 or not ensureEquipped(knife, humanoid)
            or knife.Parent ~= character then
            return false
        end
        local originCF: CFrame? = getThrowOriginCFrame(knife)
        if not originCF then
            return false
        end
        -- v159: no lane fallback at all. Without a visible target there is
        -- nothing to throw at: a blade is not a homing projectile, and a throw
        -- into an opening only spent the knife.
        if not target or not isValidTarget(target) then
            return false
        end
        local aimPos: Vector3? = resolveKnifeAim(target, originCF.Position, knife)
        if not aimPos then
            return false
        end

        local noted: boolean = false
        local function noteThrowAttempt(): ()
            if noted then return end
            noted = true
            local recorder: any = core and core.trajectoryCalibration
            if recorder and type(recorder.noteAuthoredShot) == "function" then
                local root: BasePart? = target.Character
                    and target.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
                pcall(recorder.noteAuthoredShot, recorder, {
                    kind = "knife", tool = knife, toolName = knife.Name,
                    originPos = originCF.Position, aimPos = aimPos, target = target,
                    aimVelocity = root and root.AssemblyLinearVelocity or nil,
                    source = "menu-auto-throw",
                    settings = {mode = "Auto Knife Throw", wallCheck = settings.wallCheck},
                })
            end
        end
        local eventsFolder: Instance? = knife:FindFirstChild("Events")
        local knifeThrownRemote: Instance? = eventsFolder and eventsFolder:FindFirstChild("KnifeThrown")
        if knifeThrownRemote and knifeThrownRemote:IsA("RemoteEvent") then
            noteThrowAttempt()
            return pcall(function() (knifeThrownRemote :: RemoteEvent):FireServer(originCF, CFrame.new(aimPos)) end)
        end
        return false

    end

    -- Hook ReplicatedStorage.ClientServices.WeaponService so native PC & Mobile
    -- knife throws (Mouse, Keyboard E, Gamepad, Mobile TouchControls.RightBar.Throw)
    -- automatically redirect to the Knife Predictor's aim point!
    local ownedHooks: {any} = {}
    local function nativeAim(): Vector3?
        if not settings.enabled or not V["Knife Throw"] then return nil end
        local knife: Tool? = getKnife()
        local character: Model? = LocalPlayer.Character
        if not knife or not character or knife.Parent ~= character then return nil end
        local originCF: CFrame? = getThrowOriginCFrame(knife)
        if not originCF then return nil end
        local target: Player?, aimPoint: Vector3? = findTarget(true)
        if not target then return nil end
        return aimPoint or resolveKnifeAim(target, originCF.Position, knife)
    end
    local function hookNative(tbl: any, name: string): ()
        local original: any = tbl[name]
        if type(original) ~= "function" then return end
        local wasOwn: boolean = rawget(tbl, name) ~= nil
        local function hook(self: any, ...: any): ...any
            -- Invoke the native method exactly once, keeping its return type and other results.
            local result = table.pack(original(self, ...))
            local kind = typeof(result[1])
            if kind == "CFrame" or kind == "Vector3" then
                local ok, point = pcall(nativeAim)
                if ok and point then result[1] = if kind == "CFrame" then CFrame.new(point) else point end
            end
            return table.unpack(result, 1, result.n)
        end
        if pcall(function() tbl[name] = hook end) and rawget(tbl,name)==hook then
            table.insert(ownedHooks,{tbl=tbl,name=name,original=original,hook=hook,wasOwn=wasOwn})
        end
    end
    local function installWeaponServiceRedirect(): ()
        if hookedWeaponService or redirectBusy or not settings.enabled or not V["Knife Throw"] then return end
        redirectBusy=true
        local ticket=redirectGeneration
        pcall(function()
            local rs = game:GetService("ReplicatedStorage")
            local folder = rs and rs:FindFirstChild("ClientServices")
            local module = folder and folder:FindFirstChild("WeaponService")
            if not module then return end
            local ok, ws = pcall(require,module)
            if not ok or type(ws) ~= "table" or ticket~=redirectGeneration or not settings.enabled or not V["Knife Throw"] then return end
            hookNative(ws,"GetMouseTargetCFrame")
            hookNative(ws,"GetTargetPosition")
            if #ownedHooks>0 then
                hookedWeaponService=ws
                if AngelHub.setThrowStatus then AngelHub.setThrowStatus("Knife Throw: redireccion preparada, impacto sin confirmar") end
            end
        end)
        redirectBusy=false
    end
    local function uninstallWeaponServiceRedirect(): ()
        for _, h in ipairs(ownedHooks) do
            pcall(function()
                if rawget(h.tbl,h.name)==h.hook then
                    h.tbl[h.name]=if h.wasOwn then h.original else nil
                end
            end)
        end
        table.clear(ownedHooks)
        hookedWeaponService=nil
    end

    -- v139.2: this loop used to run every frame and, for EVERY player in the
    -- lobby, ran the aim solver -- and the aim solver casts line-of-sight rays
    -- against the map, then up to 8 more per body part when the first one is
    -- blocked. Ten players meant dozens of raycasts per frame for a number
    -- that only changes a few times per second. The solve is now cached for
    -- 1/15 s when an automatic throw is due; a visual-only preview can use
    -- 1/10 s because the displayed point follows the observed root between
    -- solves. The actual throw always re-solves from the live handle.
    local AIM_CACHE_SECONDS: number = 1 / 15
    local TRACER_CACHE_SECONDS: number = 1 / 10
    local cachedTarget: Player? = nil
    local cachedAim: Vector3? = nil
    local cachedOrigin: CFrame? = nil
    local cachedVisualRoot: BasePart? = nil
    local cachedVisualPosition: Vector3? = nil
    local cachedAt: number = -math.huge

    local function solveAim(knife: Tool, throwDue: boolean): (Player?, Vector3?, CFrame?)
        local now: number = os.clock()
        local interval: number = throwDue and AIM_CACHE_SECONDS or TRACER_CACHE_SECONDS
        if now - cachedAt >= interval then
            cachedAt = now
            cachedOrigin = getThrowOriginCFrame(knife)
            cachedTarget, cachedAim = findTarget(true)
            cachedVisualRoot = nil
            cachedVisualPosition = nil
            if cachedOrigin and cachedTarget and cachedAim and settings.knifeTracer then
                local character: Model? = cachedTarget.Character
                local root: BasePart? = character
                    and character:FindFirstChild("HumanoidRootPart") :: BasePart?
                if root then
                    cachedVisualRoot = root
                    cachedVisualPosition = root.Position
                end
            end
        elseif cachedOrigin then
            -- Origin only: the target's predicted point stays cached, but the
            -- handle moves with the character and the tracer must follow it.
            cachedOrigin = getThrowOriginCFrame(knife) or cachedOrigin
        end
        return cachedTarget, cachedAim, cachedOrigin
    end

    local function invalidateAim(): ()
        cachedAt = -math.huge
        cachedTarget = nil
        cachedAim = nil
        cachedOrigin = nil
        cachedVisualRoot = nil
        cachedVisualPosition = nil
    end

    -- getPlayerWeapon walks the character/backpack's children. A tracer-only
    -- heartbeat must not do that 60-240 times a second just to keep the line
    -- attached to an already equipped handle. Actual throws and native input
    -- still use a fresh getKnife(), and parent changes invalidate this cache.
    local loopKnife: Tool? = nil
    local loopKnifeParent: Instance? = nil
    local loopKnifeCharacter: Model? = nil
    local loopKnifeAt: number = -math.huge
    local function resetLoopKnife(): ()
        loopKnife = nil
        loopKnifeParent = nil
        loopKnifeCharacter = nil
        loopKnifeAt = -math.huge
        originHandleTool = nil
        originHandle = nil
    end
    local function getLoopKnife(now: number, throwDue: boolean): Tool?
        local character: Model? = LocalPlayer and LocalPlayer.Character
        if character ~= loopKnifeCharacter then resetLoopKnife() end
        loopKnifeCharacter = character
        if not throwDue then
            if loopKnife and loopKnife.Parent == character and character then
                return loopKnife
            end
            local age: number = now - loopKnifeAt
            if age >= 0 and age < TRACER_CACHE_SECONDS then
                if not loopKnife then return nil end
                if loopKnifeParent and loopKnife.Parent == loopKnifeParent then
                    return loopKnife
                end
            end
        end
        loopKnife = getKnife()
        loopKnifeParent = loopKnife and loopKnife.Parent or nil
        loopKnifeAt = now
        return loopKnife
    end

    local function tracerGoal(target: Player?, aimPos: Vector3?): Vector3?
        if not target or not aimPos then return nil end
        local root: BasePart? = cachedVisualRoot
        local captured: Vector3? = cachedVisualPosition
        if not root or not captured then return aimPos end
        if target ~= cachedTarget or root.Parent ~= target.Character then
            invalidateAim()
            return nil
        end
        -- Follow the already-observed root between the throttled solves. This is
        -- only a visual offset, not another prediction or a per-frame raycast.
        local moved: Vector3 = root.Position - captured
        if moved.Magnitude > 8 then
            invalidateAim()
            return nil
        end
        return aimPos + moved
    end

    -- Main loop for Knife Tracer and Auto Knife Throw
    local function knifeThrowLoop(deltaTime: number?): ()
        if not settings.enabled then
            setKnifeStatus(nil)
            hideTracerVisuals()
            destroyTracerVisuals()
            invalidateAim()
            return
        end

        local now: number = os.clock()
        if V["Knife Throw"] and not hookedWeaponService and now>=redirectAt then
            redirectAt=now+1
            installWeaponServiceRedirect()
        end
        local cooldown: number = math.clamp(tonumber(settings.delay) or 0, 0, 10)
        local wantThrow: boolean = settings.autoThrow
            and now - lastThrowAttempt >= cooldown

        -- Manual redirects solve on the native input path. Do not enumerate
        -- players, predict and raycast merely to update a status when both
        -- Auto Knife Throw and the tracer are off. Likewise, without a tracer
        -- no preview is needed during a successful throw's cooldown.
        if not settings.knifeTracer and not wantThrow then
            hideTracerVisuals()
            destroyTracerVisuals()
            if not settings.autoThrow then
                setKnifeStatus(nil)
                invalidateAim()
            end
            return
        end

        local knife: Tool? = getLoopKnife(now, wantThrow)
        if not knife then
            setKnifeStatus("Waiting for knife")
            hideTracerVisuals()
            invalidateAim()
            return
        end

        -- The cached pick only decides WHO gets the blade. throwKnife
        -- re-solves the aim from the live handle when it actually fires.
        local target, aimPos, originCF = solveAim(knife, wantThrow)
        if not aimPos then
            setKnifeStatus(target and "Target blocked · WallCheck" or "No visible target")
            hideTracerVisuals()
            return
        end
        setKnifeStatus("Predicted target")

        if settings.knifeTracer and originCF then
            updateTracerVisual(originCF.Position, tracerGoal(target, aimPos), target, deltaTime)
        else
            hideTracerVisuals()
            destroyTracerVisuals()
        end

        if wantThrow then
            if throwKnife(target, knife) then
                setKnifeStatus("Throw sent · hit unconfirmed")
                lastThrowAttempt = now
                -- A throw consumes the aim: the next frame re-solves instead of
                -- reusing a point measured before the blade left.
                invalidateAim()
            end
        end
    end

    -- Toggle function
    local function toggleKnifeThrow(enabled: boolean): ()
        settings.enabled = enabled
        redirectGeneration+=1;redirectAt=-math.huge
        disconnectFeatureConnection("MM2KnifeThrow")

        if not enabled then
            uninstallWeaponServiceRedirect()
            if AngelHub.setThrowStatus then AngelHub.setThrowStatus("Knife Throw apagado") end
            setKnifeStatus(nil)
            hideTracerVisuals()
            destroyTracerVisuals()
            invalidateAim()
            resetLoopKnife()
            return
        end

        if V["Knife Throw"] and AngelHub.setThrowStatus then AngelHub.setThrowStatus("Knife Throw: esperando WeaponService") end
        if not V["Knife Throw"] and not V["Auto Knife Throw"] and AngelHub.setThrowStatus then AngelHub.setThrowStatus("Knife Throw apagado") end
        installWeaponServiceRedirect()
        featureConnections.MM2KnifeThrow =
            TaskManager:Connect(knifeThrowLoop, nil, "MM2 Knife Throw")
    end

    -- Create the feature in Combat category
    KnifeThrowFeature = createUniversalFeature(
        "Knife Throw",
        "Redirects PC & Mobile knife throws to the Knife Predictor's aim point, with optional Auto Knife Throw and Knife Tracer.",
        15,
        toggleKnifeThrow,
        {
            categoryName = "Exploits",
            parent = MM2Scroll,
            registry = mm2Features,
        }
    )

    addToggleOption(
        KnifeThrowFeature,
        "WallCheck",
        true,
        function(value: boolean): ()
            settings.wallCheck = value
        end,
        "Checks the blade's path from the hand to the target, including a thin corridor and invisible solid barriers. With nobody visible, nothing is thrown."
    )

    addToggleOption(
        KnifeThrowFeature,
        "Auto Knife Throw",
        false,
        function(value: boolean): ()
            settings.autoThrow = value == true
        end,
        "Throws at the predicted intercept of a visible target. With nobody visible, or with the path blocked, no knife is spent. A sent throw is not a confirmed hit."
    )

    addNumberOption(
        KnifeThrowFeature,
        "Delay",
        0.6,
        0,
        10,
        function(value: number): ()
            settings.delay = math.clamp(tonumber(value) or 0, 0, 10)
        end,
        "Delay in seconds between automatic knife throws (0 to 10 seconds).",
        0.1
    )

    addInformationOption(
        KnifeThrowFeature,
        "Seconds"
    )

    addToggleOption(
        KnifeThrowFeature,
        "Knife Tracer",
        false,
        function(value: boolean): ()
            settings.knifeTracer = value == true
            if not settings.knifeTracer then
                hideTracerVisuals()
                destroyTracerVisuals()
            end
        end,
        "Smooth 3D preview from your hand to the predicted point. The actual throw is re-solved separately; the preview hides when no target passes WallCheck."
    )

    activeCleanup = function(): ()
        toggleKnifeThrow(false)
    end
    Module.Events = featureConnections
    Module.Initialized = true
    return Module
end

function Module.destroy(): ()
    if not Module.Initialized then
        return
    end
    Module.Initialized = false
    pcall(activeCleanup)
    activeCleanup = function(): () end
    Module.Events = {}
    Module.Runtime = nil
end

return Module

        end)()
        if isMM2 then KnifeModule.init({}) end
        local mappings={{"Throw WallCheck","WallCheck"},{"Auto Knife Throw","Auto Knife Throw"},
            {"Throw Delay","Delay"},{"Knife Tracer","Knife Tracer"}}
        local function refreshKnife()
            if knifeFeature then knifeFeature.callback(not stopped and isMM2 and (V["Knife Throw"] or V["Auto Knife Throw"])) end
        end
        for _,entry in ipairs(mappings) do
            local key,option=entry[1],entry[2]
            local old=AngelHub.setters[key]
            if old then AngelHub.setters[key]=function(value)
                if key=="Auto Knife Throw" then old(isMM2 and not stopped and value==true) else old(value) end
                if options[option] then options[option](V[key]) end
                if key=="Auto Knife Throw" then
                    refreshKnife()
                    if V[key] then updateRoles() elseif not rolesNeeded() then unbindRoles() end
                end
            end end
            if options[option] then options[option](V[key]) end
        end
        local old=AngelHub.setters["Knife Throw"]
        AngelHub.setters["Knife Throw"]=function(value)
            old(isMM2 and not stopped and value==true);refreshKnife()
            if V["Knife Throw"] then updateRoles() elseif not rolesNeeded() then unbindRoles() end
        end
        screenGui.Destroying:Connect(function() KnifeModule.destroy() end)
    end

    local function characterParts()
        local char=LocalPlayer.Character
        local human=char and char:FindFirstChildOfClass("Humanoid")
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if not human or human.Health<=0 or not root or not root:IsA("BasePart") then return end
        return char,human,root
    end
    local function alive(player)
        if not player or player==LocalPlayer then return false end
        local char=player.Character
        local human=char and char:FindFirstChildOfClass("Humanoid")
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if not human or human.Health<=0 or not root or not root:IsA("BasePart") then return false end
        local ok,dead=pcall(function()
            local value=human:GetState()
            return value==Enum.HumanoidStateType.Dead or value==Enum.HumanoidStateType.Physics
                or human:GetAttribute("Dead")==true or char:GetAttribute("Dead")==true
        end)
        return not ok or not dead
    end
    local function findTarget(root, murderOnly)
        if roundBlocked then return end
        if not murderOnly and V["Aimbot Target"]=="Custom" then
            local query=string.lower(string.match(tostring(V["Target Player"] or ""),"^%s*(.-)%s*$"))
            if query=="" then return end
            local exact,partial,count=nil,nil,0
            for _,p in ipairs(Players:GetPlayers()) do if alive(p) then
                local n=string.lower(p.Name); local d=string.lower(p.DisplayName or p.Name)
                if n==query or d==query then exact=p; break end
                if string.sub(n,1,#query)==query or string.sub(d,1,#query)==query then partial=p; count+=1 end
            end end
            return exact or (count==1 and partial or nil)
        end
        local best,distance
        for _,p in ipairs(Players:GetPlayers()) do
            if alive(p) and not weapon(p,"Gun") and core.getPlayerRole(p)=="Murderer" then
                local other=p.Character:FindFirstChild("HumanoidRootPart")
                local d=(other.Position-root.Position).Magnitude
                if not distance or d<distance then best,distance=p,d end
            end
        end
        return best
    end
    local function gunOrigin(character,root,gun)
        local attachment=root:FindFirstChild("GunRaycastAttachment")
        if attachment and attachment:IsA("Attachment") then return attachment.WorldCFrame end
        for _,name in ipairs({"Muzzle","Handle"}) do
            local part=gun:FindFirstChild(name)
            if part and part:IsA("BasePart") then return part.CFrame end
        end
        for _,name in ipairs({"RightHand","Right Arm","Head"}) do
            local part=character:FindFirstChild(name)
            if part and part:IsA("BasePart") then return part.CFrame end
        end
        return root.CFrame
    end
    local function clearPath(origin,destination,character,target)
        local ok,result=pcall(function()
            local excluded={character,target}
            local success,collection=pcall(function()return game:GetService("CollectionService")end)
            if success and collection then
                for _,part in ipairs(collection:GetTagged("WeaponPassthrough")) do table.insert(excluded,part) end
            end
            local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.IgnoreWater=true
            for _=1,32 do
                params.FilterDescendantsInstances=excluded
                local hit=workspace:Raycast(origin,destination-origin,params)
                if not hit then return true end
                local part=hit.Instance
                if part and part:IsA("BasePart") and part.Transparency==1 and part.CanCollide==false then
                    table.insert(excluded,part)
                else return false end
            end
            return false
        end)
        return ok and result==true
    end
    local function frames(character,root,gun,nativeOrigin,target,method,wallCheck)
        target=target or findTarget(root)
        local targetCharacter=target and target.Character
        if not targetCharacter then return end
        local origin=gunOrigin(character,root,gun) or nativeOrigin
        if not origin or not prediction then return end
        local mode=(method or V["Aim Method"])=="Instakill" and "CFrame" or "Bullet"
        local ok,point,info=pcall(prediction.gunAim,target,origin.Position,mode)
        if not ok or not point or not info then return end
        local targetRoot=targetCharacter:FindFirstChild("HumanoidRootPart")
        local line=point-origin.Position
        if targetRoot and (line.Magnitude<6 or line:Dot(targetRoot.Position-origin.Position)<=0) then
            point=targetRoot.Position;info.endpoint=point;info.capturedPosition=point
        end
        if (point-origin.Position).Magnitude<.05 then return end
        if wallCheck==nil then wallCheck=V["WallCheck"]==true end
        if wallCheck and not clearPath(origin.Position,point,character,targetCharacter) then return end
        local first,last
        if mode=="Bullet" then first,last=CFrame.lookAt(origin.Position,point),CFrame.new(point)
        else
            local velocity=info.velocity or Vector3.zero
            local horizontal=Vector3.new(velocity.X,0,velocity.Z)
            local approach=Vector3.new(point.X-origin.Position.X,0,point.Z-origin.Position.Z)
            local axis=horizontal.Magnitude>1.5 and horizontal.Unit or (approach.Magnitude>.05 and approach.Unit or nil)
            if axis then
                local sweep=math.clamp(.5+(prediction.getLeadUncertainty("CFrame") or 0)*horizontal.Magnitude,0,1.5)
                local start=(info.capturedPosition or point)-axis*(1+sweep)
                local finish=point+axis*(1+sweep)
                first,last=CFrame.lookAt(start,finish),CFrame.new(finish)
            else
                local lift=1.6
                if info.rootPosition then
                    local offset=point.Y-info.rootPosition.Y
                    if offset>.5 then lift=math.clamp(offset+.35,1.2,2.4) end
                end
                first,last=CFrame.lookAt(point+Vector3.new(0,lift,0),point),CFrame.new(point)
            end
        end
        if wallCheck and mode=="CFrame" and not clearPath(first.Position,last.Position,character,targetCharacter) then return end
        return first,last,target,info,mode
    end
    local pending, echoConnection, observerBusy, observerAt = nil,nil,false,0
    local function position(value)
        if typeof(value)=="Vector3" then return value end
        if typeof(value)=="CFrame" then return value.Position end
        return nil
    end
    local function queueShot(gun,first,last,target,info,mode)
        local now=os.clock()
        if pending and now-pending.at<1.6 then pending.ambiguous=true; return end
        pending={at=now,gun=gun,origin=first.Position,endpoint=last.Position,target=target,
            targetCharacter=target.Character,aim=info.endpoint,velocity=info.velocity,mode=mode}
    end
    local function observeEcho(fired,origin,endpoint)
        local shot=pending
        if stopped or not (V["Gun Aimbot"] or V["Auto Shoot"]) or not shot or shot.ambiguous then return end
        local now=os.clock();local delta=now-shot.at
        if delta<.05 or delta>1.6 then if delta>1.6 then pending=nil end; return end
        local ok,match=pcall(function()
            return fired==shot.gun or (fired and fired:IsDescendantOf(shot.gun))
                or (fired and fired:FindFirstAncestorOfClass("Tool")==shot.gun)
        end)
        local a,b=position(origin),position(endpoint)
        if not ok or not match or not a or not b or (a-shot.origin).Magnitude>3.5 then return end
        local expected=shot.endpoint-shot.origin;local actual=b-a
        if expected.Magnitude<.05 or actual.Magnitude<.05 or expected.Unit:Dot(actual.Unit)<.965 then return end
        pending=nil;prediction.noteEcho(shot.at,now)
        -- Score only a matched echo, same character and a meaningful measured velocity.
        local target=shot.targetCharacter
        local v=shot.velocity
        if target and shot.target.Character==target and v and shot.aim then
            local body=target:FindFirstChild("UpperTorso") or target:FindFirstChild("Torso") or target:FindFirstChild("HumanoidRootPart")
            local speed=Vector3.new(v.X,0,v.Z).Magnitude
            if body and body:IsA("BasePart") and speed>=3 then
                local error=((body.Position.X-shot.aim.X)*v.X+(body.Position.Z-shot.aim.Z)*v.Z)/speed
                if math.abs(error)<=6 then prediction.noteLeadError(error/speed,shot.mode) end
            end
        end
    end
    local function watchEcho()
        if echoConnection or observerBusy or os.clock()<observerAt then return end
        observerAt=os.clock()+3
        local ok,rs=pcall(function()return game:GetService("ReplicatedStorage")end)
        local services=ok and rs and rs:FindFirstChild("ClientServices")
        local module=services and services:FindFirstChild("WeaponService")
        if not module or not module:IsA("ModuleScript") then return end
        observerBusy=true;local ticket=generation
        task.spawn(function()
            local loaded,service=pcall(require,module)
            observerBusy=false
            if stopped or ticket~=generation or not (V["Gun Aimbot"] or V["Auto Shoot"]) or not loaded or type(service)~="table" then return end
            pcall(function() echoConnection=service.GunFired.OnClientEvent:Connect(observeEcho) end)
        end)
    end
    local function macro(gun,char,ticket)
        if V["Macro"]~=true then return end
        task.delay(.01,function()
            if stopped or generation~=ticket or V["Gun Aimbot"]~=true or V["Macro"]~=true
                or LocalPlayer.Character~=char or gun.Parent~=char then return end
            local backpack=LocalPlayer:FindFirstChildOfClass("Backpack")
            if backpack then pcall(function()gun.Parent=backpack end) end
        end)
    end
    local manualBusy,lastShot=false,-math.huge
    local function gunStatus(text)
        if AngelHub.setGunStatus then AngelHub.setGunStatus(text) end
    end
    -- One sender shared by manual and automatic shots; a refusal never falls
    -- back to a different unchecked constructor. A send error is uncertain.
    local function sendShot(character,root,gun,target,method,wallCheck)
        if gun.Enabled==false or gun:GetAttribute("Disabled")==true
            or gun:GetAttribute("Reloading")==true or gun:GetAttribute("IsReloading")==true then return false end
        local remote=gun:FindFirstChild("Shoot")
        if not remote or not remote:IsA("RemoteEvent") then return false end
        local a,b,actual,info,mode=frames(character,root,gun,nil,target,method,wallCheck)
        if not a then return false end
        lastShot=os.clock();queueShot(gun,a,b,actual,info,mode)
        local sent=pcall(function()remote:FireServer(a,b)end)
        return sent
    end
    local winBusy,winShotGeneration=false,0
    AngelHub.cancelWinShot=function()winShotGeneration+=1 end
    AngelHub.winShoot=function()
        if stopped or not isMM2 or not V["Auto Win"] or not V["Insta Kill As Sheriff"] or winBusy
            or os.clock()-lastShot<.86 or roundBlocked then return end
        local char,human,root=characterParts()
        local role=core.getPlayerRole(LocalPlayer)
        if not char or not human or not root or weapon(LocalPlayer,"Knife")
            or (role~=nil and role~="Sheriff" and role~="Hero" and role~="Innocent") then return end
        local gun=weapon(LocalPlayer,"Gun");local target=findTarget(root,true)
        if not gun or not target then return end
        local ticket,targetCharacter=winShotGeneration,target.Character
        local function valid()
            return not stopped and ticket==winShotGeneration and V["Auto Win"] and V["Insta Kill As Sheriff"] and not roundBlocked
                and LocalPlayer.Character==char and human.Health>0 and target.Character==targetCharacter
                and AngelHub.winSafe and AngelHub.winSafe() and alive(target)
                and core.getPlayerRole(target)=="Murderer" and findTarget(root,true)==target
        end
        winBusy=true
        task.spawn(function()
            local ok,err=pcall(function()
                if not valid() then return end
                if gun.Parent~=char then
                    human:EquipTool(gun)
                    if gun.Parent~=char and RunService.Heartbeat and RunService.Heartbeat.Wait then pcall(function()RunService.Heartbeat:Wait()end) end
                end
                if not valid() or gun.Parent~=char then return end
                sendShot(char,root,gun,target,"Instakill",false)
            end)
            winBusy=false
            if not ok then warn("Angel Hub Auto Win Sheriff: "..tostring(err))end
        end)
    end
    local farmShotBusy=false
    AngelHub.farmGrabShoot=function()
        if stopped or not isMM2 or farmShotBusy or not V["Auto Farm"] or not V["Auto Grab Gun And Shoot"]
            or os.clock()-lastShot<.86 or roundBlocked or not AngelHub.farmFullAllowed or not AngelHub.farmFullAllowed() then return end
        local char,human,root=characterParts()
        local role=core.getPlayerRole(LocalPlayer)
        if not char or not human or not root or weapon(LocalPlayer,"Knife")
            or (role~=nil and role~="Innocent" and role~="Hero" and role~="Sheriff") then return end
        local gun=weapon(LocalPlayer,"Gun");local target=findTarget(root,true)
        if not gun or not target then return end
        local targetCharacter=target.Character
        local ticket=AngelHub.farmFullTicket and AngelHub.farmFullTicket()
        local function valid()
            return not stopped and V["Auto Farm"] and V["Auto Grab Gun And Shoot"] and not roundBlocked
                and AngelHub.farmFullAllowed and AngelHub.farmFullAllowed()
                and AngelHub.farmFullTicket and ticket==AngelHub.farmFullTicket()
                and LocalPlayer.Character==char and human.Health>0 and target.Character==targetCharacter
                and alive(target) and core.getPlayerRole(target)=="Murderer" and findTarget(root,true)==target
        end
        farmShotBusy=true
        task.spawn(function()
            local ok,err=pcall(function()
                if not valid() then return end
                if gun.Parent~=char then
                    human:EquipTool(gun)
                    if gun.Parent~=char and RunService.Heartbeat and RunService.Heartbeat.Wait then pcall(function()RunService.Heartbeat:Wait()end) end
                end
                if not valid() or gun.Parent~=char then return end
                sendShot(char,root,gun,target,"Instakill",false)
            end)
            farmShotBusy=false
            if not ok then warn("Angel Hub Farm shoot: "..tostring(err))end
        end)
    end
    local function manual()
        if stopped or not isMM2 or V["Gun Aimbot"]~=true or manualBusy then return end
        local ticket=generation
        local char,human=characterParts()
        local gun=weapon(LocalPlayer,"Gun")
        if not char or not human or not gun then gunStatus("Gun Aimbot: necesitas una Gun y personaje vivo");return end
        manualBusy=true
        task.spawn(function()
            local ok,err=pcall(function()
                if stopped or ticket~=generation or V["Gun Aimbot"]~=true or LocalPlayer.Character~=char then return end
                if gun.Parent~=char then human:EquipTool(gun);RunService.Heartbeat:Wait() end
                local current,aliveHuman,root=characterParts()
                if stopped or ticket~=generation or V["Gun Aimbot"]~=true or current~=char or not aliveHuman or gun.Parent~=char then return end
                if os.clock()-lastShot<.22 then gunStatus("Gun Aimbot: espera el disparo anterior");return end
                if sendShot(char,root,gun,nil,nil,nil) then
                    gunStatus("Gun Aimbot: disparo enviado, impacto sin confirmar");macro(gun,char,ticket)
                else gunStatus("Gun Aimbot: sin objetivo, bloqueado o Gun no lista") end
            end)
            if not ok and not stopped then warn("Angel Hub Gun Aimbot: "..tostring(err));gunStatus("Gun Aimbot: error al disparar") end
            manualBusy=false
        end)
    end
    local fireButton
    if userInputService.TouchEnabled then
        fireButton=create("TextButton",{Name="AngelHubGunFire",Size=UDim2.fromOffset(76,76),
            Position=UDim2.new(1,-100,1,-205),Text="FIRE",TextSize=16,Font=Enum.Font.SourceSansBold,
            TextColor3=Color3.fromRGB(255,255,255),BackgroundColor3=Color3.fromRGB(35,35,40),
            BackgroundTransparency=.2,Visible=false,ZIndex=50},screenGui)
        create("UICorner",{CornerRadius=UDim.new(1,0)},fireButton)
        fireButton.Activated:Connect(manual)
    end
    local oldAim=AngelHub.setters["Gun Aimbot"]
    AngelHub.setters["Gun Aimbot"]=function(value)
        local on=isMM2 and value==true and not stopped
        generation+=1;oldAim(on)
        if fireButton then fireButton.Visible=on end
        if on then
            observerAt=0;updateRoles();watchEcho()
            gunStatus("Gun Aimbot: tecla independiente")
        else
            gunStatus("Gun Aimbot apagado")
            if not V["Auto Shoot"] then
                pending=nil
                if echoConnection then echoConnection:Disconnect();echoConnection=nil end
            end
            if not rolesNeeded() then unbindRoles() end
        end
    end
    local autoNext,autoGeneration,knifeGeneration=-math.huge,0,0
    local proximityVisual,knifeHeld,knifeInput=nil,false,nil
    local lastKnifeSwing=-math.huge
    local function removeProximity()
        if proximityVisual then pcall(function()proximityVisual:Destroy()end);proximityVisual=nil end
    end
    local function showProximity(root)
        if not V["Auto Shoot"] or not V["Shoot Proximity"] or not root then removeProximity();return end
        if not proximityVisual then
            local ok,visual=pcall(function()
                local v=Instance.new("SphereHandleAdornment")
                v.Name="AngelHubShootRadius";v.Adornee=root;v.AlwaysOnTop=true;v.ZIndex=2
                v.Color3=Color3.fromRGB(235,235,235);v.Transparency=.8;v.Parent=screenGui
                return v
            end)
            if ok then proximityVisual=visual end
        end
        if proximityVisual then
            proximityVisual.Adornee=root
            proximityVisual.Radius=math.clamp(tonumber(V["Shoot Proximity Aura"]) or 30,5,150)
        end
    end
    local function autoStep()
        if stopped or not isMM2 or not V["Auto Shoot"] then removeProximity();return end
        local char,human,root=characterParts()
        showProximity(root)
        local now=os.clock()
        if now<autoNext or now-lastShot<1 then return end
        -- Refusals get a short backoff; an uncertain remote send is paced by
        -- lastShot before FireServer. No fallback can bypass WallCheck.
        autoNext=now+.05
        if not char or not human or not root then return end
        local gun=weapon(LocalPlayer,"Gun")
        if not gun then return end
        local target=findTarget(root,true)
        if not target then return end
        local targetRoot=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        if not targetRoot then return end
        if V["Shoot Proximity"] and (targetRoot.Position-root.Position).Magnitude>
            math.clamp(tonumber(V["Shoot Proximity Aura"]) or 30,5,150) then return end
        if gun.Parent~=char then
            local ticket=autoGeneration
            local ok=pcall(function()human:EquipTool(gun)end)
            if not ok or stopped or ticket~=autoGeneration or not V["Auto Shoot"]
                or LocalPlayer.Character~=char or gun.Parent~=char then return end
        end
        if stopped or not V["Auto Shoot"] or gun.Parent~=char then return end
        pcall(sendShot,char,root,gun,target,V["Shoot Mode"],V["Shoot WallCheck"]==true)
    end
    local oldAuto=AngelHub.setters["Auto Shoot"]
    AngelHub.setters["Auto Shoot"]=function(value)
        local on=isMM2 and value==true and not stopped
        autoGeneration+=1;oldAuto(on);autoNext=-math.huge
        if on then observerAt=0;updateRoles();watchEcho()
        else
            removeProximity()
            if not V["Gun Aimbot"] then
                pending=nil
                if echoConnection then echoConnection:Disconnect();echoConnection=nil end
            end
            if not rolesNeeded() then unbindRoles() end
        end
    end
    local oldKnife=AngelHub.setters["Knife Aura"]
    AngelHub.setters["Knife Aura"]=function(value)
        local on=isMM2 and value==true and not stopped
        knifeGeneration+=1;oldKnife(on);knifeHeld=false;knifeInput=nil;lastKnifeSwing=-math.huge
        if on then updateRoles() elseif not rolesNeeded() then unbindRoles() end
    end
    local function knifeVictim(player,root,range)
        if not alive(player) or core.getPlayerRole(player)=="Murderer" or weapon(player,"Knife") then return end
        if not LocalPlayer.Neutral and LocalPlayer.Team and player.Team==LocalPlayer.Team then return end
        local other=player.Character:FindFirstChild("HumanoidRootPart")
        if other and (other.Position-root.Position).Magnitude<=range then return other end
    end
    local function knifeStep(requested,oneShot,stillValid)
        if stopped or roundBlocked or (not oneShot and (not V["Knife Aura"]
            or (V["Knife Hold Mouse"] and not knifeHeld))) or os.clock()-lastKnifeSwing<.86 then return end
        local character,humanoid,root=characterParts()
        local knife=character and tool(character,"Knife")
        if not knife or not humanoid or not root or core.getPlayerRole(LocalPlayer)~="Murderer"
            or knife.Enabled==false or knife:GetAttribute("Disabled")==true then return end
        local range=math.clamp(tonumber(V["Knife Aura Range"]) or 15,7,30)
        local target,dist
        for _,player in ipairs(Players:GetPlayers()) do
            local other=(not requested or requested==player) and knifeVictim(player,root,range)
            if other then local d=(other.Position-root.Position).Magnitude
                if not dist or d<dist then target,dist=player,d end
            end
        end
        local handle=knife:FindFirstChild("Handle")
        if not target or not handle or not handle:IsA("BasePart") then return end
        local victimCharacter,targetGeneration=target.Character,knifeGeneration
        if not pcall(function()knife:Activate()end) then return end
        lastKnifeSwing=os.clock()
        task.delay(.025,function()
            if stopped or (stillValid and not stillValid()) or (not oneShot and not V["Knife Aura"]) or targetGeneration~=knifeGeneration or roundBlocked
                or LocalPlayer.Character~=character or target.Character~=victimCharacter
                or (not oneShot and V["Knife Hold Mouse"] and not knifeHeld) then return end
            local current,human,currentRoot=characterParts()
            if current~=character or not human or not currentRoot or tool(character,"Knife")~=knife
                or core.getPlayerRole(LocalPlayer)~="Murderer" or knife:GetAttribute("Disabled")==true then return end
            local victim=knifeVictim(target,currentRoot,math.clamp(tonumber(V["Knife Aura Range"]) or 15,7,30))
            local currentHandle=knife:FindFirstChild("Handle")
            if not victim or not currentHandle or not currentHandle:IsA("BasePart") then return end
            local events=knife:FindFirstChild("Events")
            local remote=events and events:FindFirstChild("HandleTouched")
            local sent=remote and remote:IsA("RemoteEvent") and pcall(function()remote:FireServer(victim)end)
            if not sent and type(state.fireTouchInterest)=="function" then
                pcall(state.fireTouchInterest,currentHandle,victim,0);pcall(state.fireTouchInterest,currentHandle,victim,1)
            end
        end)
        return true
    end
    local killSequence
    local function knifeStatus(text)
        if AngelHub.setKnifeStatus then AngelHub.setKnifeStatus(text) end
    end
    local function knifeConflict(owner)
        return AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner~="farm" and AngelHub.mm2FlingOwner~="win"
    end
    local function restoreBrought(brought)
        if type(brought)~="table" then return end
        for _,entry in ipairs(brought)do
            pcall(function()
                if entry.part and entry.part.Parent then
                    entry.part.CFrame=entry.frame
                    entry.part.Anchored=entry.anchored
                    entry.part.CanCollide=entry.collide
                end
            end)
        end
    end
    local function finishKills(text)
        local job=killSequence;killSequence=nil;AngelHub.mm2KnifeKillBusy=false;AngelHub.mm2KnifeKillOwner=nil
        if job then
            knifeGeneration+=1
            restoreBrought(job.saved)
            job.saved=nil
        end
        if text then knifeStatus(text) end
        if not rolesNeeded() then unbindRoles() end
    end
    local function killTargetAllowed(owner,player,map)
        if owner~="farm" then return true end
        return AngelHub.farmTargetAllowed and AngelHub.farmTargetAllowed(player,map)==true
    end
    local function beginKills(selectedOnly,owner,stillValid)
        if stopped or not isMM2 then knifeStatus("Knife Stab disponible solo en MM2");return end
        if killSequence then knifeStatus("Knife Stab ya esta en curso");return end
        if knifeConflict(owner) or (owner and (type(stillValid)~="function" or not stillValid())) then knifeStatus("Apaga Farm o Fling primero");return end
        local character,human,root=characterParts()
        if not character or not human or not root or human.Health<=0 then
            knifeStatus("Tu personaje no esta disponible");return
        end
        bindRoles()
        if roundBlocked then knifeStatus("Ronda terminada");return end
        local knife=weapon(LocalPlayer,"Knife")
        if not knife then knifeStatus("Necesitas el cuchillo de Murderer");return end
        if knife.Parent~=character then
            local ok=pcall(function()human:EquipTool(knife)end)
            if not ok or knife.Parent~=character then knifeStatus("No se pudo equipar el cuchillo");return end
        end
        if core.getPlayerRole(LocalPlayer)~="Murderer" and not (owner=="farm" and core.getPlayerRole(LocalPlayer)==nil) then knifeStatus("Solo Murderer puede usar Knife Stab");return end
        local targets={}
        for _,player in ipairs(Players:GetPlayers())do
            if player~=LocalPlayer and (not selectedOnly or player.Name==V["Kill Player"])
                and alive(player) and core.getPlayerRole(player)~="Murderer" and not weapon(player,"Knife")
                and killTargetAllowed(owner,player,AngelHub.findMM2Map and AngelHub.findMM2Map())
                and (LocalPlayer.Neutral or not LocalPlayer.Team or player.Team~=LocalPlayer.Team) then
                table.insert(targets,{player=player,character=player.Character})
            end
        end
        if #targets==0 then knifeStatus(selectedOnly and "Selecciona un jugador vivo" or "No hay objetivos vivos");return end
        killSequence={character=character,human=human,root=root,knife=knife,
            map=AngelHub.findMM2Map and AngelHub.findMM2Map(),targets=targets,nextAt=os.clock(),
            generation=knifeGeneration,attempts=0,owner=owner,stillValid=stillValid}
        AngelHub.mm2KnifeKillBusy=true;AngelHub.mm2KnifeKillOwner=owner
        updateRoles();knifeStatus("Knife Stab: preparando "..#targets.." objetivo(s)");return true
    end
    local function stepKills()
        local job=killSequence;if not job then return end
        if stopped or roundBlocked or knifeConflict(job.owner) or (job.owner and not job.stillValid()) or job.generation~=knifeGeneration
            or LocalPlayer.Character~=job.character or not job.root.Parent or job.human.Health<=0
            or tool(job.character,"Knife")~=job.knife or (AngelHub.findMM2Map and job.map~=AngelHub.findMM2Map()) then
            finishKills("Knife Stab cancelado");return
        end
        local now=os.clock();if now<job.nextAt then return end
        if job.phase=="done" then
            finishKills("Knife Stab: "..job.attempts.." intento(s), sin confirmar impacto");return
        end
        if job.knife:GetAttribute("Disabled")==true or job.knife.Enabled==false then
            job.nextAt=now+.05;return
        end
        local handle=job.knife:FindFirstChild("Handle")
        if not handle or not handle:IsA("BasePart") then
            finishKills("Knife Stab: Handle no disponible");return
        end
        local look=(job.root.CFrame and job.root.CFrame.LookVector) or Vector3.new(0,0,-1)
        local frontCF=CFrame.new(job.root.Position+look*1.5)
        local brought={}
        for _,target in ipairs(job.targets)do
            local player=target.player
            local victim=player and player.Character==target.character and alive(player)
                and killTargetAllowed(job.owner,player,job.map)
                and core.getPlayerRole(player)~="Murderer" and not weapon(player,"Knife")
                and target.character:FindFirstChild("HumanoidRootPart")
            if victim and victim:IsA("BasePart") and not victim.Anchored then
                table.insert(brought,{part=victim,frame=victim.CFrame,anchored=victim.Anchored,collide=victim.CanCollide})
                pcall(function()
                    victim.Anchored=true
                    victim.CanCollide=false
                    victim.CFrame=frontCF
                end)
            end
        end
        if #brought==0 then
            finishKills("No hay objetivos vivos");return
        end
        job.saved=brought
        job.knife:Activate()
        local stab=job.knife:FindFirstChild("Stab")
        if stab and stab:IsA("RemoteEvent") then pcall(function()stab:FireServer("Slash")end) end
        lastKnifeSwing=now
        local gen=job.generation
        local knife=job.knife
        task.spawn(function()
            if stopped or gen~=knifeGeneration then return end
            local events=knife:FindFirstChild("Events")
            local remote=events and events:FindFirstChild("HandleTouched")
            local curHandle=knife:FindFirstChild("Handle")
            for _,entry in ipairs(brought)do
                if stopped or gen~=knifeGeneration then break end
                local sent=remote and remote:IsA("RemoteEvent") and pcall(function()remote:FireServer(entry.part)end)
                if not sent and curHandle and curHandle:IsA("BasePart") and type(state.fireTouchInterest)=="function" then
                    pcall(state.fireTouchInterest,curHandle,entry.part,0)
                    pcall(state.fireTouchInterest,curHandle,entry.part,1)
                end
            end
            restoreBrought(brought)
            if killSequence==job then job.saved=nil end
        end)
        job.attempts+=#brought
        job.phase="done";job.nextAt=now+.05
    end
    AngelHub.mm2StartFarmKills=function(stillValid) return beginKills(false,"farm",stillValid) end
    AngelHub.mm2CancelFarmKills=function()if killSequence and killSequence.owner=="farm" then finishKills("Knife Stab de Farm cancelado")end end
    AngelHub.actions["Kill Selected"]=function()beginKills(true)end
    AngelHub.actions["Kill All"]=function()beginKills(false)end
    connectInput(userInputService.InputBegan,function(input,processed)
        if stopped or not V["Knife Aura"] or not V["Knife Hold Mouse"] or processed
            or AngelHub.listening or userInputService:GetFocusedTextBox() then return end
        if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
        if input.UserInputType==Enum.UserInputType.Touch and input.Position then
            local ok,gui=pcall(function()return LocalPlayer:FindFirstChildOfClass("PlayerGui") end)
            local success,objects=pcall(function()return gui:GetGuiObjectsAtPosition(input.Position.X,input.Position.Y)end)
            if not ok or not success then return end
            for _,object in ipairs(objects) do if object:IsDescendantOf(screenGui) then return end end
        end
        knifeInput=input;knifeHeld=true;knifeStep()
    end)
    connectInput(userInputService.InputEnded,function(input)
        if input==knifeInput or (knifeInput and input.UserInputType==Enum.UserInputType.MouseButton1
            and knifeInput.UserInputType==Enum.UserInputType.MouseButton1) then knifeHeld=false;knifeInput=nil end
    end)
    connectInput(userInputService.WindowFocusReleased,function()knifeHeld=false;knifeInput=nil end)
    connectInput(userInputService.TextBoxFocused,function()knifeHeld=false;knifeInput=nil end)
    connectInput(RunService.Heartbeat,function()
        if stopped then return end
        if V["Auto Shoot"] then autoStep() end
        if killSequence then
            local ok,err=pcall(stepKills)
            if not ok then warn("Angel Hub Knife Stab: "..tostring(err));finishKills("Error en Knife Stab") end
        elseif V["Knife Aura"] then knifeStep() end
    end)
    local function cleanupMainFeatures()
        finishKills();autoGeneration+=1;knifeGeneration+=1;knifeHeld=false;knifeInput=nil;removeProximity()
    end

    connectInput(userInputService.InputBegan,function(input,processed)
        if stopped or not isMM2 or V["Gun Aimbot"]~=true or AngelHub.listening or processed then return end
        if userInputService:GetFocusedTextBox() then return end
        local key=V["Aimbot Keybind Value"]
        local name=input.UserInputType==Enum.UserInputType.Keyboard and input.KeyCode.Name or input.UserInputType.Name
        if type(key)=="string" and key~="" and key==name then
            manual()
        end
    end)
    local tick=0
    connectInput(RunService.Heartbeat,function(dt)
        if stopped or not isMM2 then return end
        tick+=math.max(0,dt)
        if tick>=.2 then
            tick=0;updateRoles()
            if V["Gun Aimbot"] or V["Auto Shoot"] then watchEcho() end
        end
    end)
    screenGui.Destroying:Connect(function()
        stopped=true;generation+=1;pending=nil
        cleanupMainFeatures()
        if echoConnection then echoConnection:Disconnect();echoConnection=nil end
        unbindRoles()
        if auraFeature then auraFeature.enabled=false;AuraModule.destroy() end
        PredictionModule.destroy()
        AngelHub.mm2StartFarmKills=nil;AngelHub.mm2CancelFarmKills=nil;AngelHub.mm2RoundEpoch=nil;AngelHub.getMM2Perk=nil;AngelHub.getMM2Role=nil;AngelHub.isMM2RoundActive=nil;AngelHub.refreshMM2Roles=nil;AngelHub.releaseMM2Roles=nil;AngelHub.findMM2DroppedGun=nil;AngelHub.winShoot=nil;AngelHub.cancelWinShot=nil;AngelHub.farmGrabShoot=nil
    end)
end

-- Independent Extra movement: only Fly, Speed and Gravity are connected.
local function installMovementFeatures(screenGui)
    local V = AngelHub.values
    local run = game:GetService("RunService")
    local initialGravity = workspace.Gravity
    local stopped = false
    local fly = {velocity=Vector3.zero, up={}, down={}, burst=0}
    local speed = {velocity=Vector3.zero, sprintKey=nil, touch={}, burst=0}
    local mm2 = game.PlaceId == 142823291
    local gravity = {}
    local function parts()
        local character=localPlayer.Character
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or humanoid.Health<=0 or not root or not root:IsA("BasePart") then return end
        return character,humanoid,root
    end
    local function number(name,default)
        local n=tonumber(V[name]);if not n or n~=n or math.abs(n)==math.huge then return default end
        return n
    end
    local function slide(character,root,velocity,dt)
        if velocity.Magnitude<.001 then return velocity end
        local ok,hit=pcall(function()
            local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances={character};params.RespectCanCollide=true;params.IgnoreWater=true
            local step=velocity*math.min(dt,.1)
            if workspace.Blockcast then return workspace:Blockcast(root.CFrame,root.Size*.9,step,params) end
            return workspace:Raycast(root.Position,step,params)
        end)
        if not ok then return Vector3.zero end
        if not hit then return velocity end
        local normal=hit.Normal
        if not normal then return Vector3.zero end
        local dot=velocity:Dot(normal)
        return dot<0 and velocity-normal*dot or velocity
    end
    local function releaseVelocity(owner)
        if owner.root and owner.applied then pcall(function()
            if owner.root.AssemblyLinearVelocity==owner.applied then
                local y=owner.preserveY and owner.applied.Y or math.min(owner.applied.Y,0)
                owner.root.AssemblyLinearVelocity=Vector3.new(0,y,0)
            end
        end) end
        owner.root=nil;owner.applied=nil;owner.velocity=Vector3.zero
    end
    local function applyVelocity(owner,root,value,preserveY)
        if owner.root and owner.root~=root then releaseVelocity(owner) end
        root.AssemblyLinearVelocity=value
        owner.root=root;owner.applied=value;owner.preserveY=preserveY
    end
    local function restoreSpeed()
        if speed.humanoid and speed.appliedWalk~=nil then pcall(function()
            if speed.humanoid.WalkSpeed==speed.appliedWalk then speed.humanoid.WalkSpeed=speed.oldWalk end
        end) end
        speed.humanoid=nil;speed.oldWalk=nil;speed.appliedWalk=nil
    end
    local function writeSpeed(humanoid,value)
        if speed.humanoid~=humanoid then restoreSpeed();speed.humanoid=humanoid;speed.oldWalk=humanoid.WalkSpeed end
        if speed.appliedWalk~=nil and humanoid.WalkSpeed~=speed.appliedWalk then speed.oldWalk=humanoid.WalkSpeed end
        if humanoid.WalkSpeed~=value then humanoid.WalkSpeed=value end
        speed.appliedWalk=value
    end
    local function skipBurst(owner,dt,interval)
        if interval<=0 then owner.burst=0;return false end
        owner.burst+=dt
        if owner.burst>=interval then owner.burst=0;return true end
        return false
    end
    local function clearFlyInput()
        table.clear(fly.up);table.clear(fly.down)
    end
    local function removePlatform()
        if fly.platform then pcall(function()fly.platform:Destroy()end);fly.platform=nil end
    end
    local function removeButtons()
        if fly.buttons then pcall(function()fly.buttons:Destroy()end);fly.buttons=nil end
    end
    local function makeButtons()
        if not userInputService.TouchEnabled or fly.buttons then return end
        local frame=create("Frame",{Name="AngelHubFlyControls",Size=UDim2.fromScale(1,1),BackgroundTransparency=1},screenGui)
        fly.buttons=frame
        for _,spec in ipairs({{"Up","+",-152,fly.up},{"Down","-",-96,fly.down}}) do
            local button=create("TextButton",{Name=spec[1],Text=spec[2],Size=UDim2.fromOffset(48,48),
                Position=UDim2.new(1,-70,1,spec[3]),TextSize=18,TextColor3=Color3.fromRGB(255,255,255),
                BackgroundColor3=Color3.fromRGB(25,25,25),BackgroundTransparency=.3,ZIndex=31},frame)
            create("UICorner",{CornerRadius=UDim.new(0,8)},button)
            local held=spec[4]
            button.InputBegan:Connect(function(input)
                if not stopped and V["Enable Fly"] and (input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1) then held[input]=true end
            end)
            button.InputEnded:Connect(function(input)held[input]=nil end)
        end
    end
    local function clearSprintTrail()
        if speed.trail then pcall(function()speed.trail:Destroy()end);speed.trail=nil end
        if speed.left then pcall(function()speed.left:Destroy()end);speed.left=nil end
        if speed.right then pcall(function()speed.right:Destroy()end);speed.right=nil end
        speed.trailRoot=nil
    end
    local windowFocused = true
    local function isSprintBindingHeld()
        if not windowFocused or AngelHub.listening or userInputService:GetFocusedTextBox() then return false end
        local keyName = V["Sprint Key Value"]
        if type(keyName) ~= "string" or keyName == "" then return false end
        if type(userInputService.IsKeyDown) == "function" then
            local okKey, keyEnum = pcall(function() return Enum.KeyCode[keyName] end)
            if okKey and keyEnum then
                local okDown, down = pcall(userInputService.IsKeyDown, userInputService, keyEnum)
                if okDown and down == true then return true end
            end
        end
        if type(userInputService.IsMouseButtonPressed) == "function" then
            local okBtn, btnEnum = pcall(function() return Enum.UserInputType[keyName] end)
            if okBtn and btnEnum then
                local okDown, down = pcall(userInputService.IsMouseButtonPressed, userInputService, btnEnum)
                if okDown and down == true then return true end
            end
        end
        return false
    end
    local function sprintHeld()
        return mm2 and ((speed.sprintKey~=nil and speed.sprintKey==V["Sprint Key Value"]) or isSprintBindingHeld() or next(speed.touch)~=nil)
    end
    local function updateSprintTrail(root,moving)
        if speed.trailRoot~=root then clearSprintTrail() end
        if not speed.trail then
            local left=Instance.new("Attachment");speed.left=left;left.Name="AngelSprintLeft"
            left.Position=Vector3.new(-.8,-.5,.75);left.Parent=root
            local right=Instance.new("Attachment");speed.right=right;right.Name="AngelSprintRight"
            right.Position=Vector3.new(.8,-.5,.75);right.Parent=root
            local trail=Instance.new("Trail");speed.trail=trail;trail.Name="AngelSprintTail"
            trail.Attachment0=left;trail.Attachment1=right
            trail.Color=ColorSequence.new(Color3.fromRGB(255,220,55),Color3.fromRGB(175,115,20))
            trail.Lifetime=.38;trail.LightEmission=.25;trail.FaceCamera=true
            trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.2),NumberSequenceKeypoint.new(1,1)})
            trail.Parent=root;speed.trailRoot=root
        end
        speed.trail.Enabled=moving
    end
    local function stopSprintIfReleased()
        if sprintHeld() then return end
        clearSprintTrail()
        if not V["Enable Speed"] then restoreSpeed();releaseVelocity(speed) end
    end
    local function speedStep(dt)
        local sprint=sprintHeld()
        if not V["Enable Speed"] and not sprint then restoreSpeed();releaseVelocity(speed);clearSprintTrail();return end
        if V["Enable Fly"] then restoreSpeed();releaseVelocity(speed);clearSprintTrail();return end
        local character,humanoid,root=parts()
        if not character or root.Anchored or humanoid.Sit or humanoid.SeatPart then
            restoreSpeed();releaseVelocity(speed);clearSprintTrail();return
        end
        local move=humanoid.MoveDirection
        if sprint then updateSprintTrail(root,move.Magnitude>.05) else clearSprintTrail() end
        -- The MM2 sprint action also works with Speed OFF; release restores the prior WalkSpeed.
        if not V["Enable Speed"] then
            releaseVelocity(speed)
            local baseline=speed.humanoid==humanoid and speed.oldWalk or humanoid.WalkSpeed
            writeSpeed(humanoid,math.max(tonumber(baseline) or 16,30))
            return
        end
        local mode=V["Speed Mode"]
        local value=math.clamp(number("Speed Value",54),-10000,250)
        if sprint then value=math.max(value,30) end
        if V["Speed Auto Jump"] and move.Magnitude>.01 and humanoid.FloorMaterial~=Enum.Material.Air then humanoid.Jump=true end
        if mode=="WalkSpeed" and value>=0 then releaseVelocity(speed);writeSpeed(humanoid,value);return end
        -- Character controllers can overwrite physics velocity each frame. Keep
        -- a matching local WalkSpeed while using positive Velocity, too; restore
        -- the previous value on disable, mode change, respawn or Fly priority.
        if mode=="Velocity" and value>=0 then writeSpeed(humanoid,value) else restoreSpeed() end
        local target=Vector3.new(move.X*value,0,move.Z*value)
        local response=math.max(number("Speed Response",1),.05)
        local braking=math.max(number("Speed Braking",.2),0)
        local rate=move.Magnitude>.01 and 12*response or (braking<=.001 and 10000 or 1/braking)
        speed.velocity=speed.velocity:Lerp(target,1-math.exp(-rate*dt))
        local desired=speed.velocity
        if V["Speed Wall Check"] then desired=slide(character,root,desired,dt) end
        if skipBurst(speed,dt,number("Speed Burst Delay",.1)) then return end
        if mode=="CFrame" then
            releaseVelocity(speed);speed.velocity=desired
            root.CFrame=root.CFrame+desired*dt
        else
            local y=V["Speed Keep Vertical"] and root.AssemblyLinearVelocity.Y or 0
            applyVelocity(speed,root,Vector3.new(desired.X,y,desired.Z),true)
        end
    end
    local function flyStep(dt)
        if not V["Enable Fly"] then return end
        local character,humanoid,root=parts()
        if not character or root.Anchored or humanoid.Sit or humanoid.SeatPart then
            releaseVelocity(fly);removePlatform();fly.hoverY=nil;clearFlyInput();return
        end
        local up=next(fly.up)~=nil;local down=next(fly.down)~=nil
        local vertical=(up and 1 or 0)-(down and 1 or 0)
        local move=humanoid.MoveDirection
        local flat=Vector3.new(move.X,0,move.Z)
        if flat.Magnitude>1 then flat=flat.Unit end
        local h=math.clamp(number("Fly Horizontal Speed",173),-10000,250)
        local v=math.clamp(number("Fly Vertical Speed",60),-10000,250)
        local desired=flat*h+Vector3.new(0,vertical*v,0)
        local float=V["Fly Float"]
        if float=="Hover" and vertical==0 then
            fly.hoverY=fly.hoverY or root.Position.Y
            desired=Vector3.new(desired.X,math.clamp((fly.hoverY-root.Position.Y)*8,-math.abs(v),math.abs(v)),desired.Z)
        else fly.hoverY=nil end
        local alpha=1-math.exp(-10*math.max(number("Fly Response Multiplier",1),.05)*dt)
        fly.velocity=fly.velocity:Lerp(desired,alpha)
        local velocity=fly.velocity
        if V["Fly Wall Check"] then velocity=slide(character,root,velocity,dt) end
        if float=="Platform" then
            if not fly.platform then
                local platform=Instance.new("Part");platform.Name="AngelFlyPlatform";platform.Size=Vector3.new(6,1,6)
                platform.Transparency=1;platform.Anchored=true;platform.CanCollide=true;platform.CanTouch=false;platform.CanQuery=false
                platform.Parent=workspace;fly.platform=platform
            end
            fly.platform.CFrame=CFrame.new(root.Position-Vector3.new(0,humanoid.HipHeight+root.Size.Y/2+.5,0))
        else removePlatform() end
        if V["Fly Face Camera"] and workspace.CurrentCamera then
            local look=workspace.CurrentCamera.CFrame.LookVector;local direction=Vector3.new(look.X,0,look.Z)
            if direction.Magnitude>.001 then root.CFrame=CFrame.lookAt(root.Position,root.Position+direction) end
        end
        if skipBurst(fly,dt,number("Fly Burst Interval",.2)) then return end
        if V["Fly Method"]=="CFrame" then
            applyVelocity(fly,root,Vector3.zero,false)
            root.CFrame=root.CFrame+velocity*dt
        else applyVelocity(fly,root,velocity,false) end
    end
    local function restoreWorldGravity()
        if gravity.applied~=nil then pcall(function()
            if workspace.Gravity==gravity.applied then workspace.Gravity=gravity.before end
        end) end
        gravity.applied=nil;gravity.before=nil
    end
    local function clearForce()
        if gravity.force then pcall(function()gravity.force:Destroy()end);gravity.force=nil end
        if gravity.attachment then pcall(function()gravity.attachment:Destroy()end);gravity.attachment=nil end
    end
    local function gravityStep()
        if not V["Enable Gravity"] then return end
        local value=math.clamp(number("Gravity Value",initialGravity),-500,500)
        if V["Gravity Method"]~="Force" then
            clearForce()
            if gravity.applied==nil or workspace.Gravity~=gravity.applied then gravity.before=workspace.Gravity end
            if workspace.Gravity~=value then workspace.Gravity=value end
            gravity.applied=value
        else
            restoreWorldGravity()
            local _,_,root=parts()
            if not root or root.Anchored then clearForce();return end
            if not gravity.attachment or gravity.attachment.Parent~=root then
                clearForce()
                local attachment=Instance.new("Attachment");attachment.Name="AngelGravityAtt";attachment.Parent=root
                gravity.attachment=attachment
                local force=Instance.new("VectorForce");force.Name="AngelGravityForce";force.Attachment0=attachment
                force.RelativeTo=Enum.ActuatorRelativeTo.World;force.ApplyAtCenterOfMass=true;force.Parent=root
                gravity.attachment,gravity.force=attachment,force
            end
            gravity.force.Force=Vector3.new(0,root.AssemblyMass*(workspace.Gravity-value),0)
        end
    end
    local oldFly=AngelHub.setters["Enable Fly"]
    AngelHub.setters["Enable Fly"]=function(value)
        local on=value==true and not stopped
        oldFly(on);releaseVelocity(fly);removePlatform();clearFlyInput();fly.hoverY=nil;fly.burst=0
        if on then makeButtons() else removeButtons() end
    end
    local oldSpeed=AngelHub.setters["Enable Speed"]
    AngelHub.setters["Enable Speed"]=function(value)
        oldSpeed(value==true and not stopped);restoreSpeed();releaseVelocity(speed);speed.burst=0
    end
    for _,name in ipairs({"Fly Up Key Value","Fly Down Key Value","Sprint Key Value"}) do
        local old=AngelHub.setters[name]
        if old then AngelHub.setters[name]=function(value)
            old(value)
            if name=="Sprint Key Value" then speed.sprintKey=nil;table.clear(speed.touch);stopSprintIfReleased()
            else clearFlyInput() end
        end end
    end
    local oldGravity=AngelHub.setters["Enable Gravity"]
    AngelHub.setters["Enable Gravity"]=function(value)
        oldGravity(value==true and not stopped);clearForce();restoreWorldGravity()
    end
    AngelHub.resetGravity=function()
        if stopped then return end
        AngelHub.setters["Gravity Value"](initialGravity)
        if not V["Enable Gravity"] then workspace.Gravity=initialGravity end
    end
    if mm2 and userInputService.TouchEnabled then
        local button=create("TextButton",{Name="AngelHubSprintButton",Text="SPRINT",Size=UDim2.fromOffset(72,48),
            Position=UDim2.new(1,-158,1,-96),TextSize=14,TextColor3=Color3.fromRGB(255,255,255),
            BackgroundColor3=Color3.fromRGB(25,25,25),BackgroundTransparency=.3,ZIndex=31},screenGui)
        create("UICorner",{CornerRadius=UDim.new(0,8)},button)
        button.InputBegan:Connect(function(input)
            if not stopped and (input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1) then speed.touch[input]=true end
        end)
        button.InputEnded:Connect(function(input)speed.touch[input]=nil;stopSprintIfReleased() end)
    end
    connectInput(userInputService.InputBegan,function(input,processed)
        windowFocused=true
        if stopped or AngelHub.listening or userInputService:GetFocusedTextBox() then return end
        local isKeyboard=input.UserInputType==Enum.UserInputType.Keyboard
        local name=(isKeyboard and input.KeyCode and input.KeyCode.Name) or (input.UserInputType and input.UserInputType.Name)
        if not name or name=="" or name=="Unknown" then return end
        if mm2 and name==V["Sprint Key Value"] then speed.sprintKey=name end
        if processed or not isKeyboard then return end
        if V["Enable Fly"] and name==V["Fly Up Key Value"] then fly.up[input.KeyCode]=true end
        if V["Enable Fly"] and name==V["Fly Down Key Value"] then fly.down[input.KeyCode]=true end
    end)
    connectInput(userInputService.InputEnded,function(input)
        local keyName=input.KeyCode and input.KeyCode.Name
        local typeName=input.UserInputType and input.UserInputType.Name
        if input.KeyCode then
            fly.up[input.KeyCode]=nil;fly.down[input.KeyCode]=nil
        end
        if speed.sprintKey and (keyName==speed.sprintKey or typeName==speed.sprintKey) then
            speed.sprintKey=nil;stopSprintIfReleased()
        end
        fly.up[input]=nil;fly.down[input]=nil
        if speed.touch[input] then speed.touch[input]=nil;stopSprintIfReleased() end
    end)
    local function clearKeys()windowFocused=false;clearFlyInput();speed.sprintKey=nil;table.clear(speed.touch);stopSprintIfReleased() end
    connectInput(userInputService.WindowFocusReleased,clearKeys)
    if userInputService.WindowFocused then connectInput(userInputService.WindowFocused,function()windowFocused=true end) end
    connectInput(userInputService.TextBoxFocused,function()clearFlyInput();speed.sprintKey=nil;table.clear(speed.touch);stopSprintIfReleased() end)
    local function runMovement(step,name,dt)
        if not V[name] then return end
        local ok,err=pcall(step,dt)
        if not ok then warn("Angel Hub "..name..": "..tostring(err));AngelHub.setters[name](false) end
    end
    local wasSprinting=false
    connectInput(run.Heartbeat,function(dt)
        if stopped then return end
        dt=math.clamp(tonumber(dt) or 0,0,.1)
        if dt<=0 then return end
        local sprinting=sprintHeld()
        if V["Enable Speed"] or sprinting then
            local ok,err=pcall(speedStep,dt)
            if not ok then
                warn("Angel Hub Speed/Sprint: "..tostring(err));speed.sprintKey=nil;table.clear(speed.touch)
                clearSprintTrail();AngelHub.setters["Enable Speed"](false)
            end
        elseif wasSprinting then
            stopSprintIfReleased()
        end
        wasSprinting=sprinting
        runMovement(flyStep,"Enable Fly",dt)
        runMovement(gravityStep,"Enable Gravity",dt)
    end)
    screenGui.Destroying:Connect(function()
        stopped=true;clearKeys();removeButtons();removePlatform();releaseVelocity(fly);releaseVelocity(speed)
        clearSprintTrail();restoreSpeed();clearForce();restoreWorldGravity();AngelHub.resetGravity=nil
    end)
end


-- Standalone collision shield, backed by the Wurst MM2-independent module.
local function installAntiFlingFeatures(screenGui)
    local V=AngelHub.values
    local run=game:GetService("RunService")
    local connections, options = {}, {}
    local stopped=false
    local host={Players=playersService, LocalPlayer=localPlayer, workspace=workspace, featureConnections=connections}
    host.getCharacterParts=function()
        local character=localPlayer.Character
        return character, character and character:FindFirstChildOfClass("Humanoid"), character and character:FindFirstChild("HumanoidRootPart")
    end
    host.TaskManager={Connect=function(_,callback)
        return run.Heartbeat:Connect(function(dt) if not stopped then callback(dt) end end)
    end}
    host.disconnectFeatureConnection=function(key)
        local connection=connections[key]
        if connection then connection:Disconnect();connections[key]=nil end
    end
    host.createUniversalFeature=function(_,_,_,toggle)return {toggle=toggle} end
    host.addToggleOption=function(_,name,_,callback)options[name]=callback end
    host.addFeatureTooltip=function()end
    local framework={GetModule=function() return nil end}
    local activity={isActive=function(name)
        return (name=="fling" and AngelHub.mm2FlingBusy==true) or (name=="walkfling" and V["Walk Fling"]==true)
    end}
    local Shield=(function()
type Runtime = {
    framework: any,
    entity: any,
    host: any,
    services: any,
}

local Module = {
    Name = "AntiFling",
    PlaceId = 0,
    Events = {} :: {[string]: any},
    Initialized = false,
}

local activeCleanup: (() -> ())? = nil

function Module.init(context: Runtime): any
    local host: any = context.host
    local services: any = context.services
    local activity: any = services and services.activity
    local framework: any = context.framework
    local players: any = host.Players
    local localPlayer: any = host.LocalPlayer
    local world: any = host.workspace or workspace
    local featureConnections: any = host.featureConnections
    local disconnect: any = host.disconnectFeatureConnection

    local enabled: boolean = false
    local playerShield: boolean = true
    local impactShield: boolean = true
    local feature: any = nil
    local character: Model? = nil
    local links: {[BasePart]: {[BasePart]: any}} = {}
    local hazardSeen: {[BasePart]: number} = setmetatable({}, {__mode = "k"}) :: any
    local nextScan: number = 0
    local dangerUntil: number = 0
    local suspended: boolean = false
    local warnedOverlap: boolean = false

    -- Limits are deliberately conservative. The shield is local physics, not
    -- server authority; do not change other people's CanCollide or global groups.
    local SCAN_INTERVAL: number = 0.15
    local RADIUS: number = 30
    local HAZARD_HOLD: number = 0.75
    local LINEAR_LIMIT: number = 80
    local SURFACE_LIMIT: number = 70
    local MAX_LINKS: number = 2048
    local MAX_PARTS: number = 200

    local function isBusy(): boolean
        return activity ~= nil and type(activity.isActive) == "function"
            and (activity.isActive("fling") or activity.isActive("walkfling"))
    end

    local function destroyLinks(): ()
        for _, perLocal: {[BasePart]: any} in pairs(links) do
            for _, constraint: any in pairs(perLocal) do
                pcall(function(): () constraint:Destroy() end)
            end
        end
        table.clear(links)
        table.clear(hazardSeen)
        dangerUntil = 0
    end

    local function isToolPart(part: Instance): boolean
        local ok: boolean, result: any = pcall(function(): any
            return part:FindFirstAncestorOfClass("Tool")
        end)
        return ok and result ~= nil
    end

    local function listBodyParts(model: Model?, onlyCollidable: boolean): {BasePart}
        local parts: {BasePart} = {}
        if not model or not model.Parent then return parts end
        local ok: boolean, descendants: any = pcall(function(): any return model:GetDescendants() end)
        if not ok or type(descendants) ~= "table" then return parts end
        for _, object: Instance in ipairs(descendants) do
            if object:IsA("BasePart") and not isToolPart(object) then
                local part: BasePart = object :: BasePart
                if not onlyCollidable or part.CanCollide then table.insert(parts, part) end
            end
        end
        return parts
    end

    local function fastPart(part: BasePart, scale: number?): boolean
        local multiplier: number = scale or 1
        local radius: number = math.min(part.Size.Magnitude * 0.5, 20)
        return part.AssemblyLinearVelocity.Magnitude > LINEAR_LIMIT * multiplier
            or part.AssemblyAngularVelocity.Magnitude * radius > SURFACE_LIMIT * multiplier
    end

    local function supportAssembly(root: BasePart, humanoid: Humanoid, owner: Model): (BasePart?, boolean)
        local ok: boolean, result: any = pcall(function(): any
            local params: RaycastParams = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {owner}
            params.IgnoreWater = true
            params.RespectCanCollide = true
            local distance: number = math.max(4, (tonumber(humanoid.HipHeight) or 2) + root.Size.Y * 0.5 + 2)
            return world:Raycast(root.Position, Vector3.new(0, -distance, 0), params)
        end)
        if not ok then return nil, false end
        local ground: any = result and result.Instance
        if ground and ground:IsA("BasePart") then
            return ground.AssemblyRootPart or ground, true
        end
        return nil, true
    end

    local function synchronize(owner: Model, humanoid: Humanoid, root: BasePart, now: number): ()
        local ownParts: {BasePart} = listBodyParts(owner, true)
        local desired: {[BasePart]: boolean} = {}
        local candidates: {any} = {}
        local characterModels: {[Model]: boolean} = {}
        local roster: any = players:GetPlayers()

        -- Track every visible player body, not the shared world collision group.
        -- Nearest bodies get the bounded constraint budget first on large servers.
        for _, player: Player in ipairs(roster) do
            local other: Model? = player ~= localPlayer and player.Character or nil
            if other and other ~= owner and other.Parent then
                characterModels[other] = true
                local otherRoot: BasePart? = other:FindFirstChild("HumanoidRootPart") :: BasePart?
                local distance: number = otherRoot and (otherRoot.Position - root.Position).Magnitude or math.huge
                table.insert(candidates, {model = other, distance = distance,
                    parts = if playerShield then listBodyParts(other, false) else {}})
            end
        end
        table.sort(candidates, function(a: any, b: any): boolean return a.distance < b.distance end)
        if playerShield then
            for _, candidate: any in ipairs(candidates) do
                for _, part: BasePart in ipairs(candidate.parts) do
                    desired[part] = true
                    if candidate.distance <= RADIUS and fastPart(part, nil) then
                        dangerUntil = math.max(dangerUntil, now + HAZARD_HOLD)
                    end
                end
            end
        end

        -- The query is local and bounded. Anchored geometry, the supporting
        -- platform/assembly, seats and tools keep their normal interactions.
        -- A fast loose part is suppressed only briefly while it remains risky.
        if impactShield and not humanoid.Sit and not humanoid.SeatPart then
            local overlap: any = nil
            pcall(function(): ()
                overlap = OverlapParams.new()
                overlap.FilterType = Enum.RaycastFilterType.Exclude
                overlap.FilterDescendantsInstances = {owner}
                overlap.MaxParts = MAX_PARTS
                overlap.RespectCanCollide = true
            end)
            local ok: boolean, nearby: any = pcall(function(): any
                return world:GetPartBoundsInRadius(root.Position, RADIUS, overlap)
            end)
            if not ok or type(nearby) ~= "table" then
                if not warnedOverlap and type(host.notify) == "function" then
                    warnedOverlap = true
                    host.notify("Anti Fling: moving-object scan unavailable; player protection remains active.")
                end
            else
                local floorAssembly: BasePart?, floorChecked: boolean = supportAssembly(root, humanoid, owner)
                if not floorChecked then table.clear(hazardSeen) end
                for _, instance: Instance in ipairs(if floorChecked then nearby else {}) do
                    if instance:IsA("BasePart") then
                        local part: BasePart = instance :: BasePart
                        local isCharacterPart: boolean = false
                        local ancestor: Instance? = part.Parent
                        while ancestor and ancestor ~= world do
                            if characterModels[ancestor :: any] then isCharacterPart = true break end
                            ancestor = ancestor.Parent
                        end
                        local inOwner: boolean = part:IsDescendantOf(owner)
                        local isTool: boolean = isToolPart(part)
                        local assembly: BasePart? = part.AssemblyRootPart or part
                        -- Ordinary weapon/tools remain interactive. An extreme
                        -- spinning/flying handle is treated as a hazard, at 3x
                        -- the loose-object threshold, only while it is nearby.
                        if part.Parent and part.CanCollide and not part.Anchored and not inOwner
                            and (not isCharacterPart or isTool)
                            and (not floorAssembly or assembly ~= floorAssembly)
                            and fastPart(part, if isTool then 3 else nil) then
                            hazardSeen[part] = now
                            dangerUntil = math.max(dangerUntil, now + HAZARD_HOLD)
                        end
                    end
                end
            end
            for part: BasePart, seen: number in pairs(hazardSeen) do
                if not part.Parent or now - seen > HAZARD_HOLD then
                    hazardSeen[part] = nil
                else
                    desired[part] = true
                end
            end
        else
            table.clear(hazardSeen)
        end

        -- Allocate the finite budget afresh in priority order: newly dangerous
        -- objects first, then nearest players. Otherwise 2,048 older/farther
        -- links could permanently starve a new incoming threat.
        local ordered: {BasePart} = {}
        local included: {[BasePart]: boolean} = {}
        local function include(part: BasePart): ()
            if desired[part] and part.Parent and not included[part] then
                included[part] = true
                table.insert(ordered, part)
            end
        end
        local hazards: {BasePart} = {}
        for part: BasePart in pairs(hazardSeen) do table.insert(hazards, part) end
        table.sort(hazards, function(a: BasePart, b: BasePart): boolean
            return (a.Position - root.Position).Magnitude < (b.Position - root.Position).Magnitude
        end)
        for _, part: BasePart in ipairs(hazards) do include(part) end
        if playerShield then
            for _, candidate: any in ipairs(candidates) do
                for _, part: BasePart in ipairs(candidate.parts) do include(part) end
            end
        end
        local accepted: {[BasePart]: {[BasePart]: boolean}} = {}
        local allocated: number = 0
        for _, other: BasePart in ipairs(ordered) do
            if allocated >= MAX_LINKS then break end
            local perLocal: {[BasePart]: boolean} = {}
            for _, own: BasePart in ipairs(ownParts) do
                if allocated >= MAX_LINKS then break end
                if own ~= other then
                    perLocal[own] = true
                    allocated += 1
                end
            end
            if next(perLocal) then accepted[other] = perLocal end
        end
        -- Remove old or lower-priority pairs before filling the new budget.
        for other: BasePart, perLocal: {[BasePart]: any} in pairs(links) do
            local wanted: {[BasePart]: boolean}? = accepted[other]
            for own: BasePart, constraint: any in pairs(perLocal) do
                if not wanted or not wanted[own] or not own.Parent or not other.Parent then
                    pcall(function(): () constraint:Destroy() end)
                    perLocal[own] = nil
                end
            end
            if next(perLocal) == nil then links[other] = nil end
        end
        for other: BasePart, wanted: {[BasePart]: boolean} in pairs(accepted) do
            local perLocal: {[BasePart]: any} = links[other] or {}
            links[other] = perLocal
            for own: BasePart in pairs(wanted) do
                if not perLocal[own] then
                    local ok: boolean, constraint: any = pcall(function(): any
                        local link: NoCollisionConstraint = Instance.new("NoCollisionConstraint")
                        link.Part0, link.Part1 = own, other
                        link.Parent = own
                        return link
                    end)
                    if ok and constraint then perLocal[own] = constraint end
                end
            end
            if next(perLocal) == nil then links[other] = nil end
        end
    end

    local function step(): ()
        if not enabled then return end
        local owner: Model?, humanoid: Humanoid?, root: BasePart? = host.getCharacterParts()
        if owner ~= character then
            destroyLinks()
            character = owner
            nextScan = 0
        end
        if not owner or not humanoid or not root or not owner.Parent or humanoid.Health <= 0 then
            destroyLinks()
            return
        end
        if isBusy() then
            if not suspended then destroyLinks() end
            suspended = true
            return
        end
        if suspended then suspended = false nextScan = 0 end
        local now: number = os.clock()
        if now >= nextScan then
            nextScan = now + SCAN_INTERVAL
            local ok: boolean, err: any = pcall(synchronize, owner, humanoid, root, now)
            if not ok then
                -- A streaming object may disappear during the scan. Retry on
                -- the next interval, without leaving partial constraints stuck.
                destroyLinks()
                if type(host.warn) == "function" then host.warn("Anti Fling: " .. tostring(err)) end
            end
        end
        if now > dangerUntil or root.Anchored or humanoid.Sit or humanoid.SeatPart then return end
        -- Emergency damping is only armed by a nearby extreme mover. Normal
        -- sprinting, jumps, vehicles and game launch pads are not capped merely
        -- because this feature is on.
        local walkSpeed: number = math.max(16, tonumber(humanoid.WalkSpeed) or 16)
        local speed: any = framework and framework:GetModule("Speed Hack")
        if speed and speed.Enabled and speed.Options.Speed then
            walkSpeed = math.max(walkSpeed, tonumber(speed.Options.Speed.Value) or 0)
        end
        local jumpPower: number = math.max(50, tonumber(humanoid.JumpPower) or 50)
        local velocity: Vector3 = root.AssemblyLinearVelocity
        local planar: Vector3 = Vector3.new(velocity.X, 0, velocity.Z)
        local limit: number = math.max(120, walkSpeed * 4)
        local riseLimit: number = math.max(180, jumpPower * 4)
        local nextVelocity: Vector3 = velocity
        local changed: boolean = false
        if planar.Magnitude > limit then
            local move: Vector3 = humanoid.MoveDirection
            local direction: Vector3 = move.Magnitude > 0.05 and move.Unit * walkSpeed or Vector3.zero
            nextVelocity = Vector3.new(direction.X, nextVelocity.Y, direction.Z)
            changed = true
        end
        if nextVelocity.Y > riseLimit then
            nextVelocity = Vector3.new(nextVelocity.X, riseLimit, nextVelocity.Z)
            changed = true
        end
        pcall(function(): ()
            if root.AssemblyAngularVelocity.Magnitude > 25 then
                root.AssemblyAngularVelocity = Vector3.zero
            end
            if changed then root.AssemblyLinearVelocity = nextVelocity end
        end)
    end

    local function toggleAntiFling(value: boolean): ()
        enabled = value == true
        disconnect("AntiFling")
        destroyLinks()
        character = nil
        nextScan = 0
        suspended = false
        if enabled then
            featureConnections.AntiFling = host.TaskManager:Connect(step, nil, "Anti Fling")
        end
    end

    feature = host.createUniversalFeature(
        "Anti Fling",
        "Collision Shield: local player and extreme-object protection",
        2,
        toggleAntiFling,
        {categoryName = "Utilities"}
    )
    host.addToggleOption(feature, "Player Shield", true, function(value: boolean): ()
        playerShield = value == true
        nextScan = 0
        if not playerShield and not impactShield then destroyLinks() end
    end, "Prevent local physical collisions with other character bodies without changing their collision settings.")
    host.addToggleOption(feature, "Impact Shield", true, function(value: boolean): ()
        impactShield = value == true
        nextScan = 0
        if not playerShield and not impactShield then destroyLinks() end
    end, "Temporarily avoid nearby extreme-speed loose objects; support platforms, seated vehicles and ordinary tools are left alone.")
    host.addFeatureTooltip(feature,
        "Collision Shield only changes local collision pairs. Extremely fast/streamed objects and server-owned physics can still launch you.")

    activeCleanup = function(): ()
        toggleAntiFling(false)
    end
    Module.Initialized = true
    return feature
end

function Module.destroy(): ()
    if activeCleanup then pcall(activeCleanup) end
    activeCleanup = nil
    Module.Initialized = false
end

return Module

    end)()
    local feature=Shield.init({host=host, framework=framework, services={activity=activity}})
    AngelHub.suspendAntiFling=function()
        if not stopped and V["Anti Fling"] then feature.toggle(false);feature.toggle(true) end
    end
    for _,name in ipairs({"Player Shield","Impact Shield"}) do
        local old=AngelHub.setters[name]
        if old then AngelHub.setters[name]=function(value) old(value);options[name](V[name]==true) end end
        options[name](V[name]==true)
    end
    local old=AngelHub.setters["Anti Fling"]
    AngelHub.setters["Anti Fling"]=function(value)
        local on=not stopped and value==true
        old(on);feature.toggle(on)
    end
    screenGui.Destroying:Connect(function()stopped=true;Shield.destroy();AngelHub.suspendAntiFling=nil end)
end

-- Shared player collection and projection for ESP, Nametags and HP.
-- GUI primitives replace executor-only Drawing so the same path works on mobile.
local function installPlayerVisuals(screenGui)
    local V=AngelHub.values
    local isMM2=game.PlaceId==142823291
    local run=game:GetService("RunService")
    local stopped=false
    local pool={}
    local layer=create("Frame",{Name="AngelPlayerVisuals",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=true,ZIndex=3},screenGui)
    local selfText=create("TextLabel",{Name="AngelSelfHP",AnchorPoint=Vector2.new(.5,0),Size=UDim2.fromOffset(140,26),
        BackgroundTransparency=1,BorderSizePixel=0,Text="",Visible=false,Font=Enum.Font.SourceSansBold,
        TextStrokeTransparency=0,TextSize=18,ZIndex=5},layer)
    local dark=Color3.fromRGB(0,0,0)
    local gray=Color3.fromRGB(120,120,120)
    local white=Color3.fromRGB(235,235,235)
    local low,mid,high=Color3.fromRGB(255,70,70),Color3.fromRGB(255,220,60),Color3.fromRGB(85,255,85)
    local r6={{"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},{"Torso","Left Leg"},{"Torso","Right Leg"}}
    local r15={{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
        {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
        {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
        {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"}}
    local function rect(parent,name,transparency,z)
        return create("Frame",{Name=name,BackgroundTransparency=transparency or 0,BorderSizePixel=0,Visible=false,ZIndex=z or 4},parent)
    end
    local function label(parent,name,z)
        return create("TextLabel",{Name=name,BackgroundTransparency=1,BorderSizePixel=0,Text="",Visible=false,
            Font=Enum.Font.SourceSansBold,TextStrokeTransparency=0,TextColor3=white,ZIndex=z or 5},parent)
    end
    local function item()
        local frame=create("Frame",{Name="PlayerVisual",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false},layer)
        return {frame=frame}
    end
    local BOX_SLOTS=16
    local function ensureEsp(e)
        if e.edges then return end
        local frame=e.frame;e.edges={};e.shadows={};e.bones={}
        e.fill=rect(frame,"Fill",.88,3)
        addCorner(e.fill,2)
        for i=1,BOX_SLOTS do
            e.shadows[i]=rect(frame,"BoxOutline"..i,0,3);e.edges[i]=rect(frame,"Box"..i,0,4)
            addCorner(e.shadows[i],1);addCorner(e.edges[i],1)
        end
        for i=1,14 do e.bones[i]=rect(frame,"Bone"..i,0,4) end
        e.tracerShadow=rect(frame,"TracerOutline",0,3);e.tracer=rect(frame,"Tracer",0,4)
        addCorner(e.tracerShadow,1);addCorner(e.tracer,1)
    end
    local function ensureTag(e)
        if e.name then return end
        e.name=label(e.frame,"Name");e.detail=label(e.frame,"Details")
    end
    local function ensureHP(e)
        if e.hp then return end
        e.hpBack=rect(e.frame,"HPOutline",0,3);e.hp=rect(e.frame,"HPBar",0,4);e.hpText=label(e.frame,"HPText")
        addCorner(e.hpBack,1);addCorner(e.hp,1)
    end
    local function hideAll(list)for _,object in ipairs(list)do object.Visible=false end end
    local function hideEsp(e)
        if not e.edges then return end
        e.fill.Visible=false;e.tracer.Visible=false;e.tracerShadow.Visible=false
        hideAll(e.edges);hideAll(e.shadows);hideAll(e.bones)
    end
    local function hideTag(e)if e.name then e.name.Visible=false;e.detail.Visible=false end end
    local function hideHP(e)if e.hp then e.hp.Visible=false;e.hpBack.Visible=false;e.hpText.Visible=false end end
    local function remove(player)
        local entry=pool[player];pool[player]=nil
        if entry then entry.frame:Destroy() end
    end
    local function clear() for player in pairs(pool)do remove(player)end end
    local function line(obj,x1,y1,x2,y2,thickness,color)
        local dx,dy=x2-x1,y2-y1
        local length=math.sqrt(dx*dx+dy*dy)
        obj.AnchorPoint=Vector2.new(.5,.5);obj.Position=UDim2.fromOffset((x1+x2)*.5,(y1+y2)*.5)
        obj.Size=UDim2.fromOffset(length,thickness);obj.Rotation=math.deg(math.atan2(dy,dx))
        obj.BackgroundColor3=color;obj.Visible=length>.1
    end
    local function finite(n)return type(n)=="number" and n==n and math.abs(n)<1e7 end
    local function project(camera,position)
        local v=camera:WorldToViewportPoint(position)
        if v and finite(v.X) and finite(v.Y) and finite(v.Z) and v.Z>.1 then return v end
    end
    local function boxOf(camera,root,humanoid,viewport)
        local half=root.Size.Y*.5
        local isR6=humanoid.RigType==Enum.HumanoidRigType.R6
        local top=project(camera,root.Position+Vector3.new(0,(isR6 and 2 or 2.6)*half,0))
        local bottom=project(camera,root.Position-Vector3.new(0,isR6 and 3*half or (humanoid.HipHeight+half),0))
        if not top or not bottom then return end
        local height=math.floor(bottom.Y-top.Y+.5)
        if height<0 or height>4000 then return end
        height=math.max(4,height)
        local width=math.floor(height*.55+.5);local x=math.floor((top.X+bottom.X)*.5+.5)
        local y=math.floor(top.Y+.5)
        if x+width*.5<0 or x-width*.5>viewport.X or y+height<0 or y>viewport.Y then return end
        return {x=x-width*.5,y=y,w=width,h=height,cx=x}
    end
    local visibleCache=setmetatable({}, {__mode="k"})
    local function visible(player,character,root,camera)
        local now=os.clock();local cached=visibleCache[player]
        if cached and cached.character==character and now-cached.at<.1 then return cached.visible end
        local ok,result=pcall(function()
            local origin=camera.CFrame.Position
            local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.IgnoreWater=true
            local excluded={};if localPlayer.Character then table.insert(excluded,localPlayer.Character)end
            for _=1,8 do
                params.FilterDescendantsInstances=excluded
                local hit=workspace:Raycast(origin,root.Position-origin,params)
                if not hit then return true end
                local part=hit.Instance
                if part and part:IsDescendantOf(character) then return true end
                if part and part:IsA("BasePart") and part.Transparency>=.95 and not part.CanCollide then
                    table.insert(excluded,part)
                else return false end
            end
            return false
        end)
        local yes=ok and result==true
        visibleCache[player]={character=character,at=now,visible=yes}
        return yes
    end
    local function getRole(player,human)
        if not isMM2 then return nil end
        if human and human.Health<=0 then return "Dead" end
        return AngelHub.getMM2Role and AngelHub.getMM2Role(player) or nil
    end
    local function colour(role)
        return (role and V["Role Colours"] and V[role.." Colour"]) or white
    end
    local function allowed(role)
        return not role or V[role.." ESP"]~=false
    end
    local function health(humanoid)
        local n=tonumber(humanoid.Health) or 0;local max=tonumber(humanoid.MaxHealth) or 100
        if not finite(n) then n=0 end;if not finite(max) or max<=0 then max=100 end
        return math.max(0,n),math.clamp(n/max,0,1)
    end
    local function healthColor(f)return f<.5 and low:Lerp(mid,f*2) or mid:Lerp(high,(f-.5)*2)end
    local function setRect(obj,x,y,w,h,color)
        obj.Position=UDim2.fromOffset(x,y);obj.Size=UDim2.fromOffset(w,h);obj.BackgroundColor3=color;obj.Visible=true
    end
    -- Every style is a list of screen-space segments, so a new look is a new
    -- branch here and nothing else in the frame has to change.
    local function boxSegments(mode,x,y,w,h)
        local segments={}
        local function add(x1,y1,x2,y2)segments[#segments+1]={x1,y1,x2,y2}end
        if mode=="Off" then return segments end
        if mode=="Full" then
            add(x,y,x+w,y);add(x+w,y,x+w,y+h);add(x+w,y+h,x,y+h);add(x,y+h,x,y)
        elseif mode=="Brackets" then
            local cw,ch=math.max(4,w*.42),math.max(4,h*.26)
            add(x,y,x+cw,y);add(x,y,x,y+ch)
            add(x+w,y,x+w-cw,y);add(x+w,y,x+w,y+ch)
            add(x,y+h,x+cw,y+h);add(x,y+h,x,y+h-ch)
            add(x+w,y+h,x+w-cw,y+h);add(x+w,y+h,x+w,y+h-ch)
        elseif mode=="3D" then
            local ox,oy=w*.26,h*.2;local bx,by=x+ox,y-oy
            add(x,y,x+w,y);add(x+w,y,x+w,y+h);add(x+w,y+h,x,y+h);add(x,y+h,x,y)
            add(bx,by,bx+w,by);add(bx+w,by,bx+w,by+h);add(bx+w,by+h,bx,by+h);add(bx,by+h,bx,by)
            add(x,y,bx,by);add(x+w,y,bx+w,by);add(x+w,y+h,bx,by+h);add(x,y+h,bx,by+h)
        elseif mode=="Diamond" then
            local cx,cy=x+w*.5,y+h*.5
            add(cx,y,x+w,cy);add(x+w,cy,cx,y+h);add(cx,y+h,x,cy);add(x,cy,cx,y)
        elseif mode=="Circle" then
            local cx,cy=x+w*.5,y+h*.5;local rx,ry=w*.5,h*.5
            for i=0,BOX_SLOTS-1 do
                local a1=math.rad(i*360/BOX_SLOTS);local a2=math.rad((i+1)*360/BOX_SLOTS)
                add(cx+math.cos(a1)*rx,cy+math.sin(a1)*ry,cx+math.cos(a2)*rx,cy+math.sin(a2)*ry)
            end
        else
            local cw,ch=w*.3,h*.2
            add(x,y,x+cw,y);add(x,y,x,y+ch)
            add(x+w,y,x+w-cw,y);add(x+w,y,x+w,y+ch)
            add(x,y+h,x+cw,y+h);add(x,y+h,x,y+h-ch)
            add(x+w,y+h,x+w-cw,y+h);add(x+w,y+h,x+w,y+h-ch)
        end
        return segments
    end
    local function updateESP(e,b,character,human,camera,color,viewport)
        ensureEsp(e)
        local mode=V["ESP Boxes"] or "Corner";local thickness=math.clamp(tonumber(V["Box Thickness"]) or 1,1,5)
        local flat=(mode=="Full" or mode=="Corner" or mode=="Brackets" or mode=="3D")
        e.fill.Visible=V["Filled Box"]==true and flat
        if e.fill.Visible then
            setRect(e.fill,b.x,b.y,b.w,b.h,color)
            e.fill.BackgroundTransparency=math.clamp(tonumber(V["Fill Transparency"]) or .75,0,1)
        end
        local outline=V["Box Outline"]~=false
        local segments=boxSegments(mode,b.x,b.y,b.w,b.h)
        for i=1,BOX_SLOTS do
            local segment=segments[i]
            if segment then
                if outline then line(e.shadows[i],segment[1],segment[2],segment[3],segment[4],thickness+1,dark)
                else e.shadows[i].Visible=false end
                line(e.edges[i],segment[1],segment[2],segment[3],segment[4],thickness,color)
            else e.shadows[i].Visible=false;e.edges[i].Visible=false end
        end
        local bones=human.RigType==Enum.HumanoidRigType.R6 and r6 or r15
        for i=1,14 do
            local pair=V["Skeleton"] and bones[i]
            local a=pair and character:FindFirstChild(pair[1]);local bpart=pair and character:FindFirstChild(pair[2])
            local p1=a and a:IsA("BasePart") and project(camera,a.Position)
            local p2=bpart and bpart:IsA("BasePart") and project(camera,bpart.Position)
            if p1 and p2 then line(e.bones[i],p1.X,p1.Y,p2.X,p2.Y,1,color)else e.bones[i].Visible=false end
        end
        local tracer=V["Tracers"] or "Off"
        if tracer~="Off" then
            local x0,y0=viewport.X*.5,viewport.Y*.5
            if tracer=="Bottom" then y0=viewport.Y
            elseif tracer=="Cursor" then
                local ok,mouse=pcall(function()return userInputService:GetMouseLocation()end)
                if ok and mouse then x0,y0=mouse.X,mouse.Y end
            end
            line(e.tracerShadow,x0,y0,b.cx,b.y+b.h,3,dark);line(e.tracer,x0,y0,b.cx,b.y+b.h,1,color)
        else e.tracer.Visible=false;e.tracerShadow.Visible=false end
    end
    local function updateTag(e,b,player,role,dist,color,viewport)
        ensureTag(e)
        local size=math.clamp(tonumber(V["Nametag Text Size"]) or 14,10,24)
        local name=V["Display Name"] and player.DisplayName or player.Name
        local detail={}
        if V["Account Name"] and name~=player.Name then table.insert(detail,"@"..player.Name)end
        if V["Show Role"] and role then table.insert(detail,role)end
        if V["Nametag Distance"] then table.insert(detail,math.floor(dist+.5).." studs")end
        local text=table.concat(detail,"  ·  ")
        local width=math.max(10,math.min(240,viewport.X-8));local height=size+(text~="" and size or 0)
        local cx=math.clamp(b.cx,width*.5,math.max(width*.5,viewport.X-width*.5))
        local y=math.clamp(b.y-height-4,2,math.max(2,viewport.Y-height))
        e.name.Position=UDim2.fromOffset(cx-width*.5,y);e.name.Size=UDim2.fromOffset(width,size+2)
        e.name.Text=name;e.name.TextSize=size;e.name.TextColor3=color;e.name.Visible=true
        e.detail.Visible=text~=""
        if text~="" then e.detail.Position=UDim2.fromOffset(cx-width*.5,y+size);e.detail.Size=UDim2.fromOffset(width,size)
            e.detail.Text=text;e.detail.TextSize=math.max(10,size-2);e.detail.TextColor3=Color3.fromRGB(190,190,190) end
    end
    local function updateHP(e,b,human,dt)
        ensureHP(e)
        local value,frac=health(human)
        if e.humanoid~=human then e.humanoid=human;e.fraction=frac end
        e.fraction+=(frac-e.fraction)*math.min(1,math.max(0,dt)*10)
        local fh=math.max(1,math.floor(b.h*e.fraction+.5));local c=healthColor(e.fraction)
        setRect(e.hpBack,b.x-7,b.y-1,5,b.h+2,dark);setRect(e.hp,b.x-6,b.y+b.h-fh,3,fh,c)
        e.hpText.Visible=V["HP Health Text"]==true
        if e.hpText.Visible then e.hpText.Position=UDim2.fromOffset(b.x-46,b.y+b.h-fh-6)
            e.hpText.Size=UDim2.fromOffset(36,14);e.hpText.Text=tostring(math.ceil(value));e.hpText.TextSize=11;e.hpText.TextColor3=c end
    end
    local function frame(dt)
        local cam=workspace.CurrentCamera;local any=V["Player ESP"] or V["Nametags"] or V["HP Players"]
        if not cam then for _,e in pairs(pool)do e.frame.Visible=false end;selfText.Visible=false;return end
        local vp=cam.ViewportSize
        if not vp or vp.X<1 or vp.Y<1 then return end
        local myChar=localPlayer.Character;local myRoot=myChar and myChar:FindFirstChild("HumanoidRootPart")
        local origin=cam.CFrame.Position
        local seen={}
        if any then for _,player in ipairs(playersService:GetPlayers())do
            if player~=localPlayer then
                local character=player.Character;local hum=character and character:FindFirstChildOfClass("Humanoid")
                local root=character and character:FindFirstChild("HumanoidRootPart")
                if character and character.Parent and hum and root and root:IsA("BasePart") then
                    local role=getRole(player,hum);local alive=hum.Health>0
                    local dist=(root.Position-origin).Magnitude
                    local b=allowed(role) and (alive or role=="Dead") and boxOf(cam,root,hum,vp)
                    if b then
                        local showESP=V["Player ESP"]
                        local showTag=V["Nametags"] and (V["Nametag Through Walls"] or visible(player,character,root,cam))
                        local showHP=V["HP Players"] and alive and (V["HP Through Walls"] or visible(player,character,root,cam))
                        if showESP or showTag or showHP then
                            seen[player]=true;local e=pool[player] or item();pool[player]=e;e.frame.Visible=true
                            local c=colour(role)
                            if showESP then
                                local espColor=c
                                if V["ESP Visibility Check"] and not visible(player,character,root,cam) then espColor=c:Lerp(gray,.55)end
                                updateESP(e,b,character,hum,cam,espColor,vp)
                            else hideEsp(e)end
                            if showTag then updateTag(e,b,player,role,dist,c,vp)else hideTag(e) end
                            if showHP then updateHP(e,b,hum,dt)else hideHP(e) end
                        end
                    end
                end
            end
        end end
        for player,e in pairs(pool)do if not seen[player]then e.frame.Visible=false end end
        local human=myChar and myChar:FindFirstChildOfClass("Humanoid")
        selfText.Visible=V["Self HP"]==true and human~=nil and human.Health>0
        if selfText.Visible then
            local hp,fraction=health(human);selfText.Text=tostring(math.ceil(hp));selfText.TextColor3=healthColor(fraction)
            selfText.TextSize=math.floor(18*math.clamp(tonumber(V["Self HP Scale"]) or 1,.8,1.6))
            selfText.Position=V["Self HP Position"]=="Bottom" and UDim2.new(.5,0,1,-110) or UDim2.new(.5,6,.5,30)
        end
    end
    local elapsed,lastWarning=0,-math.huge
    local signal=run.RenderStepped or run.Heartbeat
    connectInput(signal,function(dt)
        if stopped or not (V["Player ESP"] or V["Nametags"] or V["HP Players"] or V["Self HP"]) then return end
        elapsed+=math.max(0,tonumber(dt) or 0)
        if elapsed<1/60 then return end;local delta=elapsed;elapsed=0
        local ok,err=pcall(frame,delta)
        if not ok then
            for _,e in pairs(pool)do e.frame.Visible=false end;selfText.Visible=false
            local now=os.clock();if now-lastWarning>=5 then lastWarning=now;warn("Angel Hub player visuals: "..tostring(err))end
        end
    end)
    if playersService.PlayerRemoving then connectInput(playersService.PlayerRemoving,function(p)remove(p);visibleCache[p]=nil end)end
    for _,name in ipairs({"Player ESP","Nametags","HP Players","Self HP"})do
        local old=AngelHub.setters[name]
        if old then AngelHub.setters[name]=function(value)
            old(not stopped and value==true)
            if isMM2 and V[name] and AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles() end
            if not (V["Player ESP"] or V["Nametags"] or V["HP Players"]) then clear()
            else
                for _,e in pairs(pool)do
                    if not V["Player ESP"] then hideEsp(e)end
                    if not V["Nametags"] then hideTag(e) end
                    if not V["HP Players"] then hideHP(e) end
                end
            end
            if not V["Self HP"] then selfText.Visible=false end
            if not V[name] and AngelHub.releaseMM2Roles then AngelHub.releaseMM2Roles() end
        end end
    end
    screenGui.Destroying:Connect(function()stopped=true;clear();layer:Destroy()end)
end

local function installChams(screenGui)
    local V=AngelHub.values
    local mm2=game.PlaceId==142823291
    local run=game:GetService("RunService")
    local highlights,perks={},{}
    local stopped=false
    local elapsed=0
    local function remove(player)
        local item=highlights[player];highlights[player]=nil
        if item then pcall(function()item:Destroy()end) end
        local label=perks[player];perks[player]=nil;if label then pcall(function()label.billboard:Destroy()end) end
    end
    local function clearHighlights()
        for player,item in pairs(highlights)do
            highlights[player]=nil
            pcall(function()item:Destroy()end)
        end
    end
    local function clearPerks()
        for player,label in pairs(perks)do
            perks[player]=nil
            pcall(function()label.billboard:Destroy()end)
        end
    end
    local function clear()clearHighlights();clearPerks() end
    local function safeHighlightParent()
        return workspace.CurrentCamera or screenGui
    end
    local function safeBillboardParent()
        local ok,pg=pcall(function()return localPlayer:FindFirstChildOfClass("PlayerGui")end)
        return (ok and pg) or workspace.CurrentCamera or screenGui
    end
    local function update()
        local showChams=V["Chams"]==true
        local showPerk=mm2 and V["Chams Show Perk"]==true
        local seenChams,seenPerks={},{}
        for _,player in ipairs(playersService:GetPlayers())do
            local character=player.Character
            local human=character and character:FindFirstChildOfClass("Humanoid")
            if player~=localPlayer and character and character.Parent and human then
                local role=mm2 and ((human.Health<=0 and "Dead") or (AngelHub.getMM2Role and AngelHub.getMM2Role(player))) or nil
                local accepted=not role or V[role.." ESP"]~=false
                if accepted and (human.Health>0 or role=="Dead") then
                    if showChams then
                        seenChams[player]=true
                        local h=highlights[player]
                        if not h then h=Instance.new("Highlight");h.Name="AngelHubChams";h.Parent=safeHighlightParent();highlights[player]=h end
                        local color=(role and V["Role Colours"] and V[role.." Colour"]) or Color3.fromRGB(235,235,235)
                        h.Adornee=character;h.FillColor=color;h.OutlineColor=color
                        h.FillTransparency=math.clamp(tonumber(V["Chams Fill Transparency"]) or .5,0,1)
                        h.OutlineTransparency=math.clamp(tonumber(V["Chams Outline Transparency"]) or 0,0,1)
                        h.DepthMode=V["Chams Through Walls"] and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
                    end
                    local perk=showPerk and role=="Murderer" and AngelHub.getMM2Perk and AngelHub.getMM2Perk(player)
                    local head=perk and (character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart"))
                    if head and type(perk)=="string" and perk~="" then
                        seenPerks[player]=true
                        local item=perks[player]
                        if not item then
                            local billboard=Instance.new("BillboardGui");billboard.Name="AngelHubChamsPerk"
                            billboard.Size=UDim2.fromOffset(160,24);billboard.StudsOffset=Vector3.new(0,3,0)
                            billboard.AlwaysOnTop=true;billboard.Parent=safeBillboardParent()
                            local label=Instance.new("TextLabel");label.Name="Perk";label.Size=UDim2.fromScale(1,1)
                            label.BackgroundTransparency=1;label.TextColor3=Color3.fromRGB(255,255,255)
                            label.TextStrokeTransparency=0.3;label.Font=Enum.Font.SourceSansBold;label.TextSize=14;label.Parent=billboard
                            item={billboard=billboard,label=label};perks[player]=item
                        end
                        item.billboard.Adornee=head;item.label.Text=string.sub(perk,1,48)
                        item.billboard.AlwaysOnTop=(not showChams) or (V["Chams Through Walls"]==true)
                    end
                end
            end
        end
        for player in pairs(highlights)do if not seenChams[player]then local item=highlights[player];highlights[player]=nil;pcall(function()item:Destroy()end)end end
        for player in pairs(perks)do if not seenPerks[player]then local label=perks[player];perks[player]=nil;pcall(function()label.billboard:Destroy()end)end end
    end
    local old=AngelHub.setters["Chams"]
    AngelHub.setters["Chams"]=function(value)
        local on=not stopped and value==true;old(on);elapsed=.2
        if on then if mm2 and AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles() end
        else clearHighlights();if not V["Chams Show Perk"] then clearPerks() end;if AngelHub.releaseMM2Roles then AngelHub.releaseMM2Roles()end end
    end
    local oldPerk=AngelHub.setters["Chams Show Perk"]
    if oldPerk then
        AngelHub.setters["Chams Show Perk"]=function(value)
            local on=not stopped and value==true;oldPerk(on);elapsed=.2
            if on then if mm2 and AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles() end
            else clearPerks();if AngelHub.releaseMM2Roles then AngelHub.releaseMM2Roles()end end
        end
    end
    connectInput(run.Heartbeat,function(dt)
        if stopped or (not V["Chams"] and not (mm2 and V["Chams Show Perk"])) then return end
        elapsed+=math.max(tonumber(dt) or 0,0);if elapsed<.2 then return end;elapsed=0
        local ok,err=pcall(update)
        if not ok then warn("Angel Hub Chams: "..tostring(err));AngelHub.setters["Chams"](false)end
    end)
    if playersService.PlayerRemoving then connectInput(playersService.PlayerRemoving,remove)end
    screenGui.Destroying:Connect(function()stopped=true;clear()end)
end

-- MM2 pickup visualisation, adapted from the previous independent menu.
local function installCoinESP(screenGui)
    local V=AngelHub.values
    local isMM2=game.PlaceId==142823291
    local enabled={}
    local stopped=false
    local shooter={}
    function shooter.gameplay()
        local ok,rs=pcall(function()return game:GetService("ReplicatedStorage")end)
        local remotes=ok and rs and rs:FindFirstChild("Remotes")
        return remotes and remotes:FindFirstChild("Gameplay")
    end
    local function mm2Map()
        local candidates, fallback = workspace:GetChildren(), nil
        for _, model in ipairs(candidates) do
            local name = string.lower(model.Name)
            if model:IsA("Model") and not string.find(name, "lobby", 1, true)
                and not model:FindFirstChild("VotePad1") and not model:FindFirstChild("VotePads")
                and not model:FindFirstChild("VoteIcons") then
                if model:FindFirstChild("CoinContainer") or model:FindFirstChild("CoinAreas")
                    or model:FindFirstChild("Coins") or model:FindFirstChild("GunDrop") then return model end
                if not fallback and model:FindFirstChild("Spawns") then fallback = model end
            end
        end
        return fallback
    end
    AngelHub.findMM2Map=mm2Map
    local coinEsp = {}
    do
        local markers, connections = {}, {}
        local elapsed, dirty, serverFamily, activeMap, serverMap = 2, true, nil, nil, nil
        local familyOrder = {
            {"Egg", {"egg"}}, {"BeachBall", {"beachball", "beach ball"}},
            {"SnowToken", {"snowtoken", "snow token", "snowball", "snow ball"}},
            {"Candy", {"candy", "candies", "candied"}}, {"Heart", {"heart"}},
        }
        local function clear()
            for visual, box in pairs(markers) do
                markers[visual] = nil; pcall(function() box:Destroy() end)
            end
        end
        local function disconnect()
            for _, connection in ipairs(connections) do connection:Disconnect() end
            table.clear(connections)
        end
        local function workspaceFamily()
            local ok, name = pcall(function() return string.lower(tostring(workspace:GetAttribute("CurrentEvent") or "")) end)
            if ok then
                for _, pair in ipairs({{"halloween", "Candy"}, {"christmas", "SnowToken"}, {"summer", "BeachBall"}, {"easter", "Egg"}, {"valentine", "Heart"}}) do
                    if string.find(name, pair[1], 1, true) then return pair[2] end
                end
            end
            for _, pair in ipairs({{"isValentines", "Heart"}, {"isChristmas", "SnowToken"}, {"isChristmasEnding", "SnowToken"}, {"IsSummer", "BeachBall"}, {"IsEaster", "Egg"}}) do
                local success, active = pcall(function() return workspace:GetAttribute(pair[1]) end)
                if success and active == true then return pair[2] end
            end
            return nil
        end
        local function safeAdornmentParent()
            local okP, players = pcall(function() return game:GetService("Players") end)
            local lp = okP and players and players.LocalPlayer
            if lp then
                local okPg, pg = pcall(function() return lp:FindFirstChildOfClass("PlayerGui") end)
                if okPg and pg then return pg end
            end
            local okCg, cg = pcall(function() return game:GetService("CoreGui") end)
            if okCg and cg then return cg end
            return workspace.CurrentCamera or screenGui
        end
        local function resolveCoinPart(node)
            if not node then return nil end
            if node:IsA("BasePart") then return node end
            if node:IsA("Model") then
                local primary = node.PrimaryPart
                if primary and primary:IsA("BasePart") then return primary end
                local okChild, childPart = pcall(function() return node:FindFirstChildWhichIsA("BasePart", true) end)
                if okChild and childPart then return childPart end
                local okDesc, desc = pcall(function() return node:GetDescendants() end)
                if okDesc and type(desc) == "table" then
                    for _, d in ipairs(desc) do
                        if d:IsA("BasePart") then return d end
                    end
                end
            end
            return nil
        end
        local function familyOf(part, active, source)
            local names = {}
            if part and part.Name then table.insert(names, part.Name) end
            if source and source ~= part and source.Name then table.insert(names, source.Name) end
            local okD, desc = pcall(function() return (source or part):GetDescendants() end)
            if okD and type(desc) == "table" then
                for _, child in ipairs(desc) do table.insert(names, child.Name) end
            end
            if source and source ~= part then
                local okP, pDesc = pcall(function() return part:GetDescendants() end)
                if okP and type(pDesc) == "table" then
                    for _, child in ipairs(pDesc) do table.insert(names, child.Name) end
                end
            end
            local text = string.lower(table.concat(names, " "))
            for _, data in ipairs(familyOrder) do
                for _, phrase in ipairs(data[2]) do
                    if string.find(text, phrase, 1, true) then return data[1] end
                end
            end
            return active or "Coin"
        end
        local function usable(part, map)
            if not part or not part:IsA("BasePart") or not part:IsDescendantOf(map)
                or part:GetAttribute("Collected") == true or part:GetAttribute("Delete") == true then return false end
            local ancestor = part.Parent
            while ancestor and ancestor ~= map do
                if ancestor:FindFirstChildOfClass("Humanoid") then return false end
                if ancestor:GetAttribute("Collected") == true or ancestor:GetAttribute("Delete") == true then return false end
                ancestor = ancestor.Parent
            end
            return ancestor == map
        end
        function coinEsp.toggle(value)
            disconnect(); clear(); serverFamily = nil; activeMap, serverMap = nil, nil; elapsed, dirty = 2, true
            if not value then return end
            local gameplay = shooter.gameplay()
            local started = gameplay and gameplay:FindFirstChild("CoinsStarted")
            if started and started:IsA("RemoteEvent") then
                table.insert(connections, started.OnClientEvent:Connect(function(bags)
                    serverFamily, serverMap = nil, mm2Map()
                    if type(bags) == "table" then
                        for _, family in ipairs({"Coin", "Candy", "SnowToken", "BeachBall", "Egg", "Heart"}) do
                            if bags[family] ~= nil then serverFamily = family; break end
                        end
                    end
                    dirty = true
                end))
            end
            local ended = gameplay and gameplay:FindFirstChild("RoundEndFade")
            if ended and ended:IsA("RemoteEvent") then
                table.insert(connections, ended.OnClientEvent:Connect(function() serverFamily, serverMap = nil, nil; dirty = true end))
            end
        end
        function coinEsp.step(dt)
            if not isMM2 or not enabled["Coin ESP"] then return end
            elapsed += math.max(0, dt)
            if not dirty and elapsed < 1 then return end
            elapsed, dirty = 0, false
            local map = mm2Map()
            if map ~= activeMap then
                clear(); activeMap = map
                if serverMap ~= map then serverFamily, serverMap = nil, nil end
            end
            if not map then clear(); return end
            local active = serverFamily or workspaceFamily()
            local wanted = V["Coin In Use"] or "Auto (Server)"
            local found = {}
            local function consider(object)
                if not object then return end
                local source = object
                local visual = object
                if object.Name == "Coin_Server" or object.Name == "ServerCoinPart" then
                    local cv = object:FindFirstChild("CoinVisual")
                    if cv then
                        visual = resolveCoinPart(cv)
                        source = cv
                    elseif object:IsA("BasePart") then
                        visual = object
                    else
                        visual = resolveCoinPart(object)
                    end
                elseif object:IsA("Model") then
                    visual = resolveCoinPart(object)
                elseif not object:IsA("BasePart") then
                    return
                end
                if not visual or not usable(visual, map) or found[visual] then return end
                local family = familyOf(visual, active, source)
                if wanted ~= "All" and wanted ~= "Auto (Server)" and wanted ~= family then return end
                if wanted == "Auto (Server)" and active and active ~= family then return end
                found[visual] = true
                local box = markers[visual]
                if not box then
                    box = Instance.new("BoxHandleAdornment")
                    box.Name = "AngelHub_CoinMarker"; box.Adornee = visual; box.AlwaysOnTop = true; box.ZIndex = 5
                    box.Parent = safeAdornmentParent(); markers[visual] = box
                elseif not box.Parent then
                    box.Parent = safeAdornmentParent()
                end
                box.Color3 = V["Coin Colour"]
                box.Transparency = math.clamp(tonumber(V["Coin Transparency"]) or 0, 0, 1)
                local size = visual.Size
                if size and size.Magnitude < 0.05 then size = Vector3.new(1.5, 1.5, 1.5) end
                box.Size = size * 1.3
            end
            local ok, collection = pcall(function() return game:GetService("CollectionService") end)
            if ok and collection then
                for _, object in ipairs(collection:GetTagged("CoinVisual")) do consider(object) end
            end
            for _, object in ipairs(map:GetDescendants()) do
                if (object:IsA("BasePart") or object:IsA("Model")) and (object.Name == "CoinVisual" or object.Name == "Coin_Server"
                    or object.Name == "ServerCoinPart" or object:GetAttribute("CoinID") ~= nil) then consider(object) end
            end
            for visual, box in pairs(markers) do
                if not found[visual] then markers[visual] = nil; pcall(function() box:Destroy() end) end
            end
        end
        function coinEsp.cleanup() coinEsp.toggle(false) end
    end
    local old=AngelHub.setters["Coin ESP"]
    AngelHub.setters["Coin ESP"]=function(value)
        local on=isMM2 and not stopped and value==true
        old(on);enabled["Coin ESP"]=on;coinEsp.toggle(on)
    end
    connectInput(game:GetService("RunService").Heartbeat,function(dt)
        if not stopped and enabled["Coin ESP"] then
            local ok,err=pcall(coinEsp.step,math.max(0,tonumber(dt) or 0))
            if not ok then warn("Angel Hub Coin ESP: "..tostring(err));AngelHub.setters["Coin ESP"](false) end
        end
    end)
    screenGui.Destroying:Connect(function()stopped=true;coinEsp.cleanup();AngelHub.findMM2Map=nil end)
end

-- Universal utilities are independent of MM2 and restore only values they own.
local function installBasicUtilities(screenGui)
    local V=AngelHub.values
    local run=game:GetService("RunService")
    local lighting=game:GetService("Lighting")
    local stopped=false
    local groups={}
    local noclip=setmetatable({}, {__mode="k"})
    local noclipCharacter=nil
    local clockValue=nil
    local function restore(name)
        local group=groups[name];groups[name]=nil
        if not group then return end
        for property,entry in pairs(group.fields)do pcall(function()
            if group.object[property]==entry.applied then group.object[property]=entry.previous end
        end)end
    end
    local function apply(name,object,properties)
        local group=groups[name]
        if not object then restore(name);return end
        if group and group.object~=object then restore(name);group=nil end
        if not group then group={object=object,fields={}};groups[name]=group end
        for property,value in pairs(properties)do
            local entry=group.fields[property]
            if not entry then entry={previous=object[property]};group.fields[property]=entry
            elseif object[property]~=entry.applied then entry.previous=object[property] end
            object[property]=value;entry.applied=value
        end
    end
    local function releaseNoclip()
        for part,entry in pairs(noclip)do
            pcall(function()if part.CanCollide==entry.applied then part.CanCollide=entry.previous end end)
            noclip[part]=nil
        end
        noclipCharacter=nil
    end
    local function noClipStep(character)
        if character~=noclipCharacter then releaseNoclip();noclipCharacter=character end
        if not character then return end
        for _,part in ipairs(character:GetDescendants())do
            if part:IsA("BasePart") then
                local record=noclip[part]
                if not record then record={previous=part.CanCollide};noclip[part]=record
                elseif part.CanCollide~=record.applied then record.previous=part.CanCollide end
                part.CanCollide=false;record.applied=false
            end
        end
        for part,record in pairs(noclip)do
            if not part:IsDescendantOf(character) then
                pcall(function()if part.CanCollide==record.applied then part.CanCollide=record.previous end end)
                noclip[part]=nil
            end
        end
    end
    local function update(dt)
        local character=localPlayer.Character
        local human=character and character:FindFirstChildOfClass("Humanoid")
        if V["Noclip"] then noClipStep(character) elseif noclipCharacter then releaseNoclip() end
        if V["Custom Jump Power"] and human and human.Health>0 then
            apply("jump",human,{UseJumpPower=true,JumpPower=tonumber(V["Jump Power"]) or 50})
            if V["Jump Auto Jump"] and human.MoveDirection.Magnitude>.01 and human.FloorMaterial~=Enum.Material.Air then human.Jump=true end
        else restore("jump") end
        if V["Fullbright"] then apply("bright",lighting,{Brightness=tonumber(V["Fullbright Brightness"]) or 1})else restore("bright")end
        if V["Time Changer"] then
            if V["Fast Time"] then
                clockValue=((clockValue or lighting.ClockTime)+math.min(dt,.25)*6)%24
                apply("clock",lighting,{ClockTime=clockValue})
            else clockValue=nil;apply("clock",lighting,{ClockTime=tonumber(V["Time Value"]) or 14})end
        else clockValue=nil;restore("clock")end
        if V["Custom FOV"] then apply("fov",workspace.CurrentCamera,{FieldOfView=tonumber(V["FOV Value"]) or 70})else restore("fov")end
        if V["Custom Zoom"] then
            local max=tonumber(V["Zoom Max Distance"]) or 400;local min=math.min(tonumber(V["Zoom Min Distance"]) or .5,max)
            apply("zoom",localPlayer,{CameraMinZoomDistance=min,CameraMaxZoomDistance=max})
            if V["Unlock Forced First Person"] then apply("cameraMode",localPlayer,{CameraMode=Enum.CameraMode.Classic})else restore("cameraMode")end
        else restore("zoom");restore("cameraMode")end
    end
    local releases={["Noclip"]=releaseNoclip,["Custom Jump Power"]=function()restore("jump")end,
        ["Fullbright"]=function()restore("bright")end,["Time Changer"]=function()clockValue=nil;restore("clock")end,
        ["Custom FOV"]=function()restore("fov")end,["Custom Zoom"]=function()restore("zoom");restore("cameraMode")end}
    for name,release in pairs(releases)do
        local old=AngelHub.setters[name]
        if old then AngelHub.setters[name]=function(value)
            local on=not stopped and value==true;old(on)
            if not on then release() end
        end end
    end
    local lastWarning=-math.huge
    connectInput(run.Heartbeat,function(dt)
        if stopped then return end
        if not (V["Noclip"] or V["Custom Jump Power"] or V["Fullbright"] or V["Time Changer"] or V["Custom FOV"] or V["Custom Zoom"]) then return end
        local ok,err=pcall(update,math.clamp(tonumber(dt) or 0,0,.25))
        if not ok then local now=os.clock();if now-lastWarning>=5 then lastWarning=now;warn("Angel Hub utilities: "..tostring(err))end end
    end)
    if localPlayer.Idled then connectInput(localPlayer.Idled,function()
        if stopped or not V["Anti AFK"] then return end
        pcall(function()
            local virtual=game:GetService("VirtualUser");local camera=workspace.CurrentCamera
            local viewport=camera and camera.ViewportSize
            local p=viewport and Vector2.new(viewport.X*.5,viewport.Y*.5) or Vector2.new(400,300)
            virtual:CaptureController();virtual:Button2Down(p,camera and camera.CFrame);virtual:Button2Up(p,camera and camera.CFrame)
        end)
    end)end
    screenGui.Destroying:Connect(function()
        stopped=true;releaseNoclip()
        for name in pairs(groups)do restore(name)end
    end)
end

-- MM2 voting: only active during intermission and explicitly enabled.
local function installAutoVote(screenGui)
    local V=AngelHub.values
    local isMM2=game.PlaceId==142823291
    local enabled={}
    local stopped=false
    local mm2VoteStep
    local function conflict()
        return V["Enable Fly"] or V["Enable Speed"]
            or V["Walk Fling"] or V["Auto Fling Selected Target"] or V["Air Walk"] or V["Air Swim"]
    end
    local function characterParts()
        local character=localPlayer.Character
        return character,character and character:FindFirstChildOfClass("Humanoid"),character and character:FindFirstChild("HumanoidRootPart")
    end
    local function characterTeleport(destination)
        local character,human,root=characterParts()
        if not human or human.Health<=0 or not root or root.Anchored or not destination or not destination:IsA("BasePart")
            or not destination:IsDescendantOf(workspace) then return false end
        return pcall(function()
            character:PivotTo(destination.CFrame+Vector3.new(0,3,0))
            root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
        end)
    end
    local vote = {}
    local voteElapsed, voteSignature, voteConnections = 0, nil, {}
    local voteRoundBlocked, previousBoardActive, lastVotePad = false, false, nil
    local voteState = {saved = {}}
    local function voteLobby()
        local function valid(candidate)
            if not candidate then return false end
            local ok, found = pcall(function()
                return candidate:FindFirstChild("VotePad1",true) or candidate:FindFirstChild("VotePads",true)
                    or candidate:FindFirstChild("VoteIcons",true)
            end)
            return ok and found ~= nil
        end
        for _, name in ipairs({"RegularLobby", "Lobby", "MainLobby", "HalloweenLobby"}) do
            local lobby = workspace:FindFirstChild(name)
            if valid(lobby) then return lobby end
        end
        for _, object in ipairs(workspace:GetChildren()) do if valid(object) then return object end end
        local ok, tagged = pcall(function() return game:GetService("CollectionService"):GetTagged("VotePad") end)
        if ok and type(tagged) == "table" then
            for _, part in ipairs(tagged) do
                if part and part.Parent and part:IsDescendantOf(workspace) then
                    local parent = part.Parent
                    return parent.Name == "VoteIcons" and parent.Parent or parent
                end
            end
        end
        local nested = workspace:FindFirstChild("VotePads",true) or workspace:FindFirstChild("VotePad1",true) or workspace:FindFirstChild("VoteIcons",true)
        if nested and nested:IsDescendantOf(workspace) then
            local parent = nested.Parent
            return parent and parent.Name == "VoteIcons" and parent.Parent or parent
        end
    end
    local function cleanVoteTitle(value)
        local text = string.match(tostring(value or ""), "^%s*(.-)%s*$")
        local upper = string.upper(text)
        if upper == "" or upper == "MAP NAME" or upper == "LOADING" or upper == "NONE"
            or upper == "MAP 1" or upper == "MAP 2" or upper == "MAP 3" then return nil end
        return text
    end
    local function voteTitle(label)
        if not label or not label:IsA("TextLabel") then return nil end
        return cleanVoteTitle(label.Text)
    end
    local function votingSlots(lobby)
        local slots, names, boardActive = {}, {}, false
        if not lobby then return slots, names, false end
        local pads = lobby:FindFirstChild("VotePads", true)
        local icons = lobby:FindFirstChild("VoteIcons", true)
        for slot = 1, 3 do
            local model = lobby:FindFirstChild("VotePad" .. slot, true)
            if model and model.Parent and model.Parent.Name == "VoteIcons" then model = nil end
            local icon = icons and icons:FindFirstChild("VotePad" .. slot)
            local label = model and model:FindFirstChild("MapName", true)
            local name = voteTitle(label) or voteTitle(icon and icon:FindFirstChild("MapName", true))
            if not name and icon then
                local map = icon:FindFirstChild("Map")
                if map and map:IsA("ObjectValue") and map.Value then name = cleanVoteTitle(map.Value.Name) end
            end
            local detector = pads and pads:FindFirstChild("Detector" .. slot, true)
            local pad = model and model:FindFirstChild("Pad", true)
            if pad and not pad:IsA("BasePart") then pad = nil end
            if detector and not detector:IsA("BasePart") then detector = nil end
            local surface = model and model:FindFirstChild("VoteInfoGui")
            local mapSurface = model and model:FindFirstChild("MapInfoGui")
            local iconSurface = icon and icon:FindFirstChild("Surface")
            local iconFlag = icon and icon:FindFirstChild("Voting")
            local mapInfo = icon and icon:FindFirstChild("MapInfo")
            local mapInfoSurface = mapInfo and mapInfo:FindFirstChild("Surface")
            if (surface and surface:IsA("SurfaceGui") and surface.Enabled)
                or (mapSurface and mapSurface:IsA("SurfaceGui") and mapSurface.Enabled)
                or (iconSurface and iconSurface:IsA("SurfaceGui") and iconSurface.Enabled)
                or (iconFlag and iconFlag:IsA("BoolValue") and iconFlag.Value)
                or (mapInfoSurface and mapInfoSurface:IsA("SurfaceGui") and mapInfoSurface.Enabled) then boardActive = true end
            if name then
                table.insert(names, name)
                local votes = icon and icon:FindFirstChild("Votes")
                local count = votes and votes:IsA("IntValue") and votes.Value or nil
                if count == nil and model then
                    local label = model:FindFirstChild("Votes",true)
                    if label and label:IsA("TextLabel") then count = tonumber(string.match(label.Text,"%d+")) end
                end
                slots[slot] = {name = name, pad = pad, detector = detector, count = count}
            end
        end
        return slots, names, boardActive
    end
    local function voteGameplay()
        local ok, storage = pcall(function() return game:GetService("ReplicatedStorage") end)
        local remotes = ok and storage and storage:FindFirstChild("Remotes")
        local gameplay = remotes and remotes:FindFirstChild("Gameplay")
        return gameplay
    end
    local function restoreVotePads()
        for part, entry in pairs(voteState.saved) do
            pcall(function()
                if part.CFrame == entry.appliedFrame then part.CFrame = entry.frame end
                if part.CanCollide == entry.appliedCollide then part.CanCollide = entry.collide end
            end)
        end
        table.clear(voteState.saved)
    end
    function vote.reset(on)
        for _, connection in ipairs(voteConnections) do connection:Disconnect() end
        table.clear(voteConnections)
        restoreVotePads()
        voteState.character, voteState.first, voteState.before, voteState.lastReset = nil,nil,nil,nil
        voteElapsed, lastVotePad, voteRoundBlocked, previousBoardActive = 1, nil, false, false
        if not on then return end
        local gameplay = voteGameplay()
        if not gameplay then return end
        for _, name in ipairs({"RoundStart", "RoleSelect", "ShowRoleSelect", "ShowRoleSelectNew", "CoinsStarted"}) do
            local remote = gameplay:FindFirstChild(name)
            if remote and remote:IsA("RemoteEvent") then
                table.insert(voteConnections, remote.OnClientEvent:Connect(function()
                    voteRoundBlocked, previousBoardActive, lastVotePad = true, true, nil
                    voteState.character, voteState.first = nil,nil
                    restoreVotePads()
                end))
            end
        end
        local roundEnd = gameplay:FindFirstChild("RoundEndFade")
        if roundEnd and roundEnd:IsA("RemoteEvent") then
            table.insert(voteConnections, roundEnd.OnClientEvent:Connect(function() voteRoundBlocked = false end))
        end
    end
    mm2VoteStep = function(dt, character, humanoid, root)
        if not isMM2 then return end
        voteElapsed += dt
        if voteElapsed < (enabled["Auto Vote"] and 0.25 or 1) then return end
        voteElapsed = 0
        local lobby = voteLobby()
        local slots, names, boardActive = votingSlots(lobby)
        local signature = table.concat(names, "\0")
        if signature ~= voteSignature then
            voteSignature = signature
            if AngelHub.cycleOptions and AngelHub.cycleOptions["Select Map"] then AngelHub.cycleOptions["Select Map"](names) end
        end
        if boardActive and not previousBoardActive then voteRoundBlocked = false
        elseif not boardActive and previousBoardActive then voteRoundBlocked = true end
        previousBoardActive = boardActive
        local timer = workspace:FindFirstChild("RoundTimerPart")
        local time = timer and timer:GetAttribute("Time")
        local selection, chosen = V["Select Map"], nil
        for _, data in pairs(slots) do if data.name == selection then chosen = data; break end end
        local pad = chosen and (chosen.pad or chosen.detector)
        local original = pad and voteState.saved[pad]
        local position = original and original.frame and original.frame.Position or (pad and pad.Position)
        local near = root and position and (root.Position-position).Magnitude <= 250
        -- Some servers do not replicate billboard Enabled. Only fall back when a
        -- non-positive round timer and actual map labels establish intermission.
        local active = boardActive or (type(time) == "number" and time <= 0 and #names > 0)
        if not enabled["Auto Vote"] or conflict() or voteRoundBlocked or not active or not character or not humanoid or not root
            or humanoid.Health<=0 or root.Anchored or not near or not pad or not pad:IsDescendantOf(workspace)
            or (type(time) == "number" and time > 0) then
            restoreVotePads(); lastVotePad = nil
            voteState.character, voteState.first, voteState.before, voteState.lastReset = nil,nil,nil,nil
            return
        end
        if voteState.character ~= character or lastVotePad ~= pad then
            restoreVotePads(); voteState.character, voteState.first = character,nil
            voteState.before, voteState.lastReset = chosen.count,nil
            lastVotePad = nil
        end
        if lastVotePad ~= pad or (root.Position-position).Magnitude > 6 then
            if not characterTeleport(pad) then return end
            lastVotePad = pad
        end
        local touched = false
        local firstPart = chosen.pad or chosen.detector
        for index, part in ipairs({firstPart, chosen.detector or firstPart}) do
            if part and (index == 1 or part ~= firstPart) then
                local entry = voteState.saved[part]
                if not entry then
                    entry = {frame=part.CFrame, collide=part.CanCollide}
                    voteState.saved[part] = entry
                end
                pcall(function()
                    part.CanCollide = false; entry.appliedCollide = false
                    part.CFrame = root.CFrame; entry.appliedFrame = root.CFrame
                end)
                if type(firetouchinterest) == "function" then
                    local ok = pcall(firetouchinterest,root,part,0)
                    pcall(firetouchinterest,root,part,1)
                    touched = touched or ok
                else touched = true end -- physical contact after teleport
            end
        end
        local now = os.clock()
        if touched and not voteState.first then voteState.first = now end
        local incremented = type(chosen.count) == "number" and type(voteState.before) == "number"
            and chosen.count > voteState.before
        if voteState.first and (incremented or now-voteState.first >= .22)
            and (not voteState.lastReset or now-voteState.lastReset >= .25)
            and enabled["Auto Vote"] and not voteRoundBlocked and localPlayer.Character == character
            and (type(time) ~= "number" or time <= 0) then
            restoreVotePads(); voteState.lastReset = now
            pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.Dead) end)
            pcall(function() humanoid.Health = 0 end)
            pcall(function() if humanoid.Health > 0 then character:BreakJoints() end end)
        end
    end
    local old=AngelHub.setters["Auto Vote"]
    AngelHub.setters["Auto Vote"]=function(value)
        local on=isMM2 and not stopped and value==true and not conflict()
        old(on);enabled["Auto Vote"]=on;vote.reset(on)
        if on then local character,human,root=characterParts();mm2VoteStep(1,character,human,root) end
    end
    connectInput(game:GetService("RunService").Heartbeat,function(dt)
        if stopped or not isMM2 then return end
        local character,human,root=characterParts()
        local ok,err=pcall(mm2VoteStep,math.max(tonumber(dt) or 0,0),character,human,root)
        if not ok then warn("Angel Hub Auto Vote: "..tostring(err));if enabled["Auto Vote"] then AngelHub.setters["Auto Vote"](false)end end
    end)
    screenGui.Destroying:Connect(function()stopped=true;enabled["Auto Vote"]=false;vote.reset(false)end)
end

local function installItemESP(screenGui)
    local V=AngelHub.values
    local isMM2=game.PlaceId==142823291
    local enabled={}
    local stopped=false
    local updateItemEsp,cleanupItemEsp
    local function characterParts()
        local char=localPlayer.Character
        return char,char and char:FindFirstChildOfClass("Humanoid"),char and char:FindFirstChild("HumanoidRootPart")
    end
    local function findDroppedGun()return AngelHub.findMM2DroppedGun and AngelHub.findMM2DroppedGun()end
    local espGun, espTraps = nil, {}
    local espElapsed, trapGeneration = 0, 0
    local function markerPart(object)
        if object:IsA("BasePart") then return object end
        local handle = object:FindFirstChild("Handle", true)
        if handle and handle:IsA("BasePart") then return handle end
        return object:FindFirstChildWhichIsA("BasePart", true)
    end
    local function destroyMarker(marker)
        if not marker then return end
        pcall(function() marker.highlight:Destroy() end)
        pcall(function() marker.billboard:Destroy() end)
        for part, entry in pairs(marker.revealed) do
            pcall(function()
                if part.Transparency == entry.applied then part.Transparency = entry.original end
            end)
        end
        table.clear(marker.revealed)
    end
    local function createMarker(object, title)
        local part = markerPart(object)
        if not part or not part:IsA("BasePart") then return nil end
        local highlight = Instance.new("Highlight")
        highlight.Name = "AngelHubItemOutline"
        highlight.Adornee = object
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.FillTransparency = 1
        highlight.Parent = screenGui
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "AngelHubItemLabel"
        billboard.Adornee = part
        billboard.Size = UDim2.fromOffset(160, 30)
        billboard.StudsOffset = Vector3.new(0, 2, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = screenGui
        local label = Instance.new("TextLabel")
        label.Size = UDim2.fromScale(1, 1)
        label.BackgroundTransparency = 1
        label.Font = Enum.Font.SourceSansBold
        label.TextStrokeTransparency = 0.3
        label.Parent = billboard
        return {object = object, part = part, title = title, highlight = highlight, billboard = billboard, label = label, revealed = {}}
    end
    local function revealTrap(marker, part)
        if not part:IsA("BasePart") or marker.revealed[part] then return end
        pcall(function()
            if part.Transparency >= 0.95 then
                marker.revealed[part] = {original = part.Transparency, applied = 0.35}
                part.Transparency = 0.35
            end
        end)
    end
    local function addTrap(object)
        if not enabled["Trap ESP"] or espTraps[object] then return end
        if (object.Name ~= "Trap" and object.Name ~= "TrapVisual") or not (object:IsA("BasePart") or object:IsA("Model")) then return end
        local parent = object.Parent
        while parent and parent ~= workspace do
            if espTraps[parent] then return end
            parent = parent.Parent
        end
        local marker = createMarker(object, "Trap")
        if not marker then return end
        espTraps[object] = marker
        revealTrap(marker, object)
        for _, child in ipairs(object:GetDescendants()) do revealTrap(marker, child) end
    end
    local function clearTrapEsp()
        trapGeneration += 1
        for object, marker in pairs(espTraps) do destroyMarker(marker); espTraps[object] = nil end
    end
    local function startTrapEsp()
        clearTrapEsp()
        local generation = trapGeneration
        task.spawn(function()
            for i, object in ipairs(workspace:GetDescendants()) do
                if stopped or not enabled["Trap ESP"] or generation ~= trapGeneration then return end
                addTrap(object)
                if i % 200 == 0 then task.wait() end
            end
        end)
    end
    connectInput(workspace.DescendantAdded, function(object)
        local parent = object.Parent
        if enabled["Gun ESP"] and (object.Name == "GunDrop" or (parent and parent.Name == "GunDrop")) then
            espElapsed = 0.25
            local _, _, root = characterParts()
            local ok, err = pcall(updateItemEsp, 0, root)
            if not ok then warn("Angel Hub Item ESP error: " .. tostring(err)) end
        end
        if not enabled["Trap ESP"] then return end
        while parent and parent ~= workspace do
            if not espTraps[parent] and (parent.Name == "Trap" or parent.Name == "TrapVisual") then addTrap(parent) end
            local marker = espTraps[parent]
            if marker then revealTrap(marker, object); return end
            parent = parent.Parent
        end
        addTrap(object)
    end)
    local function refreshMarker(marker, root)
        local camera=workspace.CurrentCamera
        local origin=camera and camera.CFrame and camera.CFrame.Position or (root and root.Position)
        local distance=origin and (marker.part.Position-origin).Magnitude
        local visible=true
        local color = marker.title=="Gun" and Color3.fromRGB(70,160,255) or Color3.fromRGB(255,100,100)
        marker.highlight.OutlineColor = color
        marker.highlight.OutlineTransparency = 0
        marker.highlight.Enabled = visible and V["Item Outline"] == true
        marker.billboard.Enabled = visible
        marker.billboard.MaxDistance = math.huge
        marker.label.TextColor3 = color
        marker.label.TextSize = V["Item Text Size"]
        marker.label.Text = marker.title .. ((distance and V["Item Show Distance"]) and (" [" .. math.floor(distance + 0.5) .. "]") or "")
    end
    updateItemEsp = function(dt, root)
        if not isMM2 or (not enabled["Gun ESP"] and not enabled["Trap ESP"]) then return end
        espElapsed += dt
        if espElapsed < 0.25 then return end
        espElapsed = 0
        if enabled["Gun ESP"] then
            local gun = findDroppedGun()
            if espGun and (espGun.object ~= gun or not espGun.part:IsDescendantOf(workspace)) then
                destroyMarker(espGun); espGun = nil
            end
            if gun and not espGun then espGun = createMarker(gun, "Gun") end
            if espGun then refreshMarker(espGun, root) end
        end
        for object, marker in pairs(espTraps) do
            if not object.Parent or not object:IsDescendantOf(workspace) or not marker.part:IsDescendantOf(workspace) then
                destroyMarker(marker); espTraps[object] = nil
            else
                refreshMarker(marker, root)
            end
        end
    end
    cleanupItemEsp = function()
        destroyMarker(espGun); espGun = nil
        clearTrapEsp()
    end
    for _,name in ipairs({"Gun ESP","Trap ESP"}) do
        local old=AngelHub.setters[name]
        AngelHub.setters[name]=function(value)
            local on=not stopped and isMM2 and value==true;old(on);enabled[name]=on
            if name=="Trap ESP" then if on then startTrapEsp() else clearTrapEsp()end
            elseif not on then destroyMarker(espGun);espGun=nil end
            if on then local _,_,root=characterParts();espElapsed=.25;updateItemEsp(0,root)end
        end
    end
    connectInput(game:GetService("RunService").Heartbeat,function(dt)
        if stopped or not isMM2 or not (enabled["Gun ESP"] or enabled["Trap ESP"]) then return end
        local _,_,root=characterParts()
        local ok,err=pcall(updateItemEsp,math.max(tonumber(dt) or 0,0),root)
        if not ok then warn("Angel Hub Item ESP: "..tostring(err));AngelHub.setters["Gun ESP"](false);AngelHub.setters["Trap ESP"](false)end
    end)
    if V["Gun ESP"] then AngelHub.setters["Gun ESP"](true)end
    if V["Trap ESP"] then AngelHub.setters["Trap ESP"](true)end
    screenGui.Destroying:Connect(function()stopped=true;cleanupItemEsp()end)
end

-- Button actions are explicit and never run merely because the menu loaded.
local function installBasicActions(screenGui)
    local V=AngelHub.values
    local isMM2=game.PlaceId==142823291
    local stopped=false
    local function parts()
        local character=localPlayer.Character
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if not human or human.Health<=0 or human.Sit or human.SeatPart or not root or root.Anchored then return end
        return character,human,root
    end
    local function motionConflict()
        return (AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner~="farm" and AngelHub.mm2FlingOwner~="win")
            or (AngelHub.mm2KnifeKillBusy and AngelHub.mm2KnifeKillOwner~="farm")
            or V["Enable Fly"] or V["Auto Fling Selected Target"] or V["Walk Fling"] or V["Auto Vote"]
    end
    local function teleport(destination)
        local character,_,root=parts()
        if stopped or motionConflict() or not character or not destination or not destination:IsA("BasePart")
            or not destination:IsDescendantOf(workspace) then return false end
        return pcall(function()
            character:PivotTo(destination.CFrame+Vector3.new(0,3,0))
            root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
        end)
    end
    local function spawnPart(container)
        if not container then return end
        if container:IsA("BasePart") then return container end
        return container:FindFirstChildWhichIsA("SpawnLocation",true) or container:FindFirstChildWhichIsA("BasePart",true)
    end
    AngelHub.actions["High Jump"]=function()
        if stopped or motionConflict() then return end
        local _,_,root=parts();if not root then return end
        local velocity=root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity=Vector3.new(velocity.X,tonumber(V["High Jump Velocity"]) or 100,velocity.Z)
    end
    AngelHub.actions["Long Jump"]=function()
        if stopped or motionConflict() then return end
        local _,human,root=parts();if not root then return end
        local move=human.MoveDirection
        if move.Magnitude<.01 then
            local camera=workspace.CurrentCamera;local look=camera and camera.CFrame.LookVector
            if not look then return end;move=Vector3.new(look.X,0,look.Z)
        end
        if move.Magnitude<.01 then return end
        local target=move.Unit*(tonumber(V["Long Jump Speed"]) or 80)
        if V["Long Jump Mode"]=="Impulse" then
            local old=root.AssemblyLinearVelocity
            root:ApplyImpulse(Vector3.new(target.X-old.X,0,target.Z-old.Z)*root.AssemblyMass)
        elseif V["Long Jump Mode"]=="CFrame" then
            root.CFrame=root.CFrame+target*.15
        else
            local old=root.AssemblyLinearVelocity;root.AssemblyLinearVelocity=Vector3.new(target.X,old.Y,target.Z)
        end
    end
    if isMM2 then
        local function pickupStatus(text)
            if AngelHub.setPickupStatus then AngelHub.setPickupStatus(text) end
        end
        AngelHub.actions["Teleport To Map"]=function()
            local map=AngelHub.findMM2Map and AngelHub.findMM2Map()
            local spawn=map and (map:FindFirstChild("Spawns") or map:FindFirstChild("Spawns",true))
            teleport(spawnPart(spawn))
        end
        AngelHub.actions["Teleport To Lobby"]=function()
            local lobby=workspace:FindFirstChild("Lobby") or workspace:FindFirstChild("RegularLobby")
            local spawn=lobby and (lobby:FindFirstChild("Spawns") or lobby:FindFirstChild("Spawns",true))
            teleport(spawnPart(spawn) or (lobby and lobby:FindFirstChildWhichIsA("SpawnLocation",true)))
        end
        AngelHub.actions["Teleport To Player"]=function()
            local query=string.lower(string.match(tostring(V["Teleport Player Name"] or ""),"^%s*(.-)%s*$"))
            if query=="" then return end
            local found,exact,ambiguous
            for _,player in ipairs(playersService:GetPlayers())do if player~=localPlayer then
                local name,display=string.lower(player.Name),string.lower(player.DisplayName)
                if name==query then exact=player;break end
                if string.sub(name,1,#query)==query or string.sub(display,1,#query)==query then
                    if found then ambiguous=true else found=player end
                end
            end end
            local target=exact or (not ambiguous and found)
            local root=target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
            teleport(root)
        end
        AngelHub.actions["Get Gun"]=function()
            if stopped then return false end
            if type(firetouchinterest)~="function" then pickupStatus("Pickup: touch no disponible en este executor");return false end
            local _,_,root=parts();local drop=AngelHub.findMM2DroppedGun and AngelHub.findMM2DroppedGun()
            if not root then pickupStatus("Pickup: personaje no disponible");return false end
            if not drop or not drop:IsDescendantOf(workspace) then pickupStatus("Pickup: esperando GunDrop");return false end
            local touch=drop:IsA("BasePart") and drop or drop:FindFirstChild("Handle",true) or drop:FindFirstChildWhichIsA("BasePart",true)
            if not touch or not touch:IsA("BasePart") or not touch:IsDescendantOf(workspace) then pickupStatus("Pickup: GunDrop no valido");return false end
            local ok=pcall(firetouchinterest,root,touch,0)
            local ended=pcall(firetouchinterest,root,touch,1)
            pickupStatus(ok and ended and "Pickup: toque enviado, sin confirmar" or "Pickup: fallo al enviar toque")
            return ok and ended
        end
        connectInput(userInputService.InputBegan,function(input,processed)
            if stopped or processed or AngelHub.listening or userInputService:GetFocusedTextBox()
                or input.UserInputType~=Enum.UserInputType.Keyboard then return end
            local key=input.KeyCode and input.KeyCode.Name
            if key and key==V["Get Gun Key Value"] then AngelHub.actions["Get Gun"]() end
            if key and key==V["Auto Pickup Gun Key Value"] then AngelHub.setters["Auto Get Gun"](not V["Auto Get Gun"]) end
        end)
        local function canAutoGrab()
            if not AngelHub.isMM2RoundActive or not AngelHub.isMM2RoundActive() then return false,"Auto Pickup: esperando ronda" end
            if not AngelHub.getMM2Role or AngelHub.getMM2Role(localPlayer)~="Innocent" then
                return false,"Auto Pickup: esperando rol Innocent"
            end
            local character,_,root=parts();if not character or not root then return false,"Auto Pickup: personaje no disponible" end
            local backpack=localPlayer:FindFirstChildOfClass("Backpack")
            for _,holder in ipairs({character,backpack}) do
                if holder and (holder:FindFirstChild("Knife") or holder:FindFirstChild("Gun")) then return false,"Auto Pickup: ya tienes arma" end
            end
            return true
        end
        local elapsed=0
        connectInput(game:GetService("RunService").Heartbeat,function(dt)
            if stopped or not V["Auto Get Gun"] then return end
            elapsed+=math.max(tonumber(dt) or 0,0)
            if elapsed>=.25 then
                elapsed=0;local ok,allowed,reason=pcall(canAutoGrab)
                if not ok then pickupStatus("Auto Pickup: error al detectar mapa o rol");warn("Angel Hub Auto Pickup: "..tostring(allowed))
                elseif allowed then AngelHub.actions["Get Gun"]()
                else pickupStatus(reason) end
            end
        end)
        local old=AngelHub.setters["Auto Get Gun"]
        AngelHub.setters["Auto Get Gun"]=function(value)
            local on=not stopped and value==true and type(firetouchinterest)=="function"
            old(on);elapsed=.25
            if value==true and not on then pickupStatus("Pickup: touch no disponible en este executor")
            elseif on then pickupStatus("Auto Pickup: esperando ronda y rol Innocent")
            else pickupStatus("Auto Pickup apagado") end
            if V["Auto Get Gun"] and AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles()
            elseif AngelHub.releaseMM2Roles then AngelHub.releaseMM2Roles() end
        end
    else
        local old=AngelHub.setters["Auto Get Gun"]
        if old then AngelHub.setters["Auto Get Gun"]=function()old(false)end end
    end
    screenGui.Destroying:Connect(function()stopped=true end)
end

local function installPlayerLists(screenGui)
    if game.PlaceId~=142823291 then return end
    local run=game:GetService("RunService")
    local stopped,signature,elapsed=false,nil,0
    local function refresh()
        if stopped then return end
        local names={}
        for _,player in ipairs(playersService:GetPlayers())do
            if player~=localPlayer and type(player.Name)=="string" and player.Name~="" then table.insert(names,player.Name)end
        end
        table.sort(names)
        local current=table.concat(names,"\0")
        if signature==current then return end
        signature=current
        for _,name in ipairs({"Kill Player","Fling Target"})do
            if AngelHub.listOptions[name] then AngelHub.listOptions[name](names)end
        end
    end
    if playersService.PlayerAdded then connectInput(playersService.PlayerAdded,refresh)end
    if playersService.PlayerRemoving then connectInput(playersService.PlayerRemoving,function()signature=nil;task.defer(refresh)end)end
    connectInput(run.Heartbeat,function(dt)elapsed+=math.max(0,dt);if elapsed>=1 then elapsed=0;refresh()end end)
    refresh()
    screenGui.Destroying:Connect(function()stopped=true end)
end

-- MM2-only SkidFling adaptation (KILASIK / zqyDSUWX). Never started on injection.
local function installMM2Fling(screenGui)
    local V=AngelHub.values
    local run=game:GetService("RunService")
    local isMM2=game.PlaceId==142823291
    local stopped=false
    local current,returning,pendingRole,pendingAt,queue,nextAuto=nil,nil,nil,0,{},0
    local roundEnded,bound,nextBind,roundConnections=false,nil,0,{}
    local FLING_VELOCITY=Vector3.new(9e7,9e7*10,9e7)
    local FLING_ROT_VELOCITY=Vector3.new(9e8,9e8,9e8)
    local PIN_VELOCITY=Vector3.new(9e8,9e8,9e8)
    local TIME_TO_WAIT=2
    local AUTO_BACKOFF=0.5
    local function status(text)
        if AngelHub.setFlingStatus then AngelHub.setFlingStatus(text) end
    end
    local function characterParts()
        local character=localPlayer.Character
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=(human and human.RootPart) or (character and character:FindFirstChild("HumanoidRootPart"))
        if not human or human.Health<=0 or not root or not root:IsA("BasePart") then return end
        return character,human,root
    end
    local function setCharCFrame(character,root,frame)
        root.CFrame=frame
        if character.SetPrimaryPartCFrame then
            pcall(function()character:SetPrimaryPartCFrame(frame)end)
        elseif character.PivotTo then
            pcall(function()character:PivotTo(frame)end)
        end
    end
    local function spawnPart(container)
        if not container then return end
        if container:IsA("BasePart") then return container end
        return container:FindFirstChildWhichIsA("SpawnLocation",true) or container:FindFirstChildWhichIsA("BasePart",true)
    end
    local function lobbyRef()
        local lobby=workspace:FindFirstChild("Lobby") or workspace:FindFirstChild("RegularLobby") or workspace:FindFirstChild("MainLobby")
        if not lobby then
            for _,object in ipairs(workspace:GetChildren()) do
                if string.find(string.lower(object.Name),"lobby",1,true) then lobby=object;break end
            end
        end
        local lobbySpawn=lobby and (lobby:FindFirstChild("Spawns") or lobby:FindFirstChild("Spawns",true))
        return spawnPart(lobbySpawn) or (lobby and (lobby:FindFirstChildWhichIsA("SpawnLocation",true) or lobby:FindFirstChildWhichIsA("BasePart",true)))
    end
    local function onMap(root,map)
        if not root or not map then return false end
        local ref=lobbyRef()
        local spawns=map:FindFirstChild("Spawns") or map:FindFirstChild("Spawns",true)
        local container=map:FindFirstChild("CoinContainer") or map:FindFirstChild("CoinAreas") or map:FindFirstChild("Coins")
        local mapRef=spawnPart(spawns) or spawnPart(container) or map:FindFirstChildWhichIsA("BasePart",true)
        if not ref or not mapRef then return false end
        return (root.Position-ref.Position).Magnitude>350 and (root.Position-mapRef.Position).Magnitude<=1500
    end
    local function map()return AngelHub.findMM2Map and AngelHub.findMM2Map()end
    local function conflict(owner)
        if owner=="farm" or owner=="win" then return false end
        return AngelHub.mm2KnifeKillBusy or V["Walk Fling"] or V["Enable Fly"] or V["Enable Speed"]
            or V["Air Walk"] or V["Air Swim"] or V["Noclip"] or V["FreeCam"] or V["Auto Vote"]
    end
    local function settle(character,root)
        local seen={}
        local function stopPart(part)
            if not part or seen[part] then return end
            seen[part]=true
            pcall(function()part.AssemblyLinearVelocity=Vector3.zero end)
            pcall(function()part.AssemblyAngularVelocity=Vector3.zero end)
            pcall(function()part.Velocity=Vector3.zero end)
            pcall(function()part.RotVelocity=Vector3.zero end)
        end
        stopPart(root)
        pcall(function()
            local count=0
            for _,part in ipairs(character:GetDescendants())do
                if part:IsA("BasePart") and not part.Anchored then
                    local assembly=part.AssemblyRootPart or part
                    if not seen[assembly] then count+=1;stopPart(assembly)end
                    if count>=100 then break end
                end
            end
        end)
    end
    local function partVelocity(part)
        if not part then return Vector3.zero end
        local ok,v=pcall(function()
            return part.Velocity or part.AssemblyLinearVelocity
        end)
        if ok and v then return v end
        local ok2,v2=pcall(function()return part.AssemblyLinearVelocity end)
        return (ok2 and v2) or Vector3.zero
    end
    local function transportSeconds()
        local ping=0
        pcall(function()
            if localPlayer and type(localPlayer.GetNetworkPing)=="function" then
                ping=localPlayer:GetNetworkPing()
            end
        end)
        if type(ping)~="number" or ping~=ping or ping<0 then ping=0 end
        if ping>2 then ping=ping/1000 end
        return math.clamp(ping*0.5,0,0.5)
    end
    local function leadFor(part)
        if not part then return Vector3.zero end
        local vel=partVelocity(part)
        local seconds=math.clamp(transportSeconds()+0.15,0,0.6)
        return Vector3.new(vel.X,0,vel.Z)*seconds
    end
    local function finishReturn()
        if not returning then return end
        local r=returning;returning=nil
        if r.rawFPDH~=nil then pcall(function()workspace.FallenPartsDestroyHeight=r.rawFPDH end) end
    end
    local function clean()
        local state=current;current=nil
        AngelHub.mm2FlingBusy=false;AngelHub.mm2FlingOwner=nil
        if not state then finishReturn();return end
        if state.pin then pcall(function()state.pin:Destroy()end)end
        if state.human and state.seated~=nil then pcall(function()state.human:SetStateEnabled(Enum.HumanoidStateType.Seated,state.seated)end)end
        pcall(function()
            if workspace.CurrentCamera and state.human then workspace.CurrentCamera.CameraSubject=state.human end
        end)
        local restored=false
        if localPlayer.Character==state.character and state.root and state.root.Parent then pcall(function()
            settle(state.character,state.root)
            local safeReturn=state.map==map()
            if not safeReturn and state.owner=="win" and AngelHub.winReturnSafe then
                safeReturn=AngelHub.winReturnSafe(state.character,state.home)==true
            end
            if not safeReturn and state.returnToLobby then
                local ref=lobbyRef()
                safeReturn=ref~=nil and (state.home.Position-ref.Position).Magnitude<=350
            end
            if state.human.Health>0 and safeReturn and state.home and state.home.Position.Y>state.destroyY+40 then
                setCharCFrame(state.character,state.root,state.home)
                pcall(function()state.human:ChangeState(Enum.HumanoidStateType.GettingUp)end)
                settle(state.character,state.root)
                if (state.root.Position-state.home.Position).Magnitude>=25 then
                    returning={character=state.character,human=state.human,root=state.root,home=state.home,rawFPDH=state.rawFPDH,tries=0}
                    restored=true
                end
            end
        end)end
        if not restored and state.rawFPDH~=nil then
            pcall(function()workspace.FallenPartsDestroyHeight=state.rawFPDH end)
        end
        if state.selectedAction then status("Fling terminado")end
    end
    local function cancel()
        pendingRole=nil;AngelHub.mm2FlingNeedsRoles=false;table.clear(queue);clean();finishReturn();nextAuto=os.clock()+AUTO_BACKOFF
        if AngelHub.releaseMM2Roles then AngelHub.releaseMM2Roles()end
    end
    local function bindRound()
        if os.clock()<nextBind then return end
        nextBind=os.clock()+1
        local ok,rs=pcall(function()return game:GetService("ReplicatedStorage")end)
        local remotes=ok and rs and rs:FindFirstChild("Remotes")
        local gameplay=remotes and remotes:FindFirstChild("Gameplay")
        if gameplay==bound then return end
        for _,connection in ipairs(roundConnections)do connection:Disconnect()end;table.clear(roundConnections)
        bound=gameplay;roundEnded=false
        if not gameplay then return end
        local ended=gameplay:FindFirstChild("RoundEndFade")
        if ended and ended:IsA("RemoteEvent") then table.insert(roundConnections,ended.OnClientEvent:Connect(function()roundEnded=true;cancel()end))end
        for _,name in ipairs({"RoundStart","RoleSelect","ShowRoleSelect","ShowRoleSelectNew","CoinsStarted"})do
            local event=gameplay:FindFirstChild(name)
            if event and event:IsA("RemoteEvent") then table.insert(roundConnections,event.OnClientEvent:Connect(function(duration)
                if name=="RoundStart" and duration~=nil and (not tonumber(duration) or tonumber(duration)<=0) then
                    roundEnded=true;cancel()
                else roundEnded=false end
            end))end
        end
    end
    local function selected()
        for _,player in ipairs(playersService:GetPlayers())do
            if player~=localPlayer and player.Name==V["Fling Target"] then return player end
        end
    end
    local function present(player)
        for _,candidate in ipairs(playersService:GetPlayers()) do if candidate==player then return true end end
        return false
    end
    local function targetParts(character)
        if not character then return nil,nil,nil,nil end
        local thuman=character:FindFirstChildOfClass("Humanoid")
        local troot=(thuman and thuman.RootPart) or character:FindFirstChild("HumanoidRootPart")
        local thead=character:FindFirstChild("Head")
        local accessory=character:FindFirstChildOfClass("Accessory")
        local handle=accessory and accessory:FindFirstChild("Handle")
        local tpart=nil
        if troot and troot:IsA("BasePart") and thead and thead:IsA("BasePart") and (troot.Position-thead.Position).Magnitude>5 then
            tpart=thead
        else
            tpart=(troot and troot:IsA("BasePart") and troot)
                or (thead and thead:IsA("BasePart") and thead)
                or (handle and handle:IsA("BasePart") and handle)
                or nil
        end
        if not tpart and character.FindFirstChildWhichIsA then
            local anyPart=character:FindFirstChildWhichIsA("BasePart")
            if anyPart and anyPart:IsA("BasePart") then tpart=anyPart end
        end
        return thuman,troot,thead,handle,tpart
    end
    local function start(player,automatic,owner,stillValid,allowLobby,selectedAction)
        bindRound()
        local function reject(reason)
            if selectedAction then status(reason) end
            return false
        end
        if stopped or not isMM2 then return reject("Fling disponible solo en MM2") end
        if roundEnded and not selectedAction then return reject("Ronda terminada") end
        if conflict(owner) then return reject("Apaga Farm, Win, Fly, Speed, Noclip o Vote") end
        if current or pendingRole then return reject("Fling ya esta en curso") end
        if not player or player==localPlayer or not present(player) then return reject("Selecciona un jugador disponible") end
        if owner and (type(stillValid)~="function" or not stillValid()) then return false end
        finishReturn()
        local character,human,root=characterParts()
        local target=player.Character
        local victim,troot,thead,handle,targetRoot=targetParts(target)
        local currentMap=map()
        if not human or not root then return reject("Tu personaje no esta disponible") end
        if root.Anchored or human.Sit or human.SeatPart then return reject("Sal del asiento y libera el personaje") end
        if selectedAction and not automatic and human.FloorMaterial==Enum.Material.Air then return reject("Espera a tocar suelo antes de Fling") end
        if not target or not target.Parent or not targetRoot or (victim and (victim.Health<=0 or victim.Sit or victim.SeatPart)) then
            return reject("Objetivo muerto, sentado o sin personaje")
        end
        if owner and ((not allowLobby and not onMap(root,currentMap)) or not onMap(targetRoot,currentMap)) then
            return reject("Objetivo fuera del mapa")
        end
        local returnToLobby=false
        if allowLobby and not onMap(root,currentMap) then
            local ref=lobbyRef()
            if not ref or (root.Position-ref.Position).Magnitude>350 then return false end
            returnToLobby=true
        end
        local rawFPDH=workspace.FallenPartsDestroyHeight
        local destroyY=rawFPDH
        if type(destroyY)~="number" or destroyY~=destroyY or math.abs(destroyY)>1e6 then destroyY=-500 end
        if root.Position.Y<=destroyY+40 or targetRoot.Position.Y<=destroyY+40 then return reject("Fling detenido por proteccion del vacio") end
        if owner=="farm" or owner=="win" then settle(character,root) end
        if owner~="farm" and owner~="win" and partVelocity(root).Magnitude>=50 then return reject("Espera a que tu personaje se estabilice") end
        local home=root.CFrame
        if not home then
            local ok,piv=pcall(function()return character:GetPivot()end)
            if ok then home=piv end
        end
        if not home then return reject("No se pudo guardar la posicion") end
        local pin
        local success,err=pcall(function()
            pcall(function()
                local cam=workspace.CurrentCamera
                if not cam then return end
                if thead then cam.CameraSubject=thead
                elseif handle then cam.CameraSubject=handle
                elseif victim and troot then cam.CameraSubject=victim end
            end)
            pcall(function()workspace.FallenPartsDestroyHeight=0/0 end)
            pin=Instance.new("BodyVelocity")
            pin.Name="EpixVel"
            pin.Velocity=PIN_VELOCITY
            pin.MaxForce=Vector3.new(9e9,9e9,9e9)
            local seated;pcall(function()seated=human:GetStateEnabled(Enum.HumanoidStateType.Seated)end)
            current={character=character,human=human,root=root,home=home,map=currentMap,player=player,
                target=target,targetRoot=targetRoot,victim=victim,pin=pin,seated=seated,destroyY=destroyY,rawFPDH=rawFPDH,
                start=os.clock(),poses=0,slowPhase=0,fastPhase=0,angle=0,automatic=automatic,owner=owner,stillValid=stillValid,returnToLobby=returnToLobby,selectedAction=selectedAction,
                retries=owner and 0 or math.clamp(math.floor(tonumber(V["Fling Retries"]) or 0),0,1)}
            AngelHub.mm2FlingBusy=true;AngelHub.mm2FlingOwner=owner
            if AngelHub.suspendAntiFling then AngelHub.suspendAntiFling()end
            pcall(function()human:SetStateEnabled(Enum.HumanoidStateType.Seated,false)end)
            pin.Parent=root
        end)
        if not success then if pin then pcall(function()pin:Destroy()end)end;clean();warn("Angel Hub Fling: "..tostring(err));return reject("No se pudo iniciar Fling") end
        if selectedAction then status("Fling: "..player.Name) end
        return true
    end
    AngelHub.mm2StartOwnedFling=function(owner,player,stillValid,allowLobby)
        if (owner~="win" and owner~="farm") or pendingRole or #queue>0 then return false end
        return start(player,false,owner,stillValid,allowLobby==true)
    end
    AngelHub.mm2CancelOwnedFling=function(owner)
        if current and current.owner==owner then clean();nextAuto=os.clock()+AUTO_BACKOFF end
    end
    local function role(roleName)
        if stopped or not isMM2 then return end
        if current or pendingRole or #queue>0 then status("Fling ya esta en curso");return end
        if conflict() then status("Apaga Farm, Win, Fly, Speed, Noclip o Vote");return end
        bindRound()
        if roundEnded then status("Espera a la siguiente ronda");return end
        pendingRole,pendingAt=roleName,os.clock();AngelHub.mm2FlingNeedsRoles=true
        status("Fling: buscando "..roleName)
        if AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles()end
    end
    AngelHub.actions["Fling"]=function()
        if pendingRole or #queue>0 then status("Fling ya esta en curso");return end
        local ok,err=pcall(start,selected(),false,nil,nil,false,true)
        if not ok then warn("Angel Hub Fling: "..tostring(err));cancel();status("Error al iniciar Fling")end
    end
    AngelHub.actions["Fling Murderer"]=function()role("Murderer")end
    AngelHub.actions["Fling Sheriff"]=function()role("Sheriff")end
    AngelHub.actions["Fling All Innocents"]=function()role("Innocent")end
    local function step()
        bindRound()
        if returning then
            local r=returning
            if localPlayer.Character~=r.character or not r.root.Parent or r.human.Health<=0 or r.tries>=60 then
                finishReturn()
            else
                r.tries+=1
                setCharCFrame(r.character,r.root,r.home)
                pcall(function()r.human:ChangeState(Enum.HumanoidStateType.GettingUp)end)
                settle(r.character,r.root)
                if (r.root.Position-r.home.Position).Magnitude<25 then finishReturn() end
            end
            return
        end
        if pendingRole then
            local wanted=pendingRole
            for _,player in ipairs(playersService:GetPlayers())do
                local found=player~=localPlayer and AngelHub.getMM2Role and AngelHub.getMM2Role(player)
                if found==wanted or (wanted=="Sheriff" and found=="Hero")then table.insert(queue,player)end
            end
            if #queue>0 or os.clock()-pendingAt>=3 or conflict() then
                if #queue==0 and not conflict() then status("No se encontro "..wanted) end
                pendingRole=nil;AngelHub.mm2FlingNeedsRoles=false
                if AngelHub.releaseMM2Roles then AngelHub.releaseMM2Roles()end
            else return end
        end
        if current then
            local state=current;local root=state.root
            local now=os.clock()
            local victim,_,_,_,livePart=targetParts(state.target)
            local targetRoot=livePart or state.targetRoot
            if (roundEnded and not state.selectedAction) or conflict(state.owner) or (state.owner and not state.stillValid()) or localPlayer.Character~=state.character or not root.Parent or state.human.Health<=0
                or not present(state.player) or state.player.Character~=state.target or not state.target.Parent
                or (victim and (victim.Health<=0 or victim.Sit or victim.SeatPart))
                or not targetRoot or not targetRoot.Parent
                or (state.owner and (state.map~=map() or not onMap(targetRoot,state.map)))
                or (state.automatic and (not V["Auto Fling Selected Target"] or selected()~=state.player)) then
                clean();nextAuto=now+AUTO_BACKOFF;return
            end
            state.targetRoot=targetRoot;state.victim=victim
            local targetVel=partVelocity(targetRoot)
            local speed=targetVel.Magnitude
            if speed>500 then
                clean();nextAuto=now+AUTO_BACKOFF;return
            end
            if now-state.start>=TIME_TO_WAIT then
                if state.retries<=0 then clean();nextAuto=now+AUTO_BACKOFF;return end
                state.retries-=1;state.start=now
            end
            local leadOffset=leadFor(targetRoot)
            local function fpos(pos,ang)
                local frame=CFrame.new(targetRoot.Position+leadOffset)*pos*ang
                setCharCFrame(state.character,root,frame)
                root.Velocity=FLING_VELOCITY
                root.RotVelocity=FLING_ROT_VELOCITY
            end
            if speed<50 then
                state.slowPhase=(state.slowPhase%6)+1
                if state.slowPhase==1 then state.angle=state.angle+100 end
                local moveDir=(victim and victim.MoveDirection) or Vector3.zero
                local ang=CFrame.Angles(math.rad(state.angle),0,0)
                local lead=moveDir*(speed/1.25)
                if state.slowPhase==1 then
                    fpos(CFrame.new(lead.X,1.5+lead.Y,lead.Z),ang)
                elseif state.slowPhase==2 then
                    fpos(CFrame.new(lead.X,-1.5+lead.Y,lead.Z),ang)
                elseif state.slowPhase==3 then
                    fpos(CFrame.new(2.25+lead.X,1.5+lead.Y,-2.25+lead.Z),ang)
                elseif state.slowPhase==4 then
                    fpos(CFrame.new(-2.25+lead.X,-1.5+lead.Y,2.25+lead.Z),ang)
                elseif state.slowPhase==5 then
                    fpos(CFrame.new(moveDir.X,1.5+moveDir.Y,moveDir.Z),ang)
                else
                    fpos(CFrame.new(moveDir.X,-1.5+moveDir.Y,moveDir.Z),ang)
                end
            else
                state.fastPhase=(state.fastPhase%10)+1
                local walkSpeed=(victim and tonumber(victim.WalkSpeed)) or 16
                local downLead=speed/1.25
                if state.fastPhase==1 or state.fastPhase==3 then
                    fpos(CFrame.new(0,1.5,walkSpeed),CFrame.Angles(math.rad(90),0,0))
                elseif state.fastPhase==2 then
                    fpos(CFrame.new(0,-1.5,-walkSpeed),CFrame.Angles(0,0,0))
                elseif state.fastPhase==4 or state.fastPhase==6 then
                    fpos(CFrame.new(0,1.5,downLead),CFrame.Angles(math.rad(90),0,0))
                elseif state.fastPhase==5 then
                    fpos(CFrame.new(0,-1.5,-downLead),CFrame.Angles(0,0,0))
                elseif state.fastPhase==7 then
                    fpos(CFrame.new(0,-1.5,0),CFrame.Angles(math.rad(90),0,0))
                elseif state.fastPhase==9 then
                    fpos(CFrame.new(0,-1.5,0),CFrame.Angles(math.rad(-90),0,0))
                else
                    fpos(CFrame.new(0,-1.5,0),CFrame.Angles(0,0,0))
                end
            end
            return
        end
        while #queue>0 do local target=table.remove(queue,1);if start(target,false,nil,nil,false,true) then return end end
        if V["Auto Fling Selected Target"] and os.clock()>=nextAuto and not conflict() then nextAuto=os.clock()+AUTO_BACKOFF;start(selected(),true,nil,nil,false,true)end
    end
    local old=AngelHub.setters["Auto Fling Selected Target"]
    AngelHub.setters["Auto Fling Selected Target"]=function(value)
        local on=isMM2 and not stopped and value==true and not conflict();old(on)
        if value==true and not on then status("Apaga modulos de movimiento o Farm/Win")
        elseif on and not selected() then status("Selecciona un jugador disponible")
        elseif not on then status("Auto Fling apagado") end
        if on then nextAuto=0 end
        if not on and (not current or not current.owner) then cancel()end
    end
    for _,name in ipairs({"Noclip","Enable Fly","Enable Speed","Auto Vote"})do
        local setter=AngelHub.setters[name]
        if setter then AngelHub.setters[name]=function(value)
            if value==true and (current or pendingRole or V["Auto Fling Selected Target"]) then
                AngelHub.setters["Auto Fling Selected Target"](false);cancel()
            end
            return setter(value)
        end end
    end
    connectInput(run.Heartbeat,function()
        if stopped or not isMM2 or not (current or returning or pendingRole or #queue>0 or V["Auto Fling Selected Target"]) then return end
        local ok,err=pcall(step)
        if not ok then warn("Angel Hub Fling: "..tostring(err));AngelHub.setters["Auto Fling Selected Target"](false);cancel();status("Error durante Fling")end
    end)
    screenGui.Destroying:Connect(function()
        stopped=true;cancel();AngelHub.mm2StartOwnedFling=nil;AngelHub.mm2CancelOwnedFling=nil
        for _,c in ipairs(roundConnections)do c:Disconnect()end;table.clear(roundConnections)
    end)
end

-- Auto Farm MM2, adapted from the previous menu. All movement is opt-in.
local function installMM2Farm(screenGui)
    local V=AngelHub.values
    local enabled=V
    local run=game:GetService("RunService")
    local isMM2=game.PlaceId==142823291
    local stopped=false
    local extensionSteps={}
    local mm2FarmStep=function()end
    local groups={}
    local function message(text) if AngelHub.status then AngelHub.status(text) else warn("Angel Hub: "..tostring(text)) end end
    local function listen(signal,callback) return connectInput(signal,callback) end
    local function restore(name)
        local entry=groups[name];if not entry then return end
        for property,previous in pairs(entry.original)do pcall(function()
            if entry.object[property]==entry.applied[property] then entry.object[property]=previous end
        end)end
        groups[name]=nil
    end
    local function apply(name,object,properties)
        local group=groups[name]
        if not object then restore(name);return end
        if group and group.object~=object then restore(name);group=nil end
        if not group then group={object=object,original={},applied={}};groups[name]=group end
        for property,value in pairs(properties)do pcall(function()
            if group.original[property]==nil then group.original[property]=object[property]end
            object[property]=value;group.applied[property]=value
        end)end
    end
    local function characterParts()
        local character=localPlayer.Character
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or humanoid.Health<=0 or not root or not root:IsA("BasePart") then return character,nil,nil end
        return character,humanoid,root
    end
    local function mm2Map()return AngelHub.findMM2Map and AngelHub.findMM2Map()end
    local function spawnPart(container)
        if not container then return end
        if container:IsA("BasePart") then return container end
        return container:FindFirstChildWhichIsA("SpawnLocation",true) or container:FindFirstChildWhichIsA("BasePart",true)
    end
    local function characterTeleport(destination)
        local character,human,root=characterParts()
        if not human or not root or root.Anchored or not destination or not destination:IsA("BasePart") or not destination:IsDescendantOf(workspace) then return false end
        return pcall(function()character:PivotTo(destination.CFrame+Vector3.new(0,3,0));root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero end)
    end
    local COIN_PICKUP_DELAY = 0.03
    local farmConnections, farmMap, farmCharacter, farmRoundMap = {}, nil, nil, nil
    local farmWaitingMap, farmAmount, farmLimit, farmElapsed, farmTotal = nil, 0, 40, 0, 0
    local farmTickElapsed, farmScanElapsed, farmCoins = 0, 0, {}
    local farmDone, farmBagSampleKnown = false, false
    local farmGeneration,grabNext=0,0
    local farmPickupPause, farmTouchCooldown = 0, 0
    local savedRoundMap, savedRoundCharacter, savedAmount, savedLimit, savedKnown = nil, nil, 0, 40, false
    local passiveConnections, passiveBound = {}, nil
    local farmParticipantMap, farmParticipantCharacter, farmParticipantHuman = nil, nil, nil
    local farmDeadPending, farmDeadAttempted = false, false
    extensionSteps.farmFull = {resetDone=false,done={}}
    local farmBelowEngaged, farmHomeCFrame, farmHoverTarget = false, nil, nil
    local farmInitialHold, farmStartedCoins = false, false
    local farmCollision = setmetatable({}, {__mode = "k"})
    local farmOnMap = function() return false end
    local leaveFarmPark = function() return true end
    local farmBlacklist = setmetatable({}, {__mode = "k"})
    local farmTarget, farmTargetAt, farmBestDistance
    local cancelFullActions=function()end
    local syncBagFromGui=function()end
    local farmCounterSetters = {
        ["Coins Collected"] = AngelHub.setters["Coins Collected"],
        ["Farm Time"] = AngelHub.setters["Farm Time"],
    }
    local function farmCounter(name, value)
        local setter = farmCounterSetters[name]
        if setter then setter(value) end
    end
    if farmCounterSetters["Coins Collected"] then
        AngelHub.setters["Coins Collected"] = function(value)
            local amount = tonumber(value)
            if not amount or amount ~= amount or amount < 0 or amount > 1000000000 then return end
            farmTotal = math.floor(amount)
            farmCounter("Coins Collected", farmTotal)
        end
    end
    if farmCounterSetters["Farm Time"] then
        AngelHub.setters["Farm Time"] = function(value)
            local minutes, seconds
            if type(value) == "string" then minutes, seconds = value:match("^(%d+):(%d%d)$") end
            local elapsed = minutes and seconds and (tonumber(minutes) * 60 + tonumber(seconds)) or tonumber(value)
            if not elapsed or elapsed ~= elapsed or elapsed < 0 or elapsed > 1000000000 or (seconds and tonumber(seconds) >= 60) then return end
            farmElapsed = elapsed
            local whole = math.floor(elapsed)
            farmCounter("Farm Time", string.format("%02d:%02d", math.floor(whole / 60), whole % 60))
        end
    end
    local function farmStopMovement()
        local wasBelow, previousCharacter, home = farmBelowEngaged, farmCharacter, farmHomeCFrame
        farmBelowEngaged, farmHoverTarget, farmHomeCFrame, farmInitialHold = false, nil, nil, false
        AngelHub.mm2FarmActive = farmPark ~= nil
        restore("farmBody"); restore("farmSize")
        for part, original in pairs(farmCollision) do
            pcall(function() if part.CanCollide == false then part.CanCollide = original end end)
            farmCollision[part] = nil
        end
        if wasBelow and previousCharacter == localPlayer.Character and home then
            local _, humanoid, root = characterParts()
            if humanoid and root and not root.Anchored and farmOnMap(root, farmMap) and mm2Map() == farmMap then
                pcall(function()
                    root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                    previousCharacter:PivotTo(home)
                    pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
                    root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end)
            end
        end
    end
    local function farmStop()
        farmGeneration+=1;cancelFullActions()
        for _, connection in ipairs(farmConnections) do connection:Disconnect() end
        table.clear(farmConnections)
        farmStopMovement()
        leaveFarmPark()
        farmMap, farmCharacter, farmRoundMap, farmWaitingMap, farmTarget = nil, nil, nil, nil, nil
        farmPickupPause, farmTouchCooldown = 0, 0
        farmParticipantMap, farmParticipantCharacter, farmParticipantHuman = nil, nil, nil
        farmDeadPending, farmDeadAttempted = false, false
        farmStartedCoins=false
        table.clear(farmCoins); table.clear(farmBlacklist)
    end
    local function farmLobbyRef()
        local lobby = workspace:FindFirstChild("Lobby") or workspace:FindFirstChild("MainLobby") or workspace:FindFirstChild("RegularLobby")
        if not lobby then
            for _, object in ipairs(workspace:GetChildren()) do
                if string.find(string.lower(object.Name), "lobby", 1, true) then lobby = object; break end
            end
        end
        local spawns = lobby and (lobby:FindFirstChild("Spawns") or lobby:FindFirstChild("Spawns", true))
        return spawnPart(spawns) or (lobby and (lobby:FindFirstChildWhichIsA("SpawnLocation", true)
            or lobby:FindFirstChildWhichIsA("BasePart", true)))
    end
    farmOnMap = function(root, map)
        if not root or not map then return false end
        local lobbyRef = farmLobbyRef()
        local spawns = map:FindFirstChild("Spawns") or map:FindFirstChild("Spawns", true)
        local container = map:FindFirstChild("CoinContainer") or map:FindFirstChild("CoinAreas") or map:FindFirstChild("Coins")
        local reference = spawnPart(spawns) or spawnPart(container)
            or map:FindFirstChildWhichIsA("BasePart", true)
        -- Fail closed when either location is unknown; never move while in lobby.
        if not lobbyRef or not reference then return false end
        return (root.Position - lobbyRef.Position).Magnitude > 350
            and (root.Position - reference.Position).Magnitude <= 1500
    end
    AngelHub.farmTargetAllowed=function(player,map)
        local present=false
        for _,candidate in ipairs(playersService:GetPlayers())do if candidate==player then present=true;break end end
        if not present then return false end
        local character=player and player.Character
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        return map~=nil and map==mm2Map() and humanoid~=nil and humanoid.Health>0
            and root~=nil and root:IsA("BasePart") and farmOnMap(root,map)
    end
    local farmPark
    leaveFarmPark = function()
        local parked = farmPark
        if not parked then return true end
        local character, humanoid, root = characterParts()
        local nearPlatform = character == parked.character and humanoid and root
            and (root.Position - parked.position).Magnitude <= 120
        if nearPlatform then
            if root.Anchored or not parked.map or parked.map.Parent ~= workspace then
                message("Safe Zone: map return unavailable; platform kept")
                return false
            end
            local ok = pcall(function() character:PivotTo(parked.returnFrame) end)
            if not ok then message("Safe Zone: return failed; platform kept"); return false end
            pcall(function()
                root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
            end)
        end
        farmPark = nil
        AngelHub.mm2FarmActive = farmBelowEngaged == true
        pcall(function() parked.part:Destroy() end)
        return true
    end
    local function parkFarmCharacter(character, root, map, returnFrame)
        if not returnFrame or not map or map.Parent ~= workspace or not farmOnMap(root, map) then return false end
        if farmPark and not leaveFarmPark() then return false end
        local original = returnFrame.Position
        local destroyY = workspace.FallenPartsDestroyHeight
        if type(destroyY) ~= "number" or destroyY ~= destroyY or math.abs(destroyY) > 1000000 then destroyY = -500 end
        local safeY = math.max(original.Y + 280, 380, destroyY + 80)
        local platformPosition = Vector3.new(original.X + 650, safeY, original.Z + 650)
        local lobbyRef = farmLobbyRef()
        if lobbyRef and (platformPosition - lobbyRef.Position).Magnitude < 400 then
            platformPosition = Vector3.new(original.X - 650, safeY, original.Z - 650)
        end
        if lobbyRef and (platformPosition - lobbyRef.Position).Magnitude < 400 then return false end
        local part
        local ok = pcall(function()
            part = Instance.new("Part")
            part.Name = "AngelHub_FarmSafeZone"
            part.Anchored = true; part.CanCollide = true; part.CanQuery = false; part.CanTouch = false
            part.CastShadow = false; part.Size = Vector3.new(64, 4, 64)
            part.Material = Enum.Material.SmoothPlastic; part.Transparency = 0.15
            part.CFrame = CFrame.new(platformPosition)
            part.Parent = workspace
        end)
        if not ok or not part or not part.Parent then
            if part then pcall(function() part:Destroy() end) end
            message("Safe Zone: could not create platform")
            return false
        end
        local moved = pcall(function() character:PivotTo(CFrame.new(platformPosition + Vector3.new(0, 5, 0))) end)
        if not moved then pcall(function() part:Destroy() end); message("Safe Zone: move failed"); return false end
        farmPark = {character = character, map = map, part = part, returnFrame = returnFrame, position = platformPosition, parkedAt = os.clock()}
        AngelHub.mm2FarmActive = true
        pcall(function()
            root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
            root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
        end)
        return true
    end
    local function farmUsable(coin, map)
        if not coin or not coin.Parent or not coin:IsA("BasePart") or not coin:IsDescendantOf(map) then return false end
        if coin:GetAttribute("Collected") == true or coin:GetAttribute("Delete") == true then return false end
        local visual = coin:FindFirstChild("CoinVisual")
        if visual and (visual:GetAttribute("Collected") == true or visual:GetAttribute("Delete") == true) then return false end
        return true
    end
    local function farmScan(map)
        local found = {}
        local container = map:FindFirstChild("CoinContainer")
        local searchRoot = container or map
        for _, object in ipairs(searchRoot:GetDescendants()) do
            if (object.Name == "Coin_Server" or object.Name == "ServerCoinPart") and farmUsable(object, map) then
                table.insert(found, object)
            end
        end
        farmCoins = found
    end
    local function farmEvents()
        local ok, storage = pcall(function() return game:GetService("ReplicatedStorage") end)
        local remotes = ok and storage and storage:FindFirstChild("Remotes")
        local gameplay = remotes and remotes:FindFirstChild("Gameplay")
        local collected = gameplay and gameplay:FindFirstChild("CoinCollected")
        local ended = gameplay and gameplay:FindFirstChild("RoundEndFade")
        if not collected or not collected:IsA("RemoteEvent") or not ended or not ended:IsA("RemoteEvent") then return nil end
        return gameplay, collected, ended
    end
    local function clearSavedBag()
        savedRoundMap, savedRoundCharacter, savedAmount, savedLimit, savedKnown = nil, nil, 0, 40, false
    end
    local function bindPassiveRound()
        local gameplay, collected, ended = farmEvents()
        if not gameplay or gameplay == passiveBound then return end
        for _, connection in ipairs(passiveConnections) do connection:Disconnect() end
        table.clear(passiveConnections)
        passiveBound = gameplay
        table.insert(passiveConnections, collected.OnClientEvent:Connect(function(_, amount, limit)
            local character, humanoid, root = characterParts()
            local map = mm2Map()
            if not humanoid or not farmOnMap(root, map) or (farmWaitingMap and farmWaitingMap == map) then return end
            if savedRoundMap ~= map or savedRoundCharacter ~= character then
                savedRoundMap, savedRoundCharacter, savedAmount, savedLimit, savedKnown = map, character, 0, 40, false
            end
            if type(limit) == "number" and limit >= 1 then savedLimit = limit end
            if type(amount) == "number" and amount >= 0 then
                savedAmount, savedKnown = amount, true
            end
        end))
        table.insert(passiveConnections, ended.OnClientEvent:Connect(clearSavedBag))
        for _, name in ipairs({"RoundStart", "RoleSelect", "ShowRoleSelect", "ShowRoleSelectNew"}) do
            local event = gameplay:FindFirstChild(name)
            if event and event:IsA("RemoteEvent") then
                table.insert(passiveConnections, event.OnClientEvent:Connect(clearSavedBag))
            end
        end
    end
    local function farmStart(gameplay, collected, ended)
        bindPassiveRound()
        farmStop()
        local currentCharacter, _, currentRoot = characterParts()
        local currentMap = mm2Map()
        if savedKnown and savedRoundMap and currentMap == savedRoundMap and currentCharacter == savedRoundCharacter
            and currentRoot and farmOnMap(currentRoot, currentMap)
            and not (farmWaitingMap and farmWaitingMap == currentMap) then
            farmRoundMap, farmAmount, farmLimit, farmBagSampleKnown = savedRoundMap, savedAmount, savedLimit, true
        else
            farmAmount, farmLimit, farmBagSampleKnown = 0, 40, false
        end
        extensionSteps.farmFull.resetDone, extensionSteps.farmFull.resetAt = false,nil
        farmTickElapsed, farmScanElapsed, farmDone = 0, 0.5, false
        farmCounter("Coins Collected", farmTotal)
        local whole = math.floor(farmElapsed)
        farmCounter("Farm Time", string.format("%02d:%02d", math.floor(whole / 60), whole % 60))
        if farmAmount < math.max(1, farmLimit) then syncBagFromGui() end
        table.insert(farmConnections, collected.OnClientEvent:Connect(function(_, amount, limit)
            if not enabled["Auto Farm"] then return end
            local character, humanoid, root = characterParts()
            local map = mm2Map()
            if not humanoid or not farmOnMap(root, map) or (farmWaitingMap and farmWaitingMap == map) then return end
            if farmRoundMap ~= map then
                farmGeneration+=1;cancelFullActions();farmStartedCoins=false
                farmRoundMap, farmAmount, farmLimit, farmDone, farmBagSampleKnown = map, 0, 40, false, false
            end
            if farmMap ~= map or character ~= farmCharacter then
                farmStopMovement()
                farmMap, farmCharacter = map, character
                farmTarget, farmScanElapsed = nil, 0.5
                table.clear(farmCoins); table.clear(farmBlacklist)
            end
            if type(limit) == "number" and limit >= 1 then farmLimit = limit end
            if type(amount) == "number" and amount >= 0 then
                if amount > farmAmount then
                    farmTotal += farmBagSampleKnown and (amount - farmAmount) or 1
                    farmCounter("Coins Collected", farmTotal)
                    farmTarget, farmScanElapsed = nil, 0.5
                    farmPickupPause = COIN_PICKUP_DELAY
                end
                local bagCap = math.max(1, farmLimit)
                if farmAmount>=bagCap and amount<bagCap then farmGeneration+=1 end
                farmAmount, farmBagSampleKnown = amount, true
                savedRoundMap, savedRoundCharacter, savedAmount, savedLimit, savedKnown = map, character, farmAmount, farmLimit, true
                if amount < bagCap then
                    farmDone = false
                    extensionSteps.farmFull.resetDone, extensionSteps.farmFull.resetAt = false,nil
                    cancelFullActions()
                end
            end
        end))
        local function endFarmRound()
            if not enabled["Auto Farm"] then return end
            clearSavedBag()
            farmWaitingMap = farmMap or mm2Map();farmGeneration+=1;farmStartedCoins=false;cancelFullActions()
            extensionSteps.farmFull.resetDone, extensionSteps.farmFull.resetAt = false,nil
            farmStopMovement(); leaveFarmPark(); farmMap, farmCharacter, farmRoundMap, farmTarget = nil, nil, nil, nil
            farmParticipantMap, farmParticipantCharacter, farmParticipantHuman = nil, nil, nil
            farmDeadPending, farmDeadAttempted = false, false
            table.clear(farmCoins)
        end
        table.insert(farmConnections, ended.OnClientEvent:Connect(endFarmRound))
        for _, name in ipairs({"RoundStart", "RoleSelect", "ShowRoleSelect", "ShowRoleSelectNew", "CoinsStarted"}) do
            local remote = gameplay:FindFirstChild(name)
            if remote and remote:IsA("RemoteEvent") then
                table.insert(farmConnections, remote.OnClientEvent:Connect(function(duration)
                    if name == "RoundStart" and (not tonumber(duration) or tonumber(duration)<=0) then endFarmRound()
                    else farmWaitingMap = nil end
                end))
            end
        end
    end
    local fullOrder={"Auto Kill All When Full Bag","Fling Murder After Full Bag","Fling Sheriff After Full Bag"}
    cancelFullActions=function()
        local full=extensionSteps.farmFull
        full.active=nil;full.waitName=nil;full.waitAt=nil;full.returnFrame=nil;full.done={}
        if AngelHub.mm2CancelOwnedFling then AngelHub.mm2CancelOwnedFling("farm")end
        if AngelHub.mm2CancelFarmKills then AngelHub.mm2CancelFarmKills()end
    end
    local function fullPending()
        local full=extensionSteps.farmFull
        if full.active then return true end
        for _,name in ipairs(fullOrder)do if V[name] and not full.done[name] then return true end end
        return false
    end
    local function fullActionStep(character,human,root,map)
        local full=extensionSteps.farmFull
        if full.active then
            if (AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner=="farm")
                or (AngelHub.mm2KnifeKillBusy and AngelHub.mm2KnifeKillOwner=="farm") then return true end
            full.active=nil
        end
        local name
        for _,candidate in ipairs(fullOrder)do if V[candidate] and not full.done[candidate] then name=candidate;break end end
        if not name then return false end
        local function hasWeapon(player,toolName)
            local c=player and player.Character
            local bp=player and player:FindFirstChildOfClass("Backpack")
            return (c and c:FindFirstChild(toolName)~=nil) or (bp and bp:FindFirstChild(toolName)~=nil)
        end
        local function findFullTarget(wanted)
            for _,player in ipairs(playersService:GetPlayers())do
                if player~=localPlayer then
                    local found=AngelHub.getMM2Role and AngelHub.getMM2Role(player)
                    if found==wanted or (wanted=="Sheriff" and found=="Hero") then return player end
                end
            end
            local toolName=wanted=="Murderer" and "Knife" or "Gun"
            for _,player in ipairs(playersService:GetPlayers())do
                if player~=localPlayer and hasWeapon(player,toolName) then
                    local c=player.Character
                    local h=c and c:FindFirstChildOfClass("Humanoid")
                    if h and h.Health>0 then return player end
                end
            end
            return nil
        end
        if full.waitName~=name then full.waitName=name;full.waitAt=os.clock() end
        local role=AngelHub.getMM2Role and AngelHub.getMM2Role(localPlayer)
        local target
        if name~="Auto Kill All When Full Bag" then
            local wanted=name=="Fling Murder After Full Bag" and "Murderer" or "Sheriff"
            if AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles(false) end
            target=findFullTarget(wanted)
            if not target and AngelHub.refreshMM2Roles then
                AngelHub.refreshMM2Roles(true)
                target=findFullTarget(wanted)
            end
        elseif AngelHub.refreshMM2Roles then
            AngelHub.refreshMM2Roles(false)
        end
        local ticket=farmGeneration
        local function hasKnife()
            return hasWeapon(localPlayer,"Knife")
        end
        local function valid()
            local c,h,r=characterParts()
            if stopped or not enabled["Auto Farm"] or V[name]~=true or farmGeneration~=ticket
                or full.active~=name or c~=character or h~=human or r~=root or mm2Map()~=map
                or farmAmount<math.max(1,farmLimit) or (farmWaitingMap and farmWaitingMap==map) then return false end
            if not farmOnMap(r,map) and not (AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner=="farm") then return false end
            if name=="Auto Kill All When Full Bag" then
                local currentRole=AngelHub.getMM2Role and AngelHub.getMM2Role(localPlayer)
                return currentRole=="Murderer" or (currentRole==nil and hasKnife())
            end
            if target then
                local current=AngelHub.getMM2Role and AngelHub.getMM2Role(target)
                local wanted=name=="Fling Murder After Full Bag" and "Murderer" or "Sheriff"
                local toolName=wanted=="Murderer" and "Knife" or "Gun"
                local matchesRole=(current==wanted or (wanted=="Sheriff" and current=="Hero"))
                    or (current==nil and hasWeapon(target,toolName))
                return matchesRole and AngelHub.farmTargetAllowed(target,map)==true
            end
            return true
        end
        local started=false
        full.active=name
        if name=="Auto Kill All When Full Bag" then
            if (role=="Murderer" or (role==nil and hasKnife())) and AngelHub.mm2StartFarmKills then
                started=AngelHub.mm2StartFarmKills(valid)==true
            end
        elseif target and AngelHub.mm2StartOwnedFling then
            started=AngelHub.mm2StartOwnedFling("farm",target,valid,false)==true
        end
        if started then
            full.done[name]=true;full.waitName=nil;full.waitAt=nil
            message(name..": intento iniciado; resultado no confirmado")
            return true
        end
        full.active=nil
        if os.clock()-full.waitAt>=10 then
            full.done[name]=true;full.waitName=nil;full.waitAt=nil
            message(name..": objetivo o accion no disponible")
        end
        return true
    end
    syncBagFromGui = function()
        pcall(function()
            local function checkText(text)
                if type(text)~="string" or text=="" then return false end
                local cur,cap=text:match("(%d+)%s*/%s*(%d+)")
                if cur and cap then
                    local a,b=tonumber(cur),tonumber(cap)
                    if b and b>=1 then farmLimit=b end
                    if a and a>=0 and a>farmAmount then farmAmount,farmBagSampleKnown=a,true end
                    return farmAmount>=math.max(1,farmLimit)
                end
                if string.find(string.lower(text),"full",1,true) then
                    farmAmount,farmBagSampleKnown=math.max(1,farmLimit),true
                    return true
                end
                local single=tonumber(text:match("(%d+)"))
                if single and single>=0 and single>farmAmount then
                    farmAmount,farmBagSampleKnown=single,true
                    return farmAmount>=math.max(1,farmLimit)
                end
                return false
            end
            local pg=localPlayer:FindFirstChildOfClass("PlayerGui")
            local main=pg and pg:FindFirstChild("MainGUI")
            local gameGui=main and main:FindFirstChild("Game")
            local bag=(gameGui and (gameGui:FindFirstChild("CoinBag") or gameGui:FindFirstChild("Coins",true)))
                or (main and main:FindFirstChild("CoinBag",true))
            if not bag then return end
            for _,name in ipairs({"Coins","Amount","CoinAmount"})do
                local child=bag:FindFirstChild(name)
                if child then
                    if child:IsA("TextLabel") and checkText(child.Text) then break end
                    if (child:IsA("IntValue") or child:IsA("NumberValue")) and type(child.Value)=="number" and child.Value>farmAmount then
                        farmAmount,farmBagSampleKnown=child.Value,true
                        if farmAmount>=math.max(1,farmLimit) then break end
                    end
                end
            end
            if farmAmount<math.max(1,farmLimit) and bag.GetDescendants then
                for _,desc in ipairs(bag:GetDescendants())do
                    if desc:IsA("TextLabel") and checkText(desc.Text) then break end
                    if (desc:IsA("IntValue") or desc:IsA("NumberValue")) and type(desc.Value)=="number" and desc.Value>farmAmount then
                        farmAmount,farmBagSampleKnown=desc.Value,true
                        if farmAmount>=math.max(1,farmLimit) then break end
                    end
                end
            elseif farmAmount<math.max(1,farmLimit) then
                local label=bag:FindFirstChildWhichIsA("TextLabel",true)
                if label and label:IsA("TextLabel") then checkText(label.Text) end
            end
            if farmAmount>=math.max(1,farmLimit) then
                local map=mm2Map()
                if map and localPlayer.Character then
                    savedRoundMap,savedRoundCharacter,savedAmount,savedLimit,savedKnown=map,localPlayer.Character,farmAmount,farmLimit,true
                end
            end
        end)
    end
    local function tryDeadMurderFling(character,humanoid,root,roundMap)
        if not V["Fling Murder After Full Bag"] or not farmDeadPending or farmDeadAttempted or not roundMap then return end
        if AngelHub.mm2FlingBusy or not AngelHub.mm2StartOwnedFling then return end
        if AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles() end
        local target
        for _,player in ipairs(playersService:GetPlayers()) do
            if player~=localPlayer and AngelHub.getMM2Role and AngelHub.getMM2Role(player)=="Murderer"
                and AngelHub.farmTargetAllowed and AngelHub.farmTargetAllowed(player,roundMap) then
                target=player;break
            end
        end
        if not target then return end
        local function validDead()
            return not stopped and enabled["Auto Farm"] and V["Fling Murder After Full Bag"]==true
                and not (farmWaitingMap and farmWaitingMap==roundMap)
                and farmDeadPending and localPlayer.Character==character and humanoid.Health>0
                and mm2Map()==roundMap and not farmOnMap(root,roundMap)
                and AngelHub.getMM2Role and AngelHub.getMM2Role(target)=="Murderer"
                and AngelHub.farmTargetAllowed and AngelHub.farmTargetAllowed(target,roundMap)==true
        end
        if AngelHub.mm2StartOwnedFling("farm",target,validDead,true) then
            farmDeadAttempted=true
            message("Fling Murder After Full Bag: Murderer atacado desde el lobby")
        end
    end
    AngelHub.farmFullTicket=function()return farmGeneration end
    AngelHub.farmFullAllowed=function()
        local character,human,root=characterParts();local map=mm2Map()
        return not stopped and enabled["Auto Farm"] and V["Auto Grab Gun And Shoot"] and farmAmount>=math.max(1,farmLimit)
            and character~=nil and human~=nil and root~=nil and not root.Anchored and not human.Sit
            and farmOnMap(root,map) and not (farmWaitingMap and farmWaitingMap==map) and not AngelHub.mm2FlingBusy
    end
    local function engageBelow(character,humanoid,root)
        if not farmBelowEngaged then
            if humanoid.FloorMaterial==Enum.Material.Air then return false end
            farmHomeCFrame, farmBelowEngaged = root.CFrame, true
        end
        AngelHub.mm2FarmActive = true
        for _,object in ipairs(character:GetDescendants()) do
            if object:IsA("BasePart") then
                if farmCollision[object]==nil then farmCollision[object]=object.CanCollide end
                object.CanCollide=false
            end
        end
        apply("farmBody",humanoid,{PlatformStand=true,AutoRotate=false})
        apply("farmSize",root,{Size=Vector3.new(4,8,4)})
        return true
    end
    mm2FarmStep = function(dt, character, humanoid, root)
        if not enabled["Auto Farm"] then return end
        local safeDt = math.max(dt or 0, 0)
        farmElapsed += safeDt
        farmPickupPause = math.max(0, farmPickupPause - safeDt)
        farmTouchCooldown = math.max(0, farmTouchCooldown - safeDt)
        local seconds = math.floor(farmElapsed)
        farmCounter("Farm Time", string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60))
        farmTickElapsed += safeDt
        if farmTickElapsed < 0.1 then return end
        local elapsed = farmTickElapsed
        farmTickElapsed = 0
        local map = mm2Map()
        if farmParticipantMap and map ~= farmParticipantMap then
            farmParticipantMap, farmParticipantCharacter, farmParticipantHuman = nil, nil, nil
            farmDeadPending, farmDeadAttempted = false, false
        end
        if farmParticipantHuman and (farmParticipantHuman.Health <= 0 or (character and character ~= farmParticipantCharacter)) then
            if not farmDeadAttempted then farmDeadPending = true end
        end
        if character and humanoid and humanoid.Health > 0 and root and not root.Anchored
            and farmOnMap(root, map) and not (farmWaitingMap and farmWaitingMap == map) then
            farmParticipantMap, farmParticipantCharacter, farmParticipantHuman = map, character, humanoid
        end
        if V["Auto Grab Gun And Shoot"] and not fullPending() and os.clock()>=grabNext and AngelHub.farmFullAllowed() then
            grabNext=os.clock()+.25
            if AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles()end
            local role=AngelHub.getMM2Role and AngelHub.getMM2Role(localPlayer)
            local backpack=localPlayer:FindFirstChildOfClass("Backpack")
            local gun=character:FindFirstChild("Gun") or (backpack and backpack:FindFirstChild("Gun"))
            local knife=character:FindFirstChild("Knife") or (backpack and backpack:FindFirstChild("Knife"))
            if gun and AngelHub.farmGrabShoot then AngelHub.farmGrabShoot()
            elseif (not role or role=="Innocent") and not knife then
                if AngelHub.actions and AngelHub.actions["Get Gun"] then AngelHub.actions["Get Gun"]() end
                gun=character:FindFirstChild("Gun") or (backpack and backpack:FindFirstChild("Gun"))
                if not gun then
                    local drop=AngelHub.findMM2DroppedGun and AngelHub.findMM2DroppedGun()
                    local touch=drop and (drop:IsA("BasePart") and drop or drop:FindFirstChild("Handle",true) or drop:FindFirstChildWhichIsA("BasePart",true))
                    if touch and touch:IsA("BasePart") and touch:IsDescendantOf(workspace) and farmOnMap(touch,map) then
                        local destroyY=workspace.FallenPartsDestroyHeight
                        if type(destroyY)~="number" or destroyY~=destroyY or math.abs(destroyY)>1000000 then destroyY=-500 end
                        if touch.Position.Y>destroyY+40 then
                            local returnCf=extensionSteps.farmFull.returnFrame or root.CFrame
                            extensionSteps.farmFull.returnFrame=returnCf
                            pcall(function()
                                character:PivotTo(touch.CFrame)
                                root.AssemblyLinearVelocity=Vector3.zero
                                root.AssemblyAngularVelocity=Vector3.zero
                            end)
                            if type(firetouchinterest)=="function" then
                                pcall(firetouchinterest,root,touch,0)
                                pcall(firetouchinterest,root,touch,1)
                            end
                            gun=character:FindFirstChild("Gun") or (backpack and backpack:FindFirstChild("Gun"))
                            if gun and AngelHub.farmGrabShoot then AngelHub.farmGrabShoot() end
                        end
                    end
                end
            end
        end
        if farmPark then
            if V["Farm Safe Zone"] and not fullPending() and character == farmPark.character and humanoid and root
                and farmPark.map == map
                and ((root.Position - farmPark.position).Magnitude <= 120 or (os.clock() - (farmPark.parkedAt or 0)) < 0.05) then return end
            if not leaveFarmPark() then return end
        end
        if farmCharacter and (character~=farmCharacter or not humanoid or not root) then
            farmGeneration+=1;cancelFullActions();farmStartedCoins=false
            farmAmount,farmDone,farmBagSampleKnown=0,false,false
            clearSavedBag()
            extensionSteps.farmFull.resetDone,extensionSteps.farmFull.resetAt=false,nil
        end
        if not character or not humanoid or not root or root.Anchored or not farmOnMap(root, map) or (farmWaitingMap and farmWaitingMap == map) then
            farmStopMovement(); farmMap, farmCharacter, farmTarget = nil, nil, nil
            if farmParticipantMap and map == farmParticipantMap and not (farmWaitingMap and farmWaitingMap == map)
                and character and humanoid and humanoid.Health > 0 and root and not root.Anchored and not humanoid.Sit
                and not farmOnMap(root, farmParticipantMap) then
                tryDeadMurderFling(character, humanoid, root, farmParticipantMap)
            end
            return
        end
        if farmRoundMap ~= map then
            farmGeneration+=1;cancelFullActions();farmStartedCoins=false
            if savedKnown and savedRoundMap == map and savedRoundCharacter == character then
                farmRoundMap, farmAmount, farmLimit, farmDone, farmBagSampleKnown = map, savedAmount, savedLimit, false, true
            else
                farmRoundMap, farmAmount, farmLimit, farmDone, farmBagSampleKnown = map, 0, 40, false, false
            end
        end
        if map ~= farmMap or character ~= farmCharacter then
            farmStopMovement()
            farmMap, farmCharacter = map, character
            farmTarget, farmScanElapsed = nil, 0.5
            table.clear(farmCoins); table.clear(farmBlacklist)
        end
        if farmAmount < math.max(1, farmLimit) then syncBagFromGui() end
        if farmAmount >= math.max(1, farmLimit) then
            if extensionSteps.farmFull.active then
                if fullActionStep(character,humanoid,root,map) then return end
            end
            local wasBelow, belowHome = farmBelowEngaged, farmHomeCFrame
            if belowHome then extensionSteps.farmFull.returnFrame=belowHome end
            farmStopMovement()
            if fullActionStep(character,humanoid,root,map) then return end
            if V["Reset When Full Coin Bag"] == true and not extensionSteps.farmFull.resetDone then
                local full = extensionSteps.farmFull
                if not full.resetAt then full.resetAt = os.clock() + (V["Auto Grab Gun And Shoot"] == true and 2.2 or 0) end
                if os.clock() >= full.resetAt and enabled["Auto Farm"] and localPlayer.Character == character then
                    full.resetDone = true
                    pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.Dead) end)
                    pcall(function() humanoid.Health = 0 end)
                    pcall(function() if humanoid.Health > 0 then character:BreakJoints() end end)
                end
                return
            end
            if not farmDone then
                farmDone = true
                local spawns = map:FindFirstChild("Spawns") or map:FindFirstChild("Spawns", true)
                local part = spawnPart(spawns)
                if V["Farm Safe Zone"] then
                    local returnFrame = extensionSteps.farmFull.returnFrame or belowHome or root.CFrame or (part and (part.CFrame + Vector3.new(0, 3, 0)))
                    if not parkFarmCharacter(character, root, map, returnFrame) then message("Safe Zone unavailable") end
                elseif not wasBelow then
                    local returnFrame = extensionSteps.farmFull.returnFrame
                    if returnFrame and (root.Position - returnFrame.Position).Magnitude > 10 and farmOnMap(root, map) then
                        pcall(function()
                            root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                            root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                            character:PivotTo(returnFrame)
                            pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
                            root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                            root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                        end)
                    end
                end
            end
            return
        end
        farmScanElapsed += elapsed
        if farmScanElapsed >= 0.5 then farmScanElapsed = 0; farmScan(map) end
        local best, bestDistance
        local now = os.clock()
        for _, coin in ipairs(farmCoins) do
            if farmUsable(coin, map) and (not farmBlacklist[coin] or farmBlacklist[coin] <= now) then
                local distance = (coin.Position - root.Position).Magnitude
                if not bestDistance or distance < bestDistance then best, bestDistance = coin, distance end
            end
        end
        if not best then
            farmTarget = nil
            if not farmStartedCoins and V["Stay Under When Round Starts"] then
                local destroyY=workspace.FallenPartsDestroyHeight
                if type(destroyY)~="number" or destroyY~=destroyY or math.abs(destroyY)>1000000 then destroyY=-500 end
                if root.Position.Y>destroyY+100 and engageBelow(character,humanoid,root) then
                    farmInitialHold=true
                    local home=farmHomeCFrame.Position
                    farmHoverTarget=Vector3.new(home.X,math.max(home.Y-8,destroyY+80),home.Z)
                end
                return
            end
            if farmInitialHold then farmStopMovement();return end
            if farmBelowEngaged then
                local y = farmHoverTarget and farmHoverTarget.Y or root.Position.Y
                farmHoverTarget = Vector3.new(root.Position.X, y, root.Position.Z)
            else farmStopMovement() end
            return
        end
        if best ~= farmTarget then
            farmTarget, farmTargetAt, farmBestDistance = best, now, bestDistance
        elseif bestDistance < farmBestDistance - 0.35 then
            farmBestDistance, farmTargetAt = bestDistance, now
        end
        if now - farmTargetAt > 6 then
            farmBlacklist[best] = now + 6; farmTarget = nil
            if farmBelowEngaged then
                local y = farmHoverTarget and farmHoverTarget.Y or root.Position.Y
                farmHoverTarget = Vector3.new(root.Position.X, y, root.Position.Z)
            else farmStopMovement() end
            return
        end
        do -- Below is the only Auto Farm movement mode.
            if not engageBelow(character,humanoid,root) then return end
            farmStartedCoins=true;farmInitialHold=false
            local destroyY = workspace.FallenPartsDestroyHeight
            if type(destroyY) ~= "number" or destroyY ~= destroyY or math.abs(destroyY) > 1000000 then destroyY = -500 end
            local low = math.max(destroyY + 40, farmHomeCFrame.Position.Y - 90)
            local high = math.max(low, farmHomeCFrame.Position.Y + 80)
            farmHoverTarget = Vector3.new(best.Position.X, math.clamp(best.Position.Y - 3, low, high), best.Position.Z)
            if bestDistance <= 5 and farmTouchCooldown <= 0 and type(firetouchinterest) == "function" then
                farmTouchCooldown = COIN_PICKUP_DELAY
                farmPickupPause = COIN_PICKUP_DELAY
                pcall(firetouchinterest, root, best, 0); pcall(firetouchinterest, root, best, 1)
            end
            return
        end
    end
    local physicsOk, farmPhysicsSignal = pcall(function() return run.PreSimulation end)
    if not physicsOk or not farmPhysicsSignal then
        local ok, signal = pcall(function() return run.Stepped end)
        farmPhysicsSignal = ok and signal or nil
    end
    if farmPhysicsSignal then
        listen(farmPhysicsSignal, function(dt)
            if stopped or not enabled["Auto Farm"] or not farmBelowEngaged or not farmHoverTarget then return end
            local ok, err = pcall(function()
            local character, humanoid, root = characterParts()
            if character ~= farmCharacter or not humanoid or not root or root.Anchored then return end
            if not farmOnMap(root, farmMap) then farmStopMovement(); return end
            local destroyY = workspace.FallenPartsDestroyHeight
            if type(destroyY) ~= "number" or destroyY ~= destroyY or math.abs(destroyY) > 1000000 then destroyY = -500 end
            if root.Position.Y <= destroyY + 40 then
                AngelHub.setters["Auto Farm"](false); message("Auto Farm stopped: void guard"); return
            end
            if farmPickupPause > 0 then
                farmPickupPause = math.max(0, farmPickupPause - (tonumber(dt) or (1 / 60)))
                root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                return
            end
            local delta = farmHoverTarget - root.Position
            local flat = Vector3.new(delta.X, 0, delta.Z)
            local speed = math.clamp(tonumber(V["Farm Speed"]) or 16, 1, 28)
            local flatDist = flat.Magnitude
            local moveSpeed = flatDist < 1.2 and math.min(speed, flatDist * 20) or speed
            local direction = flatDist > 0.35 and flat.Unit or Vector3.new(0, 0, 0)
            root.AssemblyLinearVelocity = Vector3.new(direction.X * moveSpeed, math.clamp(delta.Y * 8, -speed, speed), direction.Z * moveSpeed)
            root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
            end)
            if not ok then
                warn("Angel Hub Below physics error: " .. tostring(err))
                if enabled["Auto Farm"] then AngelHub.setters["Auto Farm"](false); message("Auto Farm stopped: physics error") end
            end
        end)
    end
    local auraCoins, auraScanElapsed, auraTickElapsed = {}, 0, 0
    local auraCurrent, auraState
    local auraMap, auraCursor = nil, 1
    local function restoreCoinAura()
        local coin, saved = auraCurrent, auraState
        auraCurrent, auraState = nil, nil
        if not coin or not saved then return end
        pcall(function() if coin.CFrame == saved.appliedCFrame then coin.CFrame = saved.cframe end end)
        pcall(function() if coin.CanCollide == saved.appliedCollide then coin.CanCollide = saved.collide end end)
        if saved.visual then
            pcall(function() if saved.visual.Anchored == saved.appliedAnchored then saved.visual.Anchored = saved.anchored end end)
        end
        if saved.weld then
            pcall(function() if saved.weld.Enabled == saved.appliedWeld then saved.weld.Enabled = saved.weldEnabled end end)
        end
    end
    local function resetCoinAura()
        restoreCoinAura(); table.clear(auraCoins); auraScanElapsed, auraTickElapsed = 0.5, 0
        auraMap, auraCursor = nil, 1
    end
    local function mm2CoinAuraStep(dt, root)
        if not enabled["Coins Aura"] then return end
        auraTickElapsed += dt
        if auraTickElapsed < 0.08 then return end
        local elapsed = auraTickElapsed; auraTickElapsed = 0
        local map = mm2Map()
        if not root or root.Anchored or not farmOnMap(root, map) then restoreCoinAura(); return end
        if auraMap~=map then resetCoinAura();auraMap=map;auraScanElapsed=.5 end
        if enabled["Auto Farm"] and (farmPark or (farmWaitingMap and farmWaitingMap==map)
            or farmAmount>=math.max(1,farmLimit) or AngelHub.mm2KnifeKillBusy) then restoreCoinAura();return end
        auraScanElapsed += elapsed
        if auraScanElapsed >= 0.5 then
            auraScanElapsed = 0; table.clear(auraCoins)
            for _, object in ipairs(map:GetDescendants()) do
                if (object.Name == "Coin_Server" or object.Name == "ServerCoinPart") and farmUsable(object, map) then
                    table.insert(auraCoins, object)
                end
            end
        end
        -- Farm owns the coin positions it navigates toward. Aura must never
        -- move/anchor those targets: pulse nearby server parts in bounded batches.
        if enabled["Auto Farm"] then
            restoreCoinAura()
            local count=#auraCoins
            if count>0 then
                local examined, touched = 0,0
                if auraCursor>count then auraCursor=1 end
                while examined<count and touched<12 do
                    local coin=auraCoins[auraCursor]
                    auraCursor=auraCursor%count+1;examined+=1
                    if farmUsable(coin,map) and (coin.Position-root.Position).Magnitude<=15 then
                        pcall(firetouchinterest,root,coin,0);pcall(firetouchinterest,root,coin,1)
                        touched+=1
                    end
                end
            end
            return
        end
        local best, nearest
        for _, coin in ipairs(auraCoins) do
            if farmUsable(coin, map) then
                local position = coin == auraCurrent and auraState.cframe.Position or coin.Position
                local distance = (position - root.Position).Magnitude
                if distance <= 15 and (not nearest or distance < nearest) then best, nearest = coin, distance end
            end
        end
        if best ~= auraCurrent then
            restoreCoinAura()
            if best then
                auraCurrent = best
                auraState = {cframe = best.CFrame, collide = best.CanCollide}
                local visual = best:FindFirstChild("CoinVisual")
                if visual and visual:IsA("BasePart") then
                    auraState.visual, auraState.anchored = visual, visual.Anchored
                    local weld = visual:FindFirstChildOfClass("WeldConstraint")
                    if weld then auraState.weld, auraState.weldEnabled = weld, weld.Enabled end
                end
            end
        end
        if not best then return end
        local saved = auraState
        if saved.appliedCFrame and best.CFrame ~= saved.appliedCFrame then saved.cframe = best.CFrame end
        if saved.appliedCollide ~= nil and best.CanCollide ~= saved.appliedCollide then saved.collide = best.CanCollide end
        if saved.visual then saved.visual.Anchored = true; saved.appliedAnchored = true end
        if saved.weld then saved.weld.Enabled = false; saved.appliedWeld = false end
        best.CanCollide = false; saved.appliedCollide = false
        best.CFrame = root.CFrame; saved.appliedCFrame = root.CFrame
        pcall(firetouchinterest, root, best, 0); pcall(firetouchinterest, root, best, 1)
    end

    local oldFarm=AngelHub.setters["Auto Farm"]
    local function conflict()
        return false
    end
    AngelHub.setters["Auto Farm"]=function(value)
        local on=isMM2 and not stopped and value==true
        if on and V["Auto Farm"] then return end
        if on then
            if conflict() or not farmPhysicsSignal then
                oldFarm(false);message("Auto Farm: señales de fisica no disponibles");return false
            end
            local gameplay,collected,ended=farmEvents()
            if not gameplay then oldFarm(false);message("Auto Farm: señales de MM2 no disponibles");return false end
            -- Undo any standalone Aura relocation before Farm scans targets.
            resetCoinAura();oldFarm(true);farmStart(gameplay,collected,ended)
            if AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles()end
        else AngelHub.mm2FarmActive=false;oldFarm(false);farmStop();if AngelHub.releaseMM2Roles then AngelHub.releaseMM2Roles()end end
    end
    local oldGrab=AngelHub.setters["Auto Grab Gun And Shoot"]
    AngelHub.setters["Auto Grab Gun And Shoot"]=function(value)
        local before=V["Auto Grab Gun And Shoot"]
        oldGrab(isMM2 and not stopped and value==true)
        if V["Auto Grab Gun And Shoot"]~=before then farmGeneration+=1 end
        if V["Auto Farm"] and V["Auto Grab Gun And Shoot"] and AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles()
        elseif AngelHub.releaseMM2Roles then AngelHub.releaseMM2Roles()end
    end
    for _,name in ipairs(fullOrder)do
        local oldOption=AngelHub.setters[name]
        if oldOption then AngelHub.setters[name]=function(value)
            local on=isMM2 and not stopped and value==true
            oldOption(on)
            local full=extensionSteps.farmFull
            if not on then
                if full.active==name then
                    if name=="Auto Kill All When Full Bag" then
                        if AngelHub.mm2CancelFarmKills then AngelHub.mm2CancelFarmKills()end
                    elseif AngelHub.mm2CancelOwnedFling then AngelHub.mm2CancelOwnedFling("farm")end
                    full.active=nil
                elseif name=="Fling Murder After Full Bag" and AngelHub.mm2FlingOwner=="farm" and AngelHub.mm2CancelOwnedFling then
                    AngelHub.mm2CancelOwnedFling("farm")
                end
            end
            if on and V["Auto Farm"] and farmAmount>=math.max(1,farmLimit) and not full.done[name] then farmDone=false end
            if V["Auto Farm"] and AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles()end
        end end
    end
    local oldStayUnder=AngelHub.setters["Stay Under When Round Starts"]
    if oldStayUnder then AngelHub.setters["Stay Under When Round Starts"]=function(value)
        oldStayUnder(isMM2 and not stopped and value==true)
        if not value and farmInitialHold then farmStopMovement() end
    end end
    local oldSafe=AngelHub.setters["Farm Safe Zone"]
    AngelHub.setters["Farm Safe Zone"]=function(value)
        oldSafe(value==true)
        if not value then leaveFarmPark() elseif V["Auto Farm"] and farmAmount>=math.max(1,farmLimit) then farmDone=false end
    end
    local oldAura=AngelHub.setters["Coins Aura"]
    AngelHub.setters["Coins Aura"]=function(value)
        local on=isMM2 and not stopped and value==true and type(firetouchinterest)=="function"
        oldAura(on);resetCoinAura()
    end
    if isMM2 then pcall(bindPassiveRound) end
    connectInput(run.Heartbeat,function(dt)
        if stopped then return end
        if isMM2 and not passiveBound then pcall(bindPassiveRound) end
        if V["Coins Aura"] then
            local _,_,root=characterParts()
            if AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner~="win" then restoreCoinAura()
            else
                local auraOK,auraErr=pcall(mm2CoinAuraStep,dt,root)
                if not auraOK then warn("Angel Hub Coins Aura: "..tostring(auraErr));AngelHub.setters["Coins Aura"](false)end
            end
        end
        if not V["Auto Farm"] then return end
        if conflict() then AngelHub.setters["Auto Farm"](false);return end
        local character,human,root=characterParts()
        local ok,err=pcall(mm2FarmStep,dt,character,human,root)
        if not ok then warn("Angel Hub Auto Farm: "..tostring(err));AngelHub.setters["Auto Farm"](false)end
    end)
    screenGui.Destroying:Connect(function()
        stopped=true;AngelHub.mm2FarmActive=false;oldFarm(false);oldAura(false);resetCoinAura();farmStop()
        for _, connection in ipairs(passiveConnections) do connection:Disconnect() end
        table.clear(passiveConnections); passiveBound = nil
        AngelHub.farmFullTicket=nil;AngelHub.farmFullAllowed=nil;AngelHub.farmTargetAllowed=nil
    end)
end

-- Auto Unbox uses the live MM2 catalogue and a verified balance; no Robux.
local function installMM2Unbox(screenGui)
    local V=AngelHub.values
    local enabled=V
    local isMM2=game.PlaceId==142823291
    local stopped=false
    local mm2UnboxStep=function()end
    local function message(text) if AngelHub.status then AngelHub.status(text) else warn("Angel Hub: "..tostring(text)) end end
    local unbox = {}
    do
    -- Shop support uses only catalog and prices present in the live Sync module.
    local unboxCatalog, unboxList = {}, {}
    local unboxBusy, unboxCount, unboxNext, unboxReceipt, unboxRevealUntil = false, 0, 0, nil, 0
    local unboxRefreshAt, unboxRefreshing, unboxGeneration = 0, false, 0
    local pendingBoxSelection, pendingUnboxCurrency
    local oldBoxSelection, oldUnboxCurrency = AngelHub.setters["Box To Open"], AngelHub.setters["Pay With"]
    if oldBoxSelection then
        AngelHub.setters["Box To Open"] = function(value)
            if #unboxList == 0 and type(value) == "string" and value ~= "Waiting for boxes" then pendingBoxSelection = value; return end
            oldBoxSelection(value)
        end
    end
    if oldUnboxCurrency then
        AngelHub.setters["Pay With"] = function(value)
            if #unboxList == 0 and type(value) == "string" and value ~= "Auto" then pendingUnboxCurrency = value; return end
            oldUnboxCurrency(value)
        end
    end
    local function safeModule(module)
        if not module or not module:IsA("ModuleScript") then return nil end
        local ok, data = pcall(require, module)
        return ok and type(data) == "table" and data or nil
    end
    local function storageChild(name, child)
        local ok, storage = pcall(function() return game:GetService("ReplicatedStorage") end)
        local parent = ok and storage and storage:FindFirstChild(name)
        return parent and parent:FindFirstChild(child)
    end
    local function shopSync()
        return safeModule(storageChild("Database", "Sync"))
    end
    local function getUnboxProfile()
        return safeModule(storageChild("Modules", "ProfileData"))
    end
    local function unboxBalance(profile, currency)
        if type(profile) ~= "table" or currency == "Robux" then return nil end
        local amount = profile[currency]
        for _, section in ipairs({"Materials", "Weapons"}) do
            local item = profile[section]
            if type(amount) ~= "number" and type(item) == "table" and type(item.Owned) == "table" then amount = item.Owned[currency] end
        end
        if type(amount) == "number" and amount == amount and amount >= 0 and amount < 1000000000000 then return amount end
        return nil
    end
    local function unboxPrice(sync, id)
        local shop = sync.NewShop
        if type(shop) ~= "table" then return nil end
        local item = shop[id]
        if type(item) ~= "table" and type(shop.Weapons) == "table" then item = shop.Weapons[id] end
        if type(item) ~= "table" and type(shop.MysteryBox) == "table" then item = shop.MysteryBox[id] end
        return type(item) == "table" and type(item.Price) == "table" and item.Price or nil
    end
    local function refreshUnboxCatalog()
        if stopped or not isMM2 or unboxRefreshing then return end
        unboxRefreshing = true
        local ok, err = pcall(function()
            local sync = shopSync()
            if not sync then return end
            local list, ids = {}, {}
            local function add(id, data, category)
                if type(id) ~= "string" or ids[id] then return end
                local price = unboxPrice(sync, id)
                if type(price) ~= "table" then return end
                local accepted = {}
                for currency, amount in pairs(price) do
                    if type(currency) == "string" and currency ~= "Robux" and type(amount) == "number" and amount > 0 and amount < 1000000000 then
                        accepted[currency] = amount
                    end
                end
                if not next(accepted) then return end
                local name = type(data) == "table" and (type(data.Name) == "string" and data.Name
                    or (type(data.ItemData) == "table" and data.ItemData.Name)) or nil
                table.insert(list, {id = id, name = type(name) == "string" and name or id, category = category, prices = accepted})
                ids[id] = true
            end
            for _, category in ipairs({"MysteryBox", "Eggs"}) do
                if type(sync[category]) == "table" then
                    for id, data in pairs(sync[category]) do add(id, data, category) end
                end
            end
            local okStorage, storage = pcall(function() return game:GetService("ReplicatedStorage") end)
            local sharedServices = okStorage and storage and storage:FindFirstChild("SharedServices")
            local eventService = sharedServices and sharedServices:FindFirstChild("EventInfoService1")
            local direct = eventService and eventService:FindFirstChild("MysteryBoxes")
            if direct then for _, module in ipairs(direct:GetChildren()) do add(module.Name, safeModule(module), "MysteryBox") end end
            local events = eventService and eventService:FindFirstChild("EventList")
            if events then for _, event in ipairs(events:GetChildren()) do
                local module = event:FindFirstChild("MysteryBox")
                if module then add(module.Name, safeModule(module), "MysteryBox") end
            end end
            table.sort(list, function(a, b) if a.name == b.name then return a.id < b.id end return a.name < b.name end)
            local counts, labels, index, currencies = {}, {}, {}, {Auto = true}
            for _, entry in ipairs(list) do counts[entry.name] = (counts[entry.name] or 0) + 1 end
            for _, entry in ipairs(list) do
                local label = counts[entry.name] > 1 and (entry.name .. " (" .. entry.id .. ")") or entry.name
                table.insert(labels, label); index[label] = entry
                for currency in pairs(entry.prices) do currencies[currency] = true end
            end
            local choices = {"Auto"}
            for currency in pairs(currencies) do if currency ~= "Auto" then table.insert(choices, currency) end end
            table.sort(choices, function(a,b) if a == "Auto" then return b ~= "Auto" elseif b == "Auto" then return false end return a < b end)
            if stopped then return end
            unboxCatalog, unboxList = index, list
            if AngelHub.cycleOptions and AngelHub.cycleOptions["Box To Open"] then
                AngelHub.cycleOptions["Box To Open"](#labels > 0 and labels or {"Waiting for boxes"})
                AngelHub.cycleOptions["Pay With"](choices)
                if #list > 0 and pendingBoxSelection then
                    local wanted = pendingBoxSelection; pendingBoxSelection = nil
                    if index[wanted] then AngelHub.setters["Box To Open"](wanted) end
                end
                if #list > 0 and pendingUnboxCurrency then
                    local wanted = pendingUnboxCurrency; pendingUnboxCurrency = nil
                    if currencies[wanted] then AngelHub.setters["Pay With"](wanted) end
                end
            end
        end)
        unboxRefreshing = false
        if not ok then warn("Angel Hub box catalogue error: " .. tostring(err)) end
    end
    local function chooseUnboxCurrency(entry, profile)
        local selected = V["Pay With"]
        if selected ~= "Auto" then
            local price = entry.prices[selected]
            return price and unboxBalance(profile, selected) and selected or nil
        end
        -- Never select Gems or keys implicitly: those may have been purchased.
        local candidates = {"Coins", "Candies2025", "SnowTokens2024", "BeachBalls2025", "Candies2024", "Candies2022", "SnowTokens2023", "SnowTokens2022", "SnowTokens2020", "Eggs2025", "RareEggs2025", "Hearts2023"}
        for _, currency in ipairs(candidates) do
            local balance, price = unboxBalance(profile, currency), entry.prices[currency]
            if balance and price and balance >= price then return currency end
        end
        return nil
    end
    local function stopAutoUnbox(reason)
        if enabled["Auto Unbox"] then AngelHub.setters["Auto Unbox"](false) end
        if reason then message(reason) end
    end
    local function liveUnboxEntry(sync, entry)
        local bank = sync and sync[entry.category]
        if type(bank) == "table" and type(bank[entry.id]) == "table" then return true end
        if entry.category ~= "MysteryBox" then return false end
        local ok, storage = pcall(function() return game:GetService("ReplicatedStorage") end)
        local sharedServices = ok and storage and storage:FindFirstChild("SharedServices")
        local service = sharedServices and sharedServices:FindFirstChild("EventInfoService1")
        local direct = service and service:FindFirstChild("MysteryBoxes")
        local module = direct and direct:FindFirstChild(entry.id)
        if module and module:IsA("ModuleScript") then return true end
        local events = service and service:FindFirstChild("EventList")
        if events then for _, event in ipairs(events:GetChildren()) do
            local candidate = event:FindFirstChild("MysteryBox")
            if candidate and candidate.Name == entry.id and candidate:IsA("ModuleScript") then return true end
        end end
        return false
    end
    local function tryAutoUnbox(generation)
        if stopped or not enabled["Auto Unbox"] then return end
        local label, selection = V["Box To Open"], V["Pay With"]
        local entry = unboxCatalog[label]
        if not entry then return end
        local sync = shopSync()
        if not sync or not liveUnboxEntry(sync, entry) then return end
        local livePrices = unboxPrice(sync, entry.id)
        if not livePrices then return end
        local profile = getUnboxProfile()
        if not profile then return end
        if unboxReceipt then
            local observed = unboxBalance(profile, unboxReceipt.currency)
            if not observed or observed >= unboxReceipt.balance then return end
            unboxReceipt = nil
        end
        local currency = chooseUnboxCurrency(entry, profile)
        if not currency then return end
        local balance, price = unboxBalance(profile, currency), entry.prices[currency]
        if not balance or not price or balance < price or livePrices[currency] ~= price then return end
        local shop = storageChild("Remotes", "Shop")
        local remote = shop and shop:FindFirstChild("OpenCrate")
        local complete = shop and shop:FindFirstChild("CrateComplete")
        if not remote or not remote:IsA("RemoteFunction") or not complete or not complete:IsA("RemoteEvent") then return end
        if stopped or not enabled["Auto Unbox"] or generation ~= unboxGeneration
            or V["Box To Open"] ~= label or V["Pay With"] ~= selection then return end
        -- Keep a receipt across OFF/ON until the balance actually updates.
        unboxReceipt = {currency = currency, balance = balance}
        local ok, reward = pcall(function() return remote:InvokeServer(entry.id, entry.category, currency) end)
        if not ok or type(reward) ~= "string" or reward == "" or reward == "false" or reward == "nil" then
            if not stopped then stopAutoUnbox("Auto Unbox: uncertain result; no retry until balance changes") end
            return
        end
        unboxCount += 1
        local animated = false
        if not stopped and enabled["Auto Unbox"] and generation == unboxGeneration and V["Reveal Animation"] == "On" then
            local sync = shopSync()
            if not stopped and enabled["Auto Unbox"] and generation == unboxGeneration
                and entry.category == "MysteryBox" and sync and type(sync.MysteryBox) == "table" and type(sync.MysteryBox[entry.id]) == "table"
                and type(sync.MysteryBox[entry.id].Contents) == "table" and type(sync.Weapons) == "table" and type(sync.Weapons[reward]) == "table" then
                local controller = shop:FindFirstChild("BoxController")
                if controller and controller:IsA("BindableEvent") then
                    unboxRevealUntil = os.clock() + 5
                    animated = pcall(function() controller:Fire({{MysteryBoxId = entry.id, RewardedItemId = reward}}) end)
                end
            end
        end
        if not animated then pcall(function() complete:FireServer(reward) end) end
        if not stopped then
            message("Auto Unbox: " .. tostring(reward) .. " (" .. tostring(unboxCount) .. ")")
            if enabled["Auto Unbox"] and unboxCount >= math.max(1, tonumber(V["Max Boxes Per Run"]) or 10) then stopAutoUnbox("Auto Unbox: run limit reached") end
        end
    end
    mm2UnboxStep = function()
        if not isMM2 then return end
        if os.clock() >= unboxRefreshAt then
            unboxRefreshAt = os.clock() + 15
            task.spawn(refreshUnboxCatalog)
        end
        if not enabled["Auto Unbox"] or unboxBusy or os.clock() < unboxNext or os.clock() < unboxRevealUntil then return end
        unboxNext = os.clock() + math.max(0.8, tonumber(V["Unbox Delay"]) or 1.5)
        local generation = unboxGeneration
        unboxBusy = true
        task.spawn(function()
            local ok, err = pcall(tryAutoUnbox, generation)
            unboxBusy = false
            if not ok then
                warn("Angel Hub Auto Unbox error: " .. tostring(err))
                if not stopped then stopAutoUnbox("Auto Unbox stopped: runtime error") end
            end
        end)
    end
    function unbox.report()
        local entry = unboxCatalog[V["Box To Open"]]
        local profile = getUnboxProfile()
        if not entry then message("Auto Unbox: no priced boxes available"); return end
        local currency = chooseUnboxCurrency(entry, profile)
        if not currency then message(entry.name .. ": waiting for a known affordable balance"); return end
        message(entry.name .. ": " .. currency .. " " .. tostring(unboxBalance(profile, currency)) .. "/" .. tostring(entry.prices[currency]))
    end
    function unbox.toggle(value)
        unboxGeneration += 1
        if value then
            unboxCount, unboxNext, unboxRefreshAt = 0, 0, 0
            message("Auto Unbox spends selected currency; waits for verified balance")
        end
    end
    end
    local old=AngelHub.setters["Auto Unbox"]
    AngelHub.setters["Auto Unbox"]=function(value)
        local on=isMM2 and not stopped and value==true
        if on==V["Auto Unbox"] then return end
        old(on);unbox.toggle(on)
    end
    AngelHub.actions["Report Boxes And Coin"]=function()if not stopped and isMM2 then unbox.report()end end
    connectInput(game:GetService("RunService").Heartbeat,function()
        if stopped or not isMM2 then return end
        mm2UnboxStep()
    end)
    screenGui.Destroying:Connect(function()stopped=true;old(false);unbox.toggle(false)end)
end

-- Auto Win MM2: safe platform and opt-in attack paths from the prior menu.
local function installMM2Win(screenGui)
    local V=AngelHub.values
    local enabled=V
    local isMM2=game.PlaceId==142823291
    local stopped=false
    local function message(text)if AngelHub.status then AngelHub.status(text) else warn("Angel Hub: "..tostring(text))end end
    local function characterParts()
        local character=localPlayer.Character
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if not human or human.Health<=0 or not root or not root:IsA("BasePart")then return character,nil,nil end
        return character,human,root
    end
    local shooter={gameplay=function()
        local ok,rs=pcall(function()return game:GetService("ReplicatedStorage")end)
        local remotes=ok and rs and rs:FindFirstChild("Remotes")
        return remotes and remotes:FindFirstChild("Gameplay")
    end}
    local function mm2Map()return AngelHub.findMM2Map and AngelHub.findMM2Map()end
    local function spawnPart(container)
        if not container then return end
        if container:IsA("BasePart")then return container end
        return container:FindFirstChildWhichIsA("SpawnLocation",true) or container:FindFirstChildWhichIsA("BasePart",true)
    end
    local function farmOnMap(root,map)
        if not root or not map or map.Parent~=workspace then return false end
        local lobby=workspace:FindFirstChild("Lobby") or workspace:FindFirstChild("MainLobby") or workspace:FindFirstChild("RegularLobby")
        local lobbySpawns=lobby and (lobby:FindFirstChild("Spawns") or lobby:FindFirstChild("Spawns",true))
        local lobbyRef=spawnPart(lobbySpawns) or (lobby and (lobby:FindFirstChildWhichIsA("SpawnLocation",true) or lobby:FindFirstChildWhichIsA("BasePart",true)))
        local spawns=map:FindFirstChild("Spawns") or map:FindFirstChild("Spawns",true)
        local container=map:FindFirstChild("CoinContainer") or map:FindFirstChild("CoinAreas") or map:FindFirstChild("Coins")
        local reference=spawnPart(spawns) or spawnPart(container) or map:FindFirstChildWhichIsA("BasePart",true)
        return lobbyRef~=nil and reference~=nil and (root.Position-lobbyRef.Position).Magnitude>350 and (root.Position-reference.Position).Magnitude<=1500
    end
    local function knifeTargetValid(player,root,range)
        if not player or player==localPlayer or not player.Character then return end
        if not localPlayer.Neutral and localPlayer.Team and player.Team==localPlayer.Team then return end
        local character=player.Character
        local human=character:FindFirstChildOfClass("Humanoid")
        local target=character:FindFirstChild("HumanoidRootPart")
        if not human or human.Health<=0 or not target or not target:IsA("BasePart") then return end
        if character:FindFirstChild("Knife") then return end
        local backpack=player:FindFirstChildOfClass("Backpack")
        if backpack and backpack:FindFirstChild("Knife") then return end
        if (target.Position-root.Position).Magnitude>range then return end
        return target
    end
    local autoWin = {}
    do
        local connectionList, gameplayBound = {}, nil
        local roundCounted, roundBlocked = false, false
        local safe, accumulator = nil, 0
        local participantCharacter,participantHuman,deadPending,deadAttempted=nil,nil,false,false
        local sheriffNext,grabNext=0,0
        local murderGeneration, murderBusy, murderCooldown = 0, false, {}
        local victims = {}
        local releaseSafe
        local function restoreVictim(part, snapshot)
            if victims[part] ~= snapshot then return end
            victims[part] = nil
            pcall(function() if part.CFrame == snapshot.appliedFrame then part.CFrame = snapshot.frame end end)
            pcall(function() if part.CanCollide == false then part.CanCollide = snapshot.collide end end)
            pcall(function() if part.Anchored == true then part.Anchored = snapshot.anchored end end)
        end
        local function stopMurder()
            murderGeneration += 1
            for part, snapshot in pairs(victims) do restoreVictim(part, snapshot) end
            table.clear(murderCooldown)
        end
        local reasons = {
            Innocent = {Time = true, MurdererDied = true, MurdererLeft = true, InnocentsEscaped = true},
            Hero = {Time = true, MurdererDied = true, MurdererLeft = true},
            Sheriff = {MurdererDied = true, MurdererLeft = true, SheriffWin = true},
            Murderer = {MurdererWin = true},
        }
        local counterNames = {Innocent = "Innocent Wins", Hero = "Sheriff Wins", Sheriff = "Sheriff Wins", Murderer = "Murder Wins"}
        local function disconnect()
            for _, connection in ipairs(connectionList) do connection:Disconnect() end
            table.clear(connectionList); gameplayBound = nil
        end
        local function bind()
            local gameplay = shooter.gameplay()
            if gameplay == gameplayBound and gameplay then return true end
            disconnect()
            local victory = gameplay and gameplay:FindFirstChild("VictoryScreen")
            local ended = gameplay and gameplay:FindFirstChild("RoundEndFade")
            local starting = gameplay and (gameplay:FindFirstChild("RoundStart") or gameplay:FindFirstChild("RoleSelect")
                or gameplay:FindFirstChild("ShowRoleSelect") or gameplay:FindFirstChild("ShowRoleSelectNew"))
            if not victory or not victory:IsA("RemoteEvent") or not ended or not ended:IsA("RemoteEvent")
                or not starting or not starting:IsA("RemoteEvent") then return false end
            gameplayBound = gameplay
            table.insert(connectionList, victory.OnClientEvent:Connect(function(won, role, reason)
                if roundCounted then return end
                roundCounted = true
                if not enabled["Auto Win"] or won ~= true or type(role) ~= "string" or type(reason) ~= "string" then return end
                local valid, counter = reasons[role], counterNames[role]
                if not valid or not valid[reason] or not counter then return end
                local previous = tonumber(V[counter]) or 0
                if AngelHub.setters[counter] then AngelHub.setters[counter](math.max(0, math.floor(previous)) + 1) end
            end))
            table.insert(connectionList, ended.OnClientEvent:Connect(function()
                roundBlocked = true; stopMurder()
                if AngelHub.mm2CancelOwnedFling then AngelHub.mm2CancelOwnedFling("win") end
                participantCharacter,participantHuman,deadPending,deadAttempted=nil,nil,false,false
                if AngelHub.cancelWinShot then AngelHub.cancelWinShot() end
                releaseSafe()
            end))
            for _, name in ipairs({"RoundStart", "RoleSelect", "ShowRoleSelect", "ShowRoleSelectNew"}) do
                local remote = gameplay:FindFirstChild(name)
                if remote and remote:IsA("RemoteEvent") then
                    table.insert(connectionList, remote.OnClientEvent:Connect(function(duration)
                        if name == "RoundStart" and (not tonumber(duration) or tonumber(duration) <= 0) then return end
                        stopMurder()
                        if AngelHub.mm2CancelOwnedFling then AngelHub.mm2CancelOwnedFling("win") end
                        participantCharacter,participantHuman,deadPending,deadAttempted=nil,nil,false,false
                        if AngelHub.cancelWinShot then AngelHub.cancelWinShot() end
                        roundCounted, roundBlocked = false, false
                    end))
                end
            end
            return true
        end
        releaseSafe = function()
            if not safe then return true end
            local parked = safe
            local character, humanoid, root = characterParts()
            local near = character == parked.character and humanoid and root
                and (root.Position - parked.position).Magnitude <= 100
            if near then
                if root.Anchored or not parked.map or parked.map.Parent ~= workspace then
                    message("Auto Win: return unavailable; platform kept")
                    return false
                end
                local ok = pcall(function()
                    character:PivotTo(parked.returnFrame)
                    root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end)
                if not ok then message("Auto Win: return failed; platform kept"); return false end
            end
            safe = nil
            pcall(function() parked.part:Destroy() end)
            return true
        end
        local function murderStep(character, humanoid, root)
            if not enabled["Auto Win"] or not enabled["Insta Kill As Murder"] or roundBlocked or murderBusy
                or not safe or safe.character ~= character or safe.map ~= mm2Map() or safe.part.Parent ~= workspace
                or (root.Position - safe.position).Magnitude > 30 then return end
            local backpack = localPlayer:FindFirstChildOfClass("Backpack")
            local knife = character:FindFirstChild("Knife") or (backpack and backpack:FindFirstChild("Knife"))
            if not knife or not knife:IsA("Tool") or knife.Enabled == false or knife:GetAttribute("Disabled") == true then return end
            local batch = {}
            local now = os.clock()
            for _, player in ipairs(playersService:GetPlayers()) do
                local targetRoot = knifeTargetValid(player, root, math.huge)
                if targetRoot and farmOnMap(targetRoot, safe.map) and now >= (murderCooldown[player] or 0) then
                    table.insert(batch, {player = player, root = targetRoot, character = player.Character})
                end
            end
            if #batch == 0 then return end
            murderBusy = true
            local generation, parked = murderGeneration, safe
            for _, entry in ipairs(batch) do murderCooldown[entry.player] = now + 0.9 end
            task.spawn(function()
                local function stillValid()
                    return not stopped and enabled["Auto Win"] and enabled["Insta Kill As Murder"] and not roundBlocked
                        and generation == murderGeneration and safe == parked and parked.part.Parent == workspace and parked.map == mm2Map()
                        and localPlayer.Character == character and humanoid.Health > 0 and not root.Anchored
                        and (root.Position - parked.position).Magnitude <= 30
                end
                local ok, err = pcall(function()
                    if not stillValid() then return end
                    if knife.Parent ~= character then
                        if not backpack or knife.Parent ~= backpack then return end
                        humanoid:EquipTool(knife)
                    end
                    if not stillValid() or knife.Parent ~= character or knife.Enabled == false or knife:GetAttribute("Disabled") == true then return end
                    local handle = knife:FindFirstChild("Handle")
                    local events = knife:FindFirstChild("Events")
                    local touched = events and events:FindFirstChild("HandleTouched")
                    if not handle or not handle:IsA("BasePart") or not (touched and touched:IsA("RemoteEvent")) and type(firetouchinterest) ~= "function" then return end
                    knife:Activate()
                    local stab = knife:FindFirstChild("Stab")
                    if stab and stab:IsA("RemoteEvent") then pcall(function() stab:FireServer("Slash") end) end
                    if not stillValid() or knife.Parent ~= character or knife.Enabled == false or knife:GetAttribute("Disabled") == true then return end
                    for _, entry in ipairs(batch) do
                        local selected, selectedRoot, targetCharacter = entry.player, entry.root, entry.character
                        if stillValid() and selected.Character == targetCharacter
                            and knifeTargetValid(selected, root, math.huge) == selectedRoot
                            and farmOnMap(selectedRoot, parked.map) and not selectedRoot.Anchored then
                            local snapshot = {frame = selectedRoot.CFrame, anchored = selectedRoot.Anchored,
                                collide = selectedRoot.CanCollide, appliedFrame = handle.CFrame}
                            victims[selectedRoot] = snapshot
                            local sent, sendError = pcall(function()
                                selectedRoot.Anchored = true; selectedRoot.CanCollide = false; selectedRoot.CFrame = snapshot.appliedFrame
                                if touched and touched:IsA("RemoteEvent") then
                                    touched:FireServer(selectedRoot)
                                else
                                    firetouchinterest(handle, selectedRoot, 0)
                                    if stillValid() then firetouchinterest(handle, selectedRoot, 1) end
                                end
                            end)
                            restoreVictim(selectedRoot, snapshot)
                            if not sent then
                                warn("Angel Hub Murder attack uncertain: " .. tostring(sendError))
                                if generation == murderGeneration and enabled["Insta Kill As Murder"] then
                                    AngelHub.setters["Insta Kill As Murder"](false); message("Auto Win Murder stopped: attack uncertain")
                                end
                                break
                            end
                        end
                    end
                end)
                murderBusy = false
                if not ok then
                    warn("Angel Hub Murder attack stopped: " .. tostring(err))
                    if generation == murderGeneration and enabled["Insta Kill As Murder"] then
                        AngelHub.setters["Insta Kill As Murder"](false); message("Auto Win Murder stopped: runtime error")
                    end
                end
            end)
        end
        local function tool(name,character)
            local backpack=localPlayer:FindFirstChildOfClass("Backpack")
            local item=(character and character:FindFirstChild(name)) or (backpack and backpack:FindFirstChild(name))
            return item and item:IsA("Tool") and item or nil
        end
        local function rolePlayer(role,map)
            if not AngelHub.getMM2Role then return end
            for _,player in ipairs(playersService:GetPlayers())do
                local found=player~=localPlayer and AngelHub.getMM2Role(player)
                if found==role or (role=="Sheriff" and found=="Hero")then
                    local c=player.Character;local h=c and c:FindFirstChildOfClass("Humanoid")
                    local r=c and c:FindFirstChild("HumanoidRootPart")
                    if h and h.Health>0 and not h.Sit and r and r:IsA("BasePart") and farmOnMap(r,map) then return player end
                end
            end
        end
        local function cancelFling()
            if AngelHub.mm2CancelOwnedFling then AngelHub.mm2CancelOwnedFling("win")end
        end
        local function sheriffFling(character,human,root)
            if not V["Fling Sheriff And Get Gun"] or not safe or not autoWin.isSafe() then return end
            local role=AngelHub.getMM2Role and AngelHub.getMM2Role(localPlayer)
            if (role and role~="Innocent") or tool("Knife",character) or tool("Gun",character) then return end
            local map=mm2Map()
            local drop=AngelHub.findMM2DroppedGun and AngelHub.findMM2DroppedGun()
            if drop then
                if os.clock()>=grabNext and AngelHub.actions["Get Gun"] then
                    grabNext=os.clock()+.3;AngelHub.actions["Get Gun"]()
                end
                return
            end
            if os.clock()<sheriffNext or os.clock()<(safe.readyAt or 0) or not AngelHub.mm2StartOwnedFling then return end
            local target=rolePlayer("Sheriff",map);if not target then return end
            local parked=safe
            local function valid()
                local targetRole=AngelHub.getMM2Role and AngelHub.getMM2Role(target)
                local currentDrop=AngelHub.findMM2DroppedGun and AngelHub.findMM2DroppedGun()
                return not stopped and V["Auto Win"] and V["Fling Sheriff And Get Gun"] and not roundBlocked
                    and safe==parked and parked.part.Parent==workspace and parked.map==mm2Map()
                    and localPlayer.Character==character and human.Health>0 and not tool("Gun",character)
                    and not tool("Knife",character) and not currentDrop and (targetRole=="Sheriff" or targetRole=="Hero")
            end
            if AngelHub.mm2StartOwnedFling("win",target,valid,false) then sheriffNext=os.clock()+6 end
        end
        local function deadFling(character,human)
            if not deadPending or deadAttempted or not V["Fling Murder If Dead"] or not human or not character
                or not AngelHub.mm2StartOwnedFling then return end
            local map=mm2Map();local target=rolePlayer("Murderer",map)
            if not target then return end
            local function valid()
                return not stopped and V["Auto Win"] and V["Fling Murder If Dead"] and not roundBlocked
                    and deadPending and localPlayer.Character==character and human.Health>0 and mm2Map()==map
                    and AngelHub.getMM2Role and AngelHub.getMM2Role(target)=="Murderer"
            end
            if AngelHub.mm2StartOwnedFling("win",target,valid,true) then deadAttempted=true end
        end
        function autoWin.murderToggle() stopMurder() end
        function autoWin.canStart()
            if safe and not releaseSafe() then return false end
            return bind()
        end
        function autoWin.toggle(value)
            stopMurder();cancelFling()
            if not value then
                participantCharacter,participantHuman,deadPending,deadAttempted=nil,nil,false,false
                releaseSafe(); return
            end
            accumulator = 0;sheriffNext=0;grabNext=0
            message("Auto Win: experimental; attacks and fling depend on server physics")
        end
        function autoWin.step(dt, character, humanoid, root)
            if not enabled["Auto Win"] then return end
            if AngelHub.mm2FlingOwner=="win" then return end
            if participantHuman and participantHuman.Health<=0 and not deadAttempted then deadPending=true end
            accumulator += dt
            if accumulator < 0.1 then return end
            accumulator = 0
            if safe then
                if character ~= safe.character or not humanoid or not root
                    or (root.Position - safe.position).Magnitude > 100 then
                    releaseSafe()
                end
                if safe then
                    if not roundBlocked and character and humanoid and root then
                        murderStep(character, humanoid, root)
                        sheriffFling(character,humanoid,root)
                    end
                    return
                end
            end
            if roundBlocked or not character or not humanoid or not root or root.Anchored then return end
            local map = mm2Map()
            if deadPending then deadFling(character,humanoid);return end
            if not farmOnMap(root, map) then return end
            local destroyY = workspace.FallenPartsDestroyHeight
            if type(destroyY) ~= "number" or destroyY ~= destroyY or math.abs(destroyY) > 1000000 then destroyY = -500 end
            if root.Position.Y <= destroyY + 100 then return end
            local original = root.CFrame
            if humanoid.FloorMaterial == Enum.Material.Air then
                local spawns = map:FindFirstChild("Spawns") or map:FindFirstChild("Spawns", true)
                local spawn = spawnPart(spawns)
                if not spawn then return end
                original = spawn.CFrame + Vector3.new(0, 3, 0)
            end
            local destination = root.Position + Vector3.new(0, 120, 0)
            local platform
            local ok = pcall(function()
                platform = Instance.new("Part")
                platform.Name = "AngelHub_AutoWinSafe"
                platform.Anchored = true; platform.CanCollide = true; platform.CanQuery = false; platform.CanTouch = false
                platform.CastShadow = false; platform.Size = Vector3.new(64, 4, 64)
                platform.Material = Enum.Material.SmoothPlastic; platform.Transparency = 0.15
                platform.CFrame = CFrame.new(destination); platform.Parent = workspace
            end)
            if not ok or not platform or not platform.Parent then
                if platform then pcall(function() platform:Destroy() end) end
                AngelHub.setters["Auto Win"](false); message("Auto Win stopped: safe platform unavailable"); return
            end
            safe = {part = platform, position = destination, character = character, map = map, returnFrame = original,readyAt=os.clock()+2}
            participantCharacter,participantHuman=character,humanoid
            local moved = pcall(function() character:PivotTo(CFrame.new(destination + Vector3.new(0, 5, 0))) end)
            if not moved then
                releaseSafe()
                AngelHub.setters["Auto Win"](false); message("Auto Win stopped: platform move uncertain"); return
            end
            pcall(function()
                root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
            end)
        end
        function autoWin.release() return releaseSafe() end
        function autoWin.returnSafe(character,home)
            return safe~=nil and safe.character==character and safe.part.Parent==workspace and home~=nil
                and (home.Position-safe.position).Magnitude<=50
        end
        function autoWin.isSafe()
            local character,human,root=characterParts()
            return not roundBlocked and safe~=nil and character==safe.character and human~=nil and root~=nil
                and safe.map==mm2Map() and safe.part.Parent==workspace and (root.Position-safe.position).Magnitude<=30
        end
        function autoWin.cleanup()
            stopMurder();cancelFling()
            disconnect()
            releaseSafe()
        end
    end
    AngelHub.winSafe=autoWin.isSafe;AngelHub.winReturnSafe=autoWin.returnSafe
    local winElapsed=0
    local winTimeSetter=AngelHub.setters["Win Time"]
    local function setWinTime(value)
        if winTimeSetter then winTimeSetter(value) end
    end
    if winTimeSetter then
        AngelHub.setters["Win Time"]=function(value)
            local minutes,seconds
            if type(value)=="string" then minutes,seconds=value:match("^(%d+):(%d%d)$") end
            local elapsed=minutes and seconds and (tonumber(minutes)*60+tonumber(seconds)) or tonumber(value)
            if not elapsed or elapsed~=elapsed or elapsed<0 or elapsed>1000000000 or (seconds and tonumber(seconds)>=60) then return end
            winElapsed=elapsed
            local whole=math.floor(elapsed)
            setWinTime(string.format("%02d:%02d",math.floor(whole/60),whole%60))
        end
    end
    local old=AngelHub.setters["Auto Win"]
    local function conflict()
        return false
    end
    AngelHub.setters["Auto Win"]=function(value)
        local on=isMM2 and not stopped and value==true
        if on and V["Auto Win"] then return end
        if on and (conflict() or not autoWin.canStart()) then old(false);message("Auto Win: señales o retorno no disponibles");return false end
        if AngelHub.cancelWinShot then AngelHub.cancelWinShot()end
        old(on)
        if on and not V["Auto Win"] then autoWin.toggle(false);return false end
        if on then
            local whole=math.floor(winElapsed)
            setWinTime(string.format("%02d:%02d",math.floor(whole/60),whole%60))
        end
        autoWin.toggle(on)
        if on and AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles()
        elseif AngelHub.releaseMM2Roles then AngelHub.releaseMM2Roles()end
    end
    local murderSetter=AngelHub.setters["Insta Kill As Murder"]
    AngelHub.setters["Insta Kill As Murder"]=function(value)murderSetter(isMM2 and not stopped and value==true);autoWin.murderToggle()end
    local sheriffSetter=AngelHub.setters["Insta Kill As Sheriff"]
    AngelHub.setters["Insta Kill As Sheriff"]=function(value)
        if AngelHub.cancelWinShot then AngelHub.cancelWinShot()end
        sheriffSetter(isMM2 and not stopped and value==true)
    end
    for _,name in ipairs({"Fling Sheriff And Get Gun","Fling Murder If Dead"})do
        local setter=AngelHub.setters[name]
        AngelHub.setters[name]=function(value)
            setter(isMM2 and not stopped and value==true)
            if not value and AngelHub.mm2CancelOwnedFling then AngelHub.mm2CancelOwnedFling("win")end
        end
    end
    connectInput(game:GetService("RunService").Heartbeat,function(dt)
        if stopped or not V["Auto Win"] then return end
        if conflict() then AngelHub.setters["Auto Win"](false);return end
        winElapsed+=math.max(dt or 0,0)
        local winSeconds=math.floor(winElapsed)
        setWinTime(string.format("%02d:%02d",math.floor(winSeconds/60),winSeconds%60))
        if AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles()end
        local character,human,root=characterParts()
        local ok,err=pcall(autoWin.step,dt,character,human,root)
        if not ok then warn("Angel Hub Auto Win: "..tostring(err));AngelHub.setters["Auto Win"](false);return end
        if AngelHub.mm2FlingOwner~="win" and V["Insta Kill As Sheriff"] and AngelHub.winShoot then
            local shotOK,shotError=pcall(AngelHub.winShoot)
            if not shotOK then warn("Angel Hub Auto Win Sheriff: "..tostring(shotError));AngelHub.setters["Insta Kill As Sheriff"](false)end
        end
    end)
    screenGui.Destroying:Connect(function()stopped=true;old(false);autoWin.cleanup();AngelHub.winSafe=nil;AngelHub.winReturnSafe=nil end)
end

-- Simple Disguise: copies target avatar appearance and equipped emote slots (no movement animations).
local function installDisguise(screenGui)
    local V = AngelHub.values
    local players = game:GetService("Players")
    local stopped = false
    local generation = 0
    local restoring = false
    local snapshot = nil
    local emotesApplied = false
    local filterConnection = nil
    local filteredCharacter = nil
    local cloned = setmetatable({}, { __mode = "k" })
    local disguisedItems = setmetatable({}, { __mode = "k" })
    local SCALE_FIELDS = { "HeightScale", "WidthScale", "DepthScale", "HeadScale", "BodyTypeScale", "ProportionScale" }

    local function message(text)
        if AngelHub.status then AngelHub.status(text) end
    end

    local function isAppearanceItem(obj)
        if not obj then return false end
        return obj:IsA("Accessory") or obj:IsA("ShirtGraphic") or obj:IsA("Shirt")
            or obj:IsA("Pants") or obj:IsA("BodyColors")
            or ((obj:IsA("Decal") or obj:IsA("Texture")) and string.lower(obj.Name or "") == "face")
    end

    local function isInsideCharacter(obj, character)
        local ok, result = pcall(function() return obj:IsDescendantOf(character) end)
        return ok and result == true
    end

    local function rebindAccessory(character, accessory)
        local ok, desc = pcall(function() return accessory:GetDescendants() end)
        if not ok or type(desc) ~= "table" then return end
        for _, item in ipairs(desc) do
            if item:IsA("Weld") and item.Part1 then
                local part = character:FindFirstChild(item.Part1.Name)
                if part and part:IsA("BasePart") then item.Part1 = part end
            elseif item:IsA("RigidConstraint") and item.Attachment1 then
                local att = character:FindFirstChild(item.Attachment1.Name, true)
                if att and att:IsA("Attachment") then item.Attachment1 = att end
            end
        end
    end

    local function cloneTable(tbl)
        if type(tbl) ~= "table" then return tbl end
        local copy = {}
        for k, v in pairs(tbl) do
            copy[k] = type(v) == "table" and cloneTable(v) or v
        end
        return copy
    end

    local function getAppliedDescription(humanoid)
        local child = humanoid:FindFirstChildOfClass("HumanoidDescription")
        if child then return child, false end
        local ok, desc = pcall(function() return humanoid:GetAppliedDescription() end)
        if ok and desc then return desc, true end
        return nil, false
    end

    local function readDescriptionEmotes(description)
        local ok, emotes, equipped = pcall(function()
            return description:GetEmotes(), description:GetEquippedEmotes()
        end)
        if not ok or type(emotes) ~= "table" or type(equipped) ~= "table" then
            return nil, nil
        end
        return cloneTable(emotes), cloneTable(equipped)
    end

    local function applyDescriptionToHumanoid(humanoid, description)
        local lastErr = "ApplyDescription unavailable"
        for _, methodName in ipairs({ "ApplyDescriptionResetAsync", "ApplyDescriptionAsync", "ApplyDescriptionReset", "ApplyDescription" }) do
            local method = humanoid[methodName]
            if type(method) == "function" then
                local ok, err = pcall(method, humanoid, description)
                if ok then return true, nil end
                lastErr = tostring(err)
            end
        end
        return false, lastErr
    end

    local function setHumanoidEmotes(humanoid, emotes, equippedEmotes)
        if type(emotes) ~= "table" or type(equippedEmotes) ~= "table" then
            return false, "No emote data"
        end
        local description, isTemp = getAppliedDescription(humanoid)
        if not description then return false, "No HumanoidDescription" end
        local ok, err = pcall(function()
            description:SetEmotes(cloneTable(emotes))
            description:SetEquippedEmotes(cloneTable(equippedEmotes))
        end)
        if not ok then
            if isTemp then pcall(function() description:Destroy() end) end
            return false, tostring(err)
        end
        if not isTemp then return true, nil end
        local applied, applyErr = applyDescriptionToHumanoid(humanoid, description)
        pcall(function() description:Destroy() end)
        return applied, applyErr
    end

    local function destroySnapshot()
        local cur = snapshot
        snapshot = nil
        emotesApplied = false
        if cur then
            for _, entry in ipairs(cur.items) do
                pcall(function() entry.object:Destroy() end)
            end
        end
    end

    local function captureSnapshot(character, humanoid)
        local items, scales = {}, {}
        local okDesc, desc = pcall(function() return character:GetDescendants() end)
        if okDesc and type(desc) == "table" then
            for _, obj in ipairs(desc) do
                if isAppearanceItem(obj) then
                    local ok, copy = pcall(function() return obj:Clone() end)
                    if ok and copy then
                        pcall(function() copy.Parent = nil end)
                        table.insert(items, { object = copy, parent = obj.Parent })
                    end
                end
            end
        end
        local appliedDesc, isTemp = getAppliedDescription(humanoid)
        if appliedDesc then
            for _, field in ipairs(SCALE_FIELDS) do
                local ok, val = pcall(function() return appliedDesc[field] end)
                if ok and type(val) == "number" then scales[field] = val end
            end
        end
        local emotes, equipped = appliedDesc and readDescriptionEmotes(appliedDesc)
        if isTemp and appliedDesc then pcall(function() appliedDesc:Destroy() end) end
        return {
            character = character,
            items = items,
            scales = scales,
            emotes = emotes or {},
            equippedEmotes = equipped or {},
        }
    end

    local function ensureSnapshot(character, humanoid)
        if snapshot and snapshot.character == character then return snapshot end
        destroySnapshot()
        snapshot = captureSnapshot(character, humanoid)
        return snapshot
    end

    local function stopFilter()
        if filterConnection then pcall(function() filterConnection:Disconnect() end); filterConnection = nil end
        filteredCharacter = nil
    end

    local function installFilter(character)
        if filteredCharacter == character and filterConnection then return end
        stopFilter()
        filteredCharacter = character
        if character.DescendantAdded then
            filterConnection = character.DescendantAdded:Connect(function(obj)
                if restoring or stopped or not V["Disguise"] or not isAppearanceItem(obj)
                    or cloned[obj] or disguisedItems[obj] then return end
                task.defer(function()
                    if restoring or stopped or not V["Disguise"] or cloned[obj] or disguisedItems[obj] then return end
                    pcall(function() obj:Destroy() end)
                end)
            end)
        end
    end

    local function restoreOriginalAppearance(character, humanoid)
        stopFilter()
        local cur = snapshot
        if not cur or cur.character ~= character then return end
        restoring = true
        if emotesApplied and humanoid then
            if setHumanoidEmotes(humanoid, cur.emotes, cur.equippedEmotes) then
                emotesApplied = false
            end
        end
        local removals = {}
        table.clear(disguisedItems)
        table.clear(cloned)
        local okDesc, desc = pcall(function() return character:GetDescendants() end)
        if okDesc and type(desc) == "table" then
            for _, obj in ipairs(desc) do
                if isAppearanceItem(obj) then table.insert(removals, obj) end
            end
        end
        for _, obj in ipairs(removals) do pcall(function() obj:Destroy() end) end
        for _, entry in ipairs(cur.items) do
            local ok, copy = pcall(function() return entry.object:Clone() end)
            if ok and copy then
                local parent = entry.parent or character
                if parent ~= character and not isInsideCharacter(parent, character) then
                    if (copy:IsA("Decal") or copy:IsA("Texture")) and string.lower(copy.Name or "") == "face" then
                        parent = character:FindFirstChild("Head") or character
                    else
                        parent = character
                    end
                end
                if copy:IsA("Accessory") then rebindAccessory(character, copy) end
                pcall(function() copy.Parent = parent end)
            end
        end
        restoring = false
    end

    local function resolveUserId(raw)
        local trimmed = tostring(raw or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if trimmed == "" then return nil, "Enter a UserID or username" end
        local numeric = tonumber(trimmed)
        if numeric and numeric > 0 and numeric % 1 == 0 then return numeric, nil end
        for _, p in ipairs(players:GetPlayers()) do
            if string.lower(p.Name) == string.lower(trimmed)
                or (p.DisplayName and string.lower(p.DisplayName) == string.lower(trimmed)) then
                return p.UserId, nil
            end
        end
        if type(players.GetUserIdFromNameAsync) == "function" then
            local ok, resolved = pcall(players.GetUserIdFromNameAsync, players, trimmed)
            if ok and type(resolved) == "number" and resolved > 0 then return resolved, nil end
        end
        return nil, "Invalid UserID"
    end

    local function fetchDescription(userId)
        if type(players.GetHumanoidDescriptionFromUserIdAsync) == "function" then
            local ok, desc = pcall(players.GetHumanoidDescriptionFromUserIdAsync, players, userId)
            if ok and desc then return desc end
        end
        if type(players.GetHumanoidDescriptionFromUserId) == "function" then
            local ok, desc = pcall(players.GetHumanoidDescriptionFromUserId, players, userId)
            if ok and desc then return desc end
        end
        return nil
    end

    local function copyAppearanceFromClone(character, clone)
        local realHead = character:FindFirstChild("Head")
        for _, source in ipairs(clone:GetChildren()) do
            if isAppearanceItem(source) then
                cloned[source] = true
                disguisedItems[source] = true
                if source:IsA("Accessory") then rebindAccessory(character, source) end
                source.Parent = character
            end
        end
        local targetFace = clone:FindFirstChild("face", true)
        if targetFace and isAppearanceItem(targetFace) and realHead then
            cloned[targetFace] = true
            disguisedItems[targetFace] = true
            targetFace.Parent = realHead
        end
    end

    local function applyDisguise()
        generation += 1
        local token = generation
        if stopped or not V["Disguise"] then return end
        local character = localPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not (character and humanoid) then return end

        local userId, errMsg = resolveUserId(V["UserID"])
        if not userId then message("Disguise: " .. tostring(errMsg)); return end

        task.spawn(function()
            local description = fetchDescription(userId)
            if not description then
                if not stopped and token == generation and V["Disguise"] then
                    message("Disguise: could not load UserID " .. tostring(userId))
                end
                return
            end
            if stopped or token ~= generation or not V["Disguise"] or localPlayer.Character ~= character then
                pcall(function() description:Destroy() end)
                return
            end

            local current = ensureSnapshot(character, humanoid)
            restoreOriginalAppearance(character, humanoid)
            for _, field in ipairs(SCALE_FIELDS) do
                if current.scales[field] ~= nil then
                    pcall(function() description[field] = current.scales[field] end)
                end
            end

            local oldArchivable = character.Archivable
            character.Archivable = true
            local cloneOk, clone = pcall(function() return character:Clone() end)
            character.Archivable = oldArchivable
            if not cloneOk or not clone then
                pcall(function() description:Destroy() end)
                message("Disguise: could not stage avatar")
                return
            end
            pcall(function() clone.Parent = game end)
            local cloneHuman = clone:FindFirstChildOfClass("Humanoid")
            if not cloneHuman then
                pcall(function() description:Destroy() end)
                pcall(function() clone:Destroy() end)
                return
            end

            local applied = applyDescriptionToHumanoid(cloneHuman, description)
            if not applied or stopped or token ~= generation or not V["Disguise"] or localPlayer.Character ~= character then
                pcall(function() description:Destroy() end)
                pcall(function() clone:Destroy() end)
                return
            end

            local targetEmotes, targetEquipped = readDescriptionEmotes(description)
            if targetEmotes and targetEquipped then
                if setHumanoidEmotes(humanoid, targetEmotes, targetEquipped) then
                    emotesApplied = true
                end
            end

            installFilter(character)
            restoring = true
            local oldItems = {}
            local okDesc, desc = pcall(function() return character:GetDescendants() end)
            if okDesc and type(desc) == "table" then
                for _, obj in ipairs(desc) do
                    if isAppearanceItem(obj) then table.insert(oldItems, obj) end
                end
            end
            for _, obj in ipairs(oldItems) do pcall(function() obj:Destroy() end) end
            restoring = false

            pcall(copyAppearanceFromClone, character, clone)
            pcall(function() clone:Destroy() end)
            pcall(function() description:Destroy() end)
            message("Disguise: applied " .. tostring(userId))
        end)
    end

    local oldDisguise = AngelHub.setters["Disguise"]
    if oldDisguise then
        AngelHub.setters["Disguise"] = function(value)
            local on = not stopped and value == true
            oldDisguise(on)
            if on then
                applyDisguise()
            else
                generation += 1
                local character = localPlayer.Character
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                if character then restoreOriginalAppearance(character, humanoid) end
                destroySnapshot()
                message("Disguise: off")
            end
        end
    end

    local oldUserId = AngelHub.setters["UserID"]
    if oldUserId then
        AngelHub.setters["UserID"] = function(value)
            oldUserId(value)
            if not stopped and V["Disguise"] then applyDisguise() end
        end
    end

    if AngelHub.disguiseUserIdBox and AngelHub.disguiseUserIdBox.FocusLost then
        connectInput(AngelHub.disguiseUserIdBox.FocusLost, function()
            if not stopped and V["Disguise"] then applyDisguise() end
        end)
    end

    if localPlayer.CharacterAdded then
        connectInput(localPlayer.CharacterAdded, function(character)
            if stopped or not V["Disguise"] then return end
            task.spawn(function()
                if character.WaitForChild then pcall(function() character:WaitForChild("Humanoid", 5) end) end
                if not stopped and V["Disguise"] and localPlayer.Character == character then
                    applyDisguise()
                end
            end)
        end)
    end

    screenGui.Destroying:Connect(function()
        stopped = true
        generation += 1
        local character = localPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if character then restoreOriginalAppearance(character, humanoid) end
        destroySnapshot()
    end)
end

-- Independent free camera with PC and touch controls; no player movement on injection.
local function installFreeCam(screenGui)
    local V=AngelHub.values
    local enabled=V
    local run=game:GetService("RunService")
    local stopped=false
        local freecam = {}
        local actionId = "AngelHubFreeCam_" .. tostring(screenGui):gsub("[^%w]", "")
        local actionService, camera, saved, writtenFrame, writtenFocus, position, yaw, pitch
        local controls, controlsEnabled, touchGui, touchEnabled, overlay
        local connections, held = {}, {}
        local dragging, mouseMode, mouseIcon, moveTouch, lookTouch, stickX, stickY = false,nil,nil,nil,nil,0,0
        local serial = 0
        local directions = {
            W="Forward", Up="Forward", S="Back", Down="Back", A="Left", Left="Left", D="Right", Right="Right",
            E="Up", Space="Up", Q="Down", LeftControl="Down",
        }
        local function connect(signal, fn)
            if signal then table.insert(connections,signal:Connect(fn)) end
        end
        local function releaseMouse()
            if not dragging then return end
            dragging = false
            pcall(function()
                if userInputService.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition then userInputService.MouseBehavior = mouseMode end
                if userInputService.MouseIconEnabled == false then userInputService.MouseIconEnabled = mouseIcon end
            end)
        end
        local function resetInput()
            table.clear(held); moveTouch,lookTouch,stickX,stickY = nil,nil,0,0
            releaseMouse()
        end
        local function restoreCamera()
            if camera and saved then pcall(function()
                if camera.CameraType == Enum.CameraType.Scriptable then
                    camera.CameraType = saved.kind
                    if camera.CFrame == writtenFrame then camera.CFrame = saved.frame end
                    if camera.Focus == writtenFocus then camera.Focus = saved.focus end
                end
            end) end
            camera,saved,writtenFrame,writtenFocus = nil,nil,nil,nil
        end
        local function releaseControls()
            if controls and controlsEnabled then pcall(function() controls:Enable() end) end
            controls,controlsEnabled = nil,nil
            if touchGui then pcall(function() if touchGui.Enabled == false then touchGui.Enabled = touchEnabled end end) end
            touchGui,touchEnabled = nil,nil
        end
        function freecam.cleanup()
            serial += 1; resetInput()
            if actionService then pcall(function() actionService:UnbindAction(actionId) end) end
            pcall(function() run:UnbindFromRenderStep(actionId) end)
            for _, connection in ipairs(connections) do connection:Disconnect() end
            table.clear(connections)
            releaseControls(); restoreCamera()
            if overlay then pcall(function() overlay:Destroy() end); overlay = nil end
            position,yaw,pitch = nil,nil,nil
        end
        function freecam.available()
            local ok, svc = pcall(function() return game:GetService("ContextActionService") end)
            if not ok or not svc or not run.BindToRenderStep or not run.UnbindFromRenderStep or not workspace.CurrentCamera then return false end
            actionService = svc; return true
        end
        local function hold(name, source, down)
            if not name then return end
            held[name] = held[name] or {}; held[name][source] = down and true or nil
        end
        local function active(name) return held[name] and next(held[name]) ~= nil end
        local function pan(delta)
            local sens = math.rad(math.clamp(tonumber(V["FreeCam Sensitivity"]) or .2,.05,.6))
            yaw -= delta.X*sens; pitch = math.clamp(pitch-delta.Y*sens,-math.rad(89),math.rad(89))
        end
        local function overMenu(p)
            local window = AngelHub.mainWindow
            if not p or not window or not window.Visible then return false end
            local a,s = window.AbsolutePosition,window.AbsoluteSize
            return a and s and p.X >= a.X and p.Y >= a.Y and p.X <= a.X+s.X and p.Y <= a.Y+s.Y
        end
        local function render(dt)
            if stopped or not enabled["FreeCam"] then return end
            if camera ~= workspace.CurrentCamera then restoreCamera(); camera = workspace.CurrentCamera end
            if not camera then return end
            if not saved then
                saved = {kind=camera.CameraType,frame=camera.CFrame,focus=camera.Focus}
                if not position then
                    position = camera.CFrame.Position
                    local look = camera.CFrame.LookVector
                    pitch,yaw = math.asin(math.clamp(look.Y,-1,1)),math.atan2(-look.X,-look.Z)
                end
            elseif writtenFrame and camera.CameraType ~= Enum.CameraType.Scriptable then
                saved = {kind=camera.CameraType,frame=camera.CFrame,focus=camera.Focus}
            elseif writtenFrame and camera.CFrame ~= writtenFrame then
                saved.frame,saved.focus = camera.CFrame,camera.Focus
            end
            if userInputService.TouchEnabled then
                local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
                local currentTouch = playerGui and playerGui:FindFirstChild("TouchGui")
                if currentTouch ~= touchGui then
                    if touchGui then pcall(function() if touchGui.Enabled == false then touchGui.Enabled = touchEnabled end end) end
                    touchGui = currentTouch; touchEnabled = touchGui and touchGui.Enabled
                end
                if touchGui and touchGui.Enabled ~= false then touchGui.Enabled = false end
            end
            local char = localPlayer.Character
            local human = char and char:FindFirstChildOfClass("Humanoid")
            if not controls and human then pcall(function() human:Move(Vector3.new(0,0,0),false) end) end
            local rotation = CFrame.fromOrientation(pitch,yaw,0)
            if not userInputService:GetFocusedTextBox() and not AngelHub.listening then
                local movement = Vector3.new((active("Right") and 1 or 0)-(active("Left") and 1 or 0)+stickX,
                    (active("Up") and 1 or 0)-(active("Down") and 1 or 0),
                    (active("Back") and 1 or 0)-(active("Forward") and 1 or 0)+stickY)
                local direction = rotation:VectorToWorldSpace(Vector3.new(movement.X,0,movement.Z)) + Vector3.new(0,movement.Y,0)
                if direction.Magnitude > 1 then direction = direction.Unit end
                position += direction * math.clamp(tonumber(V["FreeCam Speed"]) or 50,-10000,250) * math.clamp(dt,0,.1)
            end
            local frame = CFrame.new(position) * rotation
            camera.CameraType = Enum.CameraType.Scriptable
            camera.CFrame = frame; camera.Focus = frame * CFrame.new(0,0,-16)
            writtenFrame,writtenFocus = camera.CFrame,camera.Focus
        end
        function freecam.start()
            freecam.cleanup(); serial += 1; local ticket = serial
            local keyCodes = {Enum.KeyCode.W,Enum.KeyCode.Up,Enum.KeyCode.S,Enum.KeyCode.Down,Enum.KeyCode.A,Enum.KeyCode.Left,
                Enum.KeyCode.D,Enum.KeyCode.Right,Enum.KeyCode.E,Enum.KeyCode.Space,Enum.KeyCode.Q,Enum.KeyCode.LeftControl}
            actionService:BindActionAtPriority(actionId,function(_,state,input)
                local key = input.KeyCode and input.KeyCode.Name
                local direction = directions[key]
                if userInputService:GetFocusedTextBox() or AngelHub.listening then hold(direction,key,false); return Enum.ContextActionResult.Pass end
                hold(direction,key,state == Enum.UserInputState.Begin or state == Enum.UserInputState.Change)
                return Enum.ContextActionResult.Sink
            end,false,Enum.ContextActionPriority.High.Value+1,table.unpack(keyCodes))
            connect(userInputService.InputBegan,function(input,processed)
                if processed or not position or AngelHub.listening or userInputService:GetFocusedTextBox() or overMenu(input.Position) then return end
                if input.UserInputType == Enum.UserInputType.MouseButton2 then
                    dragging = true; mouseMode,mouseIcon = userInputService.MouseBehavior,userInputService.MouseIconEnabled
                    userInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition; userInputService.MouseIconEnabled = false
                end
            end)
            connect(userInputService.InputChanged,function(input)
                if dragging and input.UserInputType == Enum.UserInputType.MouseMovement and not userInputService:GetFocusedTextBox() and not AngelHub.listening then pan(input.Delta) end
            end)
            connect(userInputService.InputEnded,function(input) if input.UserInputType == Enum.UserInputType.MouseButton2 then releaseMouse() end end)
            connect(userInputService.WindowFocusReleased,resetInput); connect(userInputService.TextBoxFocused,resetInput)
            if userInputService.TouchEnabled then
                overlay = Instance.new("Frame"); overlay.Name = "AngelHubFreeCamControls"; overlay.Size = UDim2.fromScale(1,1)
                overlay.BackgroundTransparency = 1; overlay.ZIndex = 30; overlay.Parent = screenGui
                local function button(name,text,positionValue,sizeValue)
                    local obj = Instance.new("TextButton"); obj.Name = name; obj.Text = text; obj.Position = positionValue; obj.Size = sizeValue
                    obj.Font = Enum.Font.SourceSansBold; obj.TextSize = 20; obj.TextColor3 = Color3.new(1,1,1)
                    obj.BackgroundColor3 = Color3.fromRGB(25,25,25); obj.BackgroundTransparency = .3; obj.ZIndex = 31; obj.Parent = overlay
                    return obj
                end
                local pad = button("Move","",UDim2.new(0,20,1,-150),UDim2.fromOffset(104,104))
                local knob = Instance.new("Frame"); knob.Name="Stick"; knob.Size=UDim2.fromOffset(26,26)
                knob.AnchorPoint=Vector2.new(.5,.5); knob.Position=UDim2.fromScale(.5,.5); knob.BackgroundColor3=Color3.fromRGB(220,220,220); knob.ZIndex=32; knob.Parent=pad
                local function move(input)
                    local center = pad.AbsolutePosition+pad.AbsoluteSize*.5
                    local v = (Vector2.new(input.Position.X,input.Position.Y)-center)/42
                    if v.Magnitude > 1 then v = v.Unit end
                    if v.Magnitude < .12 then v = Vector2.new(0,0) end
                    stickX,stickY = v.X,v.Y; knob.Position = UDim2.new(.5,v.X*36,.5,v.Y*36)
                end
                connect(pad.InputBegan,function(input) if input.UserInputType == Enum.UserInputType.Touch and not moveTouch then moveTouch=input; move(input) end end)
                for _, definition in ipairs({{"Up","+",-152},{"Down","−",-96}}) do
                    local obj = button(definition[1],definition[2],UDim2.new(1,-70,1,definition[3]),UDim2.fromOffset(48,48))
                    connect(obj.InputBegan,function(input) if input.UserInputType == Enum.UserInputType.Touch then hold(definition[1],input,true) end end)
                    connect(obj.InputEnded,function(input) hold(definition[1],input,false) end)
                end
                local exit = button("Exit","Exit FreeCam",UDim2.new(.5,-66,0,48),UDim2.fromOffset(132,30))
                connect(exit.Activated,function() if AngelHub.setters["FreeCam"] then AngelHub.setters["FreeCam"](false) end end)
                connect(userInputService.TouchStarted,function(input,processed)
                    if not processed and not lookTouch and input ~= moveTouch and workspace.CurrentCamera and not overMenu(input.Position)
                        and input.Position.X > workspace.CurrentCamera.ViewportSize.X*.45 and not userInputService:GetFocusedTextBox() then lookTouch=input end
                end)
                connect(userInputService.TouchMoved,function(input)
                    if input == moveTouch then move(input)
                    elseif input == lookTouch and position and not AngelHub.listening and not userInputService:GetFocusedTextBox() then pan(input.Delta) end
                end)
                connect(userInputService.TouchEnded,function(input)
                    hold("Up",input,false); hold("Down",input,false)
                    if input == moveTouch then moveTouch=nil;stickX,stickY=0,0;knob.Position=UDim2.fromScale(.5,.5) end
                    if input == lookTouch then lookTouch=nil end
                end)
                local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
                touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
                if touchGui then touchEnabled = touchGui.Enabled; touchGui.Enabled = false end
            end
            task.spawn(function()
                if stopped or serial ~= ticket or not enabled["FreeCam"] then return end
                local ok, result = pcall(function()
                    local scripts = localPlayer:FindFirstChild("PlayerScripts")
                    local module = scripts and scripts:FindFirstChild("PlayerModule")
                    return module and require(module):GetControls()
                end)
                if not ok or stopped or serial ~= ticket or not enabled["FreeCam"] or type(result) ~= "table" then return end
                if type(result.Disable) == "function" and type(result.Enable) == "function" and type(result.controlsEnabled) == "boolean" then
                    local prior = result.controlsEnabled
                    controls,controlsEnabled = result,prior
                    local success = pcall(function() result:Disable() end)
                    if serial ~= ticket or stopped or not enabled["FreeCam"] then
                        if prior then
                            if not stopped and enabled["FreeCam"] and controls == result then controlsEnabled = true
                            else pcall(function() result:Enable() end) end
                        end
                    elseif not success then
                        if prior then pcall(function() result:Enable() end) end
                        controls,controlsEnabled = nil,nil
                    end
                end
            end)
            run:BindToRenderStep(actionId,Enum.RenderPriority.Camera.Value+1,function(dt)
                local ok, err = pcall(render,dt)
                if not ok then warn("Angel Hub FreeCam: "..tostring(err)); if AngelHub.setters["FreeCam"] then AngelHub.setters["FreeCam"](false) end end
            end)
        end

    local function conflict()
        return (AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner~="farm" and AngelHub.mm2FlingOwner~="win")
            or (AngelHub.mm2KnifeKillBusy and AngelHub.mm2KnifeKillOwner~="farm")
            or V["Enable Speed"] or V["Infinite Jump"] or V["Enable Fly"] or V["Air Walk"] or V["Air Swim"]
            or V["Walk Fling"] or V["Auto Fling Selected Target"] or V["Auto Vote"] or V["Noclip"]
    end
    local old=AngelHub.setters["FreeCam"]
    AngelHub.setters["FreeCam"]=function(value)
        if value==true then
            if stopped or conflict() or not freecam.available() then
                old(false); if AngelHub.setFreeCamStatus then AngelHub.setFreeCamStatus("FreeCam: desactiva movimiento o comprueba la camara") end;return false
            end
            if V["FreeCam"] then return true end
            old(true)
            local ok,err=pcall(freecam.start)
            if not ok then freecam.cleanup();old(false);warn("Angel Hub FreeCam: "..tostring(err));if AngelHub.setFreeCamStatus then AngelHub.setFreeCamStatus("FreeCam: error al iniciar")end;return false end
            if AngelHub.setFreeCamStatus then AngelHub.setFreeCamStatus("FreeCam activo") end
            return true
        end
        old(false);freecam.cleanup();if AngelHub.setFreeCamStatus then AngelHub.setFreeCamStatus("FreeCam apagado")end;return true
    end
    for _,name in ipairs({"Enable Speed","Infinite Jump","Enable Fly","Air Walk","Air Swim","Walk Fling","Auto Fling Selected Target","Auto Vote","Noclip"})do
        local setter=AngelHub.setters[name]
        if setter then AngelHub.setters[name]=function(value)
            if value==true and V["FreeCam"] then if AngelHub.status then AngelHub.status("Desactiva FreeCam primero") end;return false end
            return setter(value)
        end end
    end
    screenGui.Destroying:Connect(function()stopped=true;freecam.cleanup()end)
end

-- Air Walk uses an opt-in local support platform and releases it on disable.
local function installAirWalk(screenGui)
    local V=AngelHub.values
    local enabled=V
    local run=game:GetService("RunService")
    local stopped=false
    local airWalk = {}
    do
        local platform, controls, tracked, airY = nil, nil, nil, nil
        local heldUp, heldDown, controlConnections = {}, {}, {}
        local function clearInput() table.clear(heldUp); table.clear(heldDown) end
        local function destroyPlatform()
            if platform then pcall(function() platform:Destroy() end); platform = nil end
            tracked, airY = nil, nil
        end
        local function destroyControls()
            for _, connection in ipairs(controlConnections) do connection:Disconnect() end
            table.clear(controlConnections)
            if controls then pcall(function() controls:Destroy() end); controls = nil end
        end
        function airWalk.toggle(value)
            destroyPlatform(); destroyControls(); clearInput()
            if not value or not userInputService.TouchEnabled then return end
            controls = Instance.new("Frame")
            controls.Name = "AngelHubAirWalkControls"; controls.Size = UDim2.fromScale(1, 1)
            controls.BackgroundTransparency = 1; controls.Parent = screenGui
            for _, spec in ipairs({{"Up", "+", -152, heldUp}, {"Down", "−", -96, heldDown}}) do
                local button = Instance.new("TextButton")
                button.Name = spec[1]; button.Text = spec[2]
                button.Position = UDim2.new(1, -70, 1, spec[3]); button.Size = UDim2.fromOffset(48, 48)
                button.TextSize = 18; button.TextColor3 = Color3.new(1, 1, 1)
                button.BackgroundColor3 = Color3.fromRGB(25, 25, 25); button.BackgroundTransparency = 0.3
                button.ZIndex = 31; button.Parent = controls
                local bucket = spec[4]
                table.insert(controlConnections, button.InputBegan:Connect(function(input)
                    if enabled["Air Walk"] and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then bucket[input] = true end
                end))
                table.insert(controlConnections, button.InputEnded:Connect(function(input) bucket[input] = nil end))
            end
        end
        function airWalk.step(dt, character, humanoid, root)
            if not enabled["Air Walk"] then return end
            if not character or not character.Parent or not humanoid or humanoid.Health<=0 or not root or root.Anchored or humanoid.Sit or humanoid.SeatPart then destroyPlatform(); clearInput(); return end
            local hip = tonumber(humanoid.HipHeight) or 2
            if hip <= 0 then hip = 2 end
            local foot = root.Position.Y - hip - root.Size.Y * 0.5 - 0.5
            if tracked ~= character or not airY then tracked, airY = character, foot end
            if not platform or not platform.Parent then
                platform = Instance.new("Part")
                platform.Name = "AngelHubAirWalkPlatform"; platform.Anchored = true; platform.CanCollide = true
                platform.CanQuery = false; platform.CanTouch = false; platform.CastShadow = false
                platform.Size = Vector3.new(16, 1, 16); platform.Transparency = 1; platform.Parent = workspace
            end
            local up, down = next(heldUp) ~= nil, next(heldDown) ~= nil
            local step = math.clamp(tonumber(dt) or 0, 0, 0.1)
            local velocity = root.AssemblyLinearVelocity
            if up and not down then
                airY = math.max(airY, foot) + 22 * step
                if velocity.Y < 22 then root.AssemblyLinearVelocity = Vector3.new(velocity.X, 22, velocity.Z) end
            elseif down and not up then
                airY = foot - 22 * step - 1.4
                if velocity.Y > -22 then root.AssemblyLinearVelocity = Vector3.new(velocity.X, -22, velocity.Z) end
            else
                airY = math.max(airY, foot)
            end
            platform.CFrame = CFrame.new(root.Position.X, airY, root.Position.Z)
        end
        function airWalk.inputBegan(input, processed)
            if not enabled["Air Walk"] or processed or AngelHub.listening or userInputService:GetFocusedTextBox() then return end
            if input.UserInputType == Enum.UserInputType.Keyboard then
                if input.KeyCode == Enum.KeyCode.Space then heldUp[input.KeyCode] = true
                elseif input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then heldDown[input.KeyCode] = true end
            end
        end
        function airWalk.inputEnded(input)
            heldUp[input], heldDown[input] = nil, nil
            if input.UserInputType == Enum.UserInputType.Keyboard then heldUp[input.KeyCode], heldDown[input.KeyCode] = nil, nil end
        end
        function airWalk.clearInput() clearInput() end
        function airWalk.cleanup() airWalk.toggle(false) end
    end

    local function conflict()
        return (AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner~="farm" and AngelHub.mm2FlingOwner~="win")
            or (AngelHub.mm2KnifeKillBusy and AngelHub.mm2KnifeKillOwner~="farm")
            or V["Auto Vote"] or V["Enable Fly"] or V["Noclip"] or V["Air Swim"] or V["Walk Fling"] or V["FreeCam"] or V["Auto Fling Selected Target"]
    end
    local old=AngelHub.setters["Air Walk"]
    AngelHub.setters["Air Walk"]=function(value)
        if value==true and (stopped or conflict()) then
            old(false);airWalk.cleanup();if AngelHub.setAirWalkStatus then AngelHub.setAirWalkStatus("Air Walk: desactiva movimiento incompatible")end;return false
        end
        old(not stopped and value==true)
        local ok,err=pcall(airWalk.toggle,V["Air Walk"]==true)
        if not ok then old(false);airWalk.cleanup();warn("Angel Hub Air Walk: "..tostring(err));return false end
        if AngelHub.setAirWalkStatus then AngelHub.setAirWalkStatus(V["Air Walk"] and "Air Walk activo" or "Air Walk apagado")end
        return V["Air Walk"]
    end
    for _,name in ipairs({"Noclip","Enable Fly","Air Swim","Walk Fling","Auto Vote","Auto Fling Selected Target"})do
        local setter=AngelHub.setters[name]
        if setter then AngelHub.setters[name]=function(value)
            if value==true and V["Air Walk"] then if AngelHub.status then AngelHub.status("Desactiva Air Walk primero")end;return false end
            return setter(value)
        end end
    end
    local connections={}
    local function listen(signal,fn)if signal then table.insert(connections,signal:Connect(fn))end end
    listen(userInputService.InputBegan,airWalk.inputBegan)
    listen(userInputService.InputEnded,airWalk.inputEnded)
    listen(userInputService.WindowFocusReleased,airWalk.clearInput)
    listen(userInputService.TextBoxFocused,airWalk.clearInput)
    listen(run.Heartbeat,function(dt)
        if stopped or not V["Air Walk"] then return end
        local character=localPlayer.Character
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        local ok,err=pcall(airWalk.step,dt,character,human,root)
        if not ok then warn("Angel Hub Air Walk: "..tostring(err));AngelHub.setters["Air Walk"](false)end
    end)
    screenGui.Destroying:Connect(function()
        stopped=true;airWalk.cleanup();for _,c in ipairs(connections)do c:Disconnect()end
    end)
end

-- Air Swim changes only empty voxels locally, tracking and restoring each one.
local function installAirSwim(screenGui)
    local V=AngelHub.values;local enabled=V
    local run=game:GetService("RunService");local stopped=false
    local function message(text)if AngelHub.setSwimStatus then AngelHub.setSwimStatus(text)elseif AngelHub.status then AngelHub.status(text)end end
    local airSwim = {}
    do
        local terrain, active, tracked, lastKey, elapsed = nil, nil, nil, nil, 0
        local function restore()
            local old = active
            if not old then return true end
            local ok = pcall(function()
                local materials, occupancy = old.terrain:ReadVoxels(old.region,4)
                local changed = false
                for _, cell in ipairs(old.cells) do
                    local x,y,z = cell[1],cell[2],cell[3]
                    if materials[x][y][z] == Enum.Material.Water and occupancy[x][y][z] == 1 then
                        materials[x][y][z] = Enum.Material.Air; occupancy[x][y][z] = 0; changed = true
                    end
                end
                if changed then old.terrain:WriteVoxels(old.region,4,materials,occupancy) end
            end)
            if ok then active = nil; return true end
            return false
        end
        function airSwim.available()
            local ok, result = pcall(function() return workspace:FindFirstChildOfClass("Terrain") end)
            if not ok or not result then return false end
            terrain = result; return true
        end
        function airSwim.toggle()
            tracked, lastKey, elapsed = nil,nil,1
            return restore()
        end
        function airSwim.cleanup()
            tracked, lastKey = nil,nil
            return restore()
        end
        function airSwim.step(dt, character, human, root)
            if not enabled["Air Swim"] then return end
            if not character or not character.Parent or not human or not root or root.Anchored or human.Sit or human.SeatPart then
                tracked, lastKey = nil,nil
                if not restore() then error("terrain restoration failed") end
                return
            end
            elapsed += math.max(0,dt); if elapsed < .2 then return end; elapsed = 0
            local pos = root.Position - Vector3.new(0,1,0)
            local size = 6
            local gx,gy,gz = math.floor(pos.X/4),math.floor(pos.Y/4),math.floor(pos.Z/4)
            local key = tostring(gx)..":"..tostring(gy)..":"..tostring(gz)..":"..tostring(size)
            if character == tracked and key == lastKey then return end
            if not restore() then error("terrain restoration failed") end
            if not terrain or not terrain.Parent then error("terrain unavailable") end
            local center = Vector3.new(gx*4,gy*4,gz*4)
            local extent = Vector3.new(size,size,size)
            local region = Region3.new(center-extent,center+extent):ExpandToGrid(4)
            local materials, occupancy = terrain:ReadVoxels(region,4)
            local cells = {}
            for x, plane in ipairs(materials) do for y, row in ipairs(plane) do for z, material in ipairs(row) do
                if material == Enum.Material.Air and occupancy[x][y][z] == 0 then
                    table.insert(cells,{x,y,z}); materials[x][y][z] = Enum.Material.Water; occupancy[x][y][z] = 1
                end
            end end end
            if #cells > 0 then
                active = {terrain=terrain,region=region,cells=cells}
                terrain:WriteVoxels(region,4,materials,occupancy)
            end
            tracked,lastKey = character,key
        end
    end

    local function conflict()
        return (AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner~="farm" and AngelHub.mm2FlingOwner~="win")
            or (AngelHub.mm2KnifeKillBusy and AngelHub.mm2KnifeKillOwner~="farm")
            or V["Auto Vote"] or V["Enable Fly"] or V["Noclip"] or V["Air Walk"] or V["Walk Fling"] or V["FreeCam"] or V["Auto Fling Selected Target"]
    end
    local old=AngelHub.setters["Air Swim"]
    AngelHub.setters["Air Swim"]=function(value)
        if value==true and (stopped or conflict() or not airSwim.available()) then
            old(false);airSwim.toggle();message("Air Swim: terreno no disponible o movimiento incompatible");return false
        end
        local restored=airSwim.toggle()
        old(restored and not stopped and value==true)
        message(not restored and "Air Swim: restauracion pendiente; reintentando" or (V["Air Swim"] and "Air Swim activo; terreno local temporal" or "Air Swim apagado"))
        return V["Air Swim"]
    end
    for _,name in ipairs({"Noclip","Enable Fly","Air Walk","Walk Fling","Auto Vote","Auto Fling Selected Target"})do
        local setter=AngelHub.setters[name]
        if setter then AngelHub.setters[name]=function(value)
            if value==true and V["Air Swim"] then message("Desactiva Air Swim primero");return false end
            return setter(value)
        end end
    end
    local retry=0
    local connection=run.Heartbeat:Connect(function(dt)
        if stopped then return end
        if not V["Air Swim"] then
            retry+=math.max(tonumber(dt) or 0,0)
            if retry>=1 then retry=0;if airSwim.cleanup() then return end;message("Air Swim: restauracion pendiente; reintentando")end
            return
        end
        local character=localPlayer.Character
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if human and human.Health<=0 then human=nil end
        local ok,err=pcall(airSwim.step,dt,character,human,root)
        if not ok then warn("Angel Hub Air Swim: "..tostring(err));AngelHub.setters["Air Swim"](false);message("Air Swim detenido: error de terreno")end
    end)
    screenGui.Destroying:Connect(function()stopped=true;connection:Disconnect();if not airSwim.cleanup() then warn("Angel Hub Air Swim: terrain restore failed")end end)
end

-- Voluntary fixed-power Walk Fling (Infinite Yield walkfling, POWER=30000); restore every owned property on disable.
local function installWalkFling(screenGui)
    local V=AngelHub.values
    local enabled=V
    local run=game:GetService("RunService")
    local stopped=false
    local walkFling = {}
    do
        local collisions = setmetatable({}, {__mode = "k"})
        local trackedCharacter, pulse = nil, nil
        local oscillation = 0.1
        local POWER = 30000
        local function nearSpikeVector(value, spike)
            return math.abs(value.X - spike.X) <= math.max(50, math.abs(spike.X) * 0.05)
                and math.abs(value.Y - spike.Y) <= math.max(50, math.abs(spike.Y) * 0.05)
                and math.abs(value.Z - spike.Z) <= math.max(50, math.abs(spike.Z) * 0.05)
        end
        local function restorePulse()
            local state = pulse; pulse = nil
            if not state then return end
            pcall(function()
                local value = state.root.AssemblyLinearVelocity
                local nearSpike = value == state.spike or nearSpikeVector(value, state.spike)
                local nearOscillation = state.oscillated and (value == state.oscillated or (value - state.oscillated).Magnitude <= 1)
                if nearSpike or nearOscillation then
                    state.root.AssemblyLinearVelocity = state.velocity
                    state.root.Velocity = state.velocity
                end
            end)
        end
        local function restoreCollisions()
            for part, original in pairs(collisions) do
                pcall(function() if part.CanCollide == false then part.CanCollide = original end end)
                collisions[part] = nil
            end
            trackedCharacter = nil
        end
        function walkFling.cleanup()
            restorePulse(); restoreCollisions(); oscillation = 0.1
        end
        function walkFling.heartbeat(character, humanoid, root)
            if not enabled["Walk Fling"] then return end
            restorePulse()
            if not character or not character.Parent or not humanoid or not root or root.Anchored or humanoid.Sit or humanoid.SeatPart then
                restoreCollisions(); return
            end
            if trackedCharacter ~= character then restoreCollisions(); trackedCharacter = character end
            for _, part in ipairs(character:GetChildren()) do
                if part:IsA("BasePart") then
                    if collisions[part] == nil then collisions[part] = part.CanCollide end
                    part.CanCollide = false
                end
            end
            local velocity = root.AssemblyLinearVelocity
            local spike = velocity * POWER + Vector3.new(0, POWER, 0)
            pulse = {character=character, root=root, velocity=velocity, spike=spike}
            root.Velocity = spike; root.AssemblyLinearVelocity = spike
        end
        function walkFling.render()
            local state = pulse
            if not enabled["Walk Fling"] or not state or state.character ~= localPlayer.Character then return end
            pcall(function()
                if state.root then
                    state.root.Velocity = state.velocity
                    state.root.AssemblyLinearVelocity = state.velocity
                    state.restored = true
                end
            end)
        end
        function walkFling.stepped()
            local state = pulse
            if not enabled["Walk Fling"] or not state or not state.restored or state.character ~= localPlayer.Character then return end
            pcall(function()
                if state.root then
                    local motion = state.velocity + Vector3.new(0, oscillation, 0)
                    state.oscillated = motion
                    state.root.Velocity = motion; state.root.AssemblyLinearVelocity = motion
                    oscillation = -oscillation
                end
            end)
        end
    end

    local function conflict()
        return (AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner~="farm" and AngelHub.mm2FlingOwner~="win")
            or (AngelHub.mm2KnifeKillBusy and AngelHub.mm2KnifeKillOwner~="farm")
            or V["Auto Vote"] or V["Enable Fly"] or V["Enable Speed"] or V["Noclip"]
            or V["Air Walk"] or V["Air Swim"] or V["Auto Fling Selected Target"] or V["FreeCam"]
    end
    local old=AngelHub.setters["Walk Fling"]
    AngelHub.setters["Walk Fling"]=function(value)
        if value==true and (stopped or conflict() or not run.RenderStepped or not run.Stepped) then
            old(false);walkFling.cleanup();if AngelHub.setWalkFlingStatus then AngelHub.setWalkFlingStatus("Walk Fling: desactiva movimiento o revisa fisica") end;return false
        end
        old(value==true and not stopped);walkFling.cleanup()
        if V["Walk Fling"] and AngelHub.suspendAntiFling then AngelHub.suspendAntiFling() end
        if AngelHub.setWalkFlingStatus then AngelHub.setWalkFlingStatus(V["Walk Fling"] and "Walk Fling activo" or "Walk Fling apagado") end
        return V["Walk Fling"]
    end
    for _,name in ipairs({"Enable Fly","Enable Speed","Noclip","Air Walk","Air Swim","Auto Vote","Auto Fling Selected Target"})do
        local setter=AngelHub.setters[name]
        if setter then AngelHub.setters[name]=function(value)
            if value==true and V["Walk Fling"] then if AngelHub.status then AngelHub.status("Desactiva Walk Fling primero") end;return false end
            return setter(value)
        end end
    end
    local connections={}
    local function listen(signal,fn)if signal then table.insert(connections,signal:Connect(fn))end end
    local function safe(fn,...)
        local ok,err=pcall(fn,...)
        if not ok then warn("Angel Hub Walk Fling: "..tostring(err));AngelHub.setters["Walk Fling"](false) end
    end
    listen(run.Heartbeat,function()
        if stopped or not V["Walk Fling"] then return end
        local character=localPlayer.Character
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if human and human.Health<=0 then human=nil end
        safe(walkFling.heartbeat,character,human,root)
    end)
    listen(run.RenderStepped,function()if not stopped then safe(walkFling.render)end end)
    listen(run.Stepped,function()if not stopped then safe(walkFling.stepped)end end)
    screenGui.Destroying:Connect(function()
        stopped=true;walkFling.cleanup();for _,c in ipairs(connections)do c:Disconnect()end
    end)
end

-- Local-only X-Ray; bounded work per frame and conditional restoration.
local function installXRay(screenGui)
    local V=AngelHub.values
    local run=game:GetService("RunService")
    local stopped=false
    local records,indexed=setmetatable({}, {__mode="k"}),setmetatable({}, {__mode="k"})
    local parts,cursor,pause,generation={},1,0,0
    local function restore(part)
        local record=records[part];if not record then return end
        pcall(function()if part.LocalTransparencyModifier==record.applied then part.LocalTransparencyModifier=record.base end end)
        records[part]=nil
    end
    local function clear()
        for part in pairs(records)do restore(part)end
        table.clear(parts);table.clear(indexed);cursor,pause=1,0
    end
    local function add(part)
        if part:IsA("BasePart") and not indexed[part] then indexed[part]=true;table.insert(parts,part)end
    end
    local function step(dt)
        if stopped or not V["X-Ray"] then return end
        pause=math.max(0,pause-math.max(tonumber(dt) or 0,0));if pause>0 then return end
        for _=1,200 do
            local part=parts[cursor]
            if not part then cursor=1;pause=.2;break end
            if not part.Parent or not part:IsDescendantOf(workspace) then
                restore(part);indexed[part]=nil;parts[cursor]=parts[#parts];parts[#parts]=nil
            else
                local valid=part.Transparency<.98 and part.Anchored
                local ancestor=part.Parent
                while valid and ancestor and ancestor~=workspace do
                    if ancestor:IsA("Tool") or (ancestor:IsA("Model") and ancestor:FindFirstChildOfClass("Humanoid")) then valid=false end
                    ancestor=ancestor.Parent
                end
                if valid then
                    local current=part.LocalTransparencyModifier;local record=records[part]
                    if not record then record={base=current};records[part]=record
                    elseif current~=record.applied then record.base=current end
                    record.applied=math.max(record.base,math.clamp(tonumber(V["XRay Transparency"]) or .5,0,1))
                    if current~=record.applied then part.LocalTransparencyModifier=record.applied end
                else restore(part)end
                cursor+=1
            end
        end
    end
    local old=AngelHub.setters["X-Ray"]
    AngelHub.setters["X-Ray"]=function(value)
        generation+=1;clear();old(not stopped and value==true)
        if V["X-Ray"] then
            local ticket=generation
            task.spawn(function()
                local ok,err=pcall(function()
                    for i,part in ipairs(workspace:GetDescendants())do
                        if stopped or ticket~=generation then return end
                        add(part);if i%200==0 then task.wait()end
                    end
                end)
                if not ok then warn("Angel Hub X-Ray: "..tostring(err));if ticket==generation then AngelHub.setters["X-Ray"](false)end end
            end)
        end
    end
    local added=workspace.DescendantAdded:Connect(function(part)if V["X-Ray"] then add(part)end end)
    local heartbeat=run.Heartbeat:Connect(function(dt)
        local ok,err=pcall(step,dt)
        if not ok then warn("Angel Hub X-Ray: "..tostring(err));AngelHub.setters["X-Ray"](false)end
    end)
    screenGui.Destroying:Connect(function()stopped=true;generation+=1;added:Disconnect();heartbeat:Disconnect();clear()end)
end

-- Reversible local visual performance options.
local function installFPSOptions(screenGui)
    local V=AngelHub.values
    local run=game:GetService("RunService")
    local lighting=game:GetService("Lighting")
    local stopped=false
    local connections={}
    local function listen(signal,callback)if signal then table.insert(connections,signal:Connect(callback))end end
    local function message(text)if AngelHub.status then AngelHub.status(text)else warn("Angel Hub: "..tostring(text))end end
    local function characterParts()
        local character=localPlayer.Character
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        return character,human,root
    end
            local fps = {}
            local names = {
                "Remove Textures","Disable Particles","Disable Shadows","Simple Materials","Lowest Render Quality",
                "Low Detail Meshes","Hide Distant Scenery","Simplify Terrain","Disable Post Effects","Simple Lighting",
                "Disable Local Lights","Simplify Game UI","Hide World UI","Hide Game UI","Hide Roblox Panels",
            }
            local enabledOptions, saved, jobs, scenery, coreSaved = {}, {}, {}, {}, {}
            local sequence, elapsed = 0, 0
            local function own(option,object,property,value)
                if not object then return end
                pcall(function()
                    local records = saved[option] or {}; saved[option] = records
                    local entry = records[object] or {}; records[object] = entry
                    if not entry[property] then entry[property] = {original=object[property],applied=value}
                    elseif object[property] ~= entry[property].applied then entry[property].original = object[property] end
                    object[property] = value; entry[property].applied = value
                end)
            end
            local function restoreProperty(option,object,property)
                local records = saved[option]; local entry = records and records[object]; local record = entry and entry[property]
                if not record then return end
                pcall(function() if object[property] == record.applied then object[property] = record.original end end)
                entry[property] = nil
                if not next(entry) then records[object] = nil end
            end
            local function restore(option)
                local records = saved[option]; saved[option] = nil
                if records then for object,entry in pairs(records) do for property,record in pairs(entry) do
                    pcall(function() if object[property] == record.applied then object[property] = record.original end end)
                end end end
            end
            local function protected(object)
                local cur = object
                while cur do
                    if cur == screenGui or cur.Name == "TouchGui" or cur.Name == "Chat" or cur.Name == "BubbleChat" then return true end
                    cur = cur.Parent
                end
                return false
            end
            local function staticMapPart(part)
                if not part.Anchored or not part.CanCollide then return false end
                local cur = part.Parent
                while cur and cur ~= workspace do
                    if cur:IsA("Tool") or cur:IsA("Accessory") or cur:FindFirstChildOfClass("Humanoid") then return false end
                    cur = cur.Parent
                end
                return cur == workspace
            end
            local function sceneryUpdate(part)
                if not enabledOptions["Hide Distant Scenery"] then return end
                local _,human,root = characterParts()
                if part.Parent and human and root and staticMapPart(part) and (part.Position-root.Position).Magnitude > 350 then
                    own("Hide Distant Scenery",part,"LocalTransparencyModifier",1)
                else restoreProperty("Hide Distant Scenery",part,"LocalTransparencyModifier") end
            end
            local function applyOne(option,object)
                if not enabledOptions[option] or not object then return end
                pcall(function()
                    if object ~= workspace and object ~= lighting and object.Parent == nil then return end
                    if option == "Remove Textures" then
                        if object:IsA("Decal") or object:IsA("Texture") then own(option,object,"Transparency",1)
                        elseif object:IsA("MeshPart") then own(option,object,"TextureID","")
                        elseif object:IsA("SpecialMesh") then own(option,object,"TextureId","") end
                    elseif option == "Disable Particles" and (object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam") or object:IsA("Smoke") or object:IsA("Fire") or object:IsA("Sparkles")) then
                        own(option,object,"Enabled",false)
                    elseif option == "Disable Shadows" then
                        if object == lighting then own(option,object,"GlobalShadows",false)
                        elseif object:IsA("BasePart") then own(option,object,"CastShadow",false) end
                    elseif option == "Simple Materials" and object:IsA("BasePart") then
                        own(option,object,"Material",Enum.Material.SmoothPlastic); own(option,object,"Reflectance",0)
                    elseif option == "Low Detail Meshes" and (object:IsA("MeshPart") or object:IsA("PartOperation")) then
                        own(option,object,"RenderFidelity",Enum.RenderFidelity.Performance)
                    elseif option == "Hide Distant Scenery" and object:IsA("BasePart") then
                        scenery[object] = true; sceneryUpdate(object)
                    elseif option == "Simplify Terrain" and object:IsA("Terrain") then
                        own(option,object,"Decoration",false); own(option,object,"WaterWaveSize",0)
                        own(option,object,"WaterWaveSpeed",0); own(option,object,"WaterReflectance",0)
                    elseif option == "Disable Post Effects" and object:IsA("PostEffect") then own(option,object,"Enabled",false)
                    elseif option == "Simple Lighting" and object == lighting then
                        own(option,object,"EnvironmentDiffuseScale",0); own(option,object,"EnvironmentSpecularScale",0)
                    elseif option == "Disable Local Lights" and object:IsA("Light") then own(option,object,"Enabled",false)
                    elseif not protected(object) then
                        if option == "Simplify Game UI" then
                            if object:IsA("UIStroke") or object:IsA("UIGradient") then own(option,object,"Enabled",false)
                            elseif object:IsA("ViewportFrame") then own(option,object,"Visible",false) end
                        elseif option == "Hide World UI" and (object:IsA("BillboardGui") or object:IsA("SurfaceGui")) then own(option,object,"Enabled",false)
                        elseif option == "Hide Game UI" and object:IsA("ScreenGui") then own(option,object,"Enabled",false) end
                    end
                end)
            end
            local function containers()
                local out = {workspace,lighting}
                local gui = localPlayer:FindFirstChildOfClass("PlayerGui")
                if gui then table.insert(out,gui) end
                return out
            end
            local function queue(option)
                sequence += 1; local token = sequence
                local items = {}
                for _, container in ipairs(containers()) do
                    table.insert(items,container)
                    local ok, descendants = pcall(function() return container:GetDescendants() end)
                    if ok and type(descendants) == "table" then for _,object in ipairs(descendants) do table.insert(items,object) end end
                end
                jobs[option] = {items=items,index=1,token=token}
            end
            local function restorePanels()
                local starter = coreSaved.service
                if starter then for kind,value in pairs(coreSaved) do if kind ~= "service" then
                    pcall(function() if starter:GetCoreGuiEnabled(kind) == false then starter:SetCoreGuiEnabled(kind,value) end end)
                end end end
                table.clear(coreSaved)
            end
            function fps.toggle(option,on)
                if not on then
                    enabledOptions[option] = nil; jobs[option] = nil
                    if option == "Hide Roblox Panels" then restorePanels() end
                    if option == "Hide Distant Scenery" then table.clear(scenery) end
                    restore(option); return true
                end
                if enabledOptions[option] then return true end
                if option == "Lowest Render Quality" then
                    local ok, rendering = pcall(function() return settings().Rendering end)
                    if not ok or not rendering then return false end
                    local okRead, original = pcall(function() return rendering.QualityLevel end)
                    local okWrite = okRead and pcall(function() rendering.QualityLevel = Enum.QualityLevel.Level01 end)
                    if not okWrite then return false end
                    saved[option] = {[rendering]={QualityLevel={original=original,applied=Enum.QualityLevel.Level01}}}
                elseif option == "Hide Roblox Panels" then
                    local ok, starter = pcall(function() return game:GetService("StarterGui") end)
                    if not ok or not starter then return false end
                    coreSaved.service = starter
                    local successes = 0
                    for _,kind in ipairs({Enum.CoreGuiType.PlayerList,Enum.CoreGuiType.Backpack,Enum.CoreGuiType.Chat,Enum.CoreGuiType.EmotesMenu}) do
                        local good, original = pcall(function() return starter:GetCoreGuiEnabled(kind) end)
                        if good and type(original) == "boolean" then
                            local changed = pcall(function() starter:SetCoreGuiEnabled(kind,false) end)
                            if changed then coreSaved[kind] = original; successes += 1 end
                        end
                    end
                    if successes == 0 then table.clear(coreSaved); return false end
                else
                    enabledOptions[option] = true; queue(option)
                end
                enabledOptions[option] = true; return true
            end
            function fps.step(dt)
                local budget = 200
                for option,job in pairs(jobs) do
                    while budget > 0 and job.index <= #job.items do
                        applyOne(option,job.items[job.index]); job.index += 1; budget -= 1
                    end
                    if job.index > #job.items then jobs[option] = nil end
                    if budget == 0 then break end
                end
                elapsed += math.max(0,dt)
                if elapsed >= 1 then
                    elapsed = 0
                    if enabledOptions["Hide Distant Scenery"] and not jobs["Hide Distant Scenery"] then
                        local items = {}; for part in pairs(scenery) do table.insert(items,part) end
                        jobs["Hide Distant Scenery"] = {items=items,index=1}
                    end
                end
            end
            function fps.cleanup()
                for _,name in ipairs(names) do fps.toggle(name,false) end
            end
            for _,container in ipairs(containers()) do
                if container.DescendantAdded then listen(container.DescendantAdded,function(object)
                    for option in pairs(enabledOptions) do applyOne(option,object) end
                end) end
            end
            for _,name in ipairs(names) do
                local old = AngelHub.setters[name]
                if old then AngelHub.setters[name] = function(value)
                    local on = value == true
                    if on and name=="Hide Distant Scenery" and V["X-Ray"] then message("Desactiva X-Ray primero");return false end
                    if stopped and on then return false end
                    local ok,result=pcall(fps.toggle,name,on)
                    if not ok or not result then fps.toggle(name,false);old(false);message(name..": unavailable on this client");return false end
                    old(on);return true
                end end
            end

    local xray=AngelHub.setters["X-Ray"]
    AngelHub.setters["X-Ray"]=function(value)
        if value==true and V["Hide Distant Scenery"] then message("Desactiva Hide Distant Scenery primero");return false end
        return xray(value)
    end
    listen(run.Heartbeat,function(dt)
        if stopped then return end
        local ok,err=pcall(fps.step,dt)
        if not ok then warn("Angel Hub FPS: "..tostring(err))end
    end)
    screenGui.Destroying:Connect(function()
        stopped=true;for _,c in ipairs(connections)do c:Disconnect()end;fps.cleanup()
    end)
end

-- Local emote playback is a request, not a grant of server ownership.
local function installEmotes(screenGui)
    local V=AngelHub.values
    local stopped,generation,track=false,0,nil
    local grantBusy=false
    local defs={
        ["Sit"]={id="sit",command="sit2",asset="rbxassetid://2431845940",looped=true},
        ["Ninja Rest"]={id="ninja",command="ninja",asset="rbxassetid://2431864798",looped=true},
        ["Zen"]={id="zen",command="zen",asset="rbxassetid://2431812646",looped=true},
        ["Dab"]={id="dab",command="dab",asset="rbxassetid://2445521505"},
        ["Floss"]={id="floss",command="floss",asset="rbxassetid://2452938820",looped=true},
        ["Zombie"]={id="zombie",command="zombie",asset="rbxassetid://2513692312",looped=true},
        ["Headless"]={id="headless",command="headless",asset="rbxassetid://2513664073"},
    }
    local order={"Sit","Ninja Rest","Zen","Dab","Floss","Zombie","Headless"}
    local function storage()
        local ok,rs=pcall(function()return game:GetService("ReplicatedStorage")end)
        return ok and rs or nil
    end
    local function status(text)if AngelHub.setEmoteStatus then AngelHub.setEmoteStatus(text)end end
    local function stopTrack()
        local old=track;track=nil
        if old then pcall(function()old:Stop(.1);old:Destroy()end)end
    end
    AngelHub.actions["Play Emote"]=function()
        if stopped or game.PlaceId~=142823291 then status("Emotes disponibles solo en MM2");return end
        local def=defs[V["Select Emote"]]
        if not def then status("Selecciona un emote valido");return end
        generation+=1;local ticket=generation;stopTrack()
        local character=localPlayer.Character
        local human=character and character:FindFirstChildOfClass("Humanoid")
        if not human or human.Health<=0 then status("Emote: personaje no disponible");return end
        local okStorage,storage=pcall(function()return game:GetService("ReplicatedStorage")end)
        local remotes=okStorage and storage and storage:FindFirstChild("Remotes")
        local misc=remotes and remotes:FindFirstChild("Misc")
        local event=misc and misc:FindFirstChild("PlayEmote")
        if event and event:IsA("BindableEvent") then
            local ok=pcall(function()event:Fire(def.id)end)
            status(ok and "Emote solicitado; replicacion no confirmada" or "Emote: solicitud incierta")
            return
        end
        local animation,loaded
        local ok,err=pcall(function()
            animation=Instance.new("Animation");animation.Name=def.command;animation.AnimationId=def.asset
            local animator=human:FindFirstChildOfClass("Animator")
            loaded=animator and animator:LoadAnimation(animation) or human:LoadAnimation(animation)
            if not loaded then error("animation unavailable")end
            if stopped or ticket~=generation or localPlayer.Character~=character then return end
            track=loaded;loaded.Looped=def.looped==true;loaded:Play(.1)
        end)
        if animation then pcall(function()animation:Destroy()end)end
        if stopped or ticket~=generation or localPlayer.Character~=character then
            if loaded then pcall(function()loaded:Stop(.1);loaded:Destroy()end)end
            return
        end
        if not ok then
            if track==loaded then stopTrack() elseif loaded then pcall(function()loaded:Destroy()end)end
            warn("Angel Hub Emote: "..tostring(err));status("Emote no disponible; revisa permisos")
        else status("Emote local solicitado; replicacion no confirmada")end
    end
    AngelHub.actions["Get All Emotes"]=function()
            if stopped or game.PlaceId~=142823291 or grantBusy then return end
            grantBusy = true
            local ticket = generation
            task.spawn(function()
                local ok, count, signalled = pcall(function()
                    local rs = storage()
                    if not rs then return nil end
                    local database = rs:FindFirstChild("Database")
                    local sync = database and database:FindFirstChild("Sync")
                    local catalogModule = sync and sync:FindFirstChild("Emotes")
                    if catalogModule and catalogModule:IsA("ModuleScript") then
                        local catalogOk, catalog = pcall(require, catalogModule)
                        if stopped or ticket ~= generation then return nil end
                        if catalogOk and type(catalog) == "table" then
                            local defaults = {back=true, wave=true, cheer=true, laugh=true, point=true, dance=true, dance1=true, dance2=true, dance3=true}
                            local known = {}
                            for _, def in pairs(defs) do known[def.id] = true end
                            local extras = {}
                            for id, item in pairs(catalog) do
                                if type(id) == "string" and not known[id] and not defaults[string.lower(id)]
                                    and type(item) == "table" and type(item.Command) == "string" and item.Command ~= ""
                                    and not defaults[string.lower(item.Command)] then
                                    local asset = item.AnimationID
                                    if type(asset) == "number" and asset > 0 and asset < math.huge then
                                        asset = "rbxassetid://" .. string.format("%.0f", asset)
                                    elseif type(asset) == "string" and string.match(asset, "^%d+$") then
                                        asset = "rbxassetid://" .. asset
                                    end
                                    if type(asset) == "string" and asset ~= "" then table.insert(extras, {id=id, data=item, asset=asset}) end
                                end
                            end
                            table.sort(extras, function(a, b) return a.id < b.id end)
                            for _, extra in ipairs(extras) do
                                local item = extra.data
                                local label = type(item.Name) == "string" and item.Name ~= "" and item.Name or extra.id
                                if defs[label] then label = label .. " (" .. extra.id .. ")" end
                                if not defs[label] then
                                    defs[label] = {id=extra.id, command=item.Command, asset=extra.asset, looped=item.Loop == true}
                                    table.insert(order, label)
                                end
                            end
                            local refresh = AngelHub.cycleOptions and AngelHub.cycleOptions["Select Emote"]
                            if refresh then refresh(order) end
                        end
                    end
                    local modules = rs:FindFirstChild("Modules")
                    local module = modules and modules:FindFirstChild("ProfileData")
                    if not module or not module:IsA("ModuleScript") then return nil end
                    local profile = require(module)
                    if stopped or ticket ~= generation then return nil end
                    if type(profile) ~= "table" or type(profile.Emotes) ~= "table" or type(profile.Emotes.Owned) ~= "table" then return nil end
                    local owned, known, added = profile.Emotes.Owned, {}, {}
                    for _, id in ipairs(owned) do if type(id) == "string" then known[id] = true end end
                    for _, label in ipairs(order) do
                        local id = defs[label].id
                        if not known[id] then table.insert(owned, id); table.insert(added, id); known[id] = true end
                    end
                    local remotes = rs:FindFirstChild("Remotes")
                    local inventory = remotes and remotes:FindFirstChild("Inventory")
                    local changed = inventory and inventory:FindFirstChild("InventoryDataChanged")
                    local didSignal = false
                    if changed and changed:IsA("BindableEvent") then
                        local signalIds = #added > 0 and added or {defs[order[1]].id}
                        for _, id in ipairs(signalIds) do
                            local fired = pcall(function() changed:Fire("Emotes", id, 1) end)
                            didSignal = didSignal or fired
                        end
                    end
                    return #added, didSignal
                end)
                grantBusy = false
                if stopped or ticket ~= generation then return end
                if not ok or count == nil then status("Emotes: local profile not available; try later"); return end
                status("Emotes: " .. tostring(count) .. " local entries added" .. (signalled and "; UI notified" or "") .. "; server ownership not verified")
            end)
        end
    screenGui.Destroying:Connect(function()stopped=true;generation+=1;stopTrack()end)
end

-- Reversible camera occlusion override, adapted from CameraAccess.
local function installZoomThroughWalls(screenGui)
    local V=AngelHub.values;local old=AngelHub.setters["Zoom Through Walls"]
    local run=game:GetService("RunService")
    local stopped=false;local generation=0;local patch;local pending=false;local retryAt=0
    local function status(text)if AngelHub.setZoomStatus then AngelHub.setZoomStatus(text)end end
    local function restore()
        local p=patch;patch=nil
        if not p then return end
        pcall(function()
            if p.object.Update==p.replacement then
                p.object.Update=p.update
                if p.enabled and type(p.object.Enable)=="function" then p.object:Enable(true)end
            end
        end)
    end
    local function refresh()
        if stopped or not V["Zoom Through Walls"] or pending or os.clock()<retryAt then return end
        retryAt=os.clock()+1;pending=true;local ticket=generation
        task.spawn(function()
            local ok,obj=pcall(function()
                local scripts=localPlayer:FindFirstChild("PlayerScripts")
                local source=scripts and scripts:FindFirstChild("PlayerModule")
                if not source then return nil end
                local success,mod=pcall(require,source)
                local cameras=success and type(mod)=="table" and type(mod.GetCameras)=="function" and mod:GetCameras()
                local occlusion=type(cameras)=="table" and cameras.activeOcclusionModule
                if type(occlusion)=="table" and type(occlusion.Update)=="function" then return occlusion end
                local cameraModule=source:FindFirstChild("CameraModule")
                local popper=cameraModule and cameraModule:FindFirstChild("Poppercam")
                if popper then local good,result=pcall(require,popper);if good then return result end end
            end)
            pending=false
            if stopped or ticket~=generation or not V["Zoom Through Walls"] then return end
            if not ok or type(obj)~="table" or type(obj.Update)~="function" then
                restore();old(false);status("Zoom Through Walls no disponible en esta camara");return
            end
            if patch and patch.object==obj and obj.Update==patch.replacement then return end
            restore()
            local wasEnabled=false
            if type(obj.GetEnabled)=="function" and type(obj.Enable)=="function" then
                local worked,value=pcall(obj.GetEnabled,obj);wasEnabled=worked and value==true
                if wasEnabled then pcall(obj.Enable,obj,false)end
            end
            local cleaned=setmetatable({}, {__mode="k"})
            local replacement=function(instance,_,cameraFrame,focus)
                if not cleaned[instance] then cleaned[instance]=true;if type(instance.Cleanup)=="function" then pcall(instance.Cleanup,instance)end end
                local extrapolator=instance.focusExtrapolator
                if extrapolator and type(extrapolator.Reset)=="function" then pcall(extrapolator.Reset,extrapolator)end
                return cameraFrame,focus
            end
            local update=obj.Update
            local applied=pcall(function()obj.Update=replacement end)
            if not applied then
                if wasEnabled then pcall(obj.Enable,obj,true)end
                old(false);status("Zoom Through Walls: camara protegida");return
            end
            patch={object=obj,update=update,replacement=replacement,enabled=wasEnabled}
            status("Zoom Through Walls activo")
        end)
    end
    AngelHub.setters["Zoom Through Walls"]=function(value)
        generation+=1;retryAt=0;old(not stopped and value==true)
        if V["Zoom Through Walls"] then status("Zoom: buscando camara");refresh()
        else restore();status("Zoom Through Walls apagado")end
    end
    local connection=run.Heartbeat:Connect(function()refresh()end)
    screenGui.Destroying:Connect(function()stopped=true;generation+=1;connection:Disconnect();restore()end)
end

-- Blurt Roles explicitly sends to public chat only on manual request.
local function installBlurt(screenGui)
    local isMM2=game.PlaceId==142823291;local stopped=false
    local run=game:GetService("RunService")
    local function message(text)if AngelHub.setBlurtStatus then AngelHub.setBlurtStatus(text)end end
    local notifications={role=function(player)return AngelHub.getMM2Role and AngelHub.getMM2Role(player)end,
        epoch=function()return AngelHub.mm2RoundEpoch or 0 end}
    local blurt = {}
    do
        local manualUntil, roundId = nil, nil
        local busy, serial, lastAttempt = false, 0, -math.huge
        function blurt.manual()
            if busy or manualUntil then message("Blurt Roles: request already pending"); return end
            manualUntil = os.clock() + 5; AngelHub.mm2BlurtNeedsRoles = true
            message("Blurt Roles: checking roles for public chat")
        end
        function blurt.cleanup() serial += 1; manualUntil = nil; AngelHub.mm2BlurtNeedsRoles = false end
        local function roles()
            local murderer, sheriff
            for _, player in ipairs(playersService:GetPlayers()) do
                local role = notifications.role(player)
                local human = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
                if not human or human.Health > 0 then
                    if role == "Murderer" then murderer = player.Name
                    elseif role == "Sheriff" or role == "Hero" then sheriff = player.Name end
                end
            end
            return murderer, sheriff
        end
        function blurt.step()
            if not isMM2 or not manualUntil then return end
            local now = os.clock()
            if not AngelHub.isMM2RoundActive or not AngelHub.isMM2RoundActive() then
                if now>=manualUntil then manualUntil=nil;AngelHub.mm2BlurtNeedsRoles=false;message("Blurt: no hay ronda activa") end
                return
            end
            local epoch = notifications.epoch()
            if epoch ~= roundId then roundId = epoch end
            local murderer, sheriff = roles()
            if not murderer and not sheriff then
                if now >= manualUntil then manualUntil = nil; AngelHub.mm2BlurtNeedsRoles = false; message("Blurt Roles: no roles available") end
                return
            end
            if busy or now - lastAttempt < 2.5 then return end
            local m, s = murderer or "?", sheriff or "?"
            local text = string.format('Murder; "%s" Sheriff; "%s"', m, s)
            manualUntil = nil
            busy, lastAttempt = true, now
            local ticket, expectedEpoch = serial, epoch
            task.spawn(function()
                if stopped or ticket ~= serial or expectedEpoch ~= notifications.epoch() or not AngelHub.isMM2RoundActive or not AngelHub.isMM2RoundActive() then
                    busy = false; AngelHub.mm2BlurtNeedsRoles = false; return
                end
                local currentMurderer, currentSheriff = roles()
                if currentMurderer ~= murderer or currentSheriff ~= sheriff then
                    busy = false; AngelHub.mm2BlurtNeedsRoles = false; return
                end
                local sent, attempted = false, false
                pcall(function()
                    local chat = game:GetService("TextChatService")
                    if chat.ChatVersion ~= Enum.ChatVersion.TextChatService then return end
                    local channels = chat:FindFirstChild("TextChannels")
                    local channel = channels and (channels:FindFirstChild("RBXGeneral") or channels:FindFirstChildWhichIsA("TextChannel"))
                    if channel and channel:IsA("TextChannel") then attempted = true; channel:SendAsync(text); sent = true end
                end)
                if not attempted then
                    pcall(function()
                        local storage = game:GetService("ReplicatedStorage")
                        local events = storage:FindFirstChild("DefaultChatSystemChatEvents")
                        local remote = events and events:FindFirstChild("SayMessageRequest")
                        if remote and remote:IsA("RemoteEvent") then remote:FireServer(text, "All"); sent = true end
                    end)
                end
                busy = false; AngelHub.mm2BlurtNeedsRoles = false
                if not stopped then message(sent and "Blurt Roles: public chat request sent" or "Blurt Roles: chat unavailable or refused") end
            end)
        end
    end

    AngelHub.actions["Blurt Roles"]=function()
        if stopped or not isMM2 then message("Blurt: disponible solo en MM2");return end
        blurt.manual();if AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles()end
    end
    local elapsed=0
    local connection=run.Heartbeat:Connect(function(dt)
        if stopped or not isMM2 then return end
        elapsed+=math.max(tonumber(dt) or 0,0);if elapsed<.2 then return end;elapsed=0
        local ok,err=pcall(blurt.step)
        if not ok then warn("Angel Hub Blurt: "..tostring(err));blurt.cleanup();message("Blurt: error")end
        if not AngelHub.mm2BlurtNeedsRoles and AngelHub.releaseMM2Roles then AngelHub.releaseMM2Roles()end
    end)
    screenGui.Destroying:Connect(function()stopped=true;connection:Disconnect();blurt.cleanup();AngelHub.mm2BlurtNeedsRoles=false end)
end

local function installLocalRadio(screenGui)
    local service = game:GetService("SoundService")
    local sound, loadedConnection, focusConnection = nil, nil, nil
    local stopped, generation, currentId = false, 0, nil
    local function status(text)
        if AngelHub.status then pcall(AngelHub.status, text) end
    end
    local function clear()
        generation += 1
        if loadedConnection then loadedConnection:Disconnect(); loadedConnection = nil end
        if sound then local old = sound; sound = nil; pcall(function() old:Stop(); old:Destroy() end) end
        currentId = nil
    end
    local function update()
        local text = tostring(AngelHub.values["Radio ID"] or ""):match("^%s*(.-)%s*$")
        local id = text:match("^(%d+)$") or text:match("^rbxassetid://(%d+)$")
            or text:match("^https?://[%w%.%-]*roblox%.com/[^%s]*[?&]id=(%d+)")
        if id then id = id:gsub("^0+", "") end
        if id == "" then id = nil end
        if stopped or id == currentId then return end
        clear()
        if not id then
            if text ~= "" then status("Radio: enter a valid audio ID") end
            return
        end
        currentId = id
        local ticket = generation
        local ok, failure = pcall(function()
            sound = Instance.new("Sound")
            sound.Name, sound.SoundId = "ZenithLocalRadio", "rbxassetid://" .. id
            sound.Volume, sound.Looped = 0.5, true
            sound.Parent = service
            loadedConnection = sound.Loaded:Connect(function()
                if not stopped and generation == ticket then status("Radio: playing " .. id) end
            end)
            sound:Play()
        end)
        if not ok then clear(); status("Radio: audio error"); warn("[ZenithHub] Radio: " .. tostring(failure)); return end
        task.delay(15, function()
            if stopped or generation ~= ticket or not sound then return end
            local read, loaded = pcall(function() return sound.IsLoaded end)
            if not read or not loaded then clear(); status("Radio: audio unavailable or not permitted") end
        end)
    end
    local previous = AngelHub.setters["Radio ID"]
    AngelHub.setters["Radio ID"] = function(value) previous(value); update() end
    if AngelHub.radioIdBox then focusConnection = AngelHub.radioIdBox.FocusLost:Connect(update) end
    update()
    return function()
        stopped = true
        if focusConnection then focusConnection:Disconnect() end
        clear()
    end
end


local function installNaturalInfiniteJump(screenGui)
    local input=game:GetService("UserInputService")
    local run=game:GetService("RunService")
    local values=AngelHub.values
    local connections={}
    local held,consumed=nil,false
    local lastJump=-math.huge
    local stopped=false
    local function clear() held=nil;consumed=false;lastJump=-math.huge end
    local function body()
        local character=localPlayer.Character
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if not human or human.Health<=0 or human.Sit or human.SeatPart or not root or not root:IsA("BasePart") or root.Anchored then return nil,nil end
        return human,root
    end
    local function jump(human,root)
        local interval=math.clamp(tonumber(values["Infinite Jump Interval"]) or 0.1,0.05,0.6)
        if os.clock()-lastJump<interval then return false end
        local velocity=root.AssemblyLinearVelocity
        local power=math.clamp(tonumber(values["Infinite Jump Power"]) or 50,1,250)
        human:ChangeState(Enum.HumanoidStateType.Landed)
        human:ChangeState(Enum.HumanoidStateType.Jumping)
        root.AssemblyLinearVelocity=Vector3.new(velocity.X,power,velocity.Z)
        lastJump=os.clock()
        return true
    end
    local function enabled()
        return not stopped and values["Infinite Jump"] and not values["Enable Fly"]
            and not AngelHub.listening and not input:GetFocusedTextBox()
    end
    local function touchJump(event)
        local gui=localPlayer:FindFirstChildOfClass("PlayerGui")
        local touch=gui and gui:FindFirstChild("TouchGui")
        local button=touch and touch:FindFirstChild("JumpButton",true)
        if not button or not button.Visible or not event.Position then return false end
        local p,a,s=event.Position,button.AbsolutePosition,button.AbsoluteSize
        return p.X>=a.X and p.Y>=a.Y and p.X<=a.X+s.X and p.Y<=a.Y+s.Y
    end
    table.insert(connections,input.InputBegan:Connect(function(event,processed)
        if not enabled() then return end
        local key=event.KeyCode==Enum.KeyCode.Space or event.KeyCode==Enum.KeyCode.ButtonA
        if (key and (not processed or values["Infinite Jump Mode"]=="Normal"))
            or (event.UserInputType==Enum.UserInputType.Touch and touchJump(event)) then
            held=event
            consumed=false
        end
    end))
    table.insert(connections,input.InputEnded:Connect(function(event)
        if held==event or (held and held.KeyCode==event.KeyCode and event.KeyCode~=Enum.KeyCode.Unknown) then held=nil;consumed=false end
    end))
    table.insert(connections,input.WindowFocusReleased:Connect(clear))
    table.insert(connections,input.TextBoxFocused:Connect(clear))
    table.insert(connections,input.JumpRequest:Connect(function()
        if not enabled() or values["Infinite Jump Mode"]~="Normal" or (held and consumed) then return end
        local human,root=body()
        if not human then return end
        if human.FloorMaterial~=Enum.Material.Air then consumed=held~=nil;return end
        local ok,result=pcall(jump,human,root)
        if ok then consumed=result and held~=nil else warn("[ZenithHub] Infinite Jump: "..tostring(result)) end
    end))
    table.insert(connections,run.Heartbeat:Connect(function()
        if not held or not enabled() or values["Infinite Jump Mode"]~="Rise" then return end
        local human,root=body()
        if not human or human.FloorMaterial~=Enum.Material.Air or root.AssemblyLinearVelocity.Y>0 then return end
        local ok,failure=pcall(jump,human,root)
        if not ok then clear();warn("[ZenithHub] Infinite Jump: "..tostring(failure)) end
    end))
    table.insert(connections,localPlayer.CharacterAdded:Connect(clear))
    table.insert(connections,localPlayer.CharacterRemoving:Connect(clear))
    local previous=AngelHub.setters["Infinite Jump"]
    AngelHub.setters["Infinite Jump"]=function(value) previous(not stopped and value==true);clear() end
    return function()
        stopped=true
        clear()
        for _, connection in ipairs(connections) do connection:Disconnect() end
    end
end


local function installDroppedGunNotifier(screenGui)
    local world=game:GetService("Workspace")
    local input=game:GetService("UserInputService")
    local core=game:GetService("StarterGui")
    local notified=setmetatable({}, {__mode="k"})
    local current,expires=nil,0
    local stopped,generation=false,0
    local function announce(object,ticket,attempt)
        if stopped or ticket~=generation or current~=object or not object:IsDescendantOf(world) then return end
        local ok=pcall(function()
            core:SetCore("SendNotification",{Title="Gun Dropped",Text="Press G to Teleport",Duration=6})
        end)
        if ok then expires=os.clock()+6
        elseif attempt<3 then task.delay(0.5,function() announce(object,ticket,attempt+1) end)
        else warn("[ZenithHub] Gun notification unavailable") end
    end
    local function found(object)
        if stopped or not AngelHub.values["Dropped Gun Notifier"] or object.Name~="GunDrop" or notified[object]
            or not object:IsDescendantOf(world) then return end
        notified[object]=true
        generation+=1
        current,expires=object,os.clock()+6
        announce(object,generation,1)
    end
    local added=world.DescendantAdded:Connect(found)
    local removed=world.DescendantRemoving:Connect(function(object)
        notified[object]=nil
        if current==object then current=nil;expires=0;generation+=1 end
    end)
    local key=input.InputBegan:Connect(function(event,processed)
        if stopped or processed or not AngelHub.values["Dropped Gun Notifier"] or AngelHub.listening
            or event.KeyCode~=Enum.KeyCode.G or input:GetFocusedTextBox() or os.clock()>expires or not current then return end
        if type(isrbxactive)=="function" then local ok,active=pcall(isrbxactive);if not ok or not active then return end end
        local ok,failure=pcall(function()
            if not current:IsDescendantOf(world) then return end
            local part=current:IsA("BasePart") and current or current:FindFirstChild("Handle",true)
            if not part or not part:IsA("BasePart") then part=current:FindFirstChildWhichIsA("BasePart",true) end
            local character=localPlayer.Character
            local root=character and character:FindFirstChild("HumanoidRootPart")
            local human=character and character:FindFirstChildOfClass("Humanoid")
            if not part or not root or not root:IsA("BasePart") or root.Anchored or not human or human.Health<=0 or human.Sit then return end
            local leg=character:FindFirstChild("Left Leg")
            local height=human.HipHeight+root.Size.Y*0.5+(leg and leg:IsA("BasePart") and leg.Size.Y or 0)
            root.CFrame=CFrame.new(part.Position+Vector3.new(0,height+part.Size.Y*0.5+0.1,0))*root.CFrame.Rotation
            root.AssemblyLinearVelocity=Vector3.zero
        end)
        if not ok then warn("[ZenithHub] Dropped gun teleport: "..tostring(failure)) end
    end)
    local previous=AngelHub.setters["Dropped Gun Notifier"]
    AngelHub.setters["Dropped Gun Notifier"]=function(value)
        previous(not stopped and value==true)
        if AngelHub.values["Dropped Gun Notifier"] then
            local object=world:FindFirstChild("GunDrop",true)
            if object then found(object) end
        else current=nil;expires=0;generation+=1;table.clear(notified) end
    end
    return function()
        stopped=true;generation+=1;current=nil
        added:Disconnect();removed:Disconnect();key:Disconnect()
    end
end


-- ═══════════════════════════════════════════════════════════════════════════
-- Aura FX v2 (AURAFX) integrado al hub: aura/anillos en el piso, brillo,
-- destellos, luz, orbes, estela, pisadas, círculo al saltar, onda al aterrizar,
-- mira animada y efecto de kill (texto KILL xN, rayos y campana "tin").
-- El código es el del script original; solo se lee CONFIG desde el menú y se
-- puede apagar/encender sin recargar. Todo vive en workspace.AuraFX.
-- ═══════════════════════════════════════════════════════════════════════════

local AURA_LABELS = {
	AuraSize = "Aura Size",
	AuraSpeed = "Aura Speed",
	AuraColorA = "Aura Colour A",
	AuraColorB = "Aura Colour B",
	Glow = "Aura Glow",
	Sparkles = "Aura Sparkles",
	Light = "Aura Light",
	Orbs = "Aura Orbs",
	MotionTrail = "Aura Trail",
	Footsteps = "Aura Footsteps",
	JumpCircle = "Aura Jump Circle",
	JumpCircleSize = "Aura Jump Circle Size",
	JumpCircleColor = "Aura Circle Colour",
	LandingWave = "Aura Landing Wave",
	KillEffect = "Aura Kill Effect",
	KillVolume = "Aura Kill Volume",
	KillColor = "Aura Kill Colour",
	KillAccent = "Aura Kill Accent",
	Crosshair = "Aura Crosshair",
	Bloom = "Aura Bloom",
	ScreenFlash = "Aura Flash",
}

local AURA_BASE = {
	Aura = true,
	AuraSize = 11,
	AuraColorA = Color3.fromRGB(255, 255, 255),
	AuraColorB = Color3.fromRGB(150, 225, 255),
	AuraSpeed = 1,
	AuraBrightness = 2,
	Glow = true,
	GlowColors = {
		Color3.fromRGB(255, 215, 90),
		Color3.fromRGB(255, 120, 130),
		Color3.fromRGB(110, 130, 255),
	},
	GlowSecondsPerColor = 4,
	GlowTransparency = 0.45,
	Sparkles = true,
	Light = true,
	Orbs = 3,
	MotionTrail = true,
	Footsteps = true,
	JumpCircle = true,
	JumpCircleSize = 20,
	JumpCircleColor = Color3.fromRGB(190, 110, 255),
	LandingWave = true,
	KillEffect = true,
	KillColor = Color3.fromRGB(255, 50, 80),
	KillAccent = Color3.fromRGB(255, 215, 90),
	KillLightning = true,
	KillText = true,
	KillVolume = 1,
	KillSoundId = "",
	KillWindow = 1.5,
	MeleeRange = 14,
	ComboWindow = 6,
	TestKey = Enum.KeyCode.K,
	Crosshair = true,
	CrosshairScale = 1,
	CrosshairColorA = Color3.fromRGB(120, 235, 255),
	CrosshairColorB = Color3.fromRGB(190, 110, 255),
	CrosshairEnemyColor = Color3.fromRGB(255, 60, 85),
	CrosshairSpin = 110,
	HideMouseIcon = true,
	Bloom = true,
	ScreenFlash = true,
}

---Arranca AuraFX y devuelve su función de apagado.
local function startAuraFX(config)
	local CONFIG = config
	local Lighting = game:GetService("Lighting")
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local SoundService = game:GetService("SoundService")
	local TweenService = game:GetService("TweenService")
	local UserInputService = game:GetService("UserInputService")
	local CANVAS = 1024
	local GROUND_RANGE = 14
	local CENTER = Vector2.new(0.5, 0.5)
	local MID = UDim2.fromScale(0.5, 0.5)
	local WHITE = Color3.new(1, 1, 1)
	local SPARK_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
	local VORTEX_TEXTURE = "rbxasset://textures/particles/forcefield_vortex_main.dds"

	-- En celular se emiten la mitad de partículas
	local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local density = if isMobile then 0.5 else 1

	local player = Players.LocalPlayer
	if not player then
		return function() end
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local rng = Random.new()

	-- Si el script se vuelve a ejecutar, borra la versión anterior
	for _, parent in { workspace :: Instance, playerGui } do
		local old = parent:FindFirstChild("AuraFX")
		if old then
			old:Destroy()
		end
	end

	local folder = Instance.new("Folder")
	folder.Name = "AuraFX"
	folder.Parent = workspace

	local screen = Instance.new("ScreenGui")
	screen.Name = "AuraFX"
	screen.ResetOnSpawn = false
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.DisplayOrder = 1000
	screen.Parent = playerGui

	local connections: { RBXScriptConnection } = {}

	---------------------------------------------------------------------
	-- Constructores
	---------------------------------------------------------------------
	local function tween(instance: Instance, duration: number, style: Enum.EasingStyle, goal: { [string]: any }, wait: number?)
		local info = TweenInfo.new(duration, style, Enum.EasingDirection.Out, 0, false, wait or 0)
		TweenService:Create(instance, info, goal):Play()
	end

	local function newPart(name: string, size: Vector3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = folder
		return part
	end

	local function newNeon(name: string, size: Vector3, color: Color3): Part
		local part = newPart(name, size)
		part.Material = Enum.Material.Neon
		part.Color = color
		part.Transparency = 0
		return part
	end

	local function newDecal(name: string, diameter: number, brightness: number): (Part, SurfaceGui)
		local part = newPart(name, Vector3.new(diameter, 0.05, diameter))
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Top
		surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		surface.CanvasSize = Vector2.new(CANVAS, CANVAS)
		surface.LightInfluence = 0
		surface.Brightness = brightness
		surface.Parent = part
		return part, surface
	end

	local function newFrame(parent: Instance, size: UDim2): Frame
		local frame = Instance.new("Frame")
		frame.AnchorPoint = CENTER
		frame.Position = MID
		frame.Size = size
		frame.BackgroundTransparency = 1
		frame.BorderSizePixel = 0
		frame.Parent = parent
		return frame
	end

	local function newRing(parent: Instance, size: UDim2, thickness: number, color: Color3): (UIStroke, Frame)
		local ring = newFrame(parent, size)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = ring
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = thickness
		stroke.Color = color
		stroke.Parent = ring
		return stroke, ring
	end

	local function newTrail(parent: BasePart, halfHeight: number, lifetime: number, color: Color3): Trail
		local top = Instance.new("Attachment")
		top.Position = Vector3.new(0, halfHeight, 0)
		top.Parent = parent
		local bottom = Instance.new("Attachment")
		bottom.Position = Vector3.new(0, -halfHeight, 0)
		bottom.Parent = parent
		local trail = Instance.new("Trail")
		trail.Attachment0 = top
		trail.Attachment1 = bottom
		trail.Color = ColorSequence.new(WHITE, color)
		trail.Transparency = NumberSequence.new(0.35, 1)
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Lifetime = lifetime
		trail.LightEmission = 1
		trail.LightInfluence = 0
		trail.FaceCamera = false
		trail.Enabled = false
		trail.Parent = parent
		return trail
	end

	---------------------------------------------------------------------
	-- Sonido "tin": campana sintetizada
	---------------------------------------------------------------------
	local function buildTinWav(): string
		local rate = 44100
		local count = math.floor(rate * 0.8)
		-- frecuencia, volumen, caída: parciales de una barra metálica
		local partials = {
			{ 2093, 0.50, 7 },
			{ 2099, 0.22, 6 }, -- casi igual a la primera: da el brillo ondulante
			{ 5777, 0.20, 16 },
			{ 11300, 0.08, 34 },
		}
		local wav = buffer.create(44 + count * 2)
		buffer.writestring(wav, 0, "RIFF")
		buffer.writeu32(wav, 4, 36 + count * 2)
		buffer.writestring(wav, 8, "WAVEfmt ")
		buffer.writeu32(wav, 16, 16)
		buffer.writeu16(wav, 20, 1) -- PCM
		buffer.writeu16(wav, 22, 1) -- mono
		buffer.writeu32(wav, 24, rate)
		buffer.writeu32(wav, 28, rate * 2)
		buffer.writeu16(wav, 32, 2)
		buffer.writeu16(wav, 34, 16)
		buffer.writestring(wav, 36, "data")
		buffer.writeu32(wav, 40, count * 2)
		for i = 0, count - 1 do
			local t = i / rate
			local sample = 0
			for _, partial in partials do
				sample += math.sin(2 * math.pi * partial[1] * t) * partial[2] * math.exp(-partial[3] * t)
			end
			-- 1 ms de entrada y 20 ms de salida para que no haga "clic"
			sample *= math.min(1, t / 0.001) * math.min(1, (count - i) / (rate * 0.02))
			buffer.writei16(wav, 44 + i * 2, math.round(math.clamp(sample * 0.9, -1, 1) * 32767))
		end
		return buffer.tostring(wav)
	end

	local function getKillSoundId(): string
		if CONFIG.KillSoundId ~= "" then
			return CONFIG.KillSoundId
		end
		local env = getfenv() :: any
		local writeFile: any = env.writefile
		local getAsset: any = env.getcustomasset
		if type(writeFile) == "function" and type(getAsset) == "function" then
			local ok, id = pcall(function(): any
				(writeFile :: any)("AuraFX_tin.wav", buildTinWav())
				return (getAsset :: any)("AuraFX_tin.wav")
			end)
			if ok and type(id) == "string" then
				return id
			end
		end
		return "rbxasset://sounds/electronicpingshort.wav"
	end

	local killSounds: { Sound } = {}
	local killSoundIndex = 0
	do
		local id = getKillSoundId()
		for _ = 1, 4 do
			local sound = Instance.new("Sound")
			sound.Name = "AuraFXKill"
			sound.SoundId = id
			sound.Volume = CONFIG.KillVolume
			sound.Parent = SoundService
			table.insert(killSounds, sound)
		end
	end

	local function playTin(pitch: number)
		if #killSounds == 0 then
			return
		end
		killSoundIndex = killSoundIndex % #killSounds + 1
		local sound = killSounds[killSoundIndex]
		sound.Volume = math.clamp(CONFIG.KillVolume or 1, 0, 1)
		sound.PlaybackSpeed = pitch
		sound.TimePosition = 0
		sound:Play()
	end

	---------------------------------------------------------------------
	-- Aura del piso
	---------------------------------------------------------------------
	type Arc = { stroke: UIStroke, gradient: UIGradient, speed: number, base: number }

	-- escala, grosor, velocidad (grados/s), transparencia base
	local ARCS = {
		{ 0.92, 34, 95, 0.55 },
		{ 0.88, 12, 150, 0.05 },
		{ 0.74, 20, -120, 0.35 },
		{ 0.66, 8, 210, 0.1 },
		{ 0.52, 16, 170, 0.25 },
		{ 0.42, 6, -240, 0.1 },
		{ 0.30, 12, 280, 0.2 },
		{ 0.18, 6, -320, 0.15 },
	}

	local auraPart, auraSurface = newDecal("Aura", CONFIG.AuraSize, CONFIG.AuraBrightness)
	local arcs: { Arc } = {}
	for i, data in ARCS do
		local stroke = newRing(auraSurface, UDim2.fromScale(data[1], data[1]), data[2], WHITE)
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(CONFIG.AuraColorA, CONFIG.AuraColorB)
		-- Un lado apagado: al girar parece un remolino
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.45, 0.2),
			NumberSequenceKeypoint.new(0.8, 0.9),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Rotation = i * 47
		gradient.Parent = stroke
		table.insert(arcs, { stroke = stroke, gradient = gradient, speed = data[3], base = data[4] })
	end

	-- Vórtice plano: partículas acostadas sobre el piso
	local vortexPoint = Instance.new("Attachment")
	vortexPoint.Position = Vector3.new(0, 0.08, 0)
	vortexPoint.Parent = auraPart

	local vortex = Instance.new("ParticleEmitter")
	vortex.Texture = VORTEX_TEXTURE
	vortex.Color = ColorSequence.new(CONFIG.AuraColorB)
	vortex.LightEmission = 1
	vortex.LightInfluence = 0
	vortex.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	vortex.EmissionDirection = Enum.NormalId.Top
	vortex.LockedToPart = true
	vortex.Speed = NumberRange.new(0.02)
	vortex.Rate = 3
	vortex.Lifetime = NumberRange.new(1.2)
	vortex.Rotation = NumberRange.new(0, 360)
	vortex.RotSpeed = NumberRange.new(160, 220)
	vortex.Size = NumberSequence.new(CONFIG.AuraSize * 0.25, CONFIG.AuraSize * 0.6)
	vortex.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	vortex.Enabled = false
	vortex.Parent = vortexPoint

	-- Rayitos que suben desde el aura
	local streaks = Instance.new("ParticleEmitter")
	streaks.Texture = SPARK_TEXTURE
	streaks.Color = ColorSequence.new(CONFIG.AuraColorA, CONFIG.AuraColorB)
	streaks.LightEmission = 1
	streaks.LightInfluence = 0
	streaks.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	streaks.EmissionDirection = Enum.NormalId.Top
	streaks.Rate = 16 * density
	streaks.Lifetime = NumberRange.new(0.5, 1)
	streaks.Speed = NumberRange.new(4, 8)
	streaks.Drag = 2
	streaks.Size = NumberSequence.new(0.35, 0)
	streaks.Squash = NumberSequence.new(2)
	streaks.Enabled = false
	streaks.Parent = auraPart

	---------------------------------------------------------------------
	-- Personaje: tinte, destellos, luz, estela y orbes
	---------------------------------------------------------------------
	local glow = Instance.new("Highlight")
	glow.Name = "Glow"
	glow.FillTransparency = CONFIG.GlowTransparency
	glow.OutlineColor = WHITE
	glow.OutlineTransparency = 0.1
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Enabled = false
	glow.Parent = folder

	local core = newPart("Core", Vector3.new(5, 5, 5))

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Texture = SPARK_TEXTURE
	sparkles.LightEmission = 1
	sparkles.LightInfluence = 0
	sparkles.Rate = 16 * density
	sparkles.Lifetime = NumberRange.new(0.6, 1.3)
	sparkles.Speed = NumberRange.new(0.5, 2.5)
	sparkles.SpreadAngle = Vector2.new(35, 35)
	sparkles.Rotation = NumberRange.new(0, 360)
	sparkles.RotSpeed = NumberRange.new(-120, 120)
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.55),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Enabled = false
	sparkles.Parent = core

	local light = Instance.new("PointLight")
	light.Range = 14
	light.Brightness = 0
	light.Shadows = false
	light.Parent = core

	local motionTrail = newTrail(core, 1.8, 0.35, CONFIG.AuraColorB)

	type Orb = { part: Part, trail: Trail }
	local orbs: { Orb } = {}
	for _ = 1, 6 do
		local part = newNeon("Orb", Vector3.one * 0.35, WHITE)
		part.Shape = Enum.PartType.Ball
		part.Transparency = 1
		table.insert(orbs, { part = part, trail = newTrail(part, 0.16, 0.45, CONFIG.AuraColorB) })
	end

	local function getGlowColor(now: number): Color3
		local colors = CONFIG.GlowColors
		local position = now / CONFIG.GlowSecondsPerColor
		local index = math.floor(position) % #colors + 1
		return colors[index]:Lerp(colors[index % #colors + 1], position % 1)
	end

	---------------------------------------------------------------------
	-- Piso
	---------------------------------------------------------------------
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.RespectCanCollide = true

	local function findGround(position: Vector3, character: Instance?): CFrame?
		rayParams.FilterDescendantsInstances = if character then { character, folder :: Instance } else { folder :: Instance }
		local result = workspace:Raycast(position, Vector3.new(0, -GROUND_RANGE, 0), rayParams)
		if not result then
			return nil
		end
		local up = result.Normal
		local right = up:Cross(Vector3.zAxis)
		if right.Magnitude < 0.01 then
			return nil
		end
		return CFrame.fromMatrix(result.Position + up * 0.06, right.Unit, up)
	end

	---------------------------------------------------------------------
	-- Efectos de piso
	---------------------------------------------------------------------
	local function groundWave(ground: CFrame, size: number, duration: number, thickness: number, color: Color3)
		local part, surface = newDecal("Wave", 1, 2)
		part.CFrame = ground * CFrame.new(0, 0.02, 0)
		local stroke = newRing(surface, UDim2.fromScale(0.88, 0.88), thickness, color)
		tween(part, duration, Enum.EasingStyle.Quint, { Size = Vector3.new(size, 0.05, size) })
		tween(stroke, duration, Enum.EasingStyle.Quad, { Transparency = 1, Thickness = 1 })
		task.delay(duration + 0.05, part.Destroy, part)
	end

	local function addLine(parent: Instance, a: Vector2, b: Vector2, thickness: number, color: Color3): Frame
		local delta = b - a
		local middle = (a + b) / 2
		local line = newFrame(parent, UDim2.fromOffset(delta.Magnitude, thickness))
		line.Position = UDim2.fromOffset(middle.X, middle.Y)
		line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
		line.BackgroundColor3 = color
		line.BackgroundTransparency = 0.1
		return line
	end

	local function magicCircle(ground: CFrame, size: number, duration: number, color: Color3)
		local pale = color:Lerp(WHITE, 0.6)
		local part, surface = newDecal("MagicCircle", 2, 2.5)
		part.CFrame = ground * CFrame.new(0, 0.03, 0)

		-- Dos capas que giran en sentidos opuestos
		local outer = newFrame(surface, UDim2.fromOffset(CANVAS, CANVAS))
		local inner = newFrame(surface, UDim2.fromOffset(CANVAS, CANVAS))
		local strokes = {
			(newRing(outer, UDim2.fromScale(0.94, 0.94), 26, color)),
			(newRing(outer, UDim2.fromScale(0.94, 0.94), 8, pale)),
			(newRing(outer, UDim2.fromScale(0.80, 0.80), 6, pale)),
			(newRing(inner, UDim2.fromScale(0.42, 0.42), 10, color)),
		}
		local lines: { Frame } = {}

		local function onCircle(index: number, total: number, radius: number): Vector2
			local angle = index / total * math.pi * 2
			return Vector2.new(math.cos(angle), math.sin(angle)) * CANVAS * radius + CENTER * CANVAS
		end
		-- Estrella de ocho puntas
		for i = 0, 7 do
			table.insert(lines, addLine(inner, onCircle(i, 8, 0.4), onCircle(i + 3, 8, 0.4), 9, pale))
		end
		-- Marcas tipo runa entre los dos anillos externos
		for i = 0, 23 do
			local length = if i % 3 == 0 then 0.455 else 0.43
			table.insert(lines, addLine(outer, onCircle(i, 24, 0.412), onCircle(i, 24, length), 8, pale))
		end

		tween(part, duration, Enum.EasingStyle.Quint, { Size = Vector3.new(size, 0.05, size) })
		tween(outer, duration, Enum.EasingStyle.Quint, { Rotation = -90 })
		tween(inner, duration, Enum.EasingStyle.Quint, { Rotation = 150 })
		for _, stroke in strokes do
			tween(stroke, duration * 0.55, Enum.EasingStyle.Quad, { Transparency = 1 }, duration * 0.45)
		end
		for _, line in lines do
			tween(line, duration * 0.55, Enum.EasingStyle.Quad, { BackgroundTransparency = 1 }, duration * 0.45)
		end
		task.delay(duration + 0.1, part.Destroy, part)
	end

	---------------------------------------------------------------------
	-- Mira y pantalla
	---------------------------------------------------------------------
	-- "Outer" persigue la mira con un resorte; "inner" va pegado a ella
	local function newCrossRoot(): Frame
		local root = newFrame(screen, UDim2.fromOffset(200, 200))
		root.Visible = CONFIG.Crosshair
		local scale = Instance.new("UIScale")
		scale.Scale = CONFIG.CrosshairScale
		scale.Parent = root
		return root
	end

	local crossOuter = newCrossRoot()
	local crossInner = newCrossRoot()

	type CrossArc = { ring: Frame, stroke: UIStroke, gradient: UIGradient, diameter: number, speed: number }

	-- Cada anillo muestra solo dos arcos opuestos; "cover" es cuánto se ve de cada lado
	local function newCrossArc(diameter: number, thickness: number, cover: number, speed: number): CrossArc
		local stroke, ring = newRing(crossOuter, UDim2.fromOffset(diameter, diameter), thickness, WHITE)
		local gradient = Instance.new("UIGradient")
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(cover, 0.1),
			NumberSequenceKeypoint.new(cover + 0.08, 1),
			NumberSequenceKeypoint.new(0.92 - cover, 1),
			NumberSequenceKeypoint.new(1 - cover, 0.1),
			NumberSequenceKeypoint.new(1, 0),
		})
		gradient.Parent = stroke
		return { ring = ring, stroke = stroke, gradient = gradient, diameter = diameter, speed = speed }
	end

	local crossArcs = {
		newCrossArc(44, 3, 0.2, 1),
		newCrossArc(58, 1.5, 0.1, -1.6),
	}

	-- Dos cometas que orbitan dejando cola
	local COMET_LENGTH = 9
	local comets: { { Frame } } = {}
	for _ = 1, 2 do
		local tail: { Frame } = {}
		for i = 1, COMET_LENGTH do
			local size = 5 - (i - 1) * 0.45
			local bead = newFrame(crossOuter, UDim2.fromOffset(size, size))
			bead.BackgroundTransparency = (i - 1) / COMET_LENGTH
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = bead
			table.insert(tail, bead)
		end
		table.insert(comets, tail)
	end

	-- Cuatro agujas que se abren y cierran, y un rombo en el centro
	local function addOutline(frame: Frame)
		local outline = Instance.new("UIStroke")
		outline.Color = Color3.new(0, 0, 0)
		outline.Transparency = 0.5
		outline.Thickness = 1
		outline.Parent = frame
	end

	local NEEDLE_LENGTH = 8
	local needles: { Frame } = {}
	for i = 0, 3 do
		local arm = newFrame(crossInner, UDim2.fromScale(1, 1))
		arm.Rotation = i * 90
		local needle = newFrame(arm, UDim2.fromOffset(2, NEEDLE_LENGTH))
		needle.BackgroundTransparency = 0
		addOutline(needle)
		table.insert(needles, needle)
	end

	local diamond = newFrame(crossInner, UDim2.fromOffset(5, 5))
	diamond.BackgroundTransparency = 0
	addOutline(diamond)

	local originalMouseIcon = UserInputService.MouseIconEnabled

	---El cursor sigue usable mientras la ventana del hub está abierta.
	local function menuOpen(): boolean
		local window = ZenithHub and ZenithHub.window
		return type(window) == "table" and window.open == true
	end

	local function syncCursor()
		local hide = CONFIG.Crosshair == true and CONFIG.HideMouseIcon == true and not menuOpen()
		if hide then
			if UserInputService.MouseIconEnabled then
				UserInputService.MouseIconEnabled = false
			end
		elseif UserInputService.MouseIconEnabled ~= originalMouseIcon then
			UserInputService.MouseIconEnabled = originalMouseIcon
		end
	end

	local screenFx = newFrame(screen, UDim2.fromOffset(200, 200)) -- sigue la mira

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "AuraFXBloom"
	bloom.Intensity = 0.45
	bloom.Size = 20
	bloom.Threshold = 1.5
	bloom.Enabled = CONFIG.Bloom
	bloom.Parent = Lighting

	local flash = Instance.new("ColorCorrectionEffect")
	flash.Name = "AuraFXFlash"
	flash.Enabled = CONFIG.ScreenFlash
	flash.Parent = Lighting

	local function getAimPoint(camera: Camera): Vector2
		if UserInputService.MouseEnabled and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
			return UserInputService:GetMouseLocation()
		end
		return camera.ViewportSize / 2
	end

	local GAP = 8
	local crossKick, crossTwist, crossFlash = 0, 0, 0
	local crossSpin, enemyBlend, moveSpeed = 0, 0, 0
	local gap, gapVelocity = GAP, 0
	local trailPoint: Vector2? = nil
	local trailVelocity = Vector2.zero

	local aimParams = RaycastParams.new()
	aimParams.FilterType = Enum.RaycastFilterType.Exclude

	local function isOverEnemy(camera: Camera, aim: Vector2): boolean
		local character = player.Character
		aimParams.FilterDescendantsInstances = if character then { character, folder :: Instance } else { folder :: Instance }
		local ray = camera:ViewportPointToRay(aim.X, aim.Y)
		local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, aimParams)
		local model = result and result.Instance:FindFirstAncestorOfClass("Model")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		return humanoid ~= nil and humanoid.Health > 0
	end

	-- Onda pequeña al atacar
	local function crossPulse()
		if not CONFIG.Crosshair then
			return
		end
		local stroke, ring = newRing(screenFx, UDim2.fromOffset(14, 14), 2.5, CONFIG.CrosshairColorA)
		tween(ring, 0.35, Enum.EasingStyle.Quint, { Size = UDim2.fromOffset(84, 84) })
		tween(stroke, 0.35, Enum.EasingStyle.Quad, { Transparency = 1, Thickness = 0 })
		task.delay(0.4, ring.Destroy, ring)
	end

	local function updateCrosshair(camera: Camera, deltaTime: number, now: number)
		local dt = math.min(deltaTime, 1 / 30)
		local aim = getAimPoint(camera)
		screenFx.Position = UDim2.fromOffset(aim.X, aim.Y)
		crossOuter.Visible = CONFIG.Crosshair == true
		crossInner.Visible = CONFIG.Crosshair == true
		if not CONFIG.Crosshair then
			return
		end

		crossKick *= math.exp(-9 * dt)
		crossTwist *= math.exp(-6 * dt)
		crossFlash *= math.exp(-5 * dt)
		local enemyTarget = if isOverEnemy(camera, aim) then 1 else 0
		enemyBlend += (enemyTarget - enemyBlend) * (1 - math.exp(-16 * dt))

		-- Resortes: los arcos llegan tarde y rebotan, igual que las agujas
		local follow = trailPoint or aim
		trailVelocity += ((aim - follow) * 420 - trailVelocity * 28) * dt
		follow += trailVelocity * dt
		trailPoint = follow
		local targetGap = GAP + math.clamp(moveSpeed / 16, 0, 1.5) * 6 + crossKick * 12 - enemyBlend * 3
		gapVelocity += ((targetGap - gap) * 600 - gapVelocity * 24) * dt
		gap = math.max(3, gap + gapVelocity * dt)

		crossInner.Position = UDim2.fromOffset(aim.X, aim.Y)
		crossOuter.Position = UDim2.fromOffset(follow.X, follow.Y)

		local wave = (math.sin(now * 2) + 1) / 2
		local function tint(blend: number): Color3
			return CONFIG.CrosshairColorA
				:Lerp(CONFIG.CrosshairColorB, blend)
				:Lerp(CONFIG.CrosshairEnemyColor, enemyBlend)
				:Lerp(WHITE, crossFlash)
		end
		local main, accent = tint(wave), tint(1 - wave)

		local open = gap - GAP
		crossSpin = (crossSpin + CONFIG.CrosshairSpin * (1 + enemyBlend * 1.5 + crossKick * 4) * dt) % 3600
		for i, arc in crossArcs do
			local size = arc.diameter + math.sin(now * 3 + i) * 1.5 + open * 1.3 - enemyBlend * 6
			arc.ring.Size = UDim2.fromOffset(size, size)
			arc.stroke.Color = if i == 1 then main else accent
			arc.gradient.Rotation = (crossSpin * arc.speed + crossTwist) % 360
		end

		-- Órbita inclinada: los cometas parecen girar en 3D
		local radius = 36 + open * 0.8 - enemyBlend * 6
		local tilt = now * 0.7
		for c, tail in comets do
			for i, bead in tail do
				local angle = math.rad(crossSpin * 2) + (c - 1) * math.pi - (i - 1) * 0.13
				local x, y = math.cos(angle) * radius, math.sin(angle) * radius * 0.8
				bead.Position = MID + UDim2.fromOffset(
					x * math.cos(tilt) - y * math.sin(tilt),
					x * math.sin(tilt) + y * math.cos(tilt)
				)
				bead.BackgroundColor3 = if i == 1 then WHITE else accent
			end
		end

		crossInner.Rotation = crossTwist
		for _, needle in needles do
			needle.Position = MID + UDim2.fromOffset(0, -(gap + NEEDLE_LENGTH / 2))
			needle.BackgroundColor3 = main
		end
		local dotSize = 5 + math.sin(now * 5) * 0.6 + enemyBlend * 2 + crossFlash * 5
		diamond.Size = UDim2.fromOffset(dotSize, dotSize)
		diamond.Rotation = 45 + crossSpin * 0.5
		diamond.BackgroundColor3 = WHITE:Lerp(CONFIG.CrosshairEnemyColor, enemyBlend)
	end

	local function screenKill(streak: number)
		crossKick = 1.4
		crossTwist = 360
		crossFlash = 1

		-- Estallido en estrella
		for i = 0, 9 do
			local arm = newFrame(screenFx, UDim2.fromScale(1, 1))
			arm.Rotation = i * 36
			local long = i % 2 == 0
			local bar = newFrame(arm, UDim2.fromOffset(3, if long then 20 else 11))
			bar.BackgroundColor3 = if long then CONFIG.KillColor else CONFIG.KillAccent
			bar.BackgroundTransparency = 0
			bar.Position = MID + UDim2.fromOffset(0, -20)
			tween(bar, 0.55, Enum.EasingStyle.Quint, {
				Position = MID + UDim2.fromOffset(0, if long then -74 else -56),
				Size = UDim2.fromOffset(1, 5),
				BackgroundTransparency = 1,
			})
			task.delay(0.6, arm.Destroy, arm)
		end

		for i = 1, 2 do
			local color = if i == 1 then CONFIG.KillColor else CONFIG.KillAccent
			local stroke, ring = newRing(screenFx, UDim2.fromOffset(16, 16), 5, color)
			local size = 90 + i * 45
			tween(ring, 0.45 + i * 0.1, Enum.EasingStyle.Quint, { Size = UDim2.fromOffset(size, size) })
			tween(stroke, 0.45 + i * 0.1, Enum.EasingStyle.Quad, { Transparency = 1, Thickness = 0 })
			task.delay(0.8, ring.Destroy, ring)
		end

		if CONFIG.KillText then
			local label = Instance.new("TextLabel")
			label.AnchorPoint = CENTER
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromOffset(360, 50)
			label.Position = MID + UDim2.fromOffset(0, 80)
			label.Font = Enum.Font.GothamBlack
			label.Text = if streak > 1 then `KILL x{streak}` else "KILL"
			label.TextColor3 = WHITE
			label.TextSize = 52
			label.Parent = screenFx
			local gradient = Instance.new("UIGradient")
			gradient.Color = ColorSequence.new(CONFIG.KillAccent, CONFIG.KillColor)
			gradient.Rotation = 90
			gradient.Parent = label
			local outline = Instance.new("UIStroke")
			outline.Thickness = 2
			outline.Transparency = 0.25
			outline.Parent = label
			tween(label, 0.22, Enum.EasingStyle.Back, { TextSize = 30 })
			tween(label, 0.5, Enum.EasingStyle.Quad, { TextTransparency = 1 }, 0.8)
			tween(outline, 0.5, Enum.EasingStyle.Quad, { Transparency = 1 }, 0.8)
			task.delay(1.4, label.Destroy, label)
		end

		flash.Brightness = 0.12
		flash.Contrast = 0.2
		flash.TintColor = WHITE:Lerp(CONFIG.KillColor, 0.35)
		tween(flash, 0.45, Enum.EasingStyle.Quad, { Brightness = 0, Contrast = 0, TintColor = WHITE })
	end

	---------------------------------------------------------------------
	-- Efecto de kill en el mundo
	---------------------------------------------------------------------
	local function lightning(target: Vector3)
		local steps = 9
		local previous = target + Vector3.new(rng:NextNumber(-6, 6), 55, rng:NextNumber(-6, 6))
		local start = previous
		for i = 1, steps do
			local point = start:Lerp(target, i / steps)
			if i < steps then
				point += Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))
			end
			local length = (point - previous).Magnitude
			for layer = 1, 2 do
				local width = if layer == 1 then 0.25 else 0.7
				local bolt = newNeon("Bolt", Vector3.new(width, width, length), if layer == 1 then WHITE else CONFIG.KillColor)
				bolt.Transparency = if layer == 1 then 0 else 0.6
				bolt.CFrame = CFrame.lookAt((previous + point) / 2, point)
				tween(bolt, 0.4, Enum.EasingStyle.Quad, { Transparency = 1, Size = Vector3.new(0.05, 0.05, length) }, 0.06)
				task.delay(0.5, bolt.Destroy, bolt)
			end
			previous = point
		end
	end

	local function newBurst(parent: Instance, colorA: Color3, colorB: Color3): ParticleEmitter
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = SPARK_TEXTURE
		emitter.Color = ColorSequence.new(colorA, colorB)
		emitter.LightEmission = 1
		emitter.LightInfluence = 0
		emitter.Enabled = false
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-200, 200)
		emitter.Parent = parent
		return emitter
	end

	local function worldKill(position: Vector3, victim: Model?)
		local anchor = newPart("KillAnchor", Vector3.new(2, 3, 2))
		anchor.Position = position

		local explosion = newBurst(anchor, CONFIG.KillAccent, CONFIG.KillColor)
		explosion.Speed = NumberRange.new(14, 34)
		explosion.SpreadAngle = Vector2.new(180, 180)
		explosion.Drag = 4
		explosion.Lifetime = NumberRange.new(0.35, 0.9)
		explosion.Size = NumberSequence.new(1, 0)

		-- "Alma": destellos lentos que suben
		local soul = newBurst(anchor, WHITE, CONFIG.KillColor)
		soul.Speed = NumberRange.new(3, 8)
		soul.SpreadAngle = Vector2.new(12, 12)
		soul.Acceleration = Vector3.new(0, 5, 0)
		soul.Lifetime = NumberRange.new(0.9, 1.7)
		soul.Size = NumberSequence.new(0.7, 0)

		-- Un frame de espera: un emisor recién creado puede ignorar Emit
		task.delay(0.03, function()
			explosion:Emit(math.floor(60 * density))
			soul:Emit(math.floor(28 * density))
		end)

		local killLight = Instance.new("PointLight")
		killLight.Color = CONFIG.KillColor
		killLight.Brightness = 8
		killLight.Range = 22
		killLight.Parent = anchor
		tween(killLight, 0.6, Enum.EasingStyle.Quad, { Brightness = 0 })

		local ball = newNeon("KillBall", Vector3.one, CONFIG.KillColor)
		ball.Shape = Enum.PartType.Ball
		ball.Position = position
		ball.Transparency = 0.35
		tween(ball, 0.45, Enum.EasingStyle.Quint, { Size = Vector3.one * 12, Transparency = 1 })
		task.delay(0.5, ball.Destroy, ball)

		local ground = findGround(position + Vector3.yAxis, victim)
		if ground then
			magicCircle(ground, 18, 1.5, CONFIG.KillColor)
			groundWave(ground, 26, 0.6, 40, CONFIG.KillAccent)
			task.delay(0.12, groundWave, ground, 34, 0.7, 24, CONFIG.KillColor)
		end
		if CONFIG.KillLightning then
			lightning(if ground then ground.Position else position)
		end

		if victim then
			local mark = Instance.new("Highlight")
			mark.Adornee = victim
			mark.FillColor = CONFIG.KillColor
			mark.OutlineColor = CONFIG.KillAccent
			mark.FillTransparency = 0.1
			mark.DepthMode = Enum.HighlightDepthMode.Occluded
			mark.Parent = folder
			tween(mark, 0.8, Enum.EasingStyle.Quad, { FillTransparency = 1, OutlineTransparency = 1 })
			task.delay(0.85, mark.Destroy, mark)
		end
		task.delay(2.2, anchor.Destroy, anchor)
	end

	local killStreak, lastKill = 0, -math.huge

	local function onKill(position: Vector3, victim: Model?)
		if CONFIG.KillEffect ~= true then
			return
		end
		local now = os.clock()
		killStreak = if now - lastKill < CONFIG.ComboWindow then killStreak + 1 else 1
		lastKill = now
		playTin(1 + math.min(killStreak - 1, 6) * 0.08) -- más agudo en cada kill seguida
		worldKill(position, victim)
		screenKill(killStreak)
	end

	---------------------------------------------------------------------
	-- Detección de tus kills
	---------------------------------------------------------------------
	local lastAttack = -math.huge

	local function isAttack(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonR2
	end

	local function getRoot(): BasePart?
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return if root and root:IsA("BasePart") then root else nil
	end

	table.insert(connections, UserInputService.InputBegan:Connect(function(input, processed)
		-- En celular el botón de ataque es parte de la interfaz, por eso Touch cuenta siempre
		if isAttack(input) and (not processed or input.UserInputType == Enum.UserInputType.Touch) then
			lastAttack = os.clock()
			crossKick = math.max(crossKick, 0.7)
			crossPulse()
		elseif not processed and CONFIG.KillEffect and input.KeyCode == CONFIG.TestKey then
			local root = getRoot()
			if root then
				onKill(root.Position + root.CFrame.LookVector * 12, nil)
			end
		end
	end))

	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if isAttack(input) then
			lastAttack = os.clock()
		end
	end))

	local function isAimedAt(position: Vector3): boolean
		local camera = workspace.CurrentCamera
		if not camera then
			return false
		end
		local point = camera:WorldToViewportPoint(position)
		if point.Z <= 0 then
			return false
		end
		local pixelsPerStud = camera.ViewportSize.Y / (2 * math.tan(math.rad(camera.FieldOfView) / 2) * point.Z)
		local radius = math.max(50, pixelsPerStud * 5)
		return (Vector2.new(point.X, point.Y) - getAimPoint(camera)).Magnitude <= radius
	end

	local function isMyKill(humanoid: Humanoid, position: Vector3): boolean
		-- Etiqueta clásica de las armas de Roblox: exacta cuando existe
		local tag = humanoid:FindFirstChild("creator")
		if tag and tag:IsA("ObjectValue") and tag.Value then
			return tag.Value == player
		end
		local root = getRoot()
		if not root or os.clock() - lastAttack > CONFIG.KillWindow then
			return false
		end
		return (root.Position - position).Magnitude <= CONFIG.MeleeRange or isAimedAt(position)
	end

	local tracked: { [Humanoid]: RBXScriptConnection } = {}

	local function track(instance: Instance)
		if not instance:IsA("Humanoid") or tracked[instance] then
			return
		end
		local humanoid = instance :: Humanoid
		local alive = humanoid.Health > 0
		tracked[humanoid] = humanoid.HealthChanged:Connect(function(health)
			local died = alive and health <= 0
			alive = health > 0
			local victim = humanoid.Parent
			if not died or not victim or not victim:IsA("Model") or victim == player.Character then
				return
			end
			local position = victim:GetPivot().Position
			if isMyKill(humanoid, position) then
				onKill(position, victim)
			end
		end)
	end

	local function untrack(instance: Instance)
		if instance:IsA("Humanoid") and tracked[instance] then
			tracked[instance]:Disconnect()
			tracked[instance] = nil
		end
	end

	table.insert(connections, workspace.DescendantAdded:Connect(track))
	table.insert(connections, workspace.DescendantRemoving:Connect(untrack))
	for _, descendant in workspace:GetDescendants() do
		track(descendant)
	end

	---------------------------------------------------------------------
	-- Salto y aterrizaje
	---------------------------------------------------------------------
	local lastGround: CFrame? = nil
	local fallSpeed = 0
	local watched: Humanoid? = nil
	local stateConnection: RBXScriptConnection? = nil

	local function watchState(humanoid: Humanoid?)
		if watched == humanoid then
			return
		end
		watched = humanoid
		motionTrail:Clear() -- evita una línea desde donde moriste hasta donde apareces
		for _, orb in orbs do
			orb.trail:Clear()
		end
		if stateConnection then
			stateConnection:Disconnect()
			stateConnection = nil
		end
		if not humanoid then
			return
		end
		stateConnection = humanoid.StateChanged:Connect(function(_, state)
			local ground = lastGround
			if not ground then
				return
			end
			if state == Enum.HumanoidStateType.Jumping and CONFIG.JumpCircle then
				magicCircle(ground, CONFIG.JumpCircleSize, 1.1, CONFIG.JumpCircleColor)
			elseif state == Enum.HumanoidStateType.Landed and CONFIG.LandingWave then
				-- Mientras más fuerte caes, más grande la onda
				local size = math.clamp(8 + fallSpeed * 0.14, 10, 28)
				groundWave(ground, size, 0.55, 34, CONFIG.AuraColorB)
				streaks:Emit(math.floor(size * density))
				fallSpeed = 0
			end
		end)
	end

	---------------------------------------------------------------------
	-- Bucle
	---------------------------------------------------------------------
	local visible = 0 -- 0 = aura apagada, 1 = encendida
	local lastStep: Vector3? = nil
	local stepDistance = if isMobile then 9 else 6

	table.insert(connections, RunService.RenderStepped:Connect(function(deltaTime: number)
		local dt = math.min(deltaTime, 1 / 20)
		local now = os.clock()
		local camera = workspace.CurrentCamera
		syncCursor()

		if camera then
			updateCrosshair(camera, deltaTime, now)
		end

		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = getRoot()
		local ground: CFrame? = nil
		local alive = false
		local speed = 0

		if character and humanoid and root and humanoid.Health > 0 then
			alive = true
			core.CFrame = root.CFrame
			ground = findGround(root.Position, character)
			local velocity = root.AssemblyLinearVelocity
			speed = Vector2.new(velocity.X, velocity.Z).Magnitude
			fallSpeed = math.max(fallSpeed * math.exp(-4 * dt), -velocity.Y)

			if CONFIG.Footsteps and ground and humanoid.FloorMaterial ~= Enum.Material.Air then
				local from = lastStep or ground.Position
				lastStep = from
				if (ground.Position - from).Magnitude >= stepDistance then
					lastStep = ground.Position
					groundWave(ground, 6, 0.6, 26, CONFIG.AuraColorB)
				end
			end
		end
		lastGround = ground
		moveSpeed = speed
		watchState(if alive then humanoid else nil)

		-- En primera persona se ocultan los efectos que taparían la vista
		local showBody = alive
		if camera and root and (camera.CFrame.Position - root.Position).Magnitude < 3 then
			showBody = false
		end

		local color = getGlowColor(now)
		glow.Adornee = if alive then character else nil
		glow.Enabled = showBody and CONFIG.Glow
		glow.FillColor = color
		sparkles.Enabled = showBody and CONFIG.Sparkles
		sparkles.Color = ColorSequence.new(WHITE, color)
		motionTrail.Enabled = showBody and CONFIG.MotionTrail and speed > 10

		local orbCount = math.clamp(math.floor(CONFIG.Orbs or 0), 0, #orbs)
		for i, orb in orbs do
			local active = i <= orbCount
			local angle = now * 2.6 + i / math.max(1, orbCount) * math.pi * 2
			local height = math.sin(now * 1.7 + i * 2) * 1.6
			orb.part.Position = core.Position + Vector3.new(math.cos(angle) * 3.2, height, math.sin(angle) * 3.2)
			orb.part.Color = color:Lerp(WHITE, 0.4)
			orb.part.Transparency = if showBody and active then 0 else 1
			orb.trail.Enabled = showBody and active
		end

		-- El aura aparece y desaparece suave
		local target = if ground and CONFIG.Aura then 1 else 0
		visible += (target - visible) * (1 - math.exp(-10 * dt))
		if ground then
			auraPart.CFrame = ground
		end
		local auraOn = target == 1
		auraSurface.Enabled = visible > 0.02
		vortex.Enabled = auraOn
		streaks.Enabled = auraOn and showBody
		light.Color = CONFIG.AuraColorB:Lerp(color, 0.4)
		light.Brightness = if CONFIG.Light then visible * 1.5 else 0

		-- Al correr, el aura gira más rápido y se abre un poco
		local energy = math.clamp(speed / 16, 0, 1.5)
		local size = CONFIG.AuraSize * (0.6 + 0.4 * visible) * (1 + math.sin(now * 3) * 0.03 + energy * 0.06)
		auraPart.Size = Vector3.new(size, 0.05, size)
		for i, arc in arcs do
			local turn = arc.speed * CONFIG.AuraSpeed * (1 + energy * 0.8) * dt
			arc.gradient.Rotation = (arc.gradient.Rotation + turn) % 360
			local pulse = arc.base + (math.sin(now * 4 - i * 0.8) + 1) * 0.12
			arc.stroke.Transparency = 1 - (1 - pulse) * visible
		end
	end))

	---------------------------------------------------------------------
	-- Limpieza: al borrar la carpeta AuraFX de workspace se apaga todo
	---------------------------------------------------------------------
	local stopped = false

	local function shutdown()
		if stopped then
			return
		end
		stopped = true
		for _, connection in connections do
			connection:Disconnect()
		end
		for _, connection in tracked do
			connection:Disconnect()
		end
		if stateConnection then
			stateConnection:Disconnect()
		end
		for _, sound in killSounds do
			sound:Destroy()
		end
		bloom:Destroy()
		flash:Destroy()
		screen:Destroy()
		-- Si ya hay una versión nueva corriendo, ella maneja el cursor
		local current = workspace:FindFirstChild("AuraFX")
		if current == nil or current == folder then
			UserInputService.MouseIconEnabled = originalMouseIcon
		end
		if folder.Parent then
			folder:Destroy()
		end
	end

	folder.Destroying:Connect(shutdown)
	return shutdown
end

---Registra Aura FX en el menú y lo enciende/apaga con su módulo.
local function installAuraFX(screenGui)
	local values = AngelHub.values
	local config = setmetatable({}, {
		__index = function(_, key)
			local label = AURA_LABELS[key]
			if label ~= nil then
				local live = values[label]
				if live ~= nil then
					return live
				end
			end
			return AURA_BASE[key]
		end,
	})

	local cleanup = nil
	local function stop()
		if cleanup then
			local ok, failure = pcall(cleanup)
			if not ok then
				warn("[ZenithHub] Aura FX cleanup: " .. tostring(failure))
			end
			cleanup = nil
		end
	end
	local function start()
		stop()
		local ok, result = pcall(startAuraFX, config)
		if not ok then
			warn("[ZenithHub] Aura FX: " .. tostring(result))
			return
		end
		cleanup = result
	end

	local previous = AngelHub.setters["Aura FX"]
	if previous then
		AngelHub.setters["Aura FX"] = function(value)
			previous(value ~= false)
			if values["Aura FX"] == true then
				start()
			else
				stop()
			end
		end
	end

	if values["Aura FX"] == true then
		start()
	end

	screenGui.Destroying:Connect(stop)
	return stop
end

-- ═══════════════════════════════════════════════════════════════════════════
-- Instance Saver - a quiet Dex style dump.
-- The saveinstance library is fetched when the button is pressed and called
-- with a fixed, neutral file name. The dump carries the scripts too (decompiled),
-- so the place name, id and thumbnail are never written, no status panel or debug
-- log is shown, and the hub's own AuraFX folder is ignored so the dump stays
-- clean. The companion button writes nothing but the remote paths and classes.
-- ═══════════════════════════════════════════════════════════════════════════

local SAVEINSTANCE_URL = "https://raw.githubusercontent.com/lollopanta/Cloning/main/saveinstance.luau"
local SAVE_NAME_FALLBACK = "MenuDump"
-- Only cross-client remotes; client local Bindable* objects are skipped.
local SAVE_REMOTE_CLASSES = {
	RemoteEvent = true,
	UnreliableRemoteEvent = true,
	RemoteFunction = true,
}
local SAVE_SCAN_ROOTS = {
	"ReplicatedStorage",
	"ReplicatedFirst",
	"ServerStorage",
	"ServerScriptService",
	"Workspace",
	"Players",
	"SoundService",
	"Chat",
	"TextChatService",
	"StarterGui",
	"StarterPack",
}

---Strip anything that could carry a place name out of the output file name.
local function cleanSaveName(raw)
	local text = tostring(raw or "")
	text = text:gsub("[\r\n\t]", " ")
	text = text:gsub("[^%w_%-%. ]", "")
	text = text:gsub("%s+", " ")
	text = text:gsub("^%s*(.-)%s*$", "%1")
	if text == "" or text == "." or text == ".." then
		return SAVE_NAME_FALLBACK
	end
	if #text > 48 then
		text = text:sub(1, 48)
	end
	return text
end

local function readSetting(name, fallback)
	local value = AngelHub.values[name]
	if value == nil then
		return fallback
	end
	return value
end

---Build the option table handed to the saveinstance library.
---Documented names only (SaveInstance 420 v2). Scripts are decompiled, while
---everything that could show the dump for what it is stays off: no README inside
---the file, no status panel, no debug log, no place name.
local function buildSaveOptions()
	local mode = tostring(readSetting("Save Mode", "optimized"))
	if mode ~= "optimized" and mode ~= "full" then
		mode = "optimized"
	end
	local options = {
		Mode = mode,
		FilePath = cleanSaveName(readSetting("Save Name", SAVE_NAME_FALLBACK)),
		ReadMe = false,
		-- what goes in
		NilInstances = false,
		RemovePlayerCharacters = true,
		IsolateLocalPlayer = false,
		IsolateLocalPlayerCharacter = false,
		IsolatePlayers = false,
		SaveNotCreatable = false,
		-- scripts: sí, el código completo
		Decompile = true,
		DecompilerFallback = false,
		-- output: silencio total
		ShowStatus = false,
		Debug = false,
		AntiIdle = true,
		-- streaming / entorno
		SetStreaming = readSetting("Load Full Map", false) == true,
		StreamingAreaSize = 10000,
		NeutralizeLighting = readSetting("Neutralize Lighting", false) == true,
		SafeMode = readSetting("Disconnect First", false) == true,
		IgnoreList = { "CoreGui", "CorePackages" },
	}
	-- Nuestras propias cosas fuera del dump.
	local fx = workspace:FindFirstChild("AuraFX")
	if fx then
		table.insert(options.IgnoreList, fx)
	end
	local hubGui = ZenithHub.gui or (type(shared) == "table" and shared.AngelHubGui) or nil
	local screen = hubGui and hubGui:FindFirstChild("AuraFX")
	if screen then
		table.insert(options.IgnoreList, screen)
	end
	return options
end
---Walk the read-only roots and collect every remote the client can see.
local function collectRemotes()
	local list, seen = {}, {}
	local function walk(root, path)
		local ok, children = pcall(function()
			return root:GetChildren()
		end)
		if not ok or type(children) ~= "table" then
			return
		end
		for _, child in ipairs(children) do
			if #list >= 4000 then
				return
			end
			local className = tostring(child.ClassName)
			local childPath = path .. "." .. tostring(child.Name)
			if SAVE_REMOTE_CLASSES[className] and not seen[childPath] then
				seen[childPath] = true
				list[#list + 1] = {
					path = childPath,
					class = className,
					name = tostring(child.Name),
				}
			end
			if not child:IsA("BasePart") and not child:IsA("Model") then
				walk(child, childPath)
			end
		end
	end
	for _, serviceName in ipairs(SAVE_SCAN_ROOTS) do
		local service = game:GetService(serviceName)
		if service then
			walk(service, serviceName)
		end
	end
	table.sort(list, function(a, b)
		return a.path < b.path
	end)
	return list
end

local function remotesText(list)
	local lines = {
		"-- remote dump (" .. tostring(#list) .. " entries)",
		"-- class <tab> full path",
	}
	for _, entry in ipairs(list) do
		lines[#lines + 1] = entry.class .. "	" .. entry.path
	end
	return table.concat(lines, "\n")
end

---Silence print/warn while the library runs so nothing leaks to the console.
local function quietly(callback)
	local realPrint, realWarn = print, warn
	local restored = false
	local function restore()
		if restored then
			return
		end
		restored = true
		print = realPrint
		warn = realWarn
	end
	pcall(function()
		print = function() end
		warn = function() end
	end)
	local ok, result = pcall(callback)
	restore()
	return ok, result
end

local function fetchLibrary()
	local ok, source = pcall(function()
		return game:HttpGet(SAVEINSTANCE_URL, true)
	end)
	if not ok or type(source) ~= "string" or #source < 32 then
		return nil, "download failed"
	end
	local loader = nil
	if type(getgenv) == "function" then
		local environment = getgenv()
		if type(environment) == "table" then
			loader = environment.loadstring
		end
	end
	if type(loader) ~= "function" then
		loader = loadstring
	end
	if type(loader) ~= "function" then
		return nil, "loadstring unavailable"
	end
	local chunk, failure = loader(source, "=saveinstance")
	if type(chunk) ~= "function" then
		return nil, tostring(failure)
	end
	local called, library = pcall(chunk)
	if not called then
		return nil, tostring(library)
	end
	if type(library) ~= "function" then
		return nil, "library returned no function"
	end
	return library
end

---Install the instance saver and its toasts. Returns a cleanup callback.
local function installInstanceSaver(screenGui)
	local cleanup = nil

	local function toast(text)
		local ok = pcall(function()
			local holder = Instance.new("Frame")
			holder.Name = "SaverToast"
			holder.AnchorPoint = Vector2.new(1, 1)
			holder.Position = UDim2.new(1, -18, 1, -18)
			holder.Size = UDim2.new(1, -36, 0, 26)
			holder.BackgroundTransparency = 1
			holder.ZIndex = 60
			holder.Parent = screenGui

			local label = Instance.new("TextLabel")
			label.Name = "Label"
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.GothamMedium
			label.Text = tostring(text)
			label.TextSize = 13
			label.TextColor3 = Color3.fromRGB(220, 220, 225)
			label.TextXAlignment = Enum.TextXAlignment.Right
			label.ZIndex = 61
			label.Parent = holder

			task.delay(3, function()
				if holder and holder.Parent then
					holder:Destroy()
				end
			end)
		end)
		return ok
	end

	local function save()
		local options = buildSaveOptions()
		local environment = type(getgenv) == "function" and getgenv() or nil
		if type(environment) == "table" then
			environment.RSOPS_OFF = true
		end
		-- Belt and braces: the opt-out file silences the library's run statistics
		-- for every script that uses it, even when getgenv() is not available.
		if type(writefile) == "function" then
			if type(makefolder) == "function" then
				pcall(makefolder, "rsops")
			end
			pcall(writefile, "rsops/optout.txt", "")
		end
		local library, reason = fetchLibrary()
		if not library then
			toast("Save failed: " .. tostring(reason))
			return false
		end
		local ok, failure = quietly(function()
			return library(options)
		end)
		if not ok then
			toast("Save failed: " .. tostring(failure))
			return false
		end
		toast("Saved " .. tostring(options.FilePath))
		return true
	end

	local function saveRemotes()
		local list = collectRemotes()
		local body = remotesText(list)
		local written = false
		if type(writefile) == "function" then
			written = (pcall(writefile, "MenuDump_Remotes.txt", body))
		end
		if not written and type(setclipboard) == "function" then
			pcall(setclipboard, body)
			toast("Remotes copied: " .. tostring(#list))
			return true
		end
		if written then
			toast("Remotes saved: " .. tostring(#list))
		else
			toast("Remotes: " .. tostring(#list) .. " (no writer)")
		end
		return written
	end

	AngelHub.instanceSaver = {
		options = buildSaveOptions,
		remotes = collectRemotes,
		text = remotesText,
		save = save,
		remotesOnly = saveRemotes,
	}

	cleanup = function()
		if AngelHub.instanceSaver and AngelHub.instanceSaver.save == save then
			AngelHub.instanceSaver = nil
		end
	end

	screenGui.Destroying:Connect(cleanup)
	return cleanup
end

-- ═══════════════════════════════════════════════════════════════════════════
-- Dex Explorer + guardado "solo en vivo".
-- El explorador se abre bajo demanda. El guardado NO hace un dump del mapa
-- (eso ya lo hace el Instance Saver): solo escribe lo que únicamente existe
-- en el cliente y que un dump o un remote spy no pueden reconstruir:
-- CoreGui, PlayerGui / PlayerScripts / Backpack, el personaje local, las
-- instancias sin padre (getnilinstances) y los módulos ya cargados.
-- ═══════════════════════════════════════════════════════════════════════════

local DEX_URL = "https://raw.githubusercontent.com/Concealium/Dex-Explorer/main/DexExplorer.lua"
local DEX_LIVE_FOLDER = "DexLive"
local DEX_LIVE_FILE = "DexLive/live.txt"
local DEX_MAX_DEPTH = 6
local DEX_SECTION_ENTRIES = 800
local DEX_MAX_ENTRIES = 4000
local DEX_TEXT_LIMIT = 80

local function toast(screenGui, text)
	pcall(function()
		local holder = Instance.new("Frame")
		holder.Name = "DexToast"
		holder.AnchorPoint = Vector2.new(1, 1)
		holder.Position = UDim2.new(1, -18, 1, -18)
		holder.Size = UDim2.new(1, -36, 0, 26)
		holder.BackgroundTransparency = 1
		holder.ZIndex = 70
		holder.Parent = screenGui

		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamMedium
		label.Text = tostring(text)
		label.TextSize = 13
		label.TextColor3 = Color3.fromRGB(220, 220, 225)
		label.TextXAlignment = Enum.TextXAlignment.Right
		label.ZIndex = 71
		label.Parent = holder

		task.delay(3, function()
			if holder and holder.Parent then
				holder:Destroy()
			end
		end)
	end)
end

---Short value that tells you something about an instance, when it has one.
local function describe(instance)
	local className = tostring(instance.ClassName)
	if className == "TextLabel" or className == "TextButton" or className == "TextBox" then
		local text = instance.Text
		if type(text) == "string" and text ~= "" then
			return " text=" .. text:sub(1, DEX_TEXT_LIMIT)
		end
	elseif className == "StringValue" or className == "NumberValue" or className == "BoolValue" or className == "IntValue" then
		local value = instance.Value
		if type(value) == "string" or type(value) == "number" or type(value) == "boolean" then
			return " value=" .. tostring(value):sub(1, DEX_TEXT_LIMIT)
		end
	elseif className == "ScreenGui" or className == "BillboardGui" or className == "SurfaceGui" then
		if instance.Enabled == false then
			return " disabled"
		end
	elseif className == "ModuleScript" or className == "LocalScript" or className == "Script" then
		if type(instance.Source) == "string" and instance.Source ~= "" then
			return " source=" .. tostring(#instance.Source) .. "b"
		end
	end
	return ""
end

---Walk one live-only root, keeping the output small on purpose.
local function walkLive(root, label, lines, budget, skip)
	if not root or budget.used >= budget.max then
		return
	end
	local function visit(instance, path, depth)
		if budget.used >= budget.max or depth > DEX_MAX_DEPTH then
			return
		end
		local ok, children = pcall(function()
			return instance:GetChildren()
		end)
		if not ok or type(children) ~= "table" then
			return
		end
		for _, child in ipairs(children) do
			if budget.used >= budget.max then
				return
			end
			if skip and skip[child] then
				continue
			end
			budget.used = budget.used + 1
			local childPath = path .. "." .. tostring(child.Name)
			lines[#lines + 1] = string.rep("  ", depth) .. tostring(child.Name)
				.. " [" .. tostring(child.ClassName) .. "]" .. describe(child)
			visit(child, childPath, depth + 1)
		end
	end
	visit(root, label, 1)
end

---Everything that only the live client can see.
local function collectLive()
	local sections = {}
	local total = { used = 0 }
	-- Nuestras propias ventanas no interesan en el archivo.
	local skip = {}
	local hubGui = ZenithHub.gui or (type(shared) == "table" and shared.AngelHubGui) or nil
	if hubGui then
		skip[hubGui] = true
	end
	local ownFx = workspace:FindFirstChild("AuraFX")
	if ownFx then
		skip[ownFx] = true
	end
	local localPlayerNow = game:GetService("Players").LocalPlayer
	local localPlayerGui = localPlayerNow and localPlayerNow:FindFirstChildOfClass("PlayerGui")
	local fxScreen = localPlayerGui and localPlayerGui:FindFirstChild("AuraFX")
	if fxScreen then
		skip[fxScreen] = true
	end

	local function addSection(title, roots)
		if total.used >= DEX_MAX_ENTRIES then
			return
		end
		local lines = {}
		local budget = { used = 0, max = math.min(DEX_SECTION_ENTRIES, DEX_MAX_ENTRIES - total.used) }
		for _, entry in ipairs(roots) do
			walkLive(entry[2], entry[1], lines, budget, skip)
		end
		total.used = total.used + budget.used
		if #lines > 0 then
			sections[#sections + 1] = { title = title, lines = lines }
		end
	end

	local player = game:GetService("Players").LocalPlayer
	local coreGui = nil
	if type(gethui) == "function" then
		local ok, hidden = pcall(gethui)
		if ok and hidden then
			coreGui = hidden
		end
	end
	if not coreGui then
		coreGui = game:GetService("CoreGui")
	end

	addSection("CoreGui (cliente)", { { "CoreGui", coreGui } })

	if player then
		addSection("Player local (cliente)", {
			{ "Player", player },
		})
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		local playerScripts = player:FindFirstChild("PlayerScripts")
		local backpack = player:FindFirstChildOfClass("Backpack")
		if playerGui then
			addSection("PlayerGui", { { "PlayerGui", playerGui } })
		end
		if playerScripts then
			addSection("PlayerScripts", { { "PlayerScripts", playerScripts } })
		end
		if backpack then
			addSection("Backpack", { { "Backpack", backpack } })
		end
	end

	local camera = workspace.CurrentCamera
	if camera then
		local lines = {}
		local okPosition, position = pcall(function()
			return camera.CFrame.Position
		end)
		if okPosition and type(position) == "table" then
			lines[#lines + 1] = string.format(
				"Camera position (%.1f, %.1f, %.1f)",
				position.X or 0,
				position.Y or 0,
				position.Z or 0
			)
		end
		lines[#lines + 1] = "Camera field of view: " .. tostring(camera.FieldOfView)
		sections[#sections + 1] = { title = "Camera", lines = lines }
	end

	if type(getnilinstances) == "function" then
		local ok, instances = pcall(getnilinstances)
		if ok and type(instances) == "table" then
			local lines = {}
			for _, instance in ipairs(instances) do
				if #lines >= DEX_SECTION_ENTRIES or total.used >= DEX_MAX_ENTRIES then
					break
				end
				total.used = total.used + 1
				local parent = instance.Parent
				lines[#lines + 1] = tostring(instance.Name)
					.. " [" .. tostring(instance.ClassName) .. "]"
					.. " (sin padre)"
					.. (parent and (" parent=" .. tostring(parent.Name)) or "")
			end
			if #lines > 0 then
				sections[#sections + 1] = { title = "Instancias sin padre", lines = lines }
			end
		end
	end

	if type(getloadedmodules) == "function" then
		local ok, modules = pcall(getloadedmodules)
		if ok and type(modules) == "table" then
			local lines = {}
			for _, module in ipairs(modules) do
				if #lines >= DEX_SECTION_ENTRIES or total.used >= DEX_MAX_ENTRIES then
					break
				end
				total.used = total.used + 1
				local okName, name = pcall(function()
					return module.Name
				end)
				lines[#lines + 1] = tostring(okName and name or "?") .. " [ModuleScript cargado]"
			end
			if #lines > 0 then
				sections[#sections + 1] = { title = "Módulos cargados (no están en el árbol)", lines = lines }
			end
		end
	end

	return sections
end

local function liveText(sections)
	local stamp = "sin fecha"
	local okDate, date = pcall(function()
		return os.date("!%Y-%m-%d %H:%M:%SZ")
	end)
	if okDate and type(date) == "string" then
		stamp = date
	end
	local lines = {
		"-- datos que solo existen en vivo (CoreGui, PlayerGui, PlayerScripts, nil, módulos)",
		"-- generado " .. stamp,
	}
	local total = 0
	for _, section in ipairs(sections) do
		total = total + #section.lines
	end
	lines[#lines + 1] = "-- " .. tostring(#sections) .. " secciones, " .. tostring(total) .. " entradas"
	for _, section in ipairs(sections) do
		lines[#lines + 1] = ""
		lines[#lines + 1] = "## " .. section.title
		for _, line in ipairs(section.lines) do
			lines[#lines + 1] = line
		end
	end
	return table.concat(lines, "\n")
end

local function writeLive()
	if type(writefile) ~= "function" then
		return false
	end
	local sections = collectLive()
	local body = liveText(sections)
	if type(makefolder) == "function" then
		pcall(makefolder, DEX_LIVE_FOLDER)
	end
	local ok = pcall(writefile, DEX_LIVE_FILE, body)
	return ok, #body
end

---Open Dex itself (fetched on demand so nothing extra loads at boot).
local function openDex()
	local ok, source = pcall(function()
		return game:HttpGet(DEX_URL, true)
	end)
	if not ok or type(source) ~= "string" or #source < 64 then
		return false, "no se pudo descargar Dex"
	end
	local loader = nil
	if type(getgenv) == "function" then
		local environment = getgenv()
		if type(environment) == "table" then
			loader = environment.loadstring
		end
	end
	if type(loader) ~= "function" then
		loader = loadstring
	end
	if type(loader) ~= "function" then
		return false, "loadstring no disponible"
	end
	local chunk, failure = loader(source, "=DexExplorer")
	if type(chunk) ~= "function" then
		return false, tostring(failure)
	end
	local task_ = task
	task_.spawn(function()
		local run, reason = pcall(chunk)
		if not run then
			warn("[ZenithHub] Dex: " .. tostring(reason))
		end
	end)
	return true
end

local function installDexExplorer(screenGui)
	local values = AngelHub.values
	local running = 0
	local lastBody = nil
	local stopped = false

	local function save(quiet)
		local sections = collectLive()
		local body = liveText(sections)
		if body == lastBody then
			if not quiet then
				toast(screenGui, "Sin cambios en vivo")
			end
			return false
		end
		lastBody = body
		if type(writefile) ~= "function" then
			if not quiet then
				toast(screenGui, "Dex live: sin writefile")
			end
			return false
		end
		if type(makefolder) == "function" then
			pcall(makefolder, DEX_LIVE_FOLDER)
		end
		local ok = pcall(writefile, DEX_LIVE_FILE, body)
		if not quiet then
			toast(screenGui, ok and ("Live guardado (" .. tostring(#body) .. "b)") or "Live falló")
		end
		return ok
	end

	AngelHub.dexExplorer = {
		open = function()
			local ok, reason = openDex()
			toast(screenGui, ok and "Dex abierto" or ("Dex: " .. tostring(reason)))
			return ok, reason
		end,
		collect = collectLive,
		text = liveText,
		save = function()
			return save(false)
		end,
		write = writeLive,
	}

	local heartbeat = game:GetService("RunService").Heartbeat:Connect(function(delta)
		if stopped then
			return
		end
		if values["Live Save"] ~= true then
			running = 0
			return
		end
		running = (running or 0) + (tonumber(delta) or 0)
		local interval = math.clamp(tonumber(values["Live Save Seconds"]) or 20, 5, 300)
		if running >= interval then
			running = 0
			pcall(save, true)
		end
	end)

	local cleanup = function()
		stopped = true
		pcall(function()
			heartbeat:Disconnect()
		end)
	end

	screenGui.Destroying:Connect(cleanup)
	return cleanup
end

local function installLocalPresentation(screenGui)
    local environment=getgenv()
    local previous=environment.ZenithClientVisuals
    if type(previous)=="table" and type(previous.cleanup)=="function" then pcall(previous.cleanup) end
    local cleanups,setters={},{}
    local names={"Radio ID","Dropped Gun Notifier","Infinite Jump"}
    for _, name in ipairs(names) do setters[name]={original=AngelHub.setters[name]} end
    local stopped=false
    local controller={}
    function controller.cleanup()
        if stopped then return end
        stopped=true
        for i=#cleanups,1,-1 do pcall(cleanups[i]) end
        table.clear(cleanups)
        for name,record in pairs(setters) do
            if AngelHub.setters[name]==record.installed then AngelHub.setters[name]=record.original end
        end
        if environment.ZenithClientVisuals==controller then environment.ZenithClientVisuals=nil end
    end
    environment.ZenithClientVisuals=controller
    screenGui.Destroying:Connect(controller.cleanup)
    for _, entry in ipairs({
        {"Dropped gun notifier",installDroppedGunNotifier},{"Radio",installLocalRadio},
        {"Infinite Jump",installNaturalInfiniteJump},
    }) do
        local ok,cleanup=pcall(entry[2],screenGui)
        if ok then table.insert(cleanups,cleanup) else warn("[ZenithHub] "..entry[1]..": "..tostring(cleanup)) end
    end
    for name,record in pairs(setters) do record.installed=AngelHub.setters[name] end
end


---Run a callback safely and return its result, or nil when it fails.
local function attempt(callback, ...)
	local success, result = pcall(callback, ...)
	return success and result or nil
end

---Get the path of a config file.
local function getConfigPath(name)
	return CONFIG_FOLDER .. "/" .. name .. ".json"
end

---Get the autoload file of a kind.
local function getAutoloadPath(kind)
	if kind == "place" then
		return "ZenithHub/autoload_place_" .. game.PlaceId .. ".txt"
	end

	if kind == "game" then
		return "ZenithHub/autoload_game_" .. game.GameId .. ".txt"
	end

	return "ZenithHub/autoload_global.txt"
end

---Read the config name saved for an autoload kind.
local function readAutoload(kind)
	return attempt(function()
		local path = getAutoloadPath(kind)
		return isfile(path) and readfile(path) or nil
	end)
end

---Get the saved config names.
---@return table
local function getConfigNames()
	local names = {}

	for _, path in ipairs(attempt(listfiles, CONFIG_FOLDER) or {}) do
		local name = path:match("([^/\\]+)%.json$")

		if name then
			table.insert(names, name)
		end
	end

	table.sort(names)
	return names
end

---Update the autoload status labels.
local function updateAutoloadLabels()
	local labels = ZenithHub.configUi

	if not labels.place then
		return
	end

	labels.place.Text = "Place autoload (" .. game.PlaceId .. "): " .. (readAutoload("place") or "none")
	labels.game.Text = "Game autoload (" .. game.GameId .. "): " .. (readAutoload("game") or "none")
	labels.global.Text = "Global autoload: " .. (readAutoload("global") or "none")
end

---Reload the config list.
---@param selected string?
local function refreshList(selected)
	local list = ZenithHub.configUi.list

	if not list then
		return
	end

	list.setOptions(getConfigNames())
	list.set(selected or (table.find(list.options, list.value) and list.value) or "...")
end

---Get the config selected in the list.
---@return string?
local function getSelected()
	local list = ZenithHub.configUi.list
	return list and table.find(list.options, list.value) and list.value or nil
end

---Encode every saved setting (Color3 is stored as a tagged table).
local function encodeValues()
	local data = {}

	for name, value in pairs(AngelHub.values) do
		if AngelHub.unsaved[name] then
			continue
		end

		if typeof(value) == "Color3" then
			data[name] = {
				R = math.floor(value.R * 255 + 0.5),
				G = math.floor(value.G * 255 + 0.5),
				B = math.floor(value.B * 255 + 0.5),
				__color = true,
			}
		elseif type(value) == "boolean" or type(value) == "number" or type(value) == "string" then
			data[name] = value
		end
	end

	return httpService:JSONEncode(data)
end

---Apply decoded settings through the setters.
---@param data table
---@param safe boolean? Turn the risky modules off.
local function applyConfig(data, safe)
	if data["WallCheck"] == nil then
		data["WallCheck"] = data["Aimbot WallCheck"]
	end

	if data["Macro"] == nil then
		data["Macro"] = data["Aimbot Macro"]
	end

	local legacyAim = {
		Bullet = "Normal",
		["Normal(Bullet)"] = "Normal",
		Experimental = "Normal",
		CFrame = "Instakill",
		["Silent AIM"] = "Instakill",
		["Silent(CFrame)"] = "Instakill",
		["Silent(Cframe)"] = "Instakill",
	}

	data["Aim Method"] = legacyAim[data["Aim Method"]] or data["Aim Method"]
	data["Shoot Mode"] = legacyAim[data["Shoot Mode"]] or data["Shoot Mode"]

	if safe then
		for _, name in ipairs(UNSAFE_AUTOLOAD) do
			data[name] = false
		end
	end

	for name, value in pairs(data) do
		local setter = AngelHub.setters[name]

		if not setter or AngelHub.unsaved[name] then
			continue
		end

		if type(value) == "table" and value.__color then
			value = Color3.fromRGB(value.R, value.G, value.B)
		end

		pcall(setter, value)
	end
end

---Save every setting into a config file.
local function saveConfig(name)
	return pcall(function()
		writefile(getConfigPath(name), encodeValues())
	end)
end

---Load a config file and apply it.
local function loadConfig(name, safe)
	return pcall(function()
		applyConfig(httpService:JSONDecode(readfile(getConfigPath(name))), safe)
	end)
end

---Reset every setting to its default.
local function resetSettings()
	for name, value in pairs(AngelHub.defaults) do
		local setter = AngelHub.setters[name]

		if setter then
			pcall(setter, value)
		end
	end

	setStatus("Settings reset.")
end

---Show a message on a button for a moment.
local function flash(button, message, original)
	button.Text = message

	task.delay(1, function()
		if button.Parent then
			button.Text = original
		end
	end)
end

---Get the cleaned name typed in the name box.
local function getTypedName()
	local text = ZenithHub.configUi.name.Text:gsub("[^%w _%-]", "")
	return text:match("^%s*(.-)%s*$")
end

function ZenithHub.actions.create(button, original)
	local name = getTypedName()

	if name == "" then
		return flash(button, "Enter a name", original)
	end

	if attempt(isfile, getConfigPath(name)) then
		return flash(button, "Already exists", original)
	end

	local success = saveConfig(name)
	refreshList(success and name or nil)
	flash(button, success and "Created" or "Failed", original)
end

function ZenithHub.actions.load(button, original)
	local name = getSelected()

	if not name then
		return flash(button, "Select a config", original)
	end

	flash(button, (loadConfig(name, false)) and "Loaded" or "Failed", original)
end

function ZenithHub.actions.overwrite(button, original)
	local name = getSelected()

	if not name then
		return flash(button, "Select a config", original)
	end

	flash(button, (saveConfig(name)) and "Overwritten" or "Failed", original)
end

function ZenithHub.actions.delete(button, original)
	local name = getSelected()

	if not name then
		return flash(button, "Select a config", original)
	end

	local success = pcall(delfile, getConfigPath(name))
	refreshList()
	flash(button, success and "Deleted" or "Failed", original)
end

function ZenithHub.actions.refresh(button, original)
	refreshList()
	updateAutoloadLabels()
	flash(button, "Refreshed", original)
end

function ZenithHub.actions.unload()
	ZenithHub.detach()
end

---Create an action that saves the selected config as autoload.
local function createAutoloadAction(kind)
	return function(button, original)
		local name = getSelected()

		if not name then
			return flash(button, "Select a config", original)
		end

		local success = pcall(writefile, getAutoloadPath(kind), name)
		updateAutoloadLabels()
		flash(button, success and "Saved" or "Failed", original)
	end
end

ZenithHub.actions.autoloadPlace = createAutoloadAction("place")
ZenithHub.actions.autoloadGame = createAutoloadAction("game")
ZenithHub.actions.autoloadGlobal = createAutoloadAction("global")

---Prepare the config folders, the list and the autoload configs.
function ZenithHub.setupConfigs()
	pcall(function()
		for _, folder in ipairs({ "ZenithHub", CONFIG_FOLDER }) do
			if not isfolder(folder) then
				makefolder(folder)
			end
		end
	end)

	refreshList()
	updateAutoloadLabels()

	for _, kind in ipairs({ "global", "game", "place" }) do
		local name = readAutoload(kind)

		if name then
			loadConfig(name, true)
		end
	end
end

---Connect a signal that is cleaned up on detach.
function ZenithHub.connect(signal, callback)
	table.insert(ZenithHub.connections, signal:Connect(callback))
end

---Destroy the interface and disconnect everything.
function ZenithHub.detach()
	for _, connection in ipairs(ZenithHub.connections) do
		connection:Disconnect()
	end

	table.clear(ZenithHub.connections)

	if ZenithHub.gui then
		ZenithHub.gui:Destroy()
		ZenithHub.gui = nil
	end

	if shared.ZenithHub == ZenithHub then
		shared.ZenithHub = nil
	end
end

---Build every tab with the Source controls.
---@param searchBox TextBox
local function buildMenu(searchBox)
	-- Main tab.
	local mainLeft = createColumn(AngelHub.pages.Main, "left")
	local mainRight = createColumn(AngelHub.pages.Main, "right")

	-- Target Player only shows when Aimbot Target is Custom.
	local targetPlayerHolder

	local function updateTargetVisibility()
		if not targetPlayerHolder then
			return
		end

		local hidden = AngelHub.values["Aimbot Target"] ~= "Custom"
		targetPlayerHolder:SetAttribute("GroupHidden", hidden)
		targetPlayerHolder.Visible = not hidden
	end

	addSection(mainLeft, "Gun Aimbot")
	addModule(mainLeft, "Gun Aimbot", nil, false)
	addCycle(mainLeft, "Aim Method", { "Normal", "Instakill" })
	addCycle(mainLeft, "Aimbot Target", { "Murder", "Custom" }, updateTargetVisibility)
	targetPlayerHolder = addText(mainLeft, "Target Player", "Player name")
	updateTargetVisibility()
	addKeybind(mainLeft, "Aimbot Keybind", "MouseButton2")
	addToggle(mainLeft, "WallCheck", nil, true)
	addToggle(mainLeft, "Macro", nil, false)

	addSection(mainLeft, "Auto Shoot")
	addModule(mainLeft, "Auto Shoot", nil, false)
	addCycle(mainLeft, "Shoot Mode", { "Normal", "Instakill" })
	addToggle(mainLeft, "Shoot WallCheck", nil, true)
	addToggle(mainLeft, "Shoot Proximity", nil, false)
	local proximityHolder = addSlider(mainLeft, "Shoot Proximity Aura", 5, 150, 30, 0)
	local proximitySetter = AngelHub.setters["Shoot Proximity"]
	AngelHub.setters["Shoot Proximity"] = function(value)
		proximitySetter(value)
		local hidden = AngelHub.values["Shoot Proximity"] ~= true
		proximityHolder:SetAttribute("GroupHidden", hidden)
		local query = string.lower(searchBox.Text or "")
		proximityHolder.Visible = not hidden and (query == "" or string.find(string.lower(proximityHolder.Name), query, 1, true) ~= nil)
	end
	AngelHub.setters["Shoot Proximity"](false)

	addSection(mainLeft, "Gun Aura")
	addModule(mainLeft, "Gun Aura", nil, false)
	addSlider(mainLeft, "Gun Aura Studs", 5, 250, 50, 0)
	addToggle(mainLeft, "Gun Aura Show Hitbox", nil, false)

	addSection(mainRight, "Knife Stab")
	addModule(mainRight, "Knife Aura", nil, false)
	addSlider(mainRight, "Knife Aura Range", 7, 30, 15, 0)
	addToggle(mainRight, "Knife Hold Mouse", nil, false)
	addButton(mainRight, "Kill All")
	addList(mainRight, "Kill Player", {}, 70)
	addButton(mainRight, "Kill Selected")

	addSection(mainRight, "Knife Throw")
	addModule(mainRight, "Knife Throw", nil, false)
	addToggle(mainRight, "Throw WallCheck", nil, true)
	addModule(mainRight, "Auto Knife Throw", nil, false)
	addSlider(mainRight, "Throw Delay", 0, 10, 1, 1)
	addToggle(mainRight, "Knife Tracer", nil, false)

	addSection(mainRight, "Fling")
	addButton(mainRight, "Fling Murderer")
	addButton(mainRight, "Fling Sheriff")
	addButton(mainRight, "Fling All Innocents")
	addList(mainRight, "Fling Target", {}, 70)
	addButton(mainRight, "Fling")
	addModule(mainRight, "Auto Fling Selected Target", nil, false)
	addSlider(mainRight, "Fling Retries", 0, 1, 0, 0)

	addSection(mainRight, "Anti Fling")
	addModule(mainRight, "Anti Fling", nil, false)
	addToggle(mainRight, "Player Shield", nil, true)
	addToggle(mainRight, "Impact Shield", nil, true)

	-- Extra tab.
	local extraLeft = createColumn(AngelHub.pages.Extra, "left")
	local extraRight = createColumn(AngelHub.pages.Extra, "right")

	addSection(extraLeft, "Auto Farm")
	addCounter(extraLeft, "Coins Collected", 0)
	addCounter(extraLeft, "Farm Time", 0)
	addModule(extraLeft, "Auto Farm", nil, false)
	addSlider(extraLeft, "Farm Speed", 1, 28, 16, 0)
	addNote(extraLeft, "Most stable speed: 24")
	addToggle(extraLeft, "Stay Under When Round Starts", nil, false)

	beginGroup(extraLeft, "Farm Settings", false)
	addToggle(extraLeft, "Farm Safe Zone", nil, false)
	addToggle(extraLeft, "Reset When Full Coin Bag", nil, false)
	addToggle(extraLeft, "Fling Murder After Full Bag", nil, false)
	addToggle(extraLeft, "Fling Sheriff After Full Bag", nil, false)
	addToggle(extraLeft, "Auto Grab Gun And Shoot", nil, false)
	addToggle(extraLeft, "Auto Kill All When Full Bag", nil, false)
	endGroup()

	addSection(extraLeft, "Auto Win")
	addCounter(extraLeft, "Sheriff Wins", 0)
	addCounter(extraLeft, "Murder Wins", 0)
	addCounter(extraLeft, "Innocent Wins", 0)
	addCounter(extraLeft, "Win Time", 0)
	addModule(extraLeft, "Auto Win", nil, false)

	beginGroup(extraLeft, "Auto Win Settings", false)
	addModule(extraLeft, "Insta Kill As Murder", nil, false)
	addModule(extraLeft, "Insta Kill As Sheriff", nil, false)
	addModule(extraLeft, "Fling Sheriff And Get Gun", nil, false)
	addModule(extraLeft, "Fling Murder If Dead", nil, false)
	endGroup()

	addSection(extraLeft, "Auto Vote")
	addModule(extraLeft, "Auto Vote", nil, false)
	addCycle(extraLeft, "Select Map", { "Waiting for maps" })

	addSection(extraLeft, "Auto Unbox")
	addModule(extraLeft, "Auto Unbox", nil, false)
	addCycle(extraLeft, "Box To Open", { "Waiting for boxes" })
	addCycle(extraLeft, "Pay With", { "Auto" })
	addCycle(extraLeft, "Reveal Animation", { "Off", "On" })
	addSlider(extraLeft, "Unbox Delay", 0.8, 5, 1.5, 1)
	addSlider(extraLeft, "Max Boxes Per Run", 1, 50, 10, 0)
	addButton(extraLeft, "Report Boxes And Coin")

	addSection(extraLeft, "Blurt Roles")
	addButton(extraLeft, "Blurt Roles")

	addSection(extraLeft, "Coins Aura")
	addModule(extraLeft, "Coins Aura", nil, false)

	addSection(extraLeft, "Emotes")
	addCycle(extraLeft, "Select Emote", { "Sit", "Ninja Rest", "Zen", "Dab", "Floss", "Zombie", "Headless" })
	addButton(extraLeft, "Play Emote")
	addButton(extraLeft, "Get All Emotes")

	addSection(extraLeft, "Disguise")
	addModule(extraLeft, "Disguise", nil, false)
	local disguiseUserIdHolder = addText(extraLeft, "UserID", "UserID or username", "78492")
	AngelHub.disguiseUserIdBox = disguiseUserIdHolder and disguiseUserIdHolder:FindFirstChildOfClass("TextBox")

	addSection(extraRight, "Fly")
	addModule(extraRight, "Enable Fly", nil, false)
	addCycle(extraRight, "Fly Method", { "Velocity", "CFrame" })
	addCycle(extraRight, "Fly Float", { "Velocity", "Platform", "Hover" })
	addSlider(extraRight, "Fly Horizontal Speed", 1, 250, 173, 0)
	addSlider(extraRight, "Fly Vertical Speed", 1, 250, 60, 0)
	addSlider(extraRight, "Fly Response Multiplier", 0.5, 2, 1, 2)
	addSlider(extraRight, "Fly Burst Interval", 0, 1, 0.2, 2)
	addToggle(extraRight, "Fly Wall Check", nil, true)
	addToggle(extraRight, "Fly Face Camera", nil, false)
	addKeybind(extraRight, "Fly Up Key", "Space")
	addKeybind(extraRight, "Fly Down Key", "LeftControl")

	addSection(extraRight, "Speed Settings")
	addModule(extraRight, "Enable Speed", nil, false)
	addCycle(extraRight, "Speed Mode", { "Velocity", "CFrame", "WalkSpeed" })
	addSlider(extraRight, "Speed Value", 1, 250, 54, 0)
	addSlider(extraRight, "Speed Response", 0.2, 2, 1, 2)
	addSlider(extraRight, "Speed Braking", 0, 1, 0.2, 2)
	addToggle(extraRight, "Speed Keep Vertical", nil, true)
	addToggle(extraRight, "Speed Wall Check", nil, true)
	addSlider(extraRight, "Speed Burst Delay", 0, 1, 0.1, 2)
	addToggle(extraRight, "Speed Auto Jump", nil, false)

	addSection(extraRight, "MM2 Sprint Tail")
	addKeybind(extraRight, "Sprint Key", "LeftControl")

	addSection(extraRight, "Radio")
	local radioIdHolder = addText(extraRight, "Radio ID", "Roblox audio ID", "")
	AngelHub.radioIdBox = radioIdHolder:FindFirstChildOfClass("TextBox")

	addSection(extraRight, "Jump Settings")
	addModule(extraRight, "Custom Jump Power", nil, false)
	addSlider(extraRight, "Jump Power", 1, 250, 50, 0)
	addButton(extraRight, "High Jump")
	addSlider(extraRight, "High Jump Velocity", 1, 250, 100, 0)
	addToggle(extraRight, "Jump Auto Jump", nil, false)
	addButton(extraRight, "Long Jump")
	addCycle(extraRight, "Long Jump Mode", { "Velocity", "Impulse", "CFrame" })
	addSlider(extraRight, "Long Jump Speed", 1, 250, 80, 0)

	addSection(extraRight, "Infinite Jump")
	addModule(extraRight, "Infinite Jump", nil, false)
	addCycle(extraRight, "Infinite Jump Mode", { "Normal", "Rise" })
	addSlider(extraRight, "Infinite Jump Power", 1, 250, 50, 0)
	addSlider(extraRight, "Infinite Jump Interval", 0.05, 0.6, 0.1, 2)

	addSection(extraRight, "Gravity")
	addModule(extraRight, "Enable Gravity", nil, false)
	addCycle(extraRight, "Gravity Method", { "Workspace", "Force" })
	addSlider(extraRight, "Gravity Value", -500, 500, math.clamp(workspace.Gravity, -500, 500), 1)
	addButton(extraRight, "Reset Gravity", function() if AngelHub.resetGravity then AngelHub.resetGravity() end end)

	addSection(extraRight, "MM2 Teleport")
	addButton(extraRight, "Teleport To Map")
	addButton(extraRight, "Teleport To Lobby")
	addText(extraRight, "Teleport Player Name", "Player name")
	addButton(extraRight, "Teleport To Player")
	addButton(extraRight, "Get Gun")
	addKeybind(extraRight, "Get Gun Key", "G")
	local autoPickupHolder=addModule(extraRight, "Auto Get Gun", nil, false)
    autoPickupHolder.Name="Auto Pickup Gun" -- Keep the legacy config key while making search match the visible label.
	addKeybind(extraRight, "Auto Pickup Gun Key", "H")

	addSection(extraRight, "Movement Toggles")
	addModule(extraRight, "Noclip", nil, false)
	addModule(extraRight, "Air Swim", nil, false)
	addModule(extraRight, "Air Walk", nil, false)
	addModule(extraRight, "Walk Fling", nil, false)

	addSection(extraRight, "Instance Saver")
	addCycle(extraRight, "Save Mode", { "optimized", "full" })
	addText(extraRight, "Save Name", "MenuDump", "MenuDump")
	addToggle(extraRight, "Load Full Map", nil, false)
	addToggle(extraRight, "Neutralize Lighting", nil, false)
	addToggle(extraRight, "Disconnect First", nil, false)
	addButton(extraRight, "Save Instance", function()
		if AngelHub.instanceSaver then AngelHub.instanceSaver.save() end
	end)
	addButton(extraRight, "Save Remotes List", function()
		if AngelHub.instanceSaver then AngelHub.instanceSaver.remotesOnly() end
	end)
	addNote(extraRight, "Silent save: no scripts, no place name, no status, no log")

	addSection(extraRight, "Dex Explorer")
	addButton(extraRight, "Open Dex Explorer", function()
		if AngelHub.dexExplorer then AngelHub.dexExplorer.open() end
	end)
	addButton(extraRight, "Save Live Data", function()
		if AngelHub.dexExplorer then AngelHub.dexExplorer.save() end
	end)
	addToggle(extraRight, "Live Save", nil, false)
	addSlider(extraRight, "Live Save Seconds", 5, 300, 20, 0)
	addNote(extraRight, "Solo lo que no se puede dumpear: CoreGui, PlayerGui, PlayerScripts, nil, módulos")

	-- Visuals tab.
	local visualsLeft = createColumn(AngelHub.pages.Visuals, "left")
	local visualsRight = createColumn(AngelHub.pages.Visuals, "right")

	addSection(visualsLeft, "Player ESP")
	addModule(visualsLeft, "Player ESP", nil, false)
	addCycle(visualsLeft, "ESP Boxes", { "Corner", "Brackets", "Full", "3D", "Diamond", "Circle", "Off" })
	addSlider(visualsLeft, "Box Thickness", 1, 5, 1, 0)
	addToggle(visualsLeft, "Box Outline", nil, true)
	addToggle(visualsLeft, "Filled Box", nil, false)
	addSlider(visualsLeft, "Fill Transparency", 0, 1, .75, 2)
	addToggle(visualsLeft, "Skeleton", nil, false)
	addCycle(visualsLeft, "Tracers", { "Off", "Bottom", "Centre", "Cursor" })
	addToggle(visualsLeft, "ESP Visibility Check", nil, false)

	addSection(visualsLeft, "Chams")
	addModule(visualsLeft, "Chams", nil, false)
	addSlider(visualsLeft, "Chams Fill Transparency", 0, 1, 0.5, 2)
	addSlider(visualsLeft, "Chams Outline Transparency", 0, 1, 0, 2)
	addToggle(visualsLeft, "Chams Through Walls", nil, true)
	addToggle(visualsLeft, "Chams Show Perk", nil, false)

	addSection(visualsLeft, "Nametags")
	addModule(visualsLeft, "Nametags", nil, false)
	addToggle(visualsLeft, "Display Name", nil, true)
	addToggle(visualsLeft, "Account Name", nil, false)
	addToggle(visualsLeft, "Nametag Distance", nil, true)
	addToggle(visualsLeft, "Show Role", nil, false)
	addSlider(visualsLeft, "Nametag Text Size", 10, 24, 14, 0)
	addToggle(visualsLeft, "Nametag Through Walls", nil, false)

	addSection(visualsLeft, "HP")
	addModule(visualsLeft, "HP Players", nil, false)
	addToggle(visualsLeft, "HP Health Text", nil, false)
	addToggle(visualsLeft, "HP Through Walls", nil, true)
	addToggle(visualsLeft, "Self HP", nil, false)
	addCycle(visualsLeft, "Self HP Position", { "Center", "Bottom" })
	addSlider(visualsLeft, "Self HP Scale", 0.8, 1.6, 1, 2)

	addSection(visualsLeft, "Role Colours")
	addToggle(visualsLeft, "Role Colours", nil, true)
	addColor(visualsLeft, "Murderer Colour", Color3.fromRGB(255, 70, 70))
	addColor(visualsLeft, "Sheriff Colour", Color3.fromRGB(70, 160, 255))
	addColor(visualsLeft, "Hero Colour", Color3.fromRGB(255, 210, 70))
	addColor(visualsLeft, "Innocent Colour", Color3.fromRGB(70, 255, 120))
	addColor(visualsLeft, "Dead Colour", Color3.fromRGB(120, 120, 124))
	addToggle(visualsLeft, "Murderer ESP", nil, true)
	addToggle(visualsLeft, "Sheriff ESP", nil, true)
	addToggle(visualsLeft, "Hero ESP", nil, false)
	addToggle(visualsLeft, "Innocent ESP", nil, false)
	addToggle(visualsLeft, "Dead ESP", nil, false)

	addSection(visualsLeft, "Coin ESP")
	addModule(visualsLeft, "Coin ESP", nil, false)
	addCycle(visualsLeft, "Coin In Use", { "Auto (Server)", "Coin", "Candy", "SnowToken", "BeachBall", "Egg", "Heart", "All" })
	addColor(visualsLeft, "Coin Colour", Color3.fromRGB(255, 210, 70))
	addSlider(visualsLeft, "Coin Transparency", 0, 1, 0, 2)

	addSection(visualsLeft, "Improve FPS")
	addToggle(visualsLeft, "Remove Textures", nil, false)
	addToggle(visualsLeft, "Disable Particles", nil, false)
	addToggle(visualsLeft, "Disable Shadows", nil, false)
	addToggle(visualsLeft, "Simple Materials", nil, false)
	addToggle(visualsLeft, "Lowest Render Quality", nil, false)
	addToggle(visualsLeft, "Low Detail Meshes", nil, false)
	addToggle(visualsLeft, "Hide Distant Scenery", nil, false)
	addToggle(visualsLeft, "Simplify Terrain", nil, false)
	addToggle(visualsLeft, "Disable Post Effects", nil, false)
	addToggle(visualsLeft, "Simple Lighting", nil, false)
	addToggle(visualsLeft, "Disable Local Lights", nil, false)
	addToggle(visualsLeft, "Simplify Game UI", nil, false)
	addToggle(visualsLeft, "Hide World UI", nil, false)
	addToggle(visualsLeft, "Hide Game UI", nil, false)
	addToggle(visualsLeft, "Hide Roblox Panels", nil, false)

	-- MM2 only item ESP.
	addSection(visualsRight, "Item ESP")
	addModule(visualsRight, "Gun ESP", nil, true)
	local notifyGunDropRow = addModule(visualsRight, "Dropped Gun Notifier", nil, false)
	local function refreshNotifyGunDrop()
		local gunEspOn = AngelHub.values["Gun ESP"] == true
		notifyGunDropRow:SetAttribute("ForceHidden", not gunEspOn)
		notifyGunDropRow.Visible = gunEspOn
		if not gunEspOn and AngelHub.values["Dropped Gun Notifier"] then
			AngelHub.setters["Dropped Gun Notifier"](false)
		end
	end
	local previousGunEspSetter = AngelHub.setters["Gun ESP"]
	AngelHub.setters["Gun ESP"] = function(value)
		previousGunEspSetter(value)
		refreshNotifyGunDrop()
	end
	refreshNotifyGunDrop()
	addModule(visualsRight, "Trap ESP", nil, false)
	addToggle(visualsRight, "Item Show Distance", nil, true)
	addToggle(visualsRight, "Item Outline", nil, true)
	addSlider(visualsRight, "Item Text Size", 8, 22, 13, 0)

	addSection(visualsRight, "X-Ray")
	addModule(visualsRight, "X-Ray", nil, false)
	addSlider(visualsRight, "XRay Transparency", 0, 1, 0.5, 2)

	addSection(visualsRight, "Fullbright")
	addModule(visualsRight, "Fullbright", nil, false)
	addSlider(visualsRight, "Fullbright Brightness", 0, 2, 1, 2)
	addModule(visualsRight, "Time Changer", nil, false)
	addSlider(visualsRight, "Time Value", 0, 24, 14, 1)
	addModule(visualsRight, "Fast Time", nil, false)

	addSection(visualsRight, "FOV")
	addModule(visualsRight, "Custom FOV", nil, false)
	addSlider(visualsRight, "FOV Value", 20, 120, 70, 0)

	addSection(visualsRight, "Zoom")
	addModule(visualsRight, "Custom Zoom", nil, false)
	addSlider(visualsRight, "Zoom Max Distance", 25, 2000, 400, 0)
	addSlider(visualsRight, "Zoom Min Distance", 0.5, 50, 0.5, 1)
	addToggle(visualsRight, "Unlock Forced First Person", nil, false)
	addToggle(visualsRight, "Zoom Through Walls", nil, false)

	addSection(visualsRight, "FreeCam")
	addModule(visualsRight, "FreeCam", nil, false)
	addSlider(visualsRight, "FreeCam Speed", 1, 250, 50, 0)
	addSlider(visualsRight, "FreeCam Sensitivity", 0.05, 0.6, 0.2, 2)

	addSection(visualsRight, "Aura FX")
	addModule(visualsRight, "Aura FX", nil, false)
	addSlider(visualsRight, "Aura Size", 2, 30, 11, 0)
	addSlider(visualsRight, "Aura Speed", 0, 4, 1, 1)
	addColor(visualsRight, "Aura Colour A", Color3.fromRGB(255, 255, 255))
	addColor(visualsRight, "Aura Colour B", Color3.fromRGB(150, 225, 255))
	addToggle(visualsRight, "Aura Glow", nil, true)
	addToggle(visualsRight, "Aura Sparkles", nil, true)
	addToggle(visualsRight, "Aura Light", nil, true)
	addSlider(visualsRight, "Aura Orbs", 0, 6, 3, 0)
	addToggle(visualsRight, "Aura Trail", nil, true)
	addToggle(visualsRight, "Aura Footsteps", nil, true)
	addToggle(visualsRight, "Aura Jump Circle", nil, true)
	addSlider(visualsRight, "Aura Jump Circle Size", 4, 60, 20, 0)
	addColor(visualsRight, "Aura Circle Colour", Color3.fromRGB(190, 110, 255))
	addToggle(visualsRight, "Aura Landing Wave", nil, true)
	addToggle(visualsRight, "Aura Kill Effect", nil, true)
	addSlider(visualsRight, "Aura Kill Volume", 0, 1, 1, 2)
	addColor(visualsRight, "Aura Kill Colour", Color3.fromRGB(255, 50, 80))
	addColor(visualsRight, "Aura Kill Accent", Color3.fromRGB(255, 215, 90))
	addToggle(visualsRight, "Aura Crosshair", nil, true)
	addToggle(visualsRight, "Aura Bloom", nil, true)
	addToggle(visualsRight, "Aura Flash", nil, true)
	addNote(visualsRight, "Press K to preview the kill effect")


	-- Config tab.
	local configLeft = createColumn(AngelHub.pages.Config, "left")
	local configRight = createColumn(AngelHub.pages.Config, "right")

	addSection(configLeft, "Menu")
	addCycle(configLeft, "Menu Keybind", { "RightShift", "Insert", "RightControl", "Delete", "End" })
	addToggle(configLeft, "Keybind Panel", nil, true)
	addNote(configLeft, "Right click a module to bind a key")

	local panelSetter = AngelHub.setters["Keybind Panel"]

	AngelHub.setters["Keybind Panel"] = function(value)
		panelSetter(value)
		ZenithHub.updatePanel()
	end

	addSection(configLeft, "Configuration")
	ZenithHub.configUi.list = createDropdown(configLeft, "Config list", {}, nil, true)
	ZenithHub.configUi.list.set("...")

	local _, nameBox = createInput(configLeft, "Config name", "Enter name...", "", true)
	ZenithHub.configUi.name = nameBox

	for _, spec in ipairs({
		{ "Create config", "create" },
		{ "Load config", "load" },
		{ "Overwrite config", "overwrite" },
		{ "Set place autoload", "autoloadPlace" },
		{ "Set game autoload", "autoloadGame" },
		{ "Set global autoload", "autoloadGlobal" },
		{ "Delete config", "delete" },
		{ "Refresh config list", "refresh" },
	}) do
		local button = nil

		button = addButton(configLeft, spec[1], function()
			ZenithHub.actions[spec[2]](button, spec[1])
		end)
	end

	for _, id in ipairs({ "place", "game", "global" }) do
		local row = createRow("Frame", configLeft, id, 28, true)

		ZenithHub.configUi[id] = createLabel(row, {
			Size = UDim2.fromScale(1, 1),
			Text = "",
			Font = FONT_LIGHT,
			TextSize = 11,
			TextColor3 = Color3.fromRGB(170, 170, 170),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = true,
		})
	end

	addSection(configRight, "Utility")
	addModule(configRight, "Anti AFK", nil, true)

	addButton(configRight, "Rejoin Server", function()
		teleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, localPlayer)
	end)

	addSection(configRight, "Interface")
	addButton(configRight, "Reset Settings", resetSettings)

	addButton(configRight, "Unload", function()
		ZenithHub.actions.unload()
	end)

	-- Keep MM2 sections out of view in other experiences, including searches.
	if game.PlaceId ~= MM2_PLACE_ID then
		local mm2Boxes = {
			["Gun Aimbot Box"] = true, ["Auto Shoot Box"] = true, ["Gun Aura Box"] = true,
			["Knife Stab Box"] = true, ["Knife Throw Box"] = true, ["Fling Box"] = true,
			["Auto Farm Box"] = true, ["Auto Win Box"] = true, ["Auto Vote Box"] = true,
			["Auto Unbox Box"] = true, ["Blurt Roles Box"] = true, ["Coins Aura Box"] = true,
			["MM2 Teleport Box"] = true, ["MM2 Sprint Tail Box"] = true, ["Role Colours Box"] = true,
			["Coin ESP Box"] = true, ["Item ESP Box"] = true,
		}

		for _, box in ipairs(AngelHub.boxes) do
			if mm2Boxes[box.Name] then
				box:SetAttribute("MM2Hidden", true)
				box.Visible = false
			end
		end
	end

	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local query = string.lower(searchBox.Text)

		for _, element in ipairs(AngelHub.searchables) do
			element.Visible = (query == "" or string.find(string.lower(element.Name), query, 1, true) ~= nil)
				and not element:GetAttribute("GroupHidden") and not element:GetAttribute("ForceHidden")
		end

		for _, box in ipairs(AngelHub.boxes) do
			local anyVisible = query == ""

			if not anyVisible then
				for _, row in ipairs(AngelHub.boxRows[AngelHub.boxContent[box]] or {}) do
					if row.Visible then
						anyVisible = true
						break
					end
				end
			end

			box.Visible = anyVisible and not box:GetAttribute("MM2Hidden")
		end
	end)
end

---Build the interface, install the modules and hook the input.
function ZenithHub.init()
	if shared.ZenithHub and shared.ZenithHub ~= ZenithHub then
		pcall(shared.ZenithHub.detach)
	end

	if shared.AngelHubGui then
		pcall(function()
			shared.AngelHubGui:Destroy()
		end)
	end

	shared.ZenithHub = ZenithHub
	ZenithHub.logoAsset = loadAsset("ZenithHubLogo.png", LOGO_ENCODED)
	ZenithHub.iconAsset = loadAsset("ZenithHubIcon.png", ICON_ENCODED)

	local guiParent = nil

	if typeof(gethui) == "function" then
		local success, hidden = pcall(gethui)
		guiParent = success and hidden or nil
	end

	local gui = create("ScreenGui", {
		Name = "AngelHubGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, guiParent or localPlayer:WaitForChild("PlayerGui"))

	ZenithHub.gui = gui
	shared.AngelHubGui = gui
	shared.AngelHub = AngelHub

	gui.Destroying:Connect(function()
		for _, connection in ipairs(AngelHub.connections) do
			connection:Disconnect()
		end

		table.clear(AngelHub.connections)
	end)

	local window, titleBar, searchBox = createWindow(gui)
	local panel = createPanel(gui)

	ZenithHub.window = window
	ZenithHub.panel = panel
	AngelHub.mainWindow = window.holder
	AngelHub.status = setStatus

	local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)

	---Get the biggest scale that still fits the screen.
	local function getFitScale()
		local size = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or viewport
		return math.min(1, (size.Y - 20) / window.height, (size.X - 20) / window.width)
	end

	window.setScale(getFitScale())
	panel.setScale(1)

	window.holder.Position = UDim2.fromOffset(
		math.floor((viewport.X - window.width * window.scale) / 2),
		math.floor((viewport.Y - window.height * window.scale) / 2)
	)

	panel.holder.Position = UDim2.fromOffset(20, math.floor(viewport.Y / 2 - 60))

	if workspace.CurrentCamera then
		ZenithHub.connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
			window.setScale(math.min(window.scale, getFitScale()))
		end)
	end

	buildMenu(searchBox)
	ZenithHub.refreshPanel()

	---Start dragging a holder with the pointer.
	local function beginDrag(target)
		return function(input)
			if not isPress(input) then
				return
			end

			ZenithHub.dragOrigin = {
				holder = target.holder,
				pointer = getPointer(input),
				position = target.holder.Position,
			}
		end
	end

	titleBar.InputBegan:Connect(beginDrag(window))
	panel.body.InputBegan:Connect(beginDrag(panel))

	ZenithHub.connect(userInputService.InputBegan, function(input, processed)
		if AngelHub.listening then
			if input.UserInputType == Enum.UserInputType.Keyboard then
				return AngelHub.listening(input.KeyCode)
			end

			if input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
				return AngelHub.listening(input.UserInputType)
			end

			return
		end

		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			local dropdown = ZenithHub.openDropdown

			-- Close the open dropdown when clicking outside of it.
			if dropdown and not dropdown.isHovered() and not isInside(dropdown.row, userInputService:GetMouseLocation()) then
				dropdown.close()
			end

			return
		end

		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end

		if userInputService:GetFocusedTextBox() then
			return
		end

		if input.KeyCode.Name == AngelHub.values["Menu Keybind"] then
			ZenithHub.setVisible(not window.open)
			return
		end

		if processed then
			return
		end

		for featureName, keyCode in pairs(AngelHub.keybinds) do
			if keyCode == input.KeyCode then
				AngelHub.setters[featureName](not AngelHub.values[featureName])
			end
		end
	end)

	ZenithHub.connect(userInputService.InputChanged, function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end

		if ZenithHub.activeSlider then
			ZenithHub.activeSlider.update(input.Position.X)
		end

		local resizing = ZenithHub.resizing

		-- Resize from the grabbed side, the opposite side stays in place.
		if resizing then
			local target = resizing.target
			local delta = (userInputService:GetMouseLocation() - resizing.mouse) / target.scale
			local mode = resizing.mode
			local width, height = resizing.width, resizing.height

			if mode:find("e") then
				width = resizing.width + delta.X
			elseif mode:find("w") then
				width = resizing.width - delta.X
			end

			if mode:find("s") then
				height = resizing.height + delta.Y
			end

			width = math.clamp(width, MIN_WIDTH, MAX_WIDTH)
			height = math.clamp(height, MIN_HEIGHT, MAX_HEIGHT)
			target.setSize(width, height)

			if mode:find("w") then
				target.holder.Position = UDim2.fromOffset(
					resizing.position.X.Offset + (resizing.width - width) * target.scale,
					resizing.position.Y.Offset
				)
			end
		end

		local origin = ZenithHub.dragOrigin

		if origin then
			local delta = getPointer(input) - origin.pointer
			origin.holder.Position = UDim2.fromOffset(origin.position.X.Offset + delta.X, origin.position.Y.Offset + delta.Y)
		end
	end)

	ZenithHub.connect(userInputService.InputEnded, function(input)
		if isPress(input) then
			if ZenithHub.activeSlider then
				ZenithHub.activeSlider.grab(false)
			end

			ZenithHub.activeSlider = nil
			ZenithHub.dragOrigin = nil
			ZenithHub.resizing = nil
		end
	end)

	-- Install every module; one failure must not stop the others.
	for _, entry in ipairs({
		{ "Gun", installGunFeatures },
		{ "Movement", installMovementFeatures },
		{ "AntiFling", installAntiFlingFeatures },
		{ "PlayerVisuals", installPlayerVisuals },
		{ "Chams", installChams },
		{ "CoinESP", installCoinESP },
		{ "BasicUtilities", installBasicUtilities },
		{ "AutoVote", installAutoVote },
		{ "ItemESP", installItemESP },
		{ "BasicActions", installBasicActions },
		{ "PlayerLists", installPlayerLists },
		{ "MM2Fling", installMM2Fling },
		{ "MM2Farm", installMM2Farm },
		{ "MM2Unbox", installMM2Unbox },
		{ "MM2Win", installMM2Win },
		{ "AirWalk", installAirWalk },
		{ "AirSwim", installAirSwim },
		{ "WalkFling", installWalkFling },
		{ "FreeCam", installFreeCam },
		{ "XRay", installXRay },
		{ "FPSOptions", installFPSOptions },
		{ "Emotes", installEmotes },
		{ "Disguise", installDisguise },
		{ "ZoomThroughWalls", installZoomThroughWalls },
		{ "Blurt", installBlurt },
		{ "AuraFX", installAuraFX },
		{ "InstanceSaver", installInstanceSaver },
		{ "DexExplorer", installDexExplorer },
		{ "LocalPresentation", installLocalPresentation },
	}) do
		local success, message = pcall(entry[2], gui)

		if not success then
			warn("[ZenithHub] " .. entry[1] .. " failed to install: " .. tostring(message))
		end
	end

	ZenithHub.setupConfigs()
	ZenithHub.selectTab("Main")
	ZenithHub.setVisible(true)
end

---This is called when initialization errors.
---@param error string
local function onInitializeError(error)
	warn("Failed to initialize.")
	warn(error)
	warn(debug.traceback())
	ZenithHub.detach()
end

-- Safely initialize the script as well as handle errors.
xpcall(ZenithHub.init, onInitializeError)