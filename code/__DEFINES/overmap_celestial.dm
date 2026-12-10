#define OVERMAP_KIND_STAR "star"
#define OVERMAP_KIND_BLACK_HOLE "black_hole"
#define OVERMAP_KIND_PULSAR "pulsar"
#define OVERMAP_KIND_COMET "comet"
#define OVERMAP_KIND_WORMHOLE "wormhole"
#define OVERMAP_KIND_BUOY "buoy"

#define OVERMAP_CELESTIAL_ZONE_CLEAR 0
#define OVERMAP_CELESTIAL_ZONE_GRAVITY 1
#define OVERMAP_CELESTIAL_ZONE_HAZARD 2
#define OVERMAP_CELESTIAL_ZONE_CORE 3

#define OVERMAP_CELESTIAL_EFFECT_TICK (1 SECONDS)
#define OVERMAP_CELESTIAL_CORE_DOOM (2 MINUTES)
#define OVERMAP_HORIZON_GRACE (3 SECONDS)
#define OVERMAP_CELESTIAL_CORE_FLOOR 0.5
#define OVERMAP_CELESTIAL_EDGE_CLEARANCE 3
#define OVERMAP_CELESTIAL_RELAY_CLEARANCE 3
#define OVERMAP_CELESTIAL_BODY_GAP 2
#define OVERMAP_CELESTIAL_STATION_TRIES 4

#define OVERMAP_STAR_CHANCE 70
#define OVERMAP_BLACK_HOLE_CHANCE 35
#define OVERMAP_NEBULA_MIN 2
#define OVERMAP_NEBULA_MAX 4

#define OVERMAP_NEBULA_ION "nebula_ion"
#define OVERMAP_NEBULA_PLASMA "nebula_plasma"
#define OVERMAP_NEBULA_DUST "nebula_dust"
#define OVERMAP_NEBULA_COLD "nebula_cold"
/// Размер облака туманности при генерации (клеток, до масштаба по размеру системы).
#define OVERMAP_NEBULA_CELLS_MIN 8
#define OVERMAP_NEBULA_CELLS_MAX 18

#define OVERMAP_GAS_GIANT_CHANCE 65
#define OVERMAP_PLANET_TRIES 40
/// Доля скорости, гасимая за секунду в атмосфере газового гиганта при плотности 1.
#define OVERMAP_GAS_GIANT_DRAG 0.12

#define OVERMAP_ICE_PLANET_CHANCE 75

/// Дрейфующие брошенные корабли: сколько их в системе и с какой скоростью (единицы пульта) их несёт.
#define OVERMAP_DERELICTS_MIN 1
#define OVERMAP_DERELICTS_MAX 2
#define OVERMAP_DERELICT_SPEED_MIN 1
#define OVERMAP_DERELICT_SPEED_MAX 2
#define OVERMAP_DERELICT_MINED_CHANCE 40
/// Шанс, что заминированный корабль подаёт ложный сигнал бедствия.
#define OVERMAP_DERELICT_BAIT_CHANCE 60

/// Режимы сигнала навигационного буя.
#define OVERMAP_BUOY_NORMAL "normal"
#define OVERMAP_BUOY_SILENT "silent"
#define OVERMAP_BUOY_SHIFTED "shifted"
#define OVERMAP_BUOY_DISTRESS "distress"

#define OVERMAP_PULSAR_CHANCE 45
/// Один и тот же корабль луч пульсара бьёт не чаще.
#define OVERMAP_PULSAR_HIT_COOLDOWN (4 SECONDS)
#define OVERMAP_COMET_CHANCE 70
/// Топливо, которое газозаборник набирает в хвосте кометы за секунду у самого ядра.
#define OVERMAP_COMET_SCOOP_RATE 3
#define OVERMAP_WORMHOLE_CHANCE 50
/// Горловины одной червоточины — не ближе этого (клетки).
#define OVERMAP_WORMHOLE_MIN_SPAN 16
#define OVERMAP_WORMHOLE_REENTRY (10 SECONDS)
#define OVERMAP_WORMHOLE_LIFE_MIN (25 MINUTES)
#define OVERMAP_WORMHOLE_LIFE_MAX (50 MINUTES)
#define OVERMAP_WORMHOLE_REOPEN (5 MINUTES)
#define OVERMAP_ASTEROID_BELT_CHANCE 60
