--!strict
-- DragConfig: Arena Drag Race (map/BuildArenaDrag, DragService di server, DragController di client).
-- Lintasan lurus ke arah +X. Garis start di ORIGIN; jalur 1 di utara (z lebih kecil), jalur 2 di selatan.

local DragConfig = {}

DragConfig.ORIGIN = Vector3.new(0, 0, 940) -- tengah garis start (tanah)
DragConfig.LANE_OFFSET = 9 -- jarak tengah jalur dari sumbu lintasan
DragConfig.LANE_WIDTH = 16
DragConfig.LENGTH = 600 -- stud dari start sampai finis (kira-kira 1/8 mil pada skala permainan)
DragConfig.SHUTDOWN = 200 -- area pengereman setelah finis
DragConfig.STAGE_DEPTH = 22 -- panjang kotak staging di belakang garis start

DragConfig.CENTER = Vector3.new(120, 0, 940) -- titik tengah arena untuk jarak/peta
DragConfig.HANGOUT = Vector3.new(-215, 0, 947) -- plaza tongkrongan (warung kopi) di antara paddock
DragConfig.ARRIVAL = Vector3.new(-120, 1, 962) -- tempat pemain tiba saat Teleport

function DragConfig.laneZ(lane: number): number
	return DragConfig.ORIGIN.Z
		+ (if lane == 1 then -DragConfig.LANE_OFFSET else DragConfig.LANE_OFFSET)
end

-- Aturan balapan
DragConfig.STAGE_HOLD = 1.5 -- detik mobil harus diam di kotak staging
DragConfig.WAIT_OPPONENT = 10 -- detik menunggu lawan sebelum balapan sendiri melawan waktu
DragConfig.AMBER_STEP = 0.5 -- detik antar lampu kuning
DragConfig.RACE_TIMEOUT = 45 -- detik batas balapan
DragConfig.COOLDOWN = 4 -- detik jeda setelah balapan selesai
DragConfig.REWARD_FINISH = 40 -- koin untuk menyelesaikan lintasan
DragConfig.REWARD_WIN = 60 -- koin tambahan untuk pemenang (tanpa taruhan)
DragConfig.REWARD_PER_MINUTES = 10 -- jendela waktu (menit) untuk batas hadiah
DragConfig.REWARD_MAX = 6 -- kali hadiah per jendela waktu di atas
DragConfig.BOARD_SIZE = 8 -- baris papan skor sesi

-- Paddock klub (kru). Nama paddock disaring TextService dan disimpan di data kru.
DragConfig.PADDOCKS = 8
DragConfig.PADDOCK_NAME_MIN = 3
DragConfig.PADDOCK_NAME_MAX = 18

-- Tag / atribut
DragConfig.TAG_LAMP = "DragLamp" -- lampu pohon start; atribut Lamp (Pre/Stage/K1/K2/K3/Hijau/Merah) + Lane
DragConfig.TAG_SCREEN = "DragScreen" -- part layar papan skor; atribut Screen ("menara"|"gerbang")
DragConfig.TAG_PADDOCK = "DragPaddock" -- part papan nama paddock; atribut Index
DragConfig.ATTR_PADDOCK_NAME = "CrewPaddock" -- atribut Player: nama paddock kru-nya

-- Musik santai tongkrongan (perpustakaan audio resmi Roblox / APM), pelan.
DragConfig.MUSIC = { 1840082532, 1835751459, 1841590283 }
DragConfig.MUSIC_VOLUME = 0.22

return DragConfig
